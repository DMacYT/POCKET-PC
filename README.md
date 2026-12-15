# POCKET PC

A native iOS PC emulator frontend. The project is designed around **strict no-JIT execution**.

## Current status

The app foundation, persistent VM setup, ISO import, native bridge contract, QEMU configuration serializer, and a pinned UTM-SE TCTI build workflow are in the repository. The QEMU runtime is not yet linked into the app, so no guest operating system can boot yet.

## No-JIT architecture

The planned CPU backend is QEMU system emulation using its TCG threaded interpreter (TCTI/TCI), not the normal native-code-generating TCG backend. The interpreter avoids generating executable guest-code blocks at runtime. It is expected to be significantly slower than JIT and must be validated on a physical iPhone.

> The no-JIT requirement is a hard constraint. Do not add JIT, writable-executable memory, StikJIT, or optional JIT fallbacks.

## Planned milestones

1. SwiftUI application shell, machine configuration, persistence, and ISO import.
2. Build the pinned UTM-SE QEMU TCTI runtime for iOS arm64 (workflow added).
3. Link the runtime and replace the native C placeholder with the in-process QEMU lifecycle.
4. Add guest display, keyboard, touch mouse, and virtual storage.
5. Boot a small test Linux image on a physical iPhone.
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
