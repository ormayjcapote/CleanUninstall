import AppKit
import Foundation

/// Escanea el sistema en busca de aplicaciones `.app` instaladas y extrae sus metadatos.
public final class AppScanner {
    private let fileManager = FileManager.default

    public init() {}

    /// Directorios estándar donde macOS instala aplicaciones de usuario y sistema.
    public var searchDirectories: [URL] {
        let home = fileManager.homeDirectoryForCurrentUser
        return [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: "/Applications/Utilities", isDirectory: true),
            home.appendingPathComponent("Applications", isDirectory: true)
        ]
    }

    /// Escanea todas las aplicaciones en los directorios estándar.
    public func scanInstalledApps() -> [InstalledApp] {
        var discovered: [InstalledApp] = []
        var seenPaths = Set<String>()

        for dir in searchDirectories {
            guard let contents = try? fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }

            for url in contents where url.pathExtension.lowercased() == "app" {
                let resolvedPath = url.resolvingSymlinksInPath().path
                guard !seenPaths.contains(resolvedPath) else { continue }
                seenPaths.insert(resolvedPath)

                if let app = inspectApp(at: url) {
                    discovered.append(app)
                }
            }
        }

        return discovered.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    /// Inspecciona un paquete `.app` individual (útil también para Drag & Drop).
    public func inspectApp(at url: URL) -> InstalledApp? {
        guard url.pathExtension.lowercased() == "app",
              fileManager.fileExists(atPath: url.path) else {
            return nil
        }

        let infoPlistURL = url.appendingPathComponent("Contents/Info.plist")
        let plist = NSDictionary(contentsOf: infoPlistURL) as? [String: Any]

        let rawName = (plist?["CFBundleDisplayName"] as? String)
            ?? (plist?["CFBundleName"] as? String)
            ?? url.deletingPathExtension().lastPathComponent
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)

        let bundleId = plist?["CFBundleIdentifier"] as? String
        let shortVersion = plist?["CFBundleShortVersionString"] as? String
        let buildVersion = plist?["CFBundleVersion"] as? String
        let version = shortVersion ?? buildVersion ?? "—"

        let isRunning: Bool
        if let bundleId {
            isRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).isEmpty
        } else {
            isRunning = false
        }

        let isProtected = isSystemProtectedApp(url: url, bundleId: bundleId)
        let size = FileSizeHelper.sizeOfItem(at: url)

        return InstalledApp(
            name: name.isEmpty ? url.deletingPathExtension().lastPathComponent : name,
            bundleIdentifier: bundleId,
            version: version,
            url: url,
            appSize: size,
            isRunning: isRunning,
            isSystemProtected: isProtected
        )
    }

    private func isSystemProtectedApp(url: URL, bundleId: String?) -> Bool {
        let path = url.path
        if path.hasPrefix("/System/") {
            return true
        }
        // Algunas apps críticas de Apple en /Applications están protegidas por SIP.
        let appleProtectedIds: Set<String> = [
            "com.apple.Safari",
            "com.apple.mail",
            "com.apple.Terminal",
            "com.apple.systempreferences"
        ]
        if let bundleId, appleProtectedIds.contains(bundleId) {
            return true
        }
        return !fileManager.isDeletableFile(atPath: path) && path.hasPrefix("/System")
    }
}
