#!/bin/bash
set -euo pipefail

UTM_DIR="${1:-vendor/UTM}"
SYSROOT="${UTM_DIR}/sysroot-iOS-TCI-arm64"
BUILD_DIR="${UTM_DIR}/build-iOS-TCI-arm64"
QEMU_DIR="${BUILD_DIR}/qemu-10.0.12-utm"

fail() {
  echo "QEMU TCTI BUILD VERIFICATION FAILED: $1" >&2
  exit 1
}

[[ -d "$SYSROOT" ]] || fail "missing TCTI sysroot: $SYSROOT"
[[ -f "$BUILD_DIR/BUILD_SUCCESS" ]] || fail "UTM dependency build did not create BUILD_SUCCESS"
[[ -f "$QEMU_DIR/config.log" ]] || fail "QEMU configure log is missing"

# The UTM build script must have selected the threaded interpreter explicitly.
grep -Fq -- "--enable-tcg-threaded-interpreter" "$QEMU_DIR/config.log" \
  || fail "QEMU configure log does not contain --enable-tcg-threaded-interpreter"

# These are the two guest CPU targets required by the app's x86 and x86_64 modes.
for target in i386 x86_64; do
  framework="$SYSROOT/Frameworks/qemu-${target}-softmmu.framework"
  binary="$framework/qemu-${target}-softmmu"
  [[ -d "$framework" ]] || fail "missing QEMU framework: $framework"
  [[ -s "$binary" ]] || fail "missing QEMU framework binary: $binary"
  lipo -verify_arch arm64 "$binary" >/dev/null 2>&1 \
    || fail "QEMU framework is not an arm64 device binary: $binary"
  echo "Verified arm64 QEMU framework: $framework"
done

# QEMU's coroutine implementation for this iOS TCTI build depends on libucontext.
[[ -d "$SYSROOT/Frameworks/ucontext.framework" || -d "$SYSROOT/Frameworks/libucontext.framework" ]] \
  || echo "NOTICE: libucontext is not packaged as a standalone framework; inspect QEMU link dependencies."

echo "TCTI sysroot exists: $SYSROOT"
echo "Build marker exists: $BUILD_DIR/BUILD_SUCCESS"
echo "Threaded interpreter configure flag verified."
find "$SYSROOT/Frameworks" -maxdepth 2 -type f -name 'qemu-*' -print

cat > "$UTM_DIR/POCKET-PC-build-provenance.txt" <<'EOF'
POCKET PC no-JIT QEMU build provenance
UTM repository: https://github.com/utmapp/UTM
UTM revision: 3d4b8d8cb1ce93a8b1a9610695c12487685f0c15
Platform: ios-tci
Host architecture: arm64
QEMU source archive: qemu-10.0.12-utm.tar.xz
Required configure option: --enable-tcg-threaded-interpreter
Required guest frameworks: qemu-i386-softmmu, qemu-x86_64-softmmu
This verifies the configure option and framework binaries. It is not, by itself, a complete binary-level JIT audit.
EOF
