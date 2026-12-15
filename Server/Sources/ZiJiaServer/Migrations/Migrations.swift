import Fluent

struct CreateMembers: AsyncMigration {
    func prepare(on db: Database) async throws {
        try await db.schema("members")
            .id()
            .field("name", .string, .required)
            .field("roles", .array(of: .string), .required)
            .field("token_hash", .string, .required)
            .field("created_at", .datetime)
            .unique(on: "token_hash")
            .create()
    }
    func revert(on db: Database) async throws { try await db.schema("members").delete() }
}

struct CreateRecipes: AsyncMigration {
    func prepare(on db: Database) async throws {
        try await db.schema("recipes")
            .id()
            .field("name", .string, .required)
            .field("summary", .string, .required)
            .field("ingredients", .json, .required)
            .field("steps", .array(of: .string), .required)
            .field("tags", .array(of: .string), .required)
            .field("servings", .double, .required)
            .field("on_menu", .bool, .required)
            .field("author_id", .uuid)
            .field("created_at", .datetime, .required)
            .field("updated_at", .datetime, .required)
            .field("deleted", .bool, .required)
            .create()
    }
    func revert(on db: Database) async throws { try await db.schema("recipes").delete() }
}

struct CreateOrders: AsyncMigration {
    func prepare(on db: Database) async throws {
        try await db.schema("orders")
            .id()
            .field("recipe_id", .uuid, .required)
            .field("recipe_name", .string, .required)
            .field("requester_id", .uuid, .required)
            .field("assignee_id", .uuid, .required)
            .field("note", .string, .required)
            .field("wanted_at", .datetime)
            .field("status", .string, .required)
            .field("created_at", .datetime, .required)
            .field("updated_at", .datetime, .required)
            .create()
    }
    func revert(on db: Database) async throws { try await db.schema("orders").delete() }
}

struct CreateExpenses: AsyncMigration {
    func prepare(on db: Database) async throws {
        try await db.schema("expenses")
            .id()
            .field("amount", .string, .required)
            .field("currency", .string, .required)
            .field("category", .string, .required)
            .field("note", .string, .required)
            .field("payer_id", .uuid, .required)
            .field("spent_at", .datetime, .required)
            .field("order_id", .uuid)
            .field("created_at", .datetime, .required)
            .field("updated_at", .datetime, .required)
            .create()
    }
    func revert(on db: Database) async throws { try await db.schema("expenses").delete() }
}
