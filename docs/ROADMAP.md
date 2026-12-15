# Development roadmap

## Milestone 1 — App foundation

- [x] SwiftUI app entry point
- [x] Virtual machine configuration model
- [x] Create and persist multiple virtual machines
- [x] Import and copy installation images into app storage
- [x] Engine abstraction with an honest unavailable state
- [x] Placeholder guest display surface
- [ ] Generate and compile the Xcode project on macOS

## Milestone 2 — No-JIT QEMU research and build

- [ ] Select and pin an upstream/fork revision with a maintained interpreter backend
- [ ] Audit configure flags and generated build files
- [ ] Cross-compile QEMU system emulation for iOS arm64
- [ ] Confirm no executable-code cache/JIT path is compiled or invoked
- [ ] Record all third-party licenses and notices
- [x] Add C/Swift native bridge contract (placeholder only; QEMU is not linked)

## Milestone 3 — First boot

- [ ] Boot a tiny x86 guest using the interpreter
- [ ] Render guest framebuffer
- [ ] Implement touch mouse and on-screen keyboard
- [x] Create and persist a sparse raw virtual disk file
- [ ] Connect virtual disk I/O to QEMU and persist machine runtime state
- [ ] Test pause/resume and backgrounding on physical hardware

## Milestone 4 — Legacy PC compatibility

- [ ] DOS
- [ ] FreeDOS
- [ ] Windows 95 / 98 (subject to compatibility testing)
- [ ] Windows XP (subject to performance testing)

Newer Windows versions are not promised. Performance on an iPhone without JIT may be very limited.
