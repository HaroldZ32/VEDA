/**
 * Zero-dependency strict TOML & shell `.env` parser for VEDA manifests.
 * Supports tables (`[sec]`), arrays of tables (`[[items]]`), strings, booleans,
 * integers, and string arrays (single- or multi-line).
 */

import fs from 'node:fs';

function stripComment(line) {
  let inDouble = false;
  let inSingle = false;
  for (let i = 0; i < line.length; i += 1) {
    const ch = line[i];
    if (ch === '"' && !inSingle) {
      let bs = 0;
      for (let j = i - 1; j >= 0 && line[j] === '\\'; j -= 1) bs += 1;
      if (bs % 2 === 0) inDouble = !inDouble;
    } else if (ch === "'" && !inDouble) {
      inSingle = !inSingle;
    } else if (ch === '#' && !inDouble && !inSingle) {
      return line.slice(0, i);
    }
  }
  return line;
}

function splitTopLevel(raw, sep) {
  const parts = [];
  let inDouble = false;
  let inSingle = false;
  let depth = 0;
  let start = 0;
  for (let i = 0; i < raw.length; i += 1) {
    const ch = raw[i];
    if (ch === '"' && !inSingle) {
      let bs = 0;
      for (let j = i - 1; j >= 0 && raw[j] === '\\'; j -= 1) bs += 1;
      if (bs % 2 === 0) inDouble = !inDouble;
    } else if (ch === "'" && !inDouble) {
      inSingle = !inSingle;
    } else if (!inDouble && !inSingle) {
      if (ch === '[' || ch === '{') depth += 1;
      else if (ch === ']' || ch === '}') depth -= 1;
      else if (ch === sep && depth === 0) {
        parts.push(raw.slice(start, i));
        start = i + 1;
      }
    }
  }
  parts.push(raw.slice(start));
  return parts;
}

function parseValue(raw, lineNo) {
  const s = raw.trim();
  if (s === 'true') return true;
  if (s === 'false') return false;
  if (/^-?\d+$/.test(s)) return Number(s);
  if (s.startsWith('"') && s.endsWith('"')) {
    return JSON.parse(s);
  }
  if (s.startsWith("'") && s.endsWith("'")) {
    return s.slice(1, -1);
  }
  if (s.startsWith('[') && s.endsWith(']')) {
    const inner = s.slice(1, -1).trim();
    if (!inner) return [];
    return splitTopLevel(inner, ',')
      .map((item) => item.trim())
      .filter((item) => item.length > 0)
      .map((item) => parseValue(item, lineNo));
  }
  throw new Error(`TOML parse error at line ${lineNo}: unsupported value '${s}'`);
}

export function parseToml(source) {
  const root = {};
  let target = root;
  const lines = source.split(/\r?\n/);

  for (let i = 0; i < lines.length; i += 1) {
    let line = stripComment(lines[i]).trim();
    if (!line) continue;

    if (line.startsWith('[[') && line.endsWith(']]')) {
      const key = line.slice(2, -2).trim();
      if (!Array.isArray(root[key])) root[key] = [];
      const obj = {};
      root[key].push(obj);
      target = obj;
      continue;
    }

    if (line.startsWith('[') && line.endsWith(']')) {
      const key = line.slice(1, -1).trim();
      if (typeof root[key] !== 'object' || root[key] === null) root[key] = {};
      target = root[key];
      continue;
    }

    const eq = line.indexOf('=');
    if (eq < 0) {
      throw new Error(`TOML parse error at line ${i + 1}: expected '=' in '${line}'`);
    }
    const k = line.slice(0, eq).trim();
    let v = line.slice(eq + 1).trim();

    // Handle multi-line array values
    while (v.startsWith('[') && !v.endsWith(']') && i + 1 < lines.length) {
      i += 1;
      v += ' ' + stripComment(lines[i]).trim();
    }
    target[k] = parseValue(v, i + 1);
  }
  return root;
}

export function parseTomlFile(filePath) {
  return parseToml(fs.readFileSync(filePath, 'utf8'));
}

export function parseVersionsEnv(filePath) {
  const out = {};
  const text = fs.readFileSync(filePath, 'utf8');
  for (const rawLine of text.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const match = /^([A-Z0-9_]+)=(.*)$/.exec(line);
    if (!match) continue;
    const key = match[1];
    let val = match[2].trim();
    if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
      val = val.slice(1, -1);
    }
    val = val.replace(/\$\{([A-Z0-9_]+)\}/g, (_, ref) => out[ref] ?? '');
    out[key] = val;
  }
  return out;
}
