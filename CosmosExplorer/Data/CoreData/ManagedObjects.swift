import CoreData

/// Managed objects never cross the Data-layer boundary; repositories map
/// them to the Sendable records defined in Domain/Entities/Records.swift.

@objc(FavoriteItemMO)
final class FavoriteItemMO: NSManagedObject {
    @NSManaged var id: String
    @NSManaged var title: String
    @NSManaged var subtitle: String?
    @NSManaged var imageURLString: String?
    @NSManaged var category: String
    @NSManaged var kind: String
    @NSManaged var dateAdded: Date
}

@objc(InteractionEventMO)
final class InteractionEventMO: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var kind: String
    @NSManaged var subject: String
    @NSManaged var category: String
    @NSManaged var timestamp: Date
}

@objc(RecentlyViewedItemMO)
final class RecentlyViewedItemMO: NSManagedObject {
    @NSManaged var id: String
    @NSManaged var title: String
    @NSManaged var imageURLString: String?
    @NSManaged var timestamp: Date
}

extension FavoriteItemMO {
    var asRecord: FavoriteRecord {
        FavoriteRecord(
            id: id,
            title: title,
            subtitle: subtitle,
            imageURL: imageURLString.flatMap(URL.init(string:)),
            category: category,
            kind: FavoriteKind(rawValue: kind) ?? .image,
            dateAdded: dateAdded
        )
    }
}

extension InteractionEventMO {
    var asRecord: InteractionRecord {
        InteractionRecord(
            id: id,
            kind: InteractionRecord.Kind(rawValue: kind) ?? .view,
            subject: subject,
            category: category,
            timestamp: timestamp
        )
    }
}

extension RecentlyViewedItemMO {
    var asRecord: RecentItemRecord {
        RecentItemRecord(
            id: id,
            title: title,
            imageURL: imageURLString.flatMap(URL.init(string:)),
            timestamp: timestamp
        )
    }
}
