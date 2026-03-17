import Foundation

/// Handles `.env` file export and import with conflict detection.
///
/// See `contracts/dotenv-export-format.md` for format specification.
final class ExportImportService {

    // MARK: - Export

    /// Produces a `.env`-format string from the given variables.
    /// - Parameters:
    ///   - variables: The variables to export (in display order).
    ///   - sourceName: Descriptive source name for the header comment (e.g. "Global ENV (~/.env_gui_config)").
    func exportVariables(_ variables: [EnvironmentVariable], sourceName: String) -> String {
        DotEnvParser.serialize(variables: variables, source: sourceName)
    }

    // MARK: - Import: Conflict detection

    /// Compares incoming variables against the current target, producing categorized `ImportEntry` items.
    func buildImportPreview(incoming: [EnvironmentVariable], against target: [EnvironmentVariable]) -> [ImportEntry] {
        let targetIndex = Dictionary(uniqueKeysWithValues: target.map { ($0.key, $0) })
        return incoming.map { variable in
            if let existing = targetIndex[variable.key] {
                let status: ImportStatus = existing.value == variable.value ? .identical : .conflict
                return ImportEntry(
                    key: variable.key,
                    incomingValue: variable.value,
                    currentValue: existing.value,
                    status: status
                )
            } else {
                return ImportEntry(
                    key: variable.key,
                    incomingValue: variable.value,
                    currentValue: nil,
                    status: .new
                )
            }
        }
    }

    // MARK: - Import: Apply

    /// Applies accepted entries to the target variable array.
    /// - Entries with `isAccepted == false` are skipped.
    /// - `.identical` entries are never written (no-op even if accepted).
    /// - `.new` entries are appended.
    /// - `.conflict` entries that are accepted replace the existing value.
    func applyImport(_ entries: [ImportEntry], to variables: inout [EnvironmentVariable]) {
        for entry in entries where entry.isAccepted && entry.status != .identical {
            if let index = variables.firstIndex(where: { $0.key == entry.key }) {
                variables[index].value = entry.incomingValue
            } else {
                // .new entry — append with the source file from the first existing variable, or a placeholder
                let sourceFile = variables.first?.sourceFile ?? URL(fileURLWithPath: NSHomeDirectory() + "/.env_gui_config")
                let newVar = EnvironmentVariable(key: entry.key, value: entry.incomingValue, scope: .global, sourceFile: sourceFile)
                variables.append(newVar)
            }
        }
    }
}
