import Foundation

struct ProjectVariable: Identifiable, Codable, Equatable {
    let id: UUID
    var key: String
    var value: String

    init(id: UUID = UUID(), key: String, value: String) {
        self.id = id
        self.key = key
        self.value = value
    }
}

struct CollectionSection: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var variables: [ProjectVariable]

    init(id: UUID = UUID(), name: String, variables: [ProjectVariable] = []) {
        self.id = id
        self.name = name
        self.variables = variables
    }
}

struct ProjectEnvCollection: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var sections: [CollectionSection]
    var createdAt: Date

    init(id: UUID = UUID(), name: String, sections: [CollectionSection] = [], createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.sections = sections
        self.createdAt = createdAt
    }
}
