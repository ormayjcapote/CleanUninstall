import Foundation
import SwiftUI

/// Idiomas soportados por la interfaz.
public enum AppLanguage: String, CaseIterable, Identifiable {
    case es = "es"
    case en = "en"

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .es: return "ES"
        case .en: return "EN"
        }
    }

    public var displayName: String {
        switch self {
        case .es: return "Español"
        case .en: return "English"
        }
    }
}

/// Temas visuales soportados por la aplicación.
public enum AppTheme: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    public var id: String { rawValue }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    public var systemImage: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    public func title(in lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.system, .es): return "Sistema"
        case (.system, .en): return "System"
        case (.light, .es): return "Claro"
        case (.light, .en): return "Light"
        case (.dark, .es): return "Oscuro"
        case (.dark, .en): return "Dark"
        }
    }
}

extension TraceCategory {
    public func localizedTitle(in lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.appBundle, .es): return "Aplicación"
        case (.appBundle, .en): return "Application"
        case (.applicationSupport, .es): return "Soporte de Aplicación"
        case (.applicationSupport, .en): return "Application Support"
        case (.caches, .es): return "Cachés"
        case (.caches, .en): return "Caches"
        case (.preferences, .es): return "Preferencias"
        case (.preferences, .en): return "Preferences"
        case (.containers, .es): return "Contenedores (Sandbox)"
        case (.containers, .en): return "Containers (Sandbox)"
        case (.launchItems, .es): return "Agentes y Daemons de Inicio"
        case (.launchItems, .en): return "Launch Agents & Daemons"
        case (.logs, .es): return "Registros (Logs)"
        case (.logs, .en): return "Logs"
        case (.savedState, .es): return "Estado Guardado"
        case (.savedState, .en): return "Saved Application State"
        case (.receipts, .es): return "Recibos e Instaladores"
        case (.receipts, .en): return "Installer Receipts"
        case (.other, .es): return "Otros Rastros"
        case (.other, .en): return "Other Traces"
        }
    }
}

extension RemovalMode {
    public func localizedTitle(in lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.moveToTrash, .es): return "Mover a la Papelera"
        case (.moveToTrash, .en): return "Move to Trash"
        case (.deletePermanently, .es): return "Eliminar permanentemente"
        case (.deletePermanently, .en): return "Delete Permanently"
        }
    }
}

/// Cadenas localizadas para Español e Inglés.
public enum L10n {
    public static func text(_ key: String, lang: AppLanguage) -> String {
        switch (key, lang) {
        // Filtros y Sidebar
        case ("filter.all", .es): return "Todas"
        case ("filter.all", .en): return "All"
        case ("filter.thirdParty", .es): return "Terceros"
        case ("filter.thirdParty", .en): return "Third-Party"
        case ("filter.running", .es): return "En ejecución"
        case ("filter.running", .en): return "Running"
        case ("sidebar.loading", .es): return "Cargando aplicaciones..."
        case ("sidebar.loading", .en): return "Loading applications..."
        case ("sidebar.searchPrompt", .es): return "Buscar aplicación..."
        case ("sidebar.searchPrompt", .en): return "Search application..."
        case ("toolbar.refresh", .es): return "Actualizar"
        case ("toolbar.refresh", .en): return "Refresh"
        case ("toolbar.refreshHelp", .es): return "Actualizar lista de aplicaciones"
        case ("toolbar.refreshHelp", .en): return "Refresh application list"
        case ("toolbar.theme", .es): return "Tema"
        case ("toolbar.theme", .en): return "Theme"
        case ("toolbar.language", .es): return "Idioma"
        case ("toolbar.language", .en): return "Language"
        case ("toolbar.donate", .es): return "Donar"
        case ("toolbar.donate", .en): return "Donate"

        // Empty & Drop states
        case ("empty.title", .es): return "Selecciona una aplicación o arrástrala aquí"
        case ("empty.title", .en): return "Select an application or drop it here"
        case ("empty.subtitle", .es):
            return "CleanUninstall buscará el paquete .app, cachés, preferencias, contenedores, recibos, agentes y daemons en segundo plano para eliminarla sin dejar rastros."
        case ("empty.subtitle", .en):
            return "CleanUninstall will scan the .app bundle, caches, preferences, containers, receipts, launch agents and daemons to remove it without leaving any traces."
        case ("drop.title", .es): return "Suelta la aplicación (.app) para analizar sus rastros"
        case ("drop.title", .en): return "Drop the application (.app) to scan its traces"

        // App Header
        case ("badge.running", .es): return "En ejecución"
        case ("badge.running", .en): return "Running"
        case ("badge.protected", .es): return "Protegida por macOS"
        case ("badge.protected", .en): return "Protected by macOS"
        case ("app.noBundleId", .es): return "Sin Bundle ID"
        case ("app.noBundleId", .en): return "No Bundle ID"
        case ("app.version", .es): return "Versión"
        case ("app.version", .en): return "Version"
        case ("app.bundle", .es): return "Paquete"
        case ("app.bundle", .en): return "Bundle"
        case ("app.showInFinder", .es): return "Mostrar en Finder"
        case ("app.showInFinder", .en): return "Show in Finder"
        case ("app.selectedTotal", .es): return "Total seleccionado"
        case ("app.selectedTotal", .en): return "Selected total"

        // Traces list
        case ("traces.scanning", .es): return "Buscando rastros, cachés, preferencias y dependencias..."
        case ("traces.scanning", .en): return "Scanning for traces, caches, preferences, and dependencies..."
        case ("traces.empty", .es): return "No se encontraron rastros adicionales"
        case ("traces.empty", .en): return "No additional traces found"
        case ("traces.header", .es): return "Archivos y dependencias detectadas"
        case ("traces.header", .en): return "Detected files and dependencies"
        case ("traces.selectAll", .es): return "Seleccionar todo"
        case ("traces.selectAll", .en): return "Select All"
        case ("traces.deselectAll", .es): return "Deseleccionar todo"
        case ("traces.deselectAll", .en): return "Deselect All"
        case ("traces.rescan", .es): return "Reescanear"
        case ("traces.rescan", .en): return "Rescan"
        case ("traces.adminBadge", .es): return "Admin"
        case ("traces.adminBadge", .en): return "Admin"
        case ("traces.backgroundBadge", .es): return "Segundo plano"
        case ("traces.backgroundBadge", .en): return "Background"

        // Bottom bar
        case ("bottom.mode", .es): return "Modo:"
        case ("bottom.mode", .en): return "Mode:"
        case ("bottom.uninstalling", .es): return "Desinstalando..."
        case ("bottom.uninstalling", .en): return "Uninstalling..."
        case ("bottom.uninstall", .es): return "Desinstalar por completo"
        case ("bottom.uninstall", .en): return "Uninstall Completely"

        // Confirm sheet
        case ("confirm.runningWarning", .es):
            return "La aplicación está en ejecución y se cerrará automáticamente antes de desinstalar."
        case ("confirm.runningWarning", .en):
            return "The application is currently running and will be closed automatically before uninstalling."
        case ("confirm.adminWarning", .es):
            return "Algunos archivos del sistema requieren permisos de administrador; macOS te pedirá tu contraseña."
        case ("confirm.adminWarning", .en):
            return "Some system files require administrator privileges; macOS will prompt for your password."
        case ("confirm.trashNote", .es):
            return "Los archivos de usuario se moverán a la Papelera. Los archivos protegidos del sistema se eliminarán directamente si autorizas como administrador."
        case ("confirm.trashNote", .en):
            return "User files will be moved to the Trash. Protected system files will be deleted directly once you authorize as administrator."
        case ("confirm.permanentNote", .es):
            return "Atención: Todos los elementos seleccionados se eliminarán permanentemente sin pasar por la Papelera."
        case ("confirm.permanentNote", .en):
            return "Warning: All selected items will be permanently deleted without going to the Trash."
        case ("common.cancel", .es): return "Cancelar"
        case ("common.cancel", .en): return "Cancel"
        case ("confirm.action", .es): return "Confirmar desinstalación"
        case ("confirm.action", .en): return "Confirm Uninstall"

        // Report sheet
        case ("report.success", .es): return "Desinstalación completada"
        case ("report.success", .en): return "Uninstall Completed"
        case ("report.partial", .es): return "Desinstalación parcial"
        case ("report.partial", .en): return "Partial Uninstall"
        case ("common.ok", .es): return "Aceptar"
        case ("common.ok", .en): return "OK"

        // Donate sheet
        case ("donate.title", .es): return "Apoya a CleanUninstall"
        case ("donate.title", .en): return "Support CleanUninstall"
        case ("donate.subtitle", .es):
            return "Si esta herramienta te ayudó a mantener tu Mac limpio, puedes hacer una donación voluntaria vía PayPal."
        case ("donate.subtitle", .en):
            return "If this tool helped keep your Mac clean, you can make a voluntary donation via PayPal."
        case ("donate.paypalAccount", .es): return "Cuenta de PayPal:"
        case ("donate.paypalAccount", .en): return "PayPal account:"
        case ("donate.copyEmail", .es): return "Copiar correo"
        case ("donate.copyEmail", .en): return "Copy email"
        case ("donate.copied", .es): return "¡Copiado!"
        case ("donate.copied", .en): return "Copied!"
        case ("donate.openPayPal", .es): return "Abrir PayPal"
        case ("donate.openPayPal", .en): return "Open PayPal"
        case ("donate.close", .es): return "Cerrar"
        case ("donate.close", .en): return "Close"

        default:
            return key
        }
    }
}
