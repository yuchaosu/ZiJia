import ZiJiaKit
import Vapor

func routes(_ app: Application) throws {
    let api = app.grouped(ZiJiaAPI.root.map { PathComponent(stringLiteral: $0) })

    api.get(.constant(ZiJiaAPI.Path.health)) { _ in HTTPStatus.ok }

    try api.register(collection: MemberController())

    let authed = api.grouped(TokenAuthenticator(), MemberModel.guardMiddleware())
    try authed.register(collection: RecipeController())
    try authed.register(collection: OrderController())
    try authed.register(collection: ExpenseController())

    // TODO: 实时推送。先用客户端轮询；之后加 WebSocket（/api/v1/events）或 APNs，
    //       让主厨在新订单到达时立刻收到提醒
}

// 共享模型直接作为请求 / 响应体
extension Member: @retroactive Content {}
extension MemberCredential: @retroactive Content {}
extension MemberInput: @retroactive Content {}
extension Recipe: @retroactive Content {}
extension RecipeInput: @retroactive Content {}
extension RecipeChanges: @retroactive Content {}
extension Order: @retroactive Content {}
extension OrderInput: @retroactive Content {}
extension OrderStatusUpdate: @retroactive Content {}
extension Expense: @retroactive Content {}
extension ExpenseInput: @retroactive Content {}
