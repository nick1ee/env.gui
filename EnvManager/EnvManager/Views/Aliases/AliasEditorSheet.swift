import SwiftUI

struct AliasEditorSheet: View {
    let alias: ShellAlias?
    let onSave: (ShellAlias) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var name: String
    @State private var command: String

    init(alias: ShellAlias?, onSave: @escaping (ShellAlias) -> Void) {
        self.alias = alias
        self.onSave = onSave
        _name = State(initialValue: alias?.name ?? "")
        _command = State(initialValue: alias?.command ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(alias == nil ? loc["aliases.addAlias"] : loc["aliases.editAlias"])
                .font(.system(size: 16, weight: .semibold))

            LabeledContent(loc["common.name"]) {
                TextField("alias-name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 15, design: .monospaced))
            }
            ValidationMessage(message: nameValidationMessage)

            LabeledContent(loc["aliases.command"]) {
                TextField("ls -la", text: $command)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 15, design: .monospaced))
            }
            ValidationMessage(message: commandValidationMessage)

            HStack {
                Spacer()
                Button(loc["common.cancel"]) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(alias == nil ? loc["common.add"] : loc["common.save"]) { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
        }
        .padding()
        .frame(width: 400)
    }

    private var nameValidationMessage: String? {
        guard !name.isEmpty else { return nil }
        let candidate = ShellAlias(name: name, command: "placeholder")
        return candidate.nameValidationMessage
    }

    private var commandValidationMessage: String? {
        guard !command.isEmpty else { return nil }
        return nil
    }

    private var canSave: Bool {
        !name.isEmpty && !command.isEmpty && nameValidationMessage == nil
    }

    private func save() {
        let result = ShellAlias(id: alias?.id ?? UUID(), name: name, command: command)
        onSave(result)
        dismiss()
    }
}
