#!/usr/bin/env bash
# Runs INSIDE the esp32-dev container (invoked by the VS Code "Serve firmware
# (ESP32)" task). Serves the www/ directory (esp-web-tools page + firmware +
# manifest.json) over HTTP on port 8000.
#
# The esp32-dev container publishes 8000 to the host, so on macOS you open
# http://localhost:8000 in Chrome/Edge. esp-web-tools runs in the BROWSER and
# talks to the USB-connected board over the Web Serial API — the container
# never touches USB. localhost is a Web-Serial "secure context", so plain HTTP
# is fine (no HTTPS needed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WWW="$ROOT/www"

if [ ! -f "$WWW/manifest.json" ]; then
    echo "www/manifest.json not found. Build the firmware first:" >&2
    echo "  bash scripts/build-firmware.sh   (or Cmd+Shift+B in VS Code)" >&2
    exit 1
fi

PORT="${PORT:-8000}"
echo "Serving $WWW at http://localhost:$PORT  (Ctrl+C to stop)"
echo "Open it in Chrome or Edge, then click INSTALL to flash over Web Serial."
cd "$WWW"
exec python3 -m http.server "$PORT" --bind 0.0.0.0
