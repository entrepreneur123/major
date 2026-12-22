#!/usr/bin/env node
// Merges new catalogue entries into web/js/data.js after validating every field against TAX.
//   node tools/data/merge.cjs [--dry]
// Inputs : tools/data/new-brands-*.json, tools/data/new-products-*.json (written by the catalogue
//          workers), tools/data/fixes.json (optional: { "<product id>": { field: value } } changes
//          to existing products, e.g. colours that must match the photo).
// Output : data.js with brands appended to BRANDS, products appended to ALL_PRODUCTS. Entries whose
//          id already exists are skipped (never overwritten), so the script can be re-run.
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const DATA = path.join(ROOT, 'web/js/data.js');
const dry = process.argv.includes('--dry');

const readAll = (prefix) => fs.readdirSync(__dirname).filter((f) => f.startsWith(prefix) && f.endsWith('.json'))
  .flatMap((f) => { const v = JSON.parse(fs.readFileSync(path.join(__dirname, f), 'utf8')); return (Array.isArray(v) ? v : []).map((x) => ({ ...x, _from: f })); });

// --- JS literal serialiser in the file's own style: unquoted identifier keys, single quotes
const IDENT = /^[\p{L}_$][\p{L}\p{N}_$]*$/u;
const q = (s) => `'${String(s).replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/\n/g, '\\n')}'`;
function lit(v) {
  if (Array.isArray(v)) return `[${v.map(lit).join(', ')}]`;
  if (v && typeof v === 'object') return `{ ${Object.entries(v).map(([k, x]) => `${IDENT.test(k) ? k : q(k)}: ${lit(x)}`).join(', ')} }`;
  if (typeof v === 'string') return q(v);
  return String(v);
}

async function main() {
  const mod = await import(`file://${DATA}?t=${Date.now()}`);
  const { TAX, ALL_BRANDS: BRANDS } = mod;
  const src = fs.readFileSync(DATA, 'utf8');
  const existingIds = new Set([...src.matchAll(/\{ id: '([a-z0-9-]+)', b: '/g)].map((m) => m[1]));
  const ids = (k) => new Set(TAX[k].map((x) => x.id));
  const cat = new Map(TAX.cat.map((c) => [c.id, new Set(c.subs.map((s) => s.id))]));
  const errs = [];
  const brandIds = new Set(BRANDS.map((b) => b.id));

  // ---- brands
  const newBrands = [];
  for (const b of readAll('new-brands-')) {
    const e = (m) => errs.push(`brand ${b.id} (${b._from}): ${m}`);
    if (!/^[a-z0-9-]+$/.test(b.id || '')) { e('bad id'); continue; }
    if (brandIds.has(b.id)) continue; // already there (or listed twice): keep the first
    if (!b.n || !b.k || !b.line || !b.note) e('n, k, line and note are required');
    if (!ids('country').has(b.co)) e(`country "${b.co}" is not in TAX.country`);
    if (!(Number.isInteger(b.y) && b.y > 1700 && b.y <= 2026)) e(`year ${b.y}`);
    const rec = { id: b.id, n: b.n, k: b.k, co: b.co, y: b.y, alias: Array.isArray(b.alias) ? b.alias : [], line: b.line, note: b.note };
    newBrands.push(rec); brandIds.add(b.id);
  }

  // ---- products
  const KEYS = ['id', 'b', 'n', 'k', 'g', 'c', 's', 'p', 'pAt', 'pSrc', 'lv', 'a', 'o', 'm', 'lg', 'se', 'mt', 'cl', 'es', 'spec', 'ed', 'al', 'gen'];
  const newProducts = [];
  const seen = new Set();
  for (const p of readAll('new-products-')) {
    const e = (m) => errs.push(`product ${p.id} (${p._from}): ${m}`);
    if (!/^[a-z0-9-]+$/.test(p.id || '')) { e('bad id'); continue; }
    if (existingIds.has(p.id) || seen.has(p.id)) continue;
    seen.add(p.id);
    const before = errs.length;
    if (!brandIds.has(p.b)) e(`unknown brand ${p.b}`);
    if (!p.n || !p.k) e('n and k are required');
    const all = (k, list) => Array.isArray(list) && list.length && list.every((x) => ids(k).has(x));
    if (!all('gender', p.g)) e(`g ${JSON.stringify(p.g)}`);
    if (!cat.has(p.c)) e(`c ${p.c}`); else if (!cat.get(p.c).has(p.s)) e(`s ${p.s} not in ${p.c}`);
    if (!(Number.isInteger(p.p) && p.p >= 50000 && p.p <= 500000000)) e(`price ${p.p}`);
    if (!!p.pAt !== !!p.pSrc) e('pAt and pSrc go together');
    if (!ids('level').has(p.lv)) e(`lv ${p.lv}`);
    if (!all('age', p.a)) e(`a ${JSON.stringify(p.a)}`);
    if (!all('occasion', p.o)) e(`o ${JSON.stringify(p.o)}`);
    if (!all('mood', p.m)) e(`m ${JSON.stringify(p.m)}`);
    if (!ids('logo').has(p.lg)) e(`lg ${p.lg}`);
    if (!ids('season').has(p.se)) e(`se ${p.se}`);
    if (!all('material', p.mt)) e(`mt ${JSON.stringify(p.mt)}`);
    if (!all('color', p.cl)) e(`cl ${JSON.stringify(p.cl)}`);
    if (!(typeof p.es === 'number' && p.es >= 50 && p.es <= 99)) e(`es ${p.es}`);
    if (!p.spec || typeof p.spec !== 'object') e('spec');
    if (!p.ed || !p.ed.t || !Array.isArray(p.ed.kw) || !p.ed.note || !p.ed.tip) e('ed needs t, kw, note, tip');
    if (errs.length > before) continue;
    const rec = {};
    for (const k of KEYS) if (p[k] !== undefined && p[k] !== null && !(Array.isArray(p[k]) && !p[k].length && k === 'al')) rec[k] = p[k];
    newProducts.push(rec);
  }

  // ---- fixes to existing products (photo-driven: colours, names)
  let out = src;
  const fixesFile = path.join(__dirname, 'fixes.json');
  const fixes = fs.existsSync(fixesFile) ? JSON.parse(fs.readFileSync(fixesFile, 'utf8')) : {};
  let nFix = 0;
  for (const [id, ch] of Object.entries(fixes)) {
    const start = out.indexOf(`{ id: '${id}', b: '`);
    if (start < 0) { errs.push(`fix ${id}: product not found`); continue; }
    const end = out.indexOf('\n  { id: ', start + 10) > 0 ? out.indexOf('\n  { id: ', start + 10) : out.indexOf('\n];', start);
    let block = out.slice(start, end);
    for (const [k, v] of Object.entries(ch)) {
      if (k === 'cl' && !(Array.isArray(v) && v.every((x) => ids('color').has(x)))) { errs.push(`fix ${id}: cl ${JSON.stringify(v)}`); continue; }
      const re = new RegExp(`(\\b${k}: )(\\[[^\\]]*\\]|'(?:[^'\\\\]|\\\\.)*'|\\d+)`);
      if (!re.test(block)) { errs.push(`fix ${id}: field ${k} not found`); continue; }
      block = block.replace(re, `$1${lit(v)}`);
      nFix += 1;
    }
    out = out.slice(0, start) + block + out.slice(end);
  }

  if (errs.length) { console.log(errs.map((x) => `  ! ${x}`).join('\n')); }
  if (newBrands.length) {
    const i = out.indexOf('\n];', out.indexOf('export const ALL_BRANDS = ['));
    const text = newBrands.map((b) => `  { id: ${q(b.id)}, n: ${q(b.n)}, k: ${q(b.k)}, co: ${q(b.co)}, y: ${b.y}, alias: ${lit(b.alias)},\n    line: ${q(b.line)},\n    note: ${q(b.note)} },`).join('\n');
    out = `${out.slice(0, i)}\n${text}${out.slice(i)}`;
  }
  if (newProducts.length) {
    const i = out.indexOf('\n];', out.indexOf('const ALL_PRODUCTS = ['));
    const text = newProducts.map((p) => {
      const { spec, ed, ...rest } = p;
      const head = Object.entries(rest).map(([k, v]) => `${k}: ${lit(v)}`).join(', ');
      return `  { ${head},\n    spec: ${lit(spec)},\n    ed: { t: ${q(ed.t)}, kw: ${lit(ed.kw)},\n      note: ${q(ed.note)},\n      tip: ${q(ed.tip)} } },`;
    }).join('\n');
    out = `${out.slice(0, i)}\n  // ---------------------------------------------------------------- ADDED 2026-12 (photo-led)\n${text}${out.slice(i)}`;
  }
  console.log(`brands +${newBrands.length}, products +${newProducts.length}, fixes ${nFix}, problems ${errs.length}${dry ? ' (dry run, nothing written)' : ''}`);
  if (!dry) fs.writeFileSync(DATA, out);
}
main().catch((e) => { console.error(e); process.exitCode = 1; });
