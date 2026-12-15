import ZiJiaKit
import SwiftUI

/// A 想吃 → 发给 B
struct PlaceOrderView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe

    @State private var chefID: UUID?
    @State private var note = ""
    @State private var hasTime = false
    @State private var wantedAt = Date.now.addingTimeInterval(3600)

    private var chefs: [Member] { model.members.filter(\.isChef) }

    var body: some View {
        NavigationStack {
            Form {
                Section { Text(recipe.name).font(.headline) }
                Section("发给") {
                    Picker("主厨", selection: $chefID) {
                        Text("自动（第一位主厨）").tag(UUID?.none)
                        ForEach(chefs) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                Section {
                    Toggle("指定时间", isOn: $hasTime)
                    if hasTime { DatePicker("想在", selection: $wantedAt) }
                    TextField("备注（少辣、多放葱…）", text: $note, axis: .vertical)
                }
            }
            .navigationTitle("点菜")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("下单") {
                        Task {
                            let ok = await model.placeOrder(OrderInput(
                                recipeID: recipe.id, assigneeID: chefID, note: note, wantedAt: hasTime ? wantedAt : nil))
                            if ok { dismiss() }
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
