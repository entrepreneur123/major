#!/usr/bin/env node
// Builds web/js/media.js from the credit records in tools/photos/credits-*.json.
//   node tools/photos/build_media.cjs [--skip=group,…] [--prune]     --prune deletes picture files nothing uses
// reject.json lists pictures that were looked at and turned down: { "<picture id>": "<reason>" }.
// PHOTOS[id]  one licence-checked product photo: author, licence, source page, what was changed.
// LOGOS[id]   one brand logo file (public-domain text logo): file names, aspect ratio, source.
// Records are only taken over when the files they point to exist, so a half-finished batch
// never produces a broken image in the app.
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const WEB = path.join(ROOT, 'web');
// --skip=r2watch,r2wear leaves out picture groups that nobody has looked at yet.
const SKIP = (process.argv.find((a) => a.startsWith('--skip=')) || '').slice(7).split(',').filter(Boolean);
const read = (f) => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch (e) { if (e.code !== 'ENOENT') throw new Error(`${f}: ${e.message}`); return []; } };
const REJECT = fs.existsSync(path.join(__dirname, 'reject.json')) ? JSON.parse(fs.readFileSync(path.join(__dirname, 'reject.json'), 'utf8')) : {};
const https = (u) => (u || '').replace(/^http:\/\//, 'https://').replace(/^\/\//, 'https://');
const clean = (s, n = 120) => String(s || '').replace(/\s+/g, ' ').replace(/\s*\((talk|토론)\)\s*/gi, ' ').trim().slice(0, n);

const CHANGES = { cutout: '배경 제거·크롭', photo: '크롭' };

function photos() {
  const out = {};
  const more = {}; // extra photos (other angles, colours, worn): product id -> [record]
  const problems = [];
  // photo-notes.json: { "<id>": "<Korean note>" } where the photo shows another version of the item
  // (newer records carry the note themselves as note_ko)
  const NOTES = fs.existsSync(path.join(__dirname, 'photo-notes.json')) ? JSON.parse(fs.readFileSync(path.join(__dirname, 'photo-notes.json'), 'utf8')) : {};
  const groups = fs.readdirSync(__dirname).filter((f) => /^credits-[a-z0-9]+\.json$/.test(f) && f !== 'credits-logos.json' && !SKIP.includes(f.slice(8, -5))).sort();
  for (const g of groups) {
    for (const r of read(path.join(__dirname, g))) {
      if (!r || !r.id || !r.file || REJECT[r.id]) continue;
      const big = path.join(WEB, 'img/p', `${r.id}.webp`);
      const small = path.join(WEB, 'img/p', `${r.id}@s.webp`);
      if (!fs.existsSync(big) || !fs.existsSync(small)) { problems.push(`${r.id}: image file missing`); continue; }
      if (out[r.id] || Object.values(more).some((l) => l.some((x) => x.k === r.id))) { problems.push(`${r.id}: duplicate record (kept the first)`); continue; }
      const met = String(r.file).startsWith('met:');
      const lic = clean(r.license || r.license_used, 40);
      if (!lic || /\bN[CD]\b|non-?commercial|no ?deriv/i.test(lic)) { problems.push(`${r.id}: licence not usable (${lic || 'none'})`); continue; }
      const rec = {
        a: clean(r.attribution_required_text || r.author || (met ? 'The Metropolitan Museum of Art' : ''), 90) || '작자 미상',
        // CC licences before 4.0 also ask for the title of the work.
        ...(/^CC BY(-SA)? [123]/.test(lic) && !met ? { t: clean(String(r.file).replace(/^File:/, '').replace(/\.\w{3,4}$/, '').replace(/_/g, ' '), 110) } : {}),
        l: lic,
        u: https(r.license_url),
        s: https(r.page),
        ch: CHANGES[r.mode] || '크롭',
        ...(met ? { met: 1 } : {}),
        ...(NOTES[r.id] || r.note_ko ? { n: clean(NOTES[r.id] || r.note_ko, 90) } : {}),
        ...(r.view_ko ? { v: clean(r.view_ko, 16) } : {}),
      };
      if (r.of && r.of !== r.id) (more[r.of] ||= []).push({ k: r.id, ...rec }); else out[r.id] = rec;
    }
  }
  for (const id of Object.keys(more)) {
    if (out[id]) more[id].sort((x, y) => x.k.localeCompare(y.k, 'en', { numeric: true }));
    else { problems.push(`${id}: extra photos without a main photo`); delete more[id]; }
  }
  return { out, more, problems };
}

function aspectOf(file) {
  if (file.endsWith('.png')) { // PNG header: width and height are big-endian at bytes 16 and 20
    const b = fs.readFileSync(file);
    if (b.length < 24 || b.toString('latin1', 1, 4) !== 'PNG') return 0;
    const w = b.readUInt32BE(16); const h = b.readUInt32BE(20);
    return h ? Math.round((w / h) * 1000) / 1000 : 0;
  }
  if (file.endsWith('.webp')) { // lossless WebP: 14-bit width-1 and height-1 after the VP8L signature byte
    const b = fs.readFileSync(file);
    const at = b.indexOf('VP8L', 12, 'latin1');
    if (at < 0 || b[at + 8] !== 0x2f) return 0;
    const bits = b.readUInt32LE(at + 9);
    return Math.round((((bits & 0x3fff) + 1) / (((bits >>> 14) & 0x3fff) + 1)) * 1000) / 1000;
  }
  const svg = fs.readFileSync(file, 'utf8');
  const m = svg.match(/viewBox\s*=\s*"([^"]+)"/);
  if (!m) return 0;
  const v = m[1].trim().split(/[\s,]+/).map(Number);
  return v.length === 4 && v[3] > 0 ? Math.round((v[2] / v[3]) * 1000) / 1000 : 0;
}
const firstOf = (base) => ['.svg', '.webp', '.png'].map((e) => base + e).find((f) => fs.existsSync(f));

// Brand ids in the catalogue. Logos of other brands are left out of the app.
const BRAND_IDS = (() => {
  const dir = path.join(ROOT, 'tools/data/catalog');
  const ids = new Set();
  for (const f of fs.readdirSync(dir).filter((x) => x.endsWith('.brands.jsonl'))) {
    for (const line of fs.readFileSync(path.join(dir, f), 'utf8').split('\n')) if (line.trim()) { try { ids.add(JSON.parse(line).id); } catch { /* catalog.cjs reports bad lines */ } }
  }
  return ids;
})();

function logos() {
  const out = {};
  const problems = [];
  for (const r of read(path.join(__dirname, 'credits-logos.json'))) {
    if (!r || !r.id || !r.file || !BRAND_IDS.has(r.id)) continue;
    const f = firstOf(path.join(WEB, 'img/brand', r.id));
    if (!f) { problems.push(`${r.id}: logo file missing`); continue; }
    const wmf = firstOf(path.join(WEB, 'img/brand', `${r.id}-wm`));
    const ar = aspectOf(f);
    if (!ar) { problems.push(`${r.id}: logo has no usable size`); continue; }
    const rec = { f: path.basename(f), ar, l: clean(r.license, 40), s: https(r.page) };
    if (wmf) { const arw = aspectOf(wmf); if (arw) { rec.wm = path.basename(wmf); rec.arw = arw; } }
    out[r.id] = rec;
  }
  return { out, problems };
}

// looks.json: photos of garment types being worn (no brand, no face): [{ id, t: [type ids], m, g, v, a, s, l, u, ch, ai? }].
function looks() {
  const out = []; const problems = [];
  for (const r of read(path.join(__dirname, 'looks.json'))) {
    if (!['', '@s'].every((x) => fs.existsSync(path.join(WEB, 'img/look', `${r.id}${x}.webp`)))) { problems.push(`look ${r.id}: image file missing`); continue; }
    if (!Array.isArray(r.t) || !r.t.length || !r.v || !r.l || !https(r.s).startsWith('https://')) { problems.push(`look ${r.id}: record incomplete`); continue; }
    out.push({ k: r.id, t: r.t, m: r.m || [], g: r.g, v: clean(r.v, 40), ...(r.a ? { a: clean(r.a, 60) } : {}), l: clean(r.l, 40), u: https(r.u), s: https(r.s), ch: clean(r.ch || '크롭', 40), ...(r.ai ? { ai: 1 } : {}) });
  }
  return { out, problems };
}

const P = photos();
const L = logos();
const K = looks();
const body = `// GENERATED by tools/photos/build_media.cjs from tools/photos/credits-*.json. Do not edit by hand.
// PHOTOS: licence-checked product photos (Wikimedia Commons / The Met Open Access), with credits.
// MORE: further photos of the same item (other angles, colours, worn), each with its own credit.
// LOOKS: garment types being worn, from free photo libraries; no brand and no face is shown.
// LOGOS: brand logos (public-domain text logos from Wikimedia Commons). Trademarks remain with
// their owners; logos are shown only to identify the brand.
export const PHOTOS = ${JSON.stringify(P.out, null, 0).replace(/},"/g, '},\n  "').replace(/^\{/, '{\n  ').replace(/\}$/, ',\n}')};
export const MORE = ${JSON.stringify(P.more, null, 0).replace(/\],"/g, '],\n  "').replace(/^\{/, '{\n  ').replace(/\}$/, ',\n}')};
export const LOOKS = ${JSON.stringify(K.out).replace(/\},\{/g, '},\n  {').replace(/^\[\{/, '[\n  {').replace(/\}\]$/, '},\n]')};
export const LOGOS = ${JSON.stringify(L.out, null, 0).replace(/},"/g, '},\n  "').replace(/^\{/, '{\n  ').replace(/\}$/, ',\n}')};
`;
fs.writeFileSync(path.join(WEB, 'js/media.js'), body.replace(/\{\n {2},\n\}/g, '{}'));
console.log(`photos ${Object.keys(P.out).length}, extra ${Object.values(P.more).flat().length} on ${Object.keys(P.more).length} items, looks ${K.out.length}, logos ${Object.keys(L.out).length}`);
for (const p of [...P.problems, ...K.problems, ...L.problems]) console.log('  !', p);
// Every picture file in the app must have a credit: files without one are listed, or deleted with --prune.
const used = new Set([...Object.keys(P.out), ...Object.values(P.more).flat().map((x) => x.k)].flatMap((k) => [`${k}.webp`, `${k}@s.webp`]));
const loose = fs.readdirSync(path.join(WEB, 'img/p')).filter((f) => !used.has(f));
if (process.argv.includes('--prune')) loose.forEach((f) => fs.unlinkSync(path.join(WEB, 'img/p', f)));
if (loose.length) console.log(`  ${loose.length} picture files without a credit${process.argv.includes('--prune') ? ' deleted' : ' (use --prune)'}`);
