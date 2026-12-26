<p align="center">
  <img src="assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <a href="../README.md">繁體中文</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.ko.md">한국어</a> ·
  <b>Deutsch</b> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** ist ein modernes Desktop-Betriebssystem für den Alltag – selbst ohne jegliche Linux-Terminal-Erfahrung lässt es sich mühelos installieren und sofort produktiv nutzen.

Der Einstieg ist einfach und intuitiv: Nach dem Start öffnet sich direkt der grafische Installationsassistent. Wählen Sie Sprache, Zeitzone, Datenträger und Benutzerkonto – alles Weitere erledigt VelOS automatisch.

---

## Warum VelOS?

- **Sofort einsatzbereit, ganz ohne Terminal**
  Vom Installer über den Anmeldebildschirm bis zum Desktop bietet VelOS eine durchgängige grafische Oberfläche inklusive Eingabemethoden und abgestimmter Schriftarten.

- **Bei jeder Installation topaktuell**
  Statt veralteter Abbilder lädt VelOS bei der Installation direkt den neuesten Kernel und aktuelle Pakete – große Updates direkt nach der Einrichtung entfallen.

- **Automatische Hardware-Erkennung**
  CPU und GPU (Intel, AMD und NVIDIA) werden automatisch erkannt und mit den passenden Treibern sowie Grafikbeschleunigung eingerichtet.

- **Moderner Desktop & flüssige Bedienung**
  Material-You-Design, geschmeidige Animationen, durchdachte Tastenkürzel und nützliche Desktop-Werkzeuge sorgen für ein stimmiges Gesamtbild.

- **Wichtige Apps & Gerätevernetzung integriert**
  Browser, grafischer App Store, AppImage-Manager sowie Werkzeuge für Maus-/Tastaturfreigabe und Smartphone-Spiegelung sind direkt vorinstalliert.

- **Für Einzelbenutzer optimiert, bereit für weitere Konten**
  Standardmäßig auf einen Hauptbenutzer abgestimmt; zusätzliche Konten übernehmen beim ersten Login automatisch das Desktop-Design.

- **Exklusive Software & Patches**
  Enthält selbst entwickelte und gepflegte Komponenten wie `VelLoader` (grundlegend neu aufgebaute Autostart-Architektur & Login-Splash), `Scrcpy Launcher`, das Material-You-Kapsel-Theme für Fcitx5, `vtoyboot-enhanced` (mit `systemd`-initramfs- und `--disk`-Unterstützung) sowie gezielte Desktop-Patches.

- **Fein abgestimmte Voreinstellungen**
  Von Apple Magic Trackpad Scroll-Kurven und Force-Click-Feedback über Milchglas-Unschärfe bis hin zu modularen Niri-Konfigurationsdateien, Standard-Shortcuts und Typografie – alles ab Werk kalibriert.

- **Tiefgehend angepasste Skripte**
  Eigene Automatisierungsskripte für Hardware-übergreifenden GPU-Wechsel, Profil-Vererbung und Multi-Modus-Deployment.

- **Eigene Systemdienste**
  Spezialisierte Dienste wie `velos-gpu-detect.service` (automatischer NVIDIA-/Open-Source-Treiberwechsel im Portable-Betrieb), `velos-user-init.service` und `velos-first-login.service`.

---

## Download-Empfehlung

Da auf GitHub Releases häufig **Funktions- und Konfigurations-Updates veröffentlicht werden, für die weder die ISO noch das Ersteller-Tool aktualisiert werden müssen**, ist die direkte Suche in der Release-Liste unübersichtlich.

**Wir empfehlen den Download über die offizielle Website**: [**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
(Die Website filtert reine Konfigurations-Releases automatisch heraus und verlinkt stets direkt auf das neueste **Ersteller-Tool** und **ISO-Image**.)

---

## Desktop- & Funktionsvorschau

### Abgestimmte Milchglas-Optik & horizontales Endlos-Scrolling
> Fein abgestimmte Transparenz- und Unschärfeeffekte kombiniert mit einem großzügigen horizontalen Arbeitsbereich – ohne überlappende oder gequetschte Fenster.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="Milchglas-Desktop" /><br/>
      <sub><b>Milchglas-Optik & dynamische Wallpaper-Farben</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="Horizontales Endlos-Scrolling" /><br/>
      <sub><b>Endloser horizontaler Arbeitsbereich</b></sub>
    </td>
  </tr>
</table>

### Durchdachte Shortcuts & nahtloser Login-Übergang
> Browser, Terminal, Dateimanager und KI-Assistent starten per Tastenkürzel; ein eigener Splash-Screen überbrückt den kurzen Ladevorgang nach der Anmeldung.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="Standard-Shortcuts" /><br/>
      <sub><b>Wichtige Funktionen auf einen Tastendruck</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="Autostart-Manager & Splash" /><br/>
      <sub><b>Grafische Autostart-Verwaltung & sanfter Übergang</b></sub>
    </td>
  </tr>
</table>

### Grafischer App Store & nahtlose Geräte-Verbindung
> Software bequem per Mausklick installieren und dank TwinDesk und Scrcpy Launcher mühelos zwischen PC und Smartphone wechseln.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="Grafischer App Store" /><br/>
      <sub><b>Apps installieren wie am Smartphone</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk Geräte-Sync" /><br/>
      <sub><b>Integriertes TwinDesk für mehrere Geräte</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="Smartphone-Spiegelung" /><br/>
      <sub><b>Smartphone-Spiegelung mit minimaler Latenz</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="Kapsel-Eingabemethode" /><br/>
      <sub><b>Exklusives Material-You-Kapsel-Theme (Apple-Schriftstil)</b></sub>
    </td>
  </tr>
</table>

---

## Design-Philosophie & Zielgruppe

- **Modernität, Ästhetik & Bedienkomfort zuerst**: Modernes Design, Ästhetik und mühelose Bedienbarkeit stehen im Mittelpunkt.
- **Pragmatisch statt dogmatisch**: `AUR`, `multilib` sowie nützliche proprietäre Software (z. B. Google Chrome und Hardware-Treiber) sind standardmäßig aktiviert.
- **Nicht geeignet, wenn**: Sie ausschließlich reine FOSS-Pakete zulassen, auf `AUR`/`multilib` verzichten möchten oder jedes Systemteil manuell von Grund auf bauen wollen.

---

## Nativer grafischer Installer

VelOS bringt einen eigens entwickelten grafischen Installer mit, der vom ersten Start bis zum Abschluss ein einheitliches, intuitives Erlebnis bietet:

- **Perfekt abgestimmt auf das VelOS-Design**: Nutzt dieselbe Material-You-Designsprache, abgerundete Optik und 9-Sprachen-Oberfläche wie der Desktop selbst.
- **4-in-1-Gesamtarchitektur**: Vereint **lokale Installation**, **OEM-Vorinstallation (OOBE)**, **portables System (`VelOS Portable`)** und **Installations-USB-Erstellung** in einem einzigen Werkzeug.

  <p align="center">
    <img src="assets/installer-de.png" width="85%" alt="VelOS Nativer grafischer Installer" />
  </p>
- **Integrierter Partitionsmanager & Parallelbeschleunigung**: Unterstützt automatisches GPT oder manuelles Dual-Boot (inkl. Reservierungsberechnung); nach Bestätigung von Datenträger und Bootloader startet die Basisinstallation direkt im Hintergrund, während Region und Konto eingerichtet werden.

  <p align="center">
    <img src="assets/partmgr-de.png" width="85%" alt="VelOS Integrierter Partitionsmanager" />
  </p>

---

## Installationsablauf im Überblick

1. **Bootfähigen USB-Stick erstellen & starten** → Öffnet den grafischen Installer (Netzwerkprüfung & Sprachwahl).
2. **Installationsmodus wählen** → Lokales Laufwerk, OEM-Vorinstallation (OOBE), `VelOS Portable` oder `.vhd.vtoy`-Image.
3. **Datenträger & Bootloader einrichten** → Automatische/manuelle Partitionierung und UEFI-Bootloader wählen; die Basisinstallation beginnt sofort im Hintergrund.
4. **Region, Sprache & Benutzerkonto festlegen** → Zeitzone, Locale und Administratorkonto einrichten (im OEM-Modus übersprungen für OOBE beim ersten Start).
5. **Abschließen & neu starten** → Nach Abschluss der Systemkonfiguration neu starten und loslegen.

- **Optionale Cloud-Komponenten**: Unabhängig in `optional-components/` verwaltet (vergrößert die ISO nicht) und live von GitHub geladen – mit Ein-Klick-Presets pro Kategorie (Design, Windows/Wine & Gaming, Büro, WeChat, Entwickler-Suite, VMs, Sicherheit & Ops) sowie OEM- und `/etc/skel`-Vererbung.

  <p align="center">
    <img src="assets/optional-de.png" width="85%" alt="VelOS Optionale Komponenten" />
  </p>

---

## VelOS Portable- & Installer-Ersteller (`VelOS-Desktop-Installer`)

Kein Rufus, balenaEtcher oder Terminal-Befehl nötig: Starten Sie den **VelOS Portable- & Installer-Ersteller** (`VelOS-Desktop-Installer-*.zip`) direkt unter **Windows oder Linux**:

<p align="center">
  <img src="assets/vdi-de.png" width="85%" alt="VelOS Portable- & Installer-Ersteller" />
</p>

### 4-in-1-Mehrfachauswahl
Der **schnellste und einfachste** Weg für VelOS-Installation und Portable-Einsatz:
- **Automatische ISO-Erkennung & Download**: Keine manuelle ISO-Suche nötig – beim Start wird eine vorhandene ISO im selben Ordner automatisch erkannt oder das neueste GitHub Release mit Fortschrittsbalken und Abbruch-Button geladen.
- **Frei kombinierbare Aufgaben**:
  - **„VelOS installieren“-Eintrag (Empfohlen)**: Kopiert `/ventoy/Images/ISO/VelOS.iso` direkt für den nativen VelOS-Installer.
  - **VelOS-Portable auf USB installieren**: Erstellt `/ventoy/Images/System/VelOS-Portable.vhd.vtoy` und setzt „VelOS Portable starten“ an erste Stelle im Ventoy-Menü (lädt QEMU bei Bedarf temporär).
  - **Image erstellen / neu erstellen**: Erzeugt ein `.vhd.vtoy`-Image fester Größe oder startet ein vorhandenes Image direkt im Installer.
- **Intelligente Ventoy-Erkennung & Datenschutz**:
  - Zeigt nur externe USB-Laufwerke an.
  - **Bestehende Ventoy-Sticks werden niemals formatiert**: Alle Daten, Themes und Einstellungen bleiben erhalten; nur ausgewählte Einträge und Icons werden ergänzt (inkl. optionalem verlustfreiem Ventoy-Update).
  - **Neue USB-Sticks** erfordern vor der Formatierung eine zweistufige Bestätigung und erhalten automatisch das VelOS-Boot-Theme.

---

## Selbst bauen & testen

### Projektstruktur

```text
VelOS_ISO/
├── configs/           # Standard-System-/Desktop-Themes & Vorlagen
├── docs/              # Mehrsprachige Dokumentation & Bilder
├── installer/         # Grafischer Installer & Backend-Module
├── iso-builder/       # archiso-Profil & ISO-Build-Skripte
├── optional-assets/   # Optionales hochauflösendes Wallpaper-Paket
├── packages/          # Paketlisten (Basis, Desktop, Bootloader, Treiber, AUR)
├── scripts/           # Wartungs-, Sync-, Repo- & QEMU-Testskripte
└── tools/             # Eigenständige Tools inkl. VelOS-Desktop-Installer
```

### Kurzanleitung
- **Voraussetzungen**: `archiso`, `rsync`, `jq`, `python`, `curl` (sowie `pacman-contrib`, `yay` für `local-repo/`; `qemu-desktop`, `edk2-ovmf`, KVM für VM-Tests).
- **Konfiguration synchronisieren** (nur auf einem unmodifizierten VelOS ausführen): `./scripts/sync-from-host.sh`
- **Lokales Test-Repo aktualisieren**: `./scripts/build-test-repo.sh` (`--clean` für kompletten Neuaufbau)
- **QEMU-Volltest**: `./scripts/test-vm.sh` (Optionen: `--no-config-sync`, `--no-repo-update`, `--no-clean`, `--keep-disk`, `--no-build`, `--windowed`, `--boot`, `--with-usb`, `--usb-size <SIZE>`, `--boot-usb`)
- **Release-ISO bauen**: `sudo ./iso-builder/build-iso.sh --release`

---

## Lizenz, Markenrechte & Danksagungen

- **Open-Source-Lizenz**: Code und Konfigurationen in diesem Repository stehen unter der **[Apache License 2.0](../LICENSE)** (wie bei Android AOSP werden Markenrechte ausdrücklich ausgeschlossen).
- **Marken- & Namensschutz**: Siehe **[TRADEMARKS.md](../TRADEMARKS.md)** – „VelOS“, „VelAtlas“, „VelLoader“, „VELHLKJ“ sowie offizielle Logos dürfen ohne Genehmigung nicht für modifizierte Forks verwendet werden.
- **Danksagungen**: Siehe **[THANKS.md](../THANKS.md)** für alle unterstützenden Open-Source-Projekte.
