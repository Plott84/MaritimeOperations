import SwiftUI
import SwiftData

@main
struct MaritimeOperationsApp: App {
    private let modelContainer: ModelContainer

    init() {
        LaunchEnvironment.applyResetIfRequested()
        modelContainer = LaunchEnvironment.makeModelContainer()
        #if DEBUG
        if LaunchEnvironment.usesDemoData {
            let context = ModelContext(modelContainer)
            do {
                try DemoDataSeeder.seed(context)
            } catch {
                fatalError("Could not seed demo data: \(error)")
            }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
