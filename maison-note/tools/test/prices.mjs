// Price history, prices abroad, import tax and sales: the data against the catalogue, the sums against sums done by hand.
// Usage: node tools/test/prices.mjs
const at = (f) => new URL(`../../web/js/${f}.js`, import.meta.url);
globalThis.document ??= { createElement: () => ({}), querySelector: () => null, documentElement: {}, addEventListener() {} }; globalThis.addEventListener ??= () => {}; globalThis.window ??= globalThis; globalThis.location ??= { hash: '', href: 'http://x/' };
const { RED } = await import(at('reduced')); const real = Date; // sale prices are read on the day they were taken, so that the test says the same next month
const on = (day, fn) => { const t = new real(`${day}T12:00:00`).getTime(); globalThis.Date = class extends real { constructor(...a) { super(...(a.length ? a : [t])); } static now() { return t; } }; try { return fn(); } finally { globalThis.Date = real; } };
const D = await import(at('data')); const E = await import(at('engine')); const P = await import(at('prices')); const seen = RED.at.slice().sort().pop();
globalThis.Date = class extends real { constructor(...a) { super(...(a.length ? a : [`${seen}T12:00:00`])); } static now() { return new real(`${seen}T12:00:00`).getTime(); } }; await P.loadMarket(); globalThis.Date = real; // first, as in the app: it may arrive before the rest of the items
const T = await import(at('duty')); const S = await import(at('sales')); const M = P.market();
let bad = 0; const ok = (v, name, info = '') => { if (!v) bad += 1; console.log(`${v ? 'PASS' : 'FAIL'} ${name}${v || !info ? '' : ` ${String(info).slice(0, 400)}`}`); };
const DAY = /^20\d\d-\d\d(-\d\d)?$/; const list = (l) => l.slice(0, 6).map((x) => JSON.stringify(x)).join(' ');

// ---- data
let w = M.src.filter((s) => s.length !== 3 || !s[0] || !/^https:\/\//.test(s[2]) || (s[1] && !DAY.test(s[1]))); ok(!w.length, `${M.src.length} sources have a name, a day and an address`, list(w));
w = M.hist.filter(([id, b, k, day, from, to, src]) => !(id ? E.PROD.get(id)?.b === b : k && E.BRAND.has(b)) || !/^20\d\d(\.\d\d){0,2}$/.test(day) || !(to > 0) || from < 0 || from === to || (from && (to / from > 1.8 || to / from < 0.6)) || !M.src[src]); ok(!w.length, `${M.hist.length} price changes: known item or house, a day, a change within reason`, list(w));
const last = Math.max(...M.hist.map((h) => Number(h[3].replace(/\./g, '').padEnd(8, '0')))); const now = new Date(); ok(last <= now.getFullYear() * 1e4 + (now.getMonth() + 1) * 100 + 31, 'no price change lies in the future', last);
w = M.hist.filter(([id]) => id && !P.stepsOf(id).length).map((h) => h[0]); ok(!w.length, 'every price change is found from its item', `${w.length}: ${list(w)}`);
// The latest reported price and the one we show: the same, or ours is newer than the report.
w = E.PROD && [...new Set(M.hist.map((h) => h[0]).filter(Boolean))].map((id) => [id, P.stepsOf(id)[0], E.PROD.get(id)]).filter(([, s, p]) => !p.fp && p.pAt && !p.np && p.p < s.to * 0.95 && p.pAt.replace(/\./g, '').padEnd(8, '0') < s.at.replace(/\./g, '').padEnd(8, '0')).map(([id, s, p]) => [id, p.p, p.pAt, s.to, s.at]); ok(!w.length, 'no item shows a price older than a reported rise', list(w));
w = Object.keys(M.world).filter((id) => { const p = E.PROD.get(id); const x = p && P.worldOf(id); return !p || p.np || p.end || p.fp || x.rows[0].k !== 'KR' || x.rows.length < 2 || Math.abs(x.rows[0].n / p.p - 1) > 0.006 || x.rows.some((r) => !/^https:\/\/[\w.-]+\/\S*$/.test(r.url) || r.rel < 0.55 || r.rel > 1.5); }); ok(!w.length, `${Object.keys(M.world).length} items abroad: Korea's price is the one we show, the others lie near it`, list(w));
w = M.sales.filter((e) => !/^20\d\d-\d\d-\d\d$/.test(e.at) || !e.where || (e.off && !/^최대 \d+%$/.test(e.off)) || !/^https:\/\//.test(M.src[e.src]?.[2] || '') || !Array.isArray(e.b) || !e.b.length || e.b.some((b) => !E.BRAND.has(b))); ok(!w.length, `${M.sales.length} announced sales have a full day, a place, a source and houses we know`, list(w));
w = [...new Set(M.sales.flatMap((e) => e.b))].filter((b) => S.noSale(b)); ok(!w.length, 'no house is said both to have a season sale and to have none', list(w));

// ---- items on sale
const rows = Object.entries(RED.rows); const day0 = RED.at.every((d) => /^20\d\d-\d\d-\d\d$/.test(d)); const offs = [...E.offers()].map(([id, o]) => [E.PROD.get(id), o]);
w = rows.filter(([id, [was, now, z = '', c = 0, a = 0, u = '']]) => !E.PROD.has(id) || !(now > 0) || !(now < was) || !RED.cur[c] || !RED.at[a] || (z && z.split('|').some((x) => !x || x.length > 12)) || (u && !/^https:\/\/\S+$/.test(u))); ok(rows.length > 500 && day0 && !w.length, `${rows.length} items on sale: known item, lower than before, currency, day, sizes, page`, list(w));
w = offs.filter(([p]) => p.end || p.np).map(([p]) => p.id); ok(offs.length === rows.length && !w.length, 'every one of them can be bought and is shown', `${offs.length} of ${rows.length}: ${list(w)}`);
w = offs.filter(([, o]) => !(o.off >= 9 && o.off <= 95) || Math.abs((1 - o.now / o.was) * 100 - o.off) > 1).map(([p, o]) => [p.id, o.was, o.now, o.off]); ok(!w.length, 'the reduction is the one of the two prices, 9% to 95%', list(w));
w = offs.filter(([p, o]) => o.cur === 'KRW' && p.p !== o.was).map(([p, o]) => [p.id, p.p, o.was]); ok(!w.length, 'the price struck through is the list price of the item', `${w.length}: ${list(w)}`);
await D.loadItems(offs.map(([p]) => p.id)); w = offs.filter(([p, o]) => !/^https:\/\//.test(o.u || p.src || '')).map(([p]) => p.id); ok(!w.length, 'every one of them leads to the page of the brand', `${w.length}: ${list(w)}`);
const F = (q) => E.filterProducts(E.parseFilter(q)); w = [['sl=on', 0], ['sl=30', 30], ['sl=50', 50], ['sl=70', 70]].map(([q, n]) => [q, F(q).length, offs.filter(([, o]) => o.off >= n).length]).filter(([, x, y]) => x !== y || !x); ok(!w.length, 'the filter finds what is on sale, from 30, 50 and 70% on', list(w));
const top = E.sortProducts(F('sl=on'), 'mix'); w = top.slice(0, 40).map((p) => p.b); ok(top.length === offs.length && new Set(top).size === top.length && new Set(w).size === 40 && top.slice(0, 60).every((p) => D.hasPhoto(p)), 'the first forty on the sale screen come from forty houses and have a photo', `${top.length} ${new Set(w).size}`);
w = E.sortProducts(F('sl=on'), 'off').map((p) => E.offerOf(p).off); ok(w.every((x, i) => !i || x <= w[i - 1]), 'sorted by reduction'); w = E.sortProducts(F('sl=on'), 'priceAsc').filter((p) => !p.np).map(E.costs); ok(w.every((x, i) => !i || x >= w[i - 1]), 'sorted by the price of today', list(w));

const { readFileSync } = await import('node:fs'); const ENDS = readFileSync(new URL('../data/info/ends.jsonl', import.meta.url), 'utf8').trim().split('\n').map((l) => JSON.parse(l)); const isDay = (s) => /^20\d\d-\d\d-\d\d$/.test(s) && !Number.isNaN(Date.parse(s));
w = ENDS.filter((x) => !E.BRAND.has(x.b) || !isDay(x.end) || !isDay(x.read) || x.end < x.read || !/^https:\/\/\S+$/.test(x.src) || !(x.q?.length > 20) || !x.ids.length || x.ids.some((id) => E.PROD.get(id)?.b !== x.b)); ok(!w.length, `${ENDS.length} shops name the last day of their sale: known house and items, the page and its words`, list(w.map((x) => x.b)));
{ const said = new Map(ENDS.flatMap((x) => x.ids.map((id) => [id, x.end]))); w = offs.filter(([p, o]) => o.end !== (said.get(p.id) || '')).map(([p, o]) => [p.id, o.end]); ok(!w.length && offs.some(([, o]) => o.end), 'an end date stands on those items only', `${offs.filter(([, o]) => o.end).length} items ${list(w)}`); }

// ---- when each house changed its prices, warranty and returns, sizes of bags
const day = (at) => Number(at.replace(/\./g, '').padEnd(8, '0')); const nowN = now.getFullYear() * 1e4 + (now.getMonth() + 1) * 100 + now.getDate(); const CATS = new Set(D.PRODUCTS.map((p) => p.c));
w = M.moves.filter(([b, at, what, dir, lo, hi, plan, src, kinds]) => !E.BRAND.has(b) || !/^20\d\d(\.(0[1-9]|1[0-2])(\.(0[1-9]|[12]\d|3[01]))?)?$/.test(at) || typeof what !== 'string' || ![-1, 0, 1].includes(dir) || (lo && !hi) || lo > hi || hi > 60 || !M.src[src]?.[1] || (kinds && kinds.split(' ').some((c) => !CATS.has(c))) || (!plan && day(at) > nowN)); ok(!w.length, `${M.moves.length} reported changes have a house, a day that has passed, a size and an article with its day`, list(w));
w = M.moves.filter(([, at, , , , , plan, src]) => !plan && day(M.src[src][1].replace(/-/g, '.')) < day(at.slice(0, 7))); ok(!w.length, 'a change is only called done by an article from that month or later', list(w));
const once = M.moves.map((m) => m.slice(0, 7).join('|')); ok(new Set(once).size === once.length, 'no change stands in the list twice', list(once.filter((x, i) => once.indexOf(x) !== i)));
const MV = await import(at('moves')); const cal = MV.moveCalendar(); const months = (b) => new Set(M.moves.filter((m) => m[0] === b && !m[6] && m[1].length > 4 && Number(m[1].slice(0, 4)) >= 2024).map((m) => Number(m[1].slice(5, 7))));
w = cal.filter((x) => { const s = months(x.b.id); return x.marks.length !== s.size || x.marks.some((m) => !s.has(m.m)); }); ok(cal.length > 25 && !w.length, `the calendar of ${cal.length} houses shows the months of the reports and no other`, list(w.map((x) => x.b.id)));
w = cal.map((x) => [x.b.id, MV.timesText(x.b.id), new Set(M.moves.filter((m) => m[0] === x.b.id && !m[6] && m[1].startsWith(String(now.getFullYear()))).map((m) => m[1])).size]).filter(([, t, n]) => n && t !== `올해 ${n}번`); ok(!w.length, 'how often this year: as many days as were reported', list(w));
const facts = Object.entries(M.care).flatMap(([b, l]) => l.map((r) => [b, ...r]));
w = facts.filter(([b, k, t, n, src, seen, cats]) => !(b === 'law' || E.BRAND.has(b)) || !['warranty', 'service', 'return', 'shop'].includes(k) || !/(요|다)\.$/.test(t) || typeof n !== 'string' || !/^https:\/\//.test(M.src[src]?.[2] || '') || !/^20\d\d-\d\d-\d\d$/.test(seen) || day(seen.replace(/-/g, '.')) > nowN || cats?.some((c) => !CATS.has(c))); ok(facts.length > 80 && !w.length, `${facts.length} terms of warranty and return have a house, a page and the day we read it`, list(w));
w = facts.filter(([b, , , n]) => n && b !== 'law').filter(([, , t, n]) => (n.match(/\d+/g) || []).some((x) => !t.includes(x) && !(x === '2' && /24개월/.test(t)) && !(x === '1' && /1년/.test(t)) && !(x === '3' && /3년/.test(t)))); ok(!w.length, 'the short word beside a title says the same number as its sentence', list(w));
const BF = await import(at('before')); w = Object.entries(M.care).flatMap(([b, l]) => l.filter((r) => r[5]).map((r) => [b, r, BF.careOf(b, r[0]).find((x) => x.t === r[1])])).filter(([, r, x]) => !x.of && !{ bag: /가방|백/, watch: /시계/, jewelry: /주얼리|반지/, beauty: /뷰티/, clothing: /옷/ }[r[5].join()]?.test(x.t)); ok(!w.length, 'a term that holds for some kinds only says for which', list(w));
const SZ = await import(new URL('../data/sizes.mjs', import.meta.url)); const bags = D.PRODUCTS.filter((p) => p.c === 'bag'); await D.loadItems(bags.map((p) => p.id)); const fresh = SZ.sizesOf(bags); await D.loadDetails(); const kept = Object.fromEntries(Object.entries(D.SIZES).map(([id, s]) => [id, s.split(' ').map(Number)]));
w = [...new Set([...Object.keys(fresh), ...Object.keys(kept)])].filter((id) => String(fresh[id]) !== String(kept[id])); ok(!w.length, `sizes of ${Object.keys(kept).length} bags are those of the catalogue`, `node tools/data/sizes.mjs build: ${list(w)}`);

// ---- a sale price leaves the app by itself
const plus = (n) => new real(real.parse(`${seen}T12:00:00Z`) + n * 864e5).toISOString().slice(0, 10); const n = [0, 7, 8].map((d) => on(plus(d), () => P.isFresh(seen))); ok(n.join() === 'true,true,false', 'a sale price is shown for 7 days after we read it and no longer', n.join());
w = M.sales.map((e) => [e.b[0], ...[-60, -10, 5, 30].map((d) => on(new real(real.parse(`${e.at}T12:00:00Z`) + d * 864e5).toISOString().slice(0, 10), () => S.comingOf(e.b[0]).includes(e)))]).filter((x) => x.slice(1).join() !== 'false,true,true,false'); ok(!w.length, 'an announced sale is named from 45 days before to 14 days after it', list(w));
console.log(`     sale prices read on ${seen}${P.isFresh(seen) ? '' : ': too old, the sale screen is empty until tools/data/collect/sale_check.py runs again'}`);

// ---- taxes, each line worked out by hand
const sum = (k, price, o = {}) => { const r = T.landed(T.kindById(k), { price, dollars: 9999, ...o }); return [r.duty, r.special, r.edu, r.vat, r.total].join(); };
ok(sum('bag', 3e6) === '240000,248000,74400,356240,3918640', 'bag of 3,000,000: 8%, 20% of what lies above 2,000,000, 30% of that, 10%', sum('bag', 3e6));
ok(T.landed(T.kindById('bag'), { price: 3e5, dollars: 200.0000001, fromUS: true }).free && !T.landed(T.kindById('bag'), { price: 3e5, dollars: 200.01, fromUS: true }).free, 'exactly 200 dollars from the United States is free, whatever the rounding');
ok(sum('bag', 1851850) === '148140,0,0,199990,2199980' && sum('bag', 1.9e6) === '152000,10400,3120,206550,2272070', 'the consumption tax starts above 2,000,000 with duty', `${sum('bag', 1851850)} ${sum('bag', 1.9e6)}`);
ok(sum('clothing', 1e6, { ship: 5e4 }) === '136500,0,0,118650,1305150', 'coat of 1,000,000 with shipping of 50,000: 13% and 10%', sum('clothing', 1e6, { ship: 5e4 }));
ok(sum('jewelry', 6e6) === '480000,296000,88800,686480,7551280', 'ring of 6,000,000: above 5,000,000', sum('jewelry', 6e6));
const free = (dollars, fromUS) => T.landed(T.kindById('shoes'), { price: 2e5, dollars, fromUS }).free; ok(free(150, false) && !free(150.01, false) && free(200, true) && !free(200.01, true), 'free up to 150 dollars, from the United States 200');
w = D.PRODUCTS.filter((p) => ['car', 'drink', 'food', 'home'].includes(p.c) && T.kindOf(p)); ok(!w.length, 'cars, drinks, food and home have no tax sum', list(w.map((p) => p.id)));

// ---- words
ok(P.percent(1e6, 1.053e6) === '+5.3%' && P.percent(1e6, 8.8e5) === '−12%', 'percent'); const words = D.BRANDS.map((b) => on(seen, () => S.saleWord(b.id))).filter(Boolean); ok(words.length > 20 && words.every((x) => /^(세일 중 [\d,]+개|\d+\.\d+부터 시즌오프|공식 시즌오프 없음)$/.test(x)), `${words.length} houses have a word about their sales`, list([...new Set(words)]));
console.log(bad ? `${bad} failed` : 'all passed'); process.exit(bad ? 1 : 0);
