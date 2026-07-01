# apple-container-embedded-swift

[English](README.md)

**Embedded Swift** でマイコンのファームウェアを開発するプロジェクトです。
**apple/container** の中に開発環境を閉じ込めているので、**macOS ホストには
ツールチェーンを一切インストールしません**。**VS Code** からはリアルタイムに
Swift と C インターフェースの診断を受けながら編集できます。

2 つのターゲットに対応していて、並行して使えます：

- **Raspberry Pi Pico (RP2040)** — `.uf2` を RPI-RP2 という USB ドライブに
  ドラッグ＆ドロップして書き込み。
- **ESP32 の RISC-V チップ (ESP32-C3 / C6 / H2 / P4)** —
  [esp-web-tools](https://github.com/esphome/esp-web-tools) で Web Serial
  経由、ブラウザから直接書き込み（ホスト側ツール不要）。

ビルドはすべて Linux コンテナの中で動きます（Swift nightly、Pico SDK か
ESP-IDF、クロスツールチェーン、sourcekit-lsp、CMake）。ホストは汚れません。
VS Code は Remote-SSH 経由でコンテナに接続し、エディタサーバーもコンテナ内で
動きます。

書き込むと、どちらのボードでもオンボード LED が 250ms 間隔で点滅します。

> **なぜ ESP32 / S2 / S3 は非対応？** Embedded Swift は RISC-V の Espressif
> チップのみを対象としています。Xtensa 系（ESP32, S2, S3）は LLVM に Xtensa
> バックエンドがないため非対応です。

> **なぜコンテナからではなくブラウザから書き込む？** `apple/container` は
> ホストの USB デバイスを Linux VM に渡せません（ネイティブパススルー非対応、
> macOS には 2026 年時点で実用的な USB/IP 経路もない）。esp-web-tools は
> これを回避します：書き込み処理は Mac のブラウザ内で動いて USB と直接やり
> とりし、コンテナはバイナリのビルドと HTTP 配信だけを担当します。

---

## 前提条件

macOS ホストに以下が必要です。未導入のものは各リンクから入手してください。

1. **apple/container** — 開発環境のランタイム。
   <https://github.com/apple/container>
   ```bash
   container --version          # インストール確認
   container system start       # ランタイム起動（OS 起動ごとに 1 回）
   ```

2. **VS Code** と、ローカルにインストールした **Remote-SSH** 拡張機能。
   <https://code.visualstudio.com/> · `ms-vscode-remote.remote-ssh`

3. **SSH 鍵ペア**（`~/.ssh/` 配下）。なければ：
   ```bash
   ssh-keygen -t ed25519        # プロンプトは Enter で進む
   ```
   開発コンテナはあなたの公開鍵で root ログインを許可します。マシン外には
   何も送信されません。

4. **ボード本体と USB ケーブル**（書き込み時のみ）：
   - Pico: Raspberry Pi Pico (RP2040)。
   - ESP32: RISC-V の DevKit（例 ESP32-C3-DevKitM、ESP32-C6-DevKitC）。
   - ESP32 では **Chrome か Edge** も必要（Web Serial）。ビルドだけなら
     ハードウェアは不要です。

---

## クイックスタート

ターゲットを選んでください。2 つは独立して動くので、両方のコンテナを同時に
起動しておけます。

### Raspberry Pi Pico

```bash
git clone <このリポジトリ> apple-container-embedded-swift
cd apple-container-embedded-swift
bash scripts/start-dev-container.sh pico
```

表示された `~/.ssh/config` ブロック（ホスト `pico-dev`）を貼り付けたら、
VS Code で：

1. コマンドパレット（`Cmd+Shift+P`）▸ **Remote-SSH: Connect to Host…** ▸
   `pico-dev`
2. **Open Folder** ▸ `/work`
3. 推奨の **Swift** 拡張機能を入れる（*コンテナ内に*入ります）。
4. **Configure (CMake)** タスクを 1 回実行し、ウィンドウをリロード。
5. `Sources/Pico/Main.swift` を編集。`Cmd+Shift+B` でビルド →
   `./out/pico/swift-app.uf2` が生成されます。
6. **書き込み:** Pico を抜き、**BOOTSEL** を押しながら挿し直し、macOS が
   マウントする **RPI-RP2** ドライブに `./out/pico/swift-app.uf2` を
   ドラッグ＆ドロップ。

### ESP32 (C3 / C6)

```bash
bash scripts/start-dev-container.sh esp32
```

表示された `~/.ssh/config` ブロック（ホスト `esp32-dev`）を貼り付けたら、
VS Code で：

1. コマンドパレット ▸ **Remote-SSH: Connect to Host…** ▸ `esp32-dev`
2. **Open Folder** ▸ `/work`
3. 推奨の **Swift** 拡張機能を入れる。
4. チップを指定して 1 回 configure（コンテナのターミナルで）：
   ```bash
   ESP32_TARGET=esp32c6 bash scripts/configure.sh   # 既定は esp32c3
   ```
   ウィンドウをリロード。
5. `Sources/ESP32/Main.swift` を編集。`Cmd+Shift+B` でビルド：
   ```bash
   ESP32_TARGET=esp32c6 bash scripts/build-firmware.sh
   ```
   `./out/esp32/*.bin` を生成し、`./www/firmware/` にコピーして、
   esp-web-tools 用の `./www/manifest.json` を生成します。
6. Web サーバを起動（VS Code タスク、またはターミナル）：
   ```bash
   bash scripts/serve-esp32.sh        # www/ をポート 8000 で配信
   ```
   `esp32-dev` コンテナはポート 8000 をホストに publish しています。
7. **書き込み:** Chrome/Edge で **http://localhost:8000** を開き、ボードを
   USB 接続して **Install** をクリック、シリアルポートを選択。書き込み後、
   ダイアログの **Logs & Console** で `print()` 出力を確認できます。

> 既定のチップは `esp32c3` です。`ESP32_TARGET` に `esp32c3` / `esp32c6` /
> `esp32h2` / `esp32p4` を指定します。`configure` と `build-firmware` で同じ
> 値にしてください（初回 configure 時に build ディレクトリに焼き付きます）。

---

## 日常的な使い方

```bash
container system start                       # 動いていなければ起動
bash scripts/start-dev-container.sh pico     # または esp32。冪等（作り直す）
```

VS Code で再接続し、編集 → `Cmd+Shift+B` → 再書き込み。終了時：

```bash
bash scripts/stop-dev-container.sh pico      # または esp32。引数なしで両方
```

---

## ファームウェアのカスタマイズ

### Pico

`Sources/Pico/Main.swift` を編集：

```swift
@main
struct MainApp {
    static func main() { /* ここに書く */ }
}
```

新しい Pico SDK の C 関数を Swift から呼ぶには：

1. SDK ヘッダーを `firmware/pico/BridgingHeader.h` に追加。
2. 同じ宣言を `firmware/pico/BridgingHeaderLSP.h` にも追加（sourcekit-lsp が
   使うスタブ。本物の SDK ヘッダーは arm-none-eabi 内部依存でホストの clang
   ではパースできないため）。
3. 未リンクの Pico SDK ライブラリにある関数なら、
   `firmware/pico/CMakeLists.txt` の `target_link_libraries(...)` に追加し、
   `scripts/configure.sh` を再実行。

### ESP32

`Sources/ESP32/Main.swift` を編集（エントリポイントは
`@_cdecl("app_main")`。ESP-IDF ランタイムが C スタイルの `app_main` を呼ぶ
ため）。新しい ESP-IDF の C API を呼ぶには：

1. ヘッダーを `firmware/esp32/main/BridgingHeader.h` に追加（例
   `#include "driver/ledc.h"`）。
2. それを提供するコンポーネントを `firmware/esp32/main/CMakeLists.txt` の
   `PRIV_REQUIRES` に追加（例 `esp_driver_ledc`）し、`scripts/configure.sh`
   を再実行。

---

## プロジェクト構成

```
container/
  Dockerfile.pico              # イメージ: Swift nightly + Pico SDK + クロス GCC + sshd
  Dockerfile.esp32             # イメージ: ESP-IDF + Swift nightly + sshd
firmware/
  pico/
    CMakeLists.txt             # RP2040 ファームウェアの CMake ビルド
    BridgingHeader.h           # Swift に公開する C 宣言（ビルド用）
    BridgingHeaderLSP.h        # 上記の sourcekit-lsp 用スタブ
  esp32/
    CMakeLists.txt             # ESP-IDF トップレベルプロジェクト
    main/
      CMakeLists.txt           # idf_swift 経由で Swift ソースを登録
      BridgingHeader.h         # Swift に公開する ESP-IDF の C 宣言
      idf_component.yml        # espressif/idf_swift を取得
Sources/
  Pico/Main.swift              # Pico ファームウェア（Embedded Swift）
  ESP32/Main.swift             # ESP32 ファームウェアのエントリポイント
  ESP32/Led.swift              # ESP-IDF GPIO の LED ラッパ
www/
  index.html                  # esp-web-tools ページ（CDN から読み込み）
  manifest.json                # ESP32 ビルドで生成
  firmware/                    # 生成された .bin（ブラウザに配信）
scripts/
  start-dev-container.sh       # ホスト: イメージビルド、コンテナ起動、SSH鍵設定
  stop-dev-container.sh        # ホスト: コンテナ停止 & 削除
  configure.sh                 # コンテナ: configure-{pico,esp32}.sh に振り分け
  configure-pico.sh            # コンテナ: CMake configure（Pico）
  configure-esp32.sh           # コンテナ: idf.py set-target + reconfigure
  build-firmware.sh            # コンテナ: build-firmware-{pico,esp32}.sh に振り分け
  build-firmware-pico.sh       # コンテナ: ビルドして .uf2 を ./out/pico へ
  build-firmware-esp32.sh      # コンテナ: idf.py build、manifest + bin 生成
  serve-esp32.sh               # コンテナ: www/ をポート 8000 で配信
```

`configure.sh` と `build-firmware.sh` はコンテナの環境（`PICO_SDK_PATH` か
`IDF_PATH` か）からターゲットを自動判定するので、VS Code のビルド
ショートカットはどちらのコンテナでもそのまま動きます。

---

## トラブルシューティング

**`container: command not found`** — apple/container をインストールして
`container system start`。

**`No SSH public key found`** — `ssh-keygen -t ed25519` で鍵を作って再実行。

**"Could not establish connection to pico-dev / esp32-dev"** —
`~/.ssh/config` ブロックの有無とコンテナの起動状態（`container ls`）を確認。

**Swift 診断が出ない** — Extensions サイドバーで Swift 拡張機能が
*SSH: pico-dev / esp32-dev 内に* 入っているか確認し、**Developer: Reload
Window**。

**ESP32: ブラウザから http://localhost:8000 に繋がらない** — コンテナを
`esp32` ターゲットで起動したか（ポート 8000 を publish する）、
`scripts/serve-esp32.sh` が動いているかを確認。

**ESP32: "Web Serial not supported"** — Chrome か Edge を使ってください。
Firefox / Safari は Web Serial 非対応です。

**ESP32: ビルドで `idf_swift` が見つからない** — 初回の configure/build は
managed component を取得するためネットワークが必要です。接続を確認して再実行。

**Pico: `error: 'hardware/foo.h' file not found` が sourcekit-lsp だけで出る
（ビルドは通る）** — sourcekit-lsp は本物の SDK ヘッダーではなく
`BridgingHeaderLSP.h` を見ています。必要な C 宣言をスタブヘッダーに追加。

**コンテナ再ビルドで拡張機能が消える** — 拡張機能はコンテナ内の
`/root/.vscode-server` に保存され、ホストの
`~/.cache/embedded-swift-<target>/vscode-server` にマウントされます。
完全リセットしたい場合はそのディレクトリをホスト側で削除してください。
