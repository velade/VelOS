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

- **Software y parches exclusivos**
  Incluye componentes propios y mantenidos a medida como `VelLoader` (arquitectura de gestión de arranque totalmente rediseñada y pantalla Splash), `Scrcpy Launcher`, tema cápsula Material You para Fcitx5, `vtoyboot-enhanced` (con soporte `systemd` initramfs y `--disk`) y parches específicos de escritorio.

- **Ajustes predeterminados calibrados al detalle**
  Curvas del Apple Magic Trackpad y clic en dos etapas, desenfoque de cristal esmerilado, archivos de configuración modulares de Niri, atajos predeterminados y tipografía afinada de fábrica.

- **Scripts profundamente personalizados**
  Scripts dedicados para cambio de GPU entre equipos, herencia de perfiles y despliegue multimodo automatizado.

- **Servicios del sistema exclusivos**
  Servicios propios como `velos-gpu-detect.service` (cambio automático de controladores NVIDIA/libres en modo Portable), `velos-user-init.service` y `velos-first-login.service`.

---

## Recomendación de descarga

Dado que GitHub Releases de VelOS publica con frecuencia **actualizaciones de funciones y configuración que no requieren actualizar la ISO ni la herramienta de creación**, buscar archivos directamente en la lista de Releases resulta incómodo.

**Recomendamos descargar desde el sitio web oficial**: [**https://velos.velhlkj.org**](https://velos.velhlkj.org)  
(El sitio web filtra automáticamente las versiones sin imagen y siempre ofrece enlaces directos a la última **herramienta de creación** y la **imagen ISO**.)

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

- **Modernidad, estética y facilidad de uso**: pensado para ofrecer diseño moderno, belleza y comodidad cada día.
- **Enfoque práctico**: habilita `AUR`, `multilib` y software práctico propietario (Google Chrome, controladores) por defecto.
- **Puede no ser para ti si**: exiges exclusivamente software 100 % libre (FOSS), rechazas `AUR`/`multilib` o prefieres construir todo manualmente desde cero.

---

## Instalador gráfico nativo

VelOS incluye su propio instalador gráfico diseñado para ofrecer una experiencia coherente e intuitiva desde el primer arranque:

- **Totalmente integrado con la estética de VelOS**: comparte el diseño Material You, las formas redondeadas y los 9 idiomas del escritorio.
- **Arquitectura unificada 4 en 1**: combina **instalación local**, **preinstalación OEM (OOBE)**, **instalación portátil (`VelOS Portable`)** y **creación de USB instalador arrancable** en una sola herramienta.

  <p align="center">
    <img src="assets/installer-es.png" width="85%" alt="Instalador gráfico nativo de VelOS" />
  </p>
- **Gestor de particiones e instalación en paralelo**: admite GPT automático o particionado manual (Dual-Boot con cálculo de espacio reservado); tras confirmar disco y arranque, la base del sistema comienza a instalarse en segundo plano mientras configuras región y cuenta.

  <p align="center">
    <img src="assets/partmgr-es.png" width="85%" alt="Gestor de particiones integrado de VelOS" />
  </p>

---

## Resumen de instalación

1. **Crea un USB de arranque e inicia** → Abre el instalador gráfico (comprobación de red e idioma).
2. **Elige el modo de instalación** → Disco local, preinstalación OEM (OOBE), `VelOS Portable` o imagen `.vhd.vtoy`.
3. **Configura disco y cargador de arranque** → Particionado automático o manual y arranque UEFI; la instalación base comienza al instante en segundo plano.
4. **Configura región, idioma y cuenta de usuario** → Zona horaria, idioma y credenciales (omitido en modo OEM para OOBE en el primer inicio).
5. **Finaliza y reinicia** → Al terminar la configuración, reinicia para disfrutar de VelOS.

- **Componentes opcionales desde la nube**: gestionados por separado en `optional-components/` (sin aumentar el tamaño de la ISO) y descargados en vivo desde GitHub, con preajustes por categoría en un clic (Apariencia, Windows/Wine y juegos, Oficina, WeChat, Suite de desarrollo, Máquinas virtuales, Seguridad y operaciones), soporte OEM y herencia automática para nuevos usuarios.

  <p align="center">
    <img src="assets/optional-es.png" width="85%" alt="Componentes opcionales de VelOS" />
  </p>

---

## Creador de VelOS Portable y USB Instalador (`VelOS-Desktop-Installer`)

Sin necesidad de buscar Rufus, balenaEtcher ni comandos complejos: ejecuta **Creador de VelOS Portable y USB Instalador** (`VelOS-Desktop-Installer-*.zip`) directamente en **Windows o Linux**:

<p align="center">
  <img src="assets/vdi-es.png" width="85%" alt="Creador de VelOS Portable y USB Instalador" />
</p>

### Flujo multiselección 4 en 1
La forma **más rápida y sencilla** de instalar o llevar VelOS contigo:
- **Detección y descarga automática de ISO**: sin buscar archivos manualmente; al iniciar detecta cualquier ISO local o descarga la última Release de GitHub con barra de progreso y botón de cancelar.
- **Opciones combinables en una sola ejecución**:
  - **Añadir entrada «Instalar VelOS» (Recomendado)**: copia `/ventoy/Images/ISO/VelOS.iso` para arrancar directamente el instalador nativo completo.
  - **Instalar VelOS-Portable en USB**: crea `/ventoy/Images/System/VelOS-Portable.vhd.vtoy` y lo coloca primero en el menú de Ventoy (instala QEMU temporalmente si falta).
  - **Crear / recrear imagen**: genera una imagen `.vhd.vtoy` de tamaño fijo o abre una imagen existente directamente en el instalador.
- **Detección inteligente de Ventoy y protección de datos**:
  - Solo muestra unidades USB externas.
  - **Nunca formatea unidades con Ventoy instalado**: conserva tus archivos, temas y ajustes, añadiendo únicamente las entradas e iconos seleccionados (con actualización sin pérdida si hay nueva versión).
  - **Unidades nuevas**: solicita doble confirmación antes de formatear y aplica automáticamente el tema de arranque de VelOS.

---

## Compilación y pruebas

- **Requisitos**: `archiso`, `rsync`, `jq`, `python`, `curl` (`pacman-contrib`, `yay` para `local-repo/`; `qemu-desktop`, `edk2-ovmf`, KVM para pruebas VM).
- **Sincronizar configuración** (solo desde un VelOS original): `./scripts/sync-from-host.sh`
- **Actualizar repositorio local**: `./scripts/build-test-repo.sh` (`--clean` para reconstruir todo)
- **Prueba completa en QEMU**: `./scripts/test-vm.sh` (opciones: `--no-config-sync`, `--no-repo-update`, `--no-clean`, `--keep-disk`, `--no-build`, `--windowed`, `--boot`, `--with-usb`, `--usb-size <SIZE>`, `--boot-usb`)
- **Generar ISO final**: `sudo ./iso-builder/build-iso.sh --release`

---

## Licencia, marcas y agradecimientos

- **Licencia de código abierto**: el código y las configuraciones de este repositorio se distribuyen bajo **[Apache License 2.0](../LICENSE)** (igual que Android AOSP, excluyendo expresamente los derechos de marca).
- **Protección de marcas**: consulta **[TRADEMARKS.md](../TRADEMARKS.md)** — «VelOS», «VelAtlas», «VelLoader», «VELHLKJ» y los logotipos oficiales no pueden utilizarse para nombrar bifurcaciones modificadas sin permiso.
- **Agradecimientos**: consulta **[THANKS.md](../THANKS.md)** para ver los proyectos de código abierto que hacen posible VelOS.
