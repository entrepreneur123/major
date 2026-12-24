// The licensed edition: a copy of web/ that shows only what may be shown without asking anybody.
//   node tools/public.mjs OUTDIR           (OUTDIR/web is written; it must not exist yet)
//   EDITION=licensed tools/build_android.sh   makes such a copy and builds the app from it; tools/test/public.cjs looks at it in a browser
// What it leaves out of the copy, not only out of sight:
//   - every picture address of a brand or a shop (official.js, worn.js, d/o*.js, d/p*.js); photos under a free licence stay
//   - sale prices of houses whose terms forbid automated reading, or whose site refuses it (tools/data/info/rights.jsonl)
//   - sample ads and sample posts (DEMO)
// The page's own security rule (img-src) then lets the phone load pictures from Wikimedia only.
import fs from 'node:fs'; import path from 'node:path';
const ROOT = path.resolve(import.meta.dirname, '..'); const OUT = path.resolve(process.argv[2] || ''); const W = path.join(OUT, 'web');
if (!process.argv[2] || fs.existsSync(W)) { console.error('usage: node tools/public.mjs OUTDIR (OUTDIR/web must not exist yet)'); process.exit(1); }
const FREE = 'https://upload.wikimedia.org/';
fs.cpSync(path.join(ROOT, 'web'), W, { recursive: true });
const rd = (f) => fs.readFileSync(path.join(W, f), 'utf8'); const wr = (f, s) => fs.writeFileSync(path.join(W, f), s);
const swap = (f, a, b) => { const s = rd(f); if (s.split(a).length !== 2) throw new Error(`${f}: ${a.slice(0, 50)} stands there ${s.split(a).length - 1} times`); wr(f, s.replace(a, () => b)); };
const json = (x) => `JSON.parse(${JSON.stringify(JSON.stringify(x))})`;
swap('js/data.js', 'export const DEMO = true;', 'export const DEMO = false;');
swap('js/data.js', 'export const OFFICIAL = true;', 'export const OFFICIAL = false;');
// pictures: the numbers of the address list stay as they are, the addresses of others go
const off = rd('js/official.js'); const H = JSON.parse(off.match(/^const H = (\[.*\]);$/m)[1]); const free = H.indexOf(FREE); let gone = 0; let kept = 0;
const only = (rows) => rows.filter((r) => { if (r && r[0] === free) { kept++; return true; } gone++; return false; });
const mod = async (f) => import(`${path.join(ROOT, 'web', f)}`);
const { OFF } = await mod('js/official.js'); const first = Object.fromEntries(Object.entries(OFF).filter(([, r]) => only([r]).length));
wr('js/official.js', off.replace(/^const H = .*$/m, () => `const H = ${JSON.stringify(H.map((h, i) => (i === free ? h : '')))};`).replace(/^export const OFF = .*$/m, () => `export const OFF = ${json(first)};`));
for (const f of fs.readdirSync(path.join(W, 'js/d'))) {
  if (/^o\d+\.js$/.test(f)) { const { O } = await mod(`js/d/${f}`); wr(`js/d/${f}`, `export const O = ${json(O.map((r) => (r && only([r]).length ? r : 0)))};\n`); }
  if (/^p\d+\.js$/.test(f)) { const { MORE, CR } = await mod(`js/d/${f}`); const m = Object.fromEntries(Object.entries(MORE).map(([k, l]) => [k, only(l)]).filter(([, l]) => l.length)); wr(`js/d/${f}`, `export const MORE = ${json(m)};\nexport const CR = ${json(CR)};\n`); }
}
wr('js/worn.js', 'export const WORN = [];\n');
// sale prices
const rights = new Map(fs.readFileSync(path.join(ROOT, 'tools/data/info/rights.jsonl'), 'utf8').trim().split('\n').map((l) => JSON.parse(l)).map((r) => [r.b, r]));
const D = await mod('js/data.js'); await D.loadDetails(); const brand = new Map(D.PRODUCTS.map((p) => [p.id, p.b])); const { RED } = await mod('js/reduced.js'); const all = Object.keys(RED.rows).length;
const may = (b) => rights.get(b)?.read === 'ok'; // read and found without such a rule; unknown counts as no
RED.rows = Object.fromEntries(Object.entries(RED.rows).filter(([id]) => may(brand.get(id)))); wr('js/reduced.js', `export const RED = ${json(RED)};\n`);
swap('index.html', "img-src 'self' data: https:;", `img-src 'self' data: ${FREE.slice(0, -1)};`);
// nothing of the others may be left: an address of a picture in any script of the copy
const left = []; const walk = (d) => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const f = path.join(d, e.name); if (e.isDirectory()) walk(f); else if (/\.(js|html|css)$/.test(f)) { const m = fs.readFileSync(f, 'utf8').match(/https?:[^"'\\ )]+?\.(?:jpe?g|png|webp|avif)\b[^"'\\ )]*/gi) || []; left.push(...m.filter((u) => !u.includes('wikimedia.org') && !u.includes('metmuseum.org')).map((u) => `${path.relative(W, f)} ${u.slice(0, 110)}`)); } } }; walk(W);
if (left.length) { console.error(`picture addresses left: ${left.length}\n${left.slice(0, 8).join('\n')}`); process.exit(1); }
console.log(`${W}: ${kept} freely licensed picture addresses kept, ${gone} of brands and shops left out; sale items ${Object.keys(RED.rows).length} of ${all}`);
