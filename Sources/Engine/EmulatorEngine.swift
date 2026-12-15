import Foundation

enum EmulatorEngineState: Equatable {
    case unavailable
    case preparing
    case running
    case paused
    case stopped
    case failed(String)
}

protocol EmulatorEngine: AnyObject {
    var state: EmulatorEngineState { get }
    func start(configuration: VirtualMachineConfiguration, bootImageURL: URL, diskImageURL: URL) async throws
    func pause() async throws
    func resume() async throws
    func stop() async
}

enum EmulatorEngineError: LocalizedError {
    case backendNotIntegrated
    case missingBootImage
    case backendFailure(String)

    var errorDescription: String? {
        switch self {
        case .backendNotIntegrated:
            return QEMUBackendStatus.description
        case .missingBootImage:
            return "Select an installation image before starting this virtual machine."
        case .backendFailure(let message):
            return message
        }
    }
}

/// Calls the native bridge. The checked-in C bridge intentionally reports unavailable
/// until the iOS arm64 TCTI QEMU framework is built, audited, and linked.
final class NoJITEmulatorEngine: EmulatorEngine {
    private(set) var state: EmulatorEngineState = .unavailable

    func start(configuration: VirtualMachineConfiguration, bootImageURL: URL, diskImageURL: URL) async throws {
        state = .preparing
        do {
            let data = try QEMUConfigurationBuilder.jsonData(
                for: configuration,
                bootImageURL: bootImageURL,
                diskImageURL: diskImageURL
            )
            guard let json = String(data: data, encoding: .utf8) else {
                throw EmulatorEngineError.backendFailure("Could not encode the QEMU configuration.")
            }

            var errorBuffer = [CChar](repeating: 0, count: 512)
            let result = json.withCString { jsonPointer in
                errorBuffer.withUnsafeMutableBufferPointer { buffer in
                    pocketpc_qemu_start(jsonPointer, buffer.baseAddress, buffer.count)
                }
            }

            guard result == 0 else {
                let message = errorBuffer.withUnsafeBufferPointer { buffer -> String in
                    guard let baseAddress = buffer.baseAddress else {
                        return QEMUBackendStatus.description
                    }
                    let value = String(cString: baseAddress)
                    return value.isEmpty ? QEMUBackendStatus.description : value
                }
                state = .failed(message)
                throw EmulatorEngineError.backendFailure(message)
            }
            state = .running
        } catch {
            if case .failed(_) = state {
                throw error
            }
            state = .failed(error.localizedDescription)
            throw error
        }
    }

    func pause() async throws {
        let result = pocketpc_qemu_pause()
        guard result == 0 else {
            throw EmulatorEngineError.backendFailure("The QEMU pause interface is not available.")
        }
        state = .paused
    }

    func resume() async throws {
        let result = pocketpc_qemu_resume()
        guard result == 0 else {
            throw EmulatorEngineError.backendFailure("The QEMU resume interface is not available.")
        }
        state = .running
    }

    func stop() async {
        let result = pocketpc_qemu_stop()
        if result == 0 {
            state = .stopped
        } else {
            state = .failed("The QEMU runtime is not linked; the virtual machine was not stopped by the backend.")
        }
    }
}
