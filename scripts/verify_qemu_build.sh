#!/usr/bin/env bash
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

# Verify the selected backend from QEMU's generated build configuration,
# rather than trusting only the configure command line.
CONFIG_HEADER="$(find "$QEMU_DIR" -name config-host.h -type f -print -quit)"
[[ -n "$CONFIG_HEADER" ]] || fail "QEMU config-host.h is missing"
grep -Eq '^#define CONFIG_TCG_THREADED_INTERPRETER 1$' "$CONFIG_HEADER" \
  || fail "QEMU did not select CONFIG_TCG_THREADED_INTERPRETER"
if grep -Eq '^#define CONFIG_TCG_INTERPRETER 1$' "$CONFIG_HEADER"; then
  fail "generic TCI was selected instead of the AArch64 threaded interpreter"
fi

grep -Fq -- "--enable-tcg-threaded-interpreter" "$QEMU_DIR/config.log" \
  || fail "QEMU configure log does not contain --enable-tcg-threaded-interpreter"

# The TCTI gadget generator must have run as part of the actual QEMU build.
GADGET_HEADER="$(find "$QEMU_DIR" -name tcti_gadgets.h -type f -print -quit)"
[[ -n "$GADGET_HEADER" && -s "$GADGET_HEADER" ]] \
  || fail "generated AArch64 TCTI gadget table is missing"

grep -Eq '^#define CONFIG_VNC 1$' "$CONFIG_HEADER" \
  || fail "QEMU VNC server was not compiled in"

# These are the QEMU shared frameworks UTM's launcher resolves by name.
for target in i386 x86_64; do
  framework="$SYSROOT/Frameworks/qemu-${target}-softmmu.framework"
  binary="$framework/qemu-${target}-softmmu"
  [[ -d "$framework" ]] || fail "missing QEMU framework: $framework"
  [[ -s "$binary" ]] || fail "missing QEMU framework binary: $binary"
  lipo -verify_arch arm64 "$binary" >/dev/null 2>&1 \
    || fail "QEMU framework is not an arm64 device binary: $binary"
  echo "Verified arm64 QEMU framework: $framework"
done

echo "TCTI backend, generated gadget table, VNC backend, and guest frameworks verified."
echo "This verifies build configuration and artifacts, not successful guest boot or a full runtime JIT audit."

cat > "$UTM_DIR/POCKET-PC-build-provenance.txt" <<'EOF'
POCKET PC no-runtime-JIT QEMU build provenance
UTM repository: https://github.com/utmapp/UTM
UTM revision: 3d4b8d8cb1ce93a8b1a9610695c12487685f0c15
QEMU repository: https://github.com/utmapp/qemu
QEMU tag: v10.0.12-utm
Platform: ios-tci
Host architecture: arm64
QEMU source archive: qemu-10.0.12-utm.tar.xz
Required configure option: --enable-tcg-threaded-interpreter
Required backend: CONFIG_TCG_THREADED_INTERPRETER
Required generated source: tcg/tcti_gadgets.h
Required display backend: VNC
Required guest frameworks: qemu-i386-softmmu, qemu-x86_64-softmmu
TCTI uses precompiled AArch64 gadget sequences with threaded dispatch; it does not JIT-compile guest code at runtime.
EOF
