import SwiftUI

struct AliasesView: View {
    @StateObject private var sourceService = ShellConfigSourceService()
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var isAdding = false
    @State private var editContext: AliasEditContext? = nil
    @State private var saveError: String? = nil

    var body: some View {
        contentList
        .navigationTitle(loc["aliases.title"])
        .sheet(isPresented: $isAdding) {
            AliasEditorSheet(alias: nil) { alias in
                do {
                    try sourceService.addAlias(name: alias.name, command: alias.command)
                } catch {
                    saveError = error.localizedDescription
                }
            }
        }
        .sheet(item: $editContext) { context in
            AliasEditorSheet(alias: context.alias) { updated in
                guard updated.name != context.alias.name || updated.command != context.alias.command else { return }
                do {
                    try sourceService.updateAlias(
                        oldName: context.alias.name,
                        newName: updated.name,
                        newCommand: updated.command,
                        in: context.source
                    )
                } catch {
                    saveError = error.localizedDescription
                }
            }
        }
        .alert(loc["common.error"], isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0, saveError != nil { saveError = nil } }
        )) {
            Button(loc["common.ok"]) { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
        .task { sourceService.load() }
    }

    // MARK: - Content List

    private var contentList: some View {
        List {
            appConfigSection
            systemConfigSection
        }
        .listStyle(.inset)
        .accessibilityIdentifier("aliases.contentList")
    }

    // MARK: - App Config Section

    @ViewBuilder
    private var appConfigSection: some View {
        let appAliases = sourceService.appConfigSource?.aliases ?? []
        Section {
            if appAliases.isEmpty {
                Text(loc["aliases.noAliases"])
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    .accessibilityIdentifier("aliases.emptyState")
            } else {
                ForEach(appAliases) { alias in
                    if let appSource = sourceService.appConfigSource {
                        aliasRow(alias, source: appSource)
                    }
                }
            }
        } header: {
            HStack {
                Text(loc["aliases.appConfig"])
                Spacer()
                Button { isAdding = true } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .accessibilityIdentifier("aliases.appConfig.plusButton")
            }
            .accessibilityIdentifier("aliases.appConfig.header")
        }
    }

    // MARK: - System Config Section

    @ViewBuilder
    private var systemConfigSection: some View {
        let systemWithAliases = sourceService.systemSources.filter { !$0.aliases.isEmpty }
        if !systemWithAliases.isEmpty {
            Section {
                ForEach(systemWithAliases) { source in
                    DisclosureGroup {
                        ForEach(source.aliases) { alias in
                            aliasRow(alias, source: source)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(source.displayPath)
                                .font(.system(size: 13, design: .monospaced))
                            if source.isReadOnly {
                                Image(systemName: "lock")
                                    .font(.subheadline)
                                    .help(loc["section.readOnly"])
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text(loc["aliases.systemConfig"])
                    .accessibilityIdentifier("aliases.systemConfig.header")
            }
        }
    }

    // MARK: - Alias Row

    private func aliasRow(_ alias: ShellAlias, source: ShellConfigSource) -> some View {
        HStack(spacing: 8) {
            Text(alias.name)
                .font(.system(size: 15, design: .monospaced))
                .fontWeight(.medium)
                .frame(width: 200, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(alias.name)

            Text(alias.command)
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)

            if !source.isReadOnly {
                Button {
                    editContext = AliasEditContext(alias: alias, source: source)
                } label: {
                    Image(systemName: "pencil")
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    deleteAlias(alias, in: source)
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
        .accessibilityIdentifier("aliases.row.\(alias.name)")
    }

    // MARK: - Actions

    private func deleteAlias(_ alias: ShellAlias, in source: ShellConfigSource) {
        do {
            try sourceService.deleteAlias(name: alias.name, in: source)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

// MARK: - Edit Context

private struct AliasEditContext: Identifiable {
    let id = UUID()
    let alias: ShellAlias
    let source: ShellConfigSource
}
