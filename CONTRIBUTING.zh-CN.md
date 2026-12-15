# 参与 VEDA 贡献

> [**English**](./CONTRIBUTING.md) | [**简体中文**](./CONTRIBUTING.zh-CN.md)

感谢你为 **`VEDA`** 贡献代码与文档！由于 VEDA 在严格的开源协议隔离边界下整合 [`VPlatform`](./components/VPlatform) 与 [`CI-VeriCore`](./components/CI-VeriCore)，发起 Pull Request 前请先阅读 [AGENT.zh-CN.md](./AGENT.zh-CN.md) 与 [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md)。

---

## 1. 仓库职责边界

- **工作台微内核 / UI 面板 / 高版本私有运行时改动**请优先提交至上游 [`VPlatform`](https://github.com/HaroldZ32/VPlatform)。
- **RTL Lint 规则 / 原生 LSP / Tier-3 Auto-Formal / `.libdb` / `.vcilm` 改动**请优先提交至上游 [`CI-VeriCore`](https://github.com/HaroldZ32/CI-VeriCore)。
- **VEDA** 仅负责集成器清单（`manifests/`）、编排脚本（`bin/veda`、`scripts/`）、净室 MIT 桥接适配器（`tools/wrappers/`）、Profile 配置（`configs/`）、品牌图标（`assets/logo/`）、CI/发版流水线与中英双语文档（`README*.md`、`docs/{en,zh-CN}/`）。
- **严禁在 VEDA 的 PR 中直接修改 `components/VPlatform` 或 `components/CI-VeriCore` 内部文件**——上游提交落地后请通过独立的子模块 SHA 升级 PR 同步至 VEDA。

---

## 2. 分支与 Pull Request 工作流

1. 从 `dev` 切出工作分支（严禁直接向 `main` 或 `dev` 提交改动）：
   ```bash
   git switch dev && git pull --ff-only
   git switch -c feat/my-change
   ```
2. 提交信息严格遵守 Conventional Commits（`feat(...)`、`fix(...)`、`docs(...)`、`chore(...)`、`ci(...)`、`test(...)`）。
3. 仅使用显式路径暂存文件（`git add <paths>`），严禁使用 `git add -A` 或 `git commit -a`。
4. 修改任何文档时务必保持英文与简体中文 1:1 严格同步。
5. 推送前运行全量本地门禁确保全绿：
   ```bash
   bash scripts/gates.sh --job all
   ```
6. 向 `dev` 发起 PR。共享分支永不重写已发布历史（严禁 `amend` / `rebase` / `force-push`）。

---

## 3. 净室卫生与许可合规检查单

- 严禁向 Git 提交厂商私有 RTL、`.lib`/`.libdb`、`.fsdb` 或商业闭源头文件与二进制。
- 严禁将任何 GPL/AGPL 工具标记为 `redistribute_in_default_bundle = true`。
- 在 `manifests/components.toml` 新增第三方增强工具时，必须绑定 `components/VPlatform` 或 `components/CI-VeriCore` 中真实存在的 `upstream_hook`，并声明 `coupling_mode = "os-subprocess"`。
