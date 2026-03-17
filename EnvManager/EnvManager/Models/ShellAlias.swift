import Foundation

struct ShellAlias: Identifiable, Equatable {
    let id: UUID
    var name: String
    var command: String

    init(id: UUID = UUID(), name: String, command: String) {
        self.id = id
        self.name = name
        self.command = command
    }

    // MARK: - Validation

    enum ValidationError: LocalizedError {
        case emptyName
        case invalidNameCharacters(String)
        case emptyCommand

        var errorDescription: String? {
            let loc = LocalizationManager.shared
            switch self {
            case .emptyName:
                return loc["validation.emptyAliasName"]
            case .invalidNameCharacters(let name):
                return loc.format("validation.invalidAliasName", name)
            case .emptyCommand:
                return loc["validation.emptyAliasCommand"]
            }
        }
    }

    static func validate(name: String) throws {
        guard !name.isEmpty else { throw ValidationError.emptyName }
        let pattern = "^[A-Za-z0-9_-]+$"
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(name.startIndex..., in: name)
        guard regex.firstMatch(in: name, range: range) != nil else {
            throw ValidationError.invalidNameCharacters(name)
        }
    }

    var nameValidationMessage: String? {
        do {
            try Self.validate(name: name)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    var commandValidationMessage: String? {
        command.isEmpty ? ValidationError.emptyCommand.errorDescription : nil
    }

    var isValid: Bool {
        nameValidationMessage == nil && commandValidationMessage == nil
    }
}
