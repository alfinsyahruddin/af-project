import Foundation
import os

/// `nonisolated`, so `@concurrent` code can log too. Messages are private: the system redacts them unless a debugger is attached.
nonisolated enum Logger {
    private static let app = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "app", category: "app")

    static func info(_ message: String) {
        app.info("\(message)")
    }

    static func warning(_ message: String) {
        app.warning("\(message)")
    }

    static func error(_ message: String) {
        app.error("\(message)")
    }
}
