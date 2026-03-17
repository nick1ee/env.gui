import SwiftUI

struct MaskedValueField: View {
    let title: String
    @Binding var text: String
    @Binding var isMasked: Bool

    @ObservedObject private var loc = LocalizationManager.shared

    var body: some View {
        HStack {
            if isMasked {
                SecureField(title, text: $text)
            } else {
                TextField(title, text: $text)
            }

            Button {
                isMasked.toggle()
            } label: {
                Image(systemName: isMasked ? "eye.slash" : "eye")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(isMasked ? loc["sensitive.show"] : loc["sensitive.hide"])
        }
    }
}
