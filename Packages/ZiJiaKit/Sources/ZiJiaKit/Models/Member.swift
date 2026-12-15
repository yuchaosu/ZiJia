import Foundation

/// 家庭成员角色：主厨（接单、维护菜单）/ 食客（看菜单、下单）
/// 一个人可以同时是两种角色，所以用集合
public enum MemberRole: String, Codable, CaseIterable, Sendable {
    case chef
    case diner
}

public struct Member: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var roles: Set<MemberRole>

    public init(id: UUID = UUID(), name: String, roles: Set<MemberRole>) {
        self.id = id
        self.name = name
        self.roles = roles
    }

    public var isChef: Bool { roles.contains(.chef) }
}

/// 创建成员时服务端返回一次 token，客户端存进钥匙串
public struct MemberCredential: Codable, Sendable {
    public var member: Member
    public var token: String

    public init(member: Member, token: String) {
        self.member = member
        self.token = token
    }
}
