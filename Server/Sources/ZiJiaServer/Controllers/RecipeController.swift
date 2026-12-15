import Fluent
import ZiJiaKit
import Vapor

struct RecipeController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let r = routes.grouped(.constant(ZiJiaAPI.Path.recipes))
        r.get(use: list)
        r.get(.constant(ZiJiaAPI.Path.recipeChanges), use: changes)
        r.post(use: create)
        r.put(":id", use: update)
        r.delete(":id", use: delete)
    }

    func list(req: Request) async throws -> [Recipe] {
        try await RecipeModel.query(on: req.db).filter(\.$deleted == false).sort(\.$name).all().map(\.dto)
    }

    /// 紫律增量同步：返回 since 之后改动过的菜谱（含已删除的墓碑）。
    /// 用 >= 比较：同一毫秒内的改动宁可重复发，也不能漏；客户端按 id 覆盖即可
    func changes(req: Request) async throws -> RecipeChanges {
        var q = RecipeModel.query(on: req.db)
        if let since = req.query[Double.self, at: "since"] {
            q = q.filter(\.$updatedAt >= Date(timeIntervalSince1970: since))
        }
        let rows = try await q.sort(\.$updatedAt).all()
        let cursor = rows.last?.updatedAt ?? req.query[Double.self, at: "since"].map(Date.init(timeIntervalSince1970:)) ?? .distantPast
        return RecipeChanges(recipes: rows.map(\.dto), cursor: cursor)
    }

    func create(req: Request) async throws -> Recipe {
        let input = try req.content.decode(RecipeInput.self)
        let m = RecipeModel(input, authorID: try req.member.id)
        try await m.save(on: req.db)
        return m.dto
    }

    func update(req: Request) async throws -> Recipe {
        let m = try await find(req)
        m.apply(try req.content.decode(RecipeInput.self))
        try await m.save(on: req.db)
        return m.dto
    }

    /// 软删除：留墓碑给同步端
    func delete(req: Request) async throws -> HTTPStatus {
        let m = try await find(req)
        m.deleted = true
        m.updatedAt = .now
        try await m.save(on: req.db)
        return .noContent
    }

    private func find(_ req: Request) async throws -> RecipeModel {
        guard let id = req.parameters.get("id", as: UUID.self),
              let m = try await RecipeModel.find(id, on: req.db), !m.deleted
        else { throw Abort(.notFound) }
        return m
    }
}
