#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "NO-JIT AUDIT FAILED: $1" >&2
  exit 1
}

CONFIG="Sources/Engine/QEMUConfigurationBuilder.swift"
BRIDGE="Sources/Engine/POCKETQCEngine.c"
HEADER="Sources/Engine/POCKETQCEngine.h"

for file in "$CONFIG" "$BRIDGE" "$HEADER"; do
  [[ -s "$file" ]] || fail "missing or empty file: $file"
done

grep -Fq '"tcgInterpreter": "threaded"' "$CONFIG" || fail "threaded TCG interpreter is not selected"
grep -Fq '"acceleration": "tcg"' "$CONFIG" || fail "TCG software emulation is not selected"
grep -Fq '"jit": false' "$CONFIG" || fail "configuration does not explicitly disable JIT"
grep -Fq '#define POCKET_PC_QEMU_RUNTIME 0' "$BRIDGE" || fail "runtime stub must remain disabled until a real audited runtime is linked"

# Reject common executable-memory/JIT mechanisms in application engine sources.
if grep -RniE 'MAP_JIT|pthread_jit_write_protect_np|StikJIT|jitEnable|mach_vm_protect|PROT_EXEC' Sources/Engine; then
  fail "a JIT or executable-memory mechanism was found in engine sources"
fi

echo "NO-JIT SOURCE AUDIT PASSED"
echo "The app still uses an unavailable-backend stub; this audit does not claim QEMU is linked or bootable."
