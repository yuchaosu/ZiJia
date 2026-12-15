@testable import ZiJiaServer
import ZiJiaKit
import XCTVapor

final class OrderFlowTests: XCTestCase {
    var app: Application!

    override func setUp() async throws {
        setenv("ZIJIA_ADMIN_TOKEN", "test-admin", 1)
        app = try await Application.make(.testing)
        try await configure(app)
    }

    override func tearDown() async throws {
        try await app.asyncShutdown()
        app = nil
    }

    private func makeMember(_ name: String, _ roles: Set<MemberRole>) async throws -> MemberCredential {
        var cred: MemberCredential?
        try await app.test(.POST, "api/v1/members", beforeRequest: { req async throws in
            req.headers.add(name: ZiJiaAPI.adminHeader, value: "test-admin")
            try req.content.encode(MemberInput(name: name, roles: roles))
        }, afterResponse: { res async throws in
            XCTAssertEqual(res.status, .ok)
            cred = try res.content.decode(MemberCredential.self)
        })
        return cred!
    }

    private func auth(_ token: String) -> HTTPHeaders { ["Authorization": "Bearer \(token)"] }

    func testDinerOrdersChefCooks() async throws {
        let chef = try await makeMember("B", [.chef])
        let diner = try await makeMember("A", [.diner])

        // 没令牌不能访问
        try await app.test(.GET, "api/v1/recipes") { res async throws in XCTAssertEqual(res.status, .unauthorized) }

        // 主厨建菜谱
        var recipe: Recipe!
        try await app.test(.POST, "api/v1/recipes", headers: auth(chef.token), beforeRequest: { req async throws in
            try req.content.encode(RecipeInput(name: "番茄炒蛋", ingredients: [RecipeIngredient(name: "鸡蛋", amount: 3, unit: "个")]))
        }, afterResponse: { res async throws in recipe = try res.content.decode(Recipe.self) })

        // 食客下单，自动发给主厨
        var order: Order!
        try await app.test(.POST, "api/v1/orders", headers: auth(diner.token), beforeRequest: { req async throws in
            try req.content.encode(OrderInput(recipeID: recipe.id, note: "少放糖"))
        }, afterResponse: { res async throws in order = try res.content.decode(Order.self) })
        XCTAssertEqual(order.assigneeID, chef.member.id)
        XCTAssertEqual(order.status, .pending)

        // 食客不能替主厨接单
        try await app.test(.PATCH, "api/v1/orders/\(order.id)", headers: auth(diner.token), beforeRequest: { req async throws in
            try req.content.encode(OrderStatusUpdate(status: .accepted))
        }, afterResponse: { res async throws in XCTAssertEqual(res.status, .conflict) })

        // 主厨接单 → 开做 → 完成
        for s in [OrderStatus.accepted, .cooking, .done] {
            try await app.test(.PATCH, "api/v1/orders/\(order.id)", headers: auth(chef.token), beforeRequest: { req async throws in
                try req.content.encode(OrderStatusUpdate(status: s))
            }, afterResponse: { res async throws in XCTAssertEqual(try res.content.decode(Order.self).status, s) })
        }

        // 主厨能在自己的订单列表里看到
        try await app.test(.GET, "api/v1/orders", headers: auth(chef.token)) { res async throws in
            XCTAssertEqual(try res.content.decode([Order].self).count, 1)
        }
    }

    func testRecipeChangesIncludesTombstones() async throws {
        let chef = try await makeMember("B", [.chef, .diner])
        var recipe: Recipe!
        try await app.test(.POST, "api/v1/recipes", headers: auth(chef.token), beforeRequest: { req async throws in
            try req.content.encode(RecipeInput(name: "红烧肉"))
        }, afterResponse: { res async throws in recipe = try res.content.decode(Recipe.self) })

        var cursor: Date!
        try await app.test(.GET, "api/v1/recipes/changes", headers: auth(chef.token)) { res async throws in
            let c = try res.content.decode(RecipeChanges.self)
            XCTAssertEqual(c.recipes.map(\.name), ["红烧肉"])
            cursor = c.cursor
        }

        try await app.test(.DELETE, "api/v1/recipes/\(recipe.id)", headers: auth(chef.token)) { res async throws in
            XCTAssertEqual(res.status, .noContent)
        }

        try await app.test(.GET, "api/v1/recipes/changes?since=\(cursor.timeIntervalSince1970)", headers: auth(chef.token)) { res async throws in
            let c = try res.content.decode(RecipeChanges.self)
            XCTAssertEqual(c.recipes.count, 1)
            XCTAssertTrue(c.recipes[0].deleted)
        }
        // 普通列表里看不到已删除的
        try await app.test(.GET, "api/v1/recipes", headers: auth(chef.token)) { res async throws in
            XCTAssertTrue(try res.content.decode([Recipe].self).isEmpty)
        }
    }
}
