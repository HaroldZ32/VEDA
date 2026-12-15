#!/usr/bin/env node
/**
 * VEDA Toolchain & 4-Tier License Isolation Doctor (`bin/veda doctor` & `bin/veda env`).
 *
 * Probes core submodules (`VPlatform` + `CI-VeriCore`) and all 16 real third-party
 * enhancement tools across mounted tool packs, user opt-in GPL BYOT directory,
 * host PATH, and upstream environment variables. Missing optional tools degrade
 * gracefully with zero fatal errors.
 */

import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseTomlFile, parseVersionsEnv } from './lib/toml-lite.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DEFAULT_ROOT = path.resolve(__dirname, '..');

function isExecutable(filePath) {
  try {
    const st = fs.statSync(filePath);
    if (!st.isFile()) return false;
    return (st.mode & 0o111) !== 0;
  } catch {
    return false;
  }
}

function findInDirs(dirs, names) {
  for (const dir of dirs) {
    if (!dir) continue;
    for (const bin of names) {
      const full = path.join(dir, bin);
      if (isExecutable(full)) return full;
    }
  }
  return null;
}

function probeVersion(binPath, versionArgs) {
  if (!binPath || !isExecutable(binPath)) return null;
  try {
    const out = execFileSync(binPath, versionArgs ?? ['--version'], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'pipe'],
      timeout: 2000,
    });
    const first = out.split(/\r?\n/).find((l) => l.trim().length > 0);
    return first ? first.trim().slice(0, 96) : null;
  } catch (err) {
    const combined = `${err?.stdout ?? ''}\n${err?.stderr ?? ''}`;
    const first = combined.split(/\r?\n/).find((l) => l.trim().length > 0);
    return first ? first.trim().slice(0, 96) : null;
  }
}

function getSubmoduleCommit(repoRoot, subPath) {
  const full = path.join(repoRoot, subPath);
  if (!fs.existsSync(full)) return null;
  try {
    return execFileSync('git', ['-C', full, 'rev-parse', 'HEAD'], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    }).trim();
  } catch {
    return null;
  }
}

function resolveTool(repoRoot, tool, env) {
  const pathDirs = (env.PATH || '').split(path.delimiter).filter(Boolean);
  const optinGplDir = env.VEDA_OPTIN_GPL_DIR || path.join(os.homedir(), '.veda', 'optin-gpl', 'bin');
  const packsRoot = env.VEDA_PACKS_DIR || path.join(repoRoot, 'tools', 'packs');

  // Special artifact/plugin checks for non-binary enhancement assets
  if (tool.id === 'electron-runtime') {
    const explicitBin = env.VPLATFORM_ELECTRON_BIN;
    if (explicitBin && isExecutable(explicitBin)) {
      return { available: true, source: 'env', resolved_path: explicitBin };
    }
    const explicitDir = env.VPLATFORM_ELECTRON_DIR;
    if (explicitDir && isExecutable(path.join(explicitDir, 'electron'))) {
      return { available: true, source: 'env', resolved_path: path.join(explicitDir, 'electron') };
    }
    const packedBin = path.join(packsRoot, 'electron', 'electron');
    if (isExecutable(packedBin)) {
      return { available: true, source: 'plugin-pack', resolved_path: packedBin };
    }
    const packedDir = path.join(packsRoot, 'electron');
    if (fs.existsSync(packedDir)) {
      const zip = fs.readdirSync(packedDir).find((f) => f.endsWith('.zip'));
      if (zip) {
        return {
          available: true,
          source: 'offline-cache',
          resolved_path: path.join(packedDir, zip),
        };
      }
    }
    return { available: false, source: 'missing', resolved_path: null };
  }

  if (tool.id === 'libslang-source') {
    const prefix = env.VERICORE_SLANG_PREFIX;
    if (prefix && fs.existsSync(path.join(prefix, 'lib', 'libslang.a'))) {
      return { available: true, source: 'env', resolved_path: prefix };
    }
    const tarball = env.VERICORE_SLANG_TARBALL;
    if (tarball && fs.existsSync(tarball)) {
      return { available: true, source: 'env', resolved_path: tarball };
    }
    const slangPackDir = path.join(packsRoot, 'slang');
    if (fs.existsSync(slangPackDir)) {
      const cached = fs.readdirSync(slangPackDir).find((f) => f.endsWith('.tar.gz'));
      if (cached) {
        return {
          available: true,
          source: 'offline-cache',
          resolved_path: path.join(slangPackDir, cached),
        };
      }
    }
    const onPath = findInDirs(pathDirs, tool.binaries);
    if (onPath) return { available: true, source: 'host-path', resolved_path: onPath };
    return { available: false, source: 'missing', resolved_path: null };
  }

  if (tool.id === 'yosys-slang') {
    const candidates = [
      path.join(packsRoot, 'permissive', 'share', 'yosys', 'plugins', 'slang.so'),
      path.join(packsRoot, 'permissive', 'lib', 'yosys', 'plugins', 'slang.so'),
      '/usr/share/yosys/plugins/slang.so',
      '/usr/local/share/yosys/plugins/slang.so',
    ];
    for (const c of candidates) {
      if (fs.existsSync(c)) {
        return { available: true, source: c.startsWith(packsRoot) ? 'plugin-pack' : 'host-path', resolved_path: c };
      }
    }
    if (env.VERICORE_YOSYS_SLANG === '1' || env.VERICORE_YOSYS_SLANG === 'true') {
      return { available: true, source: 'env', resolved_path: 'VERICORE_YOSYS_SLANG=1' };
    }
    return { available: false, source: 'missing', resolved_path: null };
  }

  // Standard resolution: explicit env -> mounted pack -> user opt-in GPL (Tier C only) -> host PATH
  for (const envName of tool.env_vars || []) {
    if (envName === 'PATH') continue;
    const val = env[envName];
    if (!val) continue;
    if (isExecutable(val)) {
      return { available: true, source: 'env', resolved_path: val };
    }
    const inDir = findInDirs([val, path.join(val, 'bin')], tool.binaries);
    if (inDir) {
      return { available: true, source: 'env', resolved_path: inDir };
    }
  }

  // Mounted permissive / weak-copyleft packs
  const packDirs = [];
  if (tool.isolation_tier === 'tier-a-permissive') {
    packDirs.push(path.join(packsRoot, 'permissive', 'bin'));
    packDirs.push(path.join(packsRoot, 'vp-plugin-vericore', 'bin'));
  } else if (tool.isolation_tier === 'tier-b-weak-copyleft') {
    packDirs.push(path.join(packsRoot, 'weak-copyleft', 'bin'));
    packDirs.push(path.join(packsRoot, 'vp-plugin-vericore', 'bin'));
  }
  const inPack = findInDirs(packDirs, tool.binaries);
  if (inPack) {
    return { available: true, source: 'plugin-pack', resolved_path: inPack };
  }

  // Opt-in user-local GPL BYOT directory (never redistributed)
  if (tool.isolation_tier === 'tier-c-gpl-byot') {
    const inOptin = findInDirs([optinGplDir], tool.binaries);
    if (inOptin) {
      return { available: true, source: 'optin-gpl-byot', resolved_path: inOptin };
    }
  }

  // Host PATH discovery
  const onPath = findInDirs(pathDirs, tool.binaries);
  if (onPath) {
    return { available: true, source: 'host-path', resolved_path: onPath };
  }

  // Tier D special note: clean-room FSDB bridge wrapper is always present in VEDA
  if (tool.id === 'commercial-eda-host') {
    const bridge = path.join(repoRoot, 'tools', 'wrappers', 'veda-fsdb-bridge');
    if (isExecutable(bridge)) {
      return {
        available: false,
        source: 'bridge-ready-host-absent',
        resolved_path: bridge,
        note: 'Clean-room veda-fsdb-bridge ready; no host commercial EDA binary on PATH (normal outside enterprise server)',
      };
    }
  }

  return { available: false, source: 'missing', resolved_path: null };
}

function resolveVericoreBinary(repoRoot, env) {
  const packsRoot = env.VEDA_PACKS_DIR || path.join(repoRoot, 'tools', 'packs');
  const candidates = [
    { source: 'env', path: env.VPLATFORM_VERICORE_BIN },
    { source: 'plugin-pack', path: path.join(packsRoot, 'vp-plugin-vericore', 'bin', 'vericore-cli') },
    { source: 'local-checkout', path: path.join(repoRoot, 'components', 'CI-VeriCore', 'target', 'release', 'vericore-cli') },
    { source: 'local-checkout', path: path.join(repoRoot, 'components', 'CI-VeriCore', 'target', 'debug', 'vericore-cli') },
  ];
  for (const c of candidates) {
    if (c.path && isExecutable(c.path)) {
      return { available: true, source: c.source, resolved_path: c.path };
    }
  }
  const onPath = findInDirs((env.PATH || '').split(path.delimiter).filter(Boolean), ['vericore-cli']);
  if (onPath) return { available: true, source: 'host-path', resolved_path: onPath };
  return { available: false, source: 'missing', resolved_path: null };
}

export function buildReport(repoRoot = DEFAULT_ROOT, env = process.env) {
  const manifest = parseTomlFile(path.join(repoRoot, 'manifests', 'components.toml'));
  const versions = parseVersionsEnv(path.join(repoRoot, 'manifests', 'versions.env'));
  const packsRoot = env.VEDA_PACKS_DIR || path.join(repoRoot, 'tools', 'packs');
  const optinGplDir = env.VEDA_OPTIN_GPL_DIR || path.join(os.homedir(), '.veda', 'optin-gpl', 'bin');

  const submodules = (manifest.submodules || []).map((sub) => {
    const actual = getSubmoduleCommit(repoRoot, sub.path);
    return {
      id: sub.id,
      name: sub.name,
      path: sub.path,
      branch: sub.branch,
      version: sub.version,
      spdx_license: sub.spdx_license,
      isolation_tier: sub.isolation_tier,
      expected_commit: sub.commit,
      actual_commit: actual,
      pinned_ok: actual === sub.commit,
    };
  });

  const vericoreEngine = resolveVericoreBinary(repoRoot, env);
  const fsdbBridge = path.join(repoRoot, 'tools', 'wrappers', 'veda-fsdb-bridge');

  const tools = (manifest.tools || []).map((tool) => {
    const res = resolveTool(repoRoot, tool, env);
    return {
      id: tool.id,
      display_name: tool.display_name,
      domain: tool.domain,
      binaries: tool.binaries,
      spdx_license: tool.spdx_license,
      isolation_tier: tool.isolation_tier,
      env_mode: tool.env_mode,
      redistribute_in_default_bundle: tool.redistribute_in_default_bundle,
      used_by: tool.used_by,
      env_vars: tool.env_vars,
      available: res.available,
      source: res.source,
      resolved_path: res.resolved_path,
      note: res.note || (res.available ? 'ready' : 'optional tool not installed; graceful degradation active'),
    };
  });

  // Compute recommended export map for `veda env`
  const exportsMap = {
    VEDA_ROOT: repoRoot,
    VEDA_FSDB_BRIDGE_BIN: isExecutable(fsdbBridge) ? fsdbBridge : '',
  };
  if (vericoreEngine.available && vericoreEngine.resolved_path) {
    exportsMap.VPLATFORM_VERICORE_BIN = vericoreEngine.resolved_path;
  }
  const permBin = path.join(packsRoot, 'permissive', 'bin');
  if (fs.existsSync(permBin)) {
    exportsMap.VERICORE_FORMATTER_DIR = permBin;
    exportsMap.VERICORE_YOSYS_DIR = permBin;
    exportsMap.VERICORE_FORMAL_SOLVER_DIR = permBin;
  }
  const yosysSlangSo = path.join(packsRoot, 'permissive', 'share', 'yosys', 'plugins', 'slang.so');
  if (fs.existsSync(yosysSlangSo)) {
    exportsMap.VERICORE_YOSYS_SLANG = '1';
  }
  const vhdlWorker = findInDirs([permBin], ['vericore-vhdl-worker', 'rust_hdl_worker']);
  if (vhdlWorker) exportsMap.VERICORE_VHDL_WORKER = vhdlWorker;

  const slangCache = path.join(packsRoot, 'slang');
  if (fs.existsSync(slangCache)) exportsMap.VERICORE_SLANG_CACHE_DIR = slangCache;

  const optinGhdl = findInDirs([optinGplDir], ['ghdl']);
  if (optinGhdl) exportsMap.VERICORE_GHDL = optinGhdl;

  const elecBin = path.join(packsRoot, 'electron', 'electron');
  if (isExecutable(elecBin)) exportsMap.VPLATFORM_ELECTRON_BIN = elecBin;

  const vplatformHost = path.join(repoRoot, 'components', 'VPlatform', 'target', 'release', 'vplatform-host');
  if (isExecutable(vplatformHost)) exportsMap.VPLATFORM_HOST_BIN = vplatformHost;

  return {
    integrator: {
      name: manifest.integrator?.name || 'VEDA',
      version: versions.VEDA_VERSION || manifest.integrator?.version || '0.1.0',
      license: manifest.integrator?.license || 'MIT',
      architecture: manifest.integrator?.architecture || 'process-isolated-aggregator',
      root: repoRoot,
    },
    submodules,
    core_binaries: {
      vericore_cli: vericoreEngine,
      veda_fsdb_bridge: {
        available: isExecutable(fsdbBridge),
        source: isExecutable(fsdbBridge) ? 'integrator-wrapper' : 'missing',
        resolved_path: isExecutable(fsdbBridge) ? fsdbBridge : null,
        version: isExecutable(fsdbBridge) ? probeVersion(fsdbBridge, ['--version']) : null,
      },
    },
    tools,
    exports: exportsMap,
  };
}

function shellQuote(val) {
  return `'${String(val).replace(/'/g, `'\\''`)}'`;
}

function printHuman(report) {
  const { integrator, submodules, core_binaries, tools } = report;
  console.log(`VEDA Integrator Doctor v${integrator.version} (${integrator.license} · ${integrator.architecture})`);
  console.log(`Root: ${integrator.root}\n`);

  console.log('=== Core Upstream Submodules (dev baseline) ===');
  for (const s of submodules) {
    const flag = s.pinned_ok ? 'OK' : 'MISMATCH';
    const sha = s.actual_commit ? s.actual_commit.slice(0, 12) : 'MISSING';
    console.log(
      `  [${flag.padEnd(8)}] ${s.name.padEnd(12)} v${s.version} (${s.branch} @ ${sha}) | ${s.spdx_license.padEnd(14)} | ${s.isolation_tier}`,
    );
  }

  console.log('\n=== Core Process-Isolated Bridges ===');
  const vc = core_binaries.vericore_cli;
  console.log(
    `  [${(vc.available ? 'READY' : 'UNBUILT').padEnd(8)}] vericore-cli       (${vc.source}) -> ${vc.resolved_path || 'run ./bin/veda assemble or cargo build in components/CI-VeriCore'}`,
  );
  const fb = core_binaries.veda_fsdb_bridge;
  console.log(
    `  [${(fb.available ? 'READY' : 'MISSING').padEnd(8)}] veda-fsdb-bridge   (${fb.source}) -> ${fb.resolved_path || 'missing'}`,
  );

  console.log('\n=== 16 Real Mounted Third-Party Enhancement Tools (4-Tier License Isolation) ===');
  let availCount = 0;
  for (const t of tools) {
    if (t.available) availCount += 1;
    const status = t.available ? 'FOUND' : 'OPT-OFF';
    const redist = t.redistribute_in_default_bundle ? 'bundle-ok' : 'no-redist';
    console.log(
      `  [${status.padEnd(7)}] ${t.id.padEnd(22)} | ${t.isolation_tier.padEnd(20)} | ${t.env_mode.padEnd(16)} | ${redist.padEnd(9)} | ${t.spdx_license}`,
    );
    if (t.resolved_path) {
      console.log(`            -> (${t.source}) ${t.resolved_path}`);
    }
  }
  console.log(
    `\nSummary: ${submodules.filter((s) => s.pinned_ok).length}/${submodules.length} submodules pinned OK, ${availCount}/${tools.length} optional enhancement tools active on this machine.`,
  );
  console.log('Note: Missing optional third-party tools degrade gracefully without breaking core VPlatform + CI-VeriCore workflows.');
}

function main() {
  const args = process.argv.slice(2);
  let jsonMode = false;
  let envMode = false;
  let rootOverride = DEFAULT_ROOT;

  for (let i = 0; i < args.length; i += 1) {
    const a = args[i];
    if (a === '--json') jsonMode = true;
    else if (a === '--env') envMode = true;
    else if (a === '--root' && args[i + 1]) {
      rootOverride = path.resolve(args[i + 1]);
      i += 1;
    } else if (a === '-h' || a === '--help') {
      console.log('Usage: toolchain-doctor.mjs [--json | --env] [--root <veda-root>]');
      return;
    } else {
      console.error(`error: unknown argument '${a}'`);
      process.exit(2);
    }
  }

  const report = buildReport(rootOverride, process.env);
  if (envMode) {
    for (const [k, v] of Object.entries(report.exports)) {
      if (v) console.log(`export ${k}=${shellQuote(v)}`);
    }
    return;
  }
  if (jsonMode) {
    console.log(JSON.stringify(report, null, 2));
    return;
  }
  printHuman(report);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
