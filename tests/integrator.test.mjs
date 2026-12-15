import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { parseTomlFile, parseVersionsEnv } from '../scripts/lib/toml-lite.mjs';
import { buildReport } from '../scripts/toolchain-doctor.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

function encodeRpc(obj) {
  const body = Buffer.from(JSON.stringify(obj), 'utf8');
  return Buffer.concat([Buffer.from(`Content-Length: ${body.length}\r\n\r\n`, 'ascii'), body]);
}

function createRpcClient(cmd, args, env) {
  const child = spawn(cmd, args, { env, stdio: ['pipe', 'pipe', 'pipe'] });
  let buf = Buffer.alloc(0);
  const pending = new Map();

  child.stdout.on('data', (chunk) => {
    buf = Buffer.concat([buf, chunk]);
    while (true) {
      const sep = buf.indexOf('\r\n\r\n');
      if (sep < 0) break;
      const header = buf.slice(0, sep).toString('ascii');
      const m = /content-length:\s*(\d+)/i.exec(header);
      if (!m) break;
      const len = Number(m[1]);
      const end = sep + 4 + len;
      if (buf.length < end) break;
      const msg = JSON.parse(buf.slice(sep + 4, end).toString('utf8'));
      buf = buf.slice(end);
      if (pending.has(msg.id)) {
        const { resolve } = pending.get(msg.id);
        pending.delete(msg.id);
        resolve(msg);
      }
    }
  });

  let nextId = 1;
  return {
    request(method, params) {
      const id = nextId++;
      return new Promise((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error(`RPC timeout for ${method}`)), 5000);
        pending.set(id, {
          resolve: (msg) => {
            clearTimeout(timer);
            resolve(msg);
          },
        });
        child.stdin.write(encodeRpc({ jsonrpc: '2.0', id, method, params }));
      });
    },
    close() {
      child.stdin.end();
      return new Promise((resolve) => child.on('exit', resolve));
    },
  };
}

test('manifests/versions.env and components.toml match real VPlatform and CI-VeriCore source contracts verbatim', () => {
  const vedaVersions = parseVersionsEnv(path.join(REPO_ROOT, 'manifests', 'versions.env'));
  const vpVersions = parseVersionsEnv(
    path.join(REPO_ROOT, 'components', 'VPlatform', 'scripts', 'versions.env'),
  );
  const vcVersions = parseVersionsEnv(
    path.join(REPO_ROOT, 'components', 'CI-VeriCore', 'scripts', 'versions.env'),
  );
  const vpPkg = JSON.parse(
    fs.readFileSync(path.join(REPO_ROOT, 'components', 'VPlatform', 'package.json'), 'utf8'),
  );
  const vcCargoToml = fs.readFileSync(
    path.join(REPO_ROOT, 'components', 'CI-VeriCore', 'Cargo.toml'),
    'utf8',
  );
  const vcCargoVersionMatch = /^version\s*=\s*"([^"]+)"/m.exec(vcCargoToml);
  assert.ok(vcCargoVersionMatch, 'CI-VeriCore/Cargo.toml must declare workspace version');

  assert.equal(vedaVersions.VPLATFORM_VERSION, vpPkg.version);
  assert.equal(vedaVersions.VERICORE_VERSION, vcCargoVersionMatch[1]);
  assert.equal(vedaVersions.VPLATFORM_ELECTRON_VERSION, vpVersions.VPLATFORM_ELECTRON_VERSION);
  assert.equal(
    vedaVersions.VPLATFORM_ELECTRON_LINUX_X64_SHA256,
    vpVersions.VPLATFORM_ELECTRON_LINUX_X64_SHA256,
  );
  assert.equal(vedaVersions.SLANG_VERSION, vcVersions.SLANG_VERSION);
  assert.equal(vedaVersions.SLANG_SHA256, vcVersions.SLANG_SHA256);

  const formatterRs = fs.readFileSync(
    path.join(REPO_ROOT, 'components', 'CI-VeriCore', 'crates', 'vericore-lsp', 'src', 'formatter.rs'),
    'utf8',
  );
  const formalDiscRs = fs.readFileSync(
    path.join(REPO_ROOT, 'components', 'CI-VeriCore', 'crates', 'vericore-formal', 'src', 'discovery.rs'),
    'utf8',
  );
  const vhdlDiscRs = fs.readFileSync(
    path.join(REPO_ROOT, 'components', 'CI-VeriCore', 'crates', 'vericore-vhdl', 'src', 'discovery.rs'),
    'utf8',
  );
  const vpVeriCoreTs = fs.readFileSync(
    path.join(REPO_ROOT, 'components', 'VPlatform', 'plugins', 'vp-plugin-vericore', 'src', 'index.ts'),
    'utf8',
  );

  assert.ok(vpVeriCoreTs.includes('VPLATFORM_VERICORE_BIN'));
  assert.ok(vpVeriCoreTs.includes('bin/vericore-cli'));

  for (const token of ['verible-verilog-format', 'slang-format', 'VERICORE_FORMATTER', 'VERICORE_FORMATTER_DIR']) {
    assert.ok(formatterRs.includes(token), `formatter.rs must reference ${token}`);
  }
  for (const token of [
    'yosys',
    'sby',
    'rIC3',
    'btormc',
    'bitwuzla',
    'yosys-smtbmc',
    'z3',
    'VERICORE_YOSYS',
    'VERICORE_YOSYS_SLANG',
    'VERICORE_FORMAL_SOLVER',
  ]) {
    assert.ok(formalDiscRs.includes(token), `formal/discovery.rs must reference ${token}`);
  }
  for (const token of ['vericore-vhdl-worker', 'rust_hdl_worker', 'ghdl', 'VERICORE_VHDL_WORKER', 'VERICORE_GHDL']) {
    assert.ok(vhdlDiscRs.includes(token), `vhdl/discovery.rs must reference ${token}`);
  }

  const manifest = parseTomlFile(path.join(REPO_ROOT, 'manifests', 'components.toml'));
  assert.equal(manifest.suite.version, vedaVersions.VEDA_VERSION);
  assert.equal(manifest.submodules.length, 2);
  assert.equal(manifest.tools.length, 16);

  const vpSub = manifest.submodules.find((s) => s.id === 'vplatform');
  const vcSub = manifest.submodules.find((s) => s.id === 'ci-vericore');
  assert.ok(vpSub && vcSub);
  assert.equal(vpSub.branch, vedaVersions.VPLATFORM_BRANCH);
  assert.equal(vpSub.commit, vedaVersions.VPLATFORM_COMMIT_SHA);
  assert.equal(vpSub.version, vedaVersions.VPLATFORM_VERSION);
  assert.equal(vcSub.branch, vedaVersions.VERICORE_BRANCH);
  assert.equal(vcSub.commit, vedaVersions.VERICORE_COMMIT_SHA);
  assert.equal(vcSub.version, vedaVersions.VERICORE_VERSION);
});

test('tools/wrappers/veda-fsdb-bridge implements VPlatform SubprocessWaveBackend Content-Length JSON-RPC 2.0 protocol', async () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'veda_fsdb_test_'));
  try {
    const vcdContent = [
      '$timescale 1ns $end',
      '$scope module tb_top $end',
      '$scope module dut $end',
      '$var wire 1 ! clk $end',
      '$var wire 8 " data [7:0] $end',
      '$var wire 1 # bus [0] $end',
      '$var wire 1 $ bus [1] $end',
      '$var wire 4 % vec [7:4] $end',
      '$var wire 4 & vec [3:0] $end',
      '$upscope $end',
      '$upscope $end',
      '$enddefinitions $end',
      '#0',
      '0!',
      'bxxxxxxxx "',
      '0#',
      '1$',
      'b0011 %',
      'b1100 &',
      '#10',
      '1!',
      'b10100101 "',
      '1#',
      '0$',
      'b1010 %',
      'b0101 &',
      '#20',
      '0!',
      'b1111zzzz "',
      '0#',
      '1$',
      'b1111 %',
      'bzzzz &',
      '',
    ].join('\n');
    const vcdPath = path.join(tmpDir, 'sample.vcd');
    fs.writeFileSync(vcdPath, vcdContent, 'utf8');

    const fakeFsdb = path.join(tmpDir, 'sample.fsdb');
    fs.writeFileSync(fakeFsdb, 'SYNTHETIC-FSDB-PLACEHOLDER', 'utf8');
    const mockFsdb2Vcd = path.join(tmpDir, 'mock-fsdb2vcd');
    fs.writeFileSync(
      mockFsdb2Vcd,
      `#!/usr/bin/env bash\nset -euo pipefail\ncp '${vcdPath}' "$3"\n`,
      { mode: 0o755 },
    );

    const bridgeBin = path.join(REPO_ROOT, 'tools', 'wrappers', 'veda-fsdb-bridge');
    const rpc = createRpcClient(bridgeBin, [], {
      ...process.env,
      VEDA_FSDB2VCD_BIN: mockFsdb2Vcd,
    });

    const openRes = await rpc.request('wave/open', { path: fakeFsdb });
    assert.equal(openRes.error, undefined);
    assert.equal(openRes.result.format, 'fsdb-via-bridge');
    assert.equal(openRes.result.timescale, '1ns');
    assert.equal(openRes.result.timescale_fs, 1_000_000);
    assert.equal(openRes.result.max_time_ps, 20_000);
    assert.equal(openRes.result.scope_count, 2);
    assert.equal(openRes.result.signal_count, 6);

    const scopesRes = await rpc.request('wave/listScopes', { parent_path: null });
    assert.deepEqual(
      scopesRes.result.scopes.map((s) => s.full_path),
      ['tb_top'],
    );

    const sigsRes = await rpc.request('wave/listSignals', {
      scope_path: 'tb_top.dut',
      filter: null,
      offset: 0,
      limit: 10,
    });
    assert.equal(sigsRes.result.total, 6);
    assert.deepEqual(
      sigsRes.result.signals.map((s) => s.full_path),
      [
        'tb_top.dut.clk',
        'tb_top.dut.data',
        'tb_top.dut.bus[0]',
        'tb_top.dut.bus[1]',
        'tb_top.dut.vec[7:4]',
        'tb_top.dut.vec[3:0]',
      ],
    );

    const valAt10 = await rpc.request('wave/queryValuesAtTime', {
      paths: [
        'tb_top.dut.clk',
        'tb_top.dut.data',
        'tb_top.dut.data[3:0]',
        'tb_top.dut.bus[0]',
        'tb_top.dut.bus[1]',
        'tb_top.dut.vec[7:4]',
        'tb_top.dut.vec[3:0]',
      ],
      time_ps: 10_000,
      format: 'hex',
    });
    assert.deepEqual(valAt10.result.values, {
      'tb_top.dut.clk': '1',
      'tb_top.dut.data': '0xA5',
      'tb_top.dut.data[3:0]': '0x5',
      'tb_top.dut.bus[0]': '1',
      'tb_top.dut.bus[1]': '0',
      'tb_top.dut.vec[7:4]': '0xA',
      'tb_top.dut.vec[3:0]': '0x5',
    });

    const valAt20 = await rpc.request('wave/queryValuesAtTime', {
      paths: ['tb_top.dut.data', 'tb_top.dut.bus[0]', 'tb_top.dut.bus[1]'],
      time_ps: 20_000,
      format: 'hex',
    });
    assert.equal(valAt20.result.values['tb_top.dut.data'], '0xFZ');
    assert.equal(valAt20.result.values['tb_top.dut.bus[0]'], '0');
    assert.equal(valAt20.result.values['tb_top.dut.bus[1]'], '1');

    const transRes = await rpc.request('wave/queryTransitions', {
      paths: ['tb_top.dut.data', 'tb_top.dut.bus[0]', 'tb_top.dut.bus[1]'],
      start_time_ps: 5_000,
      end_time_ps: 25_000,
      format: 'hex',
    });
    assert.equal(transRes.result.tracks.length, 3);
    assert.equal(transRes.result.tracks[0].initial_value, '0xXX');
    assert.deepEqual(transRes.result.tracks[0].transitions, [
      [10_000, '0xA5'],
      [20_000, '0xFZ'],
    ]);
    assert.equal(transRes.result.tracks[1].path, 'tb_top.dut.bus[0]');
    assert.equal(transRes.result.tracks[1].initial_value, '0');
    assert.deepEqual(transRes.result.tracks[1].transitions, [
      [10_000, '1'],
      [20_000, '0'],
    ]);
    assert.equal(transRes.result.tracks[2].path, 'tb_top.dut.bus[1]');
    assert.equal(transRes.result.tracks[2].initial_value, '1');
    assert.deepEqual(transRes.result.tracks[2].transitions, [
      [10_000, '0'],
      [20_000, '1'],
    ]);

    const closeRes = await rpc.request('wave/close', {});
    assert.equal(closeRes.result.closed, true);
    await rpc.close();
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('bin/veda stages packs, resolves local tools, and passes sync --check and assemble --dry-run', () => {
  const vedaBin = path.join(REPO_ROOT, 'bin', 'veda');
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'veda_cli_test_'));
  try {
    const mockSrc = path.join(tmpDir, 'mock-src');
    const mockPacks = path.join(tmpDir, 'packs');
    const mockEmptyPacks = path.join(tmpDir, 'empty-packs');
    const mockLocal = path.join(tmpDir, 'local-tools');
    fs.mkdirSync(mockSrc, { recursive: true });
    for (const binName of [
      'verible-verilog-format',
      'slang',
      'yosys',
      'yosys-smtbmc',
      'sby',
      'rIC3',
      'btormc',
      'bitwuzla',
      'z3',
      'ghdl',
      'surfer',
    ]) {
      fs.writeFileSync(path.join(mockSrc, binName), '#!/bin/sh\necho mock 1.0\n', { mode: 0o755 });
    }
    fs.writeFileSync(path.join(mockSrc, 'slang.so'), 'FAKE_SLANG_SO');

    execFileSync(vedaBin, ['fetch-tools', '--scope', 'pack', '--from-dir', mockSrc], {
      env: { ...process.env, VEDA_PACKS_DIR: mockPacks },
      stdio: 'pipe',
    });
    execFileSync(vedaBin, ['fetch-tools', '--scope', 'local-vhdl', '--from-dir', mockSrc], {
      env: { ...process.env, VEDA_LOCAL_TOOLS_DIR: mockLocal },
      stdio: 'pipe',
    });

    // Offline --scope pack --from-dir must populate the complete layout required by dual assembly.
    for (const rel of [
      'permissive/bin/verible-verilog-format',
      'permissive/bin/slang',
      'permissive/bin/yosys',
      'permissive/bin/yosys-smtbmc',
      'permissive/share/yosys/plugins/slang.so',
      'permissive/bin/sby',
      'permissive/bin/rIC3',
      'permissive/bin/btormc',
      'permissive/bin/bitwuzla',
      'permissive/bin/z3',
      'ghdl/bin/ghdl',
      'surfer/bin/surfer',
    ]) {
      assert.ok(fs.existsSync(path.join(mockPacks, rel)), `expected offline staged path: ${rel}`);
    }

    const report = buildReport(REPO_ROOT, {
      ...process.env,
      VEDA_PACKS_DIR: mockPacks,
      VEDA_LOCAL_TOOLS_DIR: mockLocal,
      PATH: '/nonexistent-isolated-path',
    });
    const byId = new Map(report.tools.map((t) => [t.id, t]));
    assert.equal(byId.get('verible-format').available, true);
    assert.equal(byId.get('verible-format').source, 'tool-pack');
    assert.equal(byId.get('yosys').available, true);
    assert.equal(byId.get('ric3').available, true);
    assert.equal(byId.get('surfer-wcp').available, true);
    assert.equal(byId.get('surfer-wcp').source, 'tool-pack');
    assert.equal(byId.get('ghdl-and-host-git').available, true);
    assert.equal(byId.get('ghdl-and-host-git').source, 'tool-pack');
    assert.equal(report.exports.VERICORE_FORMATTER_DIR, path.join(mockPacks, 'permissive', 'bin'));
    assert.equal(report.exports.VERICORE_GHDL, path.join(mockPacks, 'ghdl', 'bin', 'ghdl'));
    assert.equal(report.exports.VEDA_SURFER_BIN, path.join(mockPacks, 'surfer', 'bin', 'surfer'));

    // Explicit environment overrides must be preserved even when tools packs exist.
    const explicitBinDir = path.join(tmpDir, 'explicit-bins');
    fs.mkdirSync(explicitBinDir, { recursive: true });
    for (const binName of ['ghdl', 'surfer', 'electron']) {
      fs.writeFileSync(path.join(explicitBinDir, binName), '#!/bin/sh\necho explicit 1.0\n', {
        mode: 0o755,
      });
    }
    fs.mkdirSync(path.join(mockPacks, 'electron'), { recursive: true });
    fs.writeFileSync(path.join(mockPacks, 'electron', 'electron'), '#!/bin/sh\necho packed\n', {
      mode: 0o755,
    });
    const overrideReport = buildReport(REPO_ROOT, {
      ...process.env,
      VEDA_PACKS_DIR: mockPacks,
      VEDA_LOCAL_TOOLS_DIR: mockLocal,
      PATH: '/nonexistent-isolated-path',
      VERICORE_GHDL: path.join(explicitBinDir, 'ghdl'),
      VEDA_SURFER_BIN: path.join(explicitBinDir, 'surfer'),
      VPLATFORM_ELECTRON_BIN: path.join(explicitBinDir, 'electron'),
      VERICORE_FORMATTER_DIR: explicitBinDir,
      VERICORE_YOSYS_SLANG: '0',
    });
    assert.equal(overrideReport.exports.VERICORE_GHDL, path.join(explicitBinDir, 'ghdl'));
    assert.equal(overrideReport.exports.VEDA_SURFER_BIN, path.join(explicitBinDir, 'surfer'));
    assert.equal(overrideReport.exports.VPLATFORM_ELECTRON_BIN, path.join(explicitBinDir, 'electron'));
    assert.equal(overrideReport.exports.VERICORE_FORMATTER_DIR, explicitBinDir);
    assert.equal(overrideReport.exports.VERICORE_YOSYS_SLANG, '0');

    // Without packs, local-vhdl staging resolves as local-tools.
    const localOnlyReport = buildReport(REPO_ROOT, {
      ...process.env,
      VEDA_PACKS_DIR: mockEmptyPacks,
      VEDA_LOCAL_TOOLS_DIR: mockLocal,
      PATH: '/nonexistent-isolated-path',
    });
    const localGhdl = localOnlyReport.tools.find((t) => t.id === 'ghdl-and-host-git');
    assert.equal(localGhdl.available, true);
    assert.equal(localGhdl.source, 'local-tools');
    assert.equal(localOnlyReport.exports.VERICORE_GHDL, path.join(mockLocal, 'ghdl'));

    const syncOut = execFileSync(vedaBin, ['sync', '--check'], { encoding: 'utf8' });
    assert.ok(syncOut.includes('submodules sync OK'));

    const asmOut = execFileSync(vedaBin, ['assemble', '--dry-run', '--package-mode', 'dual'], {
      encoding: 'utf8',
    });
    assert.ok(asmOut.includes('assemble dry-run OK'));
    assert.ok(asmOut.includes('veda-0.1.0-tools-linux-'));
    assert.ok(asmOut.includes('/SHA256SUMS'));

    // Headless dry-run must use distinct headless tools archive and SHA256SUMS-headless names.
    const headlessOut = execFileSync(
      vedaBin,
      ['assemble', '--dry-run', '--package-mode', 'dual', '--headless'],
      { encoding: 'utf8' },
    );
    assert.ok(headlessOut.includes('assemble dry-run OK'));
    assert.ok(headlessOut.includes('veda-0.1.0-headless-tools-linux-'));
    assert.ok(headlessOut.includes('/SHA256SUMS-headless'));
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('generated ./veda --doctor-tools fails closed when bundled vericore-cli loader fails', () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'veda_doctor_neg_'));
  try {
    const bundleDir = path.join(tmpDir, 'bundle');
    fs.mkdirSync(path.join(bundleDir, 'runtime', 'lib'), { recursive: true });
    fs.mkdirSync(path.join(bundleDir, 'plugins', 'vp-plugin-vericore', 'bin'), { recursive: true });
    fs.mkdirSync(path.join(bundleDir, 'tools', 'wrappers'), { recursive: true });
    fs.mkdirSync(path.join(bundleDir, 'tools', 'packs', 'permissive', 'bin'), { recursive: true });
    fs.mkdirSync(path.join(bundleDir, 'tools', 'packs', 'permissive', 'share', 'yosys', 'plugins'), {
      recursive: true,
    });
    fs.mkdirSync(path.join(bundleDir, 'tools', 'packs', 'ghdl', 'bin'), { recursive: true });
    fs.mkdirSync(path.join(bundleDir, 'tools', 'packs', 'surfer', 'bin'), { recursive: true });

    const launcherPath = path.join(bundleDir, 'veda');
    execFileSync(
      'bash',
      [path.join(REPO_ROOT, 'scripts', 'assemble-veda.sh'), '--emit-launcher-only', launcherPath],
      { stdio: 'pipe' },
    );

    // Mock private loader that fails with exit 42 (reproducing a broken core engine).
    fs.writeFileSync(path.join(bundleDir, 'runtime', 'ld-linux-x86-64.so.2'), '#!/bin/sh\nexit 42\n', {
      mode: 0o755,
    });
    fs.writeFileSync(
      path.join(bundleDir, 'plugins', 'vp-plugin-vericore', 'bin', 'vericore-cli'),
      '#!/bin/sh\nexit 0\n',
      { mode: 0o755 },
    );
    fs.writeFileSync(
      path.join(bundleDir, 'tools', 'wrappers', 'veda-fsdb-bridge'),
      '#!/bin/sh\necho bridge 0.1.0\n',
      { mode: 0o755 },
    );
    // Mock all optional enhancement tools as healthy.
    for (const binName of [
      'verible-verilog-format',
      'slang',
      'yosys-smtbmc',
      'sby',
      'rIC3',
      'btormc',
      'bitwuzla',
      'z3',
    ]) {
      fs.writeFileSync(
        path.join(bundleDir, 'tools', 'packs', 'permissive', 'bin', binName),
        '#!/bin/sh\necho ok 1.0\n',
        { mode: 0o755 },
      );
    }
    fs.writeFileSync(
      path.join(bundleDir, 'tools', 'packs', 'permissive', 'bin', 'yosys'),
      '#!/bin/sh\necho "Yosys 0.71 read_slang"\n',
      { mode: 0o755 },
    );
    fs.writeFileSync(
      path.join(bundleDir, 'tools', 'packs', 'permissive', 'share', 'yosys', 'plugins', 'slang.so'),
      'FAKE_SO',
    );
    fs.writeFileSync(
      path.join(bundleDir, 'tools', 'packs', 'ghdl', 'bin', 'ghdl'),
      '#!/bin/sh\necho GHDL 7.0\n',
      { mode: 0o755 },
    );
    fs.writeFileSync(
      path.join(bundleDir, 'tools', 'packs', 'surfer', 'bin', 'surfer'),
      '#!/bin/sh\necho surfer 0.7\n',
      { mode: 0o755 },
    );

    for (const extraArgs of [['--doctor-tools'], ['--doctor-tools', '--require-tools']]) {
      let failed = false;
      let stdout = '';
      try {
        execFileSync(launcherPath, extraArgs, { encoding: 'utf8', stdio: 'pipe' });
      } catch (err) {
        failed = true;
        stdout = String(err.stdout || '');
        assert.notEqual(err.status, 0);
      }
      assert.equal(failed, true, `expected ${extraArgs.join(' ')} to fail closed on exit 42 loader`);
      assert.ok(stdout.includes('[ERROR ] vericore-cli'), `expected [ERROR ] vericore-cli in output: ${stdout}`);
    }
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('scripts/extract-oss-cad-pack.py surgically extracts formal/VHDL subset and omits unrelated FPGA tools', () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'veda_osscad_test_'));
  try {
    const fakeSrc = path.join(tmpDir, 'oss-cad-suite');
    const dst = path.join(tmpDir, 'out');
    for (const rel of [
      'bin',
      'libexec',
      'lib/ghdl',
      'lib/python3.11',
      'share/yosys/plugins',
      'share/icebox',
    ]) {
      fs.mkdirSync(path.join(fakeSrc, rel), { recursive: true });
    }
    fs.writeFileSync(path.join(fakeSrc, 'environment'), 'export OSS_CAD=1\n');
    fs.writeFileSync(path.join(fakeSrc, 'COPYING'), 'ISC / MIT / GPL-2.0 notices\n');
    for (const name of ['yosys', 'sby', 'ghdl', 'surfer', 'nextpnr-ice40']) {
      fs.writeFileSync(path.join(fakeSrc, 'bin', name), `#!/bin/sh\nexec ../libexec/${name} "$@"\n`, {
        mode: 0o755,
      });
      fs.writeFileSync(path.join(fakeSrc, 'libexec', name), `#!/bin/sh\necho ${name}\n`, {
        mode: 0o755,
      });
    }
    fs.writeFileSync(path.join(fakeSrc, 'share/yosys/plugins/slang.so'), 'FAKE_SO');
    fs.writeFileSync(path.join(fakeSrc, 'share/icebox/chipdb.txt'), 'HUGE_FPGA_DB');
    fs.writeFileSync(path.join(fakeSrc, 'lib/ghdl/std_logic_1164.o'), 'IEEE');

    const raw = execFileSync(
      'python3',
      [
        path.join(REPO_ROOT, 'scripts', 'extract-oss-cad-pack.py'),
        '--unpacked-dir',
        fakeSrc,
        '--dest',
        dst,
      ],
      { encoding: 'utf8' },
    );
    const summary = JSON.parse(raw);
    assert.equal(summary.has_slang_plugin, true);
    assert.equal(summary.has_ghdl, true);
    assert.equal(summary.has_surfer, true);
    assert.ok(fs.existsSync(path.join(dst, 'bin', 'yosys')));
    assert.ok(fs.existsSync(path.join(dst, 'bin', 'sby')));
    assert.ok(fs.existsSync(path.join(dst, 'bin', 'ghdl')));
    assert.ok(fs.existsSync(path.join(dst, 'lib', 'ghdl', 'std_logic_1164.o')));
    assert.equal(fs.existsSync(path.join(dst, 'bin', 'nextpnr-ice40')), false);
    assert.equal(fs.existsSync(path.join(dst, 'share', 'icebox')), false);
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});
