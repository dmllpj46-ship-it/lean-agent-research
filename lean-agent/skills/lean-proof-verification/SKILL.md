---
name: lean-proof-verification
description: 编写并实际检查 Lean 4 证明/定理。当用户要证明某个不变量、写 Lean 模型/定理、验证边界安全或算术性质、需要调用 Lean REPL/Pantograph 检查证明是否通过，或 proof 失败后要诊断迭代（grind/simp/omega 等 tactic）时使用。
---

# Lean 证明编写与检查

## 何时用
- 为参考模型写 Lean 定理并证明
- 检查别人给的 Lean 证明是否真的通过内核
- proof 失败时定位原因并迭代

## 硬约束
- 证明必须由 Lean 内核实际通过。禁止 `axiom` / `sorry` / `admit` / `unsafe` 冒充证明。
- 临时未证声明只能作为待办列出，不得进入门禁。
- 优先复用现有库（Mathlib / CSLib）：先搜再写。
- 检查命令：`lean <file>.lean`；**exit 0 且无输出 = 全部通过**。`exit 1` 必须逐条修，不得忽略。

## 步骤
1. 先精确写出命题：变量类型、前置条件、结论。问自己"这个结论会不会被一个退化实现满足？"（例："库存不为负"会被永远返回 false 满足）。必要时补有效性 / 存活性性质。
2. 搜现成引理：Loogle（按名字/类型搜定义与引理）、LeanSearch（自然语言搜定理与 tactic）。
3. 写证明，优先自动化：`grind`、`simp`、`omega` / `lia`、`bv_decide`。从最简单 tactic 起，逐步加强。
4. 实际运行检查。机器对机器场景用 Lean REPL 或 Pantograph；项目级批量处理用 LeanDojo；本地用 `lean` / `lake env lean`。调用前先读对应 `--help`，不要编造 flags。
5. 确认无 error、无新增 `axiom` / `sorry` 后才算通过。

## 失败诊断清单（实战补充）

- **`simp` 不会用不等式假设决定 `if`**：写成
  ```lean
  by_cases hlt : i.available < i.requested + i.inCart
  · omega          -- 矛盾分支
  · simp [addFixed, hlt]
  ```
  不要指望 `simp [addFixed]` 自动读取 `hcap : total ≤ available`。
- **`simp` 改写后假设失配**：若先 `simp [hempty]` 把条件改写成 `a < requested`，原先关于 `a < requested + inCart` 的 `by_cases` 假设就不再匹配；应在改写后的形式上重新 `have hlt : ¬ a < requested := by omega`。
- **`decide` 对局部 `let` 绑定无效**：`let t1 := {...}` 后再 `decide` 会卡住。改为 `simp [toKey12, hourToken12, t1, t2]` 显式展开。
- **`omega` 报"可能反例"时**：通常是 `if` 未展开导致表达式仍是变量；先展开 `if`，再 `omega`。
- 缺引理？先用 Loogle / LeanSearch 找，别手写。tactic 超时？拆成小引理或 `grind [lemma]` 给提示。模型太弱？回到规约步骤，不要放宽定理。
- `List.zipIdx` 在本机 Lean 4.36 返回 `(元素, 下标)`，不是 `(下标, 元素)`。

## 字符串集合逻辑（onlinebookstore 修复）

- `String.splitOn sep : List String` 可用；`List.contains` 需要 `[BEq α]`，String 有。
- 精确 token 判断：`(s.splitOn ",").contains id`；不要用 `s.contains id`（子串匹配会误判）。
- 具体字符串等式用 `native_decide`（`decide` 会被 Classical.choice 卡住）。
- 修复前后等价性可以写成条件定理：
  `theorem fix_eq_old (h : oldPredicate s id = newPredicate s id) : fixed s id = old s id`。

## String 建模实战（onlinebookstore target）

- `String.contains` 的 `decide` 会卡在 `Classical.choice`；用 `native_decide` 代替。
- 常量字符串长度如 `",".length = 1` 不要指望 `simp` 自动得出，用 `have h : ",".length = 1 := by native_decide`。
- `if s.length == 0` 会被 simp 改写成 `s = ""`，相关假设要写成 `hs : s ≠ ""` 才匹配。
- `List.product` 在本机 Lean 4.36 不存在；用 `a.flatMap (fun x => b.map (fun y => (x,y)))` 生成笛卡尔用例。
- 已知缺陷可以用具体 witness 定理记录（如 `addItem_substring_defect`），不必为了"证得好"而掩盖它。

## 跨文件 import（实测可用）

Lean 默认只在安装目录找模块。要让 `import cart` 生效：
```powershell
lean -R models -o models/cart.olean models/cart.lean   # 先编译 olean
$env:LEAN_PATH = "C:/.../models"                        # 再设置搜索路径
lean --run tests/oracle.lean
```
或用 Lake 项目（`lake env lean`）托管。不要假设 `import` 自动可见。

## 输出
- 定理名 + 自然语言含义
- 内核检查结果（命令 + 通过 / 未通过）
- 未决项清单（`sorry` / `admit` / 被跳过的性质）