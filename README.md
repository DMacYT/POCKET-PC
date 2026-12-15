# POCKET PC

A native iOS PC emulator frontend. The project is designed around **strict no-runtime-JIT execution**.

## Current status

The app foundation, persistent VM setup, ISO import, native bridge contract, QEMU configuration serializer, and a minimal headless QEMU TCTI build workflow are in the repository. The QEMU runtime is not yet linked into the app, so no guest operating system can boot yet.

## No-JIT architecture

The planned CPU backend is QEMU's AArch64 **TCG Threaded Interpreter (TCTI)** from the pinned UTM/QEMU fork. TCTI dispatches through AArch64 gadget sequences compiled into the binary at build time; it does not generate executable guest-code blocks at runtime like conventional TCG JIT. The gadget code is part of the signed app binary and must never be generated or modified at runtime.

TCTI is experimental and may be very slow. It must be validated on a physical iPhone before making performance or compatibility claims.

> The no-runtime-JIT requirement is a hard constraint. Do not add StikJIT, writable-executable memory, runtime code generation, JIT entitlements, or JIT fallbacks.

## Planned milestones

1. SwiftUI application shell, machine configuration, persistence, and ISO import.
2. Build the pinned UTM/QEMU TCTI runtime for iOS arm64; the CI workflow builds a minimal headless configuration with VNC.
3. Embed the QEMU and dependency frameworks and replace the native C placeholder with the in-process QEMU lifecycle.
4. Add guest display, keyboard, touch mouse, and virtual storage.
5. Boot a small x86 guest on a physical iPhone.
6. Add legacy PC operating systems where practical (DOS, Windows 95/98/XP).

Windows 7 and newer are not initial targets. Compatibility and performance depend on the guest OS, CPU architecture, memory, and device.

## Development

Open `POCKET-PC.xcodeproj` in Xcode after generating it with XcodeGen:

```sh
brew install xcodegen
xcodegen generate
```

Build for the iOS Simulator:

```sh
xcodebuild -project POCKET-PC.xcodeproj -scheme POCKET-PC -destination 'generic/platform=iOS Simulator' build
```

A simulator build is only a UI/build check. It does not prove that the no-JIT QEMU runtime boots on a physical iPhone.

## Licensing

QEMU and its dependencies have separate licenses. Before bundling them in a distributable IPA, record exact source revisions, licenses, notices, and any required source-code offers.
