import Foundation
import SwiftData

/// Template SwiftData model illustrating multi-profile isolation and clean schema design
@Model
public final class BaseModel {
    /// Multi-profile data isolation partition key
    public var profileId: UUID
    public var id: UUID
    public var name: String
    public var amount: Double
    public var createdAt: Date
    public var statusRaw: String

    public init(
        profileId: UUID,
        id: UUID = UUID(),
        name: String,
        amount: Double = 0.0,
        createdAt: Date = Date(),
        statusRaw: String = "active"
    ) {
        self.profileId = profileId
        self.id = id
        self.name = name
        self.amount = amount
        self.createdAt = createdAt
        self.statusRaw = statusRaw
    }
}
