#!/usr/bin/env bash
# HOST (macOS). Stops and removes the dev container.
set -euo pipefail
container rm -f pico-dev 2>/dev/null || true
echo "Stopped and removed 'pico-dev'."
