import Foundation

/// Produces a conservative QEMU system-emulation configuration.
/// The arguments are not executed until the native TCTI runtime is integrated.
enum QEMUConfigurationBuilder {
    static func makeConfiguration(
        for machine: VirtualMachineConfiguration,
        bootImageURL: URL,
        diskImageURL: URL
    ) throws -> [String: Any] {
        guard FileManager.default.fileExists(atPath: bootImageURL.path) else {
            throw ConfigurationError.bootImageDoesNotExist
        }
        guard FileManager.default.fileExists(atPath: diskImageURL.path) else {
            throw ConfigurationError.diskImageDoesNotExist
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
            "virtualDisk": diskImageURL.path,
            "virtualDiskFormat": "raw",
            "virtualDiskInterface": "ide",
            "bootOrder": "cd",
            "jit": false
        ]
    }

    static func jsonData(
        for machine: VirtualMachineConfiguration,
        bootImageURL: URL,
        diskImageURL: URL
    ) throws -> Data {
        let object = try makeConfiguration(for: machine, bootImageURL: bootImageURL, diskImageURL: diskImageURL)
        return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    enum ConfigurationError: LocalizedError {
        case bootImageDoesNotExist
        case diskImageDoesNotExist

        var errorDescription: String? {
            switch self {
            case .bootImageDoesNotExist:
                return "The selected boot image could not be found in the app's storage."
            case .diskImageDoesNotExist:
                return "The virtual hard disk could not be found in the app's storage."
            }
        }
    }
}
