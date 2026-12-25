import SwiftUI

extension View {
    /// Add to the root and to every sheet that can show an error.
    func toastHost() -> some View {
        modifier(ToastHost())
    }
}
