import SwiftUI

extension View {
    func onAppCommand(perform: @escaping (AppCommand) -> Void) -> some View {
        modifier(AppCommandHandler(perform: perform))
    }
}
