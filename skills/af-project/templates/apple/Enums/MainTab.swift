import SwiftUI

/// The tabs of the home page.
enum MainTab: CaseIterable, Identifiable {
    case home
    case settings

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "Home"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .settings: "gearshape"
        }
    }

    var shortcut: KeyEquivalent {
        switch self {
        case .home: "1"
        case .settings: "2"
        }
    }
}
