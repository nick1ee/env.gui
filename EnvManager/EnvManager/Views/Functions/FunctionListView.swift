import SwiftUI

struct FunctionsView: View {
    @StateObject private var sourceService = ShellConfigSourceService()
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var isAdding = false
    @State private var editContext: FunctionEditContext? = nil
    @State private var saveError: String? = nil

    var body: some View {
        contentList
        .navigationTitle(loc["functions.title"])
        .sheet(isPresented: $isAdding) {
            FunctionEditorSheet(function: nil) { fn in
                do {
                    try sourceService.addFunction(name: fn.name, body: fn.body)
                } catch {
                    saveError = error.localizedDescription
                }
            }
        }
        .sheet(item: $editContext) { context in
            FunctionEditorSheet(function: context.function) { updated in
                guard updated.name != context.function.name || updated.body != context.function.body else { return }
                do {
                    try sourceService.updateFunction(
                        oldName: context.function.name,
                        newName: updated.name,
                        newBody: updated.body,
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
        .accessibilityIdentifier("functions.contentList")
    }

    // MARK: - App Config Section

    @ViewBuilder
    private var appConfigSection: some View {
        let appFunctions = sourceService.appConfigSource?.functions ?? []
        Section {
            if appFunctions.isEmpty {
                Text(loc["functions.noFunctions"])
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    .accessibilityIdentifier("functions.emptyState")
            } else {
                ForEach(appFunctions) { fn in
                    if let appSource = sourceService.appConfigSource {
                        functionRow(fn, source: appSource)
                    }
                }
            }
        } header: {
            HStack {
                Text(loc["functions.appConfig"])
                Spacer()
                Button { isAdding = true } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .accessibilityIdentifier("functions.appConfig.plusButton")
            }
            .accessibilityIdentifier("functions.appConfig.header")
        }
    }

    // MARK: - System Config Section

    @ViewBuilder
    private var systemConfigSection: some View {
        let systemWithFunctions = sourceService.systemSources.filter { !$0.functions.isEmpty }
        if !systemWithFunctions.isEmpty {
            Section {
                ForEach(systemWithFunctions) { source in
                    DisclosureGroup {
                        ForEach(source.functions) { fn in
                            functionRow(fn, source: source)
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
                Text(loc["functions.systemConfig"])
                    .accessibilityIdentifier("functions.systemConfig.header")
            }
        }
    }

    // MARK: - Function Row

    private func functionRow(_ fn: ShellFunction, source: ShellConfigSource) -> some View {
        HStack(spacing: 8) {
            Text(fn.name + "()")
                .font(.system(size: 15, design: .monospaced))
                .fontWeight(.medium)
                .frame(width: 200, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(fn.name)

            Text(fn.body.components(separatedBy: "\n").first ?? "")
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)

            if !source.isReadOnly {
                Button {
                    editContext = FunctionEditContext(function: fn, source: source)
                } label: {
                    Image(systemName: "pencil")
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    deleteFunction(fn, in: source)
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
        .accessibilityIdentifier("functions.row.\(fn.name)")
    }

    // MARK: - Actions

    private func deleteFunction(_ fn: ShellFunction, in source: ShellConfigSource) {
        do {
            try sourceService.deleteFunction(name: fn.name, in: source)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

// MARK: - Edit Context

private struct FunctionEditContext: Identifiable {
    let id = UUID()
    let function: ShellFunction
    let source: ShellConfigSource
}
