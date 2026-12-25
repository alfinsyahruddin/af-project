import Foundation

/// One press of a menu item. The id lets the same command be seen again.
struct AppCommandRequest: Equatable {
    let id = UUID()
    let command: AppCommand
}
