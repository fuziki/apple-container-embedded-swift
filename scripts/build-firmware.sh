#!/usr/bin/env bash
# Runs INSIDE the container (invoked by the VS Code "Build firmware" task / build
# shortcut). Detects the target and delegates to the per-target build script.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ -n "${PICO_SDK_PATH:-}" ] && [ -d "${PICO_SDK_PATH:-/nonexistent}" ]; then
    exec bash "$ROOT/scripts/build-firmware-pico.sh"
elif [ -n "${IDF_PATH:-}" ] && [ -d "${IDF_PATH:-/nonexistent}" ]; then
    exec bash "$ROOT/scripts/build-firmware-esp32.sh"
else
    echo "Could not detect target: neither PICO_SDK_PATH nor IDF_PATH is set." >&2
    exit 1
fi
