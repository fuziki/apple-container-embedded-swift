#!/usr/bin/env bash
# Runs INSIDE the esp32-dev container. Sets the chip target, runs idf.py
# reconfigure (which downloads the idf_swift component and generates
# compile_commands.json), and links the compile DB at the workspace root.
#
# Select the chip with ESP32_TARGET (default esp32c3). RISC-V chips only:
#   esp32c3 (default), esp32c6, esp32h2, esp32p4
# Xtensa chips (esp32, esp32s2, esp32s3) are NOT supported by Embedded Swift.
set -euo pipefail

ESP32_TARGET="${ESP32_TARGET:-esp32c3}"
case "$ESP32_TARGET" in
    esp32c3|esp32c6|esp32h2|esp32p4) ;;
    esp32|esp32s2|esp32s3)
        echo "Error: '$ESP32_TARGET' is an Xtensa chip, which Embedded Swift does not support." >&2
        echo "Use a RISC-V chip: esp32c3, esp32c6, esp32h2, or esp32p4." >&2
        exit 1
        ;;
    *)
        echo "Error: unknown ESP32_TARGET '$ESP32_TARGET'." >&2
        echo "Use one of: esp32c3, esp32c6, esp32h2, esp32p4." >&2
        exit 1
        ;;
esac

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Make idf.py + swiftc available even in a non-login shell.
if [ -f "$IDF_PATH/export.sh" ]; then
    # shellcheck disable=SC1091
    . "$IDF_PATH/export.sh" >/dev/null 2>&1 || true
fi
export PATH=/opt/swift/usr/bin:$PATH

cd "$ROOT/firmware/esp32"

echo "Setting target to $ESP32_TARGET…"
idf.py set-target "$ESP32_TARGET"

# reconfigure regenerates the build files (and compile_commands.json) without a
# full build, and fetches the idf_swift managed component on first run.
idf.py reconfigure

# Link the compile DB at the workspace root for sourcekit-lsp.
ln -sf firmware/esp32/build/compile_commands.json "$ROOT/compile_commands.json"

echo "Configured (ESP32 / $ESP32_TARGET). compile_commands.json linked at workspace root."
echo "If diagnostics don't update, reload the VS Code window once."
