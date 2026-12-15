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
    func start(configuration: VirtualMachineConfiguration, bootImageURL: URL) async throws
    func pause() async throws
    func resume() async throws
    func stop() async
}

enum EmulatorEngineError: LocalizedError {
    case backendNotIntegrated
    case missingBootImage

    var errorDescription: String? {
        switch self {
        case .backendNotIntegrated:
            return "The no-JIT QEMU interpreter backend has not been integrated yet."
        case .missingBootImage:
            return "Select a boot image before starting this virtual machine."
        }
    }
}

/// Honest placeholder. This deliberately does not pretend that a VM can boot yet.
final class NoJITEmulatorEngine: EmulatorEngine {
    private(set) var state: EmulatorEngineState = .unavailable

    func start(configuration: VirtualMachineConfiguration, bootImageURL: URL) async throws {
        state = .failed(EmulatorEngineError.backendNotIntegrated.localizedDescription)
        throw EmulatorEngineError.backendNotIntegrated
    }

    func pause() async throws {
        throw EmulatorEngineError.backendNotIntegrated
    }

    func resume() async throws {
        throw EmulatorEngineError.backendNotIntegrated
    }

    func stop() async {
        state = .stopped
    }
}
