import SwiftUI

/// A toast that hides itself after a while, or when tapped.
struct ToastOverlay: View {
    let data: ToastData

    private let toast = Toast.shared

    var body: some View {
        Button {
            toast.hide()
        } label: {
            Label(data.message, systemImage: data.type.systemImage)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .task {
            try? await Task.sleep(for: .seconds(2.4))
            if !Task.isCancelled { toast.hide() }
        }
    }
}
