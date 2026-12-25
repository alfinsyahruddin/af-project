import Foundation

struct ToastData: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let type: ToastType
}
