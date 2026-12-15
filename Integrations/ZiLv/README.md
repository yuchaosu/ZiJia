# 紫律 ← 紫家：菜谱同步

方向：**紫家 → 紫律，单向**。菜谱在紫家里创建和编辑，紫律只拉取，用来记饮食、算营养。

## 接入步骤（还没做）

1. 紫律 `project.yml` 加本地包依赖：
   ```yaml
   packages:
     ZiJiaKit:
       path: ../ZiJia/Packages/ZiJiaKit
   targets:
     ZiLv:
       dependencies:
         - package: ZiJiaKit
   ```
2. 紫律 `Recipe` 模型加一个可选字段（SwiftData 轻量迁移即可）：
   ```swift
   /// 来自紫家 的菜谱 id；nil 表示紫律本地自建
   var zijiaID: UUID?
   ```
3. 把 `ZiJiaRecipeSync.swift` 拷到 `ZiLv/Services/`。
4. 紫律设置页加「紫家服务器」地址 + 令牌（建议给紫律单独建一个只读成员）；
   App 回到前台时调用 `ZiJiaRecipeSync.sync(client:context:)`。
5. Info.plist 加 `NSAllowsLocalNetworking` 和 `NSLocalNetworkUsageDescription`。

## 同步规则

- 增量：`GET /api/v1/recipes/changes?since=<上次游标>`，按 `zijiaID` 覆盖。
- 服务端删除是软删除（墓碑），紫律看到 `deleted: true` 就删本地；已经做过（有 RecipeBatch）的只解除关联，不删历史。
- 营养：按名称匹配紫律食物库；匹配不到的记 0，在紫律里补。

## 以后可能要的

- 紫律里自建的菜谱反向推到紫家（需要冲突处理，目前不做）。
- 紫家的菜谱带上紫律算出的营养，在紫家里显示热量。
