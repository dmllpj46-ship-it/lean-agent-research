# 交付报告：onlinebookstore

日期：2026-12-20
目标：`StoreUtil.updateCartItems` 的 items 字符串追加逻辑（先行为保持抽取，再经用户批准修复子串缺陷）
门禁：✅ 5/5；Maven war 构建通过

## 已证明

| 定理 | 含义 | 内核检查 |
| --- | --- | --- |
| `addItem_none` / `addItem_empty` | null / 空 items 直接设为 id | 通过 |
| `addItem_keeps_when_contains` | 已包含时不改动 | 通过 |
| `addItem_grows` | 成功追加时字符串变长 | 通过 |
| `substring_false_positive` / `addItem_substring_defect` | 证明 `contains` 子串缺陷：`"book10"` 会误判包含 `"book1"` | 通过 |
| `helper_matches_inline` | 抽取的 helper 与内联逻辑语义一致 | 通过 |
| `hasItemExact_substring_false` / `hasItemExact_exact_true` | 精确 token 匹配正确区分 `book10` 与 `book1` | 通过 |
| `addItemFixed_fixes_defect` / `addItemFixed_keeps_exact` | 修复后 `book10` 能正确追加 `book1`，已有 token 不重复 | 通过 |
| `addItemFixed_grows` / `addItemFixed_eq_addItem_of_same_membership` | 修复后仍单调增长；成员判断一致时修复前后完全相同（变更范围证明） | 通过 |

## 差分测试

42 个用例（7 种 items × 3 种 id × add/remove 两分支）。修复前差分恰好报出 1 处变更（case 12：book10|book1），修复后 A 分支 21/21 一致；R 分支 21/21 一致。`StoreUtilDifferentialCheck.java` **直接调用生产代码**
`StoreUtil.addItemToItems`，而非移植实现——这补足了第一个 target 留下的"差分未直接调用生产类"缺口。

```
[1/5] kernel-check all Lean models
[2/5] compile oleans for import
[3/5] differential test
  REAL JAVA DIFFERENTIAL PASS
[4/5] source shape check
SOURCE SHAPE PASS
[5/5] full project compile + report
  FULL PROJECT COMPILE PASS (34 files)
ALL CHECKS PASSED
```

## 真实容器验证（新增）

MySQL 8.0（3307）+ Tomcat 9（8081）容器，注入测试用 properties（不改源码）；
首页 HTTP 200，页面含登录入口，日志无 SEVERE/Exception。Maven war 重新构建通过。

## 未决项

- 无 `sorry` / `admit` / `axiom`。
- 未建模：HttpSession / PrintWriter 副作用、`updateCartItems` 的 remove 分支。
- 已知子串缺陷 `book10`/`book1` 已修复，用户于 2026-12-20 批准该行为变更。
- 已安装 Maven 3.10.3，`mvn -B -q -DskipTests package` 生成 `onlinebookstore.war`（5.9 MB）；`javac` 全量编译 34 文件通过。

## 需人工确认（NEEDS_HUMAN）

无。行为变更已由用户于 2026-12-20 批准。

## 变更文件

```
targets/onlinebookstore/{README.md,report.md}
targets/onlinebookstore/specs/storeutil.md
targets/onlinebookstore/models/storeutil.lean
targets/onlinebookstore/tests/{oracle.lean,StoreUtilDifferentialCheck.java,differential.py,source_shape_check.py}
targets/onlinebookstore/libs/*.jar
targets/onlinebookstore/ci/verify.ps1
projects/onlinebookstore/src/main/java/com/bittercode/util/StoreUtil.java  （已改：抽取 helper）
```

## 门禁状态

技术门禁：可进 CI。剩余风险：remove 分支子串误伤已修复（精确 token 删除）并容器复验；会话副作用未建模；子串缺陷待单独决策；未迁 jakarta.servlet（webapp-runner 只支持 Tomcat 9/javax，故升到 javax.servlet-api 4.0.1）；未做真实容器部署验证。