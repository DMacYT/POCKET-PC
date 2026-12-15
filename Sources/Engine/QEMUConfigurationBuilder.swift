import Foundation

/// Produces a conservative QEMU system-emulation configuration.
/// The arguments are not executed until the native TCTI runtime is integrated.
enum QEMUConfigurationBuilder {
    static func makeConfiguration(
        for machine: VirtualMachineConfiguration,
        bootImageURL: URL
    ) throws -> [String: Any] {
        guard FileManager.default.fileExists(atPath: bootImageURL.path) else {
            throw ConfigurationError.bootImageDoesNotExist
        }

        let memory = min(max(machine.memoryMiB, 128), 2048)
        let cores = min(max(machine.cpuCores, 1), 4)
        let cpu = machine.architecture == .x86 ? "qemu32" : "qemu64"

        return [
            "machine": "pc-i440fx-10.0",
            "architecture": machine.architecture.rawValue,
            "cpu": cpu,
            "memoryMiB": memory,
            "smp": cores,
            "acceleration": "tcg",
            "tcgInterpreter": "threaded",
            "display": "vga",
            "bootImage": bootImageURL.path,
            "bootImageReadOnly": true,
            "jit": false
        ]
    }

    static func jsonData(
        for machine: VirtualMachineConfiguration,
        bootImageURL: URL
    ) throws -> Data {
        let object = try makeConfiguration(for: machine, bootImageURL: bootImageURL)
        return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    enum ConfigurationError: LocalizedError {
        case bootImageDoesNotExist

        var errorDescription: String? {
            "The selected boot image could not be found in the app's storage."
        }
    }
}
