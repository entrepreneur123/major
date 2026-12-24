// What the app knows about prices beyond the list price of today: price changes the press reported, the list price of the
// same product number abroad, announced season sales, exchange rates; and what is on sale now.
//   node tools/data/info.mjs build          tools/data/info/* -> web/js/market.js, web/js/reduced.js (sale prices, from reduced.jsonl)
//   node tools/data/info.mjs items <file>   the items for tools/data/collect/countries.py
//   node tools/data/info.mjs missing        items whose Korean list price countries.py found while the catalogue has none
// Kept apart from the catalogue: sources, dates and quotes stand in tools/data/info, one record a line.
import fs from 'node:fs';
const W = new URL('../../web/js/', import.meta.url); const S = new URL('./info/', import.meta.url);
const read = (f) => fs.readFileSync(new URL(f, S), 'utf8');
const lines = (f) => read(f).split('\n').filter(Boolean).map((l) => JSON.parse(l));
const [, , cmd, out] = process.argv;
const D = await import(new URL('data.js', W)); await D.loadDetails();
const own = new Map(D.PRODUCTS.map((p) => [p.id, p])); const brands = new Set(D.BRANDS.map((b) => b.id));
const noKorean = (p) => p.np || p.fp || p.end; // our record has no Korean list price: a comparison with Korea would contradict it
if (cmd === 'items') {
  await D.loadItems(D.PRODUCTS.map((p) => p.id));
  fs.writeFileSync(out, JSON.stringify(D.PRODUCTS.map(({ id, b, c, s, k, n, p, fp, pAt, np, end, fx, es, src, spec }) => ({ id, b, c, s, k, n, p, fp, pAt, np, end, fx, es, src, spec }))));
  console.log(`${D.PRODUCTS.length} items -> ${out}`);
} else if (cmd === 'missing') {
  for (const x of lines('countries.jsonl')) if (own.has(x.id) && noKorean(own.get(x.id))) console.log(x.id, x.p.KR[0], x.at, x.p.KR[1]);
} else if (cmd === 'build') {
  const src = []; const place = new Map();
  const at = (s) => { const k = s.join('\t'); if (!place.has(k)) { place.set(k, src.length); src.push(s); } return place.get(k); };
  const plain = (u) => { const v = decodeURI(u); return encodeURI(v) === u && !/\s/.test(v) ? v : u; }; // Korean and Japanese addresses in plain letters: a third of the size
  const sales = JSON.parse(read('sales.json')); const of = (k) => { if (!sales.src[k]) throw new Error(`no source ${k}`); return at(sales.src[k]); };
  const hist = lines('history.jsonl').filter((h) => !h.id || own.has(h.id)); const world = lines('countries.jsonl').filter((x) => own.has(x.id) && !noKorean(own.get(x.id)));
  // Houses below the level of this app (tools/data/catalog/level.json) stay in the files here and out of the app.
  const events = sales.events.map((e) => ({ ...e, b: e.b.filter((b) => brands.has(b)) })).filter((e) => e.b.length);
  // House by house: when list prices changed. Reports about a house first; a change known only from one of its items is added for months they miss.
  const month = (x) => `${x.b} ${x.at.slice(0, 7)}`; const said = lines('moves.jsonl').filter((x) => brands.has(x.b)); const has = new Set(said.map(month));
  const more = new Map(); for (const h of hist) if (brands.has(h.b) && h.from && h.at.length > 4 && (h.cur || 'KRW') === 'KRW' && !has.has(month(h))) { const o = more.get(month(h)) || { b: h.b, at: h.at, dir: 0, src: h.src }; o.dir += Math.sign(h.to - h.from); more.set(month(h), o); }
  const moves = [...said, ...[...more.values()].map((x) => ({ ...x, dir: x.dir > 0 ? 'up' : x.dir < 0 ? 'down' : '' }))];
  const M = {
    care: lines('care.jsonl').filter((x) => x.b === 'law' || brands.has(x.b)).reduce((o, x) => { (o[x.b] ||= []).push([x.k, x.t, x.n || '', at(x.src), x.at, ...(x.c ? [x.c] : [])]); return o; }, {}),
    moves: moves.map((x) => [x.b, x.at, x.what || '', x.dir === 'up' ? 1 : x.dir === 'down' ? -1 : 0, x.pct?.[0] || 0, x.pct?.[1] || 0, x.planned ? 1 : 0, at(x.src), ...(x.c?.length ? [x.c.join(' ')] : [])]),
    rates: JSON.parse(read('rates.json')),
    hist: hist.filter((h) => brands.has(h.b) && (h.cur || 'KRW') === 'KRW').map((h) => [h.id || '', h.b, h.k || '', h.at, h.from || 0, h.to, at(h.src)]), // the app says "list prices in Korea"
    world: Object.fromEntries(world.map((x) => [x.id, [x.at, ...['KR', 'US', 'FR', 'JP'].map((k) => (x.p[k] ? [x.p[k][0], plain(x.p[k][1]).replace('https://', '')] : 0))]])),
    sales: events.map((e) => ({ ...e, src: of(e.src) })),
    rest: Object.fromEntries(Object.entries(sales.rest).map(([k, v]) => [k, { ...v, b: v.b.filter((b) => brands.has(b)), src: of(v.src) }])),
    src,
  };
  // What is on sale: [price before, price now, sizes left, currency, day, page when it is not the item's own, only some options, last day]
  // The last day only where the shop itself names it for these items (ends.jsonl: its page and its words).
  const ends = new Map(lines('ends.jsonl').flatMap((x) => x.ids.map((id) => [id, x.end])));
  const red = lines('reduced.jsonl').filter((x) => own.has(x.id) && !own.get(x.id).end); const days = [...new Set(red.map((x) => x.at))].sort().reverse(); const cur = ['KRW', ...new Set(red.map((x) => x.cur).filter((c) => c !== 'KRW'))];
  const trim = (r) => { while (!r[r.length - 1]) r.pop(); return r; };
  const big = (z) => { const n = parseFloat(z.replace(',', '.').replace(/^\D+(?=\d)/, '')); const m = z.match(/^(\d*)(X*)(S|M|L)\b/); return m ? 1000 + { S: -1, M: 0, L: 1 }[m[3]] * (1 + (Number(m[1]) || m[2].length)) : n; }; // XS S M L XL, 36 36.5 37
  const sized = (l) => l.slice().sort((a, b) => big(a) - big(b));
  const RED = { at: days, cur, rows: Object.fromEntries(red.map((x) => [x.id, trim([x.was, x.now, sized(x.z || []).join('|'), cur.indexOf(x.cur), days.indexOf(x.at), x.u ? plain(x.u) : 0, x.part ? 1 : 0, ends.get(x.id) > x.at ? ends.get(x.id) : 0])])) };
  fs.writeFileSync(new URL('reduced.js', W), `// Generated by tools/data/info.mjs from tools/data/info/reduced.jsonl. Do not edit.\nexport const RED = JSON.parse(${JSON.stringify(JSON.stringify(RED))});\n`);
  console.log(`wrote web/js/reduced.js: ${red.length} items on sale, read ${days.join(', ')}`);
  const text = `// Generated by tools/data/info.mjs. Do not edit.\nexport const MARKET = JSON.parse(${JSON.stringify(JSON.stringify(M))});\n`;
  fs.writeFileSync(new URL('market.js', W), text);
  console.log(`wrote web/js/market.js: ${M.hist.length} price changes, ${Object.keys(M.world).length} items in several countries, ${M.sales.length} announced sales, ${src.length} sources, ${Math.round(text.length / 1024)} KB`);
} else { console.log('build | items <file>'); process.exitCode = 1; }
