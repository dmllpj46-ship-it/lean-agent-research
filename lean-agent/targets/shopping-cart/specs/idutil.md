# 规格：IDUtil.generateId / generateTransId

## 目标模块

`projects/shopping-cart/src/com/shashi/utility/IDUtil.java`

## 已确认缺陷

`SimpleDateFormat("yyyyMMddhhmmss")` 中的 `hh` 是 1–12 小时制（`HH` 才是 0–23）。
上午 1:05:09 与下午 13:05:09 生成相同字符串，前缀再加 `P`/`T` 后仍相同 → 主键/交易号碰撞。

## 性质

| 性质 | 形式化 | 来源 |
| --- | --- | --- |
| 现状存在碰撞 | `∃ t1 ≠ t2, toKey12 t1 = toKey12 t2` | 源码模式串 `hh` |
| 修复后单射 | `toKey24 t1 = toKey24 t2 → t1 = t2`（有效小时域内） | 修复意图 |

## 重构方案

将 `hh` 改为 `HH`。这是**行为变更**但显然属于缺陷修复。
← ✅ **已确认 2026-12-20**：用户确认仓库外部没有系统依赖 `P`/`T` 开头 ID 的 12 小时制时间部分；仓库内扫描只有 `ProductServiceImpl` / `TransactionBean` 生成 ID，无解析逻辑。该项已关闭。

## 建模范围

只抽取"小时 token"维度；日期、分钟、秒的格式化不在模型内（它们对两版本相同，不影响碰撞结论）。