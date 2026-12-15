# Development roadmap

## Milestone 1 — App foundation

- [x] SwiftUI app entry point
- [x] Virtual machine configuration model
- [x] Create and persist multiple virtual machines
- [x] Import and copy installation images into app storage
- [x] Engine abstraction with an honest unavailable state
- [x] Placeholder guest display surface
- [ ] Generate and compile the Xcode project on macOS

## Milestone 2 — No-runtime-JIT QEMU TCTI build

- [x] Select and pin UTM/QEMU revisions with the AArch64 TCTI backend
- [x] Audit upstream backend selection and TCTI gadget-generation design
- [x] Add a minimal headless iOS arm64 build workflow
- [ ] Complete the cross-compile and verify the produced frameworks
- [ ] Confirm the generated build selects CONFIG_TCG_THREADED_INTERPRETER
- [ ] Audit the final linked app for runtime executable-memory/JIT mechanisms
- [ ] Record all third-party licenses and notices
- [x] Add C/Swift native bridge contract (placeholder only; QEMU is not linked)

## Milestone 3 — First boot

- [ ] Embed QEMU and all required dependency frameworks in the iOS app
- [ ] Start QEMU on a dedicated worker and handle its lifecycle
- [ ] Boot a tiny x86 guest using TCTI
- [ ] Render guest display through the VNC framebuffer path
- [ ] Implement touch mouse and on-screen keyboard
- [x] Create and persist a sparse raw virtual disk file
- [ ] Connect virtual disk I/O to QEMU and persist machine runtime state
- [ ] Test pause/resume and backgrounding on physical hardware

## Milestone 4 — Legacy PC compatibility

- [ ] DOS
- [ ] FreeDOS
- [ ] Windows 95 / 98 (subject to compatibility testing)
- [ ] Windows XP (subject to performance testing)

Newer Windows versions are not promised. Performance on an iPhone without runtime JIT may be very limited.
