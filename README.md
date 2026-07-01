# apple-container-embedded-swift

[日本語](README.ja.md)

Build microcontroller firmware with **Embedded Swift** inside **apple/container**
— without installing any toolchain on the host (macOS) — and edit it in
**VS Code** with real-time Swift + C-interface diagnostics.

Two targets are supported, side by side:

- **Raspberry Pi Pico (RP2040)** — flashed by dragging a `.uf2` onto the
  RPI-RP2 USB drive.
- **ESP32 RISC-V chips (ESP32-C3 / C6 / H2 / P4)** — flashed straight from the
  browser with [esp-web-tools](https://github.com/esphome/esp-web-tools) over
  Web Serial, no host tools required.

Everything builds inside a Linux container: Swift nightly, the Pico SDK or
ESP-IDF, the cross toolchains, sourcekit-lsp, CMake. The host stays clean. VS
Code connects over Remote-SSH and runs the editor server inside the container.

When flashed, the onboard LED blinks at 250 ms intervals on both boards.

> **Why no ESP32 / S2 / S3?** Embedded Swift only targets RISC-V Espressif
> chips. The Xtensa parts (ESP32, S2, S3) are unsupported because LLVM has no
> Xtensa backend.

> **Why flash from the browser instead of the container?** `apple/container`
> cannot pass a host USB device into the Linux VM (no native passthrough, and
> macOS has no usable USB/IP path as of 2026). esp-web-tools sidesteps this:
> the flasher runs in your Mac's browser and talks to USB directly, while the
> container only builds the binaries and serves them over HTTP.

---

## Prerequisites

You need these on your macOS host. Each step links to the relevant project if
you don't have it yet.

1. **apple/container** — the runtime that hosts the dev environment.
   <https://github.com/apple/container>
   ```bash
   container --version          # confirm it's installed
   container system start       # start the runtime (run once per boot)
   ```

2. **VS Code** with the **Remote-SSH** extension installed locally.
   <https://code.visualstudio.com/> · `ms-vscode-remote.remote-ssh`

3. **An SSH key pair** in `~/.ssh/`. Most users already have one. If not:
   ```bash
   ssh-keygen -t ed25519        # press Enter through the prompts
   ```
   The dev container will trust your public key (`~/.ssh/id_ed25519.pub`
   or `~/.ssh/id_rsa.pub`) for root login. Nothing leaves your machine.

4. **A board + USB cable**, for flashing later:
   - Pico: a Raspberry Pi Pico (RP2040).
   - ESP32: any RISC-V DevKit (e.g. ESP32-C3-DevKitM, ESP32-C6-DevKitC).
   - For ESP32 you also need **Chrome or Edge** (Web Serial). Not needed to
     build — you can produce the artifacts without hardware.

---

## Quick start

Pick your target. The two run independently — you can have both containers up
at the same time.

### Raspberry Pi Pico

```bash
git clone <this repo> apple-container-embedded-swift
cd apple-container-embedded-swift
bash scripts/start-dev-container.sh pico
```

Add the printed `~/.ssh/config` block (host `pico-dev`), then in VS Code:

1. Command Palette (`Cmd+Shift+P`) ▸ **Remote-SSH: Connect to Host…** ▸ `pico-dev`
2. **Open Folder** ▸ `/work`
3. Install the recommended **Swift** extension when prompted (it installs
   *inside the container*).
4. Run the **Configure (CMake)** task once, then reload the window.
5. Edit `Sources/Pico/Main.swift`. Build with `Cmd+Shift+B` → produces
   `./out/pico/swift-app.uf2`.
6. **Flash:** unplug the Pico, hold **BOOTSEL** while plugging it back in, and
   drag `./out/pico/swift-app.uf2` onto the **RPI-RP2** drive macOS mounts.

### ESP32 (C3 / C6)

```bash
bash scripts/start-dev-container.sh esp32
```

Add the printed `~/.ssh/config` block (host `esp32-dev`), then in VS Code:

1. Command Palette ▸ **Remote-SSH: Connect to Host…** ▸ `esp32-dev`
2. **Open Folder** ▸ `/work`
3. Install the recommended **Swift** extension when prompted.
4. Select the chip and configure once, from the container terminal:
   ```bash
   ESP32_TARGET=esp32c6 bash scripts/configure.sh   # or esp32c3 (default)
   ```
   Reload the window.
5. Edit `Sources/ESP32/Main.swift`. Build with `Cmd+Shift+B`:
   ```bash
   ESP32_TARGET=esp32c6 bash scripts/build-firmware.sh
   ```
   This produces `./out/esp32/*.bin`, copies them under `./www/firmware/`, and
   generates `./www/manifest.json` for esp-web-tools.
6. Start the web server (a VS Code task, or a terminal):
   ```bash
   bash scripts/serve-esp32.sh        # serves www/ on port 8000
   ```
   The `esp32-dev` container publishes port 8000 to the host.
7. **Flash:** open **http://localhost:8000** in Chrome/Edge, connect your
   board over USB, click **Install**, and pick the serial port. After flashing,
   choose **Logs & Console** in the dialog to watch `print()` output.

> The default chip is `esp32c3`. Set `ESP32_TARGET` to `esp32c3`, `esp32c6`,
> `esp32h2`, or `esp32p4`. It must match for both `configure` and
> `build-firmware` (it's baked into the build dir on first configure).

---

## Daily use

```bash
container system start                       # if not already running
bash scripts/start-dev-container.sh pico     # or esp32; idempotent (recreates)
```

Reconnect in VS Code, edit, `Cmd+Shift+B`, re-flash. To tear down:

```bash
bash scripts/stop-dev-container.sh pico      # or esp32, or no arg for both
```

---

## Customize the firmware

### Pico

Edit `Sources/Pico/Main.swift`:

```swift
@main
struct MainApp {
    static func main() { /* your code */ }
}
```

To call new Pico SDK C functions from Swift:

1. Add the SDK header to `firmware/pico/BridgingHeader.h`.
2. Add the same declarations to `firmware/pico/BridgingHeaderLSP.h` (the stub
   sourcekit-lsp uses — the real SDK headers need arm-none-eabi internals the
   host clang can't parse).
3. If the function lives in an unlinked Pico SDK library, add it to
   `target_link_libraries(...)` in `firmware/pico/CMakeLists.txt` and re-run
   `scripts/configure.sh`.

### ESP32

Edit `Sources/ESP32/Main.swift` (entry point is `@_cdecl("app_main")`, since
the ESP-IDF runtime calls a C-style `app_main`). To call new ESP-IDF C APIs:

1. Add the header to `firmware/esp32/main/BridgingHeader.h` (e.g.
   `#include "driver/ledc.h"`).
2. Add the providing component to `PRIV_REQUIRES` in
   `firmware/esp32/main/CMakeLists.txt` (e.g. `esp_driver_ledc`), then re-run
   `scripts/configure.sh`.

---

## Project layout

```
container/
  Dockerfile.pico              # image: Swift nightly + Pico SDK + cross GCC + sshd
  Dockerfile.esp32             # image: ESP-IDF + Swift nightly + sshd
firmware/
  pico/
    CMakeLists.txt             # CMake build for the RP2040 firmware
    BridgingHeader.h           # C declarations exposed to Swift (firmware build)
    BridgingHeaderLSP.h        # stub version of the above for sourcekit-lsp
  esp32/
    CMakeLists.txt             # top-level ESP-IDF project
    main/
      CMakeLists.txt           # registers the Swift sources via idf_swift
      BridgingHeader.h         # ESP-IDF C declarations exposed to Swift
      idf_component.yml        # pulls in espressif/idf_swift
Sources/
  Pico/Main.swift              # Pico firmware (Embedded Swift)
  ESP32/Main.swift             # ESP32 firmware entry point (Embedded Swift)
  ESP32/Led.swift              # GPIO LED wrapper over ESP-IDF
www/
  index.html                  # esp-web-tools page (loads from CDN)
  manifest.json                # generated by the ESP32 build
  firmware/                    # generated .bin files (served to the browser)
scripts/
  start-dev-container.sh       # host: build image, run container, install SSH key
  stop-dev-container.sh        # host: stop & remove container(s)
  configure.sh                 # container: dispatch -> configure-{pico,esp32}.sh
  configure-pico.sh            # container: CMake configure (Pico)
  configure-esp32.sh           # container: idf.py set-target + reconfigure
  build-firmware.sh            # container: dispatch -> build-firmware-{pico,esp32}.sh
  build-firmware-pico.sh       # container: build, copy .uf2 to ./out/pico
  build-firmware-esp32.sh      # container: idf.py build, generate manifest + bins
  serve-esp32.sh               # container: serve www/ on port 8000
```

The `configure.sh` and `build-firmware.sh` entry points auto-detect the target
from the container environment (`PICO_SDK_PATH` vs `IDF_PATH`), so the VS Code
build shortcut works unchanged in either container.

---

## Troubleshooting

**`container: command not found`** — install apple/container, then
`container system start`.

**`No SSH public key found`** — run `ssh-keygen -t ed25519` and re-run the
start script.

**"Could not establish connection to pico-dev / esp32-dev"** — confirm the
`~/.ssh/config` block is present and the container is running (`container ls`).

**Swift diagnostics don't appear** — check the Extensions sidebar shows the
Swift extension installed *in SSH: pico-dev / esp32-dev*. Then run
**Developer: Reload Window**.

**ESP32: the browser can't reach http://localhost:8000** — make sure the
container was started with the `esp32` target (it publishes port 8000) and that
`scripts/serve-esp32.sh` is running.

**ESP32: "Web Serial not supported"** — use Chrome or Edge. Firefox and Safari
don't implement Web Serial.

**ESP32: build can't find `idf_swift`** — the first `configure`/`build` needs
network access to fetch the managed component; check connectivity and re-run.

**Pico: `error: 'hardware/foo.h' file not found` in sourcekit-lsp only (build
succeeds)** — sourcekit-lsp uses `BridgingHeaderLSP.h`, not the real SDK
headers. Add the C declarations you need to the stub header.

**Container loses installed extensions after rebuild** — extensions live in
`/root/.vscode-server`, mounted to `~/.cache/embedded-swift-<target>/vscode-server`
on the host. Delete that directory to fully reset extension state.
