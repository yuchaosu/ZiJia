import ZiJiaKit
import SwiftUI

/// 菜单：所有人看到同一份菜单；主厨可以编辑，食客点"想吃"下单
struct MenuView: View {
    @Environment(AppModel.self) private var model
    @State private var search = ""
    @State private var creating = false

    private var shown: [Recipe] {
        let q = search.trimmingCharacters(in: .whitespaces)
        return model.recipes.filter { q.isEmpty || $0.name.localizedCaseInsensitiveContains(q) || $0.tags.contains(q) }
    }

    var body: some View {
        NavigationStack {
            List {
                if !model.isConfigured {
                    ContentUnavailableView("还没连接服务器", systemImage: "server.rack",
                                           description: Text("到「设置」填写 Mac mini 地址和令牌"))
                }
                Section("今日菜单") {
                    ForEach(shown.filter(\.onMenu)) { r in
                        NavigationLink(value: r) { RecipeRow(recipe: r) }
                    }
                }
                let off = shown.filter { !$0.onMenu }
                if !off.isEmpty {
                    Section("菜谱库（不在菜单上）") {
                        ForEach(off) { r in NavigationLink(value: r) { RecipeRow(recipe: r) } }
                    }
                }
            }
            .searchable(text: $search, prompt: "菜名或标签")
            .navigationTitle("菜单")
            .navigationDestination(for: Recipe.self) { RecipeDetailView(recipe: $0) }
            .toolbar {
                Button { creating = true } label: { Image(systemName: "plus") }
                    .disabled(!model.isConfigured)
            }
            .sheet(isPresented: $creating) { RecipeEditorView(recipe: nil) }
            .refreshable { await model.refreshAll() }
        }
    }
}

struct RecipeRow: View {
    let recipe: Recipe
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(recipe.name).font(.headline)
            if !recipe.summary.isEmpty {
                Text(recipe.summary).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
        }
    }
}

struct RecipeDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    @State private var ordering = false
    @State private var editing = false

    private var current: Recipe { model.recipes.first { $0.id == recipe.id } ?? recipe }

    var body: some View {
        List {
            if !current.summary.isEmpty { Text(current.summary) }
            Section("食材") {
                ForEach(current.ingredients) { i in
                    HStack {
                        Text(i.variant.isEmpty ? i.name : "\(i.name)·\(i.variant)")
                        Spacer()
                        Text("\(i.amount.formatted()) \(i.unit)").foregroundStyle(.secondary)
                    }
                }
            }
            if !current.steps.isEmpty {
                Section("做法") {
                    ForEach(Array(current.steps.enumerated()), id: \.offset) { n, s in
                        Text("\(n + 1). \(s)")
                    }
                }
            }
        }
        .navigationTitle(current.name)
        .safeAreaInset(edge: .bottom) {
            Button { ordering = true } label: {
                Label("想吃这个", systemImage: "hand.raised").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large).padding()
        }
        .toolbar {
            Menu {
                Button("编辑") { editing = true }
                Button("删除", role: .destructive) {
                    Task { await model.deleteRecipe(current); dismiss() }
                }
            } label: { Image(systemName: "ellipsis.circle") }
        }
        .sheet(isPresented: $ordering) { PlaceOrderView(recipe: current) }
        .sheet(isPresented: $editing) { RecipeEditorView(recipe: current) }
    }
}
