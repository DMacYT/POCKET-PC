import Foundation
import SwiftUI

@MainActor
final class VirtualMachineStore: ObservableObject {
    @Published private(set) var machines: [VirtualMachineConfiguration] = []

    private let fileManager = FileManager.default
    private var storageURL: URL {
        fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("POCKET-PC", isDirectory: true)
            .appendingPathComponent("machines.json")
    }

    init() {
        load()
    }

    func add(_ machine: VirtualMachineConfiguration) {
        machines.append(machine)
        save()
    }

    func update(_ machine: VirtualMachineConfiguration) {
        guard let index = machines.firstIndex(where: { $0.id == machine.id }) else { return }
        machines[index] = machine
        save()
    }

    func deleteMachines(at offsets: IndexSet) {
        machines.remove(atOffsets: offsets)
        save()
    }

    func machine(id: UUID) -> VirtualMachineConfiguration? {
        machines.first { $0.id == id }
    }

    func importBootImage(from sourceURL: URL, for machineID: UUID) throws -> String {
        guard let index = machines.firstIndex(where: { $0.id == machineID }) else {
            throw StoreError.machineNotFound
        }

        let didAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didAccess { sourceURL.stopAccessingSecurityScopedResource() }
        }

        let mediaDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Media", isDirectory: true)
        try fileManager.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)

        let safeName = "\(machineID.uuidString)-\(sourceURL.lastPathComponent)"
        let destinationURL = mediaDirectory.appendingPathComponent(safeName)
        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        try fileManager.copyItem(at: sourceURL, to: destinationURL)

        machines[index].bootImageName = safeName
        save()
        return safeName
    }

    /// Creates a sparse raw disk file on first use and keeps it in the app container.
    /// Existing disks are never resized automatically, to avoid destroying guest data.
    func ensureVirtualDisk(for machineID: UUID) throws -> URL {
        guard let index = machines.firstIndex(where: { $0.id == machineID }) else {
            throw StoreError.machineNotFound
        }

        let diskDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Disks", isDirectory: true)
        try fileManager.createDirectory(at: diskDirectory, withIntermediateDirectories: true)

        let diskName = machines[index].virtualDiskName ?? "\(machineID.uuidString)-disk.raw"
        let diskURL = diskDirectory.appendingPathComponent(diskName)

        if !fileManager.fileExists(atPath: diskURL.path) {
            guard fileManager.createFile(atPath: diskURL.path, contents: nil) else {
                throw StoreError.diskCreationFailed
            }
            let sizeGiB = min(max(machines[index].diskSizeGiB, 2), 64)
            let sizeBytes = UInt64(sizeGiB) * 1024 * 1024 * 1024
            let handle = try FileHandle(forWritingTo: diskURL)
            try handle.truncate(atOffset: sizeBytes)
            try handle.close()
        }

        if machines[index].virtualDiskName != diskName {
            machines[index].virtualDiskName = diskName
            save()
        }
        return diskURL
    }

    func bootImageURL(for machine: VirtualMachineConfiguration) -> URL? {
        guard let name = machine.bootImageName else { return nil }
        return fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Media", isDirectory: true)
            .appendingPathComponent(name)
    }

    private func load() {
        do {
            let data = try Data(contentsOf: storageURL)
            machines = try JSONDecoder().decode([VirtualMachineConfiguration].self, from: data)
        } catch {
            machines = []
        }
    }

    private func save() {
        do {
            let directory = storageURL.deletingLastPathComponent()
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(machines)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            assertionFailure("Could not save virtual machines: \(error)")
        }
    }

    enum StoreError: LocalizedError {
        case machineNotFound
        case diskCreationFailed

        var errorDescription: String? {
            switch self {
            case .machineNotFound:
                return "The selected virtual machine no longer exists."
            case .diskCreationFailed:
                return "Could not create the virtual hard disk in the app's storage."
            }
        }
    }
}
