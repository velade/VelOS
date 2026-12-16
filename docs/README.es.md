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
  <a href="README.fr.md">Français</a> ·
  <b>Español</b> ·
  <a href="README.ru.md">Русский</a>
</p>

**VelOS** es un sistema operativo de escritorio moderno diseñado para usuarios cotidianos: incluso si nunca has usado una terminal Linux, podrás instalarlo fácilmente y empezar a trabajar al instante.

El arranque es sencillo e intuitivo: al iniciar, se abre directamente el instalador gráfico. Elige idioma, zona horaria, disco y cuenta, y VelOS se encarga automáticamente del resto.

---

## ¿Por qué elegir VelOS?

- **Completo desde el primer minuto, sin comandos**
  Desde el instalador hasta la pantalla de inicio y el escritorio, ofrece una experiencia 100 % gráfica en varios idiomas, con métodos de entrada y tipografías cuidadas.

- **Siempre actualizado en cada instalación**
  En lugar de imágenes antiguas, VelOS descarga directamente el último kernel y los paquetes más recientes durante la instalación.

- **Detección automática de hardware**
  Detecta tu procesador y tarjeta gráfica (Intel, AMD y NVIDIA) y configura automáticamente los controladores y la aceleración gráfica adecuados.

- **Escritorio moderno y fluido**
  Diseño Material You, animaciones suaves, atajos de teclado listos para usar y utilidades prácticas integradas.

- **Aplicaciones esenciales y conexión entre dispositivos**
  Incluye navegador, tienda visual de aplicaciones, gestor de AppImage, TwinDesk (teclado/ratón compartidos) y Scrcpy Launcher para controlar tu móvil Android.

- **Optimizado para un usuario, preparado para más**
  Simplificado para uso individual diario, manteniendo herencia automática de temas y ajustes si creas nuevas cuentas después.

---

## Vista previa del escritorio y funciones

### Cristal esmerilado y desplazamiento horizontal infinito
> Efecto de cristal esmerilado cuidadosamente calibrado junto a un amplio espacio horizontal sin ventanas superpuestas ni apretadas.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/5.png" alt="Escritorio cristal esmerilado" /><br/>
      <sub><b>Cristal esmerilado y colores dinámicos</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/4.png" alt="Desplazamiento horizontal infinito" /><br/>
      <sub><b>Espacio de trabajo horizontal infinito</b></sub>
    </td>
  </tr>
</table>

### Atajos predeterminados y transición fluida de inicio
> Abre el navegador, terminal, gestor de archivos o asistente de IA con un atajo; una pantalla Splash cubre la carga inicial junto a un gestor gráfico de arranque.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/2.png" alt="Atajos predeterminados" /><br/>
      <sub><b>Funciones clave con un solo atajo</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/9.png" alt="Gestor de inicio y Splash" /><br/>
      <sub><b>Inicio gráfico y transición sin parpadeos</b></sub>
    </td>
  </tr>
</table>

### Tienda visual y ecosistema multidispositivo
> Instala software con clics y conecta PC y smartphone mediante TwinDesk y Scrcpy Launcher.

<table>
  <tr>
    <td width="50%" align="center">
      <img src="assets/6.png" alt="Tienda visual" /><br/>
      <sub><b>Instala aplicaciones como en tu móvil</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/3.png" alt="TwinDesk multidispositivo" /><br/>
      <sub><b>TwinDesk integrado entre dispositivos</b></sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="assets/7.png" alt="Control móvil" /><br/>
      <sub><b>Espejo móvil de latencia ultrabaja</b></sub>
    </td>
    <td width="50%" align="center">
      <img src="assets/8.png" alt="Tema cápsula Fcitx5" /><br/>
      <sub><b>Tema cápsula Material You exclusivo (tipografía estilo Apple)</b></sub>
    </td>
  </tr>
</table>

---

## Filosofía y público objetivo

- **Modernidad, estética y facilidad de uso**: pensado para resultar intuitivo y agradable cada día.
- **Enfoque práctico**: habilita `AUR`, `multilib` y software práctico propietario (Google Chrome, controladores) por defecto.
- **Puede no ser para ti si**: exiges exclusivamente software 100 % libre (FOSS), rechazas `AUR`/`multilib` o prefieres construir todo manualmente desde cero.

---

## Resumen de instalación

1. **Crea un USB de arranque e inicia** → Se abre directamente el instalador gráfico.
2. **Elige idioma, zona horaria y disco** → Particionado GPT automático o manual (Dual-Boot).
3. **Crea tu cuenta** → Configura usuario y contraseña.
4. **Instalación automática** → Reinicia y disfruta de VelOS.

---

## Creador de VelOS Portable y USB Instalador (`VelOS-Desktop-Installer`)

Sin necesidad de buscar Rufus, balenaEtcher ni comandos complejos: ejecuta **Creador de VelOS Portable y USB Instalador** (`out/VelOS-Desktop-Installer-*.zip`) directamente en **Windows o Linux**:

<p align="center">
  <img src="assets/vdi-es.png" width="85%" alt="Creador de VelOS Portable y USB Instalador" />
</p>

### Crear USB Instalador (Recomendado)
La forma **más rápida y sencilla** de preparar tu unidad de instalación de VelOS:
- **Sin VM ni herramientas externas**: funciona sin QEMU ni grabadores de terceros.
- **Configuración automática de Ventoy y tema**: descarga Ventoy, aplica el tema de arranque VelOS, copia la ISO en `/ventoy/Images/ISO/VelOS.iso` y genera el menú multilingüe.
- **Protección de seguridad**: solo muestra unidades USB externas (protege los discos internos) y pide confirmación antes de formatear.
- **Listo para instalar**: arranca desde el USB para usar el instalador nativo completo.

### Modos portátiles avanzados
- **Crear USB Portable (`VelOS Portable`)**: instala VelOS Portable completo en un USB rápido (descarga QEMU temporalmente si falta previa confirmación).
- **Crear imagen `.vhd.vtoy`**: genera un disco virtual de tamaño fijo en la carpeta elegida para copiarlo luego a un USB con Ventoy.

---

## Compilación y pruebas

- **Requisitos**: `archiso`, `rsync`, `jq`, `python`, `curl` (`pacman-contrib`, `yay` para `local-repo/`; `qemu-desktop`, `edk2-ovmf`, KVM para pruebas VM).
- **Sincronizar configuración** (solo desde un VelOS original): `./scripts/sync-from-host.sh`
- **Actualizar repositorio local**: `./scripts/build-test-repo.sh` (`--clean` para reconstruir todo)
- **Prueba completa en QEMU**: `./scripts/test-vm.sh` (opciones: `--no-config-sync`, `--no-repo-update`, `--no-clean`, `--keep-disk`, `--no-build`, `--windowed`, `--boot`, `--with-usb`, `--usb-size <SIZE>`, `--boot-usb`)
- **Generar ISO final**: `sudo ./iso-builder/build-iso.sh --release`
