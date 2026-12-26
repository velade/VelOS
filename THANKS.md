# 致謝名單（Acknowledgments）

**VelOS** 建立於眾多優秀開源專案與社群貢獻之上。在此向所有上游專案與開發者致上誠摯感謝！

> 註：各第三方軟體套件、字體與資源之著作權均歸其原作者所有，並各自適用其原始授權條款。

---

## 核心系統與引導底座
- **[Arch Linux](https://archlinux.org/)** — 簡潔、現代、滾動更新的 Linux 發行版底座
- **[Linux Kernel](https://www.kernel.org/)** — 作業系統核心
- **[systemd](https://systemd.io/)** — 系統與服務管理器、`systemd-boot` 引導程式
- **[mkinitcpio](https://gitlab.archlinux.org/archlinux/mkinitcpio/mkinitcpio)** & **[archiso](https://gitlab.archlinux.org/archlinux/archiso)** — initramfs 與 Live ISO 建置工具鏈
- **[GNU GRUB](https://www.gnu.org/software/grub/)** — Live ISO UEFI 圖形引導與主題支援
- **[Limine](https://limine-bootloader.org/)** — 本機安裝可選的現代化引導程式

## 桌面環境與視覺合成
- **[Niri](https://github.com/YaLTeR/niri)** — 橫向無限滾動式 Wayland 視窗合成器
- **[Dux labs](https://duxlabs.dev/)** — 桌面殼層、動態主題整合與 `dux-files`、`dux-greeter` 等核心組件
- **[Quickshell](https://quickshell.outfoxxed.me/)** — VelLoader 與圖形化配置元件執行框架
- **[Matugen](https://github.com/InioX/matugen)** — Material You 動態色彩生成工具
- **[Wayland](https://wayland.freedesktop.org/)** & **[xwayland-satellite](https://github.com/Supreeeme/xwayland-satellite)** — 現代化顯示協定與 X11 相容層

## 輸入法與語音輸入
- **[Fcitx5](https://github.com/fcitx/fcitx5)** — 跨平台現代化輸入法框架
- **[Rime](https://rime.im/)**（`librime` / `fcitx5-rime`）— 中州韻輸入法引擎
- **[Fcitx5-vInput](https://github.com/vinput-universe/vinput)** — 整合於 Fcitx5 的串流與離線語音輸入插件
- **[Sherpa-ONNX](https://github.com/k2-fsa/sherpa-onnx)** — 本地離線語音辨識推理引擎

## 隨身系統與部署工具
- **[Ventoy](https://www.ventoy.net/)** — 多映像開機隨身碟方案
- **[Qt 6](https://www.qt.io/)** / **PySide6** — 圖形化安裝精靈與跨平台桌面製作工具開發框架

## 硬體驅動與音訊子系統
- **[linux-trackpad-driver](https://github.com/aaronroquefonseca/linux-trackpad-driver)**（含 **Trackpad Studio**）— Apple Magic Trackpad 與筆電觸控板進階驅動與圖形設定介面
- **[PipeWire](https://pipewire.org/)** & **[WirePlumber](https://pipewire.pages.freedesktop.org/wireplumber/)** — 現代化音訊與多媒體路由
- **[NVIDIA Open GPU Kernel Modules](https://github.com/NVIDIA/open-gpu-kernel-modules)** & **[Mesa](https://www.mesa3d.org/)** — 圖形顯示驅動堆疊

## 預裝應用與字體／圖示
- **日常應用**：[Google Chrome](https://www.google.com/chrome/)、[Gwenview](https://apps.kde.org/gwenview/)、[Celluloid](https://celluloid-player.github.io/)、[Shotwell](https://wiki.gnome.org/Apps/Shotwell)、[Kitty](https://sw.kovidgoyal.net/kitty/)、[Yazi](https://yazi-rs.github.io/)、[Pamac](https://gitlab.manjaro.org/applications/pamac)、[Scrcpy](https://github.com/Genymobile/scrcpy)
- **字體與外觀**：[Noto Fonts](https://fonts.google.com/noto)、[LXGW Neo XiHei（霞鶩新晰黑）](https://github.com/lxgw/LxgwNeoXiHei)、[JetBrains Mono Nerd Font](https://www.nerdfonts.com/)、[Bibata Cursor](https://github.com/ful1e5/Bibata_Cursor)、[Papirus Icon Theme](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)

---

如果你是某個未列於此的開源專案作者，或希望調整名稱／連結，歡迎提交 PR 或聯繫 `support@velhlkj.org`。
