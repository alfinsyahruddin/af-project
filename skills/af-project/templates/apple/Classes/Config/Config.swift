import Foundation

struct Config: ConfigProtocol {
    let baseURL: String

    /// Reads `BASE_URL` from Info.plist.
    init(bundle: Bundle = .main) {
        baseURL = bundle.object(forInfoDictionaryKey: "BASE_URL") as? String ?? ""
    }
}
