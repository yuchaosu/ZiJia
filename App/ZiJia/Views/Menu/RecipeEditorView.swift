import ZiJiaKit
import SwiftUI

/// 新建 / 编辑菜谱（框架版：食材逐行填写，后续可接紫律的食物库联想）
struct RecipeEditorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe?

    @State private var input = RecipeInput(name: "")
    @State private var stepsText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("菜名", text: $input.name)
                    TextField("一句话简介", text: $input.summary)
                    Stepper("约 \(input.servings.formatted()) 人份", value: $input.servings, in: 1...20)
                    Toggle("放在今日菜单上", isOn: $input.onMenu)
                }
                Section("食材") {
                    ForEach($input.ingredients) { $i in
                        HStack {
                            TextField("食材", text: $i.name)
                            TextField("数量", value: $i.amount, format: .number)
                                .keyboardType(.decimalPad).frame(width: 60).multilineTextAlignment(.trailing)
                            TextField("单位", text: $i.unit).frame(width: 44)
                        }
                    }
                    .onDelete { input.ingredients.remove(atOffsets: $0) }
                    Button("添加食材") { input.ingredients.append(RecipeIngredient(name: "", amount: 100)) }
                }
                Section("做法（每行一步）") {
                    TextEditor(text: $stepsText).frame(minHeight: 120)
                }
            }
            .navigationTitle(recipe == nil ? "新菜谱" : "编辑菜谱")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        input.steps = stepsText.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty }
                        input.ingredients.removeAll { $0.name.trimmingCharacters(in: .whitespaces).isEmpty }
                        Task { await model.saveRecipe(id: recipe?.id, input); dismiss() }
                    }
                    .disabled(input.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let recipe {
                    input = RecipeInput(recipe)
                    stepsText = recipe.steps.joined(separator: "\n")
                }
            }
        }
    }
}
