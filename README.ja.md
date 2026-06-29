# apple-container-embedded-swift

[English](README.md)

**Embedded Swift** で Raspberry Pi Pico (RP2040) のファームウェアを開発する
プロジェクトです。**apple/container** の中に開発環境を閉じ込めているので、
**macOS ホストにはツールチェーンを一切インストールしません**。
**VS Code** からはリアルタイムに Swift と C インターフェースの診断を受けながら
編集できます。

Swift nightly、Pico SDK、arm-none-eabi-gcc、sourcekit-lsp、CMake — 全部
Linux コンテナの中で動きます。VS Code は Remote-SSH 経由でコンテナに接続し、
エディタサーバーもコンテナ内で動きます。

生成された `.uf2` を Pico に書き込むと、オンボード LED が 250ms 間隔で
点滅します。

---

## 前提条件

macOS ホストに以下が必要です。未導入のものは各リンクから入手してください。

1. **apple/container** — 開発環境のランタイム。
   <https://github.com/apple/container>
   ```bash
   container --version          # インストールされているか確認
   container system start       # ランタイム起動（OS 起動ごとに 1 回）
   ```

2. **VS Code** と、ローカルにインストールした **Remote-SSH** 拡張機能。
   <https://code.visualstudio.com/> · `ms-vscode-remote.remote-ssh`

3. **SSH 鍵ペア**（`~/.ssh/` 配下）。大抵の人はすでに持っています。なければ：
   ```bash
   ssh-keygen -t ed25519        # プロンプトは Enter で進む
   ```
   開発コンテナはあなたの公開鍵（`~/.ssh/id_ed25519.pub` または
   `~/.ssh/id_rsa.pub`）で root ログインを許可します。マシン外には何も
   送信されません。

4. **Raspberry Pi Pico** (RP2040) 本体と USB ケーブル（書き込み時のみ必要）。
   ビルドだけなら不要 — `.uf2` を生成するところまではハードウェアなしで
   できます。

---

## セットアップ（初回のみ、約10分）

### 1. clone してコンテナを起動

```bash
git clone <このリポジトリ> apple-container-embedded-swift
cd apple-container-embedded-swift
bash scripts/start-dev-container.sh
```

初回はイメージビルドに約5分かかります（Swift nightly + Pico SDK +
クロス GCC + sshd）。2 回目以降は一瞬です。スクリプトが `~/.ssh/config`
に追加するブロックを表示するので、それをコピーして `~/.ssh/config` に
貼り付けてください：

```ssh-config
Host pico-dev
    HostName pico-dev
    User root
    ProxyCommand container exec -i pico-dev /usr/sbin/sshd -i
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
```

これは `container exec` を SSH トランスポートとして使うので、**TCP ポート
不要**、コンテナの IP アドレス管理も不要です。

### 2. VS Code をコンテナに接続

VS Code で以下を実行：

1. コマンドパレット（`Cmd+Shift+P`）▸ **Remote-SSH: Connect to Host…**
   ▸ `pico-dev` を選択。
2. **File ▸ Open Folder** ▸ `/work`（リポジトリのマウント先）。
3. 推奨拡張機能のインストールプロンプトが出たら、**「Swift」拡張機能**
   （`swiftlang.swift`）を入れてください — VS Code はこれを*コンテナ内に*
   インストールします（ホスト側ではありません）。Swift 拡張機能が
   リアルタイム診断を提供します。

### 3. Configure とビルド

VS Code のターミナル（＝コンテナのシェル）で：

```bash
bash scripts/configure.sh        # CMake 実行、compile_commands.json 生成
```

その後ビルド：

- **ビルドショートカット**: `Cmd+Shift+B`（"Build firmware" タスクを実行）
- またはターミナルから: `bash scripts/build-firmware.sh`

初回ビルドは picotool と Pico SDK のビルドが入るので数分かかります。
成果物は `./out/swift-app.uf2`（と `.elf`）に出力されます。

`Sources/Application/Main.swift` を開くと、Swift コードと C のブリッジング
関数（`gpio_init`、`sleep_ms` 等）の両方にライブ診断が表示されるはずです。
関数呼び出しを消すと即座に赤波線が出ます。

### 4. Pico に書き込み

1. Pico を一度抜く。
2. **BOOTSEL** ボタンを押しながら USB で再接続。
3. macOS が **RPI-RP2** という USB ドライブとしてマウントします。
4. `./out/swift-app.uf2` をそのドライブにドラッグ＆ドロップ。
5. Pico が自動的に再起動し、オンボード LED が点滅し始めます。

---

## 日常的な使い方

```bash
container system start                  # 動いていなければ起動
bash scripts/start-dev-container.sh     # 冪等：コンテナを作り直す
```

その後 VS Code で `pico-dev` に再接続。編集 → `Cmd+Shift+B` →
再書き込み。

終了時：

```bash
bash scripts/stop-dev-container.sh
```

---

## ファームウェアのカスタマイズ

`Sources/Application/Main.swift` を編集します。構造は以下：

```swift
@main
struct MainApp {
    static func main() {
        // ここに書く
    }
}
```

新しい Pico SDK の C 関数を Swift から呼ぶには：

1. SDK ヘッダーを `firmware/BridgingHeader.h` に追加（例：
   `#include "hardware/uart.h"`）。
2. 同じ関数宣言を `firmware/BridgingHeaderLSP.h` にも追加 — これは
   sourcekit-lsp が診断で使うスタブヘッダーです（本物の Pico SDK
   ヘッダーは arm-none-eabi 専用のツールチェーン内部に依存するので、
   sourcekit-lsp が使うホストの clang ではパースできません）。
3. その関数が Pico SDK の未リンクのライブラリにある場合は、
   `firmware/CMakeLists.txt` の `target_link_libraries(...)` に追加して、
   `bash scripts/configure.sh` を再実行してください。

---

## プロジェクト構成

```
container/Dockerfile          # イメージ: Swift nightly + Pico SDK + クロス GCC + sshd
firmware/CMakeLists.txt       # RP2040 ファームウェアの CMake ビルド
firmware/BridgingHeader.h     # Swift に公開する C 宣言（ファームウェアビルド用）
firmware/BridgingHeaderLSP.h  # 上記の sourcekit-lsp 用スタブ
Sources/Application/Main.swift # Embedded Swift で書かれたファームウェア本体
scripts/
  start-dev-container.sh      # ホスト: イメージビルド、コンテナ起動、SSH鍵設定
  stop-dev-container.sh       # ホスト: コンテナ停止 & 削除
  configure.sh                # コンテナ: CMake 実行、compile_commands.json 生成
  build-firmware.sh           # コンテナ: ビルドして ./out に成果物コピー
```

---

## トラブルシューティング

**`container: command not found`** — apple/container をインストールしてから
`container system start`。

**起動スクリプトが `No SSH public key found` と言う** —
`ssh-keygen -t ed25519` で鍵を作り、スクリプトを再実行してください。

**VS Code が "Could not establish connection to pico-dev" と言う** —
`~/.ssh/config` ブロックが入っているか、コンテナが動いているか
（`container ls`）を確認してください。

**VS Code 上で Swift 診断が出ない** — Extensions サイドバーで Swift
拡張機能が *SSH: pico-dev 内に* インストールされているか確認してください。
なければそちらにインストール。その後 **Developer: Reload Window**。

**`error: 'hardware/foo.h' file not found` が sourcekit-lsp だけで出る
（ビルドは通る）** — sourcekit-lsp は本物の SDK ヘッダーではなく
`BridgingHeaderLSP.h` を見ています。必要な C 宣言をスタブヘッダーに
追加してください。

**コンテナを再ビルドすると拡張機能が消える** — 拡張機能はコンテナ内の
`/root/.vscode-server` に保存されますが、`start-dev-container.sh` が
そこをホストの `~/.cache/embedded-swift-pico/vscode-server` にマウント
するので永続化されます。完全リセットしたい場合はそのディレクトリを
ホスト側で削除してください。
