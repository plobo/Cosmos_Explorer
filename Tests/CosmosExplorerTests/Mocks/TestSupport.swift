import Foundation
import UIKit
@testable import CosmosExplorer

enum Fixtures {
    /// Minimal NASA Image Library search response with customizable ids.
    static func imageLibrarySearchJSON(ids: [String], titlePrefix: String = "Item",
                                       mediaType: String = "image") -> String {
        let items = ids.enumerated().map { index, id in
            """
            {
              "data": [{
                "nasa_id": "\(id)",
                "title": "\(titlePrefix) \(index)",
                "description": "Test asset",
                "media_type": "\(mediaType)",
                "date_created": "2024-01-0\(min(index + 1, 9))T00:00:00Z",
                "keywords": ["Mars"],
                "center": "JPL"
              }],
              "links": [{"href": "https://example.com/thumb-\(id).jpg", "rel": "preview"}]
            }
            """
        }.joined(separator: ",")
        return """
        {"collection": {"items": [\(items)], "metadata": {"total_hits": \(ids.count)}}}
        """
    }

    static func assetJSON(id: String) -> String {
        """
        {"collection": {"items": [
            {"href": "http://example.com/\(id)~large.jpg"},
            {"href": "http://example.com/\(id)~orig.jpg"},
            {"href": "http://example.com/\(id)~metadata.json"}
        ]}}
        """
    }

    static func videoAssetJSON(id: String) -> String {
        """
        {"collection": {"items": [
            {"href": "http://example.com/\(id)~orig.mp4"},
            {"href": "http://example.com/\(id)~medium.mp4"},
            {"href": "http://example.com/\(id)~preview.jpg"},
            {"href": "http://example.com/\(id)~captions.srt"}
        ]}}
        """
    }

    static func apodJSON(count: Int) -> String {
        let entries = (0..<count).map { index in
            """
            {
              "date": "2024-06-0\(min(index + 1, 9))",
              "title": "APOD \(index)",
              "explanation": "A test picture.",
              "media_type": "image",
              "url": "https://example.com/apod-\(index).jpg",
              "hdurl": "https://example.com/apod-\(index)-hd.jpg"
            }
            """
        }.joined(separator: ",")
        return "[\(entries)]"
    }

    /// 1×1 red PNG for image cache tests.
    static func pngData() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4))
        let image = renderer.image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
        return image.pngData()!
    }
}

/// Polls until `condition` is true or the timeout elapses.
@MainActor
func eventually(
    timeout: Duration = .seconds(5),
    pollInterval: Duration = .milliseconds(25),
    _ condition: @MainActor () -> Bool
) async -> Bool {
    let deadline = ContinuousClock.now + timeout
    while ContinuousClock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: pollInterval)
    }
    return condition()
}

/// In-memory interaction store for engine and predictor tests.
actor InMemoryInteractionStore: InteractionRecording {
    private var storedEvents: [InteractionRecord] = []
    private var recents: [RecentItemRecord] = []

    func record(_ event: InteractionRecord) async throws {
        storedEvents.append(event)
    }

    func events(since: Date?) async throws -> [InteractionRecord] {
        guard let since else { return storedEvents }
        return storedEvents.filter { $0.timestamp >= since }
    }

    func recordViewed(_ item: RecentItemRecord) async throws {
        recents.removeAll { $0.id == item.id }
        recents.insert(item, at: 0)
    }

    func recentlyViewed(limit: Int) async throws -> [RecentItemRecord] {
        Array(recents.prefix(limit))
    }
}
