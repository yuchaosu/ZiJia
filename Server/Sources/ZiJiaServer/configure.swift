import Fluent
import FluentSQLiteDriver
import ZiJiaKit
import Vapor

/// 环境变量：
///   ZIJIA_DB_PATH      SQLite 文件路径，默认 ./data/zijia.sqlite（测试时用内存库）
///   ZIJIA_ADMIN_TOKEN  创建成员时需要的管理员口令，不设置则不能创建成员
///   ZIJIA_PORT         监听端口，默认 8787
public func configure(_ app: Application) async throws {
    app.http.server.configuration.hostname = "0.0.0.0"
    app.http.server.configuration.port = Environment.get("ZIJIA_PORT").flatMap(Int.init) ?? 8787

    if app.environment == .testing {
        app.databases.use(.sqlite(.memory), as: .sqlite)
    } else {
        let path = Environment.get("ZIJIA_DB_PATH") ?? "data/zijia.sqlite"
        try FileManager.default.createDirectory(
            atPath: (path as NSString).deletingLastPathComponent.isEmpty ? "." : (path as NSString).deletingLastPathComponent,
            withIntermediateDirectories: true)
        app.databases.use(.sqlite(.file(path)), as: .sqlite)
    }

    app.migrations.add(CreateMembers())
    app.migrations.add(CreateRecipes())
    app.migrations.add(CreateOrders())
    app.migrations.add(CreateExpenses())
    try await app.autoMigrate()

    // 和客户端用同一套日期格式
    ContentConfiguration.global.use(encoder: ZiJiaJSON.encoder, for: .json)
    ContentConfiguration.global.use(decoder: ZiJiaJSON.decoder, for: .json)

    try routes(app)
}
