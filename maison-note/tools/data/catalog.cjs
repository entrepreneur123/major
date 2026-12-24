#!/usr/bin/env node
// Catalogue source -> app data.
//   node tools/data/catalog.cjs check [group]   validate one group's files (or all of them)
//   node tools/data/catalog.cjs build           validate everything, then write web/js/catalog.js and
//                                               web/js/editorial.js (add --lenient to skip broken records)
//
// Sources in tools/data/catalog/ (one JSON object per line):
//   <group>.brands.jsonl    brand records, or full/partial records for brands that already exist
//   <group>.products.jsonl  product records
//   <group>.patches.jsonl   { "id": "<existing product id>", "patch": { field: value } }
//   base.*.jsonl            the first catalogue (migrated)
//   guides.json, trends.json  copy for the guide and trend screens (sources inside)
// An item with fx: 1 carries facts only (name, type, colour, material, size, price, address as its maker states them) and
// no opinion of ours: no mood, occasion, note or score. `note` is then at most one plain sentence.
//   drop[-<name>].json      { "products": {id: reason}, "brands": {id: reason} } removed after review
'use strict';
const MAXERR = +(process.env.ERRORS || 80);
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const DIR = path.join(__dirname, 'catalog');
const argv = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const [cmd = 'check', only] = argv;
const lenient = process.argv.includes('--lenient'); // build while workers are still writing: skip broken records
// --skip=acc2,bag2: leave out groups whose independent check is not finished yet
const SKIP = new Set((process.argv.find((a) => a.startsWith('--skip=')) || '').slice(7).split(',').filter(Boolean));

const readLines = (f) => {
  if (!fs.existsSync(f) || SKIP.has(path.basename(f).split('.')[0])) return [];
  return fs.readFileSync(f, 'utf8').split('\n').map((l, i) => ({ l: l.trim(), i: i + 1 })).filter((x) => x.l)
    .map(({ l, i }) => { try { return { v: JSON.parse(l), at: `${path.basename(f)}:${i}` }; } catch (e) { return { v: null, at: `${path.basename(f)}:${i}`, err: e.message }; } });
};

// Copy the owner rejected ("sounds AI-written") or that the app must not claim.
const BANNED = /태도입니다|태도예요|세대를 (건너|이어)|정답(이에요|입니다)|판매 ?1위|가장 많이 팔|베스트셀러 1위|재테크|투자 가치|리셀|되팔|시세 차익|품격을 더|우아함의 극치|시간을 초월|타임리스한 아름다움|완벽한 선택|강력 추천|명불허전|두말할 필요/;
const FX = new Set(['USD', 'EUR', 'GBP', 'CAD', 'AUD', 'AED', 'CNY', 'JPY', 'CHF', 'HKD', 'DKK', 'INR', 'ZAR', 'SEK', 'UAH', 'NZD', 'SGD']);
const DOMAIN_NO = /(pinterest|aliexpress|dhgate|taobao|replica|reddit\.com|facebook\.com|instagram\.com|blog\.naver|tiktok)/i;

const host = (u) => { try { return new URL(u).hostname + '/'; } catch { return ''; } }; // host only: "Replica" is also a Maison Margiela perfume line

async function main() {
  const { TAX } = await import(`file://${path.join(ROOT, 'web/js/tax.js')}`);
  const roster = JSON.parse(fs.readFileSync(path.join(DIR, 'roster.json'), 'utf8'));
  const drop = { products: {}, brands: {} };
  for (const f of fs.readdirSync(DIR).filter((x) => /^drop(-[a-z0-9]+)?\.json$/.test(x)).sort()) {
    const d = JSON.parse(fs.readFileSync(path.join(DIR, f), 'utf8'));
    Object.assign(drop.products, d.products || {}); Object.assign(drop.brands, d.brands || {});
  }
  const rosterIds = new Set(Object.values(roster).flatMap((g) => g.brands.map((b) => b.replace(/^\*/, '').split('|')[0])));
  const set = (k) => new Set(TAX[k].map((x) => x.id));
  const V = Object.fromEntries(Object.keys(TAX).map((k) => [k, set(k)]));
  const SUBCAT = new Map(TAX.cat.flatMap((c) => c.subs.map((s) => [s.id, c.id])));
  const DETCAT = new Map(TAX.detail.map((d) => [d.id, d.cat]));
  const errs = []; const warns = [];

  const bad = new Set();
  const strOk = (s, min, max) => typeof s === 'string' && s.trim().length >= min && s.length <= max;
  const listOk = (v, S, min, max) => Array.isArray(v) && v.length >= min && v.length <= max && new Set(v).size === v.length && v.every((x) => S.has(x));
  const badText = (o) => { const m = JSON.stringify(o).match(BANNED); return m && m[0]; };

  function checkProduct(p, at, isBase) {
    const e = (m) => { errs.push(`${at} ${p.id || '?'}: ${m}`); bad.add(`p:${p.id}`); };
    const w = (m) => warns.push(`${at} ${p.id || '?'}: ${m}`);
    if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(p.id || '')) e('id must be lower-case words joined by "-"');
    if (!rosterIds.has(p.b)) e(`brand "${p.b}" is not in roster.json`);
    if (!strOk(p.n, 1, 90)) e('n (official name) missing or longer than 90');
    if (p.fx != null && p.fx !== 1) e('fx: 1');
    const fx = p.fx === 1;
    if (!strOk(p.k, 2, fx ? 60 : 48) || !/[가-힣]| SUV$/.test(p.k)) e('k (Korean name) missing, longer than 48, or has no Korean');
    if (!V.cat.has(p.c)) e(`c "${p.c}"`); else if (SUBCAT.get(p.s) !== p.c) e(`s "${p.s}" is not a sub-category of ${p.c}`);
    if (p.z != null && DETCAT.get(p.z) !== p.c) e(`z "${p.z}" is not a detail option of ${p.c}`);
    if (!listOk(p.g, V.gender, 1, 2)) e('g: 1-2 of W, M, U');
    // The age range is worked out by one rule for every item (web/js/age.js); `a` in older records is not read.
    if (fx) { for (const k of ['o', 'm', 'lg', 'se', 'lv', 'ed', 'es']) if (p[k] != null) e(`${k}: a facts-only item has none`); }
    if (!fx && !listOk(p.o, V.occasion, 1, 6)) e(`o: 1-6 valid occasion ids (${JSON.stringify(p.o)})`);
    if (!fx && !listOk(p.m, V.mood, 1, 4)) e(`m: 1-4 valid mood ids (${JSON.stringify(p.m)})`);
    if (!fx) { if (!V.logo.has(p.lg)) e('lg'); if (!V.level.has(p.lv)) e('lv'); if (!V.season.has(p.se)) e('se'); }
    if (!(fx && p.pt == null) && !V.pattern.has(p.pt)) e(`pt "${p.pt}"`);
    const soft = fx || p.c === 'beauty';
    if (!listOk(p.mt || [], V.material, soft ? 0 : 1, 5)) e(`mt: valid material ids (${JSON.stringify(p.mt)})`);
    if (!listOk(p.cl || [], V.color, soft ? 0 : 1, fx ? 12 : 6)) e(`cl: valid colour ids (${JSON.stringify(p.cl)})`);
    if (!(fx && p.np && p.p === 0) && !(Number.isInteger(p.p) && p.p >= (fx ? 1000 : 10000) && p.p <= 20000000000)) e(`p must be an integer KRW price (${p.p})`);
    if (p.np != null && (![1, 2].includes(p.np) || p.pAt)) e('np: 1 (no list price found) or 2 (the house gives it on request only), and never together with pAt');
    if (Boolean(p.pAt) !== Boolean(p.pSrc)) e('pAt and pSrc only together');
    // fp: the list price in the currency of the brand's own site abroad, [2455, 'USD']; p is then its value in won on that day.
    if (p.fp != null && !(Array.isArray(p.fp) && p.fp.length === 2 && p.fp[0] > 0 && FX.has(p.fp[1]) && p.pAt)) e('fp: [amount, currency] with pAt');
    if (p.pz != null && !(strOk(p.pz, 1, 14) && p.pAt)) e('pz: the size the price is for, 14 characters at most');
    if (p.pAt && !/^20\d\d\.\d\d(\.\d\d)? (확인|보도|검색)$/.test(p.pAt)) e(`pAt format "${p.pAt}" (use "2026.12 확인", "2026.08 보도", or "2026.12 검색": as a web search shows the maker's page)`);
    if (fx && !p.np && !p.pAt) e('a facts-only item has a checked price or none (np: 1)');
    if (!fx && !(Number.isInteger(p.es) && p.es >= 50 && p.es <= 99)) e('es 50-99');
    if (p.y != null && !(Number.isInteger(p.y) && p.y >= 1700 && p.y <= 2026)) e(`y ${p.y}`);
    const sp = p.spec && typeof p.spec === 'object' ? Object.entries(p.spec) : [];
    if (sp.length < (fx ? 0 : 1) || sp.length > (fx ? 9 : 5) || sp.some(([k, v]) => !strOk(k, 1, 12) || !strOk(v, 1, 80))) e('spec: 1-5 facts (facts-only: up to 9), value 80 characters at most');
    if (fx && !sp.length && !(p.mt || []).length && !(p.cl || []).length && p.np) e('nothing but a name');
    if (p.st != null && !(Array.isArray(p.st) && p.st.length >= 2 && p.st.length <= 24 && new Set(p.st.map((x) => x.replace(/^!/, ''))).size === p.st.length && p.st.every((x) => /^!?[^!]{1,14}$/.test(x)))) e('st: sizes in the order of the shop, "!" before one that is sold out');
    if (p.note != null && !(fx && strOk(p.note, 10, 160))) e('note: one sentence of a facts-only item');
    // cn: the maker's own colour names, [[name, colour id]]
    if (p.cn != null && !(Array.isArray(p.cn) && p.cn.length <= 12 && p.cn.every((c) => strOk(c[0], 1, 40) && V.color.has(c[1])))) e('cn: [[name, colour id]]');
    const d = p.ed || {};
    // Availability: `end` year the sale or production ended (1: ended, year not confirmed), `lim` how it is limited
    // ("150개"), `av` { s: 'out', at: '2026.12' } sold out on the brand's own site on that date.
    const past = p.end != null || p.lim != null;
    if (p.end != null && !(p.end === 1 || (Number.isInteger(p.end) && p.end >= 1885 && p.end <= 2026 && p.end >= (p.y || 0)))) e(`end ${p.end}`);
    if (p.end != null && !(p.np || p.pAt)) e('end: an ended item has no estimated price (np: 1)');
    if (p.lim != null && !strOk(p.lim, 2, 24)) e('lim 2-24 characters');
    if (p.av != null && !(p.av.s === 'out' && /^20\d\d\.\d\d$/.test(p.av.at || '') && p.end == null)) e('av: { s: "out", at: "2026.12" }, and not together with end');
    if (!fx && !strOk(d.t, 4, 34)) e('ed.t 4-34 characters');
    if (!fx && !(Array.isArray(d.kw) && d.kw.length >= 2 && d.kw.length <= 4 && d.kw.every((x) => strOk(x, 1, 16)))) e('ed.kw 2-4 short words');
    if (!fx && !strOk(d.note, 40, 420)) e(`ed.note 40-420 characters (${(d.note || '').length})`);
    if (!fx && !strOk(d.tip, 10, 160) && !(past && d.tip == null)) e('ed.tip 10-160 characters'); // things one can no longer buy need no styling tip
    if (p.al && !(Array.isArray(p.al) && p.al.every((x) => strOk(x, 1, 40)))) e('al');
    if (!isBase && !(/^https:\/\/[^\s"<>]+$/.test(p.src || ''))) e('src: https URL that names this product');
    if (p.src && DOMAIN_NO.test(host(p.src))) e(`src domain not acceptable: ${p.src}`);
    const b = badText({ ed: p.ed, spec: p.spec, note: p.note }); if (b) e(`wording not allowed: "${b}"`);
    const known = new Set(['id', 'b', 'n', 'k', 'g', 'c', 's', 'z', 'p', 'pAt', 'pSrc', 'lv', 'a', 'o', 'm', 'lg', 'se', 'pt', 'mt', 'cl', 'es', 'y', 'spec', 'ed', 'al', 'gen', 'src', 'np', 'end', 'lim', 'av', 'fp', 'pz', 'fx', 'note', 'cn', 'st']);
    for (const k of Object.keys(p)) if (!known.has(k)) e(`unknown field "${k}"`);
    if (p.y && p.ed && /\d{4}년/.test(p.ed.note)) { const ys = [...p.ed.note.matchAll(/(\d{4})년/g)].map((x) => +x[1]); if (!ys.includes(p.y)) w(`note mentions ${ys.join(',')} but y is ${p.y}`); }
  }

  function checkBrand(b, at) {
    const e = (m) => { errs.push(`${at} ${b.id || '?'}: ${m}`); bad.add(`b:${b.id}`); };
    if (!rosterIds.has(b.id)) e('brand id is not in roster.json');
    if (!strOk(b.n, 1, 50)) e('n'); if (!strOk(b.k, 1, 40)) e('k');
    if (!V.country.has(b.co)) e(`co "${b.co}"`);
    if (b.y !== null && !(Number.isInteger(b.y) && b.y > 1300 && b.y <= 2026)) e(`y ${b.y}`); // null: no source gives the founding year
    if (b.gr != null && !V.group.has(b.gr)) e(`gr "${b.gr}"`); if (!V.tier.has(b.tier)) e(`tier "${b.tier}"`);
    const fx = b.fx === 1; // a maker known here by facts only: no mood, first-buy tip or fact list
    if (!strOk(b.line, 6, 50)) e('line 6-50'); if (!(fx && !b.note) && !strOk(b.note, fx ? 20 : 40, 320)) e('note 40-320 (facts-only: may be missing)');
    if (!fx && !listOk(b.m, V.mood, 1, 4)) e('m: 1-4 mood ids'); // `a` in older records is not read: data.js works the ages out
    if (!(Array.isArray(b.alias) && b.alias.every((x) => strOk(x, 1, 40)))) e('alias');
    if (!(Array.isArray(b.sig) && b.sig.length >= (fx ? 0 : 1) && b.sig.length <= 7)) e('sig: 1-7 entries (facts-only: may be empty)');
    else b.sig.forEach((x, i) => { if (!SUBCAT.has(x.s)) e(`sig[${i}].s "${x.s}"`); if (!strOk(x.t, 1, 40)) e(`sig[${i}].t`); if (!strOk(x.d, 8, 120)) e(`sig[${i}].d 8-120`); });
    if (!fx && !(Array.isArray(b.facts) && b.facts.length >= 1 && b.facts.length <= 5 && b.facts.every((x) => strOk(x, 8, 120)))) e('facts: 1-5 strings of 8-120 characters');
    if (b.cd != null && !(strOk(b.cd.n, 2, 60) && strOk(b.cd.at, 4, 40) && /^https:\/\//.test(b.cd.src || ''))) e('cd: {n, at, src} or null');
    if (!fx && !strOk(b.first, 15, 160)) e('first 15-160');
    if (b.fo != null && !(Array.isArray(b.fo) && b.fo.length && b.fo.length <= 4 && b.fo.every((x) => strOk(x, 2, 40)))) e('fo: founders, 1-4 names');
    if (b.hq != null && !strOk(b.hq, 1, 30)) e('hq: town of the head office');
    if (b.web != null && !/^https:\/\/[^\s"<>]+$/.test(b.web)) e('web');
    if (!(Array.isArray(b.src) && b.src.length >= 1 && b.src.every((u) => /^https:\/\//.test(u)))) e('src: at least one https URL');
    const t = badText({ line: b.line, note: b.note, sig: b.sig, facts: b.facts, first: b.first }); if (t) e(`wording not allowed: "${t}"`);
  }

  // ---- load
  const groups = fs.readdirSync(DIR).filter((f) => f.endsWith('.jsonl')).map((f) => f.split('.')[0]);
  const order = ['base', ...new Set(groups.filter((g) => g !== 'base'))];
  const brands = new Map(); const products = new Map(); const patches = [];
  for (const g of order) {
    for (const kind of ['brands', 'products', 'patches']) {
      for (const { v, at, err } of readLines(path.join(DIR, `${g}.${kind}.jsonl`))) {
        const mine = !only || g === only;
        if (!v) { if (mine) errs.push(`${at}: not valid JSON: ${err}`); continue; }
        if (kind === 'brands') brands.set(v.id, { ...(brands.get(v.id) || {}), ...v, _at: at, _g: g });
        else if (kind === 'products') {
          if (products.has(v.id)) { if (mine) errs.push(`${at} ${v.id}: id already used in ${products.get(v.id)._at}`); continue; }
          products.set(v.id, { ...v, _at: at, _g: g });
        } else patches.push({ ...v, at, g });
      }
    }
  }
  for (const x of patches) {
    const p = products.get(x.id);
    if (!p) { if (!only || x.g === only) errs.push(`${x.at} ${x.id}: patch for an unknown product`); continue; }
    for (const [k, val] of Object.entries(x.patch || {})) { if (val === null) delete p[k]; else p[k] = val; }
    p._patched = x.g; p._at = `${p._at} + ${x.at}`;
  }
  // Brands below the level of the app stay in the files and out of the build (level.json).
  const level = cmd === 'build' ? JSON.parse(fs.readFileSync(path.join(DIR, 'level.json'), 'utf8')) : { out: {}, items: {} }; const below = level.out;
  for (const id of Object.keys(below)) brands.delete(id);
  const away = new Set(); for (const p of [...products.values()]) if (below[p.b] !== undefined || level.items[p.id]) { away.add(p.id); products.delete(p.id); }
  const strip = (o) => Object.fromEntries(Object.entries(o).filter(([k]) => !k.startsWith('_') && k !== 'webSrc')); // webSrc: where an address was confirmed, for our records only
  // A long name was cut by its length when it was gathered (90 letters, 60 in Korean): it ends with a whole word, one that also ends a shorter name.
  for (const [f, max] of [['n', 90], ['k', 60]]) {
    const ends = new Set(); for (const p of products.values()) if (p[f] && p[f].length < max - 1) ends.add(p[f].trim().split(' ').pop());
    for (const p of products.values()) {
      if (!p[f] || p[f].length < max) { if (p[f]) p[f] = p[f].trim(); continue; }
      const t = p[f].split(' '); const last = t.pop(); const slug = `${p.src || ''}`.toLowerCase();
      if (last && !ends.has(last) && !/[\d)”"]$/.test(last) && !(f === 'n' && new RegExp(`-${last.toLowerCase().replace(/[^a-z0-9]/g, '')}(?![a-z0-9])`).test(slug))) p[f] = t.join(' ');
      p[f] = p[f].trim().replace(/(?:[\s,&|·-]|\s(?:with|and|in|of|the|a|an|for|on|to|by|from|featuring|depicting|디픽팅))+$/i, '');
    }
  }
  // "다이아몬드 1565개" → "1,565개", as every other count in the app
  for (const p of products.values()) for (const [k, v] of Object.entries(p.spec || {})) if (/\d{4,}개/.test(v)) p.spec[k] = v.replace(/(^|[^\d.,A-Za-z/-])(\d{4,})개/g, (_, a, n) => `${a}${Number(n).toLocaleString('en-US')}개`);
  // One name for one fact, whoever gathered it.
  const SAME = { 스톤: '보석', 중량: '무게', 파워리저브: '파워 리저브', 제조국: '제조', 원산지: '제조', '만든 곳': '제조', 겉감: '소재', 재질: '소재', 품번: '레퍼런스' };
  for (const p of products.values()) {
    if (!p.spec || !Object.keys(p.spec).some((k) => SAME[k] && !p.spec[SAME[k]])) continue;
    p.spec = Object.fromEntries(Object.entries(p.spec).map(([k, v]) => [SAME[k] && !p.spec[SAME[k]] ? SAME[k] : k, v]));
  }
  for (const p of products.values()) if (!only || p._g === only || p._patched === only) checkProduct(strip(p), p._at, p._g === 'base');
  for (const b of brands.values()) if ((!only && cmd !== 'build') || b._g === only || (cmd === 'build' && b._g !== 'base')) if (b._g !== 'base' || !only) checkBrand(strip(b), b._at);

  // the kind of an item agrees with the noun of its name and of its address (kinds.mjs); the exceptions were looked at one by one
  const { kindProblem, addressProblem, strangers } = await import(`file://${path.join(__dirname, 'kinds.mjs')}`);
  const okKinds = new Set(JSON.parse(fs.readFileSync(path.join(__dirname, 'kinds_ok.json'), 'utf8')).ok);
  for (const p of products.values()) {
    if ((only && p._g !== only) || okKinds.has(p.id)) continue;
    const x = kindProblem(p) || addressProblem(p);
    if (x) errs.push(`${p._at} ${p.id}: stands under ${p.c}/${p.s}, but "${p.n}" (${p.k}) reads like ${x.want}`);
  }
  if (!only) for (const [p, main] of strangers(products.values())) if (!okKinds.has(p.id)) errs.push(`${p._at} ${p.id}: stands under ${p.c}/${p.s}, but the house makes ${main} (${p.n}, ${p.k})`);

  // near-duplicate names inside a brand
  const seen = new Map();
  for (const p of products.values()) {
    const key = `${p.b}|${String(p.n).toLowerCase().replace(/[^a-z0-9가-힣]+/g, '')}`;
    if (seen.has(key) && (!only || p._g === only)) warns.push(`${p._at} ${p.id}: same brand and name as ${seen.get(key)}`);
    seen.set(key, p.id);
  }
  const mineP = [...products.values()].filter((p) => !only || p._g === only);
  const mineB = [...brands.values()].filter((b) => !only || b._g === only);
  const cnt = (f) => { const m = {}; for (const p of mineP) { const k = f(p); m[k] = (m[k] || 0) + 1; } return Object.entries(m).sort((a, b) => b[1] - a[1]).map(([k, n]) => `${k} ${n}`).join(', '); };
  console.log(`${only || 'all'}: ${mineP.length} products, ${mineB.length} brands, ${patches.filter((x) => !only || x.g === only).length} patches, ${mineP.filter((p) => p.pAt).length} checked prices`);
  console.log(`  by category: ${cnt((p) => p.c)}`);
  if (only && roster[only]) {
    const have = new Set(mineB.map((b) => b.id));
    const miss = roster[only].brands.map((b) => b.replace(/^\*/, '').split('|')[0]).filter((id) => !have.has(id));
    if (miss.length) console.log(`  brand records still missing: ${miss.join(', ')}`);
  }
  warns.slice(0, 40).forEach((x) => console.log(`warn  ${x}`)); if (warns.length > 40) console.log(`… ${warns.length - 40} more warnings`);
  errs.slice(0, MAXERR).forEach((x) => console.log(`ERROR ${x}`)); if (errs.length > MAXERR) console.log(`… ${errs.length - MAXERR} more errors`);
  console.log(`${errs.length} errors, ${warns.length} warnings`);
  if (cmd !== 'build') process.exit(errs.length ? 1 : 0);
  if (errs.length && !lenient) process.exit(1);

  // ---- write
  const okB = new Set([...brands.values()].filter((b) => !drop.brands[b.id] && !(lenient && b._g !== 'base' && bad.has(`b:${b.id}`))).map((b) => b.id));
  const P = [...products.values()].filter((p) => !drop.products[p.id] && okB.has(p.b) && !(lenient && bad.has(`p:${p.id}`))).map(strip);
  const orphan = [...products.values()].filter((p) => !brands.has(p.b));
  if (orphan.length) { console.log(`products whose brand has no record: ${orphan.map((p) => p.id).join(', ')}`); if (!lenient) process.exit(1); }
  const used = new Set(P.map((p) => p.b));
  const B = [...brands.values()].filter((b) => okB.has(b.id) && used.has(b.id)).map(strip);
  const noItems = [...brands.values()].filter((b) => !used.has(b.id)).map((b) => b.id);
  if (noItems.length) console.log(`brands without items (left out): ${noItems.join(', ')}`);
  // The first screen needs the items with our own notes and the faces of the categories; the rest is read right after it.
  const face = new Set(TAX.cat.map((c) => c.face)); const early = (p) => !p.fx || face.has(p.id);
  P.sort((x, y) => early(y) - early(x)); const nEarly = P.filter(early).length;
  // JSON.parse of a string is faster for the JS engine than a large object literal.
  const lit = (v) => `JSON.parse(${JSON.stringify(JSON.stringify(v)).replace(/\u2028/g, '\\u2028').replace(/\u2029/g, '\\u2029')})`;
  // The long texts are more than half of the data and no list shows them. Those of the items with our own notes go to a
  // second file, which the app reads right after the first screen (data.js, loadDetails); those of the many others go
  // to small files of PER items, read when one of them is opened (loadItems).
  // Texts many items share (where a price was read, the beginning of an address) stand once in each file.
  const { pack, unpack, PER, MANY } = await import(`file://${path.join(ROOT, 'web/js/rows.js')}`);
  const table = () => { const words = { ps: [''], h: [''] }; return { words, once: (k, v) => { let i = words[k].indexOf(v); if (i < 0) i = words[k].push(v) - 1; return i; } }; };
  const texts = ({ ed = {}, spec, src, pSrc, note, cn, al, st }, once) => {
    const [, h, rest] = /^(https:\/\/[^/]+\/)(.*)$/.exec(src || '') || [0, '', src || ''];
    const row = [ed.note || note || '', ed.tip || '', spec || {}, once('h', h), rest, once('ps', pSrc || ''), ed.kw || 0, al || 0, cn || 0, st || 0];
    while (row.length > 5 && !row[row.length - 1]) row.pop();
    return row;
  };
  const T0 = table(); const D = P.slice(0, nEarly).map((p) => texts(p, T0.once));
  const DD = path.join(ROOT, 'web/js/d'); fs.mkdirSync(DD, { recursive: true });
  const parts = Math.ceil(P.length / PER);
  for (const f of fs.readdirSync(DD)) { const m = /^[fp](\d+)\.js$/.exec(f); if (m && +m[1] >= parts) fs.unlinkSync(path.join(DD, f)); } // of an earlier, longer list
  for (let n = 0; n < parts; n += 1) {
    const T = table(); const F = P.slice(n * PER, (n + 1) * PER).map((p, i) => (n * PER + i < nEarly ? 0 : texts(p, T.once)));
    fs.writeFileSync(path.join(DD, `f${n}.js`), `// Generated by tools/data/catalog.cjs build.\nexport const W = ${lit(T.words)};\nexport const F = ${lit(F)};\n`);
  }
  // on: the brand's own site listed the item with its price when we checked (pAt says when).
  const listed = (p, pSrc) => p.pAt?.endsWith('확인') && /공식/.test(pSrc || '') && !p.end && !p.av;
  // vo: the first good point of the reviews (voices.json), shown under a card. ph: has a picture that comes with the details.
  const voices = readVoices();
  const pics = JSON.parse(fs.readFileSync(path.join(ROOT, 'tools/photos/official.json'), 'utf8'));
  // Facts-only items have no score of ours: they come after the others, one of each brand in turn (order inside a brand: ours).
  const turn = new Map(); const shownPic = new Set();
  // picture servers that turned our automatic browser away: these may show a logo, so their items do not open a list
  const shy = new Set(JSON.parse(fs.readFileSync(path.join(ROOT, 'tools/photos/unseen_hosts.json'), 'utf8')));
  const place = (p) => {
    const k = `${p.b} ${p.c}`; const n = turn.get(k) || 0; turn.set(k, n + 1);
    const url = pics[p.id]?.[0]?.[0]; const again = shownPic.has(url); if (url) shownPic.add(url); // two versions under one picture: not side by side
    const back = (again ? 12 : 0) + (url ? 0 : 16) + (url && shy.has(new URL(url).host) ? 20 : 0) + (/^(moto|bicycle|yacht|jet)$/.test(p.s) ? 25 : 0); // among cars, the cars first
    return Math.max(20, 62 - n - back);
  };
  const { PHOTOS } = await import(`file://${path.join(ROOT, 'web/js/media.js')}`);
  const unsure = (p) => (!PHOTOS[p.id] && pics[p.id] && shy.has(new URL(pics[p.id][0][0]).host) ? { es: p.es - 10 } : {});
  // a price nobody could check is no price: gp keeps our rough figure for the wide reference range and the age rule only
  const known = (p) => (p.p > 0 && !p.pAt ? { p: 0, np: 1, ...(p.end ? {} : { gp: p.p }) } : {});
  const short = P.map(({ spec, src, pSrc, note, cn, al, a, ed, st, ...p }) => ({ ...p, ...known(p), ...(p.fx ? { es: place(p) } : unsure(p)), ...(p.fx && pics[p.id] ? { ph: /^https:\/\/upload\.wikimedia\.org\//.test(pics[p.id][0][0]) ? 2 : 1 } : {}), ...(listed(p, pSrc) ? { on: 1 } : {}), ...(voices[p.id]?.g?.length ? { vo: voices[p.id].g[0][0] } : {}), ed: { t: ed?.t || '' } }));
  const ids = B.map((b) => b.id); const packed = pack(short.slice(0, nEarly), ids); const late = []; for (let i = nEarly; i < short.length; i += MANY) late.push(pack(short.slice(i, i + MANY), ids)); // a file each, so that a slow phone takes them in small bites
  const same = (x, y) => JSON.stringify(Object.entries(x).filter(([, v]) => v != null && !(Array.isArray(v) && !v.length)).sort()) === JSON.stringify(Object.entries(y).filter(([, v]) => v != null && !(Array.isArray(v) && !v.length)).sort());
  [...unpack(JSON.parse(JSON.stringify(packed)), ids, (x) => SUBCAT.get(x)), ...late.flatMap((x2) => unpack(JSON.parse(JSON.stringify(x2)), ids, (x) => SUBCAT.get(x)))]
    .forEach((p, i) => { if (!same(p, short[i])) throw new Error(`row does not read back: ${short[i].id}`); });
  const head = '// Generated by tools/data/catalog.cjs build. Do not edit: change tools/data/catalog/*.jsonl instead.\n';
  const out = `${head}export const RAW_BRANDS = ${lit(B)};\nexport const RAW_ROWS = ${lit(packed)};\n`;
  fs.writeFileSync(path.join(ROOT, 'web/js/details.js'), `${head}export const WORDS = ${lit(T0.words)};\nexport const RAW_DETAILS = ${lit(D)};\n`);
  fs.writeFileSync(path.join(ROOT, 'web/js/catalog.js'), out);
  for (const f of fs.readdirSync(DD)) { const m = /^[mo](\d+)\.js$/.exec(f); if (m && +m[1] >= late.length) fs.unlinkSync(path.join(DD, f)); }
  late.forEach((_, k) => { const f = path.join(DD, `o${k}.js`); if (!fs.existsSync(f)) fs.writeFileSync(f, 'export const O = [];\n'); }); // the pictures come from tools/photos/official.cjs, run next
  const lateKB = late.reduce((n, x, k) => { const t = `${head}export const M = ${lit(x)};\n`; fs.writeFileSync(path.join(DD, `m${k}.js`), t); return n + Buffer.byteLength(t) / 1024; }, 0);
  console.log(`wrote web/js/catalog.js: ${P.length} products (${P.filter((p) => p.fx).length} facts only), ${B.length} brands, ${(Buffer.byteLength(out) / 1024).toFixed(0)} KB + ${lateKB.toFixed(0)} KB read later in ${late.length} files`);
  writeEditorial({ TAX, V, SUBCAT, P, B, lit });
  writeDeep({ V, P, B, lit, head });
  writeVoices({ V, P, lit, head, voices, away });
  // shops.json: { brand id: [[shop, address]] }, from the shops' own public lists of brands
  const shops = JSON.parse(fs.readFileSync(path.join(DIR, 'shops.json'), 'utf8'));
  for (const [b, l] of Object.entries(shops)) for (const [k, u] of l) if (!/^[a-z0-9]+$/.test(k) || !/^https:\/\/[^\s"<>]+$/.test(u) || DOMAIN_NO.test(host(u))) { console.log(`ERROR shops ${b}: ${k} ${u}`); if (!lenient) process.exit(1); }
  fs.writeFileSync(path.join(ROOT, 'web/js/shops.js'), `${head}export const SHOPS = ${lit(Object.fromEntries(Object.entries(shops).filter(([b]) => used.has(b))))};\n`);
  // picks.json: new items by the day the house put them in its own shop, and what is called best by whom (tools/data/collect/shops/picks.py)
  const pk = JSON.parse(fs.readFileSync(path.join(DIR, 'picks.json'), 'utf8')); const here = new Set(P.map((p) => p.id));
  for (const [i, d] of pk.new) if (!/^20\d\d-\d\d-\d\d$/.test(d) || d > pk.at) { console.log(`ERROR picks ${i}: day ${d}`); if (!lenient) process.exit(1); }
  const N = pk.new.filter(([i]) => here.has(i)); const I = pk.icon.filter((i) => here.has(i));
  fs.writeFileSync(path.join(ROOT, 'web/js/picks.js'), `${head}export const AT = ${lit(pk.at)};\nexport const NEW = ${lit(N)};\nexport const SEASON = ${lit(pk.season.filter(([i]) => here.has(i)))};\nexport const ICON = ${lit(I)};\nexport const BEST = ${lit(pk.best.filter((i) => here.has(i)))};\n`);
  fs.writeFileSync(path.join(ROOT, 'web/js/front.js'), `${head}// The first of the new items and of the well-known models: what the home screen shows before picks.js is asked for.\nexport const FRONT = ${lit({ n: N.slice(0, 16), i: I.slice(0, 16) })};\n`);
  console.log(`wrote web/js/picks.js: ${N.length} new, ${I.length} well-known, ${pk.best.length} best sellers of the houses`);
  // sib.json: { item without a picture: [the same model that has one, what differs: m material, c colour, s size, v version] }; the picture is shown with that said on it
  const sib = Object.entries(JSON.parse(fs.readFileSync(path.join(DIR, 'sib.json'), 'utf8'))).filter(([a, [b, t]]) => here.has(a) && here.has(b) && /^([mcs]{1,2}|v)$/.test(t) && !pics[a] && !PHOTOS[a] && (pics[b] || PHOTOS[b]));
  fs.writeFileSync(path.join(ROOT, 'web/js/sib.js'), `${head}export const SIB = ${lit(Object.fromEntries(sib))};\n`); console.log(`wrote web/js/sib.js: ${sib.length} items by the picture of another version`);
  // Levels and item counts of the brands, from all items: the first screen shows them before all items are there.
  fs.writeFileSync(path.join(ROOT, 'web/js/summary.js'), `${head}export const SUMMARY = ${JSON.stringify({ cats: TAX.cat.filter((c) => P.some((p) => p.c === c.id)).map((c) => c.id), parts: late.length, lv: {}, n: {} })};\n`);
  require('child_process').execFileSync(process.execPath, [path.join(__dirname, 'summary.mjs')], { stdio: 'inherit' });
}

/** voices.json: what published reviews and shop pages with real buyers say, in our own short words.
 *  { id: { g: [[good point, source index]], b: [[weak point, source index]], s: [{ p, u, d }], r: [average, ratings, shop, url], c: [[official colour name, colour id]] } } */
const readVoices = () => { const f = path.join(DIR, 'voices.json'); return fs.existsSync(f) ? JSON.parse(fs.readFileSync(f, 'utf8')) : {}; };
function writeVoices({ V, P, lit, head, voices, away }) {
  const pid = new Set(P.map((p) => p.id)); const bad = [];
  for (const id of Object.keys(voices)) if (away.has(id)) delete voices[id]; // an item of a brand below the level of the app
  for (const [id, v] of Object.entries(voices)) {
    const e = (m) => bad.push(`voices ${id}: ${m}`);
    if (!pid.has(id)) e('unknown item');
    for (const [t, i] of [...(v.g || []), ...(v.b || [])]) if (!(t?.length >= 4 && t.length <= 36 && /[가-힣]/.test(t)) || !v.s?.[i]) e(`point "${t}" needs 4-36 characters and a source`);
    for (const s of v.s || []) if (!s.p || !/^https:\/\//.test(s.u) || DOMAIN_NO.test(host(s.u))) e(`source ${s.u}`);
    if (v.r && !(v.r[0] >= 1 && v.r[0] <= 5 && v.r[1] >= 5 && v.r[2] && /^https:\/\//.test(v.r[3]))) e('r: [1-5, five ratings or more, shop, url]');
    for (const c of v.c || []) if (!c[0] || !V.color.has(c[1])) e(`colour ${c}`);
    const m = JSON.stringify([v.g, v.b]).match(BANNED); if (m) e(`wording not allowed: ${m[0]}`);
  }
  bad.forEach((x) => console.log(`ERROR ${x}`)); if (bad.length && !lenient) process.exit(1);
  fs.writeFileSync(path.join(ROOT, 'web/js/voices.js'), `${head}export const VOICES = ${lit(voices)};\n`);
  console.log(`wrote web/js/voices.js: ${Object.keys(voices).length} items, ${Object.values(voices).filter((v) => v.s?.length).length} with reviews, ${Object.values(voices).filter((v) => v.r).length} with buyers' ratings`);
}

/** deep.json: what enthusiasts know (reference numbers, leathers, eras). Every topic names its sources. */
function writeDeep({ V, P, B, lit, head }) {
  const list = JSON.parse(fs.readFileSync(path.join(DIR, 'deep.json'), 'utf8')); const bad = [];
  const pid = new Set(P.map((p) => p.id)); const bid = new Set(B.map((b) => b.id)); const ids = new Set();
  for (const t of list) {
    const e = (m) => bad.push(`deep ${t.id}: ${m}`);
    if (!/^[a-z0-9-]+$/.test(t.id || '') || ids.has(t.id)) e('id'); ids.add(t.id);
    if (!t.g || !t.k || !(t.d?.length >= 20 && t.d.length <= 200)) e('g, k, d (20-200)');
    if (!(t.rows?.length >= 3) || t.rows.some((r) => r.length !== 2 || !r[0] || !(r[1]?.length >= 4 && r[1].length <= 220))) e('rows: at least 3 of [term, text 4-220]');
    if (!t.src?.length || t.src.some((s) => !s.p || !/^https:\/\//.test(s.u) || DOMAIN_NO.test(host(s.u)))) e('src: [{p, u}]');
    if (t.c && !V.cat.has(t.c)) e(`c ${t.c}`);
    for (const x of t.br || []) if (!bid.has(x)) e(`brand ${x}`); for (const x of t.ids || []) if (!pid.has(x)) e(`item ${x}`);
    const m = JSON.stringify(t).match(BANNED); if (m) e(`wording not allowed: ${m[0]}`);
  }
  bad.forEach((x) => console.log(`ERROR ${x}`)); if (bad.length) process.exit(1);
  fs.writeFileSync(path.join(ROOT, 'web/js/deep.js'), `${head}export const DEEP = ${lit(list)};\n`);
  console.log(`wrote web/js/deep.js: ${list.length} topics, ${list.reduce((n, t) => n + t.rows.length, 0)} rows`);
}

// Filter objects in guides/trends: { dimension key: [option ids] } with the app's short keys.
const FKEYS = { g: 'gender', c: 'cat', z: 'detail', lv: 'level', a: 'age', o: 'occasion', m: 'mood', lg: 'logo', pt: 'pattern', se: 'season', cl: 'color', mt: 'material', pr: 'price', co: 'country', er: 'era', gr: 'group', ti: 'tier' };
const nrm = (x) => String(x).normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();

function writeEditorial({ V, SUBCAT, P, B, lit }) {
  const load = (f) => { const x = path.join(DIR, f); if (!fs.existsSync(x)) return null; try { return JSON.parse(fs.readFileSync(x, 'utf8')); } catch (e) { console.log(`ERROR ${f}: ${e.message}`); if (!lenient) process.exit(1); return null; } };
  const probs = []; const bIds = new Set(B.map((b) => b.id)); const allB = B;
  const cleanF = (f, at) => {
    const out = {};
    for (const [k, v0] of Object.entries(f || {})) {
      const v = Array.isArray(v0) ? v0 : [v0];
      const ok = v.filter((x) => (k === 's' ? SUBCAT.has(x) : k === 'br' ? bIds.has(x) : V[FKEYS[k]]?.has(x)));
      if (ok.length !== v.length) probs.push(`${at}: filter ${k} has unknown ids ${v.filter((x) => !ok.includes(x)).join(',')}`);
      if (ok.length) out[k] = ok;
    }
    return out;
  };
  // Match "brand|model" names from articles to catalogue items: every word of the model name must be there.
  const find = (b, name) => {
    const want = nrm(name).split(' ').filter((w) => w.length > 1 && !['the', 'bag', 'small', 'medium', 'large', 'in'].includes(w));
    if (!want.length) return null;
    const c = P.filter((p) => p.b === b).map((p) => ({ p, w: new Set(nrm(`${p.n} ${(p.al || []).join(' ')}`).split(' ')) })).filter((x) => want.every((w) => x.w.has(w)));
    return c.sort((x, y) => x.w.size - y.w.size)[0]?.p.id || null;
  };
  const guides = load('guides.json') || { types: {}, moods: {}, ages: {}, occasions: {}, patterns: {}, materials: {}, terms: [], firsts: [], care: [] };
  const T = load('trends.json') || { checked: '', trends: [], hot: [], reports: [], news: [], korea: [] };
  for (const x of guides.firsts || []) x.f = cleanF(x.f, `firsts ${x.id}`);
  for (const [kind, dim] of [['moods', 'mood'], ['ages', 'age'], ['occasions', 'occasion'], ['patterns', 'pattern'], ['materials', 'material']]) {
    for (const id of Object.keys(guides[kind] || {})) if (!V[dim].has(id)) { probs.push(`guides.${kind}.${id}: unknown id`); delete guides[kind][id]; }
    for (const id of V[dim]) if (!guides[kind]?.[id]) probs.push(`guides.${kind}: ${id} has no text`);
  }
  for (const id of SUBCAT.keys()) if (!guides.types?.[id]) probs.push(`guides.types: ${id} has no text`);
  const srcOk = (x) => x && /^https:\/\//.test(x.url || '') && x.pub && x.t;
  T.trends = (T.trends || []).filter((t) => { const ok = (t.src || []).filter(srcOk); if (!ok.length) probs.push(`trend ${t.id}: no usable source, left out`); t.src = ok; return ok.length; });
  for (const t of T.trends) {
    t.f = cleanF(t.f, `trend ${t.id}`);
    t.brands = (t.brands || []).filter((b) => bIds.has(b));
    t.ids = [...new Set((t.items || []).map((x) => { const [b, n, id] = String(x).split('|'); return id ? (P.some((p) => p.id === id) ? id : null) : find(b, n || ''); }).filter(Boolean))];
  }
  T.hot = (T.hot || []).filter((h) => { const ok = srcOk(h.src) && allB.some((b) => b.id === h.b); if (!ok) probs.push(`hot ${h.b} ${h.n}: no source or brand, left out`); return ok; });
  for (const h of T.hot) { if (h.pid && !P.some((p) => p.id === h.pid)) { probs.push(`hot ${h.b} ${h.n}: unknown pid ${h.pid}`); h.pid = null; } h.pid = h.pid || (h.nopid ? null : find(h.b, h.n)); delete h.nopid; }
  T.news = (T.news || []).filter((n) => { const ok = srcOk(n.src); if (!ok) probs.push(`news ${n.t}: no source, left out`); if (n.b && !bIds.has(n.b)) n.b = null; return ok; }).sort((a, b) => String(b.date).localeCompare(String(a.date)));
  T.korea = (T.korea || []).filter((k) => srcOk(k.src)); T.reports = (T.reports || []).filter((r) => srcOk(r.src));
  // Trends are about now: what was last reported more than four months before the day we checked leaves the app, and the latest comes first.
  const day = (d) => { const [y, m = 1, x] = String(d || '').split('-').map(Number); return x ? Date.UTC(y, m - 1, x) : Date.UTC(y, m, 0); }; // "2026-10": its last day
  const recent = (l, at) => { const o = l.map((x) => [x, Math.max(...[].concat(at(x)).map(day))]); const k = o.filter(([, d]) => day(T.checked) - d <= 120 * 864e5); old += o.length - k.length; return k.sort((x, y) => y[1] - x[1]).map(([x]) => x); }; let old = 0;
  // trends: those reported within six weeks first, and in both halves one of every kind in turn, bags leading
  const KIND = ['bag', 'clothing', 'shoes', 'acc', 'jewelry', 'watch', 'color', 'material', 'pattern', 'styling', 'beauty']; const last = (t) => Math.max(...t.src.map((s) => day(s.date)));
  const turns = (l) => { const by = new Map(KIND.map((k) => [k, []])); for (const t of l) { if (!by.has(t.kind)) by.set(t.kind, []); by.get(t.kind).push(t); } const o = []; for (let i = 0; o.length < l.length; i += 1) for (const x of by.values()) if (x[i]) o.push(x[i]); return o; };
  T.trends = recent(T.trends, (t) => t.src.map((s) => s.date)); const now = T.trends.filter((t) => day(T.checked) - last(t) <= 45 * 864e5); T.trends = [...turns(now), ...turns(T.trends.filter((t) => !now.includes(t)))]; T.hot = recent(T.hot, (h) => h.src.date); T.news = recent(T.news, (n) => n.date); T.korea = recent(T.korea, (k) => k.src.date); T.reports = recent(T.reports, (r) => r.date);
  // only trend pages show article titles; elsewhere the app shows publisher, date and link
  const slim = JSON.parse(JSON.stringify(T, (k, v) => (k === 'src' && v && !Array.isArray(v) ? (({ t, ...r }) => r)(v) : v)));
  const out = `// Generated by tools/data/catalog.cjs build from guides.json and trends.json. Do not edit.\nexport const GUIDES = ${lit(guides)};\nexport const TREND = ${lit(slim)};\n`;
  fs.writeFileSync(path.join(ROOT, 'web/js/editorial.js'), out);
  probs.slice(0, 30).forEach((x) => console.log(`note  ${x}`)); if (probs.length > 30) console.log(`… ${probs.length - 30} more notes`);
  console.log(`wrote web/js/editorial.js: ${Object.keys(guides.types || {}).length} type guides, ${T.trends.length} trends, ${T.hot.length} hot items (${T.hot.filter((h) => h.pid).length} in the catalogue), ${T.news.length} news, ${old} older than four months left out, ${(out.length / 1024).toFixed(0)} KB`);
}
main().catch((e) => { console.error(e); process.exit(1); });
