// Price history, prices abroad, import tax and sales: the data against the catalogue, the sums against sums done by hand.
// Usage: node tools/test/prices.mjs
const at = (f) => new URL(`../../web/js/${f}.js`, import.meta.url);
globalThis.document ??= { createElement: () => ({}), querySelector: () => null, documentElement: {}, addEventListener() {} }; globalThis.window ??= globalThis; globalThis.location ??= { hash: '', href: 'http://x/' };
const D = await import(at('data')); const E = await import(at('engine')); const P = await import(at('prices')); await P.loadMarket(); // first, as in the app: it may arrive before the rest of the items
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
w = M.sales.filter((e) => !/^20\d\d-\d\d(-\d\d)?$/.test(e.at) || (e.to && e.to < e.at) || !M.src[e.src] || !Object.keys(e.b).length || Object.keys(e.b).some((b) => !E.BRAND.has(b))); ok(!w.length, `${M.sales.length} sales have a day, a source and houses we know`, list(w));
// The sale screen says: spring and summer from May or June, autumn and winter from November to January. Two reports in three must agree.
for (const [se, months] of [['봄·여름', [5, 6]], ['가을·겨울', [11, 12, 1]]]) { const l = M.sales.filter((e) => e.se === se).flatMap((e) => Object.keys(e.b).map(() => Number(e.at.slice(5, 7)))); const hit = l.filter((m) => months.includes(m)).length; ok(l.length > 9 && hit / l.length > 0.66, `season sales ${se}: ${hit} of ${l.length} began in the months the screen names`); }
w = Object.keys(M.sales.reduce((o, e) => ({ ...o, ...e.b }), {})).filter((b) => S.noSale(b)); ok(!w.length, 'no house is said both to have a season sale and to have none', list(w));
w = M.shops.filter((x) => !/^https:\/\//.test(x.url) || !/^20\d\d-\d\d-\d\d$/.test(x.at) || (x.off && !/^최대 \d+%$/.test(x.off))); ok(!w.length, `${M.shops.length} shops have an address and a day`, list(w));

// ---- a shop's sale leaves the screen by itself
const real = Date; const on = (day, fn) => { const t = new real(`${day}T12:00:00`).getTime(); globalThis.Date = class extends real { constructor(...a) { super(...(a.length ? a : [t])); } static now() { return t; } }; try { return fn(); } finally { globalThis.Date = real; } };
const seen = M.shops.map((x) => x.at).sort().pop(); const plus = (n) => new real(real.parse(`${seen}T12:00:00Z`) + n * 864e5).toISOString().slice(0, 10);
const n = [0, 7, 8].map((d) => on(plus(d), () => S.openShops().length)); ok(n[0] > 0 && n[1] > 0 && n[2] === 0, 'a sale is shown for 7 days after we saw it and no longer', n.join());
const left = on(new real().toISOString().slice(0, 10), () => S.openShops().length); console.log(`     today ${left} of ${M.shops.length} shops are shown${left ? '' : ': run tools/data/collect/shops_check.py'}`);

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
ok(P.percent(1e6, 1.053e6) === '+5.3%' && P.percent(1e6, 8.8e5) === '−12%', 'percent'); const words = D.BRANDS.map((b) => S.saleWord(b.id)).filter(Boolean); ok(words.length > 20 && words.every((x) => /^(시즌오프 (\d+월·?)+|시즌오프 있음|공식 시즌오프 없음)$/.test(x)), `${words.length} houses have a word about their sales`, list([...new Set(words)]));
console.log(bad ? `${bad} failed` : 'all passed'); process.exit(bad ? 1 : 0);
