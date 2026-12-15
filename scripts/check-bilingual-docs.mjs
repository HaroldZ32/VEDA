#!/usr/bin/env node
/**
 * VEDA Bilingual Documentation Parity & Link Integrity Gate (Fail-Closed).
 *
 * Enforces:
 *   1. 1:1 EN <-> zh-CN file parity across root governance docs, tools/README, and docs/{en,zh-CN}.
 *   2. Non-empty content and matching top-level heading (`## `) count parity between EN and zh-CN pairs.
 *   3. Brand SVG & PNG assets exist and are referenced cleanly.
 *   4. Zero broken relative Markdown file/asset links.
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(__dirname, '..');

const ROOT_PAIRS = [
  ['README.md', 'README.zh-CN.md'],
  ['THIRD_PARTY_NOTICES.md', 'THIRD_PARTY_NOTICES.zh-CN.md'],
  ['CONTRIBUTING.md', 'CONTRIBUTING.zh-CN.md'],
  ['CHANGELOG.md', 'CHANGELOG.zh-CN.md'],
  ['tools/README.md', 'tools/README.zh-CN.md'],
];

function stripFencedCode(md) {
  return md.replace(/```[\s\S]*?```/g, '');
}

function countH2(md) {
  return stripFencedCode(md)
    .split(/\r?\n/)
    .filter((l) => /^##\s+/.test(l)).length;
}

function checkLinks(relFile, content, errors) {
  const cleaned = stripFencedCode(content);
  const dir = path.dirname(path.join(REPO_ROOT, relFile));
  const linkRe = /!?\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g;
  let match;
  while ((match = linkRe.exec(cleaned)) !== null) {
    const rawTarget = match[1];
    if (
      rawTarget.startsWith('http://') ||
      rawTarget.startsWith('https://') ||
      rawTarget.startsWith('mailto:') ||
      rawTarget.startsWith('#')
    ) {
      continue;
    }
    const cleanTarget = rawTarget.split('#')[0].split('?')[0];
    if (!cleanTarget) continue;
    const resolved = path.resolve(dir, cleanTarget);
    if (!fs.existsSync(resolved)) {
      errors.push(`${relFile}: broken relative link '${rawTarget}' -> '${path.relative(REPO_ROOT, resolved)}'`);
    }
  }
}

function main() {
  const errors = [];
  const checkedPairs = [];

  for (const [enRel, zhRel] of ROOT_PAIRS) {
    checkedPairs.push([enRel, zhRel]);
  }

  const enDocsDir = path.join(REPO_ROOT, 'docs', 'en');
  const zhDocsDir = path.join(REPO_ROOT, 'docs', 'zh-CN');

  if (!fs.existsSync(enDocsDir) || !fs.existsSync(zhDocsDir)) {
    errors.push('missing docs/en or docs/zh-CN directory');
  } else {
    const enFiles = fs.readdirSync(enDocsDir).filter((f) => f.endsWith('.md')).sort();
    const zhFiles = fs.readdirSync(zhDocsDir).filter((f) => f.endsWith('.md')).sort();
    const allNames = new Set([...enFiles, ...zhFiles]);

    if (allNames.size === 0) {
      errors.push('docs/en and docs/zh-CN contain no markdown files');
    }

    for (const name of [...allNames].sort()) {
      const enRel = path.join('docs', 'en', name);
      const zhRel = path.join('docs', 'zh-CN', name);
      if (!enFiles.includes(name)) errors.push(`missing English counterpart: ${enRel} (exists: ${zhRel})`);
      if (!zhFiles.includes(name)) errors.push(`missing Chinese counterpart: ${zhRel} (exists: ${enRel})`);
      if (enFiles.includes(name) && zhFiles.includes(name)) {
        checkedPairs.push([enRel, zhRel]);
      }
    }
  }

  // Verify brand assets exist
  for (const asset of [
    'assets/logo/veda-icon.svg',
    'assets/logo/veda-banner.svg',
    'assets/logo/veda-icon-512.png',
    'assets/logo/veda-icon-128.png',
    'assets/logo/veda-icon.ico',
  ]) {
    const p = path.join(REPO_ROOT, asset);
    if (!fs.existsSync(p) || fs.statSync(p).size === 0) {
      errors.push(`missing or empty brand asset: ${asset}`);
    }
  }

  for (const [enRel, zhRel] of checkedPairs) {
    const enAbs = path.join(REPO_ROOT, enRel);
    const zhAbs = path.join(REPO_ROOT, zhRel);
    if (!fs.existsSync(enAbs) || fs.statSync(enAbs).size === 0) {
      errors.push(`missing or empty English doc: ${enRel}`);
      continue;
    }
    if (!fs.existsSync(zhAbs) || fs.statSync(zhAbs).size === 0) {
      errors.push(`missing or empty Chinese doc: ${zhRel}`);
      continue;
    }
    const enText = fs.readFileSync(enAbs, 'utf8');
    const zhText = fs.readFileSync(zhAbs, 'utf8');

    const enH2 = countH2(enText);
    const zhH2 = countH2(zhText);
    if (enH2 !== zhH2) {
      errors.push(`section heading (##) mismatch between ${enRel} (${enH2}) and ${zhRel} (${zhH2})`);
    }
    if (!/[\u4e00-\u9fff]/.test(zhText)) {
      errors.push(`Chinese doc contains no CJK characters: ${zhRel}`);
    }

    checkLinks(enRel, enText, errors);
    checkLinks(zhRel, zhText, errors);
  }

  // Standalone English agent governance doc (not paired with a zh-CN translation)
  const agentAbs = path.join(REPO_ROOT, 'AGENT.md');
  if (!fs.existsSync(agentAbs) || fs.statSync(agentAbs).size === 0) {
    errors.push('missing or empty doc: AGENT.md');
  } else {
    checkLinks('AGENT.md', fs.readFileSync(agentAbs, 'utf8'), errors);
  }

  if (errors.length > 0) {
    console.error('error: bilingual documentation check failed:');
    for (const e of errors) console.error(`  - ${e}`);
    process.exit(1);
  }

  console.log(`bilingual-docs OK (${checkedPairs.length} EN/zh-CN pairs verified, 0 broken links)`);
}

main();
