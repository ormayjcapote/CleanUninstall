import SwiftUI

struct AppDetailView: View {
    @ObservedObject var viewModel: UninstallerViewModel
    let app: InstalledApp

    private var lang: AppLanguage { viewModel.language }

    var body: some View {
        VStack(spacing: 0) {
            headerSection
            Divider()
            tracesSection
            Divider()
            bottomBar
        }
        .sheet(isPresented: $viewModel.showConfirmSheet) {
            confirmSheet
                .preferredColorScheme(viewModel.theme.colorScheme)
        }
    }

    private var headerSection: some View {
        HStack(spacing: 16) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(app.name)
                        .font(.title2.bold())
                    if app.isRunning {
                        Label(L10n.text("badge.running", lang: lang), systemImage: "circle.fill")
                            .font(.caption)
                            .foregroundColor(.green)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    if app.isSystemProtected {
                        Label(L10n.text("badge.protected", lang: lang), systemImage: "lock.shield.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                Text(app.bundleIdentifier ?? L10n.text("app.noBundleId", lang: lang))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .textSelection(.enabled)

                HStack(spacing: 12) {
                    Text("\(L10n.text("app.version", lang: lang)): \(app.version)")
                    Text("•")
                    Text("\(L10n.text("app.bundle", lang: lang)): \(FileSizeHelper.format(bytes: app.appSize))")
                    Text("•")
                    Button(L10n.text("app.showInFinder", lang: lang)) {
                        viewModel.revealInFinder(app.url)
                    }
                    .buttonStyle(.link)
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(L10n.text("app.selectedTotal", lang: lang))
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(FileSizeHelper.format(bytes: viewModel.selectedTotalBytes))
                    .font(.title3.bold().monospacedDigit())
                Text(
                    lang == .es
                        ? "\(viewModel.selectedTracesCount) de \(viewModel.traces.count) elementos"
                        : "\(viewModel.selectedTracesCount) of \(viewModel.traces.count) items"
                )
                .font(.caption2)
                .foregroundColor(.secondary)
            }
        }
        .padding(20)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    @ViewBuilder
    private var tracesSection: some View {
        if viewModel.isScanningTraces {
            VStack(spacing: 12) {
                ProgressView()
                Text(L10n.text("traces.scanning", lang: lang))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.traces.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "checkmark.seal")
                    .font(.system(size: 36))
                    .foregroundColor(.secondary)
                Text(L10n.text("traces.empty", lang: lang))
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                HStack {
                    Text(L10n.text("traces.header", lang: lang))
                        .font(.headline)
                    Spacer()
                    Button(L10n.text("traces.selectAll", lang: lang)) {
                        viewModel.setAllSelected(true)
                    }
                    .buttonStyle(.borderless)
                    Button(L10n.text("traces.deselectAll", lang: lang)) {
                        viewModel.setAllSelected(false)
                    }
                    .buttonStyle(.borderless)
                    Button {
                        viewModel.scanTraces(for: app)
                    } label: {
                        Label(L10n.text("traces.rescan", lang: lang), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                List {
                    ForEach(viewModel.groupedTraces, id: \.category) { group in
                        Section {
                            ForEach(group.items) { item in
                                traceRow(item)
                            }
                        } header: {
                            Label(group.category.localizedTitle(in: lang), systemImage: group.category.systemImage)
                                .font(.subheadline.bold())
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
    }

    private func traceRow(_ item: TraceItem) -> some View {
        HStack(spacing: 10) {
            Toggle(
                "",
                isOn: Binding(
                    get: { item.isSelected },
                    set: { _ in viewModel.toggleSelection(for: item.id) }
                )
            )
            .labelsHidden()
            .toggleStyle(.checkbox)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.displayName)
                        .font(.body)
                        .lineLimit(1)
                    if item.requiresAdmin {
                        Text(L10n.text("traces.adminBadge", lang: lang))
                            .font(.caption2.bold())
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.orange.opacity(0.18))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                    if item.isLaunchItem {
                        Text(L10n.text("traces.backgroundBadge", lang: lang))
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.blue.opacity(0.15))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                }
                Text(item.url.path)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Text(FileSizeHelper.format(bytes: item.size))
                .font(.caption.monospacedDigit())
                .foregroundColor(.secondary)

            Button {
                viewModel.revealInFinder(item.url)
            } label: {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.borderless)
            .help(L10n.text("app.showInFinder", lang: lang))
        }
        .padding(.vertical, 2)
    }

    private var bottomBar: some View {
        HStack(spacing: 16) {
            Picker(L10n.text("bottom.mode", lang: lang), selection: $viewModel.removalMode) {
                ForEach(RemovalMode.allCases) { mode in
                    Text(mode.localizedTitle(in: lang)).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 380)

            Spacer()

            if viewModel.isUninstalling {
                ProgressView()
                    .controlSize(.small)
                Text(L10n.text("bottom.uninstalling", lang: lang))
                    .foregroundColor(.secondary)
            }

            Button(role: .destructive) {
                viewModel.showConfirmSheet = true
            } label: {
                Label(L10n.text("bottom.uninstall", lang: lang), systemImage: "trash.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(
                app.isSystemProtected
                    || viewModel.selectedTracesCount == 0
                    || viewModel.isUninstalling
                    || viewModel.isScanningTraces
            )
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var confirmSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: app.icon)
                    .resizable()
                    .frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 4) {
                    Text(lang == .es ? "¿Desinstalar \(app.name)?" : "Uninstall \(app.name)?")
                        .font(.title3.bold())
                    Text(
                        lang == .es
                            ? "Se eliminarán \(viewModel.selectedTracesCount) elementos (\(FileSizeHelper.format(bytes: viewModel.selectedTotalBytes)))."
                            : "\(viewModel.selectedTracesCount) items (\(FileSizeHelper.format(bytes: viewModel.selectedTotalBytes))) will be removed."
                    )
                    .foregroundColor(.secondary)
                }
            }

            if app.isRunning {
                Label(
                    L10n.text("confirm.runningWarning", lang: lang),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.callout)
                .foregroundColor(.orange)
            }

            if viewModel.hasAdminItemsSelected {
                Label(
                    L10n.text("confirm.adminWarning", lang: lang),
                    systemImage: "lock.fill"
                )
                .font(.callout)
                .foregroundColor(.secondary)
            }

            Text(
                viewModel.removalMode == .moveToTrash
                    ? L10n.text("confirm.trashNote", lang: lang)
                    : L10n.text("confirm.permanentNote", lang: lang)
            )
            .font(.caption)
            .foregroundColor(.secondary)

            HStack {
                Spacer()
                Button(L10n.text("common.cancel", lang: lang)) {
                    viewModel.showConfirmSheet = false
                }
                .keyboardShortcut(.cancelAction)

                Button(L10n.text("confirm.action", lang: lang)) {
                    viewModel.performUninstall()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }
}
