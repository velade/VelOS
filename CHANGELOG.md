# VelOS 更新日誌（累積更新紀錄）

本文件用於持續紀錄自上一個 Release 以來的所有功能新增、調整與問題修復，作為下一版本發布（Release Notes）的生成依據。

> **使用方式**：每次完成功能更新、優化或修復時（純文檔／README 修改不列入），將摘要條列新增至上方 `## [Unreleased]` 對應分類中；正式發布新版本時，將 `Unreleased` 區段整理為該版本標題並重新建立空白的 `Unreleased` 區段。

---

## [Unreleased]（下一版本累積更新）

---

## [v2027.01.03-0227] - 2027-01-03（TwinDesk 換回 AppImage 與配置同步・ISO 無須更新）

> [!NOTE]
> 本次僅為**雲端套件清單、安裝腳本與配置更新（無附帶 ISO）**。VelOS 安裝精靈於安裝期間會自動從 `Stable` 分支拉取最新配置，**既有 ISO 與桌面製作工具無須重新下載或更新**。

### 🛠️ 重要變更與修復
- **TwinDesk 改回使用 Gear Lever 管理官方 AppImage**：因 AUR 上的 `twindesk-fullkvm-bin` 更新不夠及時，經常會拉取到無效或過期版本導致更新錯誤，因此移除該 AUR 套件並換回直接從官方 GitHub Release 拉取最新 `TwinDesk-FullKVM-*-x86_64.AppImage`，以確保更新及時與穩定。
  - 補齊官方要求的執行環境依賴：`gtk3`、`webkit2gtk-4.1`（`packages/core/desktop.txt`）。
  - 安裝腳本 `06-post-install.sh` 自動下載最新版本至 `~/Applications/ManagedAppimages/twindesk.appimage`（支援 `GITHUB_MIRROR` 並附直連 fallback），並建立 `/usr/local/bin/twindesk` 包裝腳本以相容 `VelLoader`。
  - 內建 Gear Lever 動態更新設定檔（`gearlever.conf`），安裝與 OEM 初始化（`05-user-config.sh` / `velos-user-init`）時會依實際使用者名稱自動計算並替換 MD5 `app.<id>`，開箱即支援在 Gear Lever 內檢查與更新。
  - 同步已淨化的 TwinDesk 系統與使用者預設設定（`/etc/twindesk/fullkvm.json`、`~/.config/MacShare/settings.json`），並加入桌面項目與圖示；同步腳本 `sync-from-host.sh` 新增自動淨化與泛化邏輯。

### ✨ 配置更新
- **同步 `linux-trackpad-driver` 系統預設配置**：更新 `/etc/linux-trackpad-driver/config.toml`（`transition_mode = "cut"`），並於 `sync-whitelist.txt` 明確排除使用者級 `~/.config/linux-trackpad-driver/`，保留由最終使用者自行產生。

---

## [v2026.12.30-1612] - 2026-12-30（配置更新・ISO 無須更新）

### ✨ 功能與體驗調整
- **新增單按 `Super`（`Mod`）切換總覽快捷鍵**：於 `configs/user/.config/niri/dms/binds.kdl` 新增 `Mod`（放開觸發 `toggle-overview`），並同步更新 Wiki 快捷鍵說明。
- **同步最新本機配置**：更新 `niri`（含 `TwinDesk drop edge` 視窗規則、`niri-overview-spotlight` 圖層規則與配色）、`DMS`（自動維持 `reduceMotion=false`）、GTK/Qt 主題與可選組件配置。

---

## [v2026.12.27-0217] - 2026-12-27（修復缺失依賴・ISO 無須更新）

### 🛠️ 問題修復
- **補齊系統與桌面腳本依賴**：於 `packages/core/desktop.txt` 明確加入 `xorg-xhost`、`zenity`、`pyside6`、`python-dbus` 與 `python-gobject`，確保 `VelLoader` 初始化、`VelLoader啟動設定` 檔案選擇對話框及 `mihomo_auto_mode.py --tray` 托盤模式皆開箱可用，啟用時無須手動補裝依賴。

---

## [v2026.12.27-0159] - 2026-12-27（關鍵依賴修復與累積更新・ISO 無須更新）

> [!NOTE]
> 本次僅為**雲端套件清單與配置更新（無附帶 ISO）**。VelOS 安裝精靈於安裝期間會自動從 `Stable` 分支拉取最新套件與配置，**既有 ISO 與桌面製作工具無須重新下載或更新**。

### 🛠️ 關鍵依賴修復
- **補回缺失的核心依賴 `quickshell`（嚴重修復）**：於 `packages/core/desktop.txt` 明確加入 `quickshell`（`extra/quickshell`）。因 `VelLoader`、`VelSplash` 與 **VelLoader啟動設定** 等腳本皆依賴 `qs` 執行，先前缺少此明確依賴會導致 Splash 與啟動項目配置介面無法正常啟動。

### ✨ 功能與體驗調整
- **替換觸控板驅動套件為 `linux-trackpad-driver-app`**：`packages/core/aur.txt` 由 `linux-trackpad-driver-git` 改為 `linux-trackpad-driver-app`（自動依賴 `linux-trackpad-driver>=0.1.7` 並附帶圖形化設定介面 **Trackpad Studio**，一般使用者無須再手動編輯設定檔）；Wiki 說明已同步更新。

### 📜 授權、商標與致謝
- 新增官方原文 **Apache License 2.0**（`LICENSE`）、商標與品牌保護政策（`TRADEMARKS.md`）與致謝名單（`THANKS.md`），並同步更新全部 9 國語言 README。

---

## [v2026.12.24-2138] - 2026-12-24（配置更新・ISO 無須更新）

> [!NOTE]
> 本次僅為**雲端配置更新（無附帶 ISO）**。VelOS 安裝精靈於安裝期間會自動從 `Stable` 分支拉取最新配置，**既有 ISO（`v2026.12.20-0920`）無須重新下載或更新**。

### ✨ 配置更新
- **同步 `niri` 最新腳本與圖示資源**：新增 `~/.config/niri/assets/{proxy-off.png,proxy-on.png}` 並更新 `mihomo_auto_mode.py`。
- **同步系統與桌面配置**：更新 `linux-trackpad-driver/config.toml`、`DankMaterialShell` / `dms`、`fcitx5` 及 GTK/Qt 主題配色。

---

## [v2026.12.20-0920] - 2026-12-20

### ✨ 功能與體驗調整
- **統一全介面字體為 PingFang TC/SC**：
  - `M3Theme.qml` 將 `uiFont` 設為 `PingFang TC, PingFang SC, Noto Sans CJK TC, sans-serif`。
  - `installer/main.py` 與 `tools/portable-creator/app.py` 啟動時自動載入內建 `PingFangTC-Regular.otf`（相容 Linux / Windows / Live ISO）。
  - `iso-builder/build-iso.sh` 同步將 `PingFangTC-Regular.otf` 打包至 Live ISO `/usr/share/fonts/PingFang/`，並以 `PingFangTC-Regular.otf` 重新子集化生成 GRUB2 雙語字體（`velos_sans_{20,26,32}.pf2`）。
- **桌面製作工具移除獨立 Arch 維護項並整合為「安裝/維護 VelOS」**：移除 `launcher.qml` 的「建立維護 Arch/VelOS 選項」卡片，改由 VelOS ISO 自身提供命令列維護模式；同步更新 9 國語言標題與 `menu_alias`。
- **ISO GRUB 引導新增「維護 VelOS（命令列）」模式並改為繁中／英語雙語選單**：新增 `velos_cli=1` 核心參數（`.zprofile` 偵測後直接進入 root Shell）；以 `NotoSansCJK-Regular.ttc`（TC 字形）子集化生成極輕量雙語 `.pf2` 字體（合計 27 KB），完整支援中前英後雙語主題與選單。
- **Live 歡迎頁新增 OOBE 式 Wi-Fi 連線彈窗、隱藏終端機快捷鍵與取消安裝（重啟／關機）按鈕**：
  - 網路檢測失敗（含 8 秒寬限期與連續 2 次失敗防誤報機制）且偵測到無線網卡時，自動彈出 OOBE 式 Wi-Fi 連線視窗（不佔用側邊欄；同時於網路錯誤卡片內提供重新開啟按鈕），並補齊 9 國語言 i18n。
  - 新增 `foot` 至 Live ISO，於 `main.qml` 綁定 `Ctrl+Alt+T` 與 `Shift+F10` 快捷鍵啟動備援終端機（不放 UI 按鈕）。
  - 新增 `bluez` / `bluez-utils` 並啟用 `bluetooth.service`，於側邊欄提供藍牙配對彈窗（僅在偵測到藍牙硬體時顯示）與 9 國語言 i18n。
  - 於歡迎頁「開始設定」旁新增同尺寸「取消安裝」（重新啟動，附確認彈窗，僅顯示於第一屏）。
- **替換 Live ISO 登入提示（`motd`）與主機名稱為 VelOS 品牌**：移除標準 `archiso` 的 Arch Linux 安裝手冊文字提示，改為簡潔的 VelOS Live 資訊，並於 `.zprofile` 啟動圖形介面之前清除 `tty1` 畫面。
- **Live ISO UEFI 引導切換為 `uefi.grub` 並內建 VelOS 風格 GRUB2 主題**：透過 `gfxterm` 與 `gfxmode="3840x2160,2560x1440,1920x1080,1280x720,auto"` 直接呼叫 UEFI GOP 取得最高原生解析度並以 `gfxpayload=keep` 交接給 Linux `simpledrm`（不影響安裝後目標系統維持 `systemd-boot`）；同步套用輕量版 VelOS GRUB2 主題（`iso-builder/profile/grub/themes/velos/`，388 KB）。
- **Portable / `.vhd.vtoy` 模式鎖定使用 `systemd-boot`**：因 `vtoyboot` 不支援 `limine` 且 VelOS 僅支援 UEFI，隨身碟與 `.vhd.vtoy` 映像模式在前端（`ModePage.qml` / `PartitionPage.qml`）隱藏引導程式選擇器並強制鎖定 `systemd-boot`，後端（`02-base.sh` / `03-system-config.sh`）同步覆寫保護。
- **安裝後開機選單智慧隱藏（`timeout=0`）**：`03-system-config.sh` 在 Portable 模式（`usb_ventoy` / `vtoy_image`）無條件隱藏引導選單；本機／OEM 模式則僅在引導程式實際管理其它作業系統啟動項時顯示選單（`timeout=3`），單系統或作為二級引導時自動隱藏（`systemd-boot`、`grub` 與 `limine` 皆支援）。
- **桌面製作工具（Portable Creator）新增本機 ISO 版本比對與 Ventoy 啟動項去重**：
  - `tools/portable-creator/app.py` 改為先向 GitHub 查詢最新 Release 版本並與本機 `velos*.iso` 進行版本號比對：線上版較新時自動重新下載；本機版本等於或高於線上版（如自行打包尚未發布的版本）時直接使用本機映像；離線無法查詢 GitHub 時則回落使用本機映像。
  - 強化 `tools/portable-creator/app.py` 與 `installer/backend/lib/vhd_helper.py` 的 `ventoy.json` 寫入邏輯：以正規化路徑／檔名比對（忽略大小寫、斜線方向與開頭 `/` 差異），確保隨身碟已有相關項目時不會重複添加 `menu_alias`、`menu_class` 或 `image_list`。

### 🛠️ 問題修復
- **統一開機選單品牌為 VelOS、移除無效的 `with speech` 項目、並啟用 `console-mode max` + 物理尺寸自適應 HiDPI 縮放**：將 systemd-boot / GRUB / loopback / syslinux 預設項更名為 `VelOS install medium`，移除 `with speech` 項目，於 `loader.conf` 加入 `console-mode max` 以請求 UEFI GOP 切換至最高原生解析度，並於 `.zprofile` 依 EDID 物理尺寸（`≤24"` 等效 1080p、`24–36"` 等效 2K、`36–50"` 等效 4K、`>50"` 等效 8K；無 EDID 時回落解析度分段：4K=`1.5`、5K/6K=`2`、8K=`3`、16K=`6`）自動設定 `QT_SCALE_FACTOR`。
- **修正安裝模式選擇頁（`ModePage.qml`）在低解析度下第 4 張卡片右側裁切的問題**：改為響應式 `GridLayout`，寬螢幕維持置中 4 欄，窄螢幕自動切換為緊湊 2×2 網格，確保在任何解析度下都能完整顯示。
- **修正實機（含 NVIDIA RTX 5070 / Blackwell）Live ISO 無法啟動圖形化安裝精靈並卡在開機畫面的問題**：
  - 於 Live ISO 的 systemd-boot、GRUB、loopback 與 syslinux 預設啟動項加入 `modprobe.blacklist=nouveau`（僅影響 Live 環境，目標系統仍會自動偵測 NVIDIA 並安裝 `nvidia-open`），並新增 **Safe Graphics Mode (`nomodeset modprobe.blacklist=nouveau`)** 與 **Legacy NVIDIA (`nouveau`)**（供 GTX 10 系列以前舊 N 卡啟用原生 KMS 解析度）開機選項。
  - 重構 `iso-builder/profile/airootfs/root/.zprofile`：啟動 `cage` 前等待 `/run/seatd.sock` 就緒（最長 5 秒）；偵測到 `nomodeset`、未載入 `nvidia` 或 `nouveau` 驅動的 NVIDIA 顯示卡，或僅有通用幀緩衝（`simpledrm` / `efifb` / `vesafb`）時，直接啟用安全軟體渲染（`WLR_RENDERER=pixman`、`WLR_DRM_NO_MODIFIERS=1`、`LIBGL_ALWAYS_SOFTWARE=1`、`QT_QUICK_BACKEND=software`）；硬體渲染失敗時自動回落至軟體渲染；移除盲目的無限重啟迴圈，若雙模式皆失敗則於 `tty1` 輸出 `/tmp/velos-gui.log` 最後 25 行並退回可用的 root Shell。
- **修正分區管理員暗化遮罩僅覆蓋右側內容區的問題**：將 `PartitionManagerDialog.qml` 掛載至 `Overlay.overlay`（`radius: 18`、統一遮罩色 `#75000000`），使其覆蓋整個視窗。

---

## [v2026.12.19-0652] - 2026-12-19

### ✨ 功能與體驗調整
- **新增「可選組件」板塊與獨立雲端管理目錄（`optional-components/`）**：
  - 建立獨立的 `optional-components/` 目錄並移除 `optional-assets/`（將桌布包併入 `optional-components/wallpapers/` 統一管理，且**預設不勾選附帶**，避免未獲授權或不符合個人偏好的桌布自動安裝），打包 ISO 時不納入映像，改於安裝精靈執行期間直接從 GitHub `Stable` 分支即時拉取清單與所需組件。
  - `OptionalPage.qml` 改為分類折疊式管理介面（10 大分類、共 49 項可選組件），支援：**系統外觀與擴展**（桌布包預設不附帶、Flatpak）、**Windows 執行環境（Faugus/Wine，附相容性限制說明）**、**WeChat / 微信**（獨立項目，自動加入 Dock）、**辦公套件**（CUPS 列印、WPS Office 依地區語言動態匹配 `wps-office-mui-*`）、**Steam 遊戲平台**、**VR 虛擬實境套件**、**開發者套裝**（VSCodium／VS Code 二選一並自動對應設定與 Dock `'codium'`/`'code'`、Docker、Node.js/npm、Go、Rust、GitHub CLI、linux-headers）、**虛擬機**（QEMU/KVM 全套、VirtualBox 預設不選中）、**網安與運維**（含 `gparted` 等 27 項獨立工具子項）、**預裝軟體替換（不推薦）**（展開前彈窗警告，支援將 `google-chrome` 替換為 `chromium`/`firefox`、將 `dux-files` 替換為 `nautilus`/`dolphin` 並自動更新 Dock 圖示綁定）。
  - 後端 `07-optional.sh` 支援 `replace_packages`（覆蓋／替換預裝套件）、`packages`／`aur`、`configs/{system,user}` 覆蓋預裝並同步寫入 `/etc/skel`（支援新建使用者自動繼承），且 `scripts/sync-from-host.sh` 相容同步各組件白名單（本機未安裝時僅提示並略過）。
- **全新原創 VelOS「VO」毛玻璃預設桌布**：基於 VelOS Logo 設計柔和霧藍灰淺色主題背景搭配 80% 霧面毛玻璃質感的原創預設桌布；不論是否勾選桌布包，首次進入桌面皆預設顯示此桌布，僅從下一次輪播起才切換至桌布包。
- **Google Chrome 開箱預設與 Vel New Tab 擴充**：改用系統層級 `/opt/google/chrome/initial_preferences` 套用 GTK 主題、使用系統標題列與邊框、顯示首頁按鈕與隱藏書籤列（不跳過首次啟動導覽），並透過 `/opt/google/chrome/extensions/` 自動安裝且啟用 **Vel New Tab** 擴充功能（無企業管理提示，可自由停用或移除）。`wechat`、`vscodium`、`vscode` 可選組件釘選至 Dock 時依 Host 順序自動插入 `google-chrome` 之後、`youtube` 之前。
- **`packages` 優先雲端拉取並保留本地回落**：安裝時改為優先自 GitHub 目標分支拉取最新 `packages` 清單，若失敗則自動回落使用 ISO 內建副本。
- **新增離線安裝版打包選項（`--offline`，官方不發布／不推薦）**：支援透過 `sudo ./iso-builder/build-iso.sh --offline` 自行建置完整離線安裝版 ISO，自動納入 `configs`、`optional-components`、核心與可選組件 AUR 套件（`local-repo`）及官方套件遞迴依賴（`offline-repo`）；連網時仍優先採用線上最新方案，斷網或失敗時自動回落本地倉庫。
- **帳號頁面支援 DisplayName 與 Username 分離**：使用者可自由輸入任意大小寫、空格或本地語言作為顯示名稱（`display_name`），前端即時自動擷取第一個字母數字詞段生成合規的系統登入帳號（`username`，手動修改後不再自動覆寫），並寫入 GECOS 顯示名稱。
- **新增安裝精靈測試模式（`--test` / `VELOS_TEST_MODE=1`）**：支援免 root 完整試跑 8 步驟 UI 與後端全流程（不建立磁碟或映像檔案）。
- **核心影音與錄製依賴納入 ISO 主體**：於 `packages/core/desktop.txt` 補齊 `celluloid`、`shotwell`、`gpu-screen-recorder`、`slurp`、`wl-clipboard`、`ffmpeg`、`pipewire`、`libpulse`、`libnotify`（並排除 `kdeconnect`）。

### 🛠️ 問題修復與穩定性優化
- 修正 GitHub 鏡像站測速後 URL 缺少 `/` 與健康直連優先權問題，並加入直連回落與 `timeout` 保護。
- 修正 `retry_cmd` 重試 5 次失敗後誤回傳 `0` 導致後續步驟繼續執行的問題，以及 `pacstrap` 重試前自動清理並重刷套件資料庫。
- 強化 `07-optional.sh` 與 `wps/install.sh` 的非互動 `yay` 執行安全與 `OptionalPage.qml` 在 QEMU 下的滾動佈局效能。
- 修正 `scripts/build-test-repo.sh` 在 `OPT_AUR` 為空時因 `set -eo pipefail` 提前退出的問題。

---

## [v2026.12.17-1948] - 2026-12-17

### ✨ 功能與體驗調整
- **重構 `VelOS-Desktop-Installer` 桌面製作工具**：
  - 移除手動選擇 ISO，改為點擊開始後優先自動識別同目錄既有映像，若無則從 GitHub 最新 Release 下載至腳本目錄（支援單一 `.iso` 與分段 `.iso.7z.*`），並提供即時下載進度條與「取消」按鈕。
  - 改為四合一多選勾選卡片：可同時勾選「建立安裝 VelOS 選項（`VelOS.iso`）」、「安裝 VelOS-Portable 到隨身碟（`VelOS-Portable.vhd.vtoy`，`menu_alias` 置於第一位）」、「建立／開啟本地 `.vhd.vtoy` 映像（若選取現有映像直接啟動安裝精靈）」、「建立維護 Arch/VelOS 選項（自動下載官方 `archlinux.iso`）」。
  - 自動偵測隨身碟 Ventoy 狀態：已安裝 Ventoy 的隨身碟絕不格式化，保留原有 `control`／主題／自訂項目（僅依勾選寫入 `menu_alias`、`menu_class`、`image_list` 並補充對應主題圖標），偵測到新版時彈窗詢問是否無損更新（`-u`）；未安裝 Ventoy 時以兩次連續彈窗確認後初始化並套用 VelOS 主題與字型。
  - 優化雙平台提權流程（Linux 合併為單一 `pkexec` 腳本＋`udisksctl` 掛載，Windows 啟動時單次 UAC 提權）、加入彈窗淡入縮放動畫與操作完成結果彈窗；從桌面程式啟動 QEMU 時改傳 `VELOS_DESKTOP_MODE=vhd`，安裝精靈模式頁顯示「安裝系統到映像（.vhd.vtoy）」。
- **歡迎頁四段式線路優選與並行下載測速**：第一屏整合為單一線路優選卡片與四段式細條膠囊進度條（網路連通 → Arch 鏡像 → AUR 倉庫 → GitHub 節點），改以 `ThreadPoolExecutor` 並行進行實際下載吞吐量（`MB/s`）與雙次穩定性複測；全部亮綠通過後方可開始安裝，失敗時明確提示失敗項目，測速結果同步至目標系統 `/etc/pacman.d/mirrorlist`（修正行尾註解導致 `URL rejected: Bad fragment` 的問題）與 `/etc/velos-mirrors.conf`。
- **ISO 配置並行拉取與按需下載**：`iso-builder/build-iso.sh` 不再將 `configs/` 與 `optional-assets/` 打入 ISO 內，改由 `install-runner.sh` 於 `pacstrap` 期間在背景並行從 GitHub `Stable` 穩定分支拉取配置，且僅在使用者勾選預裝桌布包時才下載 `optional-assets/`；測試建置統一預設使用 `test` 作為版本號。
- **安裝失敗頁支援一鍵匯出日誌**：新增「匯出日誌」按鈕與資料夾選擇器，方便將完整 `/tmp/velos-install.log` 匯出至本機或隨身碟。
- **精簡預設圖標與多餘主題套件**：`sync-whitelist.txt` 不再同步 `~/.local/share/icons`（由 `dux-icons` 與保留的 `papirus-icon-theme` 負責），並精簡 `aur.txt` / `desktop.txt` 中的多餘游標與 GTK/Kvantum 主題（游標僅保留 `bibata-material-cursor-theme-bin`）。
- **全面統一為 SI（1000 進制）容量標準**：安裝精靈、分區管理員、USB 4K 測速、`.vhd.vtoy` 建立器及桌面製作工具（`VelOS-Desktop-Installer`）的容量計算與 9 國語言顯示標籤全面統一為 `KB` / `MB` / `GB` / `TB`，與桌面檔案管理器 `dux-files` 保持一致（最低安裝門檻 `32 GB`）。

### ⚡ 優化與瘦身
- **正式版 ISO 與桌面製作工具大幅瘦身**：正式版 ISO 透過配置雲端拉取與精簡預設資源縮減至 **`1.6 GB`**（`1.52 GiB`，單檔可直接上傳 GitHub Release）；`VelOS-Desktop-Installer` 僅打包執行期必要元件與 Ventoy 主題／字型（`11 MB`）。

---

## [v2026.12.16-2129] - 2026-12-16（`Stable` 分支基線）

- 首次公開發布 VelOS 映像與全平台桌面製作工具（`VelOS-Desktop-Installer`）。
- 支援四合一安裝模式（本機硬碟、OEM 預裝 OOBE、VelOS Portable 隨身系統、`.vhd.vtoy` 映像），內建分區管理員、9 國語言介面與 `vtoyboot-enhanced`（含 `systemd` initramfs 支援）。