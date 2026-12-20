# target: onlinebookstore

- 来源：`shashirajraja/onlinebookstore` @ `58c7929`（本地 `projects/onlinebookstore/`，已移除 origin）
- 被测模块：`StoreUtil.updateCartItems` 中的 items 字符串追加逻辑
- 状态：已抽取 helper 并修复子串缺陷（用户批准）；真实 Java 差分、全量编译、Maven war 均通过

## 结构

- `specs/storeutil.md` — 规约与来源标签
- `models/storeutil.lean` — Lean 参考模型 + 7 条内核证明（含已知子串缺陷定理）
- `tests/` — oracle / 差分 / 源码形状检查 / 直接调用生产 helper 的 Java 检查类
- `libs/` — 编译依赖 jar（自包含）
- `ci/verify.ps1` — 5 步门禁
- `report.md` — 交付报告

## 运行

```powershell
powershell ci/verify.ps1
```