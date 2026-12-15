import XCTest
@testable import ZiJiaKit

final class ZiJiaKitTests: XCTestCase {
    func testRecipeRoundTripKeepsMilliseconds() throws {
        let t = Date(timeIntervalSince1970: 1_765_000_000.123)
        let r = Recipe(name: "番茄炒蛋", ingredients: [RecipeIngredient(name: "鸡蛋", amount: 2, unit: "个", unitGrams: 50)],
                       updatedAt: t)
        let back = try ZiJiaJSON.decoder.decode(Recipe.self, from: ZiJiaJSON.encoder.encode(r))
        XCTAssertEqual(back.name, "番茄炒蛋")
        XCTAssertEqual(back.updatedAt.timeIntervalSince1970, t.timeIntervalSince1970, accuracy: 0.001)
    }

    func testOrderTransitions() {
        XCTAssertTrue(OrderStatus.pending.canTransition(to: .accepted, byRequester: false))
        XCTAssertFalse(OrderStatus.pending.canTransition(to: .done, byRequester: false))
        XCTAssertTrue(OrderStatus.cooking.canTransition(to: .cancelled, byRequester: true))
        XCTAssertFalse(OrderStatus.done.canTransition(to: .cancelled, byRequester: true))
        XCTAssertFalse(OrderStatus.pending.canTransition(to: .cancelled, byRequester: false))
    }

    func testExpenseDecimalSurvivesJSON() throws {
        let e = Expense(amount: Decimal(string: "12.30")!, category: .groceries, payerID: UUID())
        let back = try ZiJiaJSON.decoder.decode(Expense.self, from: ZiJiaJSON.encoder.encode(e))
        XCTAssertEqual(back.amount, Decimal(string: "12.3"))
    }
}
