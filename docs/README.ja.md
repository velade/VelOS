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

## ダウンロードについて

VelOS の GitHub Releases では、**ISO や作成ツールの更新が不要な機能・設定アップデート**も頻繁に公開されるため、Releases 一覧から直接ファイルを探すのは不便です。

**公式サイトからのダウンロードをおすすめします**：[**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
（公式サイトでは設定のみのリリースを自動除外し、常に最新の **デスクトップ作成ツール** と **ISO イメージ** への直リンクを提供します。）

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

  <p align="center">
    <img src="assets/installer-jp.png" width="85%" alt="VelOS ネイティブグラフィカルインストーラー画面" />
  </p>
- **内蔵パーティション管理＆並列高速化**：自動 GPT 分割やデュアルブート向け手動パーティション（領域予約計算付き）に対応。ディスク設定確定後、地域・アカウント設定と並行してバックグラウンドでベース導入を進めます。

  <p align="center">
    <img src="assets/partmgr-jp.png" width="85%" alt="VelOS 内蔵パーティションマネージャー画面" />
  </p>

- **クラウド取得の「オプションコンポーネント」**：`optional-components/` で独立管理され、ISO 容量を増やさずインストール時に GitHub から最新一覧を取得します。カテゴリ別の推奨プリセットを一括適用できるほか、展開して個別調整も可能です（OEM モードおよび新規ユーザー継承に対応）。

  <p align="center">
    <img src="assets/optional-jp.png" width="85%" alt="VelOS オプションコンポーネント画面" />
  </p>

---

## インストール手順の概要

1. **起動用 USB を作成して起動** → ネットワーク確認と言語選択を行うグラフィカルインストーラーが開きます。
2. **導入モードを選択** → 内蔵ドライブ・OEM プリインストール（OOBE）・VelOS Portable・`.vhd.vtoy` イメージから選択。
3. **ディスクとブートローダーを設定** → 自動／手動パーティションと UEFI ブートローダーを選択し、開始するとバックグラウンドでベース導入が始まります。
4. **地域と言語・アカウント設定** → タイムゾーン・ロケール・表示名・ログインアカウントを設定（OEM モード時はスキップし次回起動時に OOBE を実行）。
5. **オプションコンポーネントを選択** → 壁紙パック、Windows 実行環境（Faugus/Wine）、Steam、VR、オフィス／WeChat、開発ツール、仮想マシン、セキュリティツールなどを一括または個別選択。
6. **完了して再起動** → システム設定完了後、再起動すればすぐに新しいデスクトップを使えます。

---

## VelOS ポータブル＆インストールメディア作成ツール（VelOS-Desktop-Installer）

Rufus や balenaEtcher、コマンドライン操作を探す必要はありません。お使いの **Windows または Linux** 上で **VelOS ポータブル＆インストールメディア作成ツール**（`VelOS-Desktop-Installer-*.zip`）をそのまま実行できます：

<p align="center">
  <img src="assets/vdi-jp.png" width="85%" alt="VelOS ポータブル＆インストールメディア作成ツール" />
</p>

### 4-in-1 マルチ選択ワークフロー
VelOS の導入・持ち運びを行う**最も手軽で確実な方法**です：
- **ISO の自動認識とダウンロード**：手動で ISO を探す必要はありません。開始時に同フォルダ内の既存 ISO を自動検出し、見つからない場合は最新の GitHub Release をプログレスバー付き（キャンセル可）で自動ダウンロードします。
- **複数項目の同時選択に対応**：必要な作業を自由に組み合わせて実行できます：
  - **「VelOS インストール」項目を追加（推奨）**：`/ventoy/Images/ISO/VelOS.iso` を書き込み、USB 起動でネイティブインストーラーを利用できます。
  - **VelOS-Portable を USB に導入**：`/ventoy/Images/System/VelOS-Portable.vhd.vtoy` を作成し、「VelOS Portable を起動」を Ventoy メニューの先頭に配置します（QEMU 未導入時は同意の上で一時導入）。
  - **イメージ作成／再作成**：指定パスに固定サイズの `.vhd.vtoy` を作成、または既存イメージを直接選択してインストーラーを起動します。
- **スマート Ventoy 検出とデータ保護**：
  - 外付け USB ドライブのみを表示し、内蔵ディスクを保護します。
  - **Ventoy 導入済み USB はフォーマットしません**：既存データやテーマを維持したまま選択項目とアイコンのみを追加し、新版がある場合は無損アップデートを提案します。
  - **未導入 USB** は 2 段階の確認ダイアログ後に初期化し、VelOS 専用テーマを自動適用します。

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

---

## ライセンス・商標・謝辞

- **オープンソースライセンス**：本リポジトリのコードおよび設定ファイルは **[Apache License 2.0](../LICENSE)** の下で公開されています（Android AOSP と同様、商標権は明示的に除外されます）。
- **商標・ブランド保護**：**[TRADEMARKS.md](../TRADEMARKS.md)** をご覧ください。「VelOS」「VelAtlas」「VelLoader」「VELHLKJ」および公式ロゴは、許可なく改変版・フォーク製品の名称に使用することはできません。
- **謝辞**：VelOS を支える上流オープンソースプロジェクトの一覧は **[THANKS.md](../THANKS.md)** をご覧ください。
