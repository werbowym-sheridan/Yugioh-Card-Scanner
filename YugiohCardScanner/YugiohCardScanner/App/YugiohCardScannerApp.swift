import SwiftUI
import SwiftData

@main
struct YugiohCardScannerApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: Card.self)
    }
}
