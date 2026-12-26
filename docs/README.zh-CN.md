<p align="center">
  <img src="assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <a href="../README.md">繁體中文</a> ·
  <b>简体中文</b> ·
  <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** 是一个专为普通用户设计的现代化桌面操作系统——即使你从未接触过 Linux 命令，也能轻松完成安装并立即开始日常使用。

开机进入系统的流程简单直观：没有繁琐的前置步骤，开机画面就是图形化安装向导；只需跟着界面点选时区、语言、磁盘与账号设置，系统就会自动完成其余所有准备工作。

---

## 为什么选择 VelOS？

- **原生完备，不用懂命令也能上手**
  从安装界面、登录界面到桌面环境，全程提供完整的图形化操作体验与中文界面，内置中文输入法与常用字体，装好就能直接上网、处理文档、听音乐或看视频。

- **每次安装都是最新状态**
  不同于传统固定版本的系统镜像，VelOS 在安装当下直接通过网络获取最新版的系统与软件。你不需要在刚装好系统后，再花时间面对一大堆跨版本的系统更新。

- **硬件自动检测，省去驱动烦恼**
  安装过程会自动识别你的处理器与显卡（包含 Intel、AMD 与 NVIDIA），并自动配置合适的驱动与图形加速，不需要手动查询型号或自己安装驱动程序。

- **现代化桌面与流畅体验**
  采用简洁美观的桌面设计、柔和的视觉主题与顺滑的窗口操作体验，并贴心配置好常用快捷键与桌面工具，让界面保持清爽又不失实用性。

- **整合常用软件与跨平台工具**
  预先准备好浏览器、图形化软件商店、AppImage 管理工具与跨设备协作工具（如桌面键鼠共享与手机投屏启动器），想装新软件通过可视化商店即可轻松完成。

- **为单用户优化，亦支持新建账号继承**
  系统默认针对单一日常用户场景优化（开机与锁屏界面简洁直观）；若同一台电脑确实需要新增其他账号，系统仍会通过初始化模板让新账号在首次登录时自动应用桌面主题与设置（需在设置中心开启登录头像切换功能）。

- **独有的软件与补丁**
  纳入独家开发与维护的系统生态组件，包括图形化 `VelLoader`（完全重构的开机自启动管理架构与无缝登录过渡 Splash）、`Scrcpy Launcher`、Material You 胶囊输入法主题、`vtoyboot-enhanced`（支持 `systemd` initramfs 与指定磁盘部署）以及为桌面与便携体验打磨的专属补丁。

- **精调的系统默认配置**
  从 Apple Magic Trackpad 滑动曲线与双段压感、磨砂玻璃视觉透明度，到 Niri 模块化配置文件、默认快捷键、窗口规则与字体排版，开机即呈现调校完成的最佳状态。

- **深度定制的自动化脚本**
  内置多套系统级与安装部署脚本，涵盖跨硬件显卡检测切换、用户环境初始化泛化，以及多模式自动化安装与配置继承。

- **独有的后台系统服务**
  通过 `velos-gpu-detect.service`（随身系统跨机自动检测并切换 NVIDIA/开源驱动）、`velos-user-init.service` 与 `velos-first-login.service` 等专属服务，确保跨硬件即插即用与账号配置稳定生效。

---

## 下载建议

由于 VelOS 的 GitHub Releases 会经常发布**仅涉及功能与配置更新、无需更新 ISO 或桌面制作工具**的版本，直接在 Releases 列表中查找文件并不方便。

**推荐前往官方网站下载**：[**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
（官网会自动过滤无映像文件的配置更新，并始终提供最新版 **桌面制作工具** 与 **ISO 映像** 的直链下载。）

---

## 桌面与功能预览

### 精致磨砂玻璃桌面与无限横向滚动
> 精心调校的磨砂玻璃层次质感，搭配宽广的横向滚动窗口布局，告别窗口重叠与空间压迫，多窗口并行也能保有从容舒展的视野。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="磨砂玻璃质感桌面" /><br/>
      <sub><b>磨砂玻璃质感与动态壁纸配色</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="无限横向滚动窗口" /><br/>
      <sub><b>无限横向滚动工作区</b></sub>
    </td>
  </tr>
</table>

### 丰富默认快捷键与平滑登录加载
> 常用浏览器、终端、文件管理器与 AI 助手均已预设快捷键一键直达；登录后的加载空档由 Splash 平滑过渡，搭配完整图形化的开机自启动管理。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="默认快捷键一览" /><br/>
      <sub><b>常用功能一键直达</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="自启动管理与登录过渡" /><br/>
      <sub><b>图形化自启动配置与平滑加载</b></sub>
    </td>
  </tr>
</table>

### 可视化应用商店与跨设备无缝互联
> 内置图形化应用商店，不用敲命令就能搜索安装软件；同时预装 TwinDesk 与图形化手机投屏工具，轻松串联电脑与手机。

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="图形化应用商店" /><br/>
      <sub><b>图形化软件中心，如手机般安装应用</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk 跨设备互联" /><br/>
      <sub><b>内置 TwinDesk 跨设备共享</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="手机投屏与控制" /><br/>
      <sub><b>超低延迟手机投屏与图形启动器</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="胶囊输入法主题" /><br/>
      <sub><b>独家定制 Material You 胶囊输入法（默认苹果字体排版）</b></sub>
    </td>
  </tr>
</table>

---

## 核心设计理念

- **现代、美观、易用为先**：所有视觉层次、动画曲线与功能配置都以「现代、美观、易用」为出发点，让桌面成为日常享受，而不是需要学习成本的负担。
- **务实取向，不受教条束缚**：不刻意迎合传统的极简主义或教条式规范——只要能让日常使用更顺畅、更完整（包含实用的商业软件、硬件驱动与跨设备工具），VelOS 都会大方纳入。
- **流畅体验优先于过度防御**：个人桌面不是严苛的企业服务器。VelOS 不会为了追求过度渲染的安全隔离而牺牲软件互通性与操作便利性，而是将系统整合度与使用体验摆在第一位。

---

## 系统定位与适用人群说明

VelOS 是一个以**实际使用体验**为核心的发行版，默认为你启用了完整的社区软件与 32 位兼容支持，并预先安装了实用的商业软件（如 Google Chrome 与各类硬件驱动）。如果你符合以下任一情况，VelOS 可能不太适合你：

- 排斥或完全不打算使用社区软件来源与 32 位兼容软件库的用户
- 严格坚持纯粹自由软件（FOSS）理念、不接受任何专有或闭源商业软件的用户
- 将严格安全隔离与最小权限模型视为最高准则，而非以日常便利体验为优先的用户
- 喜欢从零开始亲手挑选并组装每一个系统组件的进阶玩家

---

## 原生图形化安装向导

VelOS 内置自主设计的图形化安装向导，从开机进入 Live 环境到完成部署皆提供统一、直观的体验：

- **完全契合 VelOS 整体风格**：采用与桌面一致的 Material You 视觉语言、圆角层次与 9 国语言界面，从安装第一眼就感受到与系统一脉相承的质感。
- **首创四合一融合架构**：将**常规安装（本机硬盘）**、**OEM 出厂预装（OOBE）**、**便携式安装（VelOS Portable 随身系统）**与**可启动安装盘制作**融合于同一套安装向导中，满足个人主力机、装机交付与随身携带等所有场景。

  <p align="center">
    <img src="assets/installer-cn.png" width="85%" alt="VelOS 原生图形化安装向导界面" />
  </p>

- **内置分区管理器与并行加速**：支持全自动 GPT 分区或双系统手动指定分区（含内置分区管理与空间预留计算）；选定磁盘与引导后立即在后台开始安装基础系统，同时进行区域与账号设置，大幅缩短等待时间。

  <p align="center">
    <img src="assets/partmgr-cn.png" width="85%" alt="VelOS 内置分区管理器界面" />
  </p>

- **云端「可选组件」按需扩展**：独立管理于 `optional-components/`，不占用 ISO 本体体积，安装时实时从 GitHub 拉取清单。支持一键套用各分类默认组合（系统外观、Windows 运行环境与游戏、办公、微信、开发者套装、虚拟机、网安与运维），也可展开进行高级自定义或替换预装组件，并支持 OEM 模式与新建用户自动继承。

  <p align="center">
    <img src="assets/optional-cn.png" width="85%" alt="VelOS 可选组件界面" />
  </p>

---

## 安装体验一览

1. **制作启动 U 盘并开机** → 直接进入图形化安装向导（检查网络并选择界面语言）。
2. **选择安装模式** → 支持安装到本机硬盘、OEM 预装（OOBE）、VelOS Portable 随身系统或 `.vhd.vtoy` 映像。
3. **设置磁盘与开机引导** → 选择自动或手动分区与 UEFI 引导器；点击「开始安装系统」后即在后台先行安装基础软件包。
4. **设置区域与语言、用户账号** → 选择时区、语系并设置显示名称与登录账号密码（OEM 模式自动跳过并于下次开机进入 OOBE）。
5. **选择可选组件** → 可一键勾选所需分类默认组合（壁纸包、Faugus/Wine、Steam、VR、办公／微信、开发者套装、虚拟机、网安运维等），或展开单独微调（OEM 模式同样可用）。
6. **自动完成并重启** → 等待系统配置与驱动收尾完成，重启即可进入全新 VelOS 桌面。

---

## VelOS 随身工具与安装盘制作器（VelOS-Desktop-Installer）

不想另外寻找 Rufus、balenaEtcher 或研究命令行写盘工具？你可以直接在现有的 **Windows 或 Linux** 桌面系统中运行随附的 **VelOS 随身工具与安装盘制作器**（`VelOS-Desktop-Installer-*.zip`），通过图形化界面一键完成制作：

<p align="center">
  <img src="assets/vdi-cn.png" width="85%" alt="VelOS 随身工具与安装盘制作器界面" />
</p>

### 四合一多选制作模式
对于大多数想安装或随身携带 VelOS 的用户来说，这是**最快、最无痛**的方式：
- **自动获取最新映像**：无需手动寻找或挑选 ISO；点击“开始执行”后会优先自动识别同目录既有映像，若无则自动从 GitHub 最新 Release 下载（附实时下载进度条与“取消”按钮）。
- **自由多选、一次完成**：可按需同时勾选以下项目：
  - **创建“安装 VelOS”选项（默认推荐）**：免虚拟机直接写入 `/ventoy/Images/ISO/VelOS.iso`，重启从 U 盘启动即可进入完整原生安装向导（支持本机安装、OEM 与 Portable 模式）。
  - **将 VelOS-Portable 安装到 U 盘**：在 U 盘部署 `/ventoy/Images/System/VelOS-Portable.vhd.vtoy`，并自动将“启动 VelOS Portable”置于 Ventoy 启动菜单第一位（若本机缺少 QEMU 会在询问同意后临时部署）。
  - **创建／重新创建映像文件**：在自定义路径创建固定大小的 `.vhd.vtoy` 虚拟映像；若选取已有的 `.vhd.vtoy` 映像文件，将直接启动安装向导进行安装或维护。
- **智能 Ventoy 检测与防呆保护**：
  - 仅列出外接 USB U 盘（自动排除本机硬盘），避免误操作系统盘。
  - **已安装 Ventoy 的 U 盘绝不格式化**：完整保留原有数据、自定义主题与设置，仅添加本次勾选的启动项与对应图标；若检测到新版 Ventoy 也会弹窗提供无损升级选项。
  - **全新 U 盘**：初始化格式化前会通过两次连续弹窗再次确认，并自动部署最新版 Ventoy 与专属 VelOS 启动主题。

---

## 自行打包说明

### 项目结构简介

```text
VelOS_ISO/
├── configs/           # 系统与桌面默认外观及用户环境模板
├── docs/              # 多语言文档与图片资源
├── installer/         # 图形化安装向导界面与安装流程
├── iso-builder/       # 光盘映像（ISO）打包配置
├── optional-assets/   # 可选附带的高清壁纸包
├── packages/          # 各类系统与桌面组件清单
├── scripts/           # 维护、同步与虚拟机测试脚本
└── tools/             # VelOS 随身工具与安装盘制作器等独立工具
```

### 1. 自行打包所需工具
请在 Arch Linux / VelOS 环境下安装以下软件包：
- **核心构建**：`archiso`（提供 `mkarchiso`）、`rsync`、`jq`、`python`、`curl`
- **构建测试用本地仓库（可选）**：`pacman-contrib`（提供 `pactree`）、`yay`

### 2. 同步本机配置（`scripts/sync-from-host.sh`）
- **功能**：按 `scripts/sync-whitelist.txt` 将当前主机上的桌面设置与系统配置同步至仓库的 `configs/`，并自动执行隐私净化与路径占位符（`__VELOS_USER__`）泛化。
- **重要前提**：请务必在**原版（未大幅修改或替换核心桌面组件）的 VelOS** 上运行此脚本。若本机已自行替换合成器、Shell、Greeter 或大量结构性组件，同步过去的配置高概率会与仓库内安装清单不兼容而导致错误。

```bash
./scripts/sync-from-host.sh
```

### 3. 构建测试用本地仓库（`scripts/build-test-repo.sh`）
- **功能**：解析 `packages/core/aur.txt` 的 AUR 软件包与依赖树并打包至 `local-repo/`，供测试模式 ISO 使用，避免反复安装测试时重复编译或触发 AUR Rate Limit。
- **增量更新**：默认会自动检查并补齐 `local-repo/` 中缺失或有新版可更新的软件包；若需全部重打才加上 `--clean`。

```bash
./scripts/build-test-repo.sh
```

### 4. QEMU 虚拟机完整测试（`scripts/test-vm.sh`）
- **测试所需工具**：`qemu-desktop`（含 `qemu-img`、`qemu-system-x86_64` 及 GTK + VirGL 3D 支持）、`edk2-ovmf`（UEFI 固件）与已启用的 KVM 硬件虚拟化。
- **功能**：一键清理旧测试暂存（保留 `local-repo/`）→ 同步配置 → 增量更新 `local-repo/` → 打包测试版 ISO → 启动 QEMU（含 3D 加速）进行完整安装测试。
- **常用控制参数**（可自由组合）：
  - `--no-config-sync`：跳过 `sync-from-host.sh`（若当前系统不是原版 VelOS、只想单纯测试打包时使用）
  - `--no-repo-update`：跳过 `build-test-repo.sh`
  - `--no-clean` / `--keep-disk`：跳过清理暂存文件，或保留现有 40G 测试虚拟磁盘
  - `--no-build`：跳过打包（自动包含 `--no-clean`），直接使用 `out/` 中最新的 ISO 启动测试
  - `--windowed`：改以窗口模式启动 QEMU 并显示菜单栏（默认为全屏隐藏菜单栏）
  - `--boot`：直接从已安装好的测试磁盘启动（例如验证 OEM OOBE）
  - `--with-usb`：额外附加一块虚拟 USB U 盘（`.vm-test/velos-test-usb.qcow2`，默认 `64G` 稀疏映像）供测试 Portable 模式
  - `--usb-size <SIZE>`：自定义虚拟 USB U 盘容量（同时自动启用 `--with-usb`，例如 `--usb-size 128G`）
  - `--boot-usb`：直接从已安装好的虚拟 USB U 盘启动（验证 Ventoy 菜单与 Portable 系统启动）

```bash
# 一键打包并进入 QEMU 完整安装测试
./scripts/test-vm.sh

# 非原版环境纯测打包，并以窗口模式运行 QEMU
./scripts/test-vm.sh --no-config-sync

# 附加虚拟 U 盘测试 Portable 安装模式，完成后直接从虚拟 U 盘启动验证
./scripts/test-vm.sh --with-usb
./scripts/test-vm.sh --boot-usb

# 直接开机测试已安装的虚拟磁盘
./scripts/test-vm.sh --boot
```

> **强烈建议**：在将映像文件正式打包（`--release`）并用于实体机安装之前，请务必先通过 QEMU 完成至少一次完整的安装与开机测试，确认流程、桌面与登录界面皆正常无误。

### 5. 打包正式发布版映像文件（纯净网络模式）
正式模式不会将 `local-repo/` 打入 ISO，安装过程全部从网络获取最新软件包；构建完成的映像文件会存放在 `out/` 目录中：

```bash
sudo ./iso-builder/build-iso.sh --release
```

---

## 授权条款、商标与致谢

- **开源授权**：本仓库代码与配置以 **[Apache License 2.0](../LICENSE)** 授权发布（与 Android AOSP 相同，明确排除商标权授权）。
- **商标与品牌保护**：请参阅 **[TRADEMARKS.md](../TRADEMARKS.md)**——「VelOS」、「VelAtlas」、「VelLoader」、「VELHLKJ / 化龙科技」及官方标志受商标政策保护，未经授权不得用于修改版／分支产品命名。
- **致谢名单**：请参阅 **[THANKS.md](../THANKS.md)**，感谢所有支撑 VelOS 的上游开源项目与贡献者。
