# CHECKPOINT — lean-agent-research

> 更新时间：2026-12-20
> 最新提交：`50b372e`（`main` ↔ `origin/main`）
> 仓库：https://github.com/dmllpj46-ship-it/lean-agent-research （public，MIT）
> 本地路径：`C:\Users\WaterZhong\REPOS-LOCAL\local-test\lean-agent-research`

## 一句话现状

通用的、基于 Lean 4 的形式化验证重构 Agent 已完成，并在 2 个 Java target 上端到端验证：

- `lean-agent/`：**6 个 skills / 8 个 templates / 2 个 targets**
- 两个 target 门禁全绿（Lean 内核证明 + 真实 Java 差分 + 源码形状 + 全量编译）
- 两个项目 `mvn package` 成功、真实容器部署 HTTP 200
- **没有待批准的行为变更**；剩余只是有意保留的模型边界与一个残留架构风险

## 环境（本机，Windows）

| 项 | 值 |
| --- | --- |
| Shell | 工具 shell 是 **pwsh**（不是 bash）；路径用正斜杠或转义反斜杠 |
| Lean | 4.36.0（winget 安装，已在 PATH），lake 5.0.0 |
| JDK | Temurin 17.0.21.1，`~/.local/jdk-17.0.21.1+2`；用户级 `JAVA_HOME`+`PATH`，另有 `~/.local/bin/{java,javac,jar,javadoc}.cmd` shim |
| Maven | 3.10.3，`~/.local/apache-maven-3.10.3`；`~/.local/bin/mvn.cmd` shim（内显式设 `JAVA_HOME`） |
| Docker | Docker Desktop（CLI 29.8.2）。daemon 未起时启动 `%LOCALAPPDATA%\Programs\DockerDesktop\Docker Desktop.exe` |

注意：已在运行的旧进程 env 块里可能看不到 `JAVA_HOME`；用 shim 或在命令里显式重建 env。
门禁会自动先扫描 `~/.local/jdk-*` 真实目录（避免命中 shim 的父目录）。

### 容器验证（临时状态，重启后可能需重建）

- 镜像：`mysql:8.0`、`tomcat:10.1-jdk17`、`tomcat:9-jdk17`
- 容器：`cart-mysql`(3306)、`book-mysql`(3307)、`cart-tomcat`(8080)、`book-tomcat`(8081)
- 测试 war 注入用 properties 在 `%TEMP%\opencode\deploy\`（指向 `host.docker.internal`），**不改源码配置**
- 复现：patch war（`%TEMP%\opencode\deploy\patch_war.py`）→ `docker run` → `Invoke-WebRequest http://localhost:8080/` 与 `:8081/` 断言 200

## 目录结构

```
lean-agent-research/
├─ README.md / LICENSE / CHECKPOINT.md
├─ lean-formal-verification-analysis.md
├─ lean-agent/
│  ├─ AGENTS.md            通用 Agent 定义（入口）
│  ├─ README.md / TARGETS.md / selfcheck.ps1
│  ├─ tools/{new-target.ps1, install-jdk.ps1}
│  ├─ templates/           8 个模板
│  ├─ skills/              6 个 skills
│  └─ targets/{shopping-cart, onlinebookstore}/{specs,models,tests,ci,libs,report.md}
└─ projects/{shopping-cart, onlinebookstore}/   （第三方 demo 副本，已应用重构）
```

## 如何运行验证

```powershell
cd C:\Users\WaterZhong\REPOS-LOCAL\local-test\lean-agent-research\lean-agent
& ./selfcheck.ps1                               # 结构自检 + 全部 target 门禁
& ./targets/shopping-cart/ci/verify.ps1
& ./targets/onlinebookstore/ci/verify.ps1
```

门禁 5 步：内核检查 → 编译 olean → 真实 Java 差分（无 JDK 才回退 Python）→ 源码形状检查 → 全量编译 + 报告存在。

```powershell
cd ..\projects\shopping-cart; mvn -B -q -DskipTests package
cd ..\onlinebookstore;        mvn -B -q -DskipTests package
```

## 已完成工作

### Target: shopping-cart（commit `30fcead` 上游 + 本地修改）

- **缺陷修复（3 处，均已批准）**：
  1. `addProductToCart` 无购物车行时丢弃请求 → 按 0 处理并走 insert；定理 `legacy_equals_fixed_when_row_exists` 等
  2. `IDUtil` 的 `hh` → `HH`；定理 `id_collision_12` / `key24_injective`
  3. 跨用户超卖 → SQL 原子守卫 `pquantity >= ?` + 先扣库存后写订单；定理 `atomic_no_oversell` / `guardedSell_*`
- **Lean 模型**：`models/cart.lean`、`models/idutil.lean`、`models/concurrency.lean`
- **依赖升级**：`jakarta.servlet-api 6.1.0`（含 10 个 JSP 的 import）、`mysql-connector-j 9.6.0`、`angus-mail 2.0.5`、JDK 17、删 2 个未用依赖与 3 个 WEB-INF/lib 遮蔽 jar
- **差分**：A 分支 9 用例 + S 分支 25 用例，调用生产 `ProductServiceImpl.canSell`
- **容器**：Tomcat 10.1 + MySQL，HTTP 200；Maven war 7.7 MB

### Target: onlinebookstore（commit `58c7929` 上游 + 本地修改）

- **字符串集合逻辑**：`StoreUtil.addItemToItems` / `removeItemFromItems`（从 `updateCartItems` 抽取）
  - 修复 add 式子串缺陷（`book10` 不再误判含 `book1`）与 remove 式子串缺陷（`book1,book10` 删 `book1` 得 `book10`）
- **Lean 模型**：`models/storeutil.lean`（`addItemFixed_*`、`removeItemFixed_*`、`removeItem_substring_defect` 等）
- **差分**：42 用例（A=21 / R=21），直接调用生产 helper
- **依赖升级**：postgres `42.7.15`、`mysql-connector-j 9.6.0`、`javax.servlet-api 4.0.1`（**未迁 jakarta**：webapp-runner 只支持 Tomcat 9/javax）、插件、JDK 17
- **容器**：Tomcat 9 + MySQL，HTTP 200；Maven war 5.9 MB

## 有意保留的边界 / 残留风险（非阻塞）

- **多商品订单非单事务**：`paymentSuccess` 某件扣减失败时，前面商品已扣减（需引入事务管理器，属架构变更）
- **未建模**：SQL 异常、邮件发送、status 文案、`HttpSession` 副作用
- `onlinebookstore` 上游无 LICENSE 文件，仅作 demo 引用（README 已注明）
- 根 `local-test/AGENTS.md` 原禁止联网发布；用户已明确授权**仅** `lean-agent-research` 子目录推送到 GitHub。其他目录仍不应推送（该规则未改）
- 容器与 `%TEMP%\opencode\deploy` 是临时状态

## 给下一个 Agent 的继续指引

1. 先读 `lean-agent/AGENTS.md`、`TARGETS.md`；入口 skill 是 `formal-refactor-workflow`。
2. 任何改动后跑 `& ./selfcheck.ps1`。行为变更必须先获人工批准（NEEDS_HUMAN 规则）。
3. 接新 target：
   `& ./tools/new-target.ps1 -TargetId <id> -Module <module> -Prefix <P> -JavaMainClass <class>`
   然后按 `formal-refactor-workflow` 的清单做。
4. 可选后续：
   - 给 shopping-cart 多商品下单引入事务（当前已记录为残留风险）
   - 把两个 project 的其余模块纳入 target
   - 把 6 个 skill 迁移到机器级 `~/.agents/skills`
5. 提交前检查 `git status --short`；推送沿用 `gh` 已登录的 `dmllpj46-ship-it`。

## 本次会话关键教训（已固化到 skills）

- 编译通过 ≠ JSP 能编译：Jakarta 迁移漏 JSP import 会运行时 500（`dependency-upgrade-with-gate`）
- `javac` 本机默认 cp1252，含中文源码必须 `-encoding UTF-8`
- 先模型后源码跑差分可得精确变更影响面，再改 Java 到零差异（`differential-testing`）
- 并发修复用 SQL 原子守卫，不是 Java 层 check-then-act（`formal-refactor-workflow`）
- 门禁检测优先扫描真实 JDK 目录，避免误选 PATH shim
- `decide` 对 `String.contains` 会卡 Classical，用 `native_decide`；`List.product` 不可用改 `flatMap`