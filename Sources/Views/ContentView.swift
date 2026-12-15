import SwiftUI

struct ContentView: View {
    @StateObject private var store = VirtualMachineStore()
    @State private var showingCreateMachine = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.045, blue: 0.065)
                    .ignoresSafeArea()

                if store.machines.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(store.machines) { machine in
                            NavigationLink {
                                MachineDetailView(machineID: machine.id, store: store)
                            } label: {
                                MachineRow(machine: machine)
                            }
                            .listRowBackground(Color.white.opacity(0.045))
                        }
                        .onDelete(perform: store.deleteMachines)
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("POCKET PC")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingCreateMachine = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create virtual machine")
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    if !store.machines.isEmpty {
                        EditButton()
                    }
                }
            }
            .sheet(isPresented: $showingCreateMachine) {
                CreateMachineView { machine in
                    store.add(machine)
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

            Text("Create a virtual machine, configure its hardware and add an installation ISO.")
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
                Text(machine.bootImageName ?? "No installation image")
                    .font(.caption2)
                    .foregroundStyle(machine.bootImageName == nil ? .orange : .green)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 6)
    }
}
