import Fluent
import ZiJiaKit
import Vapor

struct MemberController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        // 创建成员：需要管理员口令，返回一次性展示的令牌
        routes.post(.constant(ZiJiaAPI.Path.members), use: create)

        let authed = routes.grouped(TokenAuthenticator(), MemberModel.guardMiddleware())
        authed.get(.constant(ZiJiaAPI.Path.me)) { req in try req.member.dto }
        authed.get(.constant(ZiJiaAPI.Path.members)) { req in
            try await MemberModel.query(on: req.db).sort(\.$name).all().map(\.dto)
        }
    }

    func create(req: Request) async throws -> MemberCredential {
        guard let admin = Environment.get("ZIJIA_ADMIN_TOKEN"), !admin.isEmpty,
              req.headers.first(name: ZiJiaAPI.adminHeader) == admin
        else { throw Abort(.unauthorized, reason: "需要管理员口令") }

        let input = try req.content.decode(MemberInput.self)
        guard !input.name.trimmingCharacters(in: .whitespaces).isEmpty, !input.roles.isEmpty
        else { throw Abort(.badRequest, reason: "名字和角色不能为空") }

        let token = [UInt8].random(count: 32).base64
            .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
        let m = MemberModel(name: input.name, roles: input.roles, token: token)
        try await m.save(on: req.db)
        return MemberCredential(member: m.dto, token: token)
    }
}
