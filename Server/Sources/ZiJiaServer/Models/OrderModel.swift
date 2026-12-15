import Fluent
import ZiJiaKit
import Vapor

final class OrderModel: Model, @unchecked Sendable {
    static let schema = "orders"

    @ID(key: .id) var id: UUID?
    @Field(key: "recipe_id") var recipeID: UUID
    @Field(key: "recipe_name") var recipeName: String
    @Field(key: "requester_id") var requesterID: UUID
    @Field(key: "assignee_id") var assigneeID: UUID
    @Field(key: "note") var note: String
    @OptionalField(key: "wanted_at") var wantedAt: Date?
    @Field(key: "status") var status: String
    @Field(key: "created_at") var createdAt: Date
    @Field(key: "updated_at") var updatedAt: Date

    init() {}

    init(recipe: RecipeModel, requesterID: UUID, assigneeID: UUID, note: String, wantedAt: Date?) {
        self.recipeID = recipe.id!
        self.recipeName = recipe.name
        self.requesterID = requesterID
        self.assigneeID = assigneeID
        self.note = note
        self.wantedAt = wantedAt
        self.status = OrderStatus.pending.rawValue
        self.createdAt = .now
        self.updatedAt = .now
    }

    var dto: Order {
        Order(id: id!, recipeID: recipeID, recipeName: recipeName, requesterID: requesterID,
              assigneeID: assigneeID, note: note, wantedAt: wantedAt,
              status: OrderStatus(rawValue: status) ?? .pending, createdAt: createdAt, updatedAt: updatedAt)
    }
}
