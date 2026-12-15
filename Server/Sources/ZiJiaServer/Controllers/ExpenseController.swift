import Fluent
import ZiJiaKit
import Vapor

/// 花销：家庭共享账本，所有成员都能看到全部记录
struct ExpenseController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let e = routes.grouped(.constant(ZiJiaAPI.Path.expenses))
        e.get(use: list)
        e.post(use: create)
        e.delete(":id", use: delete)
    }

    func list(req: Request) async throws -> [Expense] {
        try await ExpenseModel.query(on: req.db).sort(\.$spentAt, .descending).limit(500).all().map(\.dto)
    }

    func create(req: Request) async throws -> Expense {
        let input = try req.content.decode(ExpenseInput.self)
        guard input.amount > 0 else { throw Abort(.badRequest, reason: "金额要大于 0") }
        let m = ExpenseModel(input, payerID: try req.member.requireID())
        try await m.save(on: req.db)
        return m.dto
    }

    /// 只能删自己记的
    func delete(req: Request) async throws -> HTTPStatus {
        guard let id = req.parameters.get("id", as: UUID.self),
              let m = try await ExpenseModel.find(id, on: req.db) else { throw Abort(.notFound) }
        guard m.payerID == (try req.member.requireID()) else { throw Abort(.forbidden) }
        try await m.delete(on: req.db)
        return .noContent
    }
}
