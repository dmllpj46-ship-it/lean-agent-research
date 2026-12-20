# 规格：CartServiceImpl.addProductToCart

## 目标模块

`projects/shopping-cart/src/com/shashi/service/impl/CartServiceImpl.java#addProductToCart`

## "业务连续性"的具体含义（已确认 2026-12-20）

1. 已有购物车行时，重构前后的**行为逐字段一致**（库存上限、购物车数量、缺货登记量）。
2. 购物车中该商品数量**永不超过可用库存**（safety）。
3. 库存充足时，请求必须真正增加购物车数量（liveness，防止"永远失败"的退化实现蒙混过关）。
4. 无购物车行时，现状会直接丢弃请求；重构应修复该缺陷，但这一项属于**行为变更**，已确认允许修复（2026-12-20）。

## 建模假设

- 数量用 `Nat`，忽略 Java `int` 32 位溢出。**已确认上界**：保守取 Java `int` 最大值 `2^31−1 = 2147483647`，由 `fixed_within_java_int` 检查；用户已于 2026-12-20 接受该假设。
- 只建模纯逻辑；SQL 异常、邮件发送、status 文案不在模型内。
- `hasRow` 表示 `usercart` 中是否已存在 `(username, prodid)` 行。
- 缺货登记量按源码 `prodQty - availableQty` 计算，其中 `prodQty` 已加上 `cartQuantity`，即 `requested + inCart - available`。

## 来源标签

| 性质 | 来源 |
| --- | --- |
| `newQty ≤ available` | 源码 `if (availableQty < prodQty)` 分支 + 业务常识 |
| `demand = requested + inCart - available` | 源码 `new DemandBean(..., prodQty - availableQty)` |
| 已有行时重构前后等价 | 重构意图（保持不变） |
| `inCart < newQty`（库存充足时） | 业务有效性要求 ← ✅ **已确认 2026-12-20**：确认"有货就必须能加" |
| 无行时应执行 insert | 源码缺陷 + `updateProductToCart` 已具备 insert 分支 ← ✅ **已确认 2026-12-20**：确认允许修复 |

## 对应 Lean 定理

见 `models/cart.lean`：
- `legacy_capacity_safe`
- `fixed_capacity_safe`
- `fixed_demand_eq` / `fixed_demand_zero_when_enough`
- `legacy_equals_fixed_when_row_exists`（差分等价的核心）
- `fixed_progress`
- `legacy_drops_request_when_no_row` / `fixed_adds_when_no_row`