import Foundation

// MARK: - ImportStatus

enum ImportStatus: String, Equatable {
    /// Key does not exist in the target — safe to add.
    case new
    /// Key exists in target with a different value — requires user decision.
    case conflict
    /// Key exists in target with the identical value — no write needed.
    case identical
}

// MARK: - ImportEntry

struct ImportEntry: Identifiable {
    let id: UUID
    let key: String
    let incomingValue: String
    let currentValue: String?
    let status: ImportStatus
    var isAccepted: Bool

    init(
        id: UUID = UUID(),
        key: String,
        incomingValue: String,
        currentValue: String?,
        status: ImportStatus
    ) {
        self.id = id
        self.key = key
        self.incomingValue = incomingValue
        self.currentValue = currentValue
        self.status = status
        // Default acceptance:
        // - .new       → accepted (safe to add)
        // - .conflict  → rejected (user must explicitly accept)
        // - .identical → rejected (no write needed)
        self.isAccepted = status == .new
    }
}
