#!/usr/bin/env bash
# Runs INSIDE the container (invoked by the VS Code "Configure (CMake)" task).
# Detects the target from the container environment and delegates to the
# per-target configure script. Exposes compile_commands.json at the workspace
# root, which is where sourcekit-lsp looks for it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ -n "${PICO_SDK_PATH:-}" ] && [ -d "${PICO_SDK_PATH:-/nonexistent}" ]; then
    exec bash "$ROOT/scripts/configure-pico.sh"
elif [ -n "${IDF_PATH:-}" ] && [ -d "${IDF_PATH:-/nonexistent}" ]; then
    exec bash "$ROOT/scripts/configure-esp32.sh"
else
    echo "Could not detect target: neither PICO_SDK_PATH nor IDF_PATH is set." >&2
    echo "Are you running this inside the pico-dev or esp32-dev container?" >&2
    exit 1
fi
