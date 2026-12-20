---
name: differential-testing
description: 为重构搭建差分测试/属性测试护栏——用已通过内核检查的 Lean 参考模型作为黄金标准，比较 Java 旧实现、新实现与模型的输出一致性。当用户要"确保重构没改坏"、搭特征测试、建 CI 门禁，或对接 Cedar 模式的验证流程时使用。
---

# 差分测试护栏

## 何时用
- 老实现要重构，但缺规格；需要一个可接受行为的锚点
- Lean 参考模型已证明通过，要把它和 Java 实现对齐

## 前提
黄金标准（Lean 模型）必须先通过内核检查，否则比较无意义。

## 三方对比
同一批生成输入，分别跑：
1. 旧 Java 实现（记录当前行为 = 特征）
2. 新 Java 实现（重构结果）
3. Lean 参考模型（已证性质）

期望：已有行为域上三者一致；**预期变更域**用显式 allowlist 管理。

## 可执行的落地模式（实测）

1. **Lean oracle**：在 `tests/oracle.lean` 用 `import <模型模块>` + `main : IO Unit` +
   `IO.println s!"{idx}|{a}|{c}|{r}|{row}|{qty}|{demand}|{changed}"` 输出固定用例表。
   必须设置 `LEAN_PATH` 指向已编译的 olean 目录（见 lean-proof-verification skill）。
2. **被测侧**：优先直接跑 Java（保留 `DifferentialCheck.java`）。若目标环境无 `java`/`mvn`，
   用 Python 忠实移植，并在报告里**明确标注这不是真 Java 执行**，不能冒充验证。
3. **比对脚本**：解析管道分隔输出，逐字段比对；区分两类结果：
   - `DIFFERENTIAL FAIL`：模型与被测侧不一致 → 阻断门禁
   - `Refactor behaviour changes`：旧实现 vs 新实现的差异 → 逐条列出，与 allowlist 对照
4. **CI 门禁**：`ci/verify.ps1` 串起 内核检查 → 编译 olean → oracle → 差分脚本；
   任何一步非 0 即 throw，最后才打印 `ALL CHECKS PASSED`。

## 步骤
1. 写特征测试锁定老实现当前行为（含边界：空、极值、重复、并发交错）。
2. 用属性测试框架（jqwik / QuickTheories）生成输入，覆盖正常 + 边界 + 随机。
3. 对每个输入跑三方对比；不一致时分类：
   - 新实现 vs 模型不一致 → 疑似重构 bug（默认），人工确认
   - 旧实现 vs 模型不一致 → 模型或老实现有 bug，必须查清（可能是老 bug，正是重构要修的）
4. 把差异最小化，产出可复现输入。
5. 接入 CI：门禁 = 模型证明通过 AND 三方差分一致 AND 预期变更均在 allowlist 内。
   未决项（`sorry` / NEEDS_HUMAN）不得通过门禁。

## 用差分定位"预期变更范围"（强力技巧）

当要做已批准的行为变更时：
1. **先在 Lean 模型里写好修复后的定义**，但**先别改 Java 源码**，跑一次差分。
2. 差分报告里的行为变更清单，就是这次修复的**精确影响面**。
   实战：21 个用例中恰好只有 case `12|book10|book1` 变化，证明修复范围可控。
3. 再改 Java 源码，重跑差分直到零差异。
4. 在 Lean 里额外证明 `fix_eq_legacy_of_same_membership` 之类的定理，
   定量说明"判断条件一致时修复前后完全相同"，把变更边界形式化。

这个流程把"直觉上只影响这几例"变成可复现的证据，也防止修复顺手改坏别的分支。## 多分支差分：用 tag 区分输出流

当一个被测类有多个纯逻辑分支（如 add / remove），让 oracle 和 Java 检查类都输出
带 tag 的行：`A|idx|items|id|result` 与 `R|idx|items|id|result`。
比对脚本按 tag 分派到不同移植函数。这样一次门禁覆盖多个分支，
且能分别统计每个分支的用例数与一致性。
实战：onlinebookstore 从 21 用例扩到 42 用例（A=21 / R=21），零额外门禁步骤。

## 让差分直接调用生产代码（强烈推荐）

如果被测方法是大方法里的一小段纯逻辑，先做**行为保持重构**：把这段逻辑抽成
`public static` helper（逐分支语义不变），让 Java 检查类直接调用它。
这样差分测试测的是真实生产代码，而不是移植实现——第二个 target 就是这样关闭了
"差分未直接调用生产类"的缺口。配套的源码形状检查断言 helper 存在且旧内联逻辑已删除。

## 新项目首次接入建议

第一次接入一个项目时，优先选**行为保持重构**作为 target：不需要 NEEDS_HUMAN 批准，
可以先跑通整条流水线（spec → model → proof → oracle → differential → gate），
再决定是否做有行为变更的修复。

## 真实 Java 验证（JDK 可用时，优先于 Python 移植）

1. **检测 JDK**：`JAVA_HOME` → `Get-Command javac` → `~/.local/jdk-*`（本机的 Temurin 17 装在
   `C:\Users\WaterZhong\.local\jdk-17.0.21.1+2`）。没有则用 `tools/install-jdk.ps1` 安装（带 SHA-256 校验）。
2. **编译必须带 `-encoding UTF-8`**：本机 javac 默认 cp1252，源码里的中文注释会直接报
   `unmappable character` 错误。这是最容易踩的坑。
3. **注意 package**：若检查类声明了 `package`，运行要用全限定类名
   （如 `com.shashi.check.DifferentialCheck`），否则 `ClassNotFoundException`。
4. **与 oracle 逐字节比对**：`lean --run oracle.lean` 的输出与 Java 检查类输出分别落盘，
   trim + 去 `\r` 后比较；不一致即 throw，打印两边全文。
5. **全量编译**：用 `-source 17 -target 17 -cp <libs> -d <out>` 编译被测项目所有 `.java`，
   依赖 jar 放在 target 的 `libs/` 目录，让门禁自包含。
6. **降级路径**：只有 JDK 不存在时才回退到 Python 移植，并明确打印
   `NOT real Java execution`，不得冒充验证通过。

## 无工具链时的降级门禁

若目标环境没有 `java` / `mvn`，不要假装跑过 Java。可行的替代组合：

1. Python 忠实移植被测逻辑，明确标注"不是真 Java 执行"。
2. 增加**静态源码形状检查**（`tests/source_shape_check.py`）：用正则/归一化空白断言源码
   包含已证明的关键结构（如 `int cartQuantity = 0;`、`yyyyMMddHHmmss`），且不包含旧结构。
   这不能替代编译，但能防止"证明过了、源码没改"或改错分支。
3. 把形状检查作为门禁最后一步；有 JDK 后再换成 `javac` + 真实差分执行。

**Windows 坑**：Python 脚本 `print` 中文在 cp1252 终端会抛 `UnicodeEncodeError`。
在脚本开头加 `sys.stdout.reconfigure(encoding="utf-8")`，或在调用前设 `$env:PYTHONIOENCODING='utf-8'`。

## 注意
- 差分测试继承模型可信度；模型错了，测试也会"一致地错"。模型必须评审。
- 随机测试不能替代证明：证明覆盖规约内的所有输入，差分覆盖实现与模型的一致性，两者互补。
- 不一致不要静默吞掉，记录为人工确认项。
- 固定用例表要覆盖"无行/有行"、"刚好满库存/超库存"等分支边界，否则差分测试看似通过却没走到关键分支。