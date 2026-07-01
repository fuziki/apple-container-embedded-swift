#!/usr/bin/env bash
# HOST (macOS). Builds the image, starts a long-running dev container with the
# repo mounted at /work, installs your SSH public key for root login, and prints
# the ~/.ssh/config block for VS Code Remote-SSH.
#
# Usage:
#   bash scripts/start-dev-container.sh pico     # Raspberry Pi Pico (RP2040)
#   bash scripts/start-dev-container.sh esp32    # ESP32-C3 / ESP32-C6
#
# Pico and ESP32 use separate images, container names, and SSH hosts, so you
# can run both side by side. Requires apple/container started:
#   container system start
set -euo pipefail

TARGET="${1:-}"
case "$TARGET" in
    pico)
        NAME="pico-dev"
        IMAGE="embedded-swift-pico"
        DOCKERFILE="Dockerfile.pico"
        EXTRA_RUN_ARGS=()
        ;;
    esp32)
        NAME="esp32-dev"
        IMAGE="embedded-swift-esp32"
        DOCKERFILE="Dockerfile.esp32"
        # Publish the firmware web server port to the host so the browser can
        # reach esp-web-tools at http://localhost:8000 (see scripts/serve-esp32.sh).
        EXTRA_RUN_ARGS=(--publish 8000:8000)
        ;;
    *)
        echo "Usage: bash scripts/start-dev-container.sh <pico|esp32>" >&2
        echo "  pico  - Raspberry Pi Pico (RP2040), flash via UF2 drag-and-drop" >&2
        echo "  esp32 - ESP32-C3 / ESP32-C6, flash via esp-web-tools in the browser" >&2
        exit 1
        ;;
esac

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Persist VS Code Server (binary + installed extensions) across container
# recreations, per target. Without this, /root/.vscode-server is wiped on every
# rebuild and Remote-SSH has to redownload the server + reinstall extensions.
VSCODE_SERVER_DIR="$HOME/.cache/embedded-swift-${TARGET}/vscode-server"
mkdir -p "$VSCODE_SERVER_DIR"

# ESP32 only: persist the IDF component manager cache so the (slow) first build
# and component downloads survive container recreation.
CACHE_MOUNTS=()
if [ "$TARGET" = "esp32" ]; then
    IDF_CACHE_DIR="$HOME/.cache/embedded-swift-esp32/Espressif"
    mkdir -p "$IDF_CACHE_DIR"
    CACHE_MOUNTS+=(--volume "$IDF_CACHE_DIR:/root/.cache/Espressif")
fi

# Find a host public key.
PUBKEY=""
for k in "$HOME/.ssh/id_ed25519.pub" "$HOME/.ssh/id_rsa.pub"; do
    [ -f "$k" ] && PUBKEY="$k" && break
done
if [ -z "$PUBKEY" ]; then
    echo "No SSH public key found. Create one first:  ssh-keygen -t ed25519"
    exit 1
fi

echo "Building image '$IMAGE' (cached after first run)…"
container build -t "$IMAGE" -f "$ROOT/container/$DOCKERFILE" "$ROOT/container"

echo "Recreating container '$NAME'…"
container rm -f "$NAME" 2>/dev/null || true
container run -d --name "$NAME" \
    --volume "$ROOT:/work" \
    --volume "$VSCODE_SERVER_DIR:/root/.vscode-server" \
    "${CACHE_MOUNTS[@]}" \
    "${EXTRA_RUN_ARGS[@]}" \
    "$IMAGE" sleep infinity >/dev/null

echo "Installing your public key for root login…"
container exec -i "$NAME" bash -c \
    'cat >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys' < "$PUBKEY"

cat <<EOF

OK Container '$NAME' is running (target: $TARGET).

Add this block to ~/.ssh/config (once):

  Host $NAME
      HostName $NAME
      User root
      ProxyCommand container exec -i $NAME /usr/sbin/sshd -i
      StrictHostKeyChecking no
      UserKnownHostsFile /dev/null

Then in VS Code:
  1. Command Palette > "Remote-SSH: Connect to Host..." > $NAME
  2. Open folder /work
  3. Install the recommended "Swift" extension when prompted
  4. Run the "Configure (CMake)" task once, then reload the window
EOF

if [ "$TARGET" = "pico" ]; then
cat <<'EOF'
  5. Edit Sources/Pico/Main.swift - diagnostics appear live
  6. Press the build shortcut (Cmd+Shift+B) > produces ./out/pico/swift-app.uf2
  7. Flash: hold BOOTSEL, plug in the Pico, drag the .uf2 onto the RPI-RP2 drive
EOF
else
cat <<'EOF'
  5. Edit Sources/ESP32/Main.swift - diagnostics appear live
  6. Press the build shortcut (Cmd+Shift+B) > produces ./out/esp32/ + manifest.json
  7. Run the "Serve firmware (ESP32)" task, then open http://localhost:8000
     in Chrome/Edge and click INSTALL to flash over Web Serial.

  Tip: select the chip before the first build, e.g.
     ESP32_TARGET=esp32c6 bash scripts/build-firmware.sh
  (defaults to esp32c3; also accepts esp32c6, esp32h2, esp32p4)
EOF
fi
