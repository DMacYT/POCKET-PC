import SwiftUI

struct CreateMachineView: View {
    @Environment(\.dismiss) private var dismiss
    let onCreate: (VirtualMachineConfiguration) -> Void

    @State private var name = "My PC"
    @State private var architecture: GuestArchitecture = .x86_64
    @State private var memoryMiB = 512.0
    @State private var cpuCores = 1.0
    @State private var diskSizeGiB = 8.0

    var body: some View {
        NavigationStack {
            Form {
                Section("Machine") {
                    TextField("Name", text: $name)
                    Picker("Architecture", selection: $architecture) {
                        ForEach(GuestArchitecture.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                }

                Section("Hardware") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Memory")
                            Spacer()
                            Text("\(Int(memoryMiB)) MB").foregroundStyle(.secondary)
                        }
                        Slider(value: $memoryMiB, in: 128...2048, step: 128)
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("CPU cores")
                            Spacer()
                            Text("\(Int(cpuCores))").foregroundStyle(.secondary)
                        }
                        Slider(value: $cpuCores, in: 1...4, step: 1)
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Disk capacity")
                            Spacer()
                            Text("\(Int(diskSizeGiB)) GB").foregroundStyle(.secondary)
                        }
                        Slider(value: $diskSizeGiB, in: 2...64, step: 2)
                    }
                }

                Section {
                    Label("JIT is disabled by design. CPU emulation will use an interpreter and may be slow.", systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New virtual PC")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let machine = VirtualMachineConfiguration(
                            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "My PC" : name,
                            architecture: architecture,
                            memoryMiB: Int(memoryMiB),
                            cpuCores: Int(cpuCores),
                            diskSizeGiB: Int(diskSizeGiB)
                        )
                        onCreate(machine)
                        dismiss()
                    }
                }
            }
        }
    }
}
