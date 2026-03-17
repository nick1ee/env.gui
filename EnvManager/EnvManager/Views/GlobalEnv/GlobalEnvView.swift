import SwiftUI

struct GlobalEnvView: View {
    @StateObject private var sourceService = ShellConfigSourceService()
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var pendingEdits: [String: PendingEdit] = [:]
    @State private var applyError: String? = nil
    @State private var isAddingVariable = false
    @State private var revealedKeys: Set<String> = []

    private static let sensitivePatterns = ["key", "token", "secret", "credential", "password", "auth"]

    var body: some View {
        contentList
        .safeAreaInset(edge: .bottom) {
            if !pendingEdits.isEmpty {
                PendingChangesBar(
                    count: pendingEdits.count,
                    onApply: applyPendingEdits,
                    onDiscard: discardPendingEdits
                )
            }
        }
        .navigationTitle(loc["globalEnv.title"])
        .sheet(isPresented: $isAddingVariable) {
            AddEnvVariableSheet(onAdd: { key, value in
                do {
                    try sourceService.addVariable(key: key, value: value)
                } catch {
                    applyError = error.localizedDescription
                }
            })
        }
        .alert(loc["globalEnv.applyError"], isPresented: Binding(
            get: { applyError != nil },
            set: { if !$0, applyError != nil { applyError = nil } }
        )) {
            Button(loc["common.ok"]) { applyError = nil }
        } message: {
            Text(applyError ?? "")
        }
        .task {
            sourceService.load()
            sourceService.checkForExternalChanges()
        }
    }

    // MARK: - Content List

    private var contentList: some View {
        List {
            appConfigSection
            systemConfigSection
        }
        .listStyle(.inset)
        .accessibilityIdentifier("globalVariable.contentList")
    }

    // MARK: - App Config Section

    @ViewBuilder
    private var appConfigSection: some View {
        Section {
            if let appSource = sourceService.appConfigSource {
                if appSource.isStale {
                    staleBanner(for: appSource)
                }
                if appSource.variables.isEmpty {
                    noVariableRow
                } else {
                    ForEach(appSource.variables) { variable in
                        variableRow(for: variable, in: appSource, canDelete: true)
                    }
                }
            } else {
                noVariableRow
            }
        } header: {
            HStack {
                Text(loc["globalEnv.appConfig"])
                Spacer()
                Button {
                    isAddingVariable = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .accessibilityIdentifier("globalVariable.appConfig.plusButton")
            }
            .accessibilityIdentifier("globalVariable.appConfig.header")
        }
    }

    // MARK: - System Config Section

    @ViewBuilder
    private var systemConfigSection: some View {
        let systemWithVars = sourceService.systemSources.filter { !$0.variables.isEmpty }
        if !systemWithVars.isEmpty {
            Section {
                ForEach(systemWithVars) { source in
                    DisclosureGroup {
                        if source.isStale {
                            staleBanner(for: source)
                        }
                        ForEach(source.variables) { variable in
                            variableRow(for: variable, in: source, canDelete: true)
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
                Text(loc["globalEnv.systemConfig"])
                    .accessibilityIdentifier("globalVariable.systemConfig.header")
            }
        }
    }

    // MARK: - Shared Components

    private var noVariableRow: some View {
        Text(loc["section.noVariableFound"])
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
            .accessibilityIdentifier("globalVariable.emptyState")
    }

    private func staleBanner(for source: ShellConfigSource) -> some View {
        HStack {
            Label(loc["section.fileChanged"], systemImage: "exclamationmark.triangle")
                .font(.system(size: 15))
                .foregroundStyle(.orange)
            Spacer()
            Button(loc["common.reload"]) {
                pendingEdits = pendingEdits.filter { $0.value.sourceURL != source.url }
                sourceService.reloadSource(url: source.url)
            }
            .font(.system(size: 15))
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Variable Row

    private func isSensitiveKey(_ key: String) -> Bool {
        let lower = key.lowercased()
        return Self.sensitivePatterns.contains { lower.contains($0) }
    }

    @ViewBuilder
    private func variableRow(for variable: EnvironmentVariable, in source: ShellConfigSource, canDelete: Bool) -> some View {
        let compositeKey = "\(source.url.path)::\(variable.key)"
        let pendingValue = pendingEdits[compositeKey]?.newValue
        let currentValue = pendingValue ?? variable.value
        let isPending = pendingValue != nil
        let isSensitive = isSensitiveKey(variable.key)
        let isRevealed = revealedKeys.contains(compositeKey)

        HStack(spacing: 8) {
            Text(variable.key)
                .font(.system(size: 15, design: .monospaced))
                .fontWeight(.medium)
                .frame(width: 200, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(variable.key)

            if source.isReadOnly {
                readOnlyValue(currentValue: currentValue, isSensitive: isSensitive, isRevealed: isRevealed)
            } else {
                editableValue(
                    variable: variable,
                    source: source,
                    compositeKey: compositeKey,
                    currentValue: currentValue,
                    isSensitive: isSensitive,
                    isRevealed: isRevealed
                )
            }

            if isSensitive {
                Button {
                    if isRevealed {
                        revealedKeys.remove(compositeKey)
                    } else {
                        revealedKeys.insert(compositeKey)
                    }
                } label: {
                    Image(systemName: isRevealed ? "eye" : "eye.slash")
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(isRevealed ? loc["sensitive.hide"] : loc["sensitive.show"])
            }

            if canDelete && !source.isReadOnly {
                Button(role: .destructive) {
                    deleteVariable(key: variable.key, in: source)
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
        .overlay(alignment: .leading) {
            if isPending {
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: 3)
                    .offset(x: -8)
            }
        }
        .padding(.leading, isPending ? 4 : 0)
        .accessibilityIdentifier("globalVariable.row.\(variable.key)")
    }

    @ViewBuilder
    private func readOnlyValue(currentValue: String, isSensitive: Bool, isRevealed: Bool) -> some View {
        if isSensitive && !isRevealed {
            Text("••••••••")
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(currentValue.isEmpty ? loc["common.empty"] : currentValue)
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func editableValue(
        variable: EnvironmentVariable,
        source: ShellConfigSource,
        compositeKey: String,
        currentValue: String,
        isSensitive: Bool,
        isRevealed: Bool
    ) -> some View {
        if isSensitive && !isRevealed {
            Text("••••••••")
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    revealedKeys.insert(compositeKey)
                }
        } else {
            EditableValueField(
                value: currentValue,
                onChange: { newVal in
                    handleValueChange(variable: variable, source: source, compositeKey: compositeKey, newValue: newVal)
                }
            )
        }
    }

    // MARK: - Actions

    private func handleValueChange(variable: EnvironmentVariable, source: ShellConfigSource, compositeKey: String, newValue: String) {
        if newValue == variable.value {
            pendingEdits.removeValue(forKey: compositeKey)
        } else {
            pendingEdits[compositeKey] = PendingEdit(
                key: variable.key,
                sourceURL: source.url,
                originalValue: variable.value,
                newValue: newValue
            )
        }
    }

    private func deleteVariable(key: String, in source: ShellConfigSource) {
        do {
            try sourceService.deleteVariable(key: key, in: source)
            let compositeKey = "\(source.url.path)::\(key)"
            pendingEdits.removeValue(forKey: compositeKey)
        } catch {
            applyError = error.localizedDescription
        }
    }

    private func applyPendingEdits() {
        do {
            try sourceService.applyEdits(Array(pendingEdits.values))
            pendingEdits.removeAll()
        } catch {
            applyError = error.localizedDescription
        }
    }

    private func discardPendingEdits() {
        pendingEdits.removeAll()
    }
}

// MARK: - EditableValueField

private struct EditableValueField: View {
    let value: String
    let onChange: (String) -> Void

    @ObservedObject private var loc = LocalizationManager.shared
    @State private var editValue: String = ""
    @State private var isEditing = false

    var body: some View {
        Group {
            if isEditing {
                TextField(loc["common.value"], text: $editValue, onCommit: commit)
                    .font(.system(size: 15, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
                    .onDisappear { commit() }
            } else {
                Text(value.isEmpty ? loc["common.empty"] : value)
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundStyle(value.isEmpty ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editValue = value
                        isEditing = true
                    }
            }
        }
        .onChange(of: value) { newValue in
            if !isEditing { editValue = newValue }
        }
    }

    private func commit() {
        isEditing = false
        onChange(editValue)
    }
}

// MARK: - AddEnvVariableSheet

struct AddEnvVariableSheet: View {
    let onAdd: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var key = ""
    @State private var value = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(loc["globalEnv.addVariable"]).font(.system(size: 16, weight: .semibold))

            LabeledContent(loc["common.name"]) {
                TextField(loc["addVar.keyPlaceholder"], text: $key)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 15, design: .monospaced))
            }
            ValidationMessage(message: keyValidationMessage)

            LabeledContent(loc["common.value"]) {
                TextField(loc["common.value"], text: $value)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 15, design: .monospaced))
            }

            HStack {
                Spacer()
                Button(loc["common.cancel"]) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(loc["common.add"]) {
                    onAdd(key, value)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(keyValidationMessage != nil || key.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
    }

    private var keyValidationMessage: String? {
        guard !key.isEmpty else { return nil }
        return EnvironmentVariable(key: key, value: "", scope: .global, sourceFile: URL(fileURLWithPath: "/")).validationMessage
    }
}
