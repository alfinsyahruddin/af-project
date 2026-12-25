/// The part of an error response that is shown to the user.
/// `nonisolated` because `Error` types such as `AppNetworkError` are.
nonisolated struct ErrorBody: Decodable {
    let message: String?
}
