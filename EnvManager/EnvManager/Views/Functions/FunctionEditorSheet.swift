import SwiftUI

struct FunctionEditorSheet: View {
    let function: ShellFunction?
    let onSave: (ShellFunction) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var name: String
    @State private var functionBody: String

    init(function: ShellFunction?, onSave: @escaping (ShellFunction) -> Void) {
        self.function = function
        self.onSave = onSave
        _name = State(initialValue: function?.name ?? "")
        _functionBody = State(initialValue: function?.body ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(function == nil ? loc["functions.addFunction"] : loc["functions.editFunction"])
                .font(.system(size: 16, weight: .semibold))

            LabeledContent(loc["common.name"]) {
                TextField("function_name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 15, design: .monospaced))
            }
            ValidationMessage(message: nameValidationMessage)

            Text(loc["functions.body"])
                .font(.body)
                .foregroundStyle(.secondary)

            TextEditor(text: $functionBody)
                .font(.system(size: 15, design: .monospaced))
                .frame(minHeight: 120)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(.separator, lineWidth: 1)
                )

            ValidationMessage(message: bodyValidationMessage)

            HStack {
                Spacer()
                Button(loc["common.cancel"]) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(function == nil ? loc["common.add"] : loc["common.save"]) { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
        }
        .padding()
        .frame(width: 480, height: 340)
    }

    private var nameValidationMessage: String? {
        guard !name.isEmpty else { return nil }
        let candidate = ShellFunction(name: name, body: "placeholder")
        return candidate.nameValidationMessage
    }

    private var bodyValidationMessage: String? {
        guard functionBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return ShellFunction.ValidationError.emptyBody.errorDescription
    }

    private var canSave: Bool {
        !name.isEmpty && !functionBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && nameValidationMessage == nil
    }

    private func save() {
        let result = ShellFunction(id: function?.id ?? UUID(), name: name, body: functionBody)
        onSave(result)
        dismiss()
    }
}
