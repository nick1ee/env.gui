import Foundation

/// Parses and serializes the canonical `~/.env_gui_config` format.
///
/// Format ownership: the app writes this file in full on every save.
/// Parser only needs to handle well-structured input that the app itself produced,
/// plus graceful handling of manual edits.
///
/// See `contracts/env-gui-config-format.md` for the full format specification.
struct ShellConfigParser {

    // MARK: - Parse

    struct ParseResult {
        var variables: [EnvironmentVariable]
        var aliases: [ShellAlias]
        var functions: [ShellFunction]
        var rawLines: [RawLine]
    }

    static func parse(content: String, sourceFile: URL) -> ParseResult {
        var variables: [EnvironmentVariable] = []
        var aliases: [ShellAlias] = []
        var functions: [ShellFunction] = []
        var rawLines: [RawLine] = []

        let lines = content.components(separatedBy: "\n")
        var lineIndex = 0

        while lineIndex < lines.count {
            let line = lines[lineIndex]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty || trimmed.hasPrefix("#") {
                // Header comments and blank lines — preserve as raw
                rawLines.append(RawLine(content: line, lineNumber: lineIndex))
                lineIndex += 1
                continue
            }

            if let variable = parseExport(line: trimmed, sourceFile: sourceFile) {
                variables.append(variable)
                lineIndex += 1
                continue
            }

            if let alias = parseAlias(line: trimmed) {
                aliases.append(alias)
                lineIndex += 1
                continue
            }

            if let (function, linesConsumed) = parseFunction(lines: lines, startIndex: lineIndex) {
                functions.append(function)
                lineIndex += linesConsumed
                continue
            }

            // Unrecognized line — preserve verbatim
            rawLines.append(RawLine(content: line, lineNumber: lineIndex))
            lineIndex += 1
        }

        return ParseResult(
            variables: variables,
            aliases: aliases,
            functions: functions,
            rawLines: rawLines
        )
    }

    // MARK: - Parse: export KEY=VALUE

    static func parseExport(line: String, sourceFile: URL) -> EnvironmentVariable? {
        let pattern = #"^export\s+([A-Za-z_][A-Za-z0-9_]*)=(.*)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }
        let keyRange = Range(match.range(at: 1), in: line)!
        let valueRange = Range(match.range(at: 2), in: line)!
        let key = String(line[keyRange])
        let rawValue = String(line[valueRange])
        let value = unquote(rawValue)
        return EnvironmentVariable(key: key, value: value, scope: .global, sourceFile: sourceFile)
    }

    // MARK: - Parse: alias name='command'

    static func parseAlias(line: String) -> ShellAlias? {
        // Matches: alias NAME='...' or alias NAME="..."
        let pattern = #"^alias\s+([A-Za-z0-9_-]+)=(.+)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }
        let nameRange = Range(match.range(at: 1), in: line)!
        let rawCommandRange = Range(match.range(at: 2), in: line)!
        let name = String(line[nameRange])
        let rawCommand = String(line[rawCommandRange])
        let command = unquoteAlias(rawCommand)
        return ShellAlias(name: name, command: command)
    }

    // MARK: - Parse: function NAME() { ... }

    static func parseFunction(lines: [String], startIndex: Int) -> (ShellFunction, Int)? {
        let line = lines[startIndex]
        let trimmed = line.trimmingCharacters(in: .whitespaces)

        let headerPattern = #"^function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(\)\s*\{"#
        guard let regex = try? NSRegularExpression(pattern: headerPattern),
              let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)) else {
            return nil
        }
        let nameRange = Range(match.range(at: 1), in: trimmed)!
        let name = String(trimmed[nameRange])

        var bodyLines: [String] = []
        var braceCount = trimmed.filter { $0 == "{" }.count - trimmed.filter { $0 == "}" }.count
        var currentIndex = startIndex + 1

        while currentIndex < lines.count && braceCount > 0 {
            let bodyLine = lines[currentIndex]
            let bodyTrimmed = bodyLine.trimmingCharacters(in: .whitespaces)
            braceCount += bodyTrimmed.filter { $0 == "{" }.count
            braceCount -= bodyTrimmed.filter { $0 == "}" }.count
            if braceCount > 0 {
                // Keep inner body lines (strip exactly 2-space indent if present)
                let stripped = bodyLine.hasPrefix("  ") ? String(bodyLine.dropFirst(2)) : bodyLine
                bodyLines.append(stripped)
            }
            currentIndex += 1
        }

        let body = bodyLines.joined(separator: "\n")
        let linesConsumed = currentIndex - startIndex
        return (ShellFunction(name: name, body: body), linesConsumed)
    }

    // MARK: - Serialize

    static func serialize(
        variables: [EnvironmentVariable],
        aliases: [ShellAlias],
        functions: [ShellFunction]
    ) -> String {
        var sections: [String] = []

        // Header
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let timestamp = formatter.string(from: Date())
        sections.append("""
        # EnvManager — managed configuration
        # Do not edit this file manually. Use the EnvManager app.
        # Generated: \(timestamp)
        """)

        // Environment variables section
        if !variables.isEmpty {
            var lines = ["", "# --- Environment Variables ---"]
            for v in variables {
                lines.append("export \(v.key)=\(quoteValue(v.value))")
            }
            sections.append(lines.joined(separator: "\n"))
        }

        // Aliases section
        if !aliases.isEmpty {
            var lines = ["", "# --- Aliases ---"]
            for a in aliases {
                lines.append("alias \(a.name)=\(quoteAliasCommand(a.command))")
            }
            sections.append(lines.joined(separator: "\n"))
        }

        // Functions section
        if !functions.isEmpty {
            var lines = ["", "# --- Functions ---"]
            for f in functions {
                lines.append("function \(f.name)() {")
                for bodyLine in f.body.components(separatedBy: "\n") {
                    lines.append("  \(bodyLine)")
                }
                lines.append("}")
            }
            sections.append(lines.joined(separator: "\n"))
        }

        return sections.joined(separator: "\n") + "\n"
    }

    // MARK: - Quoting helpers

    /// Quotes a value for use in `export KEY=VALUE` if it contains special characters.
    static func quoteValue(_ value: String) -> String {
        if value.isEmpty { return "" }
        let needsQuoting = value.contains(" ") || value.contains("$") ||
                           value.contains("\"") || value.contains("\\") ||
                           value.contains("\t") || value.contains("#")
        if needsQuoting {
            let escaped = value.replacingOccurrences(of: "\\", with: "\\\\")
                               .replacingOccurrences(of: "\"", with: "\\\"")
            return "\"\(escaped)\""
        }
        return value
    }

    /// Quotes an alias command using single quotes, escaping embedded single quotes with `'\''`.
    static func quoteAliasCommand(_ command: String) -> String {
        let escaped = command.replacingOccurrences(of: "'", with: "'\\''")
        return "'\(escaped)'"
    }

    // MARK: - Unquoting helpers

    /// Removes surrounding double or single quotes from a value.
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

    /// Recovers the logical command from a shell-quoted alias RHS.
    /// Handles the `'\''` idiom for embedded single quotes.
    static func unquoteAlias(_ raw: String) -> String {
        // The RHS may be a series of single-quoted segments and `'\''` escapes.
        // Example: 'echo '\''hello'\'' world'  →  echo 'hello' world
        if raw.hasPrefix("'") {
            // Collapse '...''\''...' sequences
            var result = raw
            result = result.replacingOccurrences(of: "'\\''", with: "'")
            // Strip outer single quotes
            if result.hasPrefix("'") && result.hasSuffix("'") && result.count >= 2 {
                result = String(result.dropFirst().dropLast())
            }
            return result
        }
        return unquote(raw)
    }
}
