import AppKit
import Foundation

/// Ejecuta la desinstalación segura de una aplicación y todos sus rastros seleccionados.
public final class AppUninstaller {
    private let fileManager = FileManager.default

    public init() {}

    /// Cierra la aplicación si está en ejecución.
    public func terminateAppIfRunning(bundleIdentifier: String?) async {
        guard let bundleIdentifier else { return }
        let runningApps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
        guard !runningApps.isEmpty else { return }

        for app in runningApps {
            app.terminate()
        }

        // Esperar brevemente a que cierre limpiamente
        for _ in 0..<10 {
            try? await Task.sleep(nanoseconds: 200_000_000)
            if runningApps.allSatisfy({ $0.isTerminated }) {
                return
            }
        }

        // Si no cerró, forzar cierre
        for app in runningApps where !app.isTerminated {
            app.forceTerminate()
        }
        try? await Task.sleep(nanoseconds: 300_000_000)
    }

    /// Desinstala los elementos seleccionados según el modo elegido.
    public func uninstall(
        app: InstalledApp,
        items: [TraceItem],
        mode: RemovalMode
    ) async -> UninstallReport {
        await terminateAppIfRunning(bundleIdentifier: app.bundleIdentifier)

        let selected = items.filter { $0.isSelected }
        var removed: [TraceItem] = []
        var failed: [(item: TraceItem, reason: String)] = []
        var adminQueue: [TraceItem] = []
        var freedBytes: Int64 = 0

        for item in selected {
            guard fileManager.fileExists(atPath: item.url.path) else {
                continue
            }

            if item.requiresAdmin {
                adminQueue.append(item)
                continue
            }

            if item.isLaunchItem && item.url.pathExtension.lowercased() == "plist" {
                unloadLaunchItem(at: item.url)
            }

            do {
                try removeStandardItem(at: item.url, mode: mode)
                removed.append(item)
                freedBytes += item.size
            } catch {
                // Si falló por permisos, intentar en la cola de administrador
                let nsError = error as NSError
                if nsError.domain == NSCocoaErrorDomain &&
                    (nsError.code == NSFileWriteNoPermissionError || nsError.code == 513) {
                    adminQueue.append(item)
                } else {
                    failed.append((item, error.localizedDescription))
                }
            }
        }

        if !adminQueue.isEmpty {
            let adminResult = removeItemsWithAdminPrivileges(adminQueue)
            for item in adminResult.removed {
                removed.append(item)
                freedBytes += item.size
            }
            failed.append(contentsOf: adminResult.failed)
        }

        return UninstallReport(
            appName: app.name,
            removedItems: removed,
            failedItems: failed,
            freedBytes: freedBytes
        )
    }

    private func removeStandardItem(at url: URL, mode: RemovalMode) throws {
        switch mode {
        case .moveToTrash:
            var resultingURL: NSURL?
            try fileManager.trashItem(at: url, resultingItemURL: &resultingURL)
        case .deletePermanently:
            try fileManager.removeItem(at: url)
        }
    }

    private func unloadLaunchItem(at url: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = ["unload", "-w", url.path]
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        try? process.run()
        process.waitUntilExit()
    }

    private func removeItemsWithAdminPrivileges(
        _ items: [TraceItem]
    ) -> (removed: [TraceItem], failed: [(item: TraceItem, reason: String)]) {
        var commands: [String] = []

        for item in items {
            let escapedPath = shellEscape(item.url.path)
            if item.isLaunchItem && item.url.pathExtension.lowercased() == "plist" {
                commands.append("/bin/launchctl unload -w \(escapedPath) 2>/dev/null || true")
            }
            commands.append("/bin/rm -rf \(escapedPath)")
        }

        let joinedCommand = commands.joined(separator: " && ")
        let appleScriptSource = "do shell script \"\(appleScriptEscape(joinedCommand))\" with administrator privileges"

        var errorDict: NSDictionary?
        if let script = NSAppleScript(source: appleScriptSource) {
            script.executeAndReturnError(&errorDict)
        }

        if let errorDict {
            let message = (errorDict[NSAppleScript.errorMessage] as? String)
                ?? "Se canceló o falló la autorización de administrador."
            // Verificar cuáles realmente siguen existiendo
            var removed: [TraceItem] = []
            var failed: [(item: TraceItem, reason: String)] = []
            for item in items {
                if !fileManager.fileExists(atPath: item.url.path) {
                    removed.append(item)
                } else {
                    failed.append((item, message))
                }
            }
            return (removed, failed)
        }

        var removed: [TraceItem] = []
        var failed: [(item: TraceItem, reason: String)] = []
        for item in items {
            if !fileManager.fileExists(atPath: item.url.path) {
                removed.append(item)
            } else {
                failed.append((item, "No se pudo eliminar el elemento."))
            }
        }
        return (removed, failed)
    }

    private func shellEscape(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func appleScriptEscape(_ command: String) -> String {
        command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
