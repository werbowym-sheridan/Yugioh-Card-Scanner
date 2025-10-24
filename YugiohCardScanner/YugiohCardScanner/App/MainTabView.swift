import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ScannerView(selectedTab: $selectedTab)
                .tabItem {
                    Label("Scanner", systemImage: "camera.viewfinder")
                }
                .tag(0)

            CollectionView()
                .tabItem {
                    Label("Collection", systemImage: "rectangle.stack")
                }
                .tag(1)
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: Card.self, inMemory: true)
}
