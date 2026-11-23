import Foundation

public struct BaseResponse<T: Codable>: Codable, Sendable {
    public let code: Int
    public let message: String
    public let data: T?

    public init(code: Int = 200, message: String = "Success", data: T? = nil) {
        self.code = code
        self.message = message
        self.data = data
    }
}
