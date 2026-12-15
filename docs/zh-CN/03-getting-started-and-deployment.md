# 03 · 快速上手与企业离线部署指南

> [**English**](../en/03-getting-started-and-deployment.md) | [**简体中文**](./03-getting-started-and-deployment.md)  
> **配置模板**：[`configs/veda.example.toml`](../../configs/veda.example.toml)

---

## 1. 环境准备

- **仅运行编排器与门禁（`bin/veda doctor`、`scripts/gates.sh`）**：
  - `git` >= 2.38、`bash`、`node` >= 22.13.0（推荐 Node 24）、`python3`（含 `Pillow` 用于图标校验）。
- **构建完整便携发行包（`./bin/veda assemble --full`）**：
  - Rust `1.99.0`（与 `VPlatform` / `CI-VeriCore` `rust-toolchain.toml` 一致）、C++20 编译器（`g++`）、`cmake`、`ninja`、`pnpm` `12.16.1`、`zstd`、`unzip`。
  - 目标 Linux x86_64 运行基线：**CentOS 7.9（`glibc 2.17`、`kernel 3.10`、无 root、免 FUSE）**，同时一套交付物通吃 Rocky 8/9 与 Ubuntu 22.04/24.04。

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

## 3. 企业隔离内网 / 离线构建部署

在无公网访问的芯片研发内网中：
1. 将两份经 SHA-256 锁定的上游离线包放入内部缓存目录 `/shared/eda-cache/`：
   - `electron-v33.4.11-linux-x64.zip`（`212d431c7c916292311c797cd91f84467c5abd6e6983cf24b162efff64cee8a9`）
   - `slang-v12.2.tar.gz`（`29c8dee801e489e10f84ebc8a65b641bbcee18614fd183223b35e85c2461b6ab`）
2. 挂载可选 Tier A 宽松开源增强工具（`verible-verilog-format`、`slang-format`、`yosys`、`sby`、`rIC3`、`btormc`、`bitwuzla`、`z3`、`vericore-vhdl-worker`、`slang.so`）：
   ```bash
   ./bin/veda fetch-tools --tier permissive --offline-cache /shared/eda-cache
   ./bin/veda fetch-tools --tier permissive --from-dir /shared/oss-cad-suite/bin
   ```
3. 在 Ubuntu 24.04 构建机上装配可重定位便携包（或加 `--headless` 构建服务器无头版）：
   ```bash
   ./bin/veda assemble --full
   # 或无头服务器版（不含 Electron）：
   ./bin/veda assemble --full --headless
   ```

---

## 4. 在老旧 CentOS 7.9 与共享 NFS 上投递运行

将 `dist/veda-0.1.0-linux-x86_64.tar.zst` 与 `SHA256SUMS-veda-0.1.0-linux-x86_64` 拷贝至 CentOS 7.9 VNC 服务器（免 root、免 FUSE）：

```bash
sha256sum --check SHA256SUMS-veda-0.1.0-linux-x86_64
zstd -dc veda-0.1.0-linux-x86_64.tar.zst | tar -xf -
cd veda-0.1.0-linux-x86_64

# 自检私有 glibc 加载器、0 监听端口与 HostCleanEnv 净化隔离
./veda --selfcheck

# 启动桌面工作台并打开 RTL / SoC 工程
./veda --workspace /proj/soc/vplatform.toml
```

- **团队只读共享 NFS 扩展槽**：配置 `export VPLATFORM_PLUGIN_PATH=/proj/eda_tools/vplatform/plugins`，后续独立仓库发布的 `.vpext` 外挂插件放一份即可全组自动生效。
- **远程 SSH 算力模式**：无头服务器上通过本地 Tauri 或 Micro-Client 经 OpenSSH 直连 `./veda serve --stdio-mux`，全程零开放端口。
- **多 Target 工程配置**：复制 [`configs/veda.example.toml`](../../configs/veda.example.toml) 为工程根目录 `vplatform.toml`，并参考 [`configs/profiles/`](../../configs/profiles/) 预设按需切换工作场景。
