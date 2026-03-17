import SwiftUI

struct ShellConfigSourceSection: View {
    let source: ShellConfigSource
    @Binding var pendingEdits: [String: PendingEdit]
    let onReload: () -> Void

    @ObservedObject private var loc = LocalizationManager.shared
    @State private var isExpanded = true
    @State private var revealedKeys: Set<String> = []

    private static let sensitivePatterns = ["key", "token", "secret", "credential", "password", "auth"]

    private func isSensitiveKey(_ key: String) -> Bool {
        let lower = key.lowercased()
        return Self.sensitivePatterns.contains { lower.contains($0) }
    }

    var body: some View {
        Section {
            if isExpanded {
                if source.isStale {
                    staleBanner
                }
                if source.variables.isEmpty {
                    Text(loc["section.noVariableFound"])
                        .foregroundStyle(.secondary)
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 4)
                } else {
                    ForEach(source.variables) { variable in
                        variableRow(for: variable)
                    }
                }
            }
        } header: {
            sectionHeader
        }
    }

    // MARK: - Header

    private var sectionHeader: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 12)
                Text(source.displayPath)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)
                if source.isReadOnly {
                    Image(systemName: "lock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .help(loc["section.readOnly"])
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stale banner

    private var staleBanner: some View {
        HStack {
            Label(loc["section.fileChanged"], systemImage: "exclamationmark.triangle")
                .font(.subheadline)
                .foregroundStyle(.orange)
            Spacer()
            Button(loc["common.reload"]) { onReload() }
                .font(.subheadline)
                .buttonStyle(.bordered)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Variable row

    @ViewBuilder
    private func variableRow(for variable: EnvironmentVariable) -> some View {
        let compositeKey = "\(source.url.path)::\(variable.key)"
        let pendingValue = pendingEdits[compositeKey]?.newValue
        let currentValue = pendingValue ?? variable.value
        let isPending = pendingValue != nil
        let isSensitive = isSensitiveKey(variable.key)
        let isRevealed = revealedKeys.contains(compositeKey)

        HStack(spacing: 8) {
            Text(variable.key)
                .font(.system(size: 15, design: .monospaced))
                .fontWeight(.semibold)
                .frame(width: 200, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(variable.key)

            if source.isReadOnly {
                readOnlyValue(currentValue: currentValue, isSensitive: isSensitive, isRevealed: isRevealed)
            } else {
                editableValue(
                    variable: variable,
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
                }
                .buttonStyle(.plain)
                .help(isRevealed ? loc["sensitive.hide"] : loc["sensitive.show"])
            }
        }
        .padding(.vertical, 2)
        .overlay(alignment: .leading) {
            if isPending {
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: 3)
                    .offset(x: -8)
            }
        }
        .padding(.leading, isPending ? 4 : 0)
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
                    handleValueChange(variable: variable, compositeKey: compositeKey, newValue: newVal)
                }
            )
        }
    }

    private func handleValueChange(variable: EnvironmentVariable, compositeKey: String, newValue: String) {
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
