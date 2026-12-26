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

- **Logiciels et correctifs exclusifs**
  Intègre des composants développés et maintenus sur mesure : `VelLoader` (architecture de gestion du démarrage entièrement repensée & écran Splash de connexion), `Scrcpy Launcher`, thème capsule Material You pour Fcitx5, `vtoyboot-enhanced` (avec support `systemd` initramfs et `--disk`) et correctifs dédiés.

- **Réglages par défaut finement calibrés**
  Courbes de défilement et retour à double palier de l'Apple Magic Trackpad, transparence du verre dépoli, fichiers de configuration Niri modulaires, raccourcis par défaut et typographie prêts dès le premier démarrage.

- **Scripts profondément personnalisés**
  Scripts dédiés à la bascule matérielle GPU, à l'héritage des profils utilisateurs et au déploiement multi-modes.

- **Services système dédiés**
  Propulsé par des services exclusifs comme `velos-gpu-detect.service` (bascule automatique des pilotes NVIDIA/libres en mode Portable), `velos-user-init.service` et `velos-first-login.service`.

---

## Recommandation de téléchargement

Comme les GitHub Releases de VelOS publient souvent des **mises à jour de fonctionnalités et de configuration ne nécessitant pas de mettre à jour l'ISO ni l'outil de création**, parcourir directement la liste des Releases n'est pas très pratique.

**Nous vous recommandons de télécharger depuis le site officiel** : [**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
(Le site filtre automatiquement les versions sans image et propose toujours des liens directs vers la dernière version de l'**outil de création** et de l'**ISO**.)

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

- **Modernité, esthétique et simplicité avant tout** : pensé pour être moderne, esthétique et agréable au quotidien.
- **Approche pragmatique** : `AUR`, `multilib` et des logiciels propriétaires pratiques (Google Chrome, pilotes) sont activés par défaut.
- **Moins adapté si** : vous exigez exclusivement des logiciels 100 % libres (FOSS), refusez `AUR`/`multilib` ou préférez tout assembler manuellement depuis zéro.

---

## Installateur graphique natif

VelOS intègre son propre installateur graphique offrant une expérience fluide et cohérente dès le démarrage :

- **Fidèle à l'identité visuelle de VelOS** : reprend le langage Material You, les courbes arrondies et l'interface en 9 langues du bureau.
- **Architecture unifiée 4-en-1** : réunit l'**installation locale**, la **pré-installation OEM (OOBE)**, l'**installation portable (`VelOS Portable`)** et la **création de clé d'installation bootable**.

  <p align="center">
    <img src="assets/installer-fr.png" width="85%" alt="Installateur graphique natif VelOS" />
  </p>
- **Gestionnaire de partitions & installation en parallèle** : partitionnement GPT automatique ou manuel (Dual-Boot avec calcul d'espace réservé) ; l'installation de base démarre en arrière-plan dès la validation du disque pendant que vous configurez la région et le compte.

  <p align="center">
    <img src="assets/partmgr-fr.png" width="85%" alt="Gestionnaire de partitions intégré VelOS" />
  </p>

---

## Étapes d'installation

1. **Créer une clé USB bootable et démarrer** → Ouvre l'installateur graphique (vérification réseau et choix de la langue).
2. **Choisir le mode d'installation** → Disque interne, pré-installation OEM (OOBE), `VelOS Portable` ou image `.vhd.vtoy`.
3. **Configurer le disque et l'amorçage** → Partitionnement automatique ou manuel et chargeur UEFI ; le système de base s'installe aussitôt en arrière-plan.
4. **Régler région, langue et compte utilisateur** → Fuseau horaire, locale et compte administrateur (ignoré en mode OEM pour OOBE au premier démarrage).
5. **Terminer et redémarrer** → Une fois la configuration achevée, redémarrez sur votre nouveau bureau VelOS.

- **Composants optionnels via le cloud** : gérés séparément dans `optional-components/` (sans alourdir l'ISO) et récupérés en direct depuis GitHub — avec préréglages en un clic par catégorie (Apparence, Windows/Wine & Jeux, Bureautique, WeChat, Suite développeur, VMs, Sécurité & Ops), compatibilité OEM et héritage automatique pour les nouveaux utilisateurs.

  <p align="center">
    <img src="assets/optional-fr.png" width="85%" alt="Composants optionnels VelOS" />
  </p>

---

## Créateur VelOS Portable & Clé d'installation (`VelOS-Desktop-Installer`)

Plus besoin de chercher Rufus, balenaEtcher ou des commandes complexes : lancez directement le **Créateur VelOS Portable & Clé d'installation** (`VelOS-Desktop-Installer-*.zip`) sous **Windows ou Linux** :

<p align="center">
  <img src="assets/vdi-fr.png" width="85%" alt="Créateur VelOS Portable & Clé d'installation" />
</p>

### Flux multi-sélection 4-en-1
La méthode la **plus rapide et sans effort** pour installer ou emporter VelOS :
- **Détection et téléchargement automatique de l'ISO** : inutile de chercher l'ISO manuellement ; au démarrage, l'outil détecte une ISO locale ou télécharge la dernière Release GitHub avec barre de progression et bouton Annuler.
- **Options combinables à la carte** :
  - **Ajouter l'entrée « Installer VelOS » (Recommandé)** : copie `/ventoy/Images/ISO/VelOS.iso` pour démarrer directement sur l'installateur natif complet.
  - **Installer VelOS-Portable sur USB** : déploie `/ventoy/Images/System/VelOS-Portable.vhd.vtoy` et place « Démarrer VelOS Portable » en tête du menu Ventoy (installe QEMU temporairement si besoin).
  - **Créer / recréer une image** : génère une image `.vhd.vtoy` de taille fixe ou ouvre directement une image existante dans l'installateur.
- **Détection Ventoy intelligente et protection des données** :
  - Liste uniquement les clés USB externes.
  - **Ne formate jamais une clé Ventoy existante** : conserve vos fichiers, thèmes et réglages, ajoute uniquement les entrées et icônes choisies (avec mise à niveau Ventoy sans perte si disponible).
  - **Nouvelles clés USB** : double confirmation avant formatage, puis déploiement automatique du thème de démarrage VelOS.

---

## Compilation et tests

- **Prérequis** : `archiso`, `rsync`, `jq`, `python`, `curl` (`pacman-contrib`, `yay` pour `local-repo/` ; `qemu-desktop`, `edk2-ovmf`, KVM pour les tests VM).
- **Synchroniser la configuration** (uniquement depuis un VelOS d'origine) : `./scripts/sync-from-host.sh`
- **Mettre à jour le dépôt local** : `./scripts/build-test-repo.sh` (`--clean` pour tout reconstruire)
- **Test complet QEMU** : `./scripts/test-vm.sh` (options : `--no-config-sync`, `--no-repo-update`, `--no-clean`, `--keep-disk`, `--no-build`, `--windowed`, `--boot`, `--with-usb`, `--usb-size <SIZE>`, `--boot-usb`)
- **Construire l'ISO finale** : `sudo ./iso-builder/build-iso.sh --release`

---

## Licence, marques et remerciements

- **Licence open source** : le code et les configurations de ce dépôt sont publiés sous **[Apache License 2.0](../LICENSE)** (comme Android AOSP, les droits de marque sont explicitement exclus).
- **Protection des marques** : consultez **[TRADEMARKS.md](../TRADEMARKS.md)** — « VelOS », « VelAtlas », « VelLoader », « VELHLKJ » et les logos officiels ne peuvent pas être utilisés pour nommer des forks modifiés sans autorisation.
- **Remerciements** : consultez **[THANKS.md](../THANKS.md)** pour les projets open source sur lesquels repose VelOS.
