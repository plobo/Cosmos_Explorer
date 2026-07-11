import SwiftUI

@main
struct CosmosExplorerApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootTabView(container: container)
                .preferredColorScheme(.dark)
                .tint(.indigo)
        }
    }
}
