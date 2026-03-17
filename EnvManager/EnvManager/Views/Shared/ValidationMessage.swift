import SwiftUI

/// Displays an inline validation error message below a field.
struct ValidationMessage: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.red)
        }
    }
}
