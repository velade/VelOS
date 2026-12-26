<p align="center">
  <img src="assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <a href="../README.md">繁體中文</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> ·
  <b>한국어</b> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** 는 일반 사용자를 위해 설계된 현대적인 데스크톱 운영체제입니다. Linux 명령어를 한 번도 써보지 않았더라도 손쉽게 설치하고 바로 일상 작업에 활용할 수 있습니다.

부팅 후 설치 과정은 매우 직관적입니다. 번거로운 사전 작업 없이 바로 그래픽 설치 마법사가 열리며, 언어·시간대·디스크·계정만 선택하면 나머지 모든 설정을 자동으로 완료합니다.

---

## 왜 VelOS 인가요?

- **명령어 없이 바로 쓰는 완성된 환경**
  설치 화면부터 로그인, 데스크톱까지 일관된 그래픽 인터페이스와 다국어 지원, 입력기 및 엄선된 폰트를 기본 제공해 설치 직후 바로 웹 서핑과 문서 작업을 시작할 수 있습니다.

- **설치할 때마다 항상 최신 상태**
  오래된 고정 이미지가 아니라 설치 시점에 미러 서버에서 최신 커널과 패키지를 직접 내려받으므로, 설치 후 대규모 업데이트를 기다릴 필요가 없습니다.

- **하드웨어 자동 감지**
  CPU 와 GPU(Intel, AMD, NVIDIA)를 자동으로 인식해 알맞은 드라이버와 그래픽 가속을 자동 구성합니다.

- **현대적인 데스크톱과 부드러운 경험**
  Material You 기반 디자인, 물리 애니메이션 커브, 실용적인 기본 단축키가 조화롭게 갖춰져 있습니다.

- **필수 앱과 기기 간 연동 도구 기본 탑재**
  브라우저, 그래픽 앱 스토어, AppImage 관리 도구, 멀티 디바이스 공유(TwinDesk) 및 저지연 스마트폰 화면 미러링(Scrcpy Launcher)이 기본 포함되어 있습니다.

- **단일 사용자 최적화 및 새 계정 상속 지원**
  단일 사용자 환경에 최적화되어 있으며, 추후 새 계정을 추가해도 데스크톱 테마와 설정을 자동으로 이어받습니다.

- **독자적인 소프트웨어와 패치**
  완전히 재구성된 시작 관리 아키텍처 및 로그인 스플래시를 담당하는 `VelLoader`, 그래픽 `Scrcpy Launcher`, Material You 캡슐 입력기 테마, `vtoyboot-enhanced`(`systemd` initramfs 및 `--disk` 지원) 등 자체 개발 및 최적화된 구성 요소를 포함합니다.

- **정교하게 조율된 기본값**
  Apple Magic Trackpad 스크롤 곡선과 2단계 압력 피드백, 프로스트 글래스 투명도, 모듈형 Niri 설정 파일, 기본 단축키와 타이포그래피까지 세밀하게 다듬어져 있습니다.

- **깊이 있게 커스터마이즈된 스크립트**
  이종 하드웨어 GPU 전환, 사용자 환경 초기화 일반화, 다중 모드 자동 설치를 위한 전용 스크립트를 제공합니다.

- **전용 시스템 서비스**
  `velos-gpu-detect.service`(포터블 모드에서 PC 변경 시 자동 드라이버 전환), `velos-user-init.service`, `velos-first-login.service` 등 전용 서비스로 안정적인 환경을 유지합니다.

---

## 다운로드 권장 안내

VelOS GitHub Releases 에는 **ISO 나 데스크톱 제작 도구를 업데이트할 필요가 없는 기능 및 설정 업데이트**가 자주 올라오기 때문에, Releases 목록에서 직접 파일을 찾기 불편할 수 있습니다.

**공식 웹사이트에서 다운로드하는 것을 권장합니다**: [**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
(공식 사이트는 설정 전용 릴리스를 자동으로 걸러내며 항상 최신 **제작 도구** 와 **ISO 이미지** 직링크를 제공합니다.)

---

## 데스크톱 및 기능 미리보기

### 정교한 프로스트 글래스 데스크톱 & 무한 가로 스크롤
> 섬세하게 조율된 반투명 글래스 질감과 넓은 가로 스크롤 작업 공간으로 창이 겹치거나 좁아지지 않습니다.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="프로스트 글래스 데스크톱" /><br/>
      <sub><b>반투명 글래스 질감과 배경화면 연동 컬러</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="무한 가로 스크롤" /><br/>
      <sub><b>무한 가로 스크롤 작업 공간</b></sub>
    </td>
  </tr>
</table>

### 풍부한 기본 단축키 & 매끄러운 로그인 전환
> 브라우저, 터미널, 파일 관리자, AI 어시스턴트를 단축키 한 번으로 실행하며, 전용 Splash 화면과 GUI 시작 프로그램 관리를 제공합니다.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="기본 단축키" /><br/>
      <sub><b>주요 기능 단축키로 즉시 실행</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="시작 관리 및 Splash" /><br/>
      <sub><b>GUI 자동 시작 설정 및 부드러운 로그인 전환</b></sub>
    </td>
  </tr>
</table>

### 그래픽 앱 스토어 & 기기 간 원활한 연결
> 명령어 없이 마우스로 앱을 설치하고, 기본 탑재된 TwinDesk 와 Scrcpy Launcher 로 PC 와 스마트폰을 연결하세요.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="그래픽 앱 스토어" /><br/>
      <sub><b>스마트폰처럼 직관적인 앱 스토어</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk 기기 연동" /><br/>
      <sub><b>TwinDesk 멀티 디바이스 공유 내장</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="스마트폰 미러링" /><br/>
      <sub><b>초저지연 스마트폰 미러링 및 GUI 런처</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="캡슐형 입력기 테마" /><br/>
      <sub><b>독점 Material You 캡슐 입력기 (Apple 스타일 폰트)</b></sub>
    </td>
  </tr>
</table>

---

## 핵심 설계 철학

- **현대적·아름다움·쉬움 우선**: 모든 시각 계층과 애니메이션, 기본 구성을 '현대적·아름다움·쉬움'을 기준으로 설계해 쾌적한 일상 경험을 제공합니다.
- **실용주의 지향**: 상용 소프트웨어, 드라이버, 기기 간 연동 도구 등 일상 편의를 높여주는 요소를 적극 포함합니다.
- **과도한 제한보다 매끄러운 사용성**: 개인용 데스크톱으로서의 통합성과 편의성을 가장 중요하게 생각합니다.

---

## 배포판 철학 및 대상 안내

VelOS 는 **실제 사용 경험**을 중심으로 `AUR` 및 `multilib`, 실용적인 상용 소프트웨어(Google Chrome, 하드웨어 드라이버 등)를 기본 활성화합니다. 다음에 해당한다면 적합하지 않을 수 있습니다:

- `AUR` 커뮤니티 저장소나 32비트 `multilib` 사용을 원치 않는 분
- 순수 자유 소프트웨어(FOSS)만을 엄격히 고수하시는 분
- 일상 편의성보다 엄격한 보안 격리를 최우선으로 두시는 분
- 처음부터 모든 구성 요소를 직접 수동 조립하는 것을 선호하시는 분

---

## 네이티브 그래픽 설치 프로그램

VelOS 는 자체 설계된 그래픽 설치 프로그램을 통해 부팅부터 배포 완료까지 일관되고 직관적인 경험을 제공합니다:

- **VelOS 전체 스타일과의 완벽한 조화**: 데스크톱과 동일한 Material You 디자인 언어와 9개국어 인터페이스를 적용해 설치 첫 화면부터 통일된 완성도를 느낄 수 있습니다.
- **4-in-1 통합 아키텍처**: **일반 설치(내장 디스크)**, **OEM 사전 설치(OOBE)**, **포터블 설치(VelOS Portable)**, **부팅 가능한 설치 디스크 제작**을 하나로 결합했습니다.

  <p align="center">
    <img src="assets/installer-ko.png" width="85%" alt="VelOS 네이티브 그래픽 설치 프로그램 화면" />
  </p>
- **내장 파티션 관리자 및 병렬 가속**: 자동 GPT 분할 또는 듀얼 부팅 수동 파티션(예약 공간 계산 포함)을 지원하며, 디스크와 부트로더를 확정하면 지역·계정 설정과 동시에 백그라운드에서 기본 시스템을 설치합니다.

  <p align="center">
    <img src="assets/partmgr-ko.png" width="85%" alt="VelOS 내장 파티션 관리자 화면" />
  </p>

- **클라우드 기반「선택 구성 요소」**: `optional-components/` 에서 독립적으로 관리되어 ISO 용량을 늘리지 않으며, 설치 중 GitHub 에서 실시간 목록을 불러옵니다. 카테고리별 권장 프리셋을 원클릭으로 적용하거나 펼쳐서 세부 항목을 조정할 수 있습니다(OEM 모드 및 신규 사용자 자동 상속 지원).

  <p align="center">
    <img src="assets/optional-ko.png" width="85%" alt="VelOS 선택 구성 요소 화면" />
  </p>

---

## 설치 과정 요약

1. **부팅 USB 제작 후 부팅** → 네트워크 확인 및 언어 선택 화면으로 바로 진입합니다.
2. **설치 모드 선택** → 내장 드라이브, OEM 사전 설치(OOBE), VelOS Portable, `.vhd.vtoy` 이미지 중 선택.
3. **디스크 및 부트로더 설정** → 자동/수동 파티션과 UEFI 부트로더를 설정하면 백그라운드에서 기본 패키지 설치가 즉시 시작됩니다.
4. **지역·언어 및 사용자 계정 설정** → 시간대, 로케일, 표시 이름과 로그인 계정을 설정합니다(OEM 모드는 건너뛰고 첫 부팅 시 OOBE 실행).
5. **선택 구성 요소 고르기** → 배경화면 팩, Faugus/Wine, Steam, VR, 오피스/WeChat, 개발자 도구, 가상 머신, 보안·운영 도구 등을 프리셋 또는 개별 선택합니다.
6. **자동 완료 및 재부팅** → 시스템 구성이 끝나면 재부팅해 바로 새로운 VelOS 데스크톱을 사용할 수 있습니다.

---

## VelOS 포터블 및 설치 디스크 제작 도구 (`VelOS-Desktop-Installer`)

Rufus 나 balenaEtcher 를 따로 찾을 필요 없이, 현재 사용 중인 **Windows 또는 Linux** 데스크톱에서 **VelOS 포터블 및 설치 디스크 제작 도구**(`VelOS-Desktop-Installer-*.zip`)를 바로 실행할 수 있습니다:

<p align="center">
  <img src="assets/vdi-ko.png" width="85%" alt="VelOS 포터블 및 설치 디스크 제작 도구 화면" />
</p>

### 4-in-1 다중 선택 워크플로
VelOS 를 설치하거나 휴대용으로 구성하는 **가장 빠르고 간편한** 방법입니다:
- **자동 ISO 인식 및 다운로드**: 수동으로 ISO 를 찾을 필요 없이 시작 시 같은 폴더의 기존 ISO 를 자동 인식하며, 없으면 최신 GitHub Release 를 실시간 진행률과 취소 버튼과 함께 자동 다운로드합니다.
- **원하는 작업 자유 조합**: 필요한 항목을 동시에 선택해 한 번에 처리할 수 있습니다:
  - **「VelOS 설치」항목 추가 (권장)**: `/ventoy/Images/ISO/VelOS.iso` 를 복사해 재부팅 시 네이티브 설치 프로그램을 바로 실행합니다.
  - **USB 에 VelOS-Portable 설치**: `/ventoy/Images/System/VelOS-Portable.vhd.vtoy` 를 생성하고 Ventoy 메뉴 첫 번째에 배치합니다(QEMU 미설치 시 동의 후 임시 설치).
  - **이미지 생성/재생성**: 지정 경로에 고정 크기 `.vhd.vtoy` 를 생성하거나, 기존 이미지를 선택해 즉시 설치 마법사를 실행합니다.
- **스마트 Ventoy 감지 및 데이터 보호**:
  - 외장 USB 드라이브만 표시해 내장 디스크 오조작을 방지합니다.
  - **기존 Ventoy USB 는 포맷하지 않음**: 기존 파일과 테마 설정을 그대로 보존한 채 선택한 항목과 아이콘만 추가하며, 새 버전이 있으면 무손실 업그레이드를 안내합니다.
  - **새 USB** 는 2단계 확인 창을 거친 후 초기화하며 VelOS 전용 부팅 테마를 자동 적용합니다.

---

## 직접 빌드 및 테스트 안내

### 프로젝트 구조

```text
VelOS_ISO/
├── configs/           # 시스템/데스크톱 기본 테마 및 사용자 설정 템플릿
├── docs/              # 다국어 문서 및 이미지 리소스
├── installer/         # 그래픽 설치 프로그램 UI 및 백엔드 모듈
├── iso-builder/       # archiso 프로필 및 ISO 빌드 스크립트
├── optional-assets/   # 선택형 고해상도 배경화면 팩
├── packages/          # 기본/데스크톱/부트로더/드라이버/AUR 패키지 목록
├── scripts/           # 설정 동기화, 로컬 저장소, QEMU 테스트 스크립트
└── tools/             # VelOS-Desktop-Installer 등 독립 도구
```

### 1. 필수 도구
Arch Linux / VelOS 환경에서 다음 패키지를 설치하세요:
- **핵심 빌드**: `archiso` (`mkarchiso`), `rsync`, `jq`, `python`, `curl`
- **테스트 저장소(선택)**: `pacman-contrib` (`pactree`), `yay`

### 2. 호스트 설정 동기화 (`scripts/sync-from-host.sh`)
- 반드시 **순정(대폭 수정되지 않은) VelOS** 환경에서 실행하세요.

```bash
./scripts/sync-from-host.sh
```

### 3. 테스트용 로컬 저장소 빌드 (`scripts/build-test-repo.sh`)
- `packages/core/aur.txt` 의 누락 및 업데이트된 패키지를 자동으로 감지해 `local-repo/` 에 패키징합니다(`--clean` 으로 전체 재빌드 가능).

```bash
./scripts/build-test-repo.sh
```

### 4. QEMU 가상 머신 전체 테스트 (`scripts/test-vm.sh`)
- **필요 도구**: `qemu-desktop` (GTK + VirGL 3D 지원), `edk2-ovmf`, KVM 활성화.
- **주요 옵션**: `--no-config-sync`, `--no-repo-update`, `--no-clean`, `--keep-disk`, `--no-build` (자동 `--no-clean` 포함), `--windowed`, `--boot`, `--with-usb`, `--usb-size <SIZE>`, `--boot-usb`.

```bash
./scripts/test-vm.sh
./scripts/test-vm.sh --no-config-sync
./scripts/test-vm.sh --with-usb
./scripts/test-vm.sh --boot-usb
./scripts/test-vm.sh --boot
```

> **강력 권장**: 실기 설치용 `--release` ISO 를 빌드하기 전에 반드시 QEMU 로 전체 설치 및 부팅 테스트를 완료하세요.

### 5. 정식 릴리스 ISO 빌드 (클린 온라인 모드)

```bash
sudo ./iso-builder/build-iso.sh --release
```

---

## 라이선스, 상표 및 감사

- **오픈소스 라이선스**: 이 저장소의 코드 및 설정 파일은 **[Apache License 2.0](../LICENSE)** 으로 배포됩니다(Android AOSP 와 동일하게 상표권은 명시적으로 제외됩니다).
- **상표 및 브랜드 보호**: **[TRADEMARKS.md](../TRADEMARKS.md)** 를 참고하세요. "VelOS", "VelAtlas", "VelLoader", "VELHLKJ" 및 공식 로고는 허가 없이 수정본/포크 제품 이름에 사용할 수 없습니다.
- **감사 목록**: VelOS 를 뒷받침하는 업스트림 오픈소스 프로젝트는 **[THANKS.md](../THANKS.md)** 에서 확인할 수 있습니다.
