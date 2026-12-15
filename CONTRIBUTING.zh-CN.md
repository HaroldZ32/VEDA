# 参与 VEDA 贡献

> [**English**](./CONTRIBUTING.md) | [**简体中文**](./CONTRIBUTING.zh-CN.md)

感谢参与 **`VEDA`** 贡献！发起 Pull Request 前请先阅读 [AGENT.zh-CN.md](./AGENT.zh-CN.md) 与 [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md)。

---

## 1. 仓库职责边界

- **工作台 / `VEdit` / `ChipInsight` / `Schematic` / `Waveform` / `VCS` / 运行时改动**请优先提交至上游 [`VPlatform`](https://github.com/HaroldZ32/VPlatform)。
- **RTL Lint 规则 / 原生 LSP / Tier-3 Auto-Formal / `.libdb` / `.vcilm` 改动**请优先提交至上游 [`CI-VeriCore`](https://github.com/HaroldZ32/CI-VeriCore)。
- **VEDA** 负责套件清单（`manifests/`）、CLI 与打包脚本（`bin/veda`、`scripts/`）、波形桥接器（`tools/wrappers/`）、配置模板（`configs/`）、图标（`assets/logo/`）、CI 工作流与套件文档（`README*.md`、`docs/{en,zh-CN}/`）。
- **严禁在 VEDA 的 PR 中直接修改 `components/VPlatform` 或 `components/CI-VeriCore` 内部源码**——上游提交合入后请通过独立的子模块 SHA 升级 PR 同步至 VEDA。

---

## 2. 分支与 Pull Request 工作流

1. 从 `dev` 切出工作分支（严禁直接向 `main` 或 `dev` 提交改动）：
   ```bash
   git switch dev && git pull --ff-only
   git switch -c feat/my-change
   ```
2. 提交信息遵守 Conventional Commits（`feat(...)`、`fix(...)`、`docs(...)`、`chore(...)`、`ci(...)`、`test(...)`）。
3. 仅使用显式路径暂存文件（`git add <paths>`），严禁 `git add -A` 或 `git commit -a`。
4. 修改文档时保持英文与简体中文成对同步。
5. 推送前运行全量本地门禁确保通过：
   ```bash
   bash scripts/gates.sh --job all
   ```
6. 向 `dev` 发起 PR。共享分支永不重写已发布历史（严禁 `amend` / `rebase` / `force-push`）。

---

## 3. 净室卫生检查单

- 严禁向 Git 提交厂商私有 RTL、`.lib`/`.libdb`、`.fsdb`、密钥或商业闭源 EDA 头文件与二进制。
- 在 `manifests/components.toml` 新增工具时，必须绑定 `components/VPlatform` 或 `components/CI-VeriCore` 中真实存在的 `upstream_hook`。
