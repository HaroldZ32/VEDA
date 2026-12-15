# AGENT.zh-CN.md

> [**English**](./AGENT.md) | [**简体中文**](./AGENT.zh-CN.md)

面向在 **`VEDA`** 仓库中协作的所有 AI 智能体与人类贡献者的工程操作规范。

> **仓库边界**：`VEDA` 将 [`VPlatform`](./components/VPlatform)（微内核 EDA 工作台、Monaco `VEdit`、`ChipInsight`、`Schematic`、`Waveform`、Git/SVN 三方合并、RE2 `Search`、`Terminal`、`AI Fixer`、零端口 Rust 宿主与 CentOS 7.9+ 私有运行时）、[`CI-VeriCore`](./components/CI-VeriCore)（68 条增量 RTL Lint / 原生 LSP 3.17 / Tier-3 Auto-Formal 引擎）、`tools/wrappers/veda-fsdb-bridge` 及 16 项外部增强工具挂载整合为开箱即用的完整套件。所有核心引擎与外部工具均通过独立 OS 进程边界通信，不向 `VEDA` 做静态或 FFI 链接；严禁在 `VEDA` 内生造占位插件。

---

## 1. 启动必读

- 每次会话开始时先阅读本文件，随后检查 `package.json`、`.gitmodules`、`manifests/versions.env`、`manifests/components.toml`、`docs/zh-CN/00-architecture-overview.md`、`docs/zh-CN/01-capabilities-and-workflows.md`、`docs/zh-CN/RELEASING.md`、`.github/workflows/` 与 `scripts/gates.sh`。
- 始终以仓库自身脚本、清单与测试代码为准；当文档与代码不一致时，必须显式报告冲突，严禁静默猜测。
- 严禁编造未实现的命令、路径、插件或版本；核对上游契约时直接只读检查 `components/VPlatform` 与 `components/CI-VeriCore`。

---

## 2. 先规划后行动

- 用一句话明确目标，再列出具体执行步骤。
- 涉及两个及以上步骤的任务必须维护实时步骤清单，并在每步完成后及时更新。
- 进行较大改动前，先显式暴露待确认问题、子模块 SHA 升级影响、工具挂载与打包变更。

---

## 3. 小步变更与清单所有权

- 仅做满足请求的最小变更；禁止顺手重构，禁止格式化无关文件。
- 保持与现有目录一致的代码风格、命名规范及中英文档成对同步结构。
- 根目录治理清单（`LICENSE`、`package.json`、`.gitmodules`、`manifests/versions.env`、`manifests/components.toml`）属于工作区级受控文件：除非任务明确负责组件锁定、工具挂载或发版版本号同步，否则不得修改。
- **严禁在 `VEDA` 任务中直接编辑 `components/VPlatform` 或 `components/CI-VeriCore` 内部源码**——上游修改必须先落地到各自母仓，再通过专门的子模块 SHA 升级 PR 同步至 `VEDA`。

---

## 4. 架构不变量与标准命令

### 4.1 架构硬红线

- **清单与进程边界校验（`scripts/check-manifests.mjs`）**：
  - `VEDA` 根目录脚本与 `tools/wrappers/*` 保持 MIT 许可，对外部引擎与商业库保持零静态/FFI 链接。
  - `manifests/components.toml` 中每一项工具都必须声明合法的 `mount_scope`、`coupling_mode = "os-subprocess"`、`ipc_contract`、`env_mode`、`bundle_by_default`、`spdx_license`，并指向 `components/VPlatform` 或 `components/CI-VeriCore` 中真实存在的 `upstream_hook`。
  - 宿主工具与本地可选工具（`ghdl`、`git`、`svn`、`ssh`、商业 EDA 工具）必须保持 `bundle_by_default = false`；商业宿主工具必须声明 `env_mode = "host-clean"`。
- **上游契约一致性（`tests/integrator.test.mjs`）**：
  - `manifests/` 中声明的每一项 SHA-256 校验值（`VPLATFORM_ELECTRON_LINUX_X64_SHA256`、`SLANG_SHA256`）、环境变量（`VPLATFORM_VERICORE_BIN`、`VERICORE_FORMATTER`、`VERICORE_YOSYS`、`VERICORE_YOSYS_SLANG`、`VERICORE_FORMAL_SOLVER`、`VERICORE_VHDL_WORKER`、`VERICORE_GHDL`）及可执行文件名都必须与 `components/VPlatform` 与 `components/CI-VeriCore` 实际源码一致。
  - 未来独立外部扩展插件通过 `$VPLATFORM_PLUGIN_PATH` 发现加载，严禁在 `VEDA` 内提前生造占位插件。
- **零端口 IPC 与双执行环境**：
  - 所有受管守护进程与侧车（`vericore-cli`、`veda-fsdb-bridge`）保持 **0 个监听 TCP 端口**（`Unix Domain Socket` 或 `stdin`/`stdout` `Content-Length` JSON-RPC 2.0）。
  - 现代独立工具运行在 `PlatformBundledEnv`；宿主 VCS（`git`/`svn`）、`ssh`、`fsdb2vcd` / `veda-fsdb-bridge`、`ghdl` 及商业 EDA 工具（`vcs`、`verdi`、`spyglass`、`xrun`、`bsub`）严格运行在净化还原的 `HostCleanEnv`。
- **可选工具缺失优雅降级**：
  - 严格遵守解析优先级：**`explicit > platform-bundled > tool-pack > local-checkout > host-PATH > env`**。
  - 缺失可选增强工具属于正常状态——仅在 `./bin/veda doctor` 汇报一行清晰状态并平稳降级。
- **中英文档成对校验（`scripts/check-bilingual-docs.mjs`）**：
  - 保持每份英文 Markdown 文档均有对应简体中文版本（`*.zh-CN.md` / `docs/zh-CN/*.md`），章节结构一致且零失效相对链接。

### 4.2 标准构建、门禁与命令（本地与 GitHub Actions 对齐）

- 统一本地与 CI 全量门禁：`bash scripts/gates.sh --job all`
- 单项门禁：
  - 静态检查、Shell 语法、仓库卫生、密钥防护与 Conventional Commits：`bash scripts/gates.sh --job static-lint`
  - 子模块 `dev` SHA 锁定与工作区纯净度校验：`bash scripts/gates.sh --job submodules`
  - 组件清单与负控自测校验：`bash scripts/gates.sh --job manifest-audit`
  - 中英文档成对与链接完整性校验：`bash scripts/gates.sh --job bilingual-docs`
  - 上游源码契约核验、`veda-fsdb-bridge` JSON-RPC 端到端与 CLI 测试：`bash scripts/gates.sh --job integrator-test`
  - 实时 `./bin/veda doctor` 与 JSON 诊断冒烟测试：`bash scripts/gates.sh --job doctor-smoke`
- 统一命令行（`bin/veda`）：
  - 工具链体检：`./bin/veda doctor [--json]`
  - 子模块锁定校验/同步：`./bin/veda sync --check`
  - 导出运行时环境变量：`eval "$(./bin/veda env)"`
  - 挂载本地增强工具包与缓存：`./bin/veda fetch-tools --scope pack --dry-run`
  - 装配便携 VEDA 发行包：`./bin/veda assemble --dry-run`（或 `--full` / `--headless`）
  - 启动工作台：`./bin/veda launch [args...]`

---

## 5. 验证规范

- 每次变更后必须重新运行覆盖该变更的全部门禁，并如实引用命令与实际输出。
- 严禁通过删改、弱化或跳过测试、夹具、负控用例或 CI 门禁来换取绿灯；必须修复根因或如实报告缺陷。
- 凡在 `scripts/check-manifests.mjs` 新增边界校验规则，必须配套增加负控证伪测试，证明违规输入必然失败闭环。
- 严禁引用过时日志作为当前代码树健康证明；必须在最终提交树上重新验证。

---

## 6. Git 协作纪律

完整分支、提交与发版检查单见 [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md)（[English](./docs/en/RELEASING.md)）。与 `VPlatform`、`CI-VeriCore` 完全一致的硬规则：

- 所有改动通过 Pull Request 合入；**严禁直接向 `main` 或 `dev` 提交文件改动**。
  - `dev` 为永久集成分支；`main` 为发版分支（仅当 `release/v<ver>` 晋升 `dev` 时推进）。
  - 短生命周期工作分支（`feat/<slug>`、`fix/<slug>`、`chore/<slug>`、`docs/<slug>`）从 `dev` 切出，通过 PR（允许 `--no-ff` 合并提交）合入 `dev`。
  - **永不重写已发布历史**（共享分支严禁 `amend`、`rebase`、`force-push`）。
- 仅使用显式路径暂存当前任务声明的写入范围；**严禁 `git add -A` 与 `git commit -a`**。若遇 `.git/index.lock` 争用请重试，勿手动删锁。
- 严格遵循 Conventional Commits：`<type>(<scope>): <summary>`（如 `chore(submodules): bump VPlatform dev pin to b52c942`），委派子角色提交时显式携带作者身份（`-c user.name="..." -c user.email="..."`）。

---

## 7. 任务委派与验收证据

- 大型任务拆分为有明确契约的有界子任务，并安排独立评审。
- 保持需求契约、实现记录与独立评审分账留痕。
- 验证证据（命令、观测输出、时间戳、提交 SHA、产物路径）必须落盘；无证据不构成验收完成。
- 公开版本验收证据固化在不可变批次目录 `evidence/<batch-id>/`（`README.md`、原始日志、`AC-MATRIX.md`）。本地临时日志（`evidence/local-*/`）与内部规划文档（`.internal/`）已被 `.gitignore` 忽略。严禁覆盖旧批次证据。

---

## 8. 安全与净室卫生

- 严禁提交或回显任何密钥、Token、API Key、License 服务器地址（`LM_LICENSE_FILE`、`SNPSLMD_LICENSE_FILE`）或凭据。
- 严禁将 `.internal/` 内部规划文档、客户私有 RTL、厂商 `.lib`/`.libdb` 文件、`.fsdb` 波形或商业闭源 EDA 二进制/头文件/日志提交入库；回归测试夹具必须全部采用净室合成样例。
- 确保全部生成日志与证据目录不含任何敏感或专有资产。
