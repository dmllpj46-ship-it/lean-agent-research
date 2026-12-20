> **更新 2026-12-20**：本审计中的升级项已全部执行。结果见各 target 的 `report.md`。
> shopping-cart 完成 javax→jakarta 迁移；onlinebookstore 因 webapp-runner 只支持 Tomcat 9/javax，保留 javax.servlet-api 并升到 4.0.1。

# shopping-cart 依赖过时分析

## 元信息

- 项目：`shashirajraja/shopping-cart`（用户主页下选中的 Java 项目）
- 本地路径：`lean-agent-research/projects/shopping-cart/`
- 版本：commit `30fcead`，2023-10-22，浅克隆；已按仓库根 `AGENTS.md` 要求移除 `origin` remote（只读克隆，未 push）
- 分析日期：2026-12-20
- 版本数据来源：Maven Central `repo1.maven.org/maven2/.../maven-metadata.xml`，取 `<release>` 标签或最新纯数字稳定版（排除 M/Beta/RC/alpha）

## 结论摘要

该项目是一个典型的**老式 JSP/Servlet + JDBC 电商 Demo**：`pom.xml` 声明 6 个依赖，但实际只用到其中 4 个；另有 3 个手工放置的 `WEB-INF/lib/*.jar` 与 Maven 依赖重复且版本更旧。核心风险不在"某个库差几个小版本"，而在**三条已废弃的技术线叠加**：

1. `javax.servlet` → `jakarta.servlet` 命名空间断裂（需要 Tomcat 8.0 → 10.1+）
2. `mysql:mysql-connector-java` → `com.mysql:mysql-connector-j` 坐标改名
3. `com.sun.mail` → `org.eclipse.angus` 实现坐标迁移

同时编译目标仍为 Java 8（已 EOL），且 `pom.xml` **没有任何测试依赖**——没有 JUnit、没有测试目录，这正是引入形式化护栏的理由。

## 依赖清单

| 依赖 | 声明版本 | Maven Central 最新稳定 | 判定 | 源码实际使用 | 风险 |
| --- | --- | --- | --- | --- | --- |
| `javax.servlet:javax.servlet-api` | 3.1.0 | 旧线 4.0.1；现代 `jakarta.servlet:jakarta.servlet-api` 6.1.0 | 严重过时 + 命名空间废弃 | **大量使用**：12 个 Servlet 类、约 45 处 import | 高 |
| `mysql:mysql-connector-java` | 8.0.33 | 旧坐标止于 8.0.33；新坐标 `com.mysql:mysql-connector-j` 最新 26.10.0 | 坐标已废弃 | 通过 `db.driverName=com.mysql.cj.jdbc.Driver` 间接使用 | 高 |
| `jakarta.mail:jakarta.mail-api` | 2.1.1 | 2.1.5（`<release>` 已到 2.2.0-M1） |小幅落后 | 使用：`JavaMailUtil`、`MailMessage`、`TestMail` | 低 |
| `com.sun.mail:jakarta.mail` | 2.0.1 | 2.0.2；实现已迁至 `org.eclipse.angus:angus-mail` 2.0.5 | 实现坐标废弃 | 使用（同上） | 中 |
| `javax.xml.ws:jaxws-api` | 2.3.1 | 旧线 2.3.1；现代 `jakarta.xml.ws:jakarta.xml.ws-api` 4.0.3 | 过时 | **未使用**（源码无 `javax.xml.ws` import） | 可直接删 |
| `commons-codec:commons-codec` | 1.15 | 1.23.0 | 落后 | **未使用**（源码无任何 import） | 可直接删 |
| `maven-compiler-plugin` | 3.8.1 | 3.16.0 | 过时 | 构建插件 | 中 |
| `maven-war-plugin` | 3.2.3 | 3.5.1 | 过时 | 构建插件 | 低 |
| Java `source` / `target` | 1.8 | — | EOL（2026 年） | 全局 | 高 |
| `WebContent/WEB-INF/lib/*.jar` | `mysql-connector-java-5.1.12-bin.jar`、`javax.mail.jar`、`activation.jar` | — | 手工 jar，与 Maven 依赖重复且更旧 | 部署时可能遮蔽 Maven 版本 | 高 |

> 注：`com.mysql:mysql-connector-j` 的 `26.10.0` 采用日历式版本号；若需长期支持线，应评估 8.4.x LTS / 9.x 而非盲目取最大号。

## 关键风险详解

### 1. Servlet 命名空间断裂（最高优先级）

12 个类使用 `@WebServlet`、`HttpServletRequest`、`HttpSession`、`RequestDispatcher`、`Part`、`MultipartConfig` 等。从 `javax.servlet-api 3.1.0`（Servlet 3.1，2013）迁移到 `jakarta.servlet-api 6.x` 意味着：

- 所有 `javax.servlet.*` import 改为 `jakarta.servlet.*`
- 运行容器从 Tomcat 8.0/9 升级到 Tomcat 10.1+
- `web.xml`（若存在）的 schema 版本需同步
- 这是**机械但大面积**的改动——正是"行为必须不变"的重构，适合用差分/特征测试守住

### 2. 手工 jar 与 Maven 依赖冲突

`WEB-INF/lib` 里的 `mysql-connector-java-5.1.12-bin.jar`（约 2012 年）比 `pom.xml` 声明的 8.0.33 老得多。Servlet 容器在运行时可能优先加载 `WEB-INF/lib`，导致 Maven 声明形同虚设、出现 `NoSuchMethodError` 类问题。必须先清理再谈升级。

### 3. 无测试基线

`pom.xml` 无 `<dependencies>` 中的测试作用域依赖，仓库也无 `src/test`。当前"正确性"完全依赖人工验证。任何依赖升级或重构都需要先建立**特征测试**锁定现有行为。

### 4. 与形式化重构的衔接

按 `lean-agent/AGENTS.md`，建议选以下小块做首个 Lean POC，而不是碰 Servlet/JSP 层：

- **`CartServiceImpl.addProductToCart`**：已有清晰的业务不变量——购物车数量不应超过可用库存，差额记入 `DemandBean`。可写成 Lean 模型并证明 `cartQty ≤ availableQty` 与 `demandQty = requested − available`。
- **`IDUtil.generateId()` / `generateTransId()`**：用 `SimpleDateFormat("yyyyMMddhhmmss")`，`hh` 是 12 小时制（应为 `HH`），上午/下午可能生成相同 ID——这是一个可建模的碰撞缺陷。
- 这两处都是**纯逻辑、无 IO 依赖**，符合"小而易错、高价值"的选型标准。

## 建议的升级顺序

1. **先建护栏**：为上述纯逻辑写特征测试 + Lean 参考模型与证明，锁定当前可接受行为。
2. **删无用依赖**：移除 `jaxws-api`、`commons-codec`，清理 `WEB-INF/lib` 三个手工 jar。
3. **数据库驱动**：`mysql:mysql-connector-java` → `com.mysql:mysql-connector-j`，确认 `com.mysql.cj.jdbc.Driver` 仍可用。
4. **邮件栈**：`com.sun.mail:jakarta.mail` → `org.eclipse.angus:angus-mail`，`jakarta.mail-api` 升到 2.1.5。
5. **Servlet 大迁移**：`javax.servlet` → `jakarta.servlet 6.1.0`，容器升到 Tomcat 10.1+，配合差分测试验证行为一致。
6. **构建插件与 JDK**：compiler 3.16.0、war 3.5.1，编译目标从 1.8 提到 17/21；最后再评估代码现代化。

## 核实方法与不确定性

- 版本数据来自 Maven Central 元数据，而非 `mvn versions:display-dependency-updates`（本机当前无 `mvn`/`java` 在 PATH，未执行实际构建验证）。
- "未使用"结论基于对 `src/**/*.java` 的 import 扫描；反射调用或 JSP 中的隐式使用未覆盖，升级前建议再搜一遍 `WebContent/**/*.jsp`。
- `26.10.0` 是新坐标的日历版本号；是否与当前代码兼容需实测。
- 本报告只分析**声明的依赖**，未审计传递依赖（transitive dependencies）。