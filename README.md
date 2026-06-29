# apple-container-embedded-swift

[日本語](README.ja.md)

Build Raspberry Pi Pico (RP2040) firmware with **Embedded Swift** inside
**apple/container** — without installing any toolchain on the host (macOS) —
and edit it in **VS Code** with real-time Swift + C-interface diagnostics.

Everything runs inside a Linux container: Swift nightly, the Pico SDK,
arm-none-eabi-gcc, sourcekit-lsp, CMake. The host stays clean. VS Code
connects over Remote-SSH and runs the editor server inside the container.

When you flash the resulting `.uf2`, the onboard LED of the Pico blinks at
250 ms intervals.

---

## Prerequisites

You need these on your macOS host. Each step links to the relevant project
if you don't have it yet.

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

4. **A Raspberry Pi Pico** (RP2040) and a USB cable, for flashing later.
   Not needed to build — you can do everything up to the `.uf2` artifact
   without hardware.

---

## Setup (one-time, ~10 min)

### 1. Clone & start the dev container

```bash
git clone <this repo> apple-container-embedded-swift
cd apple-container-embedded-swift
bash scripts/start-dev-container.sh
```

The first run builds the image (Swift nightly + Pico SDK + cross GCC +
sshd, ~5 min). Subsequent runs are instant. The script prints an
`~/.ssh/config` block to add — copy it into `~/.ssh/config`:

```ssh-config
Host pico-dev
    HostName pico-dev
    User root
    ProxyCommand container exec -i pico-dev /usr/sbin/sshd -i
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
```

This uses `container exec` as the SSH transport, so there is **no TCP
port** and no container IP to manage.

### 2. Connect VS Code into the container

In VS Code:

1. Command Palette (`Cmd+Shift+P`) ▸ **Remote-SSH: Connect to Host…** ▸
   pick `pico-dev`.
2. **File ▸ Open Folder** ▸ `/work` (the repo is mounted there).
3. When prompted, **install the recommended "Swift" extension**
   (`swiftlang.swift`) — VS Code installs it *inside the container*, not
   on your host. The Swift extension powers real-time diagnostics.

### 3. Configure & build

In VS Code's terminal (which is the container shell):

```bash
bash scripts/configure.sh        # runs CMake, generates compile_commands.json
```

Then build:

- **Build shortcut**: `Cmd+Shift+B` (runs the "Build firmware" task)
- Or from a terminal: `bash scripts/build-firmware.sh`

The first build takes a few minutes (it builds picotool and the Pico SDK
once). Output appears at `./out/swift-app.uf2` (and `.elf`).

Open `Sources/Application/Main.swift` — Swift code and the C bridging
functions (`gpio_init`, `sleep_ms`, etc.) should both show live
diagnostics. If you delete a function call, you get a red squiggle
immediately.

### 4. Flash the Pico

1. Unplug the Pico.
2. Hold the **BOOTSEL** button while plugging it back in via USB.
3. macOS mounts it as a USB drive named **RPI-RP2**.
4. Drag `./out/swift-app.uf2` onto that drive.
5. The Pico reboots automatically. The onboard LED starts blinking.

---

## Daily use

```bash
container system start                  # if not already running
bash scripts/start-dev-container.sh     # idempotent: recreates the container
```

Then open VS Code and reconnect to `pico-dev`. Edit, `Cmd+Shift+B`,
re-flash.

To tear down:

```bash
bash scripts/stop-dev-container.sh
```

---

## Customize the firmware

Edit `Sources/Application/Main.swift`. The structure is:

```swift
@main
struct MainApp {
    static func main() {
        // your code here
    }
}
```

To call new Pico SDK C functions from Swift:

1. Add the SDK header to `firmware/BridgingHeader.h` (e.g.
   `#include "hardware/uart.h"`).
2. Add the same function declarations to
   `firmware/BridgingHeaderLSP.h` — this is the stub header sourcekit-lsp
   uses for diagnostics (the real Pico SDK headers need arm-none-eabi
   toolchain internals that the host clang inside sourcekit-lsp can't
   parse).
3. If the function lives in a Pico SDK library you don't already link,
   add it to `target_link_libraries(...)` in `firmware/CMakeLists.txt`,
   then re-run `bash scripts/configure.sh`.

---

## Project layout

```
container/Dockerfile          # image: Swift nightly + Pico SDK + cross GCC + sshd
firmware/CMakeLists.txt       # CMake build for the RP2040 firmware
firmware/BridgingHeader.h     # C declarations exposed to Swift (firmware build)
firmware/BridgingHeaderLSP.h  # stub version of the above for sourcekit-lsp
Sources/Application/Main.swift # the firmware itself, in Embedded Swift
scripts/
  start-dev-container.sh      # host: build image, run container, install SSH key
  stop-dev-container.sh       # host: stop & remove container
  configure.sh                # container: run CMake, generate compile_commands.json
  build-firmware.sh           # container: build, copy artifacts to ./out
```

---

## Troubleshooting

**`container: command not found`** — install apple/container, then
`container system start`.

**`No SSH public key found`** in the start script — run
`ssh-keygen -t ed25519` and re-run the script.

**VS Code says "Could not establish connection to pico-dev"** — confirm
the `~/.ssh/config` block is present and the container is running
(`container ls`).

**Swift diagnostics don't appear** in VS Code — check the "Extensions"
sidebar shows the Swift extension installed *in SSH: pico-dev*. If not,
install it there. Then run **Developer: Reload Window**.

**`error: 'hardware/foo.h' file not found` in sourcekit-lsp only (build
succeeds)** — sourcekit-lsp uses `BridgingHeaderLSP.h`, not the real
SDK headers. Add the C declarations you need to the stub header.

**Container loses installed extensions after rebuild** — extensions
live in `/root/.vscode-server` inside the container, which
`start-dev-container.sh` mounts to `~/.cache/embedded-swift-pico/vscode-server`
on the host. Delete that directory to fully reset extension state.
