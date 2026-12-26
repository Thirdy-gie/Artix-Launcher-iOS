#!/usr/bin/env node
/**
 * Static verifier for Artix Mobile Launcher (ActionScript 3 + HARMAN AIR iOS).
 * Checks AS3 package/class alignment, internal imports, balanced tokens,
 * forbidden JS syntax, closure `this` traps, XML descriptor icons, and PNG headers.
 */
import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')), '..');
const srcDir = path.join(root, 'src');
const iconsDir = path.join(root, 'assets', 'icons');
const errors = [];
const warnings = [];

function walk(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...walk(full));
    else out.push(full);
  }
  return out;
}

function stripCommentsAndStrings(code) {
  let out = '';
  let i = 0;
  while (i < code.length) {
    const ch = code[i];
    const next = code[i + 1];
    if (ch === '/' && next === '*') {
      i += 2;
      while (i < code.length && !(code[i] === '*' && code[i + 1] === '/')) i++;
      i += 2;
      out += ' ';
    } else if (ch === '/' && next === '/') {
      i += 2;
      while (i < code.length && code[i] !== '\n') i++;
      out += ' ';
    } else if (ch === '"' || ch === "'") {
      const q = ch;
      i++;
      while (i < code.length && code[i] !== q) {
        if (code[i] === '\\') i++;
        i++;
      }
      i++;
      out += '""';
    } else {
      out += ch;
      i++;
    }
  }
  return out;
}

// 1. Check AS3 files
const asFiles = walk(srcDir).filter(f => f.endsWith('.as'));
const internalClasses = new Set();
for (const file of asFiles) {
  const rel = path.relative(srcDir, file).replace(/\\/g, '/').replace(/\.as$/, '');
  internalClasses.add(rel.replace(/\//g, '.'));
}

for (const file of asFiles) {
  const rel = path.relative(srcDir, file).replace(/\\/g, '/');
  const raw = fs.readFileSync(file, 'utf8');
  const clean = stripCommentsAndStrings(raw);

  const expectedPkg = path.dirname(rel) === '.' ? '' : path.dirname(rel).replace(/\//g, '.');
  const expectedCls = path.basename(rel, '.as');

  const pkgMatch = clean.match(/\bpackage(?:\s+([A-Za-z0-9_.]+))?\s*\{/);
  if (!pkgMatch) {
    errors.push(`${rel}: missing package declaration`);
  } else {
    const actualPkg = pkgMatch[1] || '';
    if (actualPkg !== expectedPkg) {
      errors.push(`${rel}: package '${actualPkg}' != expected '${expectedPkg}'`);
    }
  }

  const clsMatch = clean.match(/\bpublic\s+class\s+([A-Za-z0-9_]+)/);
  if (!clsMatch || clsMatch[1] !== expectedCls) {
    errors.push(`${rel}: public class name does not match filename '${expectedCls}'`);
  }

  // Balanced braces / parens / brackets
  const stack = [];
  const pairs = { '{': '}', '(': ')', '[': ']' };
  const closers = new Set(['}', ')', ']']);
  for (let i = 0; i < clean.length; i++) {
    const ch = clean[i];
    if (pairs[ch]) stack.push(pairs[ch]);
    else if (closers.has(ch)) {
      if (stack.pop() !== ch) {
        errors.push(`${rel}: unbalanced '${ch}'`);
        break;
      }
    }
  }
  if (stack.length > 0) {
    errors.push(`${rel}: unclosed delimiter(s): ${stack.join(' ')}`);
  }

  // Check forbidden JS-only syntax in AS3
  if (/\blet\s+[A-Za-z_]/.test(clean)) errors.push(`${rel}: JS 'let' keyword is invalid in AS3`);
  if (/=>/.test(clean)) errors.push(`${rel}: JS arrow function '=>' is invalid in AS3`);
  if (raw.includes('`')) errors.push(`${rel}: JS template literal backtick is invalid in AS3`);

  // Check internal imports resolve
  const importRegex = /^\s*import\s+([A-Za-z0-9_.]+);/gm;
  let m;
  while ((m = importRegex.exec(clean)) !== null) {
    const imp = m[1];
    if (/^(config|runtime|ui|util)\./.test(imp) && !internalClasses.has(imp)) {
      errors.push(`${rel}: unresolved internal import '${imp}'`);
    }
  }

  // Check anonymous closure `this` trap
  const anonRegex = /function\s*\([^)]*\)\s*(?::\s*[A-Za-z0-9_*]+)?\s*\{/g;
  while ((m = anonRegex.exec(clean)) !== null) {
    let depth = 1;
    let j = m.index + m[0].length;
    while (j < clean.length && depth > 0) {
      if (clean[j] === '{') depth++;
      else if (clean[j] === '}') depth--;
      j++;
    }
    const body = clean.slice(m.index + m[0].length, j - 1);
    if (/\bthis\b/.test(body)) {
      warnings.push(`${rel}: anonymous closure references 'this' (check capture)`);
    }
  }
}

// 2. Check ArtixLauncher-app.xml and every declared icon PNG
const xmlPath = path.join(root, 'ArtixLauncher-app.xml');
const xml = fs.readFileSync(xmlPath, 'utf8');
const iconRegex = /<image(\d+)x(\d+)>icons\/([^<]+)<\/image\1x\2>/g;
let iconCount = 0;
let im;
while ((im = iconRegex.exec(xml)) !== null) {
  iconCount++;
  const expectedSize = Number(im[1]);
  const fileName = im[3];
  const pngPath = path.join(iconsDir, fileName);
  if (!fs.existsSync(pngPath)) {
    errors.push(`ArtixLauncher-app.xml: missing icon file ${fileName}`);
    continue;
  }
  const buf = fs.readFileSync(pngPath);
  if (buf.length < 24 || buf.toString('hex', 0, 8) !== '89504e470d0a1a0a') {
    errors.push(`assets/icons/${fileName}: invalid PNG signature`);
    continue;
  }
  const w = buf.readUInt32BE(16);
  const h = buf.readUInt32BE(20);
  if (w !== expectedSize || h !== expectedSize) {
    errors.push(`assets/icons/${fileName}: dimensions ${w}x${h} != expected ${expectedSize}x${expectedSize}`);
  }
}
if (iconCount < 18) {
  errors.push(`ArtixLauncher-app.xml: expected at least 18 icon entries, found ${iconCount}`);
}

// 3. Check adt.cfg & CI files
const adtCfg = fs.readFileSync(path.join(root, 'adt.cfg'), 'utf8');
if (!adtCfg.includes('PackageValidation=disable')) {
  errors.push('adt.cfg: missing PackageValidation=disable');
}

for (const reqFile of ['scripts/build-ipa.py', 'scripts/build-desktop.ps1', '.github/workflows/build-ios-ipa.yml', 'README.md']) {
  if (!fs.existsSync(path.join(root, reqFile))) {
    errors.push(`Missing required project file: ${reqFile}`);
  }
}

console.log(`Checked ${asFiles.length} AS3 source files and ${iconCount} PNG icons.`);
if (warnings.length > 0) {
  console.log('Warnings:\n  - ' + warnings.join('\n  - '));
}
if (errors.length > 0) {
  console.error('ERRORS:\n  - ' + errors.join('\n  - '));
  process.exit(1);
}
console.log('ALL CHECKS PASSED.');
