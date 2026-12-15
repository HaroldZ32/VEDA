#!/usr/bin/env node
/**
 * VEDA Manifest & Toolchain Boundary Verification Gate (Fail-Closed).
 *
 * Audits:
 *   1. Root LICENSE and [suite] manifest integrity.
 *   2. Both core submodules and all 16 external tools in `manifests/components.toml`
 *      for valid mount scopes, execution environments, upstream hooks, and bundle policies.
 *   3. Runs 4 negative-control self-tests proving malformed or unsafe manifests fail closed.
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseTomlFile } from './lib/toml-lite.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

const VALID_SCOPES = new Set([
  'core-submodule',
  'bundled-pack',
  'engine-daemon',
  'local-tool',
  'host-tool',
]);

const VALID_ENV_MODES = new Set(['platform-bundled', 'host-clean']);
const VALID_IPC = new Set([
  'jsonrpc-unix-socket',
  'lsp-stdio',
  'cli-stdio-pipes',
  'file-artifact-vcd-fst-sarif',
  'wcp-json',
]);

export function auditManifest(manifest) {
  const errors = [];

  if (!manifest?.suite) {
    errors.push('missing [suite] table');
    return errors;
  }
  if (manifest.suite.license !== 'MIT') {
    errors.push(`suite license must be 'MIT', got '${manifest.suite.license}'`);
  }

  const submodules = manifest.submodules || [];
  if (submodules.length < 2) {
    errors.push(`expected at least 2 core submodules (VPlatform & CI-VeriCore), got ${submodules.length}`);
  }
  for (const sub of submodules) {
    if (!sub.spdx_license || !String(sub.spdx_license).trim()) {
      errors.push(`submodule '${sub.id}': missing spdx_license`);
    }
    if (!VALID_SCOPES.has(sub.mount_scope)) {
      errors.push(`submodule '${sub.id}': invalid mount_scope '${sub.mount_scope}'`);
    }
    if (sub.coupling_mode !== 'os-subprocess') {
      errors.push(`submodule '${sub.id}': coupling_mode must be 'os-subprocess'`);
    }
  }

  const tools = manifest.tools || [];
  if (tools.length === 0) {
    errors.push('manifest must list supported external enhancement tools');
  }

  const seenIds = new Set();
  for (const tool of tools) {
    const id = tool.id || '<unnamed>';
    if (seenIds.has(id)) errors.push(`duplicate tool id '${id}'`);
    seenIds.add(id);

    const spdx = String(tool.spdx_license || '').trim();
    if (!spdx) errors.push(`tool '${id}': missing spdx_license`);
    if (!VALID_SCOPES.has(tool.mount_scope)) {
      errors.push(`tool '${id}': invalid mount_scope '${tool.mount_scope}'`);
    }
    if (tool.coupling_mode !== 'os-subprocess') {
      errors.push(`tool '${id}': coupling_mode must be 'os-subprocess'`);
    }
    if (!VALID_IPC.has(tool.ipc_contract)) {
      errors.push(`tool '${id}': invalid ipc_contract '${tool.ipc_contract}'`);
    }
    if (!VALID_ENV_MODES.has(tool.env_mode)) {
      errors.push(`tool '${id}': invalid env_mode '${tool.env_mode}'`);
    }
    if (typeof tool.bundle_by_default !== 'boolean') {
      errors.push(`tool '${id}': bundle_by_default must be boolean`);
    }

    // Host-only and local-only tools are never bundled into the default archive
    if ((tool.mount_scope === 'local-tool' || tool.mount_scope === 'host-tool') && tool.bundle_by_default !== false) {
      errors.push(`tool '${id}': mount_scope '${tool.mount_scope}' must keep bundle_by_default = false`);
    }

    // Commercial host tools must always execute inside HostCleanEnv
    if (/proprietary/i.test(spdx)) {
      if (tool.bundle_by_default !== false) {
        errors.push(`tool '${id}': proprietary host tool must set bundle_by_default = false`);
      }
      if (tool.env_mode !== 'host-clean') {
        errors.push(`tool '${id}': proprietary host tool must run in env_mode = 'host-clean'`);
      }
    }

    // GPL tools remain local/host tools and are never bundled into the default archive
    if (/(^|[^L])(A?GPL)/i.test(spdx) && tool.bundle_by_default !== false) {
      errors.push(`tool '${id}': tool with SPDX '${spdx}' must set bundle_by_default = false`);
    }
  }

  return errors;
}

function runNegativeControls(baseManifest) {
  const clone = () => structuredClone(baseManifest);

  // NC-1: local-tool marked bundle_by_default = true must fail
  const nc1 = clone();
  nc1.tools.find((t) => t.mount_scope === 'local-tool').bundle_by_default = true;
  if (auditManifest(nc1).length === 0) {
    throw new Error('negative-control NC-1 failed: local-tool bundling was not rejected');
  }

  // NC-2: host commercial tool using platform-bundled env_mode must fail
  const nc2 = clone();
  nc2.tools.find((t) => /proprietary/i.test(t.spdx_license)).env_mode = 'platform-bundled';
  if (auditManifest(nc2).length === 0) {
    throw new Error('negative-control NC-2 failed: commercial tool in platform-bundled env was not rejected');
  }

  // NC-3: non-subprocess coupling_mode must fail
  const nc3 = clone();
  nc3.tools[0].coupling_mode = 'static-link';
  if (auditManifest(nc3).length === 0) {
    throw new Error('negative-control NC-3 failed: non-subprocess coupling was not rejected');
  }

  // NC-4: missing SPDX or invalid mount_scope must fail
  const nc4 = clone();
  nc4.tools[0].spdx_license = '';
  nc4.tools[0].mount_scope = 'invalid-scope';
  if (auditManifest(nc4).length < 2) {
    throw new Error('negative-control NC-4 failed: missing SPDX / unknown mount_scope was not rejected');
  }

  return 4;
}

function main() {
  const licenseText = fs.readFileSync(path.join(REPO_ROOT, 'LICENSE'), 'utf8');
  if (!licenseText.includes('MIT License')) {
    console.error('error: root LICENSE must be MIT License');
    process.exit(1);
  }

  const manifest = parseTomlFile(path.join(REPO_ROOT, 'manifests', 'components.toml'));
  const errors = auditManifest(manifest);
  if (errors.length > 0) {
    console.error('error: VEDA manifest audit failed:');
    for (const err of errors) console.error(`  - ${err}`);
    process.exit(1);
  }

  const missingHooks = [];
  for (const tool of manifest.tools || []) {
    if (!tool.upstream_hook) {
      missingHooks.push(`${tool.id}: missing upstream_hook field`);
    } else if (!fs.existsSync(path.join(REPO_ROOT, tool.upstream_hook))) {
      missingHooks.push(`${tool.id}: upstream_hook not found at ${tool.upstream_hook}`);
    }
  }
  if (missingHooks.length > 0) {
    console.error('error: upstream_hook verification failed:');
    for (const h of missingHooks) console.error(`  - ${h}`);
    process.exit(1);
  }

  if (fs.existsSync(path.join(REPO_ROOT, 'plugins'))) {
    console.error('error: unexpected VEDA/plugins directory detected');
    process.exit(1);
  }

  const ncCount = runNegativeControls(manifest);
  console.log(
    `manifest-audit OK (${manifest.submodules.length} submodules, ${manifest.tools.length} tools verified, ${ncCount}/4 negative-control self-tests passed)`,
  );
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
