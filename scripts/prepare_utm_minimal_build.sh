#!/usr/bin/env bash
# Reduce the pinned UTM build to the dependencies needed by headless QEMU.
# This deliberately excludes UTM's GUI, SPICE, Vulkan, Mesa, ANGLE and DirectX stacks.
set -euo pipefail

UTM_SCRIPT="${1:-vendor/UTM/scripts/build_dependencies.sh}"
[[ -f "$UTM_SCRIPT" ]] || { echo "Missing UTM build script: $UTM_SCRIPT" >&2; exit 1; }

python3 - "$UTM_SCRIPT" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text()

start = source.index("build_qemu_dependencies () {")
end = source.index("\nbuild_spice_client () {", start)
minimal = """build_qemu_dependencies () {
    # Core libraries for QEMU system emulation only.
    build $FFI_SRC
    build $ICONV_SRC
    gl_cv_onwards_func_strchrnul=future build $GETTEXT_SRC --disable-java
    meson_build $GLIB_SRC -Dtests=false -Ddtrace=disabled
    build $GPG_ERROR_SRC
    build $GCRYPT_SRC
    build $PIXMAN_SRC
    build_openssl $OPENSSL_SRC
    # QEMU's iOS coroutine backend is explicitly libucontext.
    meson_build $LIBUCONTEXT_REPO -Ddefault_library=static -Dfreestanding=true
}
"""
source = source[:start] + minimal + source[end:]

old = """build_qemu_dependencies
build_spice_client
build_vulkan_drivers
build_d3d_drivers
fixup_all
remove_shared_gst_plugins # another hack...
"""
new = """build_qemu_dependencies
build $QEMU_DIR --cross-prefix="" $QEMU_PLATFORM_BUILD_FLAGS $QEMU_DEBUG_FLAGS --enable-vnc
fixup_all
"""
if old not in source:
    raise SystemExit("Could not find expected UTM build tail; refusing to patch an unknown revision")
source = source.replace(old, new, 1)
path.write_text(source)
PY

echo "Prepared minimal headless QEMU build; GUI/GPU/SPICE stacks are excluded."
grep -nE 'build_qemu_dependencies|enable-tcg-threaded-interpreter|enable-vnc|build_spice_client|build_vulkan_drivers|build_d3d_drivers' "$UTM_SCRIPT"
