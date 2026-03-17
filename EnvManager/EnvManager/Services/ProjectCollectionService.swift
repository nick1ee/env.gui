import Foundation
import Combine

final class ProjectCollectionService: ObservableObject {
    @Published var collections: [ProjectEnvCollection] = []

    private var storageURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("EnvManager")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("collections.json")
    }

    // MARK: - Persistence

    func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path),
              let data = try? Data(contentsOf: storageURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode([ProjectEnvCollection].self, from: data) else { return }
        collections = decoded
    }

    func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(collections) else { return }
        try? data.write(to: storageURL, options: .atomic)
    }

    // MARK: - Collection CRUD

    @discardableResult
    func createCollection(name: String) -> UUID {
        let collection = ProjectEnvCollection(name: name)
        collections.append(collection)
        save()
        return collection.id
    }

    func createCollection(name: String, fromURL url: URL) throws -> UUID {
        let content = try String(contentsOf: url, encoding: .utf8)
        let (parsed, _) = DotEnvParser.parse(content: content, sourceFile: url)
        let variables = parsed.map { ProjectVariable(key: $0.key, value: $0.value) }
        let sectionName = url.deletingPathExtension().lastPathComponent
        let section = CollectionSection(name: sectionName, variables: variables)
        let collection = ProjectEnvCollection(name: name, sections: [section])
        collections.append(collection)
        save()
        return collection.id
    }

    func deleteCollection(id: UUID) {
        collections.removeAll { $0.id == id }
        save()
    }

    func renameCollection(id: UUID, newName: String) {
        guard let index = collections.firstIndex(where: { $0.id == id }) else { return }
        collections[index].name = newName
        save()
    }

    func collection(for id: UUID) -> ProjectEnvCollection? {
        collections.first { $0.id == id }
    }

    // MARK: - Section CRUD

    func addSection(to collectionID: UUID, name: String) {
        guard let index = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        let section = CollectionSection(name: name)
        collections[index].sections.append(section)
        save()
    }

    func importSection(to collectionID: UUID, name: String, fromURL url: URL) throws {
        guard let index = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        let content = try String(contentsOf: url, encoding: .utf8)
        let (parsed, _) = DotEnvParser.parse(content: content, sourceFile: url)
        let variables = parsed.map { ProjectVariable(key: $0.key, value: $0.value) }
        let section = CollectionSection(name: name, variables: variables)
        collections[index].sections.append(section)
        save()
    }

    func deleteSection(from collectionID: UUID, sectionID: UUID) {
        guard let cIdx = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        collections[cIdx].sections.removeAll { $0.id == sectionID }
        save()
    }

    func renameSection(in collectionID: UUID, sectionID: UUID, newName: String) {
        guard let cIdx = collections.firstIndex(where: { $0.id == collectionID }),
              let sIdx = collections[cIdx].sections.firstIndex(where: { $0.id == sectionID }) else { return }
        collections[cIdx].sections[sIdx].name = newName
        save()
    }

    // MARK: - Variable CRUD (within section)

    func addVariable(to collectionID: UUID, sectionID: UUID, key: String, value: String) {
        guard let cIdx = collections.firstIndex(where: { $0.id == collectionID }),
              let sIdx = collections[cIdx].sections.firstIndex(where: { $0.id == sectionID }) else { return }
        let variable = ProjectVariable(key: key, value: value)
        collections[cIdx].sections[sIdx].variables.append(variable)
        save()
    }

    func updateVariable(in collectionID: UUID, sectionID: UUID, variable: ProjectVariable) {
        guard let cIdx = collections.firstIndex(where: { $0.id == collectionID }),
              let sIdx = collections[cIdx].sections.firstIndex(where: { $0.id == sectionID }),
              let vIdx = collections[cIdx].sections[sIdx].variables.firstIndex(where: { $0.id == variable.id }) else { return }
        collections[cIdx].sections[sIdx].variables[vIdx] = variable
        save()
    }

    func deleteVariable(from collectionID: UUID, sectionID: UUID, variableID: UUID) {
        guard let cIdx = collections.firstIndex(where: { $0.id == collectionID }),
              let sIdx = collections[cIdx].sections.firstIndex(where: { $0.id == sectionID }) else { return }
        collections[cIdx].sections[sIdx].variables.removeAll { $0.id == variableID }
        save()
    }

    // MARK: - Export

    func exportSection(_ section: CollectionSection) -> String {
        let lines = section.variables.map { "\($0.key)=\(DotEnvParser.quoteValue($0.value))" }
        return lines.joined(separator: "\n") + "\n"
    }
}
