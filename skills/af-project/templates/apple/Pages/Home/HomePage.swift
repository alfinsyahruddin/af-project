import SwiftUI

/// Tabs on iPhone and iPad, a sidebar on Mac.
struct HomePage: View {
    private let commands = AppCommandCenter.shared

    @State private var selection = MainTab.home
    /// The pages pushed on each tab.
    @State private var paths: [MainTab: [HomeRoute]] = [:]

    var body: some View {
        navigation
            .onChange(of: commands.request) { _, request in
                if let request { perform(request.command) }
            }
    }

    #if os(macOS)
    /// Only the selected page exists, so a page restores what it shows from saved data.
    private var navigation: some View {
        NavigationSplitView {
            List(selection: Binding<MainTab?>(
                get: { selection },
                set: { if let tab = $0 { selection = tab } }
            )) {
                ForEach(MainTab.allCases) { tab in
                    Label(tab.title, systemImage: tab.systemImage)
                        .tag(tab)
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            tabContent(selection)
                .id(selection)
        }
    }
    #else
    private var navigation: some View {
        TabView(selection: $selection) {
            ForEach(MainTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.systemImage, value: tab) {
                    tabContent(tab)
                }
            }
        }
    }
    #endif

    private func tabContent(_ tab: MainTab) -> some View {
        HomeTab(
            tab: tab,
            isSelected: selection == tab,
            path: Binding(get: { paths[tab] ?? [] }, set: { paths[tab] = $0 })
        )
    }

    private func perform(_ command: AppCommand) {
        switch command {
        case .showTab(let tab):
            paths[selection] = []
            selection = tab
        case .showAccount:
            paths[selection] = [.account]
        case .refresh:
            break // Handled by the page on screen
        }
    }
}
