import CoreData

struct CoreDataInteractionRepository: InteractionRecording {
    private let persistence: PersistenceController

    init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    func record(_ event: InteractionRecord) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            let mo = InteractionEventMO(context: context)
            mo.id = event.id
            mo.kind = event.kind.rawValue
            mo.subject = event.subject
            mo.category = event.category
            mo.timestamp = event.timestamp
            try context.save()
        }
    }

    func events(since: Date?) async throws -> [InteractionRecord] {
        let context = persistence.newBackgroundContext()
        return try await context.perform {
            let request = NSFetchRequest<InteractionEventMO>(entityName: "InteractionEvent")
            if let since {
                request.predicate = NSPredicate(format: "timestamp >= %@", since as NSDate)
            }
            request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
            return try context.fetch(request).map(\.asRecord)
        }
    }

    func recordViewed(_ item: RecentItemRecord) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            // Upsert by id so re-viewing bumps the timestamp.
            let request = NSFetchRequest<RecentlyViewedItemMO>(entityName: "RecentlyViewedItem")
            request.predicate = NSPredicate(format: "id == %@", item.id)
            request.fetchLimit = 1
            let mo = try context.fetch(request).first ?? RecentlyViewedItemMO(context: context)
            mo.id = item.id
            mo.title = item.title
            mo.imageURLString = item.imageURL?.absoluteString
            mo.timestamp = item.timestamp

            // Cap the recents list at 50.
            let all = NSFetchRequest<RecentlyViewedItemMO>(entityName: "RecentlyViewedItem")
            all.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
            let items = try context.fetch(all)
            for stale in items.dropFirst(50) {
                context.delete(stale)
            }
            try context.save()
        }
    }

    func recentlyViewed(limit: Int) async throws -> [RecentItemRecord] {
        let context = persistence.newBackgroundContext()
        return try await context.perform {
            let request = NSFetchRequest<RecentlyViewedItemMO>(entityName: "RecentlyViewedItem")
            request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
            request.fetchLimit = limit
            return try context.fetch(request).map(\.asRecord)
        }
    }
}
