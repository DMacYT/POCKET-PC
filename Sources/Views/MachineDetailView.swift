import SwiftUI
import UniformTypeIdentifiers

struct MachineDetailView: View {
    let machineID: UUID
    @ObservedObject var store: VirtualMachineStore
    @State private var showingImagePicker = false
    @State private var importError: String?
    @State private var showingImportError = false

    private var machine: VirtualMachineConfiguration? {
        store.machine(id: machineID)
    }

    var body: some View {
        Group {
            if let machine {
                Form {
                    Section("Virtual hardware") {
                        LabeledContent("Architecture", value: machine.architecture.rawValue)
                        LabeledContent("Memory", value: "\(machine.memoryMiB) MB")
                        LabeledContent("CPU cores", value: "\(machine.cpuCores)")
                        LabeledContent("Virtual disk", value: "\(machine.diskSizeGiB) GB")
                    }

                    Section("Boot media") {
                        if let imageName = machine.bootImageName {
                            Label(imageName, systemImage: "opticaldisc")
                                .font(.footnote)
                                .textSelection(.enabled)
                            Button("Replace installation image", systemImage: "arrow.triangle.2.circlepath") {
                                showingImagePicker = true
                            }
                        } else {
                            ContentUnavailableView(
                                "No ISO selected",
                                systemImage: "opticaldisc",
                                description: Text("Import an operating-system installation ISO.")
                            )
                            Button("Import ISO", systemImage: "plus") {
                                showingImagePicker = true
                            }
                        }
                    }

                    Section("Emulator") {
                        Label("CPU engine not integrated", systemImage: "hourglass")
                            .foregroundStyle(.orange)
                        Text("The virtual machine configuration is saved, but it cannot boot until the no-JIT QEMU interpreter backend is integrated.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                ContentUnavailableView("Machine not found", systemImage: "desktopcomputer")
            }
        }
        .navigationTitle(machine?.name ?? "Virtual PC")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [.data],
            allowsMultipleSelection: false,
            onCompletion: handleImport
        )
        .alert("ISO import failed", isPresented: $showingImportError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importError ?? "Unknown error")
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            _ = try store.importBootImage(from: url, for: machineID)
        } catch {
            importError = error.localizedDescription
            showingImportError = true
        }
    }
}
