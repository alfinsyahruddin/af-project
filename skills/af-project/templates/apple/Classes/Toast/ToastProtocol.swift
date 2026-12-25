protocol ToastProtocol {
    func show(_ message: String, type: ToastType)
    func showError(_ error: Error)
}
