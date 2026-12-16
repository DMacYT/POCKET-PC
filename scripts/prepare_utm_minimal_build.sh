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

# UTM's generic build() helper must consume a directory argument before
# forwarding the remaining arguments to configure (URL inputs already do so).
old_build = '''    if [ -d "$1" ]; then
        DIR="$1"
        NAME="$(basename "$DIR")"
    else
'''
new_build = '''    if [ -d "$1" ]; then
        DIR="$1"
        NAME="$(basename "$DIR")"
        shift 1
    else
'''
if old_build not in source:
    raise SystemExit("Could not find expected upstream build() helper")
source = source.replace(old_build, new_build, 1)

# ios-tci is an interpreter-only target here; do not enable UTM's private
# Hypervisor.framework path or rely on its private entitlements.
old_tci = '''    *-tci )
        if [ "$ARCH" == "arm64" ]; then
# The later iOS SDK selection block resets HVF_FLAGS for all device builds.
# Override it again inside the final TCI flag selection so the generated QEMU
# configure command cannot enable Apple's private Hypervisor.framework path.
old_tci_flags = '''    *-tci )
        if [ "$ARCH" == "arm64" ]; then
            TCI_BUILD_FLAGS='''
new_tci_flags = '''    *-tci )
        HVF_FLAGS="--disable-hvf"
        if [ "$ARCH" == "arm64" ]; then
            TCI_BUILD_FLAGS='''

if old_tci_flags not in source:
    raise SystemExit("Could not find final TCI flag block")
source = source.replace(old_tci_flags, new_tci_flags, 1)
'''
new_tci = '''    *-tci )
        HVF_FLAGS="--disable-hvf"
        if [ "$ARCH" == "arm64" ]; then
'''
if old_tci not in source:
    raise SystemExit("Could not find expected ios-tci platform block")
source = source.replace(old_tci, new_tci, 1)

# The upstream preflight also requires GPU-stack tools that this headless build
# intentionally does not compile or link.
check_start = source.index("check_env () {")
check_end = source.index("\n}\n", check_start) + 3
check = source[check_start:check_end]
check = "\n".join(
    line for line in check.split("\n")
    if not any(token in line for token in (
        "brew --prefix llvm",
        "brew --prefix spirv-llvm-translator",
        "brew --prefix libxcb",
        "brew --prefix libxrandr",
    ))
)
source = source[:check_start] + check + source[check_end:]

# Python 3.12+ removed stdlib distutils; setuptools still ships its compatibility copy.
source = source.replace(
    'python_module_test () {\n    python3 -c "import $1"\n}',
    'python_module_test () {\n    if [ "$1" = "distutils" ]; then\n        python3 -c "import setuptools; import setuptools._distutils"\n    else\n        python3 -c "import $1"\n    fi\n}'
)

# Limit source downloads/clones to the actual headless QEMU dependency graph.
download_start = source.index("download_all () {")
download_end = source.index("\ncopy_private_headers() {", download_start)
minimal_downloads = """download_all () {
    [ -d "$BUILD_DIR" ] || mkdir -p "$BUILD_DIR"
    download $PKG_CONFIG_SRC
    download $FFI_SRC
    download $ICONV_SRC
    download $GETTEXT_SRC
    download $GLIB_SRC
    download $GPG_ERROR_SRC
    download $GCRYPT_SRC
    download $PIXMAN_SRC
    download $OPENSSL_SRC
    download $QEMU_SRC
    clone $LIBUCONTEXT_REPO $LIBUCONTEXT_COMMIT "$LIBUCONTEXT_SUBDIRS"
}
"""
source = source[:download_start] + minimal_downloads + source[download_end:]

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
build $QEMU_DIR --cross-prefix="" $QEMU_PLATFORM_BUILD_FLAGS $QEMU_DEBUG_FLAGS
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
