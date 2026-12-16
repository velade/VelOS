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

- **Modernity, Aesthetics & Usability First**: Every visual layer, animation curve, and default setting is designed to feel intuitive and enjoyable.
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

## Installation Overview

1. **Create a Bootable USB & Boot** → Opens straight into the graphical installer.
2. **Choose Language, Timezone & Disk** → Supports one-click automatic GPT partitioning or manual dual-boot layout.
3. **Create Your Account** → Set username and password.
4. **Automatic Installation** → Reboot into your ready-to-use VelOS desktop.

---

## VelOS Portable & Installer Creator (`VelOS-Desktop-Installer`)

No need to hunt for Rufus, balenaEtcher, or CLI disk-writing commands. Run **VelOS Portable & Installer Creator** (`out/VelOS-Desktop-Installer-*.zip`) directly on your existing **Windows or Linux** desktop:

<p align="center">
  <img src="assets/vdi-en.png" width="85%" alt="VelOS Portable & Installer Creator UI" />
</p>

### Create Installer USB (Recommended Default)
The **fastest, zero-hassle** way to prepare a VelOS installation drive:
- **No VM or Extra Tools Required**: Works without QEMU or third-party flashing tools—just plug in a USB drive and start.
- **Automated Ventoy & Theme Setup**: Downloads the latest Ventoy, applies the custom VelOS boot theme, copies the ISO to `/ventoy/Images/ISO/VelOS.iso`, and generates localized boot menu entries.
- **Safety Guards**: Only lists external USB drives (internal disks are excluded) and confirms before unmounting/formatting.
- **Plug & Install**: Boot from the finished USB drive to launch the full native VelOS installer (supporting Local Drive, OEM Pre-install, and Portable modes).

### Advanced Portable Modes
- **Create Portable USB (`VelOS Portable`)**: Deploy a full portable VelOS directly onto a high-speed USB drive (checks for local QEMU and offers on-demand temporary setup if missing).
- **Create `.vhd.vtoy` Virtual Image**: Build a fixed-size `.vhd.vtoy` disk image in any folder and copy it to an existing Ventoy USB later—no need to wipe the whole drive.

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
