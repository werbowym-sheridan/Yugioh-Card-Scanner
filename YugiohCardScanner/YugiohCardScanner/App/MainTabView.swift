import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            ScannerView()
                .tabItem {
                    Label("Scanner", systemImage: "camera.viewfinder")
                }

            CollectionView()
                .tabItem {
                    Label("Collection", systemImage: "rectangle.stack")
                }
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: Card.self, inMemory: true)
}
