<p align="center">
  <img src="assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <a href="../README.md">繁體中文</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.en.md">English</a> ·
  <b>日本語</b> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** は、一般ユーザー向けに設計されたモダンなデスクトップ OS です。Linux コマンドを触ったことがなくても、簡単にインストールしてすぐに使い始めることができます。

起動から導入までの流れはシンプルで直感的です。面倒な事前作業はなく、起動するとそのままグラフィカルインストーラーが開きます。画面の案内に従って言語・タイムゾーン・ディスク・アカウントを選ぶだけで、残りの設定はすべて自動で行われます。

---

## VelOS を選ぶ理由

- **コマンド不要ですぐに使える**
  インストーラーからログイン画面、デスクトップ環境まで一貫した GUI と多言語インターフェースを提供。日本語入力や厳選フォントも標準搭載し、導入後すぐに作業やブラウジングを始められます。

- **インストールするたびに常に最新**
  古い固定スナップショットではなく、インストール時にミラーから最新のカーネルとパッケージを直接取得するため、導入直後の大規模なアップデートは不要です。

- **ハードウェア自動検出**
  CPU・GPU（Intel / AMD / NVIDIA）を自動判別し、適切なドライバとグラフィックアクセラレーションを自動で設定します。

- **モダンなデスクトップと滑らかな操作感**
  Material You ベースの美しいデザイン、滑らかなウィンドウアニメーション、実用的なショートカットキーを標準搭載しています。

- **定番アプリとデバイス連携ツールを統合**
  ブラウザ、グラフィカルアプリストア、AppImage 管理ツール、マルチデバイス連携ツール（マウス・キーボード共有や低遅延スマホ画面ミラーリング）をあらかじめ収録しています。

- **シングルユーザー最適化＆マルチアカウント継承**
  日常の単一ユーザー利用に最適化されており、後から別アカウントを追加した場合でもデスクトップテーマや設定を自動で引き継ぎます。

- **独自のソフトウェアとパッチ**
  完全に再設計された自動起動管理アーキテクチャとログイン遷移を担う `VelLoader`、`Scrcpy Launcher`、Material You カプセル入力テーマ、`vtoyboot-enhanced`（`systemd` initramfs や `--disk` 指定に対応）など、独自開発・最適化されたコンポーネントを収録しています。

- **緻密に調整された既定値**
  Apple Magic Trackpad のスクロール曲線と二段階感圧、すりガラスの透明度、モジュール化された Niri 設定ファイル、既定のショートカット、フォント構成まで標準で最適化済みです。

- **深くカスタマイズされたスクリプト**
  クロスハードウェア GPU 自動切替、ユーザー環境初期化の自動化、マルチモード導入を支える専用スクリプト群を内蔵しています。

- **独自のシステムサービス**
  `velos-gpu-detect.service`（ポータブル環境での自動 GPU ドライバ切替）、`velos-user-init.service`、`velos-first-login.service` 等の専用サービスが安定した動作を支えます。

---

## デスクトップ・機能プレビュー

### 精緻なすりガラスデスクトップと無限横スクロール
> 緻密に調整されたすりガラスの質感と、広々とした横スクロール配置により、ウィンドウが重なったり窮屈になったりしません。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="すりガラスデスクトップ" /><br/>
      <sub><b>すりガラスの質感と壁紙連動カラー</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="無限横スクロール" /><br/>
      <sub><b>無限横スクロールワークスペース</b></sub>
    </td>
  </tr>
</table>

### 実用的なショートカットとシームレスな起動演出
> ブラウザ・ターミナル・ファイル管理・AI アシスタントをワンキーで起動でき、ログイン直後は専用 Splash 画面が読み込みを滑らかに覆います。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="デフォルトショートカット" /><br/>
      <sub><b>主要機能へワンキーでアクセス</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="自動起動管理とスプラッシュ" /><br/>
      <sub><b>GUI 自動起動設定とスムーズなログイン遷移</b></sub>
    </td>
  </tr>
</table>

### ビジュアルアプリストアとシームレスなデバイス連携
> コマンド不要でソフトを探して導入でき、内蔵の TwinDesk と Scrcpy Launcher で PC とスマホを連携できます。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="ビジュアルアプリストア" /><br/>
      <sub><b>スマホのように直感的なアプリストア</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk デバイス連携" /><br/>
      <sub><b>TwinDesk によるマルチデバイス共有</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="スマホミラーリング" /><br/>
      <sub><b>超低遅延スマホ画面ミラーリング＆GUI ランチャー</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="カプセル型入力テーマ" /><br/>
      <sub><b>独自 Material You カプセル入力テーマ（Apple 風フォント）</b></sub>
    </td>
  </tr>
</table>

---

## 基本設計思想

- **モダンさ・美しさ・使いやすさ優先**：視覚階層やアニメーション曲線まで「モダン・美しい・使いやすい」を軸に設計し、心地よい日常体験を重視しています。
- **教条にとらわれない実用主義**：実用的な商用ソフトやドライバ、デバイス連携ツールを積極的に収録し、日常の快適さを優先します。
- **過度な制限より快適さ**：個人デスクトップとしての使いやすさと統合性を最優先にしています。

---

## ディストリビューションの位置づけと対象ユーザー

VelOS は**実用体験**を重視し、`AUR` や `multilib`、実用的な商用ソフトウェア（Google Chrome やドライバ等）を標準で有効化しています。以下に該当する場合は他のディストリビューションをおすすめします：

- `AUR` や 32 ビット `multilib` リポジトリの利用を望まない方
- 純粋な自由ソフトウェア（FOSS）のみを厳格に求める方
- 日常の利便性よりも厳格なセキュリティ隔離を最優先する方
- 一から手動ですべてのコンポーネントを構築したい方

---

## ネイティブグラフィカルインストーラー

VelOS には独自設計のグラフィカルインストーラーを内蔵し、起動から導入完了まで統一された直感的な体験を提供します：

- **VelOS 全体のデザインと完全調和**：デスクトップと同じ Material You デザイン言語と 9 言語 UI を採用し、インストーラーの段階から一貫した美しさを備えています。
- **4-in-1 統合アーキテクチャ**：**通常インストール（内蔵ディスク）**、**OEM プリインストール（OOBE）**、**ポータブル導入（VelOS Portable）**、**起動用インストール USB 作成**をひとつに統合。
- **内蔵パーティション管理＆並列高速化**：自動 GPT 分割やデュアルブート向け手動パーティション（領域予約計算付き）に対応。ディスク設定確定後、地域・アカウント設定と並行してバックグラウンドでベース導入を進めます。

---

## インストール手順の概要

1. **起動用 USB を作成して起動** → ネットワーク確認と言語選択を行うグラフィカルインストーラーが開きます。
2. **導入モードを選択** → 内蔵ドライブ・OEM プリインストール（OOBE）・VelOS Portable・`.vhd.vtoy` イメージから選択。
3. **ディスクとブートローダーを設定** → 自動／手動パーティションと UEFI ブートローダーを選択し、開始するとバックグラウンドでベース導入が始まります。
4. **地域と言語・アカウント設定** → タイムゾーン・ロケール・管理者アカウントを設定（OEM モード時はスキップし次回起動時に OOBE を実行）。
5. **完了して再起動** → システム設定完了後、再起動すればすぐに新しいデスクトップを使えます。

---

## VelOS ポータブル＆インストールメディア作成ツール（VelOS-Desktop-Installer）

Rufus や balenaEtcher、コマンドライン操作を探す必要はありません。お使いの **Windows または Linux** 上で **VelOS ポータブル＆インストールメディア作成ツール**（`VelOS-Desktop-Installer-*.zip`）をそのまま実行できます：

<p align="center">
  <img src="assets/vdi-jp.png" width="85%" alt="VelOS ポータブル＆インストールメディア作成ツール" />
</p>

### インストール USB 作成（推奨・既定）
VelOS のインストールメディアを作る**最も手軽で確実な方法**です：
- **追加ツール・VM 不要**：QEMU や外部書き込みソフトなしで、USB ドライブを挿すだけで作成できます。
- **Ventoy 構成とテーマを自動導入**：最新の Ventoy と VelOS 専用ブートテーマを自動導入し、ISO を `/ventoy/Images/ISO/VelOS.iso` に書き込んで多言語メニューを生成します。
- **誤操作防止**：外付け USB ドライブのみを表示し（内蔵ディスクは除外）、フォーマット前に確認を求めます。
- **挿してすぐインストール**：作成した USB から起動すれば、ローカル導入・OEM プリインストール・Portable モードのすべてに対応したネイティブインストーラーが使えます。

### 拡張ポータブルモード
- **ポータブル USB 作成（VelOS Portable）**：現在の環境から高速 USB ドライブへ直接 VelOS Portable を導入します（QEMU 未導入時は同意の上で一時取得）。
- **`.vhd.vtoy` 仮想イメージ作成**：任意のフォルダに固定サイズの仮想ディスクを作成し、後から既存の Ventoy USB へコピーできます。

---

## セルフビルド・テスト手順

### プロジェクト構成

```text
VelOS_ISO/
├── configs/           # システム・デスクトップの既定設定テンプレート
├── docs/              # 多言語ドキュメントと画像リソース
├── installer/         # GUI インストーラーとバックエンドモジュール
├── iso-builder/       # archiso プロファイルと ISO ビルドスクリプト
├── optional-assets/   # オプションの高解像度壁紙パック
├── packages/          # ベース・デスクトップ・ドライバ・AUR パッケージ一覧
├── scripts/           # 設定同期・ローカルリポジトリ・QEMU テストスクリプト
└── tools/             # VelOS-Desktop-Installer 等の独立ツール
```

### 1. 必要ツール
Arch Linux / VelOS 環境に以下を導入してください：
- **基本ビルド**：`archiso`（`mkarchiso`）、`rsync`、`jq`、`python`、`curl`
- **テスト用リポジトリ（任意）**：`pacman-contrib`（`pactree`）、`yay`

### 2. ホスト設定の同期（`scripts/sync-from-host.sh`）
- **機能**：`scripts/sync-whitelist.txt` に基づき現在の設定を `configs/` に同期し、個人情報除去と `__VELOS_USER__` 置換を行います。
- **注意**：パッケージ構成との不整合を防ぐため、必ず**素の（大幅改変していない）VelOS** で実行してください。

```bash
./scripts/sync-from-host.sh
```

### 3. テスト用ローカルリポジトリ構築（`scripts/build-test-repo.sh`）
- **機能**：`packages/core/aur.txt` と依存関係を `local-repo/` にビルドし、テストビルド時の再コンパイルや AUR 制限を回避します（既定で不足・更新パッケージを自動検出、`--clean` で全再構築）。

```bash
./scripts/build-test-repo.sh
```

### 4. QEMU 仮想マシンテスト（`scripts/test-vm.sh`）
- **必要環境**：`qemu-desktop`（GTK + VirGL 3D 対応）、`edk2-ovmf`、有効な KVM。
- **主なオプション**：`--no-config-sync`、`--no-repo-update`、`--no-clean`、`--keep-disk`、`--no-build`（自動で `--no-clean` を有効化）、`--windowed`、`--boot`、`--with-usb`、`--usb-size <SIZE>`、`--boot-usb`。

```bash
./scripts/test-vm.sh
./scripts/test-vm.sh --no-config-sync
./scripts/test-vm.sh --with-usb
./scripts/test-vm.sh --boot-usb
./scripts/test-vm.sh --boot
```

> **強く推奨**：実機へ導入する `--release` 版 ISO を作成する前に、必ず QEMU で完全なインストールと起動テストを実施してください。

### 5. リリース版 ISO のビルド（クリーンオンラインモード）

```bash
sudo ./iso-builder/build-iso.sh --release
```
