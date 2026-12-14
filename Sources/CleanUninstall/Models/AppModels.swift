import AppKit
import Foundation

/// Categoría de cada rastro o dependencia encontrada para una aplicación.
public enum TraceCategory: String, CaseIterable, Identifiable, Sendable {
    case appBundle = "Aplicación"
    case applicationSupport = "Soporte de Aplicación"
    case caches = "Cachés"
    case preferences = "Preferencias"
    case containers = "Contenedores (Sandbox)"
    case launchItems = "Agentes y Daemons de Inicio"
    case logs = "Registros (Logs)"
    case savedState = "Estado Guardado"
    case receipts = "Recibos e Instaladores"
    case other = "Otros Rastros"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .appBundle: return "app.badge"
        case .applicationSupport: return "folder.fill"
        case .caches: return "internaldrive"
        case .preferences: return "gearshape.fill"
        case .containers: return "shippingbox.fill"
        case .launchItems: return "bolt.fill"
        case .logs: return "doc.text.fill"
        case .savedState: return "clock.arrow.circlepath"
        case .receipts: return "doc.plaintext.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

/// Representa una aplicación instalada detectada en el sistema.
public struct InstalledApp: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let bundleIdentifier: String?
    public let version: String
    public let url: URL
    public let appSize: Int64
    public let isRunning: Bool
    public let isSystemProtected: Bool

    public init(
        name: String,
        bundleIdentifier: String?,
        version: String,
        url: URL,
        appSize: Int64,
        isRunning: Bool,
        isSystemProtected: Bool
    ) {
        self.id = url.path
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.version = version
        self.url = url
        self.appSize = appSize
        self.isRunning = isRunning
        self.isSystemProtected = isSystemProtected
    }

    /// Icono de la aplicación obtenido del sistema.
    public var icon: NSImage {
        NSWorkspace.shared.icon(forFile: url.path)
    }
}

/// Representa un archivo o carpeta asociada a una aplicación que puede eliminarse.
public struct TraceItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let url: URL
    public let category: TraceCategory
    public let size: Int64
    public let requiresAdmin: Bool
    public let isLaunchItem: Bool
    public var isSelected: Bool

    public init(
        url: URL,
        category: TraceCategory,
        size: Int64,
        requiresAdmin: Bool,
        isLaunchItem: Bool = false,
        isSelected: Bool = true
    ) {
        self.id = url.path
        self.url = url
        self.category = category
        self.size = size
        self.requiresAdmin = requiresAdmin
        self.isLaunchItem = isLaunchItem
        self.isSelected = isSelected
    }

    public var displayName: String {
        url.lastPathComponent
    }
}

/// Modo de eliminación elegido por el usuario.
public enum RemovalMode: String, CaseIterable, Identifiable {
    case moveToTrash = "Mover a la Papelera"
    case deletePermanently = "Eliminar permanentemente"

    public var id: String { rawValue }
}

/// Resultado detallado de la desinstalación.
public struct UninstallReport: Sendable {
    public let appName: String
    public let removedItems: [TraceItem]
    public let failedItems: [(item: TraceItem, reason: String)]
    public let freedBytes: Int64

    public var isFullSuccess: Bool {
        failedItems.isEmpty
    }
}
