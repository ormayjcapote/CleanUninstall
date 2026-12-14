import Foundation

/// Escanea profundamente el sistema para encontrar rastros, dependencias, cachés,
/// preferencias, contenedores y daemons asociados a una aplicación.
public final class TraceScanner {
    private let fileManager = FileManager.default
    private let userLibraryURL: URL
    private let systemLibraryURL: URL
    private let receiptsURL: URL

    private static let genericNames: Set<String> = [
        "app", "apps", "apple", "data", "files", "mail", "notes", "music",
        "photos", "videos", "system", "helper", "update", "updater",
        "installer", "uninstaller", "code", "home", "library", "cache", "logs"
    ]

    public init(
        userLibraryURL: URL? = nil,
        systemLibraryURL: URL = URL(fileURLWithPath: "/Library", isDirectory: true),
        receiptsURL: URL = URL(fileURLWithPath: "/var/db/receipts", isDirectory: true)
    ) {
        if let userLibraryURL {
            self.userLibraryURL = userLibraryURL
        } else {
            self.userLibraryURL = fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library", isDirectory: true)
        }
        self.systemLibraryURL = systemLibraryURL
        self.receiptsURL = receiptsURL
    }

    /// Devuelve todos los elementos encontrados (incluyendo el propio `.app` al inicio).
    public func scanTraces(for app: InstalledApp) -> [TraceItem] {
        var results: [TraceItem] = []
        var seenPaths = Set<String>()

        func addItem(
            url: URL,
            category: TraceCategory,
            requiresAdmin: Bool,
            isLaunchItem: Bool = false
        ) {
            let path = url.path
            guard !seenPaths.contains(path), fileManager.fileExists(atPath: path) else { return }
            seenPaths.insert(path)
            let size = FileSizeHelper.sizeOfItem(at: url)
            results.append(
                TraceItem(
                    url: url,
                    category: category,
                    size: size,
                    requiresAdmin: requiresAdmin,
                    isLaunchItem: isLaunchItem,
                    isSelected: true
                )
            )
        }

        // 1. El paquete principal .app
        addItem(
            url: app.url,
            category: .appBundle,
            requiresAdmin: !fileManager.isDeletableFile(atPath: app.url.path)
        )

        let bundleId = app.bundleIdentifier?.lowercased()
        let appName = app.name
        let bundleFolderName = app.url.deletingPathExtension().lastPathComponent

        // 2. Directorios en ~/Library
        let userLocations: [(subpath: String, category: TraceCategory, isLaunch: Bool)] = [
            ("Application Support", .applicationSupport, false),
            ("Caches", .caches, false),
            ("Preferences", .preferences, false),
            ("Preferences/ByHost", .preferences, false),
            ("Logs", .logs, false),
            ("Saved Application State", .savedState, false),
            ("Containers", .containers, false),
            ("Group Containers", .containers, false),
            ("HTTPStorages", .caches, false),
            ("WebKit", .caches, false),
            ("Cookies", .preferences, false),
            ("Application Scripts", .containers, false),
            ("LaunchAgents", .launchItems, true),
            ("Receipts", .receipts, false)
        ]

        for loc in userLocations {
            let dir = userLibraryURL.appendingPathComponent(loc.subpath, isDirectory: true)
            let matches = findMatches(
                in: dir,
                bundleId: bundleId,
                appNames: [appName, bundleFolderName],
                appBundlePath: app.url.path,
                inspectPlistForLaunch: loc.isLaunch
            )
            for matchURL in matches {
                addItem(
                    url: matchURL,
                    category: loc.category,
                    requiresAdmin: !fileManager.isDeletableFile(atPath: matchURL.path),
                    isLaunchItem: loc.isLaunch
                )
            }
        }

        // 3. Directorios en /Library (sistema / todos los usuarios)
        let systemLocations: [(subpath: String, category: TraceCategory, isLaunch: Bool)] = [
            ("Application Support", .applicationSupport, false),
            ("Caches", .caches, false),
            ("Preferences", .preferences, false),
            ("Logs", .logs, false),
            ("LaunchAgents", .launchItems, true),
            ("LaunchDaemons", .launchItems, true),
            ("PrivilegedHelperTools", .launchItems, true)
        ]

        for loc in systemLocations {
            let dir = systemLibraryURL.appendingPathComponent(loc.subpath, isDirectory: true)
            let matches = findMatches(
                in: dir,
                bundleId: bundleId,
                appNames: [appName, bundleFolderName],
                appBundlePath: app.url.path,
                inspectPlistForLaunch: loc.isLaunch
            )
            for matchURL in matches {
                let needsAdmin = !fileManager.isDeletableFile(atPath: matchURL.path)
                    || loc.subpath == "LaunchDaemons"
                    || loc.subpath == "PrivilegedHelperTools"
                addItem(
                    url: matchURL,
                    category: loc.category,
                    requiresAdmin: needsAdmin,
                    isLaunchItem: loc.isLaunch
                )
            }
        }

        // 4. Recibos de instaladores (.pkg) en /var/db/receipts
        if let bundleId {
            let receiptMatches = findMatches(
                in: receiptsURL,
                bundleId: bundleId,
                appNames: [],
                appBundlePath: app.url.path,
                inspectPlistForLaunch: false
            )
            for matchURL in receiptMatches {
                addItem(
                    url: matchURL,
                    category: .receipts,
                    requiresAdmin: true
                )
            }
        }

        return results
    }

    private func findMatches(
        in directory: URL,
        bundleId: String?,
        appNames: [String],
        appBundlePath: String,
        inspectPlistForLaunch: Bool
    ) -> [URL] {
        guard let contents = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let normalizedNames = Set(
            appNames
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { isSafeAppNameForMatching($0) }
                .flatMap { [$0.lowercased(), $0.lowercased().replacingOccurrences(of: " ", with: "")] }
        )

        var matches: [URL] = []

        for itemURL in contents {
            let fileName = itemURL.lastPathComponent
            let lowerName = fileName.lowercased()
            let baseName = itemURL.deletingPathExtension().lastPathComponent.lowercased()

            // Protección: no tocar archivos com.apple.* salvo que la app sea com.apple.*
            if lowerName.hasPrefix("com.apple.") && (bundleId?.hasPrefix("com.apple.") != true) {
                continue
            }

            if let bundleId, matchesBundleId(fileName: lowerName, bundleId: bundleId) {
                matches.append(itemURL)
                continue
            }

            if !normalizedNames.isEmpty {
                let compactBase = baseName.replacingOccurrences(of: " ", with: "")
                if normalizedNames.contains(baseName) || normalizedNames.contains(compactBase) {
                    matches.append(itemURL)
                    continue
                }
            }

            if inspectPlistForLaunch && itemURL.pathExtension.lowercased() == "plist" {
                if launchPlistReferencesApp(at: itemURL, bundleId: bundleId, appBundlePath: appBundlePath) {
                    matches.append(itemURL)
                }
            }
        }

        return matches
    }

    private func matchesBundleId(fileName: String, bundleId: String) -> Bool {
        if fileName == bundleId {
            return true
        }
        if fileName.hasPrefix(bundleId + ".")
            || fileName.hasPrefix(bundleId + "-")
            || fileName.hasPrefix(bundleId + "_") {
            return true
        }
        // Group Containers suelen tener prefijo de Team ID: "ABCD1234.com.example.App"
        if fileName.contains("." + bundleId) {
            return true
        }
        return false
    }

    private func isSafeAppNameForMatching(_ name: String) -> Bool {
        let lower = name.lowercased()
        if lower.count < 4 {
            return false
        }
        return !Self.genericNames.contains(lower)
    }

    private func launchPlistReferencesApp(at plistURL: URL, bundleId: String?, appBundlePath: String) -> Bool {
        guard let dict = NSDictionary(contentsOf: plistURL) as? [String: Any] else {
            return false
        }

        if let label = (dict["Label"] as? String)?.lowercased(),
           let bundleId,
           matchesBundleId(fileName: label, bundleId: bundleId) {
            return true
        }

        if let program = dict["Program"] as? String,
           program.hasPrefix(appBundlePath) {
            return true
        }

        if let args = dict["ProgramArguments"] as? [String],
           args.contains(where: { $0.hasPrefix(appBundlePath) }) {
            return true
        }

        return false
    }
}
