---
name: formal-refactor-workflow
description: 用 Lean 对代码重构做形式化验证的端到端编排。当用户要把这个 agent 用到一个新项目/新模块、问"怎么接入一个新 target"、"用 Lean 做重构验证的完整流程是什么"、或要从零搭一套形式化重构护栏时使用。负责从划定范围到门禁交付的全过程，并决定每一步该用哪个 skill。
---

# 形式化重构工作流（通用编排）

## 何时用
- 接入新项目 / 新模块为目标（target）
- 要把"形式化验证"真正落到一次重构上，而不是只写模型
- 不确定该先做什么、该用哪个工具

## 核心判断：这个 target 值不值得做

做之前先问三个问题，任一为"否"就停：
1. 是否有一块**小而关键**的纯逻辑（一个计算 / 状态机 / 配额 / ID 生成）？
2. 是否有可参照的**现有行为**（测试、Javadoc、生产 bug、可运行的老实现）？
3. 行为变更是否可以**逐字段对比**（输出可枚举、可 diff）？

不满足就改用普通测试 / 静态分析，不要硬上形式化。

## 接入清单（按顺序，每步一个产物）

1. **建 target 骨架**：运行 `& ./tools/new-target.ps1 -TargetId <id> -Module <module> -Prefix <P> -JavaMainClass <class>`，自动创建目录、替换 8 个模板占位符、复制依赖 jar。
   → 产物：`README.md`、8 个已填好的模板副本
2. **完整读源码**：把目标方法乃至整个文件读完，别只看开头。
   → 用 skill `spec-extraction`
   → 产物：`specs/<module>.md`（每条性质有来源标签；建模假设写清楚）
3. **写 Lean 模型 + 定理**：模型 + safety + liveness + 已有行为域等价。
   → 用 skill `lean-proof-verification`
   → 产物：`models/<module>.lean`，`lean <file>` exit 0 且无输出
4. **配置 oracle**：用例表覆盖分支边界；`IO.println` 管道分隔输出。
   → 产物：`tests/oracle.lean`
5. **实现差分**：被测侧移植 + 比对脚本，区分 FAIL 与预期变更。
   → 用 skill `differential-testing`
   → 产物：`tests/differential.py`（有工具链时改用 `DifferentialCheck.<ext>`）
6. **源码形状检查**：断言真实源码含已证明结构、不含旧结构。
   → 产物：`tests/source_shape_check.py`
7. **门禁脚本**：`ci/verify.ps1`，5 步串起全流程，任何非 0 即 throw。
   → 产物：`ci/verify.ps1`，输出 `ALL CHECKS PASSED`
8. **交付报告**：按 `AGENTS.md` 的输出格式写 `report.md`。
   → 产物：`report.md`
9. **登记**：在 `TARGETS.md` 写 target-id、状态、门禁结果。
10. **自检**：跑 `selfcheck.ps1`，确认结构与所有 target 门禁通过。

## 已批准的行为变更怎么落地

先在模型里写修复版、先跑差分拿到精确变更清单（见 differential-testing skill），
再改源码、再跑差分到零差异，最后同步更新 spec / report / 源码形状断言 / oracle。
**不要**只改源码不改模型——那会让门禁失去意义。

## 决策表

| 情形 | 做法 |
| --- | --- |
| 要证明 Java 方法符合规格 | KeY + JML（不是 Lean 直译） |
| 并发 / 协议穷举 | TLA+ / TLC |
| 重写核心逻辑为可验证代码 | Dafny |
| 老代码缺规格、要守住重构 | Lean 参考模型 + 差分测试（本流程主路径） |
| 本机有 JDK | 优先 javac + 全限定类名运行检查类，与 oracle 逐字节比对；再全量编译项目 |
| 行为变更未获批准 | 停在报告，不修改源码；或改做行为保持重构（抽取纯 helper）先跑通流水线 |

## 门禁定义

`ALL CHECKS PASSED` = 内核证明通过 ∧ 差分通过 ∧ 源码形状通过 ∧ `report.md` 存在 ∧ 行为变更全在 allowlist ∧ 无未决 NEEDS_HUMAN。

## 最终验证层：真实容器

形式化证明 + 编译 + 差分都绿之后，仍要用 Docker 跑一次真实容器：

1. 用 war + 测试用 properties 构造测试制品（**不要改源码配置**）。
2. 起数据库容器（注入 schema）和应用容器（Tomcat 版本匹配命名空间）。
3. 访问首页断言 HTTP 200 且日志无 SEVERE，必要时检查页面含 DB 数据。
4. 这一层专门抓"编译过但运行炸"的问题（典型：JSP import 未迁移）。

## 并发风险建模

对 check-then-set 类逻辑，抽象两步交错即可证明超卖风险：
用 `min` 表达快照式预留（racy）与顺序扣减（atomic），
证明 racy > stock 的 witness 与 atomic ≤ stock，
并额外证明"库存充足时两版本一致"来定量界定变更范围。
未批准时只建模记录，不擅自改源码。## 并发缺陷修复的落地方式

- 不要在 Java 里 `if (stock >= qty) then update`——这仍是 check-then-act，多 JVM 下会超卖。
- 用 **SQL 原子守卫**：`UPDATE ... SET q = q - ? WHERE id = ? AND q >= ?`，用 `executeUpdate()` 返回值判断是否成功。
- 同时把守卫条件抽成纯函数（如 `canSell`），让差分测试能直接测到生产条件。
- **调整副作用顺序**：先扣库存、再写订单/删购物车，否则库存不足时会留下半截订单。
- 在源码形状检查中断言 SQL 守卫存在，以及扣减调用出现在 `addOrder` 之前。
- 残留限制要写进报告：多商品订单不是单事务，仍可能部分失败。

## 常见失败模式

- 只读了方法前 N 行就建模 → 漏掉关键 guard（实战：`rs.next()` 决定了一个缺陷）。
- 把"模型里证过了"当成"源码改对了" → 必须有源码形状检查。
- Python 移植被当成真实语言验证 → 必须在报告里写明限制。
- proof 失败就放宽定理 → 恰恰是发现需求歧义的时机，应上报。
- 试图一次形式化整个库 → 范围最小化，只做一块。

## 输出

按 `AGENTS.md` 的固定格式：已证明 / 未决项 / 需人工确认 / 变更文件 / 门禁状态。