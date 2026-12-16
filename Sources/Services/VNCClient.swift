import Foundation
import Network
import Combine
import CoreFoundation
import UIKit
import CoreGraphics

final class VNCClient: ObservableObject {
    @Published private(set) var image: UIImage?
    @Published private(set) var status = "Waiting for QEMU display"
    @Published private(set) var framebufferSize = CGSize.zero

    private enum Stage {
        case version
        case securityTypes
        case securityResult
        case serverInit
        case updates
    }

    private let queue = DispatchQueue(label: "pocketpc.vnc.client")
    private var connection: NWConnection?
    private var input = Data()
    private var stage: Stage = .version
    private var width = 0
    private var height = 0
    private var pixels = [UInt8]()
    private var rectanglesRemaining = 0
    private var isConnected = false

    func connect(host: String = "127.0.0.1", port: UInt16 = 5900) {
        disconnect()
        guard let endpointPort = NWEndpoint.Port(rawValue: port) else {
            setStatus("Invalid VNC port")
            return
        }

        input.removeAll(keepingCapacity: true)
        stage = .version
        rectanglesRemaining = 0
        setStatus("Connecting to QEMU display…")

        let connection = NWConnection(
            host: NWEndpoint.Host(host),
            port: endpointPort,
            using: .tcp
        )
        self.connection = connection
        connection.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.isConnected = true
                self.setStatus("Connected — negotiating display")
                self.receiveNext()
            case .failed(let error):
                self.isConnected = false
                self.setStatus("VNC connection failed: \(error.localizedDescription)")
            case .cancelled:
                self.isConnected = false
            default:
                break
            }
        }
        connection.start(queue: queue)
    }

    func disconnect() {
        connection?.cancel()
        connection = nil
        isConnected = false
        input.removeAll(keepingCapacity: false)
        setStatus("Display disconnected")
    }

    func sendPointer(x: Int, y: Int, buttons: UInt8) {
        guard isConnected, width > 0, height > 0 else { return }
        let px = UInt16(max(0, min(width - 1, x)))
        let py = UInt16(max(0, min(height - 1, y)))
        send(Data([
            5, buttons,
            UInt8((px >> 8) & 0xff), UInt8(px & 0xff),
            UInt8((py >> 8) & 0xff), UInt8(py & 0xff)
        ]))
    }

    func sendKey(keysym: UInt32, down: Bool) {
        guard isConnected else { return }
        send(Data([
            4, down ? 1 : 0, 0, 0,
            UInt8((keysym >> 24) & 0xff),
            UInt8((keysym >> 16) & 0xff),
            UInt8((keysym >> 8) & 0xff),
            UInt8(keysym & 0xff)
        ]))
    }

    private func receiveNext() {
        connection?.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, complete, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.input.append(data)
                self.processInput()
            }
            if let error {
                self.setStatus("VNC receive error: \(error.localizedDescription)")
                return
            }
            if complete {
                self.setStatus("VNC server closed the connection")
                return
            }
            self.receiveNext()
        }
    }

    private func processInput() {
        while true {
            switch stage {
            case .version:
                guard input.count >= 12 else { return }
                input.removeFirst(12)
                send(Data("RFB 003.008\n".utf8))
                stage = .securityTypes

            case .securityTypes:
                guard input.count >= 1 else { return }
                let count = Int(input[0])
                guard count > 0, input.count >= count + 1 else {
                    fail("VNC server offered no supported security methods")
                    return
                }
                let types = Array(input[1..<(count + 1)])
                input.removeFirst(count + 1)
                guard types.contains(1) else {
                    fail("VNC server requires authentication; password mode is not configured")
                    return
                }
                send(Data([1]))
                stage = .securityResult

            case .securityResult:
                guard input.count >= 4 else { return }
                let result = readUInt32(input, at: 0)
                input.removeFirst(4)
                guard result == 0 else {
                    fail("VNC security negotiation failed")
                    return
                }
                send(Data([1]))
                stage = .serverInit

            case .serverInit:
                guard input.count >= 24 else { return }
                let newWidth = Int(readUInt16(input, at: 0))
                let newHeight = Int(readUInt16(input, at: 2))
                let nameLength = Int(readUInt32(input, at: 20))
                guard newWidth > 0, newHeight > 0,
                      newWidth <= 4096, newHeight <= 4096,
                      input.count >= 24 + nameLength else {
                    return
                }
                input.removeFirst(24 + nameLength)
                width = newWidth
                height = newHeight
                pixels = [UInt8](repeating: 0, count: width * height * 4)
                DispatchQueue.main.async {
                    self.framebufferSize = CGSize(width: newWidth, height: newHeight)
                }
                sendClientPixelFormat()
                sendEncodings()
                requestFramebuffer(incremental: false)
                stage = .updates
                setStatus("VNC connected — waiting for framebuffer")

            case .updates:
                if rectanglesRemaining == 0 {
                    guard input.count >= 1 else { return }
                    let messageType = input[0]
                    if messageType == 0 {
                        guard input.count >= 4 else { return }
                        rectanglesRemaining = Int(readUInt16(input, at: 2))
                        input.removeFirst(4)
                        if rectanglesRemaining == 0 {
                            requestFramebuffer(incremental: true)
                        }
                    } else if messageType == 2 {
                        input.removeFirst(1)
                    } else if messageType == 3 {
                        guard input.count >= 8 else { return }
                        let textLength = Int(readUInt32(input, at: 4))
                        guard input.count >= 8 + textLength else { return }
                        input.removeFirst(8 + textLength)
                    } else {
                        fail("Unsupported VNC server message: \(messageType)")
                        return
                    }
                } else {
                    guard input.count >= 12 else { return }
                    let x = Int(readUInt16(input, at: 0))
                    let y = Int(readUInt16(input, at: 2))
                    let rectWidth = Int(readUInt16(input, at: 4))
                    let rectHeight = Int(readUInt16(input, at: 6))
                    let encoding = Int32(bitPattern: readUInt32(input, at: 8))
                    if encoding == 0 {
                        let byteCount = rectWidth * rectHeight * 4
                        guard rectWidth >= 0, rectHeight >= 0,
                              byteCount <= 64 * 1024 * 1024,
                              input.count >= 12 + byteCount else {
                            return
                        }
                        input.removeFirst(12)
                        copyRawRectangle(input.prefix(byteCount), x: x, y: y, rectWidth: rectWidth, rectHeight: rectHeight)
                        input.removeFirst(byteCount)
                    } else if encoding == -223 {
                        guard rectWidth > 0, rectHeight > 0,
                              rectWidth <= 4096, rectHeight <= 4096 else {
                            fail("Invalid VNC desktop size")
                            return
                        }
                        input.removeFirst(12)
                        width = rectWidth
                        height = rectHeight
                        pixels = [UInt8](repeating: 0, count: width * height * 4)
                        DispatchQueue.main.async {
                            self.framebufferSize = CGSize(width: rectWidth, height: rectHeight)
                        }
                    } else if encoding == 1 {
                        guard input.count >= 16 else { return }
                        let sourceX = Int(readUInt16(input, at: 12))
                        let sourceY = Int(readUInt16(input, at: 14))
                        input.removeFirst(16)
                        copyRectangle(sourceX: sourceX, sourceY: sourceY, x: x, y: y, rectWidth: rectWidth, rectHeight: rectHeight)
                    } else {
                        fail("Unsupported VNC rectangle encoding: \(encoding)")
                        return
                    }

                    rectanglesRemaining -= 1
                    if rectanglesRemaining == 0 {
                        publishFrame()
                        requestFramebuffer(incremental: true)
                    }
                }
            }
        }
    }

    private func sendClientPixelFormat() {
        send(Data([
            0, 0, 0, 0,
            32, 24, 0, 1,
            0, 255, 0, 255, 0, 255,
            16, 8, 0,
            0, 0, 0
        ]))
    }

    private func sendEncodings() {
        // Raw pixels plus DesktopSize and CopyRect, which are handled by the parser.
        var data = Data([2, 0, 0, 3])
        appendInt32(0, to: &data)
        appendInt32(1, to: &data)
        appendInt32(-223, to: &data)
        send(data)
    }

    private func requestFramebuffer(incremental: Bool) {
        guard width > 0, height > 0 else { return }
        var data = Data([3, incremental ? 1 : 0, 0, 0, 0, 0])
        appendUInt16(UInt16(width), to: &data)
        appendUInt16(UInt16(height), to: &data)
        send(data)
    }

    private func copyRawRectangle(_ data: Data.SubSequence, x: Int, y: Int, rectWidth: Int, rectHeight: Int) {
        guard x >= 0, y >= 0, x + rectWidth <= width, y + rectHeight <= height else { return }
        let source = Array(data)
        let rowBytes = rectWidth * 4
        for row in 0..<rectHeight {
            let sourceStart = row * rowBytes
            let destinationStart = ((y + row) * width + x) * 4
            pixels.replaceSubrange(destinationStart..<(destinationStart + rowBytes),
                                   with: source[sourceStart..<(sourceStart + rowBytes)])
        }
    }

    private func copyRectangle(sourceX: Int, sourceY: Int, x: Int, y: Int, rectWidth: Int, rectHeight: Int) {
        guard sourceX >= 0, sourceY >= 0, x >= 0, y >= 0,
              sourceX + rectWidth <= width, sourceY + rectHeight <= height,
              x + rectWidth <= width, y + rectHeight <= height else { return }
        let rowBytes = rectWidth * 4
        var temporary = [UInt8](repeating: 0, count: rowBytes * rectHeight)
        for row in 0..<rectHeight {
            let sourceStart = ((sourceY + row) * width + sourceX) * 4
            let temporaryStart = row * rowBytes
            temporary.replaceSubrange(temporaryStart..<(temporaryStart + rowBytes),
                                      with: pixels[sourceStart..<(sourceStart + rowBytes)])
        }
        for row in 0..<rectHeight {
            let destinationStart = ((y + row) * width + x) * 4
            let temporaryStart = row * rowBytes
            pixels.replaceSubrange(destinationStart..<(destinationStart + rowBytes),
                                   with: temporary[temporaryStart..<(temporaryStart + rowBytes)])
        }
    }

    private func publishFrame() {
        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data) else { return }
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.union(
            CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)
        )
        guard let cgImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        ) else { return }

        let image = UIImage(cgImage: cgImage)
        DispatchQueue.main.async {
            self.image = image
            self.status = "Display connected"
        }
    }

    private func send(_ data: Data) {
        connection?.send(content: data, completion: .contentProcessed { [weak self] error in
            if let error {
                self?.setStatus("VNC send error: \(error.localizedDescription)")
            }
        })
    }

    private func fail(_ message: String) {
        setStatus(message)
        connection?.cancel()
        connection = nil
        isConnected = false
    }

    private func setStatus(_ value: String) {
        DispatchQueue.main.async {
            self.status = value
        }
    }

    private func readUInt16(_ data: Data, at offset: Int) -> UInt16 {
        (UInt16(data[offset]) << 8) | UInt16(data[offset + 1])
    }

    private func readUInt32(_ data: Data, at offset: Int) -> UInt32 {
        (UInt32(data[offset]) << 24) |
        (UInt32(data[offset + 1]) << 16) |
        (UInt32(data[offset + 2]) << 8) |
        UInt32(data[offset + 3])
    }

    private func appendUInt16(_ value: UInt16, to data: inout Data) {
        data.append(UInt8((value >> 8) & 0xff))
        data.append(UInt8(value & 0xff))
    }

    private func appendInt32(_ value: Int32, to data: inout Data) {
        let raw = UInt32(bitPattern: value)
        data.append(UInt8((raw >> 24) & 0xff))
        data.append(UInt8((raw >> 16) & 0xff))
        data.append(UInt8((raw >> 8) & 0xff))
        data.append(UInt8(raw & 0xff))
    }
}
