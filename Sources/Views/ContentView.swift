import SwiftUI

struct ContentView: View {
    @State private var machines: [VirtualMachineConfiguration] = []
    @State private var showingCreateMachine = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.045, blue: 0.065)
                    .ignoresSafeArea()

                if machines.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(machines) { machine in
                            MachineRow(machine: machine)
                                .listRowBackground(Color.white.opacity(0.045))
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("POCKET PC")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCreateMachine = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create virtual machine")
                }
            }
            .sheet(isPresented: $showingCreateMachine) {
                CreateMachineView { machine in
                    machines.append(machine)
                }
            }
        }
        .tint(.cyan)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Image(systemName: "desktopcomputer")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(.cyan)

            Text("Your virtual PC")
                .font(.title2.bold())

            Text("Create a virtual machine to get started. The no-JIT interpreter engine is not integrated yet.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 290)

            Button {
                showingCreateMachine = true
            } label: {
                Label("Create machine", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 13)
                    .background(.cyan, in: Capsule())
                    .foregroundStyle(.black)
            }
        }
        .padding(28)
    }
}

private struct MachineRow: View {
    let machine: VirtualMachineConfiguration

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "desktopcomputer")
                .font(.title2)
                .foregroundStyle(.cyan)
                .frame(width: 42, height: 42)
                .background(.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(machine.name).font(.headline)
                Text("\(machine.architecture.rawValue) • \(machine.memoryMiB) MB RAM • \(machine.cpuCores) CPU")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("NOT RUNNING")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.orange)
        }
        .padding(.vertical, 6)
    }
}
