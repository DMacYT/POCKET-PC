#!/bin/bash
set -euo pipefail

UTM_DIR="${1:-vendor/UTM}"
SYSROOT="${UTM_DIR}/sysroot-iOS-TCI-arm64"
BUILD_DIR="${UTM_DIR}/build-iOS-TCI-arm64"

if [[ ! -d "$SYSROOT" ]]; then
  echo "Missing TCTI sysroot: $SYSROOT" >&2
  exit 1
fi

if [[ ! -f "$BUILD_DIR/BUILD_SUCCESS" ]]; then
  echo "UTM dependency build did not create BUILD_SUCCESS." >&2
  exit 1
fi

echo "TCTI sysroot exists: $SYSROOT"
echo "Build marker exists: $BUILD_DIR/BUILD_SUCCESS"
find "$SYSROOT" -maxdepth 3 \( -name '*qemu*' -o -name 'libucontext*' \) -print | head -80

cat > "$UTM_DIR/POCKET-PC-build-provenance.txt" <<'EOF'
POCKET PC no-JIT QEMU build provenance
UTM repository: https://github.com/utmapp/UTM
UTM revision: 3d4b8d8cb1ce93a8b1a9610695c12487685f0c15
Platform: ios-tci
Host architecture: arm64
QEMU source archive: qemu-10.0.12-utm.tar.xz
Expected configure option on arm64: --enable-tcg-threaded-interpreter
This records the selected build path; it is not, by itself, a binary-level JIT audit.
EOF
