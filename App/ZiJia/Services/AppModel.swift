import Foundation
import ZiJiaKit
import Observation

/// 全局状态：服务器配置 + 从服务器拉下来的数据。
/// 先做成"在线优先"：数据以服务器为准，本地不持久化（之后可加 SwiftData 缓存离线使用）
@MainActor
@Observable
final class AppModel {
    var serverURL: String = UserDefaults.standard.string(forKey: "serverURL") ?? "http://192.168.1.10:8787" {
        didSet { UserDefaults.standard.set(serverURL, forKey: "serverURL") }
    }
    var token: String = Keychain.get("token") ?? "" {
        didSet { Keychain.set("token", token) }
    }

    var me: Member?
    var members: [Member] = []
    var recipes: [Recipe] = []
    var orders: [Order] = []
    var expenses: [Expense] = []
    var lastError: String?
    var isLoading = false

    var client: ZiJiaClient? {
        guard let url = URL(string: serverURL), url.scheme != nil, !token.isEmpty else { return nil }
        return ZiJiaClient(baseURL: url, token: token)
    }

    var isConfigured: Bool { client != nil }

    func name(of id: UUID?) -> String {
        guard let id else { return "—" }
        return members.first { $0.id == id }?.name ?? "未知"
    }

    /// 发给我、还没做完的单（Tab 角标）
    var incomingOpenCount: Int {
        guard let me else { return 0 }
        return orders.filter { $0.assigneeID == me.id && $0.status.isOpen }.count
    }

    // MARK: 拉取

    func refreshAll() async {
        guard let client else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            async let me = client.me()
            async let members = client.members()
            async let recipes = client.recipes()
            async let orders = client.orders()
            async let expenses = client.expenses()
            (self.me, self.members, self.recipes, self.orders, self.expenses) =
                try await (me, members, recipes, orders, expenses)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    // MARK: 操作（成功后就地更新，不必整页刷新）

    private func run<T>(_ op: (ZiJiaClient) async throws -> T) async -> T? {
        guard let client else { lastError = ZiJiaClientError.notConfigured.localizedDescription; return nil }
        do {
            let r = try await op(client)
            lastError = nil
            return r
        } catch {
            lastError = error.localizedDescription
            return nil
        }
    }

    func saveRecipe(id: UUID?, _ input: RecipeInput) async {
        let saved = await run { c in
            if let id { try await c.updateRecipe(id: id, input) } else { try await c.createRecipe(input) }
        }
        guard let saved else { return }
        recipes.removeAll { $0.id == saved.id }
        recipes.append(saved)
        recipes.sort { $0.name < $1.name }
    }

    func deleteRecipe(_ r: Recipe) async {
        if await run({ try await $0.deleteRecipe(id: r.id) }) != nil {
            recipes.removeAll { $0.id == r.id }
        }
    }

    func placeOrder(_ input: OrderInput) async -> Bool {
        guard let o = await run({ try await $0.placeOrder(input) }) else { return false }
        orders.insert(o, at: 0)
        return true
    }

    func setStatus(_ order: Order, _ status: OrderStatus) async {
        guard let o = await run({ try await $0.updateOrder(id: order.id, status: status) }) else { return }
        if let i = orders.firstIndex(where: { $0.id == o.id }) { orders[i] = o }
    }

    func addExpense(_ input: ExpenseInput) async -> Bool {
        guard let e = await run({ try await $0.addExpense(input) }) else { return false }
        expenses.insert(e, at: 0)
        expenses.sort { $0.spentAt > $1.spentAt }
        return true
    }

    func deleteExpense(_ e: Expense) async {
        if await run({ try await $0.deleteExpense(id: e.id) }) != nil {
            expenses.removeAll { $0.id == e.id }
        }
    }
}
