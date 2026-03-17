import Foundation

/// Parses and serializes the `.env` file format (dotenv standard).
///
/// Import accepts: KEY=VALUE, KEY="VALUE", KEY='VALUE', export KEY=VALUE, comments, blank lines.
/// Export produces: KEY=VALUE or KEY="VALUE" (no `export` prefix), with a 3-line header block.
///
/// See `contracts/dotenv-export-format.md` for the full format specification.
struct DotEnvParser {

    // MARK: - Parse

    static func parse(content: String, sourceFile: URL) -> (variables: [EnvironmentVariable], rawLines: [RawLine]) {
        var variables: [EnvironmentVariable] = []
        var rawLines: [RawLine] = []

        let lines = content.components(separatedBy: "\n")

        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty || trimmed.hasPrefix("#") {
                rawLines.append(RawLine(content: line, lineNumber: index))
                continue
            }

            // Strip optional `export ` prefix
            let effective = trimmed.hasPrefix("export ") ? String(trimmed.dropFirst(7)).trimmingCharacters(in: .whitespaces) : trimmed

            if let variable = parseEntry(line: effective, lineNumber: index, sourceFile: sourceFile) {
                variables.append(variable)
            } else {
                rawLines.append(RawLine(content: line, lineNumber: index))
            }
        }

        return (variables, rawLines)
    }

    private static func parseEntry(line: String, lineNumber: Int, sourceFile: URL) -> EnvironmentVariable? {
        let pattern = #"^([A-Za-z_][A-Za-z0-9_]*)=(.*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }
        let keyRange = Range(match.range(at: 1), in: line)!
        let valueRange = Range(match.range(at: 2), in: line)!
        let key = String(line[keyRange])
        let rawValue = String(line[valueRange])
        let value = unquote(rawValue)
        return EnvironmentVariable(key: key, value: value, scope: .project, sourceFile: sourceFile)
    }

    // MARK: - Serialize (Export)

    static func serialize(
        variables: [EnvironmentVariable],
        source: String
    ) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let timestamp = formatter.string(from: Date())

        var lines: [String] = [
            "# Exported by EnvManager",
            "# Date: \(timestamp)",
            "# Source: \(source)",
            ""
        ]

        for v in variables {
            lines.append("\(v.key)=\(quoteValue(v.value))")
        }

        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Quoting helpers

    /// Quotes a value for dotenv export format (no `export` prefix, no single-quotes).
    static func quoteValue(_ value: String) -> String {
        if value.isEmpty { return "" }
        let needsQuoting = value.contains(" ") || value.contains("\t") ||
                           value.contains("#") || value.contains("$") ||
                           value.contains("\"") || value.contains("\\")
        if needsQuoting {
            let escaped = value.replacingOccurrences(of: "\\", with: "\\\\")
                               .replacingOccurrences(of: "\"", with: "\\\"")
            return "\"\(escaped)\""
        }
        return value
    }

    // MARK: - Unquoting helpers

    static func unquote(_ value: String) -> String {
        if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 {
            let inner = String(value.dropFirst().dropLast())
            return inner
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        if value.hasPrefix("'") && value.hasSuffix("'") && value.count >= 2 {
            return String(value.dropFirst().dropLast())
        }
        return value
    }
}
