import Fluent
import ZiJiaKit
import Vapor

final class ExpenseModel: Model, @unchecked Sendable {
    static let schema = "expenses"

    @ID(key: .id) var id: UUID?
    /// Decimal 存成字符串，避免 SQLite 浮点误差
    @Field(key: "amount") var amount: String
    @Field(key: "currency") var currency: String
    @Field(key: "category") var category: String
    @Field(key: "note") var note: String
    @Field(key: "payer_id") var payerID: UUID
    @Field(key: "spent_at") var spentAt: Date
    @OptionalField(key: "order_id") var orderID: UUID?
    @Field(key: "created_at") var createdAt: Date
    @Field(key: "updated_at") var updatedAt: Date

    init() {}

    init(_ i: ExpenseInput, payerID: UUID) {
        self.amount = "\(i.amount)"
        self.currency = i.currency
        self.category = i.category.rawValue
        self.note = i.note
        self.payerID = payerID
        self.spentAt = i.spentAt
        self.orderID = i.orderID
        self.createdAt = .now
        self.updatedAt = .now
    }

    var dto: Expense {
        Expense(id: id!, amount: Decimal(string: amount) ?? 0, currency: currency,
                category: ExpenseCategory(rawValue: category) ?? .other, note: note, payerID: payerID,
                spentAt: spentAt, orderID: orderID, createdAt: createdAt, updatedAt: updatedAt)
    }
}
