#!/usr/bin/env node
/**
 * VEDA Toolchain Doctor & Environment Exporter (`bin/veda doctor` & `bin/veda env`).
 *
 * Checks core engines (`VPlatform` + `CI-VeriCore`), `veda-fsdb-bridge`, and all 16
 * optional enhancement tools across mounted tool packs, local tool directories,
 * host PATH, and upstream environment variables.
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
  const localToolsDir =
    env.VEDA_LOCAL_TOOLS_DIR || path.join(os.homedir(), '.veda', 'local-tools', 'bin');
  const packsRoot = env.VEDA_PACKS_DIR || path.join(repoRoot, 'tools', 'packs');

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
      return { available: true, source: 'tool-pack', resolved_path: packedBin };
    }
    const packedDir = path.join(packsRoot, 'electron');
    if (fs.existsSync(packedDir)) {
      const zip = fs.readdirSync(packedDir).find((f) => f.endsWith('.zip'));
      if (zip) return { available: true, source: 'offline-cache', resolved_path: path.join(packedDir, zip) };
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
    const slangCliBin = path.join(packsRoot, 'permissive', 'bin', 'slang');
    if (isExecutable(slangCliBin)) {
      return { available: true, source: 'tool-pack', resolved_path: slangCliBin };
    }
    if (fs.existsSync(slangPackDir)) {
      const cached = fs.readdirSync(slangPackDir).find((f) => f.endsWith('.tar.gz'));
      if (cached) {
        return { available: true, source: 'offline-cache', resolved_path: path.join(slangPackDir, cached) };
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
        return { available: true, source: c.startsWith(packsRoot) ? 'tool-pack' : 'host-path', resolved_path: c };
      }
    }
    if (env.VERICORE_YOSYS_SLANG === '1' || env.VERICORE_YOSYS_SLANG === 'true') {
      return { available: true, source: 'env', resolved_path: 'VERICORE_YOSYS_SLANG=1' };
    }
    return { available: false, source: 'missing', resolved_path: null };
  }

  for (const envName of tool.env_vars || []) {
    if (envName === 'PATH') continue;
    const val = env[envName];
    if (!val) continue;
    if (isExecutable(val)) return { available: true, source: 'env', resolved_path: val };
    const inDir = findInDirs([val, path.join(val, 'bin')], tool.binaries);
    if (inDir) return { available: true, source: 'env', resolved_path: inDir };
  }

  const packDirs = [];
  if (tool.mount_scope === 'bundled-pack') {
    packDirs.push(path.join(packsRoot, 'permissive', 'bin'));
    packDirs.push(path.join(packsRoot, 'vp-plugin-vericore', 'bin'));
  } else if (tool.mount_scope === 'engine-daemon') {
    packDirs.push(path.join(packsRoot, 'surfer', 'bin'));
    packDirs.push(path.join(packsRoot, 'vp-plugin-vericore', 'bin'));
  }
  const inPack = findInDirs(packDirs, tool.binaries);
  if (inPack) return { available: true, source: 'tool-pack', resolved_path: inPack };

  if (tool.id === 'ghdl-and-host-git') {
    const packedGhdl = findInDirs(
      [path.join(packsRoot, 'ghdl', 'bin'), path.join(packsRoot, 'oss-cad', 'bin')],
      ['ghdl'],
    );
    if (packedGhdl) return { available: true, source: 'tool-pack', resolved_path: packedGhdl };
    const inLocal = findInDirs([localToolsDir], ['ghdl']);
    if (inLocal) return { available: true, source: 'local-tools', resolved_path: inLocal };
    const hostGhdl = findInDirs(pathDirs, ['ghdl']);
    if (hostGhdl) return { available: true, source: 'host-path', resolved_path: hostGhdl };
    const hostGit = findInDirs(pathDirs, ['git']);
    if (hostGit) return { available: true, source: 'host-path', resolved_path: hostGit };
    return { available: false, source: 'missing', resolved_path: null };
  }

  if (tool.mount_scope === 'local-tool') {
    const inLocal = findInDirs([localToolsDir], tool.binaries);
    if (inLocal) return { available: true, source: 'local-tools', resolved_path: inLocal };
  }

  const onPath = findInDirs(pathDirs, tool.binaries);
  if (onPath) return { available: true, source: 'host-path', resolved_path: onPath };

  if (tool.id === 'commercial-eda-host') {
    const bridge = path.join(repoRoot, 'tools', 'wrappers', 'veda-fsdb-bridge');
    if (isExecutable(bridge)) {
      return {
        available: false,
        source: 'bridge-ready',
        resolved_path: bridge,
        note: 'veda-fsdb-bridge ready; no host commercial EDA binary on PATH',
      };
    }
  }

  return { available: false, source: 'missing', resolved_path: null };
}

function resolveVericoreBinary(repoRoot, env, vedaVersion = '0.1.0') {
  const packsRoot = env.VEDA_PACKS_DIR || path.join(repoRoot, 'tools', 'packs');
  const arch = os.arch() === 'x64' ? 'x86_64' : os.arch();
  const candidates = [
    { source: 'env', path: env.VPLATFORM_VERICORE_BIN },
    { source: 'tool-pack', path: path.join(packsRoot, 'vp-plugin-vericore', 'bin', 'vericore-cli') },
    {
      source: 'assembled-bundle',
      path: path.join(
        repoRoot,
        'dist',
        `veda-${vedaVersion}-linux-${arch}`,
        'plugins',
        'vp-plugin-vericore',
        'bin',
        'vericore-cli',
      ),
    },
    {
      source: 'local-build',
      path: path.join(
        repoRoot,
        'components',
        'CI-VeriCore',
        'target',
        `${arch}-unknown-linux-gnu`,
        'release',
        'vericore-cli',
      ),
    },
    { source: 'local-build', path: path.join(repoRoot, 'components', 'CI-VeriCore', 'target', 'release', 'vericore-cli') },
    { source: 'local-build', path: path.join(repoRoot, 'components', 'CI-VeriCore', 'target', 'debug', 'vericore-cli') },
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
  const localToolsDir =
    env.VEDA_LOCAL_TOOLS_DIR || path.join(os.homedir(), '.veda', 'local-tools', 'bin');

  const submodules = (manifest.submodules || []).map((sub) => {
    const actual = getSubmoduleCommit(repoRoot, sub.path);
    return {
      id: sub.id,
      name: sub.name,
      path: sub.path,
      branch: sub.branch,
      version: sub.version,
      spdx_license: sub.spdx_license,
      mount_scope: sub.mount_scope,
      expected_commit: sub.commit,
      actual_commit: actual,
      pinned_ok: actual === sub.commit,
    };
  });

  const vericoreEngine = resolveVericoreBinary(
    repoRoot,
    env,
    versions.VEDA_VERSION || manifest.suite?.version || '0.1.0',
  );
  const fsdbBridge = path.join(repoRoot, 'tools', 'wrappers', 'veda-fsdb-bridge');

  const tools = (manifest.tools || []).map((tool) => {
    const res = resolveTool(repoRoot, tool, env);
    return {
      id: tool.id,
      display_name: tool.display_name,
      domain: tool.domain,
      binaries: tool.binaries,
      spdx_license: tool.spdx_license,
      mount_scope: tool.mount_scope,
      env_mode: tool.env_mode,
      bundle_by_default: tool.bundle_by_default,
      used_by: tool.used_by,
      env_vars: tool.env_vars,
      available: res.available,
      source: res.source,
      resolved_path: res.resolved_path,
      note: res.note || (res.available ? 'ready' : 'optional tool not installed; core features unaffected'),
    };
  });

  const hasExplicit = (key) => typeof env[key] === 'string' && env[key].trim().length > 0;
  const exportsMap = {
    VEDA_ROOT: repoRoot,
  };
  const setExport = (key, fallbackValue) => {
    if (hasExplicit(key)) {
      exportsMap[key] = env[key];
    } else if (fallbackValue) {
      exportsMap[key] = fallbackValue;
    }
  };

  setExport('VEDA_FSDB_BRIDGE_BIN', isExecutable(fsdbBridge) ? fsdbBridge : '');
  setExport(
    'VPLATFORM_VERICORE_BIN',
    vericoreEngine.available && vericoreEngine.resolved_path ? vericoreEngine.resolved_path : '',
  );

  const permBin = path.join(packsRoot, 'permissive', 'bin');
  const permBinFallback = fs.existsSync(permBin) ? permBin : '';
  if (hasExplicit('VERICORE_FORMATTER')) {
    exportsMap.VERICORE_FORMATTER = env.VERICORE_FORMATTER;
    if (hasExplicit('VERICORE_FORMATTER_DIR')) exportsMap.VERICORE_FORMATTER_DIR = env.VERICORE_FORMATTER_DIR;
  } else {
    setExport('VERICORE_FORMATTER_DIR', permBinFallback);
  }
  if (hasExplicit('VERICORE_YOSYS')) {
    exportsMap.VERICORE_YOSYS = env.VERICORE_YOSYS;
    if (hasExplicit('VERICORE_YOSYS_DIR')) exportsMap.VERICORE_YOSYS_DIR = env.VERICORE_YOSYS_DIR;
  } else {
    setExport('VERICORE_YOSYS_DIR', permBinFallback);
  }
  if (hasExplicit('VERICORE_FORMAL_SOLVER')) {
    exportsMap.VERICORE_FORMAL_SOLVER = env.VERICORE_FORMAL_SOLVER;
    if (hasExplicit('VERICORE_FORMAL_SOLVER_DIR')) {
      exportsMap.VERICORE_FORMAL_SOLVER_DIR = env.VERICORE_FORMAL_SOLVER_DIR;
    }
  } else {
    setExport('VERICORE_FORMAL_SOLVER_DIR', permBinFallback);
  }

  const yosysSlangSo = path.join(packsRoot, 'permissive', 'share', 'yosys', 'plugins', 'slang.so');
  setExport('VERICORE_YOSYS_SLANG', fs.existsSync(yosysSlangSo) ? '1' : '');

  const vhdlWorker = findInDirs([permBin], ['vericore-vhdl-worker', 'rust_hdl_worker']);
  setExport('VERICORE_VHDL_WORKER', vhdlWorker || '');

  const slangCache = path.join(packsRoot, 'slang');
  setExport('VERICORE_SLANG_CACHE_DIR', fs.existsSync(slangCache) ? slangCache : '');

  const packedGhdl = findInDirs(
    [path.join(packsRoot, 'ghdl', 'bin'), path.join(packsRoot, 'oss-cad', 'bin')],
    ['ghdl'],
  );
  const localGhdl = findInDirs([localToolsDir], ['ghdl']);
  setExport('VERICORE_GHDL', packedGhdl || localGhdl || '');

  const packedSurfer = findInDirs([path.join(packsRoot, 'surfer', 'bin')], ['surfer']);
  setExport('VEDA_SURFER_BIN', packedSurfer || '');

  const elecBin = path.join(packsRoot, 'electron', 'electron');
  const explicitElecDirBin =
    hasExplicit('VPLATFORM_ELECTRON_DIR') && isExecutable(path.join(env.VPLATFORM_ELECTRON_DIR, 'electron'))
      ? path.join(env.VPLATFORM_ELECTRON_DIR, 'electron')
      : '';
  setExport('VPLATFORM_ELECTRON_BIN', explicitElecDirBin || (isExecutable(elecBin) ? elecBin : ''));

  const vplatformHost = path.join(repoRoot, 'components', 'VPlatform', 'target', 'release', 'vplatform-host');
  setExport('VPLATFORM_HOST_BIN', isExecutable(vplatformHost) ? vplatformHost : '');

  return {
    suite: {
      name: manifest.suite?.name || 'VEDA',
      version: versions.VEDA_VERSION || manifest.suite?.version || '0.1.0',
      license: manifest.suite?.license || 'MIT',
      root: repoRoot,
    },
    submodules,
    core_binaries: {
      vericore_cli: vericoreEngine,
      veda_fsdb_bridge: {
        available: isExecutable(fsdbBridge),
        source: isExecutable(fsdbBridge) ? 'built-in-wrapper' : 'missing',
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
  const { suite, submodules, core_binaries, tools } = report;
  console.log(`VEDA Toolchain Doctor v${suite.version}`);
  console.log(`Root: ${suite.root}\n`);

  console.log('=== Core Engines ===');
  for (const s of submodules) {
    const flag = s.pinned_ok ? 'OK' : 'MISMATCH';
    const sha = s.actual_commit ? s.actual_commit.slice(0, 12) : 'MISSING';
    console.log(
      `  [${flag.padEnd(8)}] ${s.name.padEnd(12)} v${s.version} (${s.branch} @ ${sha}) | ${s.mount_scope}`,
    );
  }

  console.log('\n=== Core Runtime Executables & Wrappers ===');
  const vc = core_binaries.vericore_cli;
  console.log(
    `  [${(vc.available ? 'READY' : 'UNBUILT').padEnd(8)}] vericore-cli       (${vc.source}) -> ${vc.resolved_path || 'run ./bin/veda assemble --full or cargo build in components/CI-VeriCore'}`,
  );
  const fb = core_binaries.veda_fsdb_bridge;
  console.log(
    `  [${(fb.available ? 'READY' : 'MISSING').padEnd(8)}] veda-fsdb-bridge   (${fb.source}) -> ${fb.resolved_path || 'missing'}`,
  );

  console.log('\n=== 16 Supported Enhancement Tools & Runtime Mounts ===');
  let availCount = 0;
  for (const t of tools) {
    if (t.available) availCount += 1;
    const status = t.available ? 'FOUND' : 'OPT-OFF';
    console.log(
      `  [${status.padEnd(7)}] ${t.id.padEnd(22)} | ${t.domain.padEnd(15)} | ${t.env_mode.padEnd(16)} | ${t.mount_scope}`,
    );
    if (t.resolved_path) {
      console.log(`            -> (${t.source}) ${t.resolved_path}`);
    }
  }
  console.log(
    `\nSummary: ${submodules.filter((s) => s.pinned_ok).length}/${submodules.length} core submodules synced, ${availCount}/${tools.length} optional tools detected on this machine.`,
  );
  console.log('Note: Optional tools degrade gracefully when absent; core RTL editing, 68-rule Lint, Schematic, and VCD/FST/GHW Waveforms work out of the box.');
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
