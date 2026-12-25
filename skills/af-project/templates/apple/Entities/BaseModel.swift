import Foundation
import SwiftData

/// Template SwiftData model illustrating clean schema design
@Model
final class BaseModel {
    var id: UUID
    var name: String
    var amount: Double
    var createdAt: Date
    var statusRaw: String

    init(
        id: UUID = UUID(),
        name: String,
        amount: Double = 0.0,
        createdAt: Date = Date(),
        statusRaw: String = "active"
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.createdAt = createdAt
        self.statusRaw = statusRaw
    }
}
