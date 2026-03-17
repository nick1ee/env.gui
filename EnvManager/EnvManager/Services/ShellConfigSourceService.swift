import Foundation

// MARK: - Error types

enum ShellConfigPatchError: LocalizedError {
    case readOnly(url: URL)
    case keyNotFound(key: String, url: URL)
    case writeFailure(url: URL, underlying: Error)

    var errorDescription: String? {
        switch self {
        case .readOnly(let url):
            return "'\(url.lastPathComponent)' is read-only and cannot be modified."
        case .keyNotFound(let key, let url):
            return "Key '\(key)' not found in '\(url.lastPathComponent)'."
        case .writeFailure(let url, let error):
            return "Failed to write '\(url.lastPathComponent)': \(error.localizedDescription)"
        }
    }
}

// MARK: - Service

final class ShellConfigSourceService: ObservableObject {

    @Published var sources: [ShellConfigSource] = []
    @Published var loadError: String? = nil

    private let homeDir: URL

    init(homeDir: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.homeDir = homeDir
    }

    // MARK: - URLs

    var appConfigURL: URL {
        homeDir.appendingPathComponent(".env_gui_config")
    }

    static let candidateRelativePaths: [String] = [
        ".env_gui_config",
        ".zprofile",
        ".zshrc",
        ".bash_profile",
        ".bashrc",
        ".profile"
    ]

    private var candidateURLs: [URL] {
        Self.candidateRelativePaths.map { homeDir.appendingPathComponent($0) }
    }

    // MARK: - Computed: App vs System sources

    var appConfigSource: ShellConfigSource? {
        sources.first { $0.url.lastPathComponent == ".env_gui_config" }
    }

    var systemSources: [ShellConfigSource] {
        sources
            .filter { $0.url.lastPathComponent != ".env_gui_config" }
            .sorted { a, b in
                let aCount = a.variables.count + a.aliases.count + a.functions.count
                let bCount = b.variables.count + b.aliases.count + b.functions.count
                if aCount > 0 && bCount == 0 { return true }
                if aCount == 0 && bCount > 0 { return false }
                return false
            }
    }

    // MARK: - Load

    func load() {
        var loaded: [ShellConfigSource] = []

        for url in candidateURLs {
            guard FileManager.default.fileExists(atPath: url.path) else { continue }

            do {
                let content = try String(contentsOf: url, encoding: .utf8)
                let rawLines = content.components(separatedBy: "\n")
                let parsed = ShellConfigParser.parse(content: content, sourceFile: url)
                let isReadOnly = !FileManager.default.isWritableFile(atPath: url.path)
                let modDate = try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date

                let source = ShellConfigSource(
                    id: url,
                    url: url,
                    displayPath: abbreviatePath(url),
                    variables: parsed.variables,
                    aliases: parsed.aliases,
                    functions: parsed.functions,
                    rawLines: rawLines,
                    isReadOnly: isReadOnly,
                    modificationDate: modDate
                )
                loaded.append(source)
            } catch {
                if loadError == nil {
                    loadError = "Could not read \(url.lastPathComponent): \(error.localizedDescription)"
                }
            }
        }

        sources = loaded
    }

    // MARK: - Stale detection

    func checkForExternalChanges() {
        var updated = sources
        for i in updated.indices {
            let url = updated[i].url
            let currentDate = try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
            if let current = currentDate, current != updated[i].modificationDate {
                updated[i].isStale = true
            }
        }
        sources = updated
    }

    func reloadSource(url: URL) {
        guard let index = sources.firstIndex(where: { $0.url == url }) else {
            load()
            return
        }
        do {
            let content = try String(contentsOf: url, encoding: .utf8)
            let rawLines = content.components(separatedBy: "\n")
            let parsed = ShellConfigParser.parse(content: content, sourceFile: url)
            let isReadOnly = !FileManager.default.isWritableFile(atPath: url.path)
            let modDate = try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
            sources[index] = ShellConfigSource(
                id: url,
                url: url,
                displayPath: abbreviatePath(url),
                variables: parsed.variables,
                aliases: parsed.aliases,
                functions: parsed.functions,
                rawLines: rawLines,
                isReadOnly: isReadOnly,
                modificationDate: modDate,
                isStale: false
            )
        } catch {
            loadError = error.localizedDescription
        }
    }

    // MARK: - Variable CRUD

    func addVariable(key: String, value: String) throws {
        let url = appConfigURL
        let exportLine = "export \(key)=\(ShellConfigParser.quoteValue(value))"

        if !FileManager.default.fileExists(atPath: url.path) {
            let content = exportLine + "\n"
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: url, options: .atomic)
        } else {
            var content = try String(contentsOf: url, encoding: .utf8)
            if content.hasSuffix("\n") {
                content += exportLine + "\n"
            } else {
                content += "\n" + exportLine + "\n"
            }
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: url, options: .atomic)
        }
        load()
    }

    func deleteVariable(key: String, in source: ShellConfigSource) throws {
        guard !source.isReadOnly else {
            throw ShellConfigPatchError.readOnly(url: source.url)
        }
        let prefix = "export \(key)="
        var lines = source.rawLines
        lines.removeAll { $0.trimmingCharacters(in: .whitespaces).hasPrefix(prefix) }
        let content = lines.joined(separator: "\n")
        guard let data = content.data(using: .utf8) else { return }
        try data.write(to: source.url, options: .atomic)
        load()
    }

    // MARK: - Alias CRUD

    func addAlias(name: String, command: String) throws {
        let url = appConfigURL
        let aliasLine = "alias \(name)=\(ShellConfigParser.quoteAliasCommand(command))"

        if !FileManager.default.fileExists(atPath: url.path) {
            let content = aliasLine + "\n"
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: url, options: .atomic)
        } else {
            var content = try String(contentsOf: url, encoding: .utf8)
            if content.hasSuffix("\n") {
                content += aliasLine + "\n"
            } else {
                content += "\n" + aliasLine + "\n"
            }
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: url, options: .atomic)
        }
        load()
    }

    func deleteAlias(name: String, in source: ShellConfigSource) throws {
        guard !source.isReadOnly else {
            throw ShellConfigPatchError.readOnly(url: source.url)
        }
        let prefix = "alias \(name)="
        var lines = source.rawLines
        lines.removeAll { $0.trimmingCharacters(in: .whitespaces).hasPrefix(prefix) }
        let content = lines.joined(separator: "\n")
        guard let data = content.data(using: .utf8) else { return }
        try data.write(to: source.url, options: .atomic)
        load()
    }

    func updateAlias(oldName: String, newName: String, newCommand: String, in source: ShellConfigSource) throws {
        guard !source.isReadOnly else {
            throw ShellConfigPatchError.readOnly(url: source.url)
        }
        let prefix = "alias \(oldName)="
        guard let lineIndex = source.rawLines.firstIndex(where: {
            $0.trimmingCharacters(in: .whitespaces).hasPrefix(prefix)
        }) else {
            throw ShellConfigPatchError.keyNotFound(key: oldName, url: source.url)
        }
        var updatedLines = source.rawLines
        updatedLines[lineIndex] = "alias \(newName)=\(ShellConfigParser.quoteAliasCommand(newCommand))"
        let newContent = updatedLines.joined(separator: "\n")
        guard let data = newContent.data(using: .utf8) else { return }
        try data.write(to: source.url, options: .atomic)
        load()
    }

    // MARK: - Patch Variable

    func patchVariable(key: String, newValue: String, in source: ShellConfigSource) throws {
        guard !source.isReadOnly else {
            throw ShellConfigPatchError.readOnly(url: source.url)
        }

        let prefix = "export \(key)="
        guard let lineIndex = source.rawLines.firstIndex(where: { $0.hasPrefix(prefix) }) else {
            throw ShellConfigPatchError.keyNotFound(key: key, url: source.url)
        }

        var updatedLines = source.rawLines
        updatedLines[lineIndex] = "export \(key)=\(ShellConfigParser.quoteValue(newValue))"
        let newContent = updatedLines.joined(separator: "\n")

        guard let data = newContent.data(using: .utf8) else { return }
        do {
            try data.write(to: source.url, options: .atomic)
        } catch {
            throw ShellConfigPatchError.writeFailure(url: source.url, underlying: error)
        }
    }

    @discardableResult
    func applyEdits(_ edits: [PendingEdit]) throws -> [URL] {
        var byURL: [URL: [PendingEdit]] = [:]
        for edit in edits {
            byURL[edit.sourceURL, default: []].append(edit)
        }

        var written: [URL] = []
        var errors: [String] = []

        for (url, fileEdits) in byURL {
            guard let sourceIndex = sources.firstIndex(where: { $0.url == url }) else { continue }
            var source = sources[sourceIndex]

            if let freshContent = try? String(contentsOf: url, encoding: .utf8) {
                source.rawLines = freshContent.components(separatedBy: "\n")
            }

            var patchError: Error? = nil
            for edit in fileEdits {
                guard edit.newValue != edit.originalValue else { continue }
                do {
                    try patchVariable(key: edit.key, newValue: edit.newValue, in: source)
                    let prefix = "export \(edit.key)="
                    if let lineIdx = source.rawLines.firstIndex(where: { $0.hasPrefix(prefix) }) {
                        source.rawLines[lineIdx] = "export \(edit.key)=\(ShellConfigParser.quoteValue(edit.newValue))"
                    }
                } catch {
                    patchError = error
                    errors.append(error.localizedDescription)
                    break
                }
            }

            if patchError == nil {
                written.append(url)
                let newDate = try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
                sources[sourceIndex].modificationDate = newDate
                sources[sourceIndex].isStale = false
            }
        }

        if !errors.isEmpty {
            throw ShellConfigPatchError.writeFailure(
                url: written.first ?? URL(fileURLWithPath: "/"),
                underlying: NSError(domain: "ShellConfigPatch", code: 0,
                                    userInfo: [NSLocalizedDescriptionKey: errors.joined(separator: "\n")])
            )
        }

        load()
        return written
    }

    // MARK: - Function CRUD

    func addFunction(name: String, body: String) throws {
        let url = appConfigURL
        var lines: [String] = []
        lines.append("function \(name)() {")
        for bodyLine in body.components(separatedBy: "\n") {
            lines.append("  \(bodyLine)")
        }
        lines.append("}")
        let block = lines.joined(separator: "\n")

        if !FileManager.default.fileExists(atPath: url.path) {
            let content = block + "\n"
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: url, options: .atomic)
        } else {
            var content = try String(contentsOf: url, encoding: .utf8)
            if content.hasSuffix("\n") {
                content += block + "\n"
            } else {
                content += "\n" + block + "\n"
            }
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: url, options: .atomic)
        }
        load()
    }

    func deleteFunction(name: String, in source: ShellConfigSource) throws {
        guard !source.isReadOnly else {
            throw ShellConfigPatchError.readOnly(url: source.url)
        }

        let headerPattern = "function \(name)()"
        var lines = source.rawLines
        guard let startIdx = lines.firstIndex(where: {
            $0.trimmingCharacters(in: .whitespaces).hasPrefix(headerPattern)
        }) else {
            throw ShellConfigPatchError.keyNotFound(key: name, url: source.url)
        }

        var braceCount = 0
        var endIdx = startIdx
        for i in startIdx..<lines.count {
            let line = lines[i]
            braceCount += line.filter { $0 == "{" }.count
            braceCount -= line.filter { $0 == "}" }.count
            if braceCount == 0 {
                endIdx = i
                break
            }
        }

        lines.removeSubrange(startIdx...endIdx)
        while let first = lines.first, first.trimmingCharacters(in: .whitespaces).isEmpty, startIdx < lines.count {
            if startIdx > 0 && lines[startIdx - 1].trimmingCharacters(in: .whitespaces).isEmpty {
                lines.remove(at: startIdx)
            } else {
                break
            }
        }

        let content = lines.joined(separator: "\n")
        guard let data = content.data(using: .utf8) else { return }
        try data.write(to: source.url, options: .atomic)
        load()
    }

    func updateFunction(oldName: String, newName: String, newBody: String, in source: ShellConfigSource) throws {
        guard !source.isReadOnly else {
            throw ShellConfigPatchError.readOnly(url: source.url)
        }

        let headerPattern = "function \(oldName)()"
        var lines = source.rawLines
        guard let startIdx = lines.firstIndex(where: {
            $0.trimmingCharacters(in: .whitespaces).hasPrefix(headerPattern)
        }) else {
            throw ShellConfigPatchError.keyNotFound(key: oldName, url: source.url)
        }

        var braceCount = 0
        var endIdx = startIdx
        for i in startIdx..<lines.count {
            let line = lines[i]
            braceCount += line.filter { $0 == "{" }.count
            braceCount -= line.filter { $0 == "}" }.count
            if braceCount == 0 {
                endIdx = i
                break
            }
        }

        var replacement: [String] = []
        replacement.append("function \(newName)() {")
        for bodyLine in newBody.components(separatedBy: "\n") {
            replacement.append("  \(bodyLine)")
        }
        replacement.append("}")

        lines.replaceSubrange(startIdx...endIdx, with: replacement)
        let content = lines.joined(separator: "\n")
        guard let data = content.data(using: .utf8) else { return }
        try data.write(to: source.url, options: .atomic)
        load()
    }

    // MARK: - Helpers

    private func abbreviatePath(_ url: URL) -> String {
        let home = homeDir.path
        let path = url.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}
