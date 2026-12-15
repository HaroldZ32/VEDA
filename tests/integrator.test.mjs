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

test('manifests/versions.env and components.toml match real VPlatform and CI-VeriCore dev source contracts verbatim', () => {
  const vedaVersions = parseVersionsEnv(path.join(REPO_ROOT, 'manifests', 'versions.env'));
  const vpVersions = parseVersionsEnv(
    path.join(REPO_ROOT, 'components', 'VPlatform', 'scripts', 'versions.env'),
  );
  const vcVersions = parseVersionsEnv(
    path.join(REPO_ROOT, 'components', 'CI-VeriCore', 'scripts', 'versions.env'),
  );

  // Exact upstream SHA-256 parity
  assert.equal(vedaVersions.VPLATFORM_ELECTRON_VERSION, vpVersions.VPLATFORM_ELECTRON_VERSION);
  assert.equal(
    vedaVersions.VPLATFORM_ELECTRON_LINUX_X64_SHA256,
    vpVersions.VPLATFORM_ELECTRON_LINUX_X64_SHA256,
  );
  assert.equal(vedaVersions.SLANG_VERSION, vcVersions.SLANG_VERSION);
  assert.equal(vedaVersions.SLANG_SHA256, vcVersions.SLANG_SHA256);

  // Verify real upstream env vars and binary names in CI-VeriCore & VPlatform source code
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

  // Verify manifest declares all 16 real tools and 2 submodules
  const manifest = parseTomlFile(path.join(REPO_ROOT, 'manifests', 'components.toml'));
  assert.equal(manifest.submodules.length, 2);
  assert.equal(manifest.tools.length, 16);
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
      '$upscope $end',
      '$upscope $end',
      '$enddefinitions $end',
      '#0',
      '0!',
      'bxxxxxxxx "',
      '#10',
      '1!',
      'b10100101 "',
      '#20',
      '0!',
      'b1111zzzz "',
      '',
    ].join('\n');
    const vcdPath = path.join(tmpDir, 'sample.vcd');
    fs.writeFileSync(vcdPath, vcdContent, 'utf8');

    // Also test .fsdb conversion path with a clean-room mock fsdb2vcd executable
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
    assert.equal(openRes.result.signal_count, 2);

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
    assert.equal(sigsRes.result.total, 2);

    const valAt10 = await rpc.request('wave/queryValuesAtTime', {
      paths: ['tb_top.dut.clk', 'tb_top.dut.data'],
      time_ps: 10_000,
      format: 'hex',
    });
    assert.deepEqual(valAt10.result.values, {
      'tb_top.dut.clk': '1',
      'tb_top.dut.data': '0xA5',
    });

    const valAt20 = await rpc.request('wave/queryValuesAtTime', {
      paths: ['tb_top.dut.data'],
      time_ps: 20_000,
      format: 'hex',
    });
    assert.equal(valAt20.result.values['tb_top.dut.data'], '0xFZ');

    const transRes = await rpc.request('wave/queryTransitions', {
      paths: ['tb_top.dut.data'],
      start_time_ps: 5_000,
      end_time_ps: 25_000,
      format: 'hex',
    });
    assert.equal(transRes.result.tracks.length, 1);
    assert.equal(transRes.result.tracks[0].initial_value, '0xXX');
    assert.deepEqual(transRes.result.tracks[0].transitions, [
      [10_000, '0xA5'],
      [20_000, '0xFZ'],
    ]);

    const closeRes = await rpc.request('wave/close', {});
    assert.equal(closeRes.result.closed, true);
    await rpc.close();
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test('bin/veda enforces GPL BYOT opt-in gate, resolves mounted packs, and passes assemble --dry-run', () => {
  const vedaBin = path.join(REPO_ROOT, 'bin', 'veda');
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'veda_cli_test_'));
  try {
    // 1. Refuse optin-gpl without --ack-gpl-byot
    let rejected = false;
    try {
      execFileSync(vedaBin, ['fetch-tools', '--tier', 'optin-gpl', '--dry-run'], {
        encoding: 'utf8',
        stdio: 'pipe',
      });
    } catch (err) {
      rejected = err.status !== 0 && String(err.stderr).includes('--ack-gpl-byot');
    }
    assert.ok(rejected, 'fetch-tools --tier optin-gpl must fail closed without --ack-gpl-byot');

    // 2. Stage mock Tier A permissive tools & verify toolchain-doctor resolves them
    const mockSrc = path.join(tmpDir, 'mock-src');
    const mockPacks = path.join(tmpDir, 'packs');
    fs.mkdirSync(mockSrc, { recursive: true });
    for (const binName of ['verible-verilog-format', 'yosys', 'rIC3']) {
      fs.writeFileSync(path.join(mockSrc, binName), '#!/bin/sh\necho mock 1.0\n', { mode: 0o755 });
    }
    execFileSync(vedaBin, ['fetch-tools', '--tier', 'permissive', '--from-dir', mockSrc], {
      env: { ...process.env, VEDA_PACKS_DIR: mockPacks },
      stdio: 'pipe',
    });

    const report = buildReport(REPO_ROOT, {
      ...process.env,
      VEDA_PACKS_DIR: mockPacks,
      PATH: '/nonexistent-isolated-path',
    });
    const byId = new Map(report.tools.map((t) => [t.id, t]));
    assert.equal(byId.get('verible-format').available, true);
    assert.equal(byId.get('verible-format').source, 'plugin-pack');
    assert.equal(byId.get('yosys').available, true);
    assert.equal(byId.get('ric3').available, true);
    assert.equal(report.exports.VERICORE_FORMATTER_DIR, path.join(mockPacks, 'permissive', 'bin'));

    // 3. Verify sync --check and assemble --dry-run
    const syncOut = execFileSync(vedaBin, ['sync', '--check'], { encoding: 'utf8' });
    assert.ok(syncOut.includes('submodules sync OK'));

    const asmOut = execFileSync(vedaBin, ['assemble', '--dry-run'], { encoding: 'utf8' });
    assert.ok(asmOut.includes('assemble dry-run OK'));
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});
