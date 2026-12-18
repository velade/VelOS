# VelOS 更新日誌（累積更新紀錄）

本文件用於持續紀錄自上一個 Release 以來的所有功能新增、調整與問題修復，作為下一版本發布（Release Notes）的生成依據。

> **使用方式**：每次完成功能更新、優化或修復時（純文檔／README 修改不列入），將摘要條列新增至上方 `## [Unreleased]` 對應分類中；正式發布新版本時，將 `Unreleased` 區段整理為該版本標題並重新建立空白的 `Unreleased` 區段。

---

## [Unreleased]（下一版本累積更新）

### ✨ 功能與體驗調整
- **新增「可選組件」板塊與獨立雲端管理目錄（`optional-components/`）**：
  - 建立獨立的 `optional-components/` 目錄並移除 `optional-assets/`（將預裝桌布包併入 `optional-components/wallpapers/` 統一管理），打包 ISO 時不納入映像，改於安裝精靈執行期間直接從 GitHub `Stable` 分支即時拉取清單與所需組件。
  - `OptionalPage.qml` 改為分類折疊式管理介面（7 大分類、共 49 項可選組件），支援：**系統外觀與擴展**（桌布包、Flatpak）、**Windows 執行環境與遊戲**（Faugus Launcher/Wine 附限制說明、Steam、VR 套件，均已淨化個人帳號與頭顯/SteamLink 配對紀錄）、**辦公與通訊**（CUPS 列印、WPS Office 依地區語言動態匹配 `wps-office-mui-*`、WeChat 自動加入 Dock）、**開發者套裝**（VSCodium／VS Code 二選一並自動對應設定與 Dock `'codium'`/`'code'`、Docker、Node.js/npm、Go、Rust、GitHub CLI、linux-headers）、**虛擬機**（QEMU/KVM 全套、VirtualBox 預設不選中）、**網安與運維**（含 `gparted` 等 27 項獨立工具子項）、**預裝軟體替換（不推薦）**（支援將 `google-chrome` 替換為 `chromium`/`firefox`、將 `dux-files` 替換為 `nautilus`/`dolphin` 並自動更新 Dock 圖示綁定）。
  - 後端 `07-optional.sh` 支援 `replace_packages`（覆蓋／替換預裝套件）、`packages`／`aur`、`configs/{system,user}` 覆蓋預裝並同步寫入 `/etc/skel`（支援新建使用者自動繼承），且 `scripts/sync-from-host.sh` 相容同步各組件白名單（本機未安裝時僅提示並略過）。
- **Google Chrome 預設外觀繼承與 Dock 釘選排序對齊**：`sync-from-host.sh` 新增同步並淨化 Chrome `Preferences`（保留 `custom_chrome_frame: false`「使用系統標題列與邊框」與系統主題跟隨）；`wechat`、`vscodium`、`vscode` 可選組件釘選至 Dock 時依 Host 順序自動插入 `google-chrome` 之後、`youtube` 之前。
- **帳號頁面支援 DisplayName 與 Username 分離**：使用者可自由輸入任意大小寫、空格或本地語言作為顯示名稱（`display_name`），前端即時透過 `sanitize_username` 轉換並預覽合規的 POSIX 系統登入帳號（`username`），並於系統安裝（`03-system-config.sh`）與 OEM OOBE（`oobe-apply.sh`）建置帳號時寫入 GECOS 顯示名稱。
- **新增安裝精靈測試模式（`--test` / `VELOS_TEST_MODE=1`）**：支援免 root 完整試跑 8 步驟 UI 與後端全流程（透過 `/tmp/velos-test-target` 記憶體暫存區與 `PATH` 命令屏蔽層攔截磁碟格式化、分區、`pacstrap`/`pacman`/`yay` 與 `arch-chroot` 寫入），可在不改動任何實體磁碟與不等待套件下載的情況下驗證配置部署、佔位符展開與可選組件邏輯。
- **核心影音與錄製依賴納入 ISO 主體**：於 `packages/core/desktop.txt` 補齊 `celluloid`、`shotwell`、`gpu-screen-recorder`、`slurp`、`wl-clipboard`、`ffmpeg`、`pipewire`、`libpulse`、`libnotify`（並排除 `kdeconnect`）。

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