<p align="center">
  <img src="docs/assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <b>繁體中文</b> ·
  <a href="docs/README.zh-CN.md">简体中文</a> ·
  <a href="docs/README.en.md">English</a> ·
  <a href="docs/README.ja.md">日本語</a> ·
  <a href="docs/README.ko.md">한국어</a> ·
  <a href="docs/README.de.md">Deutsch</a> ·
  <a href="docs/README.fr.md">Français</a> ·
  <a href="docs/README.es.md">Español</a> ·
  <a href="docs/README.ru.md">Русский</a>
</p>

> [!WARNING]
> **開發分支提示**：`main` 分支為開發中分支，尚未完成完整測試，無法保證建置與安裝一定成功。如果您有自行建置 ISO 並穩定使用的需求，請務必改從 **`Stable`** 分支 clone：
> ```bash
> git clone -b Stable https://github.com/velade/VelOS.git
> ```

**VelOS** 是一個專為一般使用者設計的現代化桌面作業系統——即使你從未接觸過 Linux 指令，也能輕鬆完成安裝並立即開始日常使用。

開機進入系統的流程簡單直覺：沒有繁瑣的前置步驟，開機畫面就是圖形化安裝嚮導；只要跟著畫面點選時區、語言、磁碟與帳號設定，系統就會自動完成其餘所有準備工作。

---

## 為什麼選擇 VelOS？

- **原生完備，不用懂指令也能上手**
  從安裝畫面、登入介面到桌面環境，全程提供完整的圖形化操作體驗與繁體中文介面，內建中文注音輸入法與常用字體，裝好就能直接上網、處理文件、聽音樂或看影片。

- **每次安裝都是最新狀態**
  不同於傳統固定版本的系統映像檔，VelOS 在安裝當下直接透過網路取得最新版的系統與軟體。你不需要在剛裝好系統後，再花時間面對一大堆跨版本的系統更新。

- **硬體自動偵測，省去驅動煩惱**
  安裝過程會自動辨識你的處理器與顯示卡（包含 Intel、AMD 與 NVIDIA），並自動配置合適的驅動與圖形加速，不需要手動查詢型號或自己安裝驅動程式。

- **現代化桌面與流暢體驗**
  採用簡潔美觀的桌面設計、柔和的視覺主題與滑順的視窗操作體驗，並貼心配置好常用捷徑與桌面工具，讓介面保持清爽又不失實用性。

- **整合常用軟體與跨平台工具**
  預先準備好瀏覽器、圖形化軟體商店、AppImage 管理工具與跨裝置協作工具（如桌面滑鼠鍵盤共享與手機畫面鏡像啟動器），想裝新軟體透過視覺化商店即可輕鬆完成。

- **為單一用戶優化，亦支援新建帳號繼承**
  系統預設針對單一日常使用者情境最佳化（開機與鎖屏介面簡潔直覺）；若同一台電腦確實需要新增其他帳號，系統仍會透過初始化模板讓新帳號在首次登入時自動套用桌面主題與設定（需在設定中心開啟登入頭像切換功能）。

- **獨有的軟體與補釘**
  納入獨家開發與維護的系統生態組件，包括圖形化 `VelLoader`（完全重構的開機自啟動管理架構與無縫登入過渡 Splash）、`Scrcpy Launcher`、Material You 膠囊輸入法主題、`vtoyboot-enhanced`（支援 `systemd` initramfs 與指定磁碟部署）以及為桌面與可攜式體驗打磨的專屬補釘。

- **精調的系統預設**
  從 Apple Magic Trackpad 滑動曲線與雙段壓感、磨砂玻璃視覺透明度，到 Niri 模組化配置檔案、預設快捷鍵、視窗規則與字體排版，開機即呈現調校完成的最佳狀態。Google Chrome 亦透過系統層級 `initial_preferences` 預先套用 GTK 主題、系統標題列與邊框、顯示首頁按鈕與隱藏書籤列，並自動安裝且啟用 **Vel New Tab** 新分頁擴充功能（使用者之後仍可自由調整或移除，且無企業管理提示）。

- **深度訂製的自動化腳本**
  內建多套系統級與安裝部署腳本，涵蓋跨硬體顯卡偵測切換、使用者環境初始化泛化、以及多模式自動化安裝與設定繼承。

- **獨有的背景系統服務**
  透過 `velos-gpu-detect.service`（隨身系統跨機自動偵測並切換 NVIDIA/開源驅動）、`velos-user-init.service` 與 `velos-first-login.service` 等專屬服務，確保跨硬體隨插即用與帳號配置穩定生效。

---

## 下載建議

由於 VelOS 的 GitHub Releases 會經常發布**僅涉及功能與配置更新、無須更新 ISO 或桌面製作工具**的版本，直接在 Releases 列表中查找檔案並不方便。

**推薦前往官方網站下載**：[**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
（官網會自動過濾無映像檔的配置更新，並始終提供最新版 **桌面製作工具** 與 **ISO 映像** 的直連下載。）

---

## 桌面與功能預覽

### 精緻磨砂玻璃桌面與無限橫向滾動
> 精心調校的磨砂玻璃層次質感，搭配寬廣的橫向滾動視窗佈局，告別視窗重疊與空間壓迫，多視窗並行也能保有從容舒展的視野。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/5.png" alt="磨砂玻璃質感桌面" /><br/>
      <sub><b>磨砂玻璃質感與動態桌布配色</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/4.png" alt="無限橫向滾動視窗" /><br/>
      <sub><b>無限橫向滾動工作區</b></sub>
    </td>
  </tr>
</table>

### 豐富預設快捷鍵與平滑登入載入
> 常用瀏覽器、終端機、檔案管理器與 AI 助手皆已預設快捷鍵一鍵直達；登入後的載入空窗由 Splash 平滑過渡，搭配完整圖形化的開機自啟動管理。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/2.png" alt="預設快捷鍵一覽" /><br/>
      <sub><b>常用功能一鍵直達</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/9.png" alt="自啟動管理與登入過渡" /><br/>
      <sub><b>圖形化自啟動配置與平滑載入</b></sub>
    </td>
  </tr>
</table>

### 視覺化應用商店與跨裝置無縫互聯
> 內建圖形化應用商店，不用敲指令就能搜尋安裝軟體；同時預裝 TwinDesk 與圖形化手機投屏工具，輕鬆串聯電腦與手機。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/6.png" alt="圖形化應用商店" /><br/>
      <sub><b>圖形化軟體中心，像手機一樣裝應用</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/3.png" alt="TwinDesk 跨裝置互聯" /><br/>
      <sub><b>內建 TwinDesk 跨裝置共享</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/assets/7.png" alt="手機投屏與控制" /><br/>
      <sub><b>超低延遲手機投屏與圖形啟動器</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/assets/8.png" alt="膠囊輸入法主題" /><br/>
      <sub><b>獨家訂製 Material You 膠囊輸入法（預設蘋果字體排版）</b></sub>
    </td>
  </tr>
</table>

---

## 核心設計理念

- **現代、美觀、易用為先**：所有視覺層次、動畫曲線與功能配置都以「現代、美觀、易用」為出發點，讓桌面成為日常享受，而不是需要學習成本的負擔。
- **務實取向，不受教條束縛**：不刻意迎合傳統的極簡主義或教條式規範——只要能讓日常使用更順暢、更完整（包含實用的商業軟體、硬體驅動與跨裝置工具），VelOS 都會大方納入。
- **流暢體驗優先於過度防禦**：個人桌面不是嚴苛的企業伺服器。VelOS 不會為了追求過度渲染的安全隔離而犧牲軟體互通性與操作便利性，而是將系統整合度與使用體驗擺在第一位。

---

## 系統定位與適用人群說明

VelOS 是一個以**實際使用體驗**為核心的發行版，預設為你啟用了完整的社群軟體與 32 位元相容支援，並預先安裝了實用的商業軟體（如 Google Chrome 與各類硬體驅動）。如果你符合以下任一情況，VelOS 可能不太適合你：

- 排斥或完全不打算使用社群軟體來源與 32 位元相容軟體庫的使用者
- 嚴格堅持純粹自由軟體（FOSS）理念、不接受任何專有或閉源商業軟體的使用者
- 將嚴格安全隔離與最小權限模型視為最高準則，而非以日常便利體驗為優先的使用者
- 喜歡從零開始親手挑選並組裝每一個系統元件的進階玩家

---

## 原生圖形化安裝精靈

VelOS 內建自主設計的圖形化安裝精靈，從開機進入 Live 環境到完成部署皆提供統一、直覺的體驗：

- **完全契合 VelOS 整體風格**：採用與桌面一致的 Material You 視覺語言、圓角層次與 9 國語言介面，從安裝第一眼就感受到與系統一脈相承的質感。
- **首創四合一融合架構**：將**一般安裝（本機硬碟）**、**OEM 出廠預裝（OOBE）**、**可攜式安裝（VelOS Portable 隨身系統）**與**可啟動安裝盤製作**融合於同一套安裝精靈中，滿足個人主力機、裝機交付與隨身攜帶等所有場景。

  <p align="center">
    <img src="docs/assets/installer-tw.png" width="85%" alt="VelOS 原生圖形化安裝精靈介面" />
  </p>

- **內建分區管理員與並行加速**：支援全自動 GPT 分區或雙系統手動指定分區（含內建分區管理與空間預留計算）；選定磁碟與引導後立即於背景開始安裝基礎系統，同時進行區域與帳號設定，大幅縮短等待時間。

  <p align="center">
    <img src="docs/assets/partmgr-tw.png" width="85%" alt="VelOS 內建分區管理員介面" />
  </p>

- **雲端「可選組件」按需擴充**：獨立管理於 `optional-components/`，不佔用 ISO 本體體積，安裝時即時自 GitHub 拉取清單。支援一鍵套用各分類預設組合（系統外觀、Windows 執行環境與遊戲、辦公、WeChat、開發者套裝、虛擬機、網安與運維），亦可展開進行進階自訂或替換預裝組件，並支援 OEM 模式與新建使用者自動繼承。

  <p align="center">
    <img src="docs/assets/optional-tw.png" width="85%" alt="VelOS 可選組件介面" />
  </p>
- **雲安裝版與離線安裝版雙模式**：
  - **雲安裝版（預設／`--release`）**：體積輕巧，安裝時自 GitHub 目標分支（正式版 `Stable`、測試版 `main`）即時取得最新 `configs`、`optional-components` 與 `packages`（其中 `packages` 保留 ISO 本地副本作為回落備援），須通過網路與鏡像站測速後開始安裝。
  - **離線安裝版（`--offline`，不推薦／官方不發布）**：將 `configs`、`optional-components`、`packages`、AUR 與官方套件依賴完整封裝進 ISO。**連網時仍優先採用線上最新方案與鏡像站優選**；斷網或線上安裝失敗時可自動無縫回落至內建離線倉庫完成安裝。官方不會提供此版本的預建映像，如有需要請自行建置，且**僅在確實需要在無法連網的機器上安裝時才使用**。

---

## 安裝體驗一覽

1. **製作開機隨身碟並開機** → 直接進入圖形化安裝精靈（檢查網路並選擇介面語言）。
2. **選擇安裝模式** → 支援安裝到本機硬碟、OEM 預裝（OOBE）、VelOS Portable 隨身系統或 `.vhd.vtoy` 映像。
3. **設定磁碟與開機管理** → 選擇自動或手動分區與 UEFI 開機載入器；按下「開始安裝系統」後即於背景先行安裝基礎套件。
4. **設定區域與語言、使用者帳號** → 選擇時區、語系並設定顯示名稱與登入帳號密碼（OEM 模式自動跳過並於下次開機進入 OOBE）。
5. **選擇可選組件** → 可一鍵勾選所需分類預設組合（桌布包、Faugus/Wine、Steam、VR、辦公／WeChat、開發者套裝、虛擬機、網安運維等），或展開單獨微調（OEM 模式同樣可用）。
6. **自動完成並重啟** → 等待系統配置與驅動收尾完成，重新開機即可進入全新 VelOS 桌面。

---

## VelOS 隨身工具與安裝盤製作器（VelOS-Desktop-Installer）

不想另外尋找 Rufus、balenaEtcher 或研究指令列寫盤工具？你可以直接在現有的 **Windows 或 Linux** 桌面系統中執行隨附的 **VelOS 隨身工具與安裝盤製作器**（`VelOS-Desktop-Installer-*.zip`），透過圖形化介面一鍵完成製作：

<p align="center">
  <img src="docs/assets/vdi-tw.png" width="85%" alt="VelOS 隨身工具與安裝盤製作器介面" />
</p>

### 四合一多選製作模式
對於大多數想安裝或隨身攜帶 VelOS 的使用者來說，這是**最快、最無痛**的方式：
- **自動取得最新映像**：無需手動尋找或挑選 ISO；點擊「開始執行」後會優先自動識別同目錄既有映像，若無則自動從 GitHub 最新 Release 下載（附即時下載進度條與「取消」按鈕）。
- **自由多選、一次完成**：可依需求同時勾選以下項目：
  - **建立「安裝 VelOS」選項（預設推薦）**：免虛擬機直接寫入 `/ventoy/Images/ISO/VelOS.iso`，重開機從隨身碟啟動即可進入完整原生安裝精靈（支援本機安裝、OEM 與 Portable 模式）。
  - **將 VelOS-Portable 安裝到隨身碟**：在隨身碟部署 `/ventoy/Images/System/VelOS-Portable.vhd.vtoy`，並自動將「啟動 VelOS Portable」置於 Ventoy 開機選單第一位（若本機缺少 QEMU 會於詢問同意後臨時部署）。
  - **建立／重新建立映像檔**：在自訂路徑建立固定大小的 `.vhd.vtoy` 虛擬映像；若選取已有的 `.vhd.vtoy` 映像檔，將直接啟動安裝精靈進行安裝或維護。
- **智慧 Ventoy 偵測與防呆保護**：
  - 僅列出外接 USB 隨身碟（自動排除本機硬碟），避免誤操作系統碟。
  - **已安裝 Ventoy 的隨身碟絕不格式化**：完整保留原有資料、自訂主題與設定，僅加入本次勾選的開機項目與對應圖標；若偵測到新版 Ventoy 亦會彈窗提供無損升級選項。
  - **全新隨身碟**：初始化格式化前會透過兩次連續彈窗再次確認，並自動部署最新版 Ventoy 與專屬 VelOS 開機主題。

---

## 自行打包說明

### 專案結構簡介

```text
VelOS_ISO/
├── configs/           # 系統與桌面預設外觀及使用者環境模板
├── installer/         # 圖形化安裝嚮導介面與安裝流程
├── iso-builder/         # 光碟映像檔（ISO）打包設定
├── optional-components/ # 雲端按需拉取的可選組件（含桌布包、應用與配置）
├── packages/            # 各類系統與桌面元件清單（優先自 GitHub 拉取，保留本地回落）
└── scripts/           # 維護、同步與虛擬機測試腳本
```

### 1. 自行打包所需工具
請在 Arch Linux / VelOS 環境下安裝以下套件：
- **核心建置**：`archiso`（提供 `mkarchiso`）、`rsync`、`jq`、`python`、`curl`
- **建置測試用本地倉庫（選用）**：`pacman-contrib`（提供 `pactree`）、`yay`

### 2. 同步本機配置（`scripts/sync-from-host.sh`）
- **功能**：依 `scripts/sync-whitelist.txt` 將目前主機上的桌面設定與系統配置同步至倉庫的 `configs/`，並自動執行隱私淨化與路徑佔位符（`__VELOS_USER__`）泛化。
- **重要前提**：請務必在**原版（未大幅修改或替換核心桌面組件）的 VelOS** 上執行此腳本。若本機已自行替換合成器、Shell、Greeter 或大量結構性組件，同步過去的配置高機率會與倉庫內安裝清單不相容而造成錯誤。

```bash
./scripts/sync-from-host.sh
```

### 3. 建置測試用本地倉庫（`scripts/build-test-repo.sh`）
- **功能**：解析 `packages/core/aur.txt` 的 AUR 套件與相依樹並打包至 `local-repo/`，供測試模式 ISO 使用，避免反覆安裝測試時重複編譯或觸發 AUR Rate Limit。
- **增量更新與可選組件支援**：預設會自動檢查並補齊 `local-repo/` 中缺失或有新版可更新的套件；加上 `--include-optional` 會一併納入 `optional-components/manifest.json` 內的 AUR 套件與相依樹（`--offline` 打包會自動呼叫此選項）；若需全部重打則加上 `--clean`。

```bash
./scripts/build-test-repo.sh
# 一併建置可選組件所需的 AUR 套件
./scripts/build-test-repo.sh --include-optional
```

### 4. QEMU 虛擬機完整測試（`scripts/test-vm.sh`）
- **測試所需工具**：`qemu-desktop`（含 `qemu-img`、`qemu-system-x86_64` 及 GTK + VirGL 3D 支援）、`edk2-ovmf`（UEFI 韌體）與已啟用的 KVM 硬體虛擬化。
- **功能**：一鍵清理舊測試暫存（保留 `local-repo/`）→ 同步配置 → 增量更新 `local-repo/` → 打包測試版 ISO → 啟動 QEMU（含 3D 加速）進行完整安裝測試。
- **常用控制參數**（可自由組合）：
  - `--no-config-sync`：跳過 `sync-from-host.sh`（若目前系統不是原版 VelOS、只想單純測試打包時使用）
  - `--no-repo-update`：跳過 `build-test-repo.sh`
  - `--no-clean` / `--keep-disk`：跳過清理暫存檔，或保留現有 40G 測試虛擬磁碟
  - `--no-build`：跳過打包（自動包含 `--no-clean`），直接使用 `out/` 中最新的 ISO 啟動測試
  - `--windowed`：改以視窗模式啟動 QEMU 並顯示選單列（預設為全螢幕隱藏選單列）
  - `--boot`：直接從已安裝好的測試磁碟開機（例如驗證 OEM OOBE）
  - `--with-usb`：額外附加一顆虛擬 USB 隨身碟（`.vm-test/velos-test-usb.qcow2`，預設 `64G` 稀疏映像）供測試 Portable 模式
  - `--usb-size <SIZE>`：自訂虛擬 USB 隨身碟容量（同時自動啟用 `--with-usb`，例如 `--usb-size 128G`）
  - `--boot-usb`：直接從已安裝好的虛擬 USB 隨身碟開機（驗證 Ventoy 選單與 Portable 系統啟動）

```bash
# 一鍵打包並進入 QEMU 完整安裝測試
./scripts/test-vm.sh

# 非原版環境純測打包，並以視窗模式執行 QEMU
./scripts/test-vm.sh --no-config-sync

# 附加虛擬隨身碟測試 Portable 安裝模式，完成後直接從虛擬隨身碟開機驗證
./scripts/test-vm.sh --with-usb
./scripts/test-vm.sh --boot-usb

# 直接開機測試已安裝的虛擬磁碟
./scripts/test-vm.sh --boot
```

> **強烈建議**：在將映像檔正式打包（`--release`）並用於實體機安裝之前，請務必先透過 QEMU 完成至少一次完整的安裝與開機測試，確認流程、桌面與登入畫面皆正常無誤。

### 5. 打包正式發布版與離線安裝版映像檔
- **正式雲安裝版（`--release`）**：不附帶 `local-repo/`，安裝時全數自 `Stable` 分支與線上軟體源取得最新配置與套件；建置完成的映像檔會存放在 `out/` 目錄中。
- **離線安裝版（`--offline`，不推薦／官方不發布）**：可單獨使用（測試離線版，輸出 `velos-offline-test-x86_64.iso`）或搭配 `--release`（正式離線版）。腳本會自動執行 `build-test-repo.sh --include-optional` 更新所有核心與可選組件 AUR 套件，並遞迴解析快取官方 `pacman` 依賴至 `offline-repo/`，連同 `configs/` 與 `optional-components/` 一併打包進 ISO。離線版安裝時仍優先走線上最新方案，斷網或連線失敗時自動回落本地倉庫。官方不會發布離線版映像，**僅在確實需要在無法連網的機器上安裝時才自行建置使用**。

```bash
# 正式雲安裝版
sudo ./iso-builder/build-iso.sh --release

# 測試離線安裝版
sudo ./iso-builder/build-iso.sh --offline

# 正式離線安裝版
sudo ./iso-builder/build-iso.sh --release --offline
```

---

## 授權條款、商標與致謝

- **開源授權**：本倉庫程式碼與配置以 **[Apache License 2.0](LICENSE)** 授權釋出（排除商標權授權）。
- **商標與品牌保護**：請參閱 **[TRADEMARKS.md](TRADEMARKS.md)**——「VelOS」、「VelAtlas」、「VelLoader」、「VELHLKJ / 化龍科技」及官方標誌受商標政策保護，未經授權不得用於修改版／分支產品命名。
- **致謝名單**：請參閱 **[THANKS.md](THANKS.md)**，感謝所有支撐 VelOS 的上游開源專案與貢獻者。
