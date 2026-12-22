import Foundation

nonisolated public protocol ConfigProtocol: Sendable {
    var baseURL: String { get }
}
