import SwiftUI
import UniformTypeIdentifiers

// MARK: - Collection Detail View

struct CollectionDetailView: View {
    let collectionID: UUID
    @ObservedObject var service: ProjectCollectionService
    @ObservedObject private var loc = LocalizationManager.shared

    @State private var isAddingSection = false
    @State private var addingVariableToSection: UUID? = nil
    @State private var saveError: String? = nil
    @State private var renamingSection: CollectionSection? = nil
    @State private var renameText = ""

    private var collection: ProjectEnvCollection? {
        service.collection(for: collectionID)
    }

    var body: some View {
        sectionList
        .navigationTitle(collection?.name ?? "")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    importEnvAsSection()
                } label: {
                    Label(loc["collections.importSection"], systemImage: "doc.badge.plus")
                }
                .help(loc["collections.importSection"])

                Button {
                    isAddingSection = true
                } label: {
                    Label(loc["collections.addSection"], systemImage: "plus")
                }
                .help(loc["collections.addSection"])
            }
        }
        .sheet(isPresented: $isAddingSection) {
            AddSectionSheet { name in
                service.addSection(to: collectionID, name: name)
            }
        }
        .sheet(item: Binding(
            get: { addingVariableToSection.map { SectionIDWrapper(id: $0) } },
            set: { addingVariableToSection = $0?.id }
        )) { wrapper in
            AddCollectionVariableSheet(
                collectionID: collectionID,
                sectionID: wrapper.id,
                service: service
            )
        }
        .alert(loc["collections.renameSection"], isPresented: Binding(
            get: { renamingSection != nil },
            set: { if !$0 { renamingSection = nil } }
        )) {
            TextField(loc["collections.sectionNamePlaceholder"], text: $renameText)
            Button(loc["common.cancel"], role: .cancel) { renamingSection = nil }
            Button(loc["common.save"]) {
                if let sec = renamingSection {
                    let trimmed = renameText.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        service.renameSection(in: collectionID, sectionID: sec.id, newName: trimmed)
                    }
                }
                renamingSection = nil
            }
        }
        .alert(loc["common.error"], isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0, saveError != nil { saveError = nil } }
        )) {
            Button(loc["common.ok"]) { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
    }

    // MARK: - Section List

    private var sectionList: some View {
        List {
            if let collection = collection {
                if collection.sections.isEmpty {
                    Section {
                        Text(loc["collections.noSections"])
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 6)
                            .accessibilityIdentifier("collection.emptyState")
                    } header: {
                        HStack {
                            Text(collection.name)
                            Spacer()
                        }
                        .accessibilityIdentifier("collection.header.\(collection.name)")
                    }
                } else {
                    ForEach(collection.sections) { section in
                        sectionView(section)
                    }
                }
            }
        }
        .listStyle(.inset)
        .accessibilityIdentifier("collection.contentList")
    }

    @ViewBuilder
    private func sectionView(_ section: CollectionSection) -> some View {
        Section {
            if section.variables.isEmpty {
                Text(loc["section.noVariableFound"])
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            } else {
                ForEach(section.variables) { variable in
                    SectionVariableRow(
                        variable: variable,
                        collectionID: collectionID,
                        sectionID: section.id,
                        service: service
                    )
                }
            }
        } header: {
            HStack {
                Text(section.name)
                    .fontWeight(.medium)
                Spacer()
                Text(loc.format("collections.variableCount", section.variables.count))
                    .font(.body)
                    .foregroundStyle(.secondary)
                Button {
                    addingVariableToSection = section.id
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
            }
            .contextMenu {
                Button(loc["collections.renameSection"]) {
                    renameText = section.name
                    renamingSection = section
                }
                Button(loc["collections.exportSection"]) {
                    exportSection(section)
                }
                Divider()
                Button(loc["collections.deleteSection"], role: .destructive) {
                    service.deleteSection(from: collectionID, sectionID: section.id)
                }
            }
            .accessibilityIdentifier("collection.section.header.\(section.name)")
        }
    }

    // MARK: - Actions

    private func importEnvAsSection() {
        DispatchQueue.main.async {
            let panel = NSOpenPanel()
            panel.allowsMultipleSelection = false
            panel.canChooseDirectories = false
            panel.message = loc["collections.chooseImportFile"]
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                let sectionName = url.deletingPathExtension().lastPathComponent
                do {
                    try service.importSection(to: collectionID, name: sectionName, fromURL: url)
                } catch {
                    saveError = error.localizedDescription
                }
            }
        }
    }

    private func exportSection(_ section: CollectionSection) {
        DispatchQueue.main.async {
            let panel = NSSavePanel()
            panel.allowedContentTypes = [UTType.plainText]
            panel.nameFieldStringValue = "\(section.name).env"
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                let content = service.exportSection(section)
                try? content.data(using: .utf8)?.write(to: url, options: .atomic)
            }
        }
    }
}

// MARK: - Section Variable Row

struct SectionVariableRow: View {
    let variable: ProjectVariable
    let collectionID: UUID
    let sectionID: UUID
    @ObservedObject var service: ProjectCollectionService

    @ObservedObject private var loc = LocalizationManager.shared
    @State private var isEditing = false
    @State private var editKey = ""
    @State private var editValue = ""

    var body: some View {
        if isEditing {
            editRow
        } else {
            displayRow
        }
    }

    private var displayRow: some View {
        HStack(spacing: 8) {
            Text(variable.key)
                .font(.system(size: 15, design: .monospaced))
                .fontWeight(.medium)
                .frame(width: 200, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(variable.key)

            Text(variable.value.isEmpty ? loc["common.empty"] : variable.value)
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(variable.value.isEmpty ? .tertiary : .secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)

            Button { startEditing() } label: {
                Image(systemName: "pencil")
                    .foregroundStyle(.secondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(role: .destructive) {
                service.deleteVariable(from: collectionID, sectionID: sectionID, variableID: variable.id)
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(.secondary)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 6)
        .accessibilityIdentifier("collection.row.\(variable.key)")
    }

    private var editRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(loc["addVar.keyPlaceholder"], text: $editKey)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15, design: .monospaced))
            TextField(loc["common.value"], text: $editValue)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15, design: .monospaced))
            HStack {
                Spacer()
                Button(loc["common.cancel"]) { isEditing = false }
                    .keyboardShortcut(.cancelAction)
                Button(loc["common.save"]) { saveEdit() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(editKey.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(.vertical, 6)
    }

    private func startEditing() {
        editKey = variable.key
        editValue = variable.value
        isEditing = true
    }

    private func saveEdit() {
        var updated = variable
        updated.key = editKey
        updated.value = editValue
        service.updateVariable(in: collectionID, sectionID: sectionID, variable: updated)
        isEditing = false
    }
}

// MARK: - Helpers

private struct SectionIDWrapper: Identifiable {
    let id: UUID
}

// MARK: - Add Section Sheet

struct AddSectionSheet: View {
    let onAdd: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(loc["collections.addSection"]).font(.system(size: 16, weight: .semibold))

            LabeledContent(loc["collections.sectionName"]) {
                TextField(loc["collections.sectionNamePlaceholder"], text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            HStack {
                Spacer()
                Button(loc["common.cancel"]) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(loc["common.add"]) {
                    onAdd(name.trimmingCharacters(in: .whitespaces))
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}

// MARK: - Create Collection Sheet

struct CreateCollectionSheet: View {
    @ObservedObject var service: ProjectCollectionService
    var onCreated: ((UUID) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(loc["collections.newCollection"]).font(.system(size: 16, weight: .semibold))

            LabeledContent(loc["collections.collectionName"]) {
                TextField(loc["collections.collectionNamePlaceholder"], text: $name)
                    .textFieldStyle(.roundedBorder)
            }

            HStack {
                Spacer()
                Button(loc["common.cancel"]) { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button(loc["collections.importFromEnv"]) {
                    importFromEnv()
                }
                .disabled(trimmedName.isEmpty)

                Button(loc["collections.createEmpty"]) {
                    let id = service.createCollection(name: trimmedName)
                    onCreated?(id)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmedName.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)
    }

    private func importFromEnv() {
        DispatchQueue.main.async {
            let panel = NSOpenPanel()
            panel.allowsMultipleSelection = false
            panel.canChooseDirectories = false
            panel.message = loc["collections.chooseImportFile"]
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                do {
                    let id = try service.createCollection(name: trimmedName, fromURL: url)
                    onCreated?(id)
                    dismiss()
                } catch {
                    // silently ignored for now
                }
            }
        }
    }
}

// MARK: - Add Variable Sheet

struct AddCollectionVariableSheet: View {
    let collectionID: UUID
    let sectionID: UUID
    @ObservedObject var service: ProjectCollectionService

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loc = LocalizationManager.shared
    @State private var key = ""
    @State private var value = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(loc["collections.addVariable"]).font(.system(size: 16, weight: .semibold))

            LabeledContent(loc["common.name"]) {
                TextField(loc["addVar.keyPlaceholder"], text: $key)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 15, design: .monospaced))
            }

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
                    service.addVariable(to: collectionID, sectionID: sectionID, key: key, value: value)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(key.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}
