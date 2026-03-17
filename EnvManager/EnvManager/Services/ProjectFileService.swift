import Foundation
import Combine

/// Manages reading and writing a project `.env` file.
///
/// Unlike `GlobalConfigService`, this operates on an arbitrary user-selected file.
/// `~/.env_gui_config` is never touched by this service.
final class ProjectFileService: ObservableObject {

    @Published var currentFile: URL? = nil
    @Published var variables: [EnvironmentVariable] = []
    @Published var rawLines: [RawLine] = []
    @Published var permissionError: String? = nil

    /// `true` if there are non-comment, non-blank unparsed lines (likely malformed entries).
    var hasParseWarnings: Bool {
        rawLines.contains { !$0.isComment && !$0.content.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    // MARK: - Open

    func open(url: URL) throws {
        do {
            let content = try String(contentsOf: url, encoding: .utf8)
            let (parsed, raw) = DotEnvParser.parse(content: content, sourceFile: url)
            currentFile = url
            variables = parsed
            rawLines = raw
            permissionError = nil
        } catch let error as CocoaError where error.code == .fileReadNoPermission {
            permissionError = "Cannot read \(url.lastPathComponent): permission denied."
            throw error
        }
    }

    // MARK: - Save

    func save() throws {
        guard let url = currentFile else { return }
        let sourceName = url.lastPathComponent
        // Serialize only variables (project .env uses KEY=VALUE format).
        // Comments and blank lines are represented in rawLines but DotEnvParser.serialize
        // produces a header + variables block; rawLine preservation is an enhancement
        // that re-injects them at their original line positions.
        let content = serializePreservingRawLines(url: url, sourceName: sourceName)
        guard let data = content.data(using: .utf8) else { return }
        try data.write(to: url, options: .atomic)
    }

    // MARK: - Variable CRUD

    func addVariable(_ variable: EnvironmentVariable) {
        variables.append(variable)
    }

    func updateVariable(_ variable: EnvironmentVariable) {
        guard let index = variables.firstIndex(where: { $0.id == variable.id }) else { return }
        variables[index] = variable
    }

    func deleteVariable(id: UUID) {
        variables.removeAll { $0.id == id }
    }

    // MARK: - Serialize (preserving comment/blank raw lines)

    private func serializePreservingRawLines(url: URL, sourceName: String) -> String {
        // Re-merge variables and rawLines sorted by original line number.
        // Variables are placed after the last raw line or at their original positions.
        // Simple approach: output comments/blanks that came before first variable,
        // then variables, then any trailing comments.
        let commentLines = rawLines.filter { $0.isComment || $0.content.trimmingCharacters(in: .whitespaces).isEmpty }

        // If the file had a header block (first 3+ comment lines), preserve it.
        let headerRawLines = commentLines.filter { $0.lineNumber < 4 }
        let trailingRawLines = commentLines.filter { $0.lineNumber >= 4 }

        var lines: [String] = headerRawLines.map(\.content)
        if !headerRawLines.isEmpty { lines.append("") }

        for v in variables {
            lines.append("\(v.key)=\(DotEnvParser.quoteValue(v.value))")
        }

        for raw in trailingRawLines {
            lines.append(raw.content)
        }

        return lines.joined(separator: "\n") + "\n"
    }
}
