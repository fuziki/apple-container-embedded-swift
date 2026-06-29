#!/usr/bin/env bash
# HOST (macOS). Builds the image, starts a long-running dev container with the
# repo mounted at /work, installs your SSH public key for root login, and prints
# the ~/.ssh/config block for VS Code Remote-SSH.
#
# Requires apple/container started:  container system start
set -euo pipefail

NAME="pico-dev"
IMAGE="embedded-swift-pico"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Persist VS Code Server (binary + installed extensions) across container
# recreations. Without this, /root/.vscode-server is wiped on every rebuild
# and Remote-SSH has to redownload the server + reinstall the Swift extension.
VSCODE_SERVER_DIR="$HOME/.cache/embedded-swift-pico/vscode-server"
mkdir -p "$VSCODE_SERVER_DIR"

# Find a host public key.
PUBKEY=""
for k in "$HOME/.ssh/id_ed25519.pub" "$HOME/.ssh/id_rsa.pub"; do
    [ -f "$k" ] && PUBKEY="$k" && break
done
if [ -z "$PUBKEY" ]; then
    echo "No SSH public key found. Create one first:  ssh-keygen -t ed25519"
    exit 1
fi

echo "Building image (cached after first run)…"
container build -t "$IMAGE" "$ROOT/container"

echo "Recreating container '$NAME'…"
container rm -f "$NAME" 2>/dev/null || true
container run -d --name "$NAME" \
    --volume "$ROOT:/work" \
    --volume "$VSCODE_SERVER_DIR:/root/.vscode-server" \
    "$IMAGE" sleep infinity >/dev/null

echo "Installing your public key for root login…"
container exec -i "$NAME" bash -c \
    'cat >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys' < "$PUBKEY"

cat <<EOF

✅ Container '$NAME' is running.

Add this block to ~/.ssh/config (once):

  Host $NAME
      HostName $NAME
      User root
      ProxyCommand container exec -i $NAME /usr/sbin/sshd -i
      StrictHostKeyChecking no
      UserKnownHostsFile /dev/null

Then in VS Code:
  1. Command Palette ▸ "Remote-SSH: Connect to Host…" ▸ $NAME
  2. Open folder /work
  3. Install the recommended "Swift" extension when prompted
  4. Run the "Configure (CMake)" task once, then reload the window
  5. Edit Sources/Application/Main.swift — diagnostics appear live
  6. Press the build shortcut (Cmd+Shift+B) ▸ produces ./out/swift-app.uf2
EOF
