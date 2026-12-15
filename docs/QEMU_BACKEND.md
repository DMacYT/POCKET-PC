# QEMU TCTI backend integration

## Selected implementation

The intended runtime is the iOS threaded TCG interpreter used by UTM SE, not upstream native-code-generating TCG.

Pinned UTM source revision:
- Repository: https://github.com/utmapp/UTM
- Revision: `3d4b8d8cb1ce93a8b1a9610695c12487685f0c15`

At this revision, UTM's dependency script selects the threaded interpreter for the `ios-tci` platform on arm64 using:

```sh
--enable-tcg-threaded-interpreter
```

The same source manifest pins the QEMU release archive to `qemu-10.0.12-utm.tar.xz`.

References:
- UTM architecture: https://github.com/utmapp/UTM/blob/main/Documentation/Architecture.md
- UTM build workflow: https://github.com/utmapp/UTM/blob/main/.github/workflows/build.yml
- UTM dependency build script: https://github.com/utmapp/UTM/blob/main/scripts/build_dependencies.sh
- UTM source manifest: https://github.com/utmapp/UTM/blob/main/patches/sources

## iOS-specific constraints

- QEMU must run in-process on iOS; spawning a normal child process is not an available app architecture.
- The QEMU main loop must be hosted on a dedicated pthread/worker, never the SwiftUI main thread.
- Hypervisor.framework is not available to ordinary iOS apps for this x86 guest use case.
- The TCTI interpreter is slower than JIT and may be unsuitable for newer Windows guests.
- The build must not enable StikJIT, executable-memory workarounds, or a JIT fallback.

## Current repository state

The Swift/C bridge contract and configuration serializer are scaffolding only. The C implementation deliberately reports that the runtime is not linked. No VM boot is claimed.

The next integration work is to package the iOS arm64 TCTI QEMU shared library and required dependencies, link them into the app, and replace the C stub with the in-process QEMU lifecycle implementation. Display, keyboard, mouse, and virtual disk I/O then need to be connected.

## Acceptance checks

1. Build the `ios-tci` arm64 sysroot from the pinned UTM revision.
2. Preserve build logs and the sysroot as CI artifacts.
3. Confirm the QEMU binary was built with the threaded interpreter option.
4. Audit linked symbols and executable memory behavior; do not rely on a filename or UI label as proof of no-JIT.
5. Run a tiny x86 guest on a physical iPhone and verify display, input, and storage.
