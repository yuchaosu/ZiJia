import Foundation

public enum ZiJiaClientError: Error, LocalizedError {
    case notConfigured
    case http(Int, String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured: "还没设置服务器地址或令牌"
        case let .http(code, body): "服务器返回 \(code)：\(body)"
        }
    }
}

/// 访问 Mac mini 上 ZiJiaServer 的客户端。生活 App 和紫律都用它
public struct ZiJiaClient: Sendable {
    public var baseURL: URL
    public var token: String
    private let session: URLSession

    public init(baseURL: URL, token: String, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.token = token
        self.session = session
    }

    // MARK: 基础

    public func health() async throws -> Bool {
        let (_, resp) = try await session.data(for: request([ZiJiaAPI.Path.health]))
        return (resp as? HTTPURLResponse)?.statusCode == 200
    }

    public func me() async throws -> Member { try await get(ZiJiaAPI.Path.me) }
    public func members() async throws -> [Member] { try await get(ZiJiaAPI.Path.members) }

    // MARK: 菜谱

    public func recipes() async throws -> [Recipe] { try await get(ZiJiaAPI.Path.recipes) }

    public func recipeChanges(since: Date?) async throws -> RecipeChanges {
        var query: [URLQueryItem] = []
        if let since { query.append(URLQueryItem(name: "since", value: String(since.timeIntervalSince1970))) }
        return try await get(ZiJiaAPI.Path.recipes, ZiJiaAPI.Path.recipeChanges, query: query)
    }

    public func createRecipe(_ input: RecipeInput) async throws -> Recipe {
        try await send("POST", input, ZiJiaAPI.Path.recipes)
    }

    public func updateRecipe(id: UUID, _ input: RecipeInput) async throws -> Recipe {
        try await send("PUT", input, ZiJiaAPI.Path.recipes, id.uuidString)
    }

    public func deleteRecipe(id: UUID) async throws {
        try await delete(ZiJiaAPI.Path.recipes, id.uuidString)
    }

    // MARK: 点菜

    public func orders() async throws -> [Order] { try await get(ZiJiaAPI.Path.orders) }

    public func placeOrder(_ input: OrderInput) async throws -> Order {
        try await send("POST", input, ZiJiaAPI.Path.orders)
    }

    public func updateOrder(id: UUID, status: OrderStatus) async throws -> Order {
        try await send("PATCH", OrderStatusUpdate(status: status), ZiJiaAPI.Path.orders, id.uuidString)
    }

    // MARK: 花销

    public func expenses() async throws -> [Expense] { try await get(ZiJiaAPI.Path.expenses) }

    public func addExpense(_ input: ExpenseInput) async throws -> Expense {
        try await send("POST", input, ZiJiaAPI.Path.expenses)
    }

    public func deleteExpense(id: UUID) async throws {
        try await delete(ZiJiaAPI.Path.expenses, id.uuidString)
    }

    // MARK: 内部

    private func request(_ path: [String], method: String = "GET", query: [URLQueryItem] = []) -> URLRequest {
        var url = baseURL
        for p in ZiJiaAPI.root + path { url.append(path: p) }
        if !query.isEmpty { url.append(queryItems: query) }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 15
        return req
    }

    private func raw(_ req: URLRequest) async throws -> Data {
        let (data, resp) = try await session.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            throw ZiJiaClientError.http(code, String(decoding: data, as: UTF8.self))
        }
        return data
    }

    private func get<T: Decodable>(_ path: String..., query: [URLQueryItem] = []) async throws -> T {
        try await ZiJiaJSON.decoder.decode(T.self, from: raw(request(path, query: query)))
    }

    private func delete(_ path: String...) async throws {
        _ = try await raw(request(path, method: "DELETE"))
    }

    private func send<B: Encodable, T: Decodable>(_ method: String, _ body: B, _ path: String...) async throws -> T {
        var req = request(path, method: method)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try ZiJiaJSON.encoder.encode(body)
        return try await ZiJiaJSON.decoder.decode(T.self, from: raw(req))
    }
}
