# AGENT.zh-CN.md

> [**English**](./AGENT.md) | [**简体中文**](./AGENT.zh-CN.md)

面向在 **`VEDA`** 仓库中协作的所有 AI 智能体与人类贡献者的工程操作规范。

> **仓库边界**：`VEDA` 是采用 **MIT 许可协议的开箱即用 EDA 发行版与进程隔离工具链集成器（Turnkey Integrator）**，负责编排 [`VPlatform`](./components/VPlatform)（MIT 微内核 EDA 插件工作台、10 个内置插件、`vp-plugin-vericore` 适配层与高版本 Linux 私有运行时）、[`CI-VeriCore`](./components/CI-VeriCore)（LGPL-2.1-only 无头增量 RTL Lint / 原生 LSP 3.17 / Tier-3 Auto-Formal 引擎）、净室 `.fsdb` `SubprocessWaveBackend` 桥接器（`tools/wrappers/veda-fsdb-bridge`），以及 `VPlatform` 与 `CI-VeriCore` 当前实际调用的 **16 项第三方增强工具与运行时组件**。所有组件严格通过 **OS 进程边界**（`Unix Domain Socket`、`stdio` JSON-RPC 2.0、CLI 管道与文件工件）协同。`VEDA` 自身对 LGPL、GPL 或闭源商业库保持 **零静态/动态 FFI 链接**，且**不生造未实现的外部插件**，始终维持干净的开源协议物理隔离（“纯粹聚合 / Mere Aggregation”）。

---

## 1. 启动必读

- 每次会话开始时先阅读本文件，随后检查 `package.json`、`.gitmodules`、`manifests/versions.env`、`manifests/components.toml`、`docs/zh-CN/00-architecture-overview.md`、`docs/zh-CN/01-license-isolation-and-compliance.md`、`docs/zh-CN/RELEASING.md`、`.github/workflows/` 与 `scripts/gates.sh`。
- 始终以仓库自身脚本、清单与测试代码为准；当文档与代码不一致时，必须显式报告冲突，严禁静默猜测。
- 严禁编造未实现的命令、路径、插件或版本；核对上游工具钩子与发现规则时直接只读检查 `components/VPlatform` 与 `components/CI-VeriCore`。

---

## 2. 先规划后行动

- 用一句话明确目标，再列出具体执行步骤。
- 涉及两个及以上步骤的任务必须维护实时步骤清单，并在每步完成后及时更新。
- 进行较大改动前，先显式暴露待确认问题、子模块 SHA 升级影响、工具挂载变更及开源许可合规影响。

---

## 3. 小步变更与清单所有权

- 仅做满足请求的最小变更；禁止顺手重构，禁止格式化无关文件。
- 保持与现有目录一致的代码风格、命名规范及中英双语文档对称结构。
- 根目录治理清单（`LICENSE`、`package.json`、`.gitmodules`、`manifests/versions.env`、`manifests/components.toml`）属于工作区级受控文件：除非任务明确负责组件锁定、工具挂载注册或发版版本号同步，否则不得修改。
- **严禁在 `VEDA` 任务中直接编辑 `components/VPlatform` 或 `components/CI-VeriCore` 内部源码**——上游修改必须先落地到各自母仓，再通过专门的子模块 SHA 升级 PR 同步至 `VEDA`。

---

## 4. 架构不变量与标准命令

### 4.1 架构硬红线

- **集成器许可协议隔离红线（`MIT`，由 `scripts/check-license-isolation.mjs` 失败闭环强审计）**：
  - `VEDA` 母仓代码、CLI 编排脚本（`bin/veda`、`scripts/*`）及净室适配器（`tools/wrappers/*`）均严格采用 **MIT 许可**，零 GPL/LGPL/商业闭源源码或动态库链接。
  - `manifests/components.toml` 中每一款第三方工具都必须声明 `spdx_license`、`isolation_tier`、`coupling_mode = "os-subprocess"`、`ipc_contract`、`env_mode`、`upstream_hook` 与 `redistribute_in_default_bundle`。
  - **四级协议隔离环（Four-Tier Compliance Ring）**：
    - **Tier A（`tier-a-permissive` 宽松开源组件）**：MIT / Apache-2.0 / BSD / ISC 组件（`electron`、`libslang`、`verible-verilog-format`、`slang-format`、`yosys`/`yosys-smtbmc`、`yosys-slang`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`、宿主 `svn`/`ssh`）——允许附带许可归属声明打入可选工具包（`tools/packs/`）。
    - **Tier B（`tier-b-weak-copyleft` 弱传染独立进程工具）**：LGPL / MPL 独立可执行程序（LGPL-2.1-only `CI-VeriCore` `vericore-cli`、MPL-2.0 `surfer` WCP）——严格作为独立 OS 进程调用，且必须保留用户自由替换钩子（`VPLATFORM_VERICORE_BIN`、`VEDA_SURFER_BIN`）。
    - **Tier C（`tier-c-gpl-byot` 强传染 GPL 可选自带工具）**：GPL 工具（`ghdl`、宿主 `git`）——**强制 `redistribute_in_default_bundle = false`**，绝不打入默认 VEDA 发行包，仅从宿主 `PATH` 发现或由用户显式确认本地挂载（`veda fetch-tools --tier optin-gpl --ack-gpl-byot` -> `~/.veda/optin-gpl/bin`）。
    - **Tier D（`tier-d-commercial` 商业闭源 EDA 宿主工具）**：企业商业工具（`fsdb2vcd`/`verdi`、`spyglass`、`vcs`、`xrun`、`bsub`）——**强制 `redistribute_in_default_bundle = false` 且 `env_mode = "host-clean"`**；严禁任何厂商头文件、`.lib`、`.libdb`、`.fsdb` 或二进制进入仓库。
- **上游契约一致性（由 `tests/integrator.test.mjs` 自动交叉核验）**：
  - `manifests/` 中声明的每一项 SHA-256 校验值（`VPLATFORM_ELECTRON_LINUX_X64_SHA256`、`SLANG_SHA256`）、环境变量（`VPLATFORM_VERICORE_BIN`、`VERICORE_FORMATTER`、`VERICORE_YOSYS`、`VERICORE_YOSYS_SLANG`、`VERICORE_FORMAL_SOLVER`、`VERICORE_VHDL_WORKER`、`VERICORE_GHDL`）及可执行文件名都必须与 `components/VPlatform` 与 `components/CI-VeriCore` 实际源码一致。
  - 未来独立仓库分发的外部扩展插件（如后续演进的 Scala HDL 或 cocotb 插件）通过 `$VPLATFORM_PLUGIN_PATH` 离线发现挂载，严禁在 `VEDA` 内提前生造占位插件。
- **零端口 IPC 与双环境隔离**：
  - 所有集成守护进程与侧车（含 `tools/wrappers/veda-fsdb-bridge`）保持 **0 个监听 TCP 端口**；IPC 仅使用 `Unix Domain Socket` 或 `stdin`/`stdout` `Content-Length` JSON-RPC 2.0。
  - 现代独立工具运行在 `PlatformBundledEnv`；宿主 VCS（`git`/`svn`）、`ssh`、`fsdb2vcd` / `.fsdb` 桥接器、`ghdl` 及商业 EDA 工具（`vcs`、`verdi`、`spyglass`、`xrun`、`bsub`）严格运行在净化还原的 `HostCleanEnv`。
- **可选工具缺失优雅降级**：
  - 严格遵守与 `VPlatform` / `CI-VeriCore` 一致的解析优先级：**`explicit > platform-bundled > plugin-pack > local-checkout > host-PATH > env`**。
  - 缺失可选增强工具属于正常状态——仅在 `bin/veda doctor` 汇报一行清晰状态并关闭对应可选功能，严禁崩溃或错误刷屏。
- **100% 中英双语文档对称门禁（`scripts/check-bilingual-docs.mjs`）**：
  - 仓库内每份英文 Markdown 文档（`README.md`、`AGENT.md`、`CONTRIBUTING.md`、`CHANGELOG.md`、`THIRD_PARTY_NOTICES.md`、`tools/README.md`、`docs/en/*.md`）都必须具备 1:1 完整的简体中文对应文件（`*.zh-CN.md` / `docs/zh-CN/*.md`），章节结构对称且零失效相对链接。

### 4.2 标准构建、门禁与编排命令（本地与 GitHub Actions 对齐）

- 统一本地与 CI 全量门禁：`bash scripts/gates.sh --job all`
- 单项门禁：
  - 静态检查、Shell 语法、仓库卫生、密钥防护与 Conventional Commits：`bash scripts/gates.sh --job static-lint`
  - 子模块 `dev` SHA 锁定与工作区纯净度校验：`bash scripts/gates.sh --job submodules`
  - 四级协议隔离审计 + 4 项负控证伪自测：`bash scripts/gates.sh --job license-isolation`
  - 1:1 中英双语文档完整性与链接校验：`bash scripts/gates.sh --job bilingual-docs`
  - 上游源码契约核验、`veda-fsdb-bridge` JSON-RPC 端到端与 CLI 集成测试：`bash scripts/gates.sh --job integrator-test`
  - 实时 `./bin/veda doctor` 与 JSON 诊断冒烟测试：`bash scripts/gates.sh --job doctor-smoke`
- 统一集成器 CLI（`bin/veda`）：
  - 工具链与协议隔离体检矩阵：`./bin/veda doctor [--json]`
  - 子模块版本锁定核验/同步：`./bin/veda sync --check`
  - 导出集成运行时环境变量：`eval "$(./bin/veda env)"`
  - 合规分级工具挂载脚本：`./bin/veda fetch-tools --tier permissive --dry-run`
  - 装配完整版 VEDA 便携发行包：`./bin/veda assemble --dry-run`（或 `--full` / `--headless`）
  - 启动集成工作台或无头宿主：`./bin/veda launch [args...]`

---

## 5. 验证规范

- 每次变更后必须重新运行覆盖该变更的全部门禁，并如实引用命令与实际输出。
- 严禁通过删改、弱化或跳过测试、夹具、负控证伪用例或 CI 门禁来换取绿灯；必须修复根因或如实报告缺陷。
- 凡在 `scripts/check-license-isolation.mjs` 新增协议或边界规则，必须配套增加负控证伪测试，证明违规输入必然失败闭环。
- 严禁引用过时日志作为当前代码树健康证明；必须在最终提交树上重新验证。

---

## 6. Git 协作纪律

完整分支、提交与发版检查单见 [docs/zh-CN/RELEASING.md](./docs/zh-CN/RELEASING.md)（[English](./docs/en/RELEASING.md)）。与 `VPlatform`、`CI-VeriCore` 完全一致的硬规则：

- 所有改动通过 Pull Request 合入；**严禁直接向 `main` 或 `dev` 提交文件改动**。
  - `dev` 为永久集成分支（同步锁定 `VPlatform` `dev` 与 `CI-VeriCore` `dev`）；`main` 为发版分支（仅当 `release/v<ver>` 晋升 `dev` 时推进）。
  - 短生命周期工作分支（`feat/<slug>`、`fix/<slug>`、`chore/<slug>`、`docs/<slug>`）从 `dev` 切出，通过 PR（允许 `--no-ff` 合并提交）合入 `dev`。
  - **永不重写已发布历史**（共享分支严禁 `amend`、`rebase`、`force-push`）。
- 仅使用显式路径暂存当前任务声明的写入范围；**严禁 `git add -A` 与 `git commit -a`**。若遇 `.git/index.lock` 争用请重试，勿手动删锁。
- 严格遵循 Conventional Commits：`<type>(<scope>): <summary>`（如 `feat(cli): add unified veda doctor and tool mounting scripts`、`chore(submodules): bump VPlatform dev pin to dc363fe`），委派子角色提交时显式携带作者身份（`-c user.name="..." -c user.email="..."`）。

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
