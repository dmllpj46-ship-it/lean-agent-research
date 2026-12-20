# Lean 形式化重构 Agent（通用）

基于 Lean 4 的**通用**形式化验证代理，用于代码重构过程中守住现网业务连续性。
核心模式来自 AWS Cedar：可执行小参考模型 + 内核证明 + 差分测试。

## 入口

- `AGENTS.md` — 通用 agent 定义（身份 / 硬规则 / 工作流 / 工具路由 / 输出格式）
- `TARGETS.md` — 已接入 target 注册表与状态
- `selfcheck.ps1` — 结构自检 + 跑所有 target 门禁

## 目录

- `templates/` — 8 个可复制的起手模板（spec / model / oracle / differential / source-shape / gate / report）
- `skills/` — 6 个通用技能
  - `formal-refactor-workflow/` — 端到端编排与接入新 target（**入口 skill**）
  - `lean-proof-verification/` — 写 / 检查 Lean 证明
  - `spec-extraction/` — 从遗留代码抽取规约
  - `java-verification-tooling/` — Java 形式化工具选型
  - `differential-testing/` — 差分 / 属性测试与 CI 门禁
  - `dependency-upgrade-with-gate/` — 带形式化护栏的依赖升级
- `targets/<id>/` — 每个目标一份完整、可独立运行的产物

## 用法

```powershell
& ./selfcheck.ps1                       # 结构自检 + 所有 target 门禁
& ./targets/shopping-cart/ci/verify.ps1  # 只跑某个 target
```

## 环境

本机 Windows；Lean 4.36.0 / lake 5.0.0 可用；Temurin JDK 17.0.21.1 装在 `~/.local/jdk-17.0.21.1+2`，已设**用户级** `JAVA_HOME` 并把 `bin` 加入用户 `PATH`（新开终端即可用 `java`/`javac`；另在 `~/.local/bin` 放了 `java.cmd`/`javac.cmd`/`jar.cmd`/`javadoc.cmd` shim，让**当前会话**的 shell 也能直接调用；门禁扫描真实 JDK 目录，不受 shim 影响）。
门禁优先用真实 `javac` + `DifferentialCheck.java` 与 Lean oracle 逐字节比对，并全量编译被测项目；没有 JDK 时才回退到 Python 移植并明确标注。

按仓库根 `AGENTS.md`：不得联网 push / 发布；路径用正斜杠绝对路径。