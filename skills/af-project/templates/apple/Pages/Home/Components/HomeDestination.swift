import SwiftUI

struct HomeDestination: View {
    let route: HomeRoute

    var body: some View {
        switch route {
        case .account:
            ContentUnavailableView("Account", systemImage: "person.crop.circle")
                .navigationTitle("Account")
        }
    }
}
