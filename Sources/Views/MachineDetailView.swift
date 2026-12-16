import SwiftUI
import UniformTypeIdentifiers

struct MachineDetailView: View {
    let machineID: UUID
    @ObservedObject var store: VirtualMachineStore

    @State private var showingImagePicker = false
    @State private var importError: String?
    @State private var showingImportError = false
    @State private var launchError: String?
    @State private var showingLaunchError = false
    @State private var isLaunching = false
    @State private var activeEngine: NoJITEmulatorEngine?
    @State private var showingDisplay = false

    private var machine: VirtualMachineConfiguration? {
        store.machine(id: machineID)
    }

    var body: some View {
        Group {
            if let machine {
                machineForm(for: machine)
            } else {
                missingMachineView
            }
        }
        .navigationTitle(machine?.name ?? "Virtual PC")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showingDisplay, onDismiss: stopMachine) {
            if let machine {
                EmulatorDisplayView(machineName: machine.name)
                    .ignoresSafeArea()
            }
        }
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
        .alert("Cannot start PC", isPresented: $showingLaunchError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(launchError ?? "The emulator backend is unavailable.")
        }
    }

    private func machineForm(for machine: VirtualMachineConfiguration) -> some View {
        Form {
            hardwareSection(for: machine)
            bootMediaSection(for: machine)
            diskSection(for: machine)
            startSection(for: machine)
        }
    }

    private var missingMachineView: some View {
        VStack(spacing: 10) {
            Image(systemName: "desktopcomputer")
                .font(.largeTitle)
            Text("Machine not found")
                .font(.headline)
        }
    }

    private func hardwareSection(for machine: VirtualMachineConfiguration) -> some View {
        Section("Virtual hardware") {
            LabeledContent("Architecture", value: machine.architecture.rawValue)
            LabeledContent("Memory", value: "\(machine.memoryMiB) MB")
            LabeledContent("CPU cores", value: "\(machine.cpuCores)")
            LabeledContent("Virtual disk", value: "\(machine.diskSizeGiB) GB")
        }
    }

    private func bootMediaSection(for machine: VirtualMachineConfiguration) -> some View {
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
    }

    private func diskSection(for machine: VirtualMachineConfiguration) -> some View {
        Section("Virtual hard disk") {
            Label(diskDescription(for: machine), systemImage: "externaldrive")
                .font(.footnote)
                .foregroundStyle(machine.virtualDiskName == nil ? Color.secondary : Color.green)
            Text("The disk is stored inside the app and persists between sessions.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func startSection(for machine: VirtualMachineConfiguration) -> some View {
        Section("Start virtual machine") {
            Button(action: { startMachine(machine) }) {
                HStack {
                    if isLaunching {
                        ProgressView()
                    } else {
                        Image(systemName: "play.fill")
                    }
                    Text(isLaunching ? "Preparing..." : "Start PC")
                }
            }
            .disabled(isLaunching || machine.bootImageName == nil)

            backendStatusView

            Text("The app will only start a guest after the audited no-JIT QEMU TCTI runtime is linked.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var backendStatusView: some View {
        let linked = QEMUBackendStatus.isLinked
        return Label(
            QEMUBackendStatus.description,
            systemImage: linked ? "checkmark.circle" : "exclamationmark.triangle"
        )
        .font(.footnote)
        .foregroundStyle(linked ? Color.green : Color.orange)
    }

    private func diskDescription(for machine: VirtualMachineConfiguration) -> String {
        if let diskName = machine.virtualDiskName {
            return diskName
        }
        return "\(machine.diskSizeGiB) GB disk will be created on first start"
    }

    private func startMachine(_ machine: VirtualMachineConfiguration) {
        guard let imageURL = store.bootImageURL(for: machine) else {
            launchError = "Import an ISO first."
            showingLaunchError = true
            return
        }

        isLaunching = true
        Task {
            let engine = NoJITEmulatorEngine()
            activeEngine = engine
            do {
                let diskURL = try store.ensureVirtualDisk(for: machine.id)
                try await engine.start(
                    configuration: machine,
                    bootImageURL: imageURL,
                    diskImageURL: diskURL
                )
                showingDisplay = true
            } catch {
                activeEngine = nil
                launchError = error.localizedDescription
                showingLaunchError = true
            }
            isLaunching = false
        }
    }

    private func stopMachine() {
        guard let engine = activeEngine else { return }
        Task {
            await engine.stop()
            activeEngine = nil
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
