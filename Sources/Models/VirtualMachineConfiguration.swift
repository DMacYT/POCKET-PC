import Foundation

enum GuestArchitecture: String, CaseIterable, Identifiable, Codable {
    case x86 = "x86"
    case x86_64 = "x86_64"

    var id: String { rawValue }
}

struct VirtualMachineConfiguration: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var architecture: GuestArchitecture
    var memoryMiB: Int
    var cpuCores: Int
    var diskSizeGiB: Int
    var bootImageName: String? = nil
    var virtualDiskName: String? = nil

    static let starter = VirtualMachineConfiguration(
        name: "New PC",
        architecture: .x86_64,
        memoryMiB: 512,
        cpuCores: 1,
        diskSizeGiB: 8
    )
}
