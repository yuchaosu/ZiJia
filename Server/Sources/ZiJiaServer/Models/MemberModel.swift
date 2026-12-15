import Crypto
import Fluent
import ZiJiaKit
import Vapor

final class MemberModel: Model, Authenticatable, @unchecked Sendable {
    static let schema = "members"

    @ID(key: .id) var id: UUID?
    @Field(key: "name") var name: String
    @Field(key: "roles") var roles: [String]
    /// 只存令牌的 SHA-256，数据库泄露也拿不到原令牌
    @Field(key: "token_hash") var tokenHash: String
    @Timestamp(key: "created_at", on: .create) var createdAt: Date?

    init() {}

    init(name: String, roles: Set<MemberRole>, token: String) {
        self.name = name
        self.roles = roles.map(\.rawValue).sorted()
        self.tokenHash = Self.hash(token)
    }

    static func hash(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    var dto: Member {
        Member(id: id!, name: name, roles: Set(roles.compactMap(MemberRole.init(rawValue:))))
    }
    var isChef: Bool { roles.contains(MemberRole.chef.rawValue) }
}

struct TokenAuthenticator: AsyncBearerAuthenticator {
    func authenticate(bearer: BearerAuthorization, for request: Request) async throws {
        if let m = try await MemberModel.query(on: request.db)
            .filter(\.$tokenHash == MemberModel.hash(bearer.token)).first() {
            request.auth.login(m)
        }
    }
}

extension Request {
    var member: MemberModel { get throws { try auth.require(MemberModel.self) } }
}
