import Foundation

// MARK: - Scope

enum Scope: String, Codable, Equatable {
    case global
    case project
}

// MARK: - EnvironmentVariable

struct EnvironmentVariable: Identifiable, Equatable {
    let id: UUID
    var key: String
    var value: String
    var scope: Scope
    var isMasked: Bool
    var sourceFile: URL
    var comment: String?

    init(
        id: UUID = UUID(),
        key: String,
        value: String,
        scope: Scope,
        isMasked: Bool = false,
        sourceFile: URL,
        comment: String? = nil
    ) {
        self.id = id
        self.key = key
        self.value = value
        self.scope = scope
        self.isMasked = isMasked
        self.sourceFile = sourceFile
        self.comment = comment
    }

    // MARK: - Validation

    enum ValidationError: LocalizedError {
        case emptyKey
        case invalidKeyCharacters(String)
        case emptyValue

        var errorDescription: String? {
            let loc = LocalizationManager.shared
            switch self {
            case .emptyKey:
                return loc["validation.emptyKey"]
            case .invalidKeyCharacters(let key):
                return loc.format("validation.invalidKey", key)
            case .emptyValue:
                return loc["common.empty"]
            }
        }
    }

    static func validate(key: String) throws {
        guard !key.isEmpty else { throw ValidationError.emptyKey }
        let pattern = "^[A-Za-z_][A-Za-z0-9_]*$"
        let regex = try! NSRegularExpression(pattern: pattern)
        let range = NSRange(key.startIndex..., in: key)
        guard regex.firstMatch(in: key, range: range) != nil else {
            throw ValidationError.invalidKeyCharacters(key)
        }
    }

    var isValid: Bool {
        (try? Self.validate(key: key)) != nil
    }

    var validationMessage: String? {
        do {
            try Self.validate(key: key)
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

// MARK: - RawLine

struct RawLine: Equatable {
    let content: String
    let lineNumber: Int
    let isComment: Bool

    init(content: String, lineNumber: Int) {
        self.content = content
        self.lineNumber = lineNumber
        self.isComment = content.trimmingCharacters(in: .whitespaces).hasPrefix("#")
    }
}
