import Foundation

/// Sendable value types crossing the persistence boundary. NSManagedObjects
/// never leave the Data layer.

enum FavoriteKind: String, Sendable, Codable, CaseIterable {
    case image, video, mission, planet, rover
}

struct FavoriteRecord: Sendable, Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String?
    let imageURL: URL?
    let category: String
    let kind: FavoriteKind
    let dateAdded: Date
}

struct InteractionRecord: Sendable, Identifiable, Hashable {
    enum Kind: String, Sendable, Codable, CaseIterable {
        case search, view, favorite
    }

    let id: UUID
    let kind: Kind
    let subject: String
    let category: String
    let timestamp: Date

    init(id: UUID = UUID(), kind: Kind, subject: String, category: String,
         timestamp: Date = .now) {
        self.id = id
        self.kind = kind
        self.subject = subject
        self.category = category
        self.timestamp = timestamp
    }
}

struct RecentItemRecord: Sendable, Identifiable, Hashable {
    let id: String
    let title: String
    let imageURL: URL?
    let timestamp: Date
}
