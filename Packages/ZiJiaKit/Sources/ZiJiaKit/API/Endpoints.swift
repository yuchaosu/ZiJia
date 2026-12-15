import Foundation

/// 所有接口路径集中在这里，服务端路由和客户端共用同一份定义
public enum ZiJiaAPI {
    public static let version = "v1"
    public static let root = ["api", version]

    public enum Path {
        public static let health = "health"
        public static let me = "me"
        public static let members = "members"
        public static let recipes = "recipes"
        /// GET recipes/changes?since=<unix 秒>  — 紫律增量同步用
        public static let recipeChanges = "changes"
        public static let orders = "orders"
        public static let expenses = "expenses"
    }

    /// 管理员创建成员时带的请求头（服务端环境变量 ZIJIA_ADMIN_TOKEN）
    public static let adminHeader = "X-ZiJia-Admin"
}

public struct MemberInput: Codable, Sendable {
    public var name: String
    public var roles: Set<MemberRole>
    public init(name: String, roles: Set<MemberRole>) {
        self.name = name
        self.roles = roles
    }
}
