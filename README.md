# 紫家 ZiJia

和[紫律](../ZiLv)联动的生活 App：**菜谱、点菜（主从菜单）、花销**。
数据放在家里的 Mac mini 上，iPhone 和紫律都连它。

> 当前是框架：接口、数据模型、基本页面都通了，细节还没做。

## 结构

```
ZiJia/
├── Packages/ZiJiaKit/      共享模型 + API 客户端（生活 App、服务端、紫律三方共用）
├── Server/                Vapor + SQLite 服务端，跑在 Mac mini
├── App/                   iOS App（SwiftUI，xcodegen 生成工程）
├── Integrations/ZiLv/     紫律接入菜谱同步用的代码和步骤（还没接进紫律）
└── deploy/                Mac mini 部署脚本（launchd 开机自启）
```

```
 iPhone A（食客）──┐                         ┌── 紫律（只读拉菜谱）
                   ├── http ── Mac mini ─────┤
 iPhone B（主厨）──┘     ZiJiaServer + SQLite  └── GET /recipes/changes?since=
```

## 核心概念

| 概念 | 说明 |
|---|---|
| 成员 Member | 家里每个人一个，角色 `chef`（主厨）/ `diner`（食客），可以兼任。每人一个令牌 |
| 菜谱 Recipe | 谁都可以建；`onMenu` 决定是否出现在"今日菜单"上。删除是软删除，给紫律同步用 |
| 点菜单 Order | A 在菜单上点「想吃这个」→ 发给主厨 B。状态：待接单 → 已接单 → 在做了 → 做好了；主厨可拒绝，下单人可取消 |
| 花销 Expense | 家庭共享账本，金额用 Decimal，可关联到某张点菜单 |

## 接口（/api/v1）

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/health` | 无需令牌 |
| POST | `/members` | 需 `X-ZiJia-Admin` 头；返回成员和令牌 |
| GET | `/me`、`/members` | |
| GET/POST | `/recipes` | |
| PUT/DELETE | `/recipes/:id` | DELETE 为软删除 |
| GET | `/recipes/changes?since=<unix秒>` | 增量同步（含墓碑），紫律用 |
| GET/POST | `/orders` | 列表只含我下的和发给我的 |
| PATCH | `/orders/:id` | `{"status": "accepted"}`，服务端校验谁能改成什么 |
| GET/POST | `/expenses`，DELETE `/expenses/:id` | 只能删自己记的 |

其余请求都要 `Authorization: Bearer <令牌>`。

## 跑起来

> 本机 `xcode-select` 指向的是 CommandLineTools，下面的命令都先 `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`。

**本地开发**

```sh
cd Server
ZIJIA_ADMIN_TOKEN=dev swift run ZiJiaServer serve      # http://localhost:8787
ZIJIA_ADMIN_TOKEN=dev ../deploy/add-member.sh 我 chef,diner
swift test                                            # 服务端测试
cd ../Packages/ZiJiaKit && swift test                  # 共享模型测试
```

**iOS App**

```sh
cd App && xcodegen generate && open ZiJia.xcodeproj
```
App 里「设置」填服务器地址（如 `http://192.168.1.10:8787`）和令牌。

**Mac mini 部署**

```sh
ZIJIA_ADMIN_TOKEN=<长口令> ./deploy/install.sh   # release 编译 + launchd 开机自启
ZIJIA_ADMIN_TOKEN=<长口令> ./deploy/add-member.sh B chef
ZIJIA_ADMIN_TOKEN=<长口令> ./deploy/add-member.sh A diner
```
数据在 `Server/data/zijia.sqlite`，日志在 `Server/data/server.log`。

**出门在外也能用**：Mac mini 和手机都装 Tailscale，App 里填 Mac mini 的 Tailscale IP（`100.x.x.x`）。
不建议直接把端口暴露到公网（目前是 http，没有 TLS）。

## 待办（框架之后）

- [ ] 新订单实时提醒：WebSocket 或 APNs（现在是前台每 30 秒轮询）
- [ ] 紫律接入菜谱同步（见 `Integrations/ZiLv/README.md`）
- [ ] App 本地缓存（SwiftData），离线可看菜单
- [ ] 菜谱图片
- [ ] 花销：统计图、按人分摊、多币种合计
- [ ] 买菜清单：从点菜单的食材自动生成
- [ ] SQLite 定期备份
