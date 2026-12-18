# VelOS 可選組件管理目錄（`optional-components/`）

本目錄獨立管理安裝精靈「可選組件」板塊中顯示的所有組件，**不會被 `iso-builder/build-iso.sh` 打包進 ISO 映像檔**，而是在安裝時直接從 GitHub `Stable` 分支動態拉取。

## 目錄結構

```text
optional-components/
├── manifest.json              # 組件清單（ID、預設勾選、9 國語言名稱與說明、套件／替換／腳本）
├── README.md                  # 本說明文件
└── <component-id>/            # 各組件獨立資料夾
    ├── configs/
    │   ├── system/            # 系統級配置（對應覆蓋目標系統 /）
    │   └── user/              # 使用者級配置（自動套用至 /etc/skel 與安裝帳號，支援 __VELOS_USER__ 與新建使用者）
    ├── assets/                # 該組件附帶資源（如 wallpapers/assets/Wallpapers）
    ├── sync-whitelist.txt     # 可選：與 scripts/sync-from-host.sh 相容的同步白名單（USER:/SYS:）
    └── install.sh             # 可選：安裝收尾階段於宿主環境執行的鉤子腳本（可使用 $TARGET_MOUNT / arch-chroot）
```

## 支援能力

1. **軟體與依賴安裝**：於 `manifest.json` 填寫 `packages`（官方倉庫）與 `aur`（AUR 倉庫），將自動解析並安裝所有依賴。
2. **覆蓋與替換預裝**：
   - `replace_packages`：填寫欲移除的預裝套件名稱（以 `pacman -Rdd` 移除後再安裝新套件），實現「將 XXX 替換為 XXX」。
   - `configs/system/` 與 `configs/user/` 會在主配置之後疊加寫入，同名配置檔會自動覆蓋預裝版本。
3. **新建使用者自動繼承**：`configs/user/` 會同步寫入 `/etc/skel/`（並保留 `__VELOS_USER__` 佔位符），無論 OEM OOBE 或日後新建系統使用者皆可自動套用。
4. **從 Host 同步相容**：若組件目錄內提供 `sync-whitelist.txt`，執行 `./scripts/sync-from-host.sh` 時會自動同步並淨化路徑；若本機未安裝該組件，只會輸出提示訊息並略過，**不會報錯中斷**。
