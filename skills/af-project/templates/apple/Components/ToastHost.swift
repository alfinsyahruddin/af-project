import SwiftUI

/// Draws the toast at the top of this view while it is the one in front.
struct ToastHost: ViewModifier {
    private let toast = Toast.shared

    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                ZStack {
                    if toast.hosts.last == id, let data = toast.current {
                        ToastOverlay(data: data)
                            .id(data.id)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.spring(duration: 0.4, bounce: 0.2), value: toast.current?.id)
            }
            .onAppear { toast.addHost(id) }
            .onDisappear { toast.removeHost(id) }
    }
}
