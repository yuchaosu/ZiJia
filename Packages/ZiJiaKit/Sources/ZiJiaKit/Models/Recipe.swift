import Foundation

/// 菜谱里的一条食材。只记"做法层面"的信息；营养由紫律导入时按名称匹配自己的食物库计算
public struct RecipeIngredient: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    /// 状态，如"去皮"、"熟"，对应紫律 Ingredient.variant
    public var variant: String
    public var amount: Double
    /// "g" 或份量单位（个、勺…）
    public var unit: String
    /// 1 个单位对应多少克，unit 为 g 时忽略；未知为 nil
    public var unitGrams: Double?

    public init(id: UUID = UUID(), name: String, variant: String = "", amount: Double, unit: String = "g", unitGrams: Double? = nil) {
        self.id = id
        self.name = name
        self.variant = variant
        self.amount = amount
        self.unit = unit
        self.unitGrams = unitGrams
    }
}

public struct Recipe: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var summary: String
    public var ingredients: [RecipeIngredient]
    public var steps: [String]
    public var tags: [String]
    /// 一锅大概几人份
    public var servings: Double
    /// 是否在"今日菜单"上（主厨控制食客能点什么）
    public var onMenu: Bool
    public var authorID: UUID?
    public var createdAt: Date
    public var updatedAt: Date
    /// 墓碑：删除后保留一条记录，增量同步时让紫律也删掉
    public var deleted: Bool

    public init(id: UUID = UUID(), name: String, summary: String = "", ingredients: [RecipeIngredient] = [],
                steps: [String] = [], tags: [String] = [], servings: Double = 2, onMenu: Bool = true,
                authorID: UUID? = nil, createdAt: Date = .now, updatedAt: Date = .now, deleted: Bool = false) {
        self.id = id
        self.name = name
        self.summary = summary
        self.ingredients = ingredients
        self.steps = steps
        self.tags = tags
        self.servings = servings
        self.onMenu = onMenu
        self.authorID = authorID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deleted = deleted
    }
}

/// 创建 / 修改菜谱时客户端发送的内容（id、时间戳由服务端管）
public struct RecipeInput: Codable, Sendable {
    public var name: String
    public var summary: String
    public var ingredients: [RecipeIngredient]
    public var steps: [String]
    public var tags: [String]
    public var servings: Double
    public var onMenu: Bool

    public init(name: String, summary: String = "", ingredients: [RecipeIngredient] = [], steps: [String] = [],
                tags: [String] = [], servings: Double = 2, onMenu: Bool = true) {
        self.name = name
        self.summary = summary
        self.ingredients = ingredients
        self.steps = steps
        self.tags = tags
        self.servings = servings
        self.onMenu = onMenu
    }

    public init(_ r: Recipe) {
        self.init(name: r.name, summary: r.summary, ingredients: r.ingredients, steps: r.steps,
                  tags: r.tags, servings: r.servings, onMenu: r.onMenu)
    }
}

/// 增量同步的返回：since 之后变化的菜谱（含墓碑），以及下次用的游标
public struct RecipeChanges: Codable, Sendable {
    public var recipes: [Recipe]
    public var cursor: Date

    public init(recipes: [Recipe], cursor: Date) {
        self.recipes = recipes
        self.cursor = cursor
    }
}
