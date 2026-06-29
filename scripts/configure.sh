#!/usr/bin/env bash
# Runs INSIDE the container (invoked by the VS Code "Configure (CMake)" task).
# Configures the firmware and exposes compile_commands.json at the workspace
# root, which is where sourcekit-lsp looks for it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/firmware"

# Clear cached compiler detection so the toolchain file takes effect cleanly.
rm -f build/CMakeCache.txt

cmake -B build -G Ninja -S . \
    -D PICO_BOARD=pico \
    -D CMAKE_EXPORT_COMPILE_COMMANDS=ON \
    -D CMAKE_TOOLCHAIN_FILE="$PICO_SDK_PATH/cmake/preload/toolchains/pico_arm_cortex_m0plus_gcc.cmake"

# sourcekit-lsp / vscode-swift only reliably detect a CMake compile database when
# compile_commands.json sits at the opened-folder root. Symlink it there.
ln -sf firmware/build/compile_commands.json "$ROOT/compile_commands.json"

# Fix compile_commands.json for sourcekit-lsp:
# CMake emits Pico SDK compile definitions as plain swiftc -D flags, but swiftc
# treats -D as Swift compile conditions (not C preprocessor defines). Convert
# them to -Xcc -D so the clang frontend sees them when processing the bridging
# header. Without this, PICO_RP2040=1 etc. don't reach the C preprocessor,
# causing SDK headers to take wrong code paths (e.g. including RP2350-only files).
# Also remove aarch64 host implicit includes that conflict with arm-none-eabi headers.
python3 - <<'PYEOF'
import json, re

path = 'build/compile_commands.json'
with open(path) as f:
    db = json.load(f)

for entry in db:
    if not entry.get('file', '').endswith('.swift'):
        continue
    cmd = entry['command']
    cmd = re.sub(r' -D([A-Za-z_])', r' -Xcc -D\1', cmd)
    # Redirect sourcekit-lsp to the stub header. The real Pico SDK headers
    # require arm-none-eabi toolchain internals (__unused, accessctrl.h, etc.)
    # that the host aarch64 clang cannot process.
    cmd = cmd.replace(
        '-import-bridging-header /work/firmware/BridgingHeader.h',
        '-import-bridging-header /work/firmware/BridgingHeaderLSP.h'
    )
    entry['command'] = cmd

with open(path, 'w') as f:
    json.dump(db, f, indent=2)
PYEOF

echo "Configured. compile_commands.json linked at workspace root."
echo "If diagnostics don't update, reload the VS Code window once."
