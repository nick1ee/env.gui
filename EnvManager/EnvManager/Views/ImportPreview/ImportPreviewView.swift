import SwiftUI

struct ImportPreviewView: View {
    @Binding var entries: [ImportEntry]
    let onApply: () -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared

    private var newEntries: [ImportEntry] { entries.filter { $0.status == .new } }
    private var conflictEntries: [ImportEntry] { entries.filter { $0.status == .conflict } }
    private var identicalEntries: [ImportEntry] { entries.filter { $0.status == .identical } }
    private var acceptedCount: Int { entries.filter { $0.isAccepted }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            entryList
            Divider()
            footer
        }
        .frame(width: 560, height: 440)
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(loc["import.title"])
                .font(.system(size: 16, weight: .semibold))
            Text(acceptedCount == 1
                 ? loc.format("import.changesSingular", acceptedCount)
                 : loc.format("import.changesPlural", acceptedCount))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
    }

    // MARK: - Entry list

    private var entryList: some View {
        List {
            if !newEntries.isEmpty {
                Section("\(loc["import.new"]) (\(newEntries.count))") {
                    ForEach(entryBindings(for: .new)) { $entry in
                        ImportEntryRow(entry: $entry)
                    }
                }
            }
            if !conflictEntries.isEmpty {
                Section("\(loc["import.conflicts"]) (\(conflictEntries.count))") {
                    ForEach(entryBindings(for: .conflict)) { $entry in
                        ImportEntryRow(entry: $entry)
                    }
                }
            }
            if !identicalEntries.isEmpty {
                Section("\(loc["import.identical"]) (\(identicalEntries.count))") {
                    ForEach(entryBindings(for: .identical)) { $entry in
                        ImportEntryRow(entry: $entry)
                    }
                }
            }
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Button(loc["import.acceptAllNew"]) {
                for i in entries.indices where entries[i].status == .new {
                    entries[i].isAccepted = true
                }
            }
            Spacer()
            Button(loc["common.cancel"]) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button(loc["import.apply"]) {
                onApply()
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
            .disabled(acceptedCount == 0)
        }
        .padding()
    }

    // MARK: - Binding helpers

    private func entryBindings(for status: ImportStatus) -> Binding<[ImportEntry]> {
        Binding(
            get: { entries.filter { $0.status == status } },
            set: { updated in
                for u in updated {
                    if let i = entries.firstIndex(where: { $0.id == u.id }) {
                        entries[i] = u
                    }
                }
            }
        )
    }
}
