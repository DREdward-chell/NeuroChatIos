import Foundation

public enum Role: String, Codable, Sendable {
    case user, assistant
}

public struct Message: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let role: Role
    public let text: String
    public init(id: UUID = UUID(), role: Role, text: String) {
        self.id = id
        self.role = role
        self.text = text
    }
}

public struct Conversation: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let preview: String
    public let updated: Date
    public init(id: UUID, title: String, preview: String, updated: Date) {
        self.id = id
        self.title = title
        self.preview = preview
        self.updated = updated
    }
}
