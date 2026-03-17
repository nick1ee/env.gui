import Foundation

struct ShellFunction: Identifiable, Equatable {
    let id: UUID
    var name: String
    var body: String

    init(id: UUID = UUID(), name: String, body: String) {
        self.id = id
        self.name = name
        self.body = body
    }

    // MARK: - Validation

    enum ValidationError: LocalizedError {
        case emptyName
        case invalidNameCharacters(String)
        case emptyBody

        var errorDescription: String? {
            let loc = LocalizationManager.shared
            switch self {
            case .emptyName:
                return loc["validation.emptyFunctionName"]
            case .invalidNameCharacters(let name):
                return loc.format("validation.invalidFunctionName", name)
            case .emptyBody:
                return loc["validation.emptyFunctionBody"]
            }
        }
    }

    static func validate(name: String) throws {
        guard !name.isEmpty else { throw ValidationError.emptyName }
        let pattern = "^[A-Za-z_][A-Za-z0-9_]*$"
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

    var bodyValidationMessage: String? {
        body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? ValidationError.emptyBody.errorDescription : nil
    }

    var isValid: Bool {
        nameValidationMessage == nil && bodyValidationMessage == nil
    }
}
