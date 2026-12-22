<div align="center">
  <img src="docs/images/icon.png" alt="CleanUninstall Icon" width="128" height="128" />
  <h1>CleanUninstall for macOS</h1>
  <p><strong>Desinstala aplicaciones de macOS por completo, sin dejar rastros ni dependencias.</strong><br/>
  <em>Completely uninstall macOS apps without leaving any traces or dependencies behind.</em></p>

  <p>
    <img src="https://img.shields.io/badge/macOS-13.0%2B-blue?logo=apple" alt="macOS 13.0+" />
    <img src="https://img.shields.io/badge/Arch-Universal%20(Intel%20%2B%20Apple%20Silicon)-1479f2?logo=apple&logoColor=white" alt="Universal Intel + Apple Silicon" />
    <img src="https://img.shields.io/badge/Swift-5.8%2B-orange?logo=swift" alt="Swift 5.8+" />
    <img src="https://img.shields.io/badge/License-MIT-green" alt="MIT License" />
    <a href="https://ormayjcapote.github.io/CleanUninstall/">
      <img src="https://img.shields.io/badge/Website-Live-teal" alt="Website" />
    </a>
  </p>

  <p>
    <a href="https://github.com/ormayjcapote/CleanUninstall/releases/latest">Descargar .DMG Universal</a> •
    <a href="https://ormayjcapote.github.io/CleanUninstall/">Sitio Web</a> •
    <a href="https://ormayjcapote.github.io/">Todas las Apps</a> •
    <a href="#características--features">Características</a> •
    <a href="#apoya-el-proyecto--support">Donar</a>
  </p>
</div>

---

<div align="center">
  <img src="docs/images/screenshot.png" alt="CleanUninstall Screenshot" width="820" />
</div>

---

## Características / Features

- **Escaneo profundo de rastros y dependencias / Deep Trace Scanner**
  - Paquete `.app` (`/Applications`, `/Applications/Utilities`, `~/Applications`) o **Drag & Drop** directo.
  - `Application Support`, `Caches`, `HTTPStorages`, `WebKit`
  - `Preferences` (incluyendo `ByHost`) y `Cookies`
  - `Containers`, `Group Containers` y `Application Scripts`
  - `Logs`, `Saved Application State` y recibos `.bom` / `.plist` en `/var/db/receipts`
  - `LaunchAgents`, `LaunchDaemons` y `PrivilegedHelperTools` (incluye inspección de `.plist` y descarga automática con `launchctl unload -w`)
- **Desinstalación segura / Safe Removal**
  - Cierra automáticamente la app si está en ejecución.
  - Elige entre **Mover a la Papelera** o **Eliminar permanentemente**.
  - Solicita autorización de administrador nativa de macOS solo cuando hay archivos protegidos del sistema.
  - Protege aplicaciones críticas de macOS (SIP / `com.apple.*`).
- **Tema Claro / Oscuro / Sistema** y **Bilingüe (Español / English)** integrados en la barra superior.

---

## Instalación / Installation

### Opción 1: Instalador Universal `.dmg` (Recomendado — Intel + Apple Silicon)
1. Descarga la última versión desde [GitHub Releases](https://github.com/ormayjcapote/CleanUninstall/releases/latest) (`CleanUninstall-1.0.0.dmg`, binario Universal `x86_64` + `arm64`).
2. Abre el archivo `.dmg` y arrastra **CleanUninstall.app** a la carpeta **Applications**.

### Opción 2: Compilar desde el código fuente
```bash
git clone https://github.com/ormayjcapote/CleanUninstall.git
cd CleanUninstall
./scripts/build_app.sh
./scripts/build_dmg.sh
```

Para ejecutar las pruebas de verificación:
```bash
./scripts/run_tests.sh
```

---

## Apoya el proyecto / Support

Si **CleanUninstall** te ayudó a mantener tu Mac limpio, puedes apoyar el desarrollo con una donación voluntaria por **PayPal**:

- **PayPal**: `ormayjcapote@gmail.com`

También puedes usar el botón **Donar / Donate** integrado dentro de la aplicación.

---

## Licencia / License

Distribuido bajo la licencia MIT. Consulta [LICENSE](LICENSE) para más información.

---

🌐 **Más apps gratuitas y open source / More free macOS apps:** [ormayjcapote.github.io](https://ormayjcapote.github.io/)
