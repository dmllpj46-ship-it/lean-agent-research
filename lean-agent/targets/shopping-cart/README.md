# target: shopping-cart

- 来源：`shashirajraja/shopping-cart` @ `30fcead`（本地 `projects/shopping-cart/`，已移除 origin）
- 被测模块：`CartServiceImpl.addProductToCart`、`IDUtil.generateId/generateTransId`
- 状态：已落地 2 处缺陷修复；真实 Java 差分与全量编译通过；依赖升级待下一轮

## 结构

- `dependency-audit.md` — 过时依赖分析
- `specs/cart.md`、`specs/idutil.md` — 规约与来源标签
- `models/cart.lean`、`models/idutil.lean` — Lean 参考模型 + 10 条内核证明
- `tests/` — oracle / 差分 / 源码形状检查 / DifferentialCheck.java
- `libs/` — 编译所需 jar（自包含）
- `ci/verify.ps1` — 一键 5 步门禁
- `report.md` — 交付报告

## 运行

```powershell
powershell ci/verify.ps1
```