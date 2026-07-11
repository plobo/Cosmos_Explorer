import CoreData

struct CoreDataFavoritesRepository: FavoritesStoring {
    private let persistence: PersistenceController

    init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    func favorites() async throws -> [FavoriteRecord] {
        let context = persistence.newBackgroundContext()
        return try await context.perform {
            let request = NSFetchRequest<FavoriteItemMO>(entityName: "FavoriteItem")
            request.sortDescriptors = [NSSortDescriptor(key: "dateAdded", ascending: false)]
            return try context.fetch(request).map(\.asRecord)
        }
    }

    func isFavorite(id: String) async -> Bool {
        let context = persistence.newBackgroundContext()
        return (try? await context.perform {
            let request = NSFetchRequest<FavoriteItemMO>(entityName: "FavoriteItem")
            request.predicate = NSPredicate(format: "id == %@", id)
            request.fetchLimit = 1
            return try context.count(for: request) > 0
        }) ?? false
    }

    func add(_ record: FavoriteRecord) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            let item = FavoriteItemMO(context: context)
            item.id = record.id
            item.title = record.title
            item.subtitle = record.subtitle
            item.imageURLString = record.imageURL?.absoluteString
            item.category = record.category
            item.kind = record.kind.rawValue
            item.dateAdded = record.dateAdded
            try context.save()
        }
    }

    func remove(id: String) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            let request = NSFetchRequest<FavoriteItemMO>(entityName: "FavoriteItem")
            request.predicate = NSPredicate(format: "id == %@", id)
            for item in try context.fetch(request) {
                context.delete(item)
            }
            try context.save()
        }
    }
}
