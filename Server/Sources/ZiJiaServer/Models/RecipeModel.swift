import Fluent
import ZiJiaKit
import Vapor

final class RecipeModel: Model, @unchecked Sendable {
    static let schema = "recipes"

    @ID(key: .id) var id: UUID?
    @Field(key: "name") var name: String
    @Field(key: "summary") var summary: String
    /// 食材、步骤、标签存成 JSON 列
    @Field(key: "ingredients") var ingredients: [RecipeIngredient]
    @Field(key: "steps") var steps: [String]
    @Field(key: "tags") var tags: [String]
    @Field(key: "servings") var servings: Double
    @Field(key: "on_menu") var onMenu: Bool
    @OptionalField(key: "author_id") var authorID: UUID?
    @Field(key: "created_at") var createdAt: Date
    /// 每次修改都更新，增量同步按它筛选
    @Field(key: "updated_at") var updatedAt: Date
    @Field(key: "deleted") var deleted: Bool

    init() {}

    init(_ input: RecipeInput, authorID: UUID?) {
        self.createdAt = .now
        self.authorID = authorID
        self.deleted = false
        apply(input)
    }

    func apply(_ i: RecipeInput) {
        name = i.name
        summary = i.summary
        ingredients = i.ingredients
        steps = i.steps
        tags = i.tags
        servings = i.servings
        onMenu = i.onMenu
        updatedAt = .now
    }

    var dto: Recipe {
        Recipe(id: id!, name: name, summary: summary, ingredients: ingredients, steps: steps, tags: tags,
               servings: servings, onMenu: onMenu, authorID: authorID, createdAt: createdAt,
               updatedAt: updatedAt, deleted: deleted)
    }
}
