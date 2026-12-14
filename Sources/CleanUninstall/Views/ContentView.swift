import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var viewModel = UninstallerViewModel()
    @State private var isDropTargeted = false
    @State private var copiedPayPalEmail = false

    private let paypalEmail = "ormayjcapote@gmail.com"
    private var lang: AppLanguage { viewModel.language }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 380)
        } detail: {
            detailPane
        }
        .preferredColorScheme(viewModel.theme.colorScheme)
        .onAppear {
            viewModel.loadApps()
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
        .overlay {
            if isDropTargeted {
                dropOverlay
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Menu {
                    Picker(L10n.text("toolbar.theme", lang: lang), selection: $viewModel.theme) {
                        ForEach(AppTheme.allCases) { theme in
                            Label(theme.title(in: lang), systemImage: theme.systemImage)
                                .tag(theme)
                        }
                    }
                } label: {
                    Label(viewModel.theme.title(in: lang), systemImage: viewModel.theme.systemImage)
                }
                .help(L10n.text("toolbar.theme", lang: lang))

                Menu {
                    Picker(L10n.text("toolbar.language", lang: lang), selection: $viewModel.language) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.displayName).tag(language)
                        }
                    }
                } label: {
                    Label(viewModel.language.shortLabel, systemImage: "globe")
                }
                .help(L10n.text("toolbar.language", lang: lang))

                Button {
                    copiedPayPalEmail = false
                    viewModel.showDonateSheet = true
                } label: {
                    Label(L10n.text("toolbar.donate", lang: lang), systemImage: "heart.fill")
                        .foregroundColor(.pink)
                }
                .help("PayPal: \(paypalEmail)")
            }
        }
        .sheet(isPresented: $viewModel.showReportSheet) {
            if let report = viewModel.lastReport {
                reportSheet(report)
                    .preferredColorScheme(viewModel.theme.colorScheme)
            }
        }
        .sheet(isPresented: $viewModel.showDonateSheet) {
            donateSheet
                .preferredColorScheme(viewModel.theme.colorScheme)
        }
        .frame(minWidth: 920, minHeight: 580)
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                Picker("Filter", selection: $viewModel.filter) {
                    ForEach(AppFilter.allCases) { filter in
                        Text(filter.title(in: lang)).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 6)

            if viewModel.isLoadingApps && viewModel.apps.isEmpty {
                VStack(spacing: 10) {
                    ProgressView()
                    Text(L10n.text("sidebar.loading", lang: lang))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(viewModel.filteredApps, selection: Binding(
                    get: { viewModel.selectedApp },
                    set: { viewModel.selectApp($0) }
                )) { app in
                    appRow(app)
                        .tag(app)
                }
                .listStyle(.sidebar)
            }
        }
        .searchable(text: $viewModel.searchText, prompt: L10n.text("sidebar.searchPrompt", lang: lang))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    viewModel.loadApps()
                } label: {
                    Label(L10n.text("toolbar.refresh", lang: lang), systemImage: "arrow.clockwise")
                }
                .help(L10n.text("toolbar.refreshHelp", lang: lang))
            }
        }
    }

    private func appRow(_ app: InstalledApp) -> some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(app.name)
                        .font(.body)
                        .lineLimit(1)
                    if app.isRunning {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                    }
                }
                Text(FileSizeHelper.format(bytes: app.appSize))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var detailPane: some View {
        if let app = viewModel.selectedApp {
            AppDetailView(viewModel: viewModel, app: app)
        } else {
            VStack(spacing: 16) {
                Image(systemName: "trash.slash.circle")
                    .font(.system(size: 56))
                    .foregroundColor(.secondary)
                Text(L10n.text("empty.title", lang: lang))
                    .font(.title2.bold())
                Text(L10n.text("empty.subtitle", lang: lang))
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
    }

    private var dropOverlay: some View {
        ZStack {
            Color.accentColor.opacity(0.15)
            VStack(spacing: 12) {
                Image(systemName: "arrow.down.app.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.accentColor)
                Text(L10n.text("drop.title", lang: lang))
                    .font(.title3.bold())
            }
            .padding(32)
            .background(.ultraThickMaterial)
            .cornerRadius(16)
        }
        .ignoresSafeArea()
    }

    private func reportSheet(_ report: UninstallReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: report.isFullSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 36))
                    .foregroundColor(report.isFullSuccess ? .green : .orange)
                VStack(alignment: .leading, spacing: 4) {
                    Text(report.isFullSuccess ? L10n.text("report.success", lang: lang) : L10n.text("report.partial", lang: lang))
                        .font(.title3.bold())
                    Text(
                        lang == .es
                            ? "\(report.appName): \(report.removedItems.count) elementos eliminados (\(FileSizeHelper.format(bytes: report.freedBytes)) liberados)."
                            : "\(report.appName): \(report.removedItems.count) items removed (\(FileSizeHelper.format(bytes: report.freedBytes)) freed)."
                    )
                    .foregroundColor(.secondary)
                }
            }

            if !report.failedItems.isEmpty {
                Text(
                    lang == .es
                        ? "No se pudieron eliminar \(report.failedItems.count) elementos:"
                        : "Could not remove \(report.failedItems.count) items:"
                )
                .font(.subheadline.bold())
                List(report.failedItems, id: \.item.id) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.item.url.path)
                            .font(.caption)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(entry.reason)
                            .font(.caption2)
                            .foregroundColor(.red)
                    }
                }
                .frame(height: 140)
            }

            HStack {
                Spacer()
                Button(L10n.text("common.ok", lang: lang)) {
                    viewModel.showReportSheet = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 480)
    }

    private var donateSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.pink)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("donate.title", lang: lang))
                        .font(.title3.bold())
                    Text(L10n.text("donate.subtitle", lang: lang))
                        .font(.callout)
                        .foregroundColor(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.text("donate.paypalAccount", lang: lang))
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack {
                    Image(systemName: "envelope.fill")
                        .foregroundColor(.accentColor)
                    Text(paypalEmail)
                        .font(.body.monospaced())
                        .textSelection(.enabled)
                    Spacer()
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(paypalEmail, forType: .string)
                        copiedPayPalEmail = true
                    } label: {
                        Label(
                            copiedPayPalEmail
                                ? L10n.text("donate.copied", lang: lang)
                                : L10n.text("donate.copyEmail", lang: lang),
                            systemImage: copiedPayPalEmail ? "checkmark" : "doc.on.doc"
                        )
                    }
                    .buttonStyle(.bordered)
                }
                .padding(12)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)
            }

            HStack {
                Button {
                    if let url = URL(string: "https://www.paypal.com/myaccount/transfer/homepage") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Label(L10n.text("donate.openPayPal", lang: lang), systemImage: "arrow.up.right.square")
                }
                .buttonStyle(.borderedProminent)

                Spacer()

                Button(L10n.text("donate.close", lang: lang)) {
                    viewModel.showDonateSheet = false
                }
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            handled = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else {
                    return
                }
                Task { @MainActor in
                    _ = viewModel.handleDroppedURLs([url])
                }
            }
        }
        return handled
    }
}
