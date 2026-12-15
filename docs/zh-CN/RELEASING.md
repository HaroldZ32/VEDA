# 分支治理、子模块推进与发版指南（Releasing Guide）

> [**English**](../en/RELEASING.md) | [**简体中文**](./RELEASING.md)  
> **规范对齐**：[`VPlatform/docs/RELEASING.md`](../../components/VPlatform/docs/RELEASING.md) 与 `CI-VeriCore/AGENT.md`

---

## 1. 分支模型

VEDA 完整沿用 `VPlatform` 的双线 PR 推进模型：
- **`main`**：受保护正式发版分支，**仅**通过 `release/v<ver>` 冻结分支发 PR 晋升 `dev` 时移动。
- **`dev`**：永久集成分支，持续同步锁定 `components/VPlatform` 与 `components/CI-VeriCore` 的最新 `dev` 提交。
- **工作分支**：日常改动均从 `dev` 切出短生命周期分支（`feat/<slug>`、`fix/<slug>`、`chore/<slug>`、`docs/<slug>`），经 PR（允许 `--no-ff` 合并提交）合入 `dev`。
- **严禁直接向 `main` 或 `dev` 提交文件改动**，且 **永不重写已发布历史**（共享分支严禁 `amend`、`rebase`、`force-push`）。

---

## 2. 提交规范

所有非合并提交必须符合 Conventional Commits（由 `scripts/gates.sh --job static-lint` 强校验）：

```text
<type>(<scope>): <summary>
```

允许类型：`feat`、`fix`、`perf`、`refactor`、`test`、`docs`、`build`、`ci`、`chore`。仅使用显式路径暂存（`git add <paths>`），严禁 `git add -A` 与 `git commit -a`。

---

## 3. 升级上游 `VPlatform` / `CI-VeriCore` 子模块与正式版流程

1. 从 `dev` 切出升级分支：`git switch -c chore/bump-submodules dev`。
2. 仅切换子模块提交指针（严禁直接在子模块目录内修改源码；正式 `release/v<ver>` 发版统一锁定上游 `main` 正式发布 Tag 对应提交）：
   ```bash
   git -C components/VPlatform fetch origin --tags main
   git -C components/VPlatform checkout --detach <tag-or-commit-sha>
   ```
3. 同步更新 `.gitmodules`、`manifests/versions.env` 与 `manifests/components.toml` 中的分支、提交 SHA、版本号及上游 SHA-256 校验值。
4. 运行 `bash scripts/gates.sh --job all`——`tests/integrator.test.mjs` 会自动校验上游版本、契约与 SHA-256 一致性。
5. 显式暂存提交并向 `dev` 发起 PR。

---

## 4. 发布前检查单（`release/v<ver>`）

1. `git switch dev && git pull --ff-only`，确认主仓与两个子模块工作树 100% 干净。
2. 切出冻结分支：`git switch -c release/v<ver>`（只做版本号同步、门禁验证与装配，不夹带新功能）。
3. 确认 `package.json`、`manifests/versions.env`（`VEDA_VERSION`）与 `manifests/components.toml`（`[suite].version`）版本号完全一致。
4. 运行 `bash scripts/gates.sh --job all` 全绿，并演练 `./bin/veda assemble --dry-run`（或 `./bin/veda assemble --full` 生成 `dist/veda-<ver>-linux-x86_64.tar.gz`、`dist/veda-<ver>-tools-linux-x86_64.tar.gz` 与 `dist/SHA256SUMS`）。
5. 将带时间戳与提交 SHA 的不可变验收证据固化至 `evidence/v<ver>/AC-MATRIX.md`（严禁覆盖历史批次）。
6. 通过 PR 将 `release/v<ver>` 合入 `main`（merge commit），在 `main` 上打 annotated tag 并推送以触发 `.github/workflows/release.yml`（自动完成全门禁、双包构建、干净环境验收并向 GitHub Release 上传 `veda-<ver>-linux-x86_64.tar.gz`、`veda-<ver>-tools-linux-x86_64.tar.gz` 与 `SHA256SUMS`）：
   ```bash
   git switch main && git pull --ff-only
   git tag -a v0.1.0 -m "VEDA 0.1.0 — Turnkey VPlatform + CI-VeriCore EDA suite"
   git push origin v0.1.0
   ```
7. 若发版期间 `dev` 有新提交，将 `main` 合并回 `dev` 保持双线同步。
