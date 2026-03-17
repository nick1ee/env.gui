import Foundation
import Combine

/// Manages reading and writing the `~/.env_gui_config` file.
///
/// All mutations go through `save()` which re-serializes the entire file atomically.
/// This is the single owner of `~/.env_gui_config`.
final class GlobalConfigService: ObservableObject {

    @Published var variables: [EnvironmentVariable] = []
    @Published var aliases: [ShellAlias] = []
    @Published var functions: [ShellFunction] = []
    @Published var permissionError: String? = nil
    @Published var configFileMissing: Bool = false

    var configFileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".env_gui_config")
    }

    // MARK: - Load

    func load() throws {
        guard FileManager.default.fileExists(atPath: configFileURL.path) else {
            configFileMissing = true
            return
        }
        configFileMissing = false
        do {
            let content = try String(contentsOf: configFileURL, encoding: .utf8)
            let result = ShellConfigParser.parse(content: content, sourceFile: configFileURL)
            variables = result.variables
            aliases = result.aliases
            functions = result.functions
        } catch let error as CocoaError where error.code == .fileReadNoPermission {
            permissionError = "Cannot read ~/.env_gui_config: permission denied."
            throw error
        }
    }

    // MARK: - Save

    func save() throws {
        if !FileManager.default.fileExists(atPath: configFileURL.path) {
            configFileMissing = true
            return
        }
        let content = ShellConfigParser.serialize(
            variables: variables,
            aliases: aliases,
            functions: functions
        )
        guard let data = content.data(using: .utf8) else { return }
        do {
            try data.write(to: configFileURL, options: .atomic)
            permissionError = nil
        } catch let error as CocoaError where error.code == .fileWriteNoPermission {
            permissionError = "Cannot write ~/.env_gui_config: permission denied."
            throw error
        }
    }

    /// Recreates `~/.env_gui_config` from scratch with the canonical header.
    func recreateConfigFile() throws {
        try SetupService().performSetup(homeDir: FileManager.default.homeDirectoryForCurrentUser)
        configFileMissing = false
        try save()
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

    // MARK: - Alias CRUD

    func addAlias(_ alias: ShellAlias) {
        aliases.append(alias)
    }

    func updateAlias(_ alias: ShellAlias) {
        guard let index = aliases.firstIndex(where: { $0.id == alias.id }) else { return }
        aliases[index] = alias
    }

    func deleteAlias(id: UUID) {
        aliases.removeAll { $0.id == id }
    }

    // MARK: - Function CRUD

    func addFunction(_ function: ShellFunction) {
        functions.append(`function`)
    }

    func updateFunction(_ function: ShellFunction) {
        guard let index = functions.firstIndex(where: { $0.id == `function`.id }) else { return }
        functions[index] = `function`
    }

    func deleteFunction(id: UUID) {
        functions.removeAll { $0.id == id }
    }
}
