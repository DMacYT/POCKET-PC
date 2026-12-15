# QEMU TCTI backend integration

## Selected implementation

The intended runtime is UTM's AArch64 TCTI backend, selected by QEMU's
`--enable-tcg-threaded-interpreter` configure option.

TCTI is a threaded-dispatch interpreter: QEMU translates guest instructions
into its internal TCG operation stream and dispatches through AArch64 gadget
sequences compiled into the QEMU binary at build time. It does **not** generate
new executable guest-code blocks at runtime like the conventional TCG JIT.
Those precompiled host instructions are part of the signed application binary;
they are not a JIT cache and must not be modified at runtime.

Pinned sources:
- UTM repository: https://github.com/utmapp/UTM
- UTM revision: `3d4b8d8cb1ce93a8b1a9610695c12487685f0c15`
- QEMU source: `utmapp/qemu` tag `v10.0.12-utm`
- QEMU archive: `qemu-10.0.12-utm.tar.xz`
- UTM build platform: `ios-tci`, host architecture `arm64`

The QEMU source documents the backend in `tcg/aarch64-tcti/README.md`.
It describes TCTI as an interpreter usable where writable/executable mappings
are unavailable. The build must select the AArch64 TCTI backend, not ordinary
AArch64 TCG code generation and not the slower generic TCI backend.

## iOS-specific constraints

- QEMU must run in-process on iOS; a normal child process is not the app architecture.
- The QEMU main loop must run on a dedicated worker, never the SwiftUI main thread.
- Hypervisor.framework is not used for x86 guest execution.
- TCTI is experimental and can be very slow; older DOS and Windows guests are the initial target.
- No StikJIT, writable-executable memory, runtime code generation, JIT entitlement, or JIT fallback.

## Current repository state

The Swift/C bridge and configuration serializer are scaffolding only. The C
implementation deliberately reports that the runtime is not linked. No VM boot
is claimed.

The current CI build is intentionally minimal and headless. It builds only
QEMU's core dependencies and the VNC server, excluding UTM's GUI, SPICE,
Vulkan, Mesa, ANGLE, and DirectX stacks. The resulting QEMU frameworks must
still be embedded with their required dependency frameworks before the app can
boot a guest.

## Acceptance checks

1. Build the `ios-tci` arm64 sysroot from the pinned UTM revision.
2. Confirm `CONFIG_TCG_THREADED_INTERPRETER` is enabled and generic
   `CONFIG_TCG_INTERPRETER` is not selected.
3. Confirm QEMU's generated TCTI gadget sources and x86/x86_64 softmmu
   frameworks exist and are arm64 device binaries.
4. Confirm the VNC backend is compiled in for the initial display path.
5. Audit the final linked app for JIT/runtime executable-memory mechanisms.
6. Run a small x86 guest on a physical iPhone and verify display, input,
   and virtual disk I/O.
