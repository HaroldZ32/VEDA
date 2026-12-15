# 03 · 快速上手、多 Target 工程与 CentOS 7.9 部署

> [**English**](../en/03-getting-started-and-deployment.md) | [**简体中文**](./03-getting-started-and-deployment.md)  
> **配置模板**：[`configs/veda.example.toml`](../../configs/veda.example.toml)

---

## 1. 环境准备

- **仅运行工具探测与本地门禁（`bin/veda doctor`、`scripts/gates.sh`）**：
  - `git` >= 2.38、`bash`、`node` >= 22.13.0（推荐 Node 24）、`python3`（含 `Pillow` 用于图标校验）。
- **构建完整便携发行包（`./bin/veda assemble --full`）**：
  - Rust `1.99.0`（与 `VPlatform` / `CI-VeriCore` `rust-toolchain.toml` 一致）、C++20 编译器（`g++`）、`cmake`、`ninja`、`pnpm` `12.16.1`、`gzip`/`pigz`、`zstd`（仅构建机中间步骤需要）、`unzip`。
  - 目标 Linux x86_64 运行基线：**CentOS 7.9（`glibc 2.17`、`kernel 3.10`、原生 `tar -xzf` 解压、免 `zstd`/EPEL/root/FUSE）**，一套交付物同时支持 Rocky 8/9 与 Ubuntu 22.04/24.04。

---

## 2. 克隆并校验 `dev` 基线

```bash
git clone --recursive -b dev https://github.com/HaroldZ32/VEDA.git
cd VEDA
./bin/veda sync --check
./bin/veda doctor
bash scripts/gates.sh --job all
```

如果克隆时未加 `--recursive`，可运行：
```bash
./bin/veda sync
```

---

## 3. 联网一键构建与企业离线内网构建

在联网的 Ubuntu 24.04/26.04 构建机上，两条命令即可自动拉取、构建、冒烟验证并产出双包便携发行版：

```bash
./bin/veda fetch-tools --download
./bin/veda assemble --full
# 或无头服务器版（产出 veda-0.1.0-headless-linux-x86_64.tar.gz、
# veda-0.1.0-headless-tools-linux-x86_64.tar.gz 与 SHA256SUMS-headless，不覆盖桌面版）：
./bin/veda assemble --full --headless
# 也支持仅核心包或单包合体模式：
./bin/veda assemble --full --package-mode core
./bin/veda assemble --full --package-mode all-in-one
```

在无公网访问的研发内网中，可使用以下任一完整离线流程：

- **方案 3A — 迁移预构建 `tools/packs/` 目录（全量双包推荐）**：
  1. 在联网镜像构建机上运行一次 `./bin/veda fetch-tools --download`，生成完整 `tools/packs/`（含 Electron、`libslang`、Verible、`slang`、OSS CAD Suite 形式化/VHDL/Surfer 运行时与 `rIC3`）。
  2. 将 `tools/packs/` 拷贝至隔离内网构建机后离线装配：
     ```bash
     ./bin/veda assemble --full --no-download
     ```
- **方案 3B — 本地缓存与目录挂载（`--offline-cache` + `--from-dir`）**：
  1. 将两份经 SHA-256 锁定的上游离线归档放入 `/shared/eda-cache/`：
     - `electron-v33.4.11-linux-x64.zip`（`212d431c7c916292311c797cd91f84467c5abd6e6983cf24b162efff64cee8a9`）
     - `slang-v12.2.tar.gz`（`29c8dee801e489e10f84ebc8a65b641bbcee18614fd183223b35e85c2461b6ab`）
  2. 挂载离线缓存与本地增强工具（`--scope pack --from-dir` 会自动识别解压后的 `oss-cad-suite` 目录或扁平二进制目录，一次性补齐 `permissive/bin/*`、`permissive/share/yosys/plugins/slang.so`、`ghdl/bin/ghdl` 与 `surfer/bin/surfer`）：
     ```bash
     ./bin/veda fetch-tools --scope pack --offline-cache /shared/eda-cache
     ./bin/veda fetch-tools --scope pack --from-dir /shared/oss-cad-suite
     ./bin/veda fetch-tools --scope pack --from-dir /shared/extra-tools/bin   # verible-verilog-format、slang、rIC3
     ./bin/veda assemble --full --no-download
     # 若仅构建不含外部增强工具的轻量核心包：
     ./bin/veda assemble --full --package-mode core --no-download
     ```

---

## 4. 部署到 CentOS 7.9 VNC 服务器与共享 NFS

将 `dist/veda-0.1.0-linux-x86_64.tar.gz`、`dist/veda-0.1.0-tools-linux-x86_64.tar.gz` 与 `dist/SHA256SUMS` 拷贝至目标 Linux 机器（CentOS 7.9 原生 `tar -xzf` 直接解压，免 `zstd`、免 root、免 FUSE）：

```bash
sha256sum --check SHA256SUMS
tar -xzf veda-0.1.0-linux-x86_64.tar.gz
# 按需（推荐）：同目录覆盖解压独立外部增强工具扩展包
tar -xzf veda-0.1.0-tools-linux-x86_64.tar.gz
cd veda-0.1.0-linux-x86_64

# 自检私有 glibc 加载器、0 监听端口与 HostCleanEnv 净化环境
./veda --selfcheck

# 校验内置 vericore-cli（68 条规则）及全部覆盖解压的增强工具
./veda --doctor-tools

# 直接经私有 glibc 运行时调用内置 CI-VeriCore 批量签核命令
./veda vericore rule-list --format json

# 打开 RTL / SoC 工程
./veda --workspace /proj/soc/vplatform.toml
```

- **团队只读共享 NFS 扩展槽**：设置 `export VPLATFORM_PLUGIN_PATH=/proj/eda_tools/vplatform/plugins`，后续独立发布的 `.vpext` 外部插件放一份即可全组生效。
- **远程 SSH 算力模式**：无头服务器上通过本地 Tauri 或 Micro-Client 经 OpenSSH 直连 `./veda serve --stdio-mux`，零监听端口。
- **多 Target 工程配置**：复制 [`configs/veda.example.toml`](../../configs/veda.example.toml) 为工程根目录 `vplatform.toml`，并可在界面内通过 **Project → Project Settings & Libraries…** 与 **Hierarchy → Set Top…** 随时切换。
