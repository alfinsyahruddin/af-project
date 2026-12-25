import SwiftUI

/// Navigation stack and title bar of a tab.
struct HomeTab: View {
    let tab: MainTab
    let isSelected: Bool
    @Binding var path: [HomeRoute]

    var body: some View {
        NavigationStack(path: $path) {
            // Replace with the page of each tab.
            ContentUnavailableView(tab.title, systemImage: tab.systemImage)
                .environment(\.receivesAppCommands, isSelected && path.isEmpty)
                .navigationTitle(tab.title)
                .navigationDestination(for: HomeRoute.self) { route in
                    HomeDestination(route: route)
                }
        }
    }
}
