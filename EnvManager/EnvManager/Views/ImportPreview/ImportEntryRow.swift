import SwiftUI

struct ImportEntryRow: View {
    @Binding var entry: ImportEntry

    @ObservedObject private var loc = LocalizationManager.shared

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Toggle("", isOn: $entry.isAccepted)
                .labelsHidden()
                .disabled(entry.status == .identical)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(entry.key)
                        .font(.system(size: 15, design: .monospaced))
                        .fontWeight(.semibold)
                    statusBadge
                }

                switch entry.status {
                case .new:
                    Text(entry.incomingValue.isEmpty ? loc["common.empty"] : entry.incomingValue)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.secondary)
                case .conflict:
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.currentValue ?? "")
                            .font(.system(size: 12, design: .monospaced))
                            .strikethrough()
                            .foregroundStyle(.secondary)
                        Text("→ " + entry.incomingValue)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.orange)
                    }
                case .identical:
                    Text(entry.incomingValue.isEmpty ? loc["common.empty"] : entry.incomingValue)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 2)
        .opacity(entry.status == .identical ? 0.5 : 1.0)
    }

    private var statusBadge: some View {
        Text(localizedStatus)
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(badgeColor.opacity(0.15))
            .foregroundStyle(badgeColor)
            .clipShape(Capsule())
    }

    private var localizedStatus: String {
        switch entry.status {
        case .new: return loc["import.new"]
        case .conflict: return loc["import.conflicts"]
        case .identical: return loc["import.identical"]
        }
    }

    private var badgeColor: Color {
        switch entry.status {
        case .new: return .green
        case .conflict: return .orange
        case .identical: return .secondary
        }
    }
}
