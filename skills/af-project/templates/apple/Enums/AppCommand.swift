/// Menu bar commands, sent by `AppMenuCommands` and handled by the page on screen.
enum AppCommand: Equatable {
    case refresh
    case showTab(MainTab)
    case showAccount
}
