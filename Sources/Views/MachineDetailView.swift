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
                            Button {
                                showingImagePicker = true
                            } label: {
                                Label("Replace installation image", systemImage: "arrow.triangle.2.circlepath")
                            }
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "opticaldisc")
                                    .font(.largeTitle)
                                    .foregroundStyle(.secondary)
                                Text("No ISO selected")
                                    .font(.headline)
                                Text("Import an operating-system installation ISO.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            Button {
                                showingImagePicker = true
                            } label: {
                                Label("Import ISO", systemImage: "plus")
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
                VStack(spacing: 10) {
                    Image(systemName: "desktopcomputer").font(.largeTitle)
                    Text("Machine not found").font(.headline)
                }
            }
        }
        .navigationTitle(machine?.name ?? "Virtual PC")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $showingImagePicker,
            allowedContentTypes: [UTType(filenameExtension: "iso") ?? .data],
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
