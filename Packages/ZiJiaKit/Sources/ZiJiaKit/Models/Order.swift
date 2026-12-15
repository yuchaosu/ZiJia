import Foundation

/// 点菜单状态流转：
/// pending ─接单→ accepted ─开做→ cooking ─完成→ done
///    │ 拒绝 → rejected        任何未完成状态都可由下单人取消 → cancelled
public enum OrderStatus: String, Codable, CaseIterable, Sendable {
    case pending, accepted, cooking, done, rejected, cancelled

    public var isOpen: Bool { [.pending, .accepted, .cooking].contains(self) }

    /// 主厨能把订单推进到的下一些状态
    public var chefTransitions: [OrderStatus] {
        switch self {
        case .pending: [.accepted, .rejected]
        case .accepted: [.cooking, .rejected]
        case .cooking: [.done]
        case .done, .rejected, .cancelled: []
        }
    }

    public func canTransition(to next: OrderStatus, byRequester: Bool) -> Bool {
        if next == .cancelled { return byRequester && isOpen }
        return chefTransitions.contains(next)
    }
}

/// 一张点菜单：A（requester）想吃某道菜，发给主厨 B（assignee）
public struct Order: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var recipeID: UUID
    /// 下单时的菜名快照，菜谱删了订单也看得懂
    public var recipeName: String
    public var requesterID: UUID
    public var assigneeID: UUID
    public var note: String
    /// 想什么时候吃，nil = 尽快
    public var wantedAt: Date?
    public var status: OrderStatus
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), recipeID: UUID, recipeName: String, requesterID: UUID, assigneeID: UUID,
                note: String = "", wantedAt: Date? = nil, status: OrderStatus = .pending,
                createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id
        self.recipeID = recipeID
        self.recipeName = recipeName
        self.requesterID = requesterID
        self.assigneeID = assigneeID
        self.note = note
        self.wantedAt = wantedAt
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct OrderInput: Codable, Sendable {
    public var recipeID: UUID
    /// 发给谁；nil = 服务端挑第一个主厨
    public var assigneeID: UUID?
    public var note: String
    public var wantedAt: Date?

    public init(recipeID: UUID, assigneeID: UUID? = nil, note: String = "", wantedAt: Date? = nil) {
        self.recipeID = recipeID
        self.assigneeID = assigneeID
        self.note = note
        self.wantedAt = wantedAt
    }
}

public struct OrderStatusUpdate: Codable, Sendable {
    public var status: OrderStatus
    public init(status: OrderStatus) { self.status = status }
}
