import Foundation

public enum ExpenseCategory: String, Codable, CaseIterable, Sendable {
    case groceries, dining, household, transport, entertainment, health, other

    public var label: String {
        switch self {
        case .groceries: "买菜"
        case .dining: "外食"
        case .household: "日用"
        case .transport: "交通"
        case .entertainment: "娱乐"
        case .health: "医疗"
        case .other: "其他"
        }
    }
}

public struct Expense: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    /// 金额用 Decimal，避免浮点误差
    public var amount: Decimal
    /// ISO 4217，如 "CNY"、"USD"
    public var currency: String
    public var category: ExpenseCategory
    public var note: String
    public var payerID: UUID
    public var spentAt: Date
    /// 可选：这笔是为哪张点菜单买的菜
    public var orderID: UUID?
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), amount: Decimal, currency: String = "CNY", category: ExpenseCategory,
                note: String = "", payerID: UUID, spentAt: Date = .now, orderID: UUID? = nil,
                createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id
        self.amount = amount
        self.currency = currency
        self.category = category
        self.note = note
        self.payerID = payerID
        self.spentAt = spentAt
        self.orderID = orderID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct ExpenseInput: Codable, Sendable {
    public var amount: Decimal
    public var currency: String
    public var category: ExpenseCategory
    public var note: String
    public var spentAt: Date
    public var orderID: UUID?

    public init(amount: Decimal, currency: String = "CNY", category: ExpenseCategory, note: String = "",
                spentAt: Date = .now, orderID: UUID? = nil) {
        self.amount = amount
        self.currency = currency
        self.category = category
        self.note = note
        self.spentAt = spentAt
        self.orderID = orderID
    }
}
