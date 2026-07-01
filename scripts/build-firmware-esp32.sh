#!/usr/bin/env bash
# Runs INSIDE the esp32-dev container. Builds the ESP32 firmware with idf.py,
# then assembles a flat set of binaries plus an esp-web-tools manifest.json
# under ./out/esp32 and ./www so the browser flasher can pick them up.
#
# Select the chip with ESP32_TARGET (default esp32c3). RISC-V chips only.
set -euo pipefail

ESP32_TARGET="${ESP32_TARGET:-esp32c3}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Make idf.py + swiftc available even in a non-login shell.
if [ -f "$IDF_PATH/export.sh" ]; then
    # shellcheck disable=SC1091
    . "$IDF_PATH/export.sh" >/dev/null 2>&1 || true
fi
export PATH=/opt/swift/usr/bin:$PATH

cd "$ROOT/firmware/esp32"

# Configure on first build (sets target, fetches idf_swift, makes compile DB).
if [ ! -f "build/flasher_args.json" ] || [ ! -f "sdkconfig" ]; then
    ESP32_TARGET="$ESP32_TARGET" bash "$ROOT/scripts/configure-esp32.sh"
fi

idf.py build

# --- Assemble esp-web-tools assets -------------------------------------------
# esp-web-tools wants a manifest.json that lists, per chipFamily, the parts to
# flash with their offsets. We read the authoritative offsets/files from the
# build's flasher_args.json so this stays correct even if the partition layout
# changes.
OUT="$ROOT/out/esp32"
WWW="$ROOT/www"
mkdir -p "$OUT" "$WWW/firmware"

ROOT="$ROOT" python3 - "$ESP32_TARGET" <<'PYEOF'
import json, os, sys, shutil

target = sys.argv[1]

# Map idf target -> esp-web-tools chipFamily string.
CHIP_FAMILY = {
    "esp32c3": "ESP32-C3",
    "esp32c6": "ESP32-C6",
    "esp32h2": "ESP32-H2",
    "esp32p4": "ESP32-P4",
}
chip_family = CHIP_FAMILY.get(target, target.upper())

build_dir = "build"
with open(os.path.join(build_dir, "flasher_args.json")) as f:
    fargs = json.load(f)

root = os.environ.get("ROOT") or os.path.abspath("../..")
out_dir = os.path.join(root, "out", "esp32")
www_fw_dir = os.path.join(root, "www", "firmware")
os.makedirs(out_dir, exist_ok=True)
os.makedirs(www_fw_dir, exist_ok=True)

# flash_files maps offset(hex string) -> path relative to build dir.
parts = []
for offset, relpath in fargs["flash_files"].items():
    src = os.path.join(build_dir, relpath)
    flat_name = os.path.basename(relpath)
    # Copy into both out/esp32 (inspection) and www/firmware (served).
    shutil.copy(src, os.path.join(out_dir, flat_name))
    shutil.copy(src, os.path.join(www_fw_dir, flat_name))
    parts.append({"path": f"firmware/{flat_name}", "offset": int(offset, 16)})

# esp-web-tools applies parts in array order; sort by offset for clarity.
parts.sort(key=lambda p: p["offset"])

manifest = {
    "name": "Embedded Swift Firmware",
    "version": "1.0.0",
    "new_install_prompt_erase": True,
    "builds": [
        {
            "chipFamily": chip_family,
            "parts": parts,
        }
    ],
}

manifest_path = os.path.join(root, "www", "manifest.json")
with open(manifest_path, "w") as f:
    json.dump(manifest, f, indent=2)

print(f"chipFamily : {chip_family}")
print(f"parts      :")
for p in parts:
    print(f"  0x{p['offset']:06x}  {p['path']}")
print(f"manifest   : www/manifest.json")
PYEOF

echo ""
echo "ESP32 firmware ($ESP32_TARGET) assembled:"
echo "  binaries  -> out/esp32/  and  www/firmware/"
echo "  manifest  -> www/manifest.json"
echo ""
echo "Next: run the 'Serve firmware (ESP32)' task (or: bash scripts/serve-esp32.sh),"
echo "then open http://localhost:8000 in Chrome/Edge and click INSTALL."
