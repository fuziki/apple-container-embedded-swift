#!/usr/bin/env bash
# HOST (macOS). Stops and removes a dev container.
#
# Usage:
#   bash scripts/stop-dev-container.sh pico    # stop the Pico container
#   bash scripts/stop-dev-container.sh esp32   # stop the ESP32 container
#   bash scripts/stop-dev-container.sh         # stop both
set -euo pipefail

stop_one() {
    local name="$1"
    if container rm -f "$name" 2>/dev/null; then
        echo "Stopped and removed '$name'."
    else
        echo "'$name' was not running."
    fi
}

case "${1:-}" in
    pico)  stop_one pico-dev ;;
    esp32) stop_one esp32-dev ;;
    "")    stop_one pico-dev; stop_one esp32-dev ;;
    *)
        echo "Usage: bash scripts/stop-dev-container.sh [pico|esp32]" >&2
        exit 1
        ;;
esac
