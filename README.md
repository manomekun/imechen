<div align="center">
  <img src="crates/imechen-gpui/assets/icon.png" alt="imechen" height="80">
  <p>画像・動画をかんたんに変換・圧縮できるデスクトップアプリ</p>

  <a href="https://github.com/manomekun/imechen/releases/latest">
    <img src="https://img.shields.io/github/v/release/manomekun/imechen?label=%E3%83%80%E3%82%A6%E3%83%B3%E3%83%AD%E3%83%BC%E3%83%89&style=for-the-badge&color=F97316" alt="ダウンロード">
  </a>
</div>

---

## imechenとは？

imechenは、画像や動画の形式変換・圧縮をオフラインで行えるデスクトップアプリです。
ファイルを選んでボタンを押すだけで、さまざまな形式に変換できます。

インターネット接続不要で、すべての処理がローカルで完結します。

## 主な機能

- **画像変換** — JPEG, PNG, GIF, WebP, BMP を相互変換。iPhone の HEIC も読み込める
- **動画変換** — MP4, MOV, AVI, WebM, FLV, HEVC を相互変換
- **アニメーション作成** — 連番画像から GIF / Animated WebP / MP4 を生成
- **リサイズ** — 幅×高さ指定、縦横比維持オプション付き
- **圧縮** — JPEG/WebP は品質指定、PNG は pngquant + oxipng で最適化
- **解像度変更** — 動画の解像度をプリセットまたは自由入力で変更
- **ダーク / ライトテーマ** — OS連動を含む3モード切替
- **完全オフライン** — 外部サーバーへの通信なし

## ダウンロード

**[最新版をダウンロード](https://github.com/manomekun/imechen/releases/latest)**

| OS | ファイル |
|---|---|
| macOS（Apple Silicon） | `imechen_x.x.x_aarch64.dmg` |
| macOS（Intel） | `imechen_x.x.x_x64.dmg` |
| Windows | [Microsoft Store](https://apps.microsoft.com/detail/9nmv19c90tz2) からインストール |
| Linux | `imechen_x.x.x_amd64.deb` / `.AppImage` |

> **Apple Siliconって何？** — 2020年以降のMac（M1/M2/M3/M4チップ搭載）はApple Silicon版を選んでください。それ以前のMacはIntel版を選んでください。

## インストール方法

### macOS（かんたん）

ターミナルを開いて、以下をコピペして Enter を押してください：

```bash
curl -fsSL https://raw.githubusercontent.com/manomekun/imechen/main/install.sh | bash
```

> **ターミナルの開き方** — Spotlight（`⌘ + Space`）で「ターミナル」と検索して開けます。

ダウンロードからインストール、セキュリティ設定まですべて自動で行われます。Apple Silicon / Intel も自動判定します。

### macOS（Homebrew）

```bash
brew install manomekun/apps/imechen
```

### macOS（手動）

1. 上のリンクから `.dmg` ファイルをダウンロード
2. ダウンロードした `.dmg` を開く
3. `imechen` を `Applications` フォルダにドラッグ
4. 初回起動時に「開発元が未確認」と表示されて開けない場合、ターミナルで以下を実行：
   ```
   xattr -cr /Applications/imechen.app
   ```
   > macOS 15 以降、署名されていないアプリの起動制限が強化されました。上記コマンドでダウンロード時に付与される隔離属性を除去することで起動できます。

### Windows

[Microsoft Store](https://apps.microsoft.com/detail/9nmv19c90tz2) からインストールしてください。アップデートも Store から自動で届きます。

### Linux

```bash
# .deb の場合
sudo dpkg -i imechen_*.deb

# .AppImage の場合
chmod +x imechen_*.AppImage
./imechen_*.AppImage
```

## 使い方

### 画像変換

1. 「画像変換」タブを選択
2. 画像ファイルをドラッグ＆ドロップまたはクリックして選択
3. 出力形式（PNG, JPEG, WebP など）を選ぶ
4. 必要に応じてリサイズや品質を設定
5. 「変換開始」ボタンをクリック

### 動画変換

1. 「動画変換」タブを選択
2. 動画ファイルを選択
3. 出力形式と解像度・画質を設定
4. 「変換開始」ボタンをクリック

> 初回起動時に ffmpeg が自動でダウンロードされます。少し時間がかかりますが、2回目以降は即座に使えます。Microsoft Store 版は ffmpeg を同梱しているので、ダウンロードはありません。

### アニメーション作成

1. 「アニメーション」タブを選択
2. 連番画像を選択（自動でファイル名順にソート）
3. 出力形式（GIF / Animated WebP / MP4）と FPS を設定
4. 「生成開始」ボタンをクリック

## 対応形式

| 種類 | 入力 | 出力 |
|---|---|---|
| 画像 | JPEG, PNG, GIF, WebP, BMP, HEIC / HEIF | JPEG, PNG, GIF, WebP, BMP |
| 動画 | MP4, MOV, AVI, WebM, FLV, HEVC | MP4, MOV, AVI, WebM, FLV |
| アニメーション | 連番画像（PNG, JPEG, BMP, HEIC など） | GIF, Animated WebP, MP4 |

## 開発者向け情報

### 技術スタック

- **Rust** — アプリ全体（`crates/imechen-core` が変換ロジック、`crates/imechen-gpui` が UI）
- **GPUI（gpui-pre）** — デスクトップ UI フレームワーク
- **gpui-kit** — UI 部品
- **image crate** — 画像処理
- **imagequant + oxipng** — PNG 圧縮
- **webp crate** — WebP エンコード
- **libheif-rs** — HEIC / HEIF の読み込み（libheif + libde265）
- **ffmpeg-sidecar** — 動画処理

### 開発環境のセットアップ

Rust のツールチェーンは `rust-toolchain.toml` で固定されており、rustup が自動で取得します。動画・アニメーションのテストには `ffmpeg` が PATH 上に必要です。

HEIC の読み込みに libheif 1.17 以上を pkg-config で探します。macOS は `brew install libheif`、Ubuntu 24.04 以降は `apt install libheif-dev` で入ります。これらはシステムのライブラリを動的リンクするので開発用です。配布用には `scripts/build-libheif.sh` で HEVC のデコードだけを持つ静的な libheif を作ります。

```bash
scripts/build-libheif.sh "$HOME/.local/libheif-static"
export PKG_CONFIG_PATH="$HOME/.local/libheif-static/lib/pkgconfig" SYSTEM_DEPS_LIBHEIF_LINK=static
```

Windows は vcpkg の `libheif[core]:x64-windows-static-md` を使います（手順は `.github/actions/libheif/action.yml`）。

```bash
# 起動
cargo run -p imechen-gpui

# テスト
cargo test --workspace

# インストーラーの作成（cargo install cargo-packager --locked が必要）
cargo build --release -p imechen-gpui
cargo packager -p imechen-gpui --release
```

### Microsoft Store 版（MSIX）

Windows の CI（`.github/workflows/package.yml`）が、Partner Center に提出する未署名の `imechen_x.x.x_x64.msix` を作り、artifact `msix-windows-x64` に置きます。Store は受け付けたパッケージを署名し直します。Store 版は ffmpeg を同梱し、`imechen.exe` の隣に `ffmpeg.exe` を置きます。同梱する ffmpeg は `scripts/build-ffmpeg-windows.sh` が vcpkg で必要な機能だけを入れてビルドし（GPL-3.0）、その対応ソースを `imechen_x.x.x_ffmpeg-source.tar.gz` として GitHub Release に添付します。

- マニフェスト: `packaging/msix/AppxManifest.xml`（`scripts/package-msix.ps1` が値を埋めます）
- アイコン: `packaging/msix/Assets`（macOS で `scripts/msix-assets.sh` を実行して再生成します）
- パッケージ ID: Partner Center の「製品 ID」ページの値を、リポジトリの Actions variables の `MSIX_IDENTITY_NAME`・`MSIX_PUBLISHER`・`MSIX_PUBLISHER_DISPLAY_NAME` に設定します。未設定の間は仮の値でビルドするため、Partner Center には提出できません。
- Store のライセンス条項: Partner Center の「Additional license terms」に `packaging/msix/STORE-LICENSE-TERMS.txt` の本文を貼ります。空欄だと Store 標準の条項（SALT）が適用され、同梱する GPL・LGPL の部品の権利と食い違うおそれがあります。
- 動作確認: CI が自己署名証明書で署名したコピーをインストールし、起動できることと、同梱の ffmpeg が使うエンコーダー・デコーダーを持ち GPL-3.0 で構成されていることを確かめます（`scripts/smoke-msix.ps1`）。

## プライバシー

imechen は個人情報を収集しません。詳しくは [PRIVACY.md](PRIVACY.md) を見てください。

## ライセンス

[Apache License 2.0](LICENSE)

Copyright 2026 manomekun

imechen は無料で配布しています。商用を含めて、どんな用途にも使えます。

HEIC の読み込みに使う libheif と libde265（LGPL-3.0）を静的リンクしています。ライセンス本文と差し替え手順は [crates/imechen-gpui/licenses](crates/imechen-gpui/licenses) にあり、インストーラーにも同梱しています。Microsoft Store 版は ffmpeg（GPL-3.0）を別プログラムとして同梱し、そのライセンス文と案内（[packaging/msix/FFMPEG-NOTICE.txt](packaging/msix/FFMPEG-NOTICE.txt)）も同梱しています。
