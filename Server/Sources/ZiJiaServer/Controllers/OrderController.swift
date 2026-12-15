import Fluent
import ZiJiaKit
import Vapor

/// 主从点菜：食客（requester）下单 → 主厨（assignee）接单 / 开做 / 完成
struct OrderController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let o = routes.grouped(.constant(ZiJiaAPI.Path.orders))
        o.get(use: list)
        o.post(use: create)
        o.patch(":id", use: updateStatus)
    }

    /// 我下的单 + 发给我的单，新的在前
    func list(req: Request) async throws -> [Order] {
        let me = try req.member.requireID()
        return try await OrderModel.query(on: req.db)
            .group(.or) { $0.filter(\.$requesterID == me).filter(\.$assigneeID == me) }
            .sort(\.$createdAt, .descending)
            .limit(200)
            .all().map(\.dto)
    }

    func create(req: Request) async throws -> Order {
        let me = try req.member.requireID()
        let input = try req.content.decode(OrderInput.self)
        guard let recipe = try await RecipeModel.find(input.recipeID, on: req.db), !recipe.deleted
        else { throw Abort(.notFound, reason: "菜谱不存在") }

        let chef: MemberModel?
        if let id = input.assigneeID {
            chef = try await MemberModel.find(id, on: req.db)
        } else {
            // 没指定就发给第一个主厨（优先不是自己的）
            let chefs = try await MemberModel.query(on: req.db).all().filter(\.isChef)
            chef = chefs.first { $0.id != me } ?? chefs.first
        }
        guard let chef, chef.isChef, let chefID = chef.id else { throw Abort(.badRequest, reason: "找不到主厨") }

        let m = OrderModel(recipe: recipe, requesterID: me, assigneeID: chefID, note: input.note, wantedAt: input.wantedAt)
        try await m.save(on: req.db)
        // TODO: 通知主厨（WebSocket / APNs）
        return m.dto
    }

    func updateStatus(req: Request) async throws -> Order {
        let me = try req.member.requireID()
        guard let id = req.parameters.get("id", as: UUID.self),
              let m = try await OrderModel.find(id, on: req.db) else { throw Abort(.notFound) }
        let next = try req.content.decode(OrderStatusUpdate.self).status
        let current = OrderStatus(rawValue: m.status) ?? .pending

        let isRequester = m.requesterID == me
        let isAssignee = m.assigneeID == me
        guard isRequester || isAssignee else { throw Abort(.forbidden) }
        // 取消只能下单人做；其余推进只能主厨做
        let allowed = next == .cancelled
            ? current.canTransition(to: next, byRequester: isRequester)
            : isAssignee && current.canTransition(to: next, byRequester: false)
        guard allowed else { throw Abort(.conflict, reason: "不能从 \(current.rawValue) 变成 \(next.rawValue)") }

        m.status = next.rawValue
        m.updatedAt = .now
        try await m.save(on: req.db)
        // TODO: 通知对方
        return m.dto
    }
}
