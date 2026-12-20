---
name: java-verification-tooling
description: 为 Java 代码选择并路由正确的形式化/验证工具（KeY+JML、TLA+/TLC、Dafny、Lean 参考模型、jqwik 属性测试）。当用户问"Java 怎么做形式化验证""该用哪个工具""这个并发 bug 怎么查""要不要用 Lean 验证 Java"时使用。
---

# Java 形式化验证工具选型

## 核心事实
Lean 没有成熟的 Java 前端 / 语义，不能直接验证 Java 源码。Aeneas 对接 Rust，AWS Cedar 的生产实现也是 Rust。因此"用 Lean 证明 Java"要先转成"Lean 参考模型 + 差分测试"。

## 决策表

| 目标 | 首选工具 | 说明 |
| --- | --- | --- |
| 证明某个 Java 方法符合 JML 规格 | KeY + JML | 演绎验证，支持自动 + 交互；适合方法级功能正确性 |
| 并发 / 协议 / 状态机穷举，找没想到的执行顺序 | TLA+ / TLC | 模型检查，枚举所有可达状态（如两线程同时通过检查导致 -1） |
| 重写核心逻辑并直接产出可验证代码 | Dafny | 规格内嵌在代码里 |
| 给老代码建"黄金标准"并守住重构 | Lean 参考模型 + 差分测试 | Cedar 模式：模型约 1/10 代码量，证明性质，再用随机输入对齐实现 |
| Java 属性 / 差分测试 | jqwik（或 QuickTheories） | 生成输入，对比旧 / 新实现与模型 |

## 步骤
1. 明确要守的是什么：功能正确性 → KeY；并发 / 协议 → TLA+；黄金参考 → Lean；回归防护 → jqwik。
2. 组合使用而非二选一：TLA+ 查协议，KeY 查方法，Lean 做参考模型。
3. 调用任何工具前先读 `--help` / 官方文档，不要凭记忆编 flags。
4. 把验证结果落成可重复命令，供 CI 使用。

## 本机 JDK 与编译要点

- 已安装 Temurin JDK 17.0.21.1：`C:\Users\WaterZhong\.local\jdk-17.0.21.1+2`（无需管理员，ZIP 解压）。
- 已配置**用户级** `JAVA_HOME` + `PATH`；新终端可直接用 `java`/`javac`。当前已运行中的 harness 进程仍持有旧 env（`JAVA_HOME` 不可见）；已在 `~/.local/bin` 放 shim 让当前会话的 `java`/`javac` 可用。门禁检测时先扫描 `~/.local/jdk-*` 真实目录，避免误选 shim 的父目录。
- 安装脚本：`tools/install-jdk.ps1`（Adoptium API + SHA-256 + 解压）。
- Maven 3.10.3 装在 `~/.local/apache-maven-3.10.3`，`~/.local/bin/mvn.cmd` shim 内显式设置 `JAVA_HOME`；`mvn -B -q -DskipTests package` 验证 war 打包。
- `javac` 在本机默认 cp1252，编译含中文的源码必须加 `-encoding UTF-8`。
- 编译目标按项目实际设置；当前两个 target 已升到 Java 17，用 `-source 17 -target 17`（或 `--release 17`）。
- 依赖 jar 按坐标从 `repo1.maven.org/maven2/<group 路径>/<artifact>/<version>/...jar` 下载。
- MySQL 驱动常只以字符串出现在配置里（如 `db.driverName`），编译期未必需要该 jar。

## 注意
- 形式化验证只覆盖语义正确性，不覆盖性能、可用性、IO / 配置副作用。
- 工具引入成本要和使用范围匹配：只用于高价值、小而易错的核心。