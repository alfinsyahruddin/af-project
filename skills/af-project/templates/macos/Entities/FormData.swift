import Foundation

nonisolated public struct FormData: Sendable {
    public var fields: [String: String]
    public var files: [String: Data]

    public init(fields: [String: String] = [:], files: [String: Data] = [:]) {
        self.fields = fields
        self.files = files
    }

    public func encode(boundary: String) -> Data {
        var body = Data()
        for (key, value) in fields {
            if let boundaryData = "--\(boundary)\r\n".data(using: .utf8),
               let disposition = "Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8),
               let valData = "\(value)\r\n".data(using: .utf8) {
                body.append(boundaryData)
                body.append(disposition)
                body.append(valData)
            }
        }
        for (key, data) in files {
            if let boundaryData = "--\(boundary)\r\n".data(using: .utf8),
               let disposition = "Content-Disposition: form-data; name=\"\(key)\"; filename=\"\(key)\"\r\n".data(using: .utf8),
               let contentType = "Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8),
               let newline = "\r\n".data(using: .utf8) {
                body.append(boundaryData)
                body.append(disposition)
                body.append(contentType)
                body.append(data)
                body.append(newline)
            }
        }
        if let closing = "--\(boundary)--\r\n".data(using: .utf8) {
            body.append(closing)
        }
        return body
    }
}
