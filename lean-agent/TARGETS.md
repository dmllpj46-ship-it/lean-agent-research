# Target 注册表

| target-id | 被测模块 | 来源 | 状态 | 门禁 |
| --- | --- | --- | --- | --- |
| `onlinebookstore` | `StoreUtil.updateCartItems` | `shashirajraja/onlinebookstore` @ `58c7929`，本地 `projects/onlinebookstore/` | add/remove 两处子串缺陷均修复；42 用例差分；Tomcat 9 容器验证 200 | ✅ 5/5 + Maven war + 容器 |
| `shopping-cart` | `CartServiceImpl.addProductToCart`、`IDUtil.generateId/generateTransId` | `shashirajraja/shopping-cart` @ `30fcead`，本地 `projects/shopping-cart/` | 已落地 2 处缺陷修复；依赖升级待下一轮 | ✅ 5/5（含真实 javac 差分 + 37 文件全量编译）|

## 接入新 target

1. 在 `targets/` 下建目录，`从 templates/` 复制模板。
2. 按 `skills/formal-refactor-workflow/SKILL.md` 的清单逐步完成。
3. 跑通该 target 的 `ci/verify.ps1` 后，在这里登记状态。

## 状态说明

- ✅ 表示 `ci/verify.ps1` 输出 `ALL CHECKS PASSED`
- ⚠ 表示有未决项或门禁未全绿
- ⏸ 表示暂停 / 待人工确认