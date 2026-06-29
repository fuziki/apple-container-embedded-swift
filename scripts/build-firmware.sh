#!/usr/bin/env bash
# Runs INSIDE the container (invoked by the VS Code "Build firmware" task / build
# shortcut). Builds the firmware and copies artifacts to ./out.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Configure on first build (also generates compile_commands.json).
if [ ! -d "$ROOT/firmware/build" ]; then
    bash "$ROOT/scripts/configure.sh"
fi

cd "$ROOT/firmware"
cmake --build build

mkdir -p "$ROOT/out"
cp build/swift-app.uf2 "$ROOT/out/" 2>/dev/null || true
cp build/swift-app.elf "$ROOT/out/" 2>/dev/null || true

echo ""
echo "Firmware written to ./out:"
ls -la "$ROOT/out"
