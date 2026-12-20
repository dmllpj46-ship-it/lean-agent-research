# lean-agent-research

基于 Lean 4 的形式化验证重构 Agent 研究与实践样例。

## 内容

- `lean-agent/` — 通用 Agent 定义（`AGENTS.md`）、6 个 skills、8 个 templates、2 个 worked targets
  - `targets/shopping-cart/` — 购物车业务逻辑的 Lean 模型、证明、差分门禁
  - `targets/onlinebookstore/` — 字符串集合逻辑的 Lean 模型、证明、差分门禁
  - `tools/` — `new-target.ps1`（脚手架）、`install-jdk.ps1`
- [`slides/lean-agent-intro.pptx`](./slides/lean-agent-intro.pptx) — 项目介绍幻灯片（17 页）：为什么要用 Lean 支持重构、lean-agent 的能力与工作流、两个 target 的实战结果
- `lean-formal-verification-analysis.md` — Lean 官网与场景研究
- `projects/` — 演示用第三方 Java 项目（见下）

## 快速验证

环境：Windows + Lean 4 + JDK 17 + Maven（本机路径见 `lean-agent/README.md`）。

```powershell
& ./lean-agent/selfcheck.ps1
```

## License

本仓库原创内容采用 **MIT License**，见 [LICENSE](./LICENSE)。

## 第三方项目与许可声明

以下项目为演示用途收录，均为上游项目的**修改副本**（已应用本仓库中的重构、依赖升级与缺陷修复）：

| 目录 | 上游来源 | 许可证 | 说明 |
| --- | --- | --- | --- |
| `projects/shopping-cart` | [shashirajraja/shopping-cart](https://github.com/shashirajraja/shopping-cart) | Apache License 2.0（见该目录 `LICENSE`） | 已修改：修复 3 处缺陷、升级依赖、Jakarta 迁移 |
| `projects/onlinebookstore` | [shashirajraja/onlinebookstore](https://github.com/shashirajraja/onlinebookstore) | 上游未提供 LICENSE 文件 | 仅作 demo 参考收录；如权利人要求可移除 |

第三方项目不适用本仓库的 MIT 许可，其权利归各自作者所有。