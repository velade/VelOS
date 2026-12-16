<p align="center">
  <img src="assets/VelOS_Logo_Text.svg" width="240" alt="VelOS Logo" />
</p>

<p align="center">
  <a href="../README.md">繁體中文</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <a href="README.en.md">English</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <b>Français</b> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** est un système d'exploitation de bureau moderne conçu pour le grand public : même sans jamais avoir utilisé un terminal Linux, vous pouvez l'installer facilement et en profiter immédiatement.

Le démarrage est simple et intuitif : l'environnement live ouvre directement l'installateur graphique. Choisissez votre langue, fuseau horaire, disque et compte, et VelOS s'occupe automatiquement du reste.

---

## Pourquoi choisir VelOS ?

- **Complet dès le départ, sans ligne de commande**
  De l'installateur à l'écran de connexion et au bureau, VelOS offre une expérience 100 % graphique multilingue avec méthodes de saisie et polices soignées.

- **Toujours à jour à chaque installation**
  Plutôt que des images figées, VelOS télécharge directement le dernier noyau et les paquets les plus récents lors de l'installation.

- **Détection matérielle automatique**
  Détecte votre processeur et carte graphique (Intel, AMD, NVIDIA) et configure automatiquement les pilotes et l'accélération matérielle adaptés.

- **Bureau moderne et fluide**
  Esthétique Material You, animations fluides, raccourcis clavier prêts à l'emploi et outils de bureau intégrés.

- **Applications essentielles & outils multi-appareils**
  Navigateur, boutique logicielle visuelle, gestionnaire AppImage, partage clavier/souris TwinDesk et miroir Android à très faible latence inclus.

- **Optimisé mono-utilisateur, prêt pour plusieurs comptes**
  Pensé pour un usage quotidien simple, tout en permettant aux nouveaux comptes créés ultérieurement d'hériter du thème et des réglages.

---

## Aperçu du bureau et des fonctionnalités

### Bureau en verre dépoli & défilement horizontal infini
> Effets de verre dépoli finement calibrés et espace de travail horizontal infini pour éviter les fenêtres superposées ou trop étroites.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="Bureau en verre dépoli" /><br/>
      <sub><b>Effets de verre dépoli & couleurs adaptatives</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="Défilement horizontal infini" /><br/>
      <sub><b>Espace de travail à défilement infini</b></sub>
    </td>
  </tr>
</table>

### Raccourcis pratiques & transition de connexion fluide
> Navigateur, terminal, fichiers et assistant IA accessibles en un raccourci ; un écran Splash masque le chargement après connexion avec gestionnaire graphique de démarrage.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="Raccourcis clavier" /><br/>
      <sub><b>Fonctions clés accessibles d'une touche</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="Gestionnaire de démarrage & Splash" /><br/>
      <sub><b>Configuration graphique du démarrage & transition douce</b></sub>
    </td>
  </tr>
</table>

### Boutique visuelle & écosystème multi-appareils
> Installez vos applications à la souris et reliez ordinateur et smartphone grâce à TwinDesk et Scrcpy Launcher.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="Boutique visuelle" /><br/>
      <sub><b>Installez vos logiciels comme sur smartphone</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk multi-appareils" /><br/>
      <sub><b>Partage multi-appareils TwinDesk intégré</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="Miroir mobile" /><br/>
      <sub><b>Contrôle mobile à très faible latence</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="Thème capsule Fcitx5" /><br/>
      <sub><b>Thème capsule Material You exclusif (typographie style Apple)</b></sub>
    </td>
  </tr>
</table>

---

## Philosophie et public visé

- **Modernité et confort avant tout** : pensé pour être intuitif, élégant et agréable au quotidien.
- **Approche pragmatique** : `AUR`, `multilib` et des logiciels propriétaires pratiques (Google Chrome, pilotes) sont activés par défaut.
- **Moins adapté si** : vous exigez exclusivement des logiciels 100 % libres (FOSS), refusez `AUR`/`multilib` ou préférez tout assembler manuellement depuis zéro.

---

## Étapes d'installation

1. **Créer une clé USB bootable et démarrer** → Ouvre directement l'installateur graphique.
2. **Choisir langue, fuseau horaire et disque** → Partitionnement GPT automatique ou manuel (Dual-Boot).
3. **Créer votre compte** → Nom d'utilisateur et mot de passe.
4. **Installation automatique** → Redémarrez pour profiter de votre bureau VelOS.

---

## Créateur VelOS Portable & Clé d'installation (`VelOS-Desktop-Installer`)

Plus besoin de chercher Rufus, balenaEtcher ou des commandes complexes : lancez directement le **Créateur VelOS Portable & Clé d'installation** (`out/VelOS-Desktop-Installer-*.zip`) sous **Windows ou Linux** :

<p align="center">
  <img src="assets/vdi-fr.png" width="85%" alt="Créateur VelOS Portable & Clé d'installation" />
</p>

### Créer une clé d'installation (Recommandé)
La méthode la **plus rapide et sans effort** pour préparer votre clé USB VelOS :
- **Sans VM ni outil tiers** : fonctionne sans QEMU ni logiciel de flashage externe.
- **Configuration Ventoy & thème automatisée** : télécharge Ventoy, applique le thème VelOS, copie l'ISO vers `/ventoy/Images/ISO/VelOS.iso` et génère le menu multilingue.
- **Sécurité intégrée** : liste uniquement les clés USB externes (disques internes protégés) et demande confirmation avant formatage.
- **Prête à installer** : démarrez sur la clé pour accéder à l'installateur natif complet.

### Modes avancés Portable
- **Créer clé Portable (`VelOS Portable`)** : installe un VelOS Portable complet sur une clé USB rapide (télécharge QEMU temporairement si absent après confirmation).
- **Créer image `.vhd.vtoy`** : génère un disque virtuel de taille fixe dans le dossier de votre choix pour le copier sur une clé Ventoy existante.

---

## Compilation et tests

- **Prérequis** : `archiso`, `rsync`, `jq`, `python`, `curl` (`pacman-contrib`, `yay` pour `local-repo/` ; `qemu-desktop`, `edk2-ovmf`, KVM pour les tests VM).
- **Synchroniser la configuration** (uniquement depuis un VelOS d'origine) : `./scripts/sync-from-host.sh`
- **Mettre à jour le dépôt local** : `./scripts/build-test-repo.sh` (`--clean` pour tout reconstruire)
- **Test complet QEMU** : `./scripts/test-vm.sh` (options : `--no-config-sync`, `--no-repo-update`, `--no-clean`, `--keep-disk`, `--no-build`, `--windowed`, `--boot`, `--with-usb`, `--usb-size <SIZE>`, `--boot-usb`)
- **Construire l'ISO finale** : `sudo ./iso-builder/build-iso.sh --release`
