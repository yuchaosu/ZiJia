// ⚠️ 这个文件放在生活仓库里备用，还没有加进紫律。接入步骤见同目录 README.md。
// 它依赖紫律里的类型（Recipe、Ingredient、FoodDatabase、Per100），在生活仓库里不参与编译。

import Foundation
import ZiJiaKit
import SwiftData

/// 把生活 App 的菜谱单向同步进紫律：生活是来源，紫律只读。
/// - 按 Recipe.zijiaID 对应；服务端墓碑（deleted）→ 紫律删除对应菜谱（做过的 RecipeBatch 级联删除前要确认，见 TODO）
/// - 食材按名称匹配紫律的食物库，自动带上营养；匹配不到的记成 0 营养的自定义食材，等用户在紫律里补
@MainActor
enum ZiJiaRecipeSync {
    private static let cursorKey = "zijia.recipeCursor"

    static func sync(client: ZiJiaClient, context: ModelContext) async throws -> Int {
        let since = UserDefaults.standard.object(forKey: cursorKey) as? Date
        let changes = try await client.recipeChanges(since: since)

        let local = try context.fetch(FetchDescriptor<Recipe>())
        var byLifeID: [UUID: Recipe] = [:]
        for r in local { if let id = r.zijiaID { byLifeID[id] = r } }

        for remote in changes.recipes {
            let existing = byLifeID[remote.id]
            if remote.deleted {
                // TODO: 已经做过（有 batches）的菜谱删除会连带删掉饮食记录关联，先只解除关联
                if let existing {
                    if existing.batches.isEmpty { context.delete(existing) } else { existing.zijiaID = nil }
                }
                continue
            }
            let ingredients = remote.ingredients.map(convert)
            if let existing {
                existing.name = remote.name
                existing.ingredients = ingredients
                existing.servings = remote.servings
                existing.updatedAt = remote.updatedAt
            } else {
                let r = Recipe(name: remote.name, ingredients: ingredients, servings: remote.servings)
                r.zijiaID = remote.id
                context.insert(r)
            }
        }
        try context.save()
        UserDefaults.standard.set(changes.cursor, forKey: cursorKey)
        return changes.recipes.count
    }

    /// 生活的食材 → 紫律的 Ingredient（带营养）
    static func convert(_ ri: RecipeIngredient) -> Ingredient {
        if let item = FoodDatabase.bestMatch(for: ri.name) {
            let v = FoodDatabase.bestVariant(of: item, state: ri.variant)
            var ing = item.ingredient(variant: v, amount: ri.amount, inGrams: ri.unit == "g")
            // 生活里用了紫律不认识的单位（如"勺"），按生活给的单位克数换算
            if ri.unit != "g", ri.unit != item.unit(for: v), let g = ri.unitGrams {
                ing.unit = ri.unit
                ing.unitGrams = g
            }
            return ing
        }
        return Ingredient(name: ri.name, variant: ri.variant, amount: ri.amount, unit: ri.unit,
                          unitGrams: ri.unitGrams ?? 100,
                          per100: Per100(kcal: 0, protein: 0, carbs: 0, fat: 0), source: .custom)
    }
}
