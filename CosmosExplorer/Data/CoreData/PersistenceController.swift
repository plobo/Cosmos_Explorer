import CoreData

/// Owns the Core Data stack. Thread-safety is delegated to
/// `NSManagedObjectContext.perform`; repositories only touch managed
/// objects inside those closures, hence `@unchecked Sendable`.
final class PersistenceController: @unchecked Sendable {
    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "CosmosModel")
        if inMemory {
            let description = NSPersistentStoreDescription()
            description.url = URL(filePath: "/dev/null")
            container.persistentStoreDescriptions = [description]
        }
        container.loadPersistentStores { _, error in
            if let error {
                // A missing store is unrecoverable for the app's features;
                // crash early in development rather than limp along.
                fatalError("Core Data store failed to load: \(error)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
    }

    func newBackgroundContext() -> NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        return context
    }
}
