import AppKit
import Foundation
import SwiftUI

public enum AppFilter: String, CaseIterable, Identifiable {
    case all = "all"
    case thirdParty = "thirdParty"
    case running = "running"

    public var id: String { rawValue }

    public func title(in lang: AppLanguage) -> String {
        switch self {
        case .all: return L10n.text("filter.all", lang: lang)
        case .thirdParty: return L10n.text("filter.thirdParty", lang: lang)
        case .running: return L10n.text("filter.running", lang: lang)
        }
    }
}

@MainActor
public final class UninstallerViewModel: ObservableObject {
    @Published public var apps: [InstalledApp] = []
    @Published public var selectedApp: InstalledApp?
    @Published public var traces: [TraceItem] = []
    @Published public var searchText: String = ""
    @Published public var filter: AppFilter = .all
    @Published public var removalMode: RemovalMode = .moveToTrash

    @Published public var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "appLanguage") }
    }
    @Published public var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "appTheme") }
    }

    @Published public var isLoadingApps: Bool = false
    @Published public var isScanningTraces: Bool = false
    @Published public var isUninstalling: Bool = false

    @Published public var showConfirmSheet: Bool = false
    @Published public var lastReport: UninstallReport?
    @Published public var showReportSheet: Bool = false
    @Published public var showDonateSheet: Bool = false

    private let appScanner = AppScanner()
    private let traceScanner = TraceScanner()
    private let uninstaller = AppUninstaller()

    public init() {
        let savedLang = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.es.rawValue
        self.language = AppLanguage(rawValue: savedLang) ?? .es

        let savedTheme = UserDefaults.standard.string(forKey: "appTheme") ?? AppTheme.system.rawValue
        self.theme = AppTheme(rawValue: savedTheme) ?? .system
    }

    public var filteredApps: [InstalledApp] {
        apps.filter { app in
            let matchesSearch: Bool
            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                matchesSearch = true
            } else {
                let query = searchText.lowercased()
                matchesSearch = app.name.lowercased().contains(query)
                    || (app.bundleIdentifier?.lowercased().contains(query) ?? false)
            }

            let matchesFilter: Bool
            switch filter {
            case .all:
                matchesFilter = true
            case .thirdParty:
                matchesFilter = !(app.bundleIdentifier?.hasPrefix("com.apple.") ?? false)
            case .running:
                matchesFilter = app.isRunning
            }

            return matchesSearch && matchesFilter
        }
    }

    public var selectedTracesCount: Int {
        traces.filter(\.isSelected).count
    }

    public var selectedTotalBytes: Int64 {
        traces.filter(\.isSelected).reduce(0) { $0 + $1.size }
    }

    public var hasAdminItemsSelected: Bool {
        traces.contains { $0.isSelected && $0.requiresAdmin }
    }

    public var groupedTraces: [(category: TraceCategory, items: [TraceItem])] {
        let grouped = Dictionary(grouping: traces, by: \.category)
        return TraceCategory.allCases.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return (category, items)
        }
    }

    public func loadApps() {
        isLoadingApps = true
        Task.detached(priority: .userInitiated) { [appScanner] in
            let found = appScanner.scanInstalledApps()
            await MainActor.run {
                self.apps = found
                self.isLoadingApps = false
                if let current = self.selectedApp,
                   !found.contains(where: { $0.id == current.id }) {
                    self.selectedApp = nil
                    self.traces = []
                }
            }
        }
    }

    public func selectApp(_ app: InstalledApp?) {
        selectedApp = app
        guard let app else {
            traces = []
            return
        }
        scanTraces(for: app)
    }

    public func scanTraces(for app: InstalledApp) {
        isScanningTraces = true
        traces = []
        Task.detached(priority: .userInitiated) { [traceScanner] in
            let foundTraces = traceScanner.scanTraces(for: app)
            await MainActor.run {
                if self.selectedApp?.id == app.id {
                    self.traces = foundTraces
                }
                self.isScanningTraces = false
            }
        }
    }

    public func handleDroppedURLs(_ urls: [URL]) -> Bool {
        guard let appURL = urls.first(where: { $0.pathExtension.lowercased() == "app" }),
              let inspected = appScanner.inspectApp(at: appURL) else {
            return false
        }
        if !apps.contains(where: { $0.id == inspected.id }) {
            apps.insert(inspected, at: 0)
        }
        selectApp(inspected)
        return true
    }

    public func toggleSelection(for itemId: String) {
        guard let index = traces.firstIndex(where: { $0.id == itemId }) else { return }
        traces[index].isSelected.toggle()
    }

    public func setAllSelected(_ selected: Bool) {
        for index in traces.indices {
            traces[index].isSelected = selected
        }
    }

    public func performUninstall() {
        guard let app = selectedApp else { return }
        let itemsToRemove = traces
        let mode = removalMode
        isUninstalling = true
        showConfirmSheet = false

        Task {
            let report = await uninstaller.uninstall(app: app, items: itemsToRemove, mode: mode)
            self.isUninstalling = false
            self.lastReport = report
            self.showReportSheet = true
            self.loadApps()
            if report.isFullSuccess {
                self.selectedApp = nil
                self.traces = []
            } else {
                self.scanTraces(for: app)
            }
        }
    }

    public func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}
