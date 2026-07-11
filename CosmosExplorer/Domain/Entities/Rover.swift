import Foundation

enum RoverName: String, CaseIterable, Sendable, Codable, Identifiable {
    case curiosity, opportunity, spirit, perseverance

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }

    static func named(_ query: String) -> RoverName? {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return RoverName.allCases.first { $0.rawValue == normalized }
    }
}

struct RoverPhoto: Sendable, Identifiable, Hashable {
    let id: Int
    let imageURL: URL?
    let earthDate: String
    let sol: Int
    let camera: String
    let rover: String
}
