import Foundation

/// Logs the method, address and status only. Headers, queries and bodies can hold
/// passwords and tokens, so they are never logged.
struct HttpLogger {
    func log(_ request: URLRequest, statusCode: Int) {
        let target = "\(request.httpMethod ?? "") \(request.url?.host() ?? "")\(request.url?.path() ?? "")"

        if (200...299).contains(statusCode) {
            Logger.info("\(target) -> \(statusCode)")
        } else {
            Logger.error("\(target) -> \(statusCode)")
        }
    }
}
