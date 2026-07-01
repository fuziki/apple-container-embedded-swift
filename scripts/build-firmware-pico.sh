#!/usr/bin/env bash
# Runs INSIDE the pico-dev container. Builds the Pico firmware and copies
# artifacts to ./out/pico.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Configure on first build (also generates compile_commands.json).
if [ ! -d "$ROOT/firmware/pico/build" ]; then
    bash "$ROOT/scripts/configure-pico.sh"
fi

cd "$ROOT/firmware/pico"
cmake --build build

mkdir -p "$ROOT/out/pico"
cp build/swift-app.uf2 "$ROOT/out/pico/" 2>/dev/null || true
cp build/swift-app.elf "$ROOT/out/pico/" 2>/dev/null || true

echo ""
echo "Firmware written to ./out/pico:"
ls -la "$ROOT/out/pico"
echo ""
echo "Flash: hold BOOTSEL, plug in the Pico, drag swift-app.uf2 onto RPI-RP2."
