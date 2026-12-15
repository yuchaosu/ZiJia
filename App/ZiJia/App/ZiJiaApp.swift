import SwiftUI

@main
struct ZiJiaApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var phase

    var body: some View {
        TabView {
            Tab("菜单", systemImage: "fork.knife") { MenuView() }
            Tab("点菜", systemImage: "bell") { OrdersView() }
                .badge(model.incomingOpenCount)
            Tab("花销", systemImage: "yensign.circle") { ExpensesView() }
            Tab("设置", systemImage: "gearshape") { SettingsView() }
        }
        // 还没有实时推送，前台时每 30 秒刷新一次
        .task(id: phase) {
            guard phase == .active else { return }
            while !Task.isCancelled {
                await model.refreshAll()
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }
}
