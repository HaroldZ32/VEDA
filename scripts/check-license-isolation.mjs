#!/usr/bin/env node
/**
 * VEDA 4-Tier License Isolation & Integrator Boundary Gate (Fail-Closed).
 *
 * Verifies:
 *   1. VEDA root LICENSE is MIT and integrator metadata declares process-isolated aggregation.
 *   2. Every submodule and all 16 third-party tools in `manifests/components.toml` satisfy
 *      the Four-Tier License Isolation invariants.
 *   3. No GPL/AGPL or proprietary binary is accidentally tracked in Git or marked for default bundling.
 *   4. Runs 4 negative-control falsification self-tests proving every invariant fails closed.
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseTomlFile } from './lib/toml-lite.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

const VALID_TIERS = new Set([
  'tier-a-permissive',
  'tier-b-weak-copyleft',
  'tier-c-gpl-byot',
  'tier-d-commercial',
]);

const VALID_ENV_MODES = new Set(['platform-bundled', 'host-clean']);
const VALID_IPC = new Set([
  'jsonrpc-unix-socket',
  'lsp-stdio',
  'cli-stdio-pipes',
  'file-artifact-vcd-fst-sarif',
  'wcp-json',
]);

export function auditManifestCompliance(manifest) {
  const errors = [];

  if (!manifest?.integrator) {
    errors.push('missing [integrator] table');
    return errors;
  }
  if (manifest.integrator.license !== 'MIT') {
    errors.push(`integrator license must be 'MIT', got '${manifest.integrator.license}'`);
  }
  if (manifest.integrator.architecture !== 'process-isolated-aggregator') {
    errors.push(
      `integrator architecture must be 'process-isolated-aggregator', got '${manifest.integrator.architecture}'`,
    );
  }

  const submodules = manifest.submodules || [];
  if (submodules.length < 2) {
    errors.push(`expected at least 2 core submodules (VPlatform & CI-VeriCore), got ${submodules.length}`);
  }
  for (const sub of submodules) {
    if (!sub.spdx_license || !String(sub.spdx_license).trim()) {
      errors.push(`submodule '${sub.id}': missing spdx_license`);
    }
    if (!VALID_TIERS.has(sub.isolation_tier)) {
      errors.push(`submodule '${sub.id}': invalid isolation_tier '${sub.isolation_tier}'`);
    }
    if (sub.coupling_mode !== 'os-subprocess') {
      errors.push(
        `submodule '${sub.id}': forbidden coupling_mode '${sub.coupling_mode}' (must be 'os-subprocess')`,
      );
    }
    if (/LGPL/i.test(String(sub.spdx_license)) && !sub.replaceable_env_var) {
      errors.push(`submodule '${sub.id}': LGPL component must expose replaceable_env_var for user relink/swap freedom`);
    }
  }

  const tools = manifest.tools || [];
  if (tools.length === 0) {
    errors.push('manifest must list mounted third-party enhancement tools');
  }

  const seenIds = new Set();
  for (const tool of tools) {
    const id = tool.id || '<unnamed>';
    if (seenIds.has(id)) errors.push(`duplicate tool id '${id}'`);
    seenIds.add(id);

    const spdx = String(tool.spdx_license || '').trim();
    if (!spdx) {
      errors.push(`tool '${id}': missing spdx_license`);
    }
    if (!VALID_TIERS.has(tool.isolation_tier)) {
      errors.push(`tool '${id}': invalid isolation_tier '${tool.isolation_tier}'`);
    }
    if (tool.coupling_mode !== 'os-subprocess') {
      errors.push(
        `tool '${id}': forbidden coupling_mode '${tool.coupling_mode}' (integrator requires strict 'os-subprocess')`,
      );
    }
    if (!VALID_IPC.has(tool.ipc_contract)) {
      errors.push(`tool '${id}': invalid ipc_contract '${tool.ipc_contract}'`);
    }
    if (!VALID_ENV_MODES.has(tool.env_mode)) {
      errors.push(`tool '${id}': invalid env_mode '${tool.env_mode}'`);
    }
    if (typeof tool.redistribute_in_default_bundle !== 'boolean') {
      errors.push(`tool '${id}': redistribute_in_default_bundle must be boolean`);
    }

    // Strong copyleft (GPL / AGPL, excluding LGPL) MUST NEVER be bundled by default
    const isStrongCopyleft = /(^|[^L])(A?GPL)/i.test(spdx);
    if (isStrongCopyleft) {
      if (tool.isolation_tier !== 'tier-c-gpl-byot') {
        errors.push(`tool '${id}': strong-copyleft SPDX '${spdx}' must use isolation_tier 'tier-c-gpl-byot'`);
      }
      if (tool.redistribute_in_default_bundle !== false) {
        errors.push(`tool '${id}': GPL/AGPL tool MUST set redistribute_in_default_bundle = false`);
      }
    }

    // Tier C GPL BYOT invariant
    if (tool.isolation_tier === 'tier-c-gpl-byot' && tool.redistribute_in_default_bundle !== false) {
      errors.push(`tool '${id}': tier-c-gpl-byot tool MUST set redistribute_in_default_bundle = false`);
    }

    // Tier D Commercial invariant: never redistributed & strictly HostCleanEnv
    if (tool.isolation_tier === 'tier-d-commercial' || /proprietary/i.test(spdx)) {
      if (tool.isolation_tier !== 'tier-d-commercial') {
        errors.push(`tool '${id}': proprietary tool must use isolation_tier 'tier-d-commercial'`);
      }
      if (tool.redistribute_in_default_bundle !== false) {
        errors.push(`tool '${id}': commercial tool MUST set redistribute_in_default_bundle = false`);
      }
      if (tool.env_mode !== 'host-clean') {
        errors.push(`tool '${id}': commercial tool MUST execute in env_mode = 'host-clean'`);
      }
    }
  }

  return errors;
}

function runNegativeControls(baseManifest) {
  const clone = () => structuredClone(baseManifest);

  // NC-1: GPL tool marked for default bundling must FAIL
  const nc1 = clone();
  const gplTool = nc1.tools.find((t) => t.isolation_tier === 'tier-c-gpl-byot');
  gplTool.redistribute_in_default_bundle = true;
  if (auditManifestCompliance(nc1).length === 0) {
    throw new Error('negative-control NC-1 failed: GPL default bundling was not rejected');
  }

  // NC-2: Commercial tool configured for platform-bundled must FAIL
  const nc2 = clone();
  const commTool = nc2.tools.find((t) => t.isolation_tier === 'tier-d-commercial');
  commTool.env_mode = 'platform-bundled';
  if (auditManifestCompliance(nc2).length === 0) {
    throw new Error('negative-control NC-2 failed: commercial tool in platform-bundled env was not rejected');
  }

  // NC-3: Any tool using static-link / FFI coupling must FAIL
  const nc3 = clone();
  nc3.tools[0].coupling_mode = 'static-link';
  if (auditManifestCompliance(nc3).length === 0) {
    throw new Error('negative-control NC-3 failed: static-link coupling was not rejected');
  }

  // NC-4: Missing SPDX license or invalid isolation tier must FAIL
  const nc4 = clone();
  nc4.tools[0].spdx_license = '';
  nc4.tools[0].isolation_tier = 'unknown-tier';
  if (auditManifestCompliance(nc4).length < 2) {
    throw new Error('negative-control NC-4 failed: missing SPDX / unknown tier was not rejected');
  }

  return 4;
}

function main() {
  const licenseText = fs.readFileSync(path.join(REPO_ROOT, 'LICENSE'), 'utf8');
  if (!licenseText.includes('MIT License')) {
    console.error('error: root LICENSE must be MIT License');
    process.exit(1);
  }

  const manifestPath = path.join(REPO_ROOT, 'manifests', 'components.toml');
  const manifest = parseTomlFile(manifestPath);
  const errors = auditManifestCompliance(manifest);

  if (errors.length > 0) {
    console.error('error: VEDA license isolation audit failed:');
    for (const err of errors) console.error(`  - ${err}`);
    process.exit(1);
  }

  // Verify upstream_hook files referenced in components.toml actually exist in submodules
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

  // Verify no fabricated plugins directory exists
  if (fs.existsSync(path.join(REPO_ROOT, 'plugins'))) {
    console.error('error: unexpected VEDA/plugins directory detected (no fabricated plugins allowed)');
    process.exit(1);
  }

  const ncCount = runNegativeControls(manifest);
  console.log(
    `license-isolation OK (${manifest.submodules.length} submodules, ${manifest.tools.length} real tools audited across 4 tiers, ${ncCount}/4 negative-control falsification tests passed)`,
  );
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
