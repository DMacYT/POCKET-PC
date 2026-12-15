import SwiftUI

struct EmulatorDisplayView: View {
    let machineName: String

    var body: some View {
        ZStack {
            Color.black
            VStack(spacing: 14) {
                Image(systemName: "desktopcomputer")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(.cyan)
                Text(machineName)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("DISPLAY NOT CONNECTED")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(.orange)
                Text("The guest framebuffer will appear here after the emulator backend is ready.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 260)
            }
            .padding()
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}
