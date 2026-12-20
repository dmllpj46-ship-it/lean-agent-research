---
name: dependency-upgrade-with-gate
description: 用形式化验证护栏（Lean 模型 + 差分测试 + 编译门禁）安全地升级遗留项目的过时依赖。当用户要升级 outdated library、做 javax→jakarta 迁移、替换废弃的坐标（mysql-connector-java、com.sun.mail 等）、或问"依赖升级怎么保证不改坏现网"时使用。
---

# 带护栏的依赖升级

## 何时用
- 遗留项目依赖过时，需要升级但不能破坏现网行为
- 命名空间迁移（javax → jakarta）、坐标改名、实现包迁移
- 任何"升级一堆库并希望行为不变"的场景

## 核心原则

**先把护栏立起来，再动依赖；每动一步就跑一次门禁。**
形式化模型锁定的是"业务逻辑行为"，依赖升级锁定的是"编译与构建能过"，
两者互补：模型证明保证语义不回归，编译/打包保证技术栈可用。

## 升级前必做的四项侦察

1. **分清用没用**：扫描源码 import。声明但没 import 的依赖先删
   （实战：`jaxws-api`、`commons-codec` 从未使用）。
2. **查遮蔽 jar**：`WEB-INF/lib/*.jar` 会覆盖 Maven 依赖，且版本常更老。
   实战发现 `mysql-connector-java-5.1.12` 遮蔽了 pom 声明的 8.0.33——必须先清掉。
3. **看 `<release>` 标签还是最新稳定版**：Maven metadata 的 `<release>` 可能是
   milestone（如 `6.2.0-M2`、`4.0.0-beta-5`）；取最后一个纯数字版本才是稳定版。
   注意日历式版本号（mysql-connector-j 的 `26.10.0`），别盲目取最大号。
4. **先查运行时约束，再决定命名空间迁移**：这是最容易翻车的一步。
   实战：`webapp-runner` 最高只到 9.0.x（Tomcat 9 / javax），没有 Jakarta 版本，
   所以 onlinebookstore 不能迁 jakarta.servlet，只能升到 javax.servlet-api 4.0.1；
   而 shopping-cart 没有这个约束，才做了 jakarta.servlet 6.1.0 迁移。

## 执行顺序

1. 删未使用依赖与遮蔽 jar。
2. 升级维护者已废弃的坐标（保留类名的连续性）。
3. 升级插件（compiler / war / dependency）并把编译目标提到受支持 JDK。
4. 最后处理命名空间迁移（只在运行时约束允许时做）。
5. 每一步后运行 target 的 `ci/verify.ps1`。

## 验证阶梯（逐级增强，不要跳级）

1. `javac -encoding UTF-8 -cp <libs> -d <out>` 全量编译 —— 最快发现 import/API 断裂。
2. target 门禁的 Lean 内核证明 + 真实 Java 差分 —— 确认业务语义没回归。
3. `mvn -B -q -DskipTests package` —— 验证依赖解析、war 打包、插件配置。
4. 真实容器部署（Tomcat 10.1+ for Jakarta / Tomcat 9 for javax）—— 唯一能验证运行时行为的方式，
   门禁不能替代。

## 关键教训：Java 编译通过不等于 JSP 能编译

javax → jakarta 迁移时，只替换 `src/**/*.java` 的 import 是不够的：
JSP 的 `<%@ page import="javax.servlet.ServletOutputStream" %>` 也在 import 清单里。
实战结果：`javac` 全量编译通过、`mvn package` 成功、war 部署成功，
但访问首页返回 500（Jasper：Only a type can be imported... resolves to a package）。
**必须把 JSP/模板文件一起扫一遍，并用真实容器跑一次 HTTP 200 才算验证完成。**

## 实战经验（windows 本机）

- `javac` 默认 cp1252，源码含中文必须 `-encoding UTF-8`；pom 里写
  `<project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>`。
- 用 `<maven.compiler.release>17</maven.compiler.release>` 而不是 source/target，更严格。
- 本机 Maven 装在 `~/.local/apache-maven-3.10.3`，`~/.local/bin/mvn.cmd` shim 里
  显式设置 `JAVA_HOME`（当前会话环境块不会自动更新）。
- 门禁 target 的 `libs/` 要随依赖一起更新，否则编译用的是旧 jar，验证会假绿。

## 输出

- 升级了什么、保留了什么、为什么（尤其"没迁 jakarta"这类决策要写明运行时原因）
- 每一步的门禁结果
- 剩余未验证项（通常是真实容器部署）