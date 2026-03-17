import SwiftUI

struct EnvVariableRow: View {
    let variable: EnvironmentVariable
    @ObservedObject var service: GlobalConfigService
    let onSave: () -> Void

    @ObservedObject private var loc = LocalizationManager.shared
    @State private var isEditing = false
    @State private var editKey = ""
    @State private var editValue = ""
    @State private var editIsMasked = false

    var body: some View {
        if isEditing {
            editRow
        } else {
            displayRow
        }
    }

    // MARK: - Display

    private var displayRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(variable.key)
                    .font(.system(size: 15, design: .monospaced))
                    .fontWeight(.semibold)

                Group {
                    if variable.isMasked {
                        Text("••••••••")
                            .foregroundStyle(.secondary)
                    } else {
                        Text(variable.value.isEmpty ? loc["common.empty"] : variable.value)
                            .foregroundStyle(variable.value.isEmpty ? .tertiary : .secondary)
                    }
                }
                .font(.system(size: 12, design: .monospaced))
            }

            Spacer()

            Text(loc["envRow.global"])
                .font(.caption)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.blue.opacity(0.1))
                .foregroundStyle(.blue)
                .clipShape(Capsule())

            Button {
                startEditing()
            } label: {
                Image(systemName: "pencil")
            }
            .buttonStyle(.plain)
            .help(loc["common.edit"])

            Button(role: .destructive) {
                service.deleteVariable(id: variable.id)
                onSave()
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.plain)
            .help(loc["common.delete"])
        }
        .padding(.vertical, 4)
    }

    // MARK: - Edit

    private var editRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(loc["addVar.keyPlaceholder"], text: $editKey)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15, design: .monospaced))
            ValidationMessage(message: editKeyValidationMessage)

            MaskedValueField(title: loc["common.value"], text: $editValue, isMasked: $editIsMasked)

            HStack {
                Spacer()
                Button(loc["common.cancel"]) { isEditing = false }
                    .keyboardShortcut(.cancelAction)
                Button(loc["common.save"]) { saveEdit() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(editKeyValidationMessage != nil || editKey.isEmpty)
            }
        }
        .padding(.vertical, 4)
    }

    private var editKeyValidationMessage: String? {
        guard !editKey.isEmpty else { return nil }
        return EnvironmentVariable(key: editKey, value: "", scope: .global, sourceFile: URL(fileURLWithPath: "/")).validationMessage
    }

    // MARK: - Helpers

    private func startEditing() {
        editKey = variable.key
        editValue = variable.value
        editIsMasked = variable.isMasked
        isEditing = true
    }

    private func saveEdit() {
        var updated = variable
        updated.key = editKey
        updated.value = editValue
        updated.isMasked = editIsMasked
        service.updateVariable(updated)
        onSave()
        isEditing = false
    }
}
