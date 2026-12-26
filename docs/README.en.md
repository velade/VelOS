<p align="center">
  <img src="assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <a href="../README.md">繁體中文</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <b>English</b> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** is a modern desktop operating system designed for everyday users—even if you have never touched a Linux terminal, you can install it effortlessly and start using it right away.

Booting into VelOS is simple and intuitive: there are no tedious pre-install steps—the live session opens directly into a graphical installer. Pick your language, timezone, disk, and account, and VelOS handles everything else automatically.

---

## Why VelOS?

- **Complete Out of the Box, No Terminal Required**
  From the installer and login screen to the desktop itself, VelOS delivers a full graphical experience with rich localization, pre-configured input methods, and curated fonts—ready for browsing, documents, music, and video right after install.

- **Always Up to Date on Every Install**
  Instead of shipping stale fixed snapshots, VelOS fetches the latest kernel and packages directly from mirrors during installation—no massive post-install version upgrades needed.

- **Automatic Hardware Detection**
  The installer detects your CPU and GPU (Intel, AMD, and NVIDIA) and automatically configures the right drivers and hardware acceleration without manual lookups.

- **Modern Desktop & Fluid Experience**
  Crafted with clean aesthetics, adaptive Material You theming, smooth window animations, practical default keybindings, and thoughtful desktop utilities.

- **Essential Apps & Cross-Device Tools Included**
  Pre-installed with a browser, visual app store, AppImage manager, and cross-device tools (shared mouse/keyboard and low-latency phone mirroring), so installing new software is just a few clicks away.

- **Optimized for Single-User Desktops, Ready for More**
  Streamlined by default for single-user daily workflows, while still inheriting themes and desktop settings for any additional accounts created later (user switching can be enabled in DMS Settings).

- **Exclusive Software & Patches**
  Includes custom-built and maintained components such as `VelLoader` (completely refactored startup management architecture & seamless login Splash), the graphical `Scrcpy Launcher`, bespoke Material You Fcitx5 capsule theme, `vtoyboot-enhanced` (with `systemd` initramfs and `--disk` support), and tailored desktop patches.

- **Carefully Tuned Defaults**
  From Apple Magic Trackpad scroll curves and dual-stage force-click feedback to frosted-glass blur depth, modular Niri config files, default shortcuts, and typography—ready out of the box.

- **Deeply Customized Scripts**
  Ships with dedicated automation scripts for cross-hardware GPU switching, user profile generalization/inheritance, and multi-mode system deployment.

- **Dedicated System Services**
  Powered by custom services like `velos-gpu-detect.service` (seamless NVIDIA/open-source driver switching across PCs in Portable mode), `velos-user-init.service`, and `velos-first-login.service`.

---

## Download Recommendation

Because VelOS GitHub Releases frequently publish **feature and configuration updates that do not require updating the ISO or Desktop Installer**, browsing the Releases list directly can be inconvenient.

**We recommend downloading from the official website**: [**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
(The website automatically filters out config-only releases and always links directly to the latest **Desktop Installer** and **ISO image**.)

---

## Desktop & Feature Preview

### Refined Frosted-Glass Desktop & Infinite Horizontal Scrolling
> Carefully tuned frosted-glass depth paired with a spacious horizontal scrolling workspace—say goodbye to overlapping or cramped windows.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="Frosted-Glass Desktop" /><br/>
      <sub><b>Frosted-Glass Aesthetics & Dynamic Wallpaper Colors</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="Infinite Horizontal Scrolling" /><br/>
      <sub><b>Infinite Horizontal Scrolling Workspace</b></sub>
    </td>
  </tr>
</table>

### Thoughtful Default Shortcuts & Seamless Login Transition
> Launch your browser, terminal, file manager, or AI assistant with a single shortcut; a dedicated Splash screen masks post-login loading, backed by a full GUI startup manager.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="Default Keybindings" /><br/>
      <sub><b>Key Functions One Shortcut Away</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="Startup Manager & Splash" /><br/>
      <sub><b>Visual Startup Manager & Smooth Login Transition</b></sub>
    </td>
  </tr>
</table>

### Visual App Store & Seamless Cross-Device Flow
> Browse and install software visually without typing commands, and stay connected across devices with built-in TwinDesk and Scrcpy Launcher.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="Visual App Store" /><br/>
      <sub><b>Visual App Store — Install Apps Like on a Phone</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk Cross-Device" /><br/>
      <sub><b>Built-in TwinDesk Multi-Device Sharing</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="Phone Mirroring" /><br/>
      <sub><b>Ultra-Low-Latency Phone Mirroring & GUI Launcher</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="Capsule Input Method Theme" /><br/>
      <sub><b>Custom Material You Capsule Input Theme (Apple-Style Typography)</b></sub>
    </td>
  </tr>
</table>

---

## Core Design Philosophy

- **Modernity, Aesthetics & Usability First**: Every visual layer, animation curve, and default setting is designed around modernity, aesthetics, and ease of use.
- **Pragmatic, Not Dogmatic**: VelOS prioritizes practical everyday usability—including helpful commercial software, hardware drivers, and cross-device tools—over rigid minimalism.
- **Smooth Experience Over Excessive Lockdown**: A personal desktop is not a hardened enterprise server; system integration and everyday convenience come first.

---

## Distribution Philosophy & Audience Notice

VelOS focuses on **real-world desktop usability**, enabling community repositories (`AUR` and `multilib`) and practical proprietary software (such as Google Chrome and hardware drivers) by default. VelOS may not suit you if:

- You prefer not to use community repositories (`AUR`) or 32-bit `multilib` packages
- You strictly adhere to pure FOSS purism and reject any proprietary software
- You prioritize strict security isolation over everyday convenience
- You enjoy assembling every system component manually from scratch

---

## Native Graphical Installer

VelOS features a custom-built graphical installer that delivers a cohesive, intuitive experience from the first boot:

- **Seamless VelOS Design Language**: Shares the exact Material You aesthetics, rounded hierarchy, and 9-language localization of the desktop itself.
- **First-of-Its-Kind 4-in-1 Unified Architecture**: Combines **Local Drive Installation**, **OEM Pre-install (OOBE)**, **Portable Installation (`VelOS Portable`)**, and **Bootable Installer USB Creation** in a single unified toolset.

  <p align="center">
    <img src="assets/installer-en.png" width="85%" alt="VelOS Native Graphical Installer UI" />
  </p>
- **Built-in Partition Manager & Parallel Acceleration**: Supports automatic GPT partitioning or manual dual-boot layouts (with built-in partition management and reserve-space calculation). Once disk & bootloader are confirmed, base packages begin installing in the background while you configure region and account settings.

  <p align="center">
    <img src="assets/partmgr-en.png" width="85%" alt="VelOS Built-in Partition Manager UI" />
  </p>

- **Cloud-Fetched Optional Components**: Managed independently in `optional-components/` (never bloating the ISO), fetched live from GitHub during installation. Apply curated presets per category in one click (Appearance, Windows/Wine & Gaming, Office, WeChat, Developer Suite, VMs, Security & Ops) or expand for fine-grained control—supported in OEM mode and inherited by future new users.

  <p align="center">
    <img src="assets/optional-en.png" width="85%" alt="VelOS Optional Components UI" />
  </p>

---

## Installation Overview

1. **Create a Bootable USB & Boot** → Opens straight into the graphical installer (network check & language selection).
2. **Choose Installation Mode** → Local Drive, OEM Pre-install (OOBE), `VelOS Portable`, or `.vhd.vtoy` image.
3. **Configure Disk & Bootloader** → Choose automatic or manual partitioning and UEFI bootloader; base system installation starts in the background as soon as you proceed.
4. **Set Region, Language & User Account** → Configure timezone, locale, display name, and login credentials (skipped in OEM mode for first-boot OOBE).
5. **Select Optional Components** → Toggle curated category presets (Wallpapers, Faugus/Wine, Steam, VR, Office/WeChat, Dev Suite, VMs, Security & Ops) or expand to customize individual items (available in OEM mode too).
6. **Finish & Reboot** → Once system configuration completes, reboot into your ready-to-use VelOS desktop.

---

## VelOS Portable & Installer Creator (`VelOS-Desktop-Installer`)

No need to hunt for Rufus, balenaEtcher, or CLI disk-writing commands. Run **VelOS Portable & Installer Creator** (`VelOS-Desktop-Installer-*.zip`) directly on your existing **Windows or Linux** desktop:

<p align="center">
  <img src="assets/vdi-en.png" width="85%" alt="VelOS Portable & Installer Creator UI" />
</p>

### 4-in-1 Multi-Select Workflow
The **fastest, zero-hassle** way to deploy or carry VelOS:
- **Automatic ISO Detection & Download**: No need to hunt for ISOs manually—clicking Start automatically uses any matching ISO in the tool's folder, or downloads the latest GitHub Release with a live progress bar and Cancel button.
- **Mix & Match Checkboxes**: Select any combination of tasks in one go:
  - **Add "Install VelOS" Entry (Recommended)**: Copies `/ventoy/Images/ISO/VelOS.iso` without a VM so you can boot straight into the full native VelOS installer (Local Drive, OEM, or Portable mode).
  - **Install VelOS-Portable to USB**: Deploys `/ventoy/Images/System/VelOS-Portable.vhd.vtoy` on your USB drive and places "Boot VelOS Portable" first in the Ventoy boot menu (offers temporary QEMU setup if missing).
  - **Create / Recreate Image**: Builds a fixed-size `.vhd.vtoy` virtual image at your chosen path, or boots an existing `.vhd.vtoy` directly into the installer.
- **Smart Ventoy Detection & Data Protection**:
  - Lists external USB drives only (internal disks are excluded).
  - **Never formats existing Ventoy drives**: Preserves all existing files, themes, and settings—only adding your selected entries and icons, with an optional non-destructive Ventoy upgrade prompt when an update is available.
  - **New USB drives**: Requires two consecutive confirmation dialogs before initializing, then deploys the latest Ventoy and the VelOS boot theme automatically.

---

## Self-Building & Testing Guide

### Project Structure

```text
VelOS_ISO/
├── configs/           # Default system/desktop themes and user config templates
├── docs/              # Multilingual documentation and image assets
├── installer/         # Graphical installer UI and backend modules
├── iso-builder/       # archiso profile and ISO build scripts
├── optional-assets/   # Optional high-resolution wallpaper pack
├── packages/          # Package lists for base, desktop, bootloaders, drivers, AUR
├── scripts/           # Maintenance, host-sync, repo, and VM test scripts
└── tools/             # Standalone tools including VelOS-Desktop-Installer
```

### 1. Build Prerequisites
Install the following packages on Arch Linux / VelOS:
- **Core Build**: `archiso` (`mkarchiso`), `rsync`, `jq`, `python`, `curl`
- **Test Repo (Optional)**: `pacman-contrib` (`pactree`), `yay`

### 2. Sync Host Configuration (`scripts/sync-from-host.sh`)
- **Purpose**: Syncs desktop and system configs listed in `scripts/sync-whitelist.txt` into `configs/`, sanitizing personal data and replacing usernames with `__VELOS_USER__`.
- **Important**: Run this only on a **stock (unmodified) VelOS** installation so configs stay compatible with the repo's package lists.

```bash
./scripts/sync-from-host.sh
```

### 3. Build Local Test Repo (`scripts/build-test-repo.sh`)
- **Purpose**: Resolves `packages/core/aur.txt` and dependencies into `local-repo/` for test ISO builds, avoiding repeated AUR compiles and rate limits.
- **Incremental Updates**: Automatically checks and builds missing or outdated AUR/`-git` packages; pass `--clean` for a full rebuild.

```bash
./scripts/build-test-repo.sh
```

### 4. Full QEMU VM Testing (`scripts/test-vm.sh`)
- **Requirements**: `qemu-desktop` (with GTK + VirGL 3D support), `edk2-ovmf`, and KVM enabled.
- **Workflow**: Cleans old build temps (keeps `local-repo/`) → syncs configs → updates `local-repo/` → builds test ISO → boots QEMU with 3D acceleration.
- **Common Flags**:
  - `--no-config-sync`: Skip `sync-from-host.sh`
  - `--no-repo-update`: Skip `build-test-repo.sh`
  - `--no-clean` / `--keep-disk`: Keep temp files or reuse the 40G test disk
  - `--no-build`: Skip ISO build (automatically implies `--no-clean`) and boot the latest ISO in `out/`
  - `--windowed`: Launch QEMU in windowed mode with menu bar
  - `--boot`: Boot directly from the installed test disk
  - `--with-usb` / `--usb-size <SIZE>`: Attach a virtual USB disk (`.vm-test/velos-test-usb.qcow2`, default `64G`) for Portable mode testing
  - `--boot-usb`: Boot directly from the virtual USB disk

```bash
./scripts/test-vm.sh
./scripts/test-vm.sh --no-config-sync
./scripts/test-vm.sh --with-usb
./scripts/test-vm.sh --boot-usb
./scripts/test-vm.sh --boot
```

> **Strongly Recommended**: Always complete at least one full QEMU install & boot test before building a `--release` ISO for physical hardware.

### 5. Build Release ISO (Clean Online Mode)
Release mode excludes `local-repo/` and fetches all packages fresh from mirrors into `out/`:

```bash
sudo ./iso-builder/build-iso.sh --release
```

---

## License, Trademarks & Acknowledgments

- **Open Source License**: Code and configuration files in this repository are licensed under **[Apache License 2.0](../LICENSE)** (same model as Android AOSP — explicitly excluding trademark rights).
- **Trademarks & Brand Protection**: See **[TRADEMARKS.md](../TRADEMARKS.md)** — "VelOS", "VelAtlas", "VelLoader", "VELHLKJ", and official logos are protected and may not be used to name modified forks or redistributed images without permission.
- **Acknowledgments**: See **[THANKS.md](../THANKS.md)** for the upstream open-source projects and contributors powering VelOS.
