import SwiftUI

struct PendingChangesBar: View {
    let count: Int
    let onApply: () -> Void
    let onDiscard: () -> Void

    @ObservedObject private var loc = LocalizationManager.shared

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "pencil.circle")
                .foregroundStyle(.secondary)
            Text(count == 1
                 ? loc.format("pending.singular", count)
                 : loc.format("pending.plural", count))
                .font(.body)
                .foregroundStyle(.secondary)
            Spacer()
            Button(loc["common.discard"], action: onDiscard)
                .buttonStyle(.bordered)
                .keyboardShortcut(.cancelAction)
            Button(loc["pending.applyChanges"], action: onApply)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
        .overlay(alignment: .top) {
            Divider()
        }
    }
}
