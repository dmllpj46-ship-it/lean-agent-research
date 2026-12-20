# 规格：onlinebookstore / StoreUtil.updateCartItems

## 目标模块

`projects/onlinebookstore/src/main/java/com/bittercode/util/StoreUtil.java#updateCartItems`

## 本轮目标：已批准的缺陷修复（2026-12-20）

把 inline 的"把 selectedBookId 加入逗号分隔 items 字符串"逻辑抽取为
`public static String addItemToItems(String items, String selectedBookId)`，
先用行为保持重构抽取 helper 跑通流水线；随后经用户批准，把 `String.contains` 子串匹配改为**按逗号切分后的精确 token 匹配**，修复 `book10`/`book1` 误判。

## "业务连续性"含义

1. 对任意 `(items, selectedBookId)`，抽取前后输出字符串完全相同。
2. 购物车项列表不因抽取而丢失或重复（成功新增时字符串变长）。
3. 已修复缺陷：`"book10"` 不再被误判为包含 `"book1"`，`book1` 能正确追加；其余 20 个用例行为不变。

## 建模假设

- 只建模 items 字符串与 selectedBookId，忽略 HttpSession / PrintWriter 副作用。
- `items = null` 在模型中用 `Option String` 的 `none` 表示，oracle 输出为 `<null>`。
- 字符串按 Unicode 字符计数；业务 id 为 ASCII。

## 来源标签

| 性质 | 来源 |
| --- | --- |
| null / 空 → 直接设为 id | 源码 `if (items == null || items.length() == 0)` |
| contains → 不变 | 源码 `else if (!items.contains(selectedBookId))` |
| 追加格式 `items + "," + id` | 源码 |
| 子串缺陷及修复 | `String.contains` 语义 + Lean 定理 `addItem_substring_defect` / `addItemFixed_fixes_defect` |

## 对应 Lean 定理

见 `models/storeutil.lean`：`addItem_none`、`addItem_empty`、`addItem_keeps_when_contains`、
`addItem_grows`、`substring_false_positive`、`addItem_substring_defect`、`helper_matches_inline`、`hasItemExact_substring_false`、`hasItemExact_exact_true`、`addItemFixed_fixes_defect`、`addItemFixed_keeps_exact`、`addItemFixed_grows`、`addItemFixed_eq_addItem_of_same_membership`（最后一条定量刻画变更范围）。

## 删除分支（行为保持抽取，2026-12-20）

updateCartItems 的 remove 分支抽取为 public static removeItemFromItems，
对应 Lean 定理 removeItem_first / removeItem_last 通过。

已批准并修复：removeItemFixed 按 token 精确删除；removeItem_substring_defect 曾证明
从 "book1,book10" 删除 book1 会得到 "0"——同样的子串误伤问题。
差分已扩展到 42 个用例（21 add + 21 remove），真实 Java 调用生产 helper 全部一致，修复后零差异。
