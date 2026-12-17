# VelOS 更新日誌（累積更新紀錄）

本文件用於持續紀錄自上一個 Release 以來的所有功能新增、調整與問題修復，作為下一版本發布（Release Notes）的生成依據。

> **使用方式**：每次完成功能更新、優化或修復時（純文檔／README 修改不列入），將摘要條列新增至上方 `## [Unreleased]` 對應分類中；正式發布新版本時，將 `Unreleased` 區段整理為該版本標題並重新建立空白的 `Unreleased` 區段。

---

## [Unreleased]（下一版本累積更新）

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