import SwiftUI

struct EmulatorDisplayView: View {
    let machineName: String

    @Environment(\.dismiss) private var dismiss
    @StateObject private var vnc = VNCClient()
    @State private var keyboardText = ""
    @FocusState private var keyboardFocused: Bool

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            GeometryReader { geometry in
                if let image = vnc.image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard let point = remotePoint(value.location, image: image, in: geometry.size) else { return }
                                    vnc.sendPointer(x: point.x, y: point.y, buttons: 1)
                                }
                                .onEnded { value in
                                    if let point = remotePoint(value.location, image: image, in: geometry.size) {
                                        vnc.sendPointer(x: point.x, y: point.y, buttons: 0)
                                    }
                                }
                        )
                } else {
                    waitingView
                        .frame(width: geometry.size.width, height: geometry.size.height)
                }
            }

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(machineName)
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(vnc.status.uppercased())
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(vnc.image == nil ? .orange : .green)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button {
                        keyboardFocused = false
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(.white.opacity(0.14), in: Circle())
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)

                Spacer()

                HStack {
                    Button {
                        keyboardFocused = true
                    } label: {
                        Label("Keyboard", systemImage: "keyboard")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.14), in: Capsule())
                    }
                    Spacer()
                    Text(vnc.framebufferSize == .zero ? "VNC :5900" : "\(Int(vnc.framebufferSize.width)) × \(Int(vnc.framebufferSize.height))")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }

            TextField("", text: $keyboardText)
                .focused($keyboardFocused)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .opacity(0.01)
                .frame(width: 1, height: 1)
                .onSubmit {
                    vnc.sendKey(keysym: 0xff0d, down: true)
                    vnc.sendKey(keysym: 0xff0d, down: false)
                }
                .onChange(of: keyboardText) { newValue in
                    for scalar in newValue.unicodeScalars {
                        let keysym = scalar.value <= 0xff ? scalar.value : (0x01000000 | scalar.value)
                        vnc.sendKey(keysym: keysym, down: true)
                        vnc.sendKey(keysym: keysym, down: false)
                    }
                    if !newValue.isEmpty {
                        keyboardText = ""
                    }
                }
        }
        .onAppear {
            vnc.connect()
        }
        .onDisappear {
            vnc.disconnect()
        }
        .preferredColorScheme(.dark)
    }

    private var waitingView: some View {
        VStack(spacing: 12) {
            Image(systemName: "display")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(.white.opacity(0.35))
            Text("WAITING FOR DISPLAY")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .tracking(1.1)
                .foregroundStyle(.white)
            Text(vnc.status)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
        }
        .padding()
    }

    private func remotePoint(_ point: CGPoint, image: UIImage, in size: CGSize) -> (x: Int, y: Int)? {
        let imageWidth = image.size.width
        let imageHeight = image.size.height
        guard imageWidth > 0, imageHeight > 0 else { return nil }

        let scale = min(size.width / imageWidth, size.height / imageHeight)
        let renderedWidth = imageWidth * scale
        let renderedHeight = imageHeight * scale
        let originX = (size.width - renderedWidth) / 2
        let originY = (size.height - renderedHeight) / 2
        let x = Int((point.x - originX) / scale)
        let y = Int((point.y - originY) / scale)

        guard x >= 0, y >= 0, x < Int(imageWidth), y < Int(imageHeight) else { return nil }
        return (x, y)
    }
}
