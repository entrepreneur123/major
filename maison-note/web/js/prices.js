// What is known about a price beyond the one of today: how it changed (press reports) and what the same product number
// costs on the house's own sites abroad. Data: market.js (tools/data/info.mjs), read together with the other details.
import { PROD, BRAND, setOffers } from './engine.js';
import { loadDetails } from './data.js';

let M = null; let going = null; const byItem = new Map(); let changes = [];
const num = (at) => at.replace(/\./g, '').padEnd(8, '0');
/** One reported change. from is 0 when the report names the new price only. */
const step = ([id, b, k, at, from, to, src]) => ({ id: PROD.has(id) ? id : '', b, k: k || PROD.get(id)?.k || '', at, from, to, cur: 'KRW', src: source(src) });
export const market = () => M;
export const source = (i) => { const [pub, date, url] = M.src[i]; return { pub, date, url }; };
export const loadMarket = () => {
  going ||= Promise.all([import('./market.js'), import('./reduced.js'), loadDetails()]).then(([{ MARKET }, { RED }]) => { // most of the items a price belongs to arrive late
    M = MARKET; setOffers(readOffers(RED));
    changes = M.hist.map(step).filter((x) => x.k && BRAND.has(x.b)).sort((x, y) => num(y.at).localeCompare(num(x.at)));
    for (const x of changes) if (x.id) { if (!byItem.has(x.id)) byItem.set(x.id, []); byItem.get(x.id).push(x); }
  }).catch((e) => { going = null; throw e; });
  return going;
};
export const marketReady = () => !!M;

export const FRESH = 7; // days a sale price stays in the app after we read it: older ones may be over
const midnight = (s) => { const [y, m, d] = s.split('-').map(Number); return Date.UTC(y, m - 1, d); };
export const daysAgo = (s, now = new Date()) => Math.round((Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) - midnight(s)) / 864e5);
export const isFresh = (s) => { const d = daysAgo(s); return d >= -1 && d <= FRESH; }; // -1: the day of the reader may still be the one before ours
/** reduced.js -> the offers of the engine. A row: [price before, price now, sizes left, currency, day, page, only some options, last day the shop names], trailing blanks cut. */
function readOffers(RED) {
  const near = (n, cur) => (cur === 'KRW' ? n : Math.round(toWon(n, cur) / 1000) * 1000); // worked out by the day's rate, so no finer than the list prices are
  const m = new Map(); const ok = RED.at.map(isFresh);
  for (const [id, [was, now, z, c, a, u, part, end]] of Object.entries(RED.rows)) {
    const p = PROD.get(id); if (!p || p.end || !ok[a || 0] || (end && daysAgo(end) > 0)) continue;
    const cur = RED.cur[c || 0];
    m.set(id, { was, now, cur, off: Math.floor((1 - now / was) * 100 + 0.2), won: near(now, cur), wasWon: near(was, cur), z: z ? z.split('|') : null, at: RED.at[a || 0], u: u || '', part: !!part, end: end || '' });
  }
  return m;
}

/** Changes of an item's list price, latest first. */
export const stepsOf = (id) => byItem.get(id) || [];
export const percent = (from, to) => { const d = ((to - from) / from) * 100; return `${d < 0 ? '−' : '+'}${Math.abs(d).toFixed(Math.abs(d) < 10 ? 1 : 0)}%`; };
/** "₩17,900,000에서 5.0% 오름". */
export const changeText = (x, money) => `${money(x.from, x.cur)}에서 ${percent(x.from, x.to).slice(1)} ${x.to > x.from ? '오름' : '내림'}`;
/** Latest change of every model since that day ("2025.10"), latest first; a model has one row for each change. */
export const changesSince = (day) => changes.filter((x) => x.from && num(x.at) >= num(day));

/** Won for an amount in another currency, at the reference rate of the day in rates.at. */
export const toWon = (n, cur) => (cur === 'KRW' ? n : (n / M.rates.eur[cur]) * M.rates.eur.KRW);
export const LANDS = [['KR', '한국', 'KRW'], ['US', '미국', 'USD'], ['FR', '프랑스', 'EUR'], ['JP', '일본', 'JPY']];
/** The same product number in several countries: { at, rows: [{ k, name, n, cur, won, url, rel }] }, Korea first, or null. */
export function worldOf(id) {
  const w = M.world[id];
  if (!w) return null;
  const kr = w[1][0];
  const rows = LANDS.map(([k, name, cur], i) => (w[i + 1] ? { k, name, cur, n: w[i + 1][0], won: toWon(w[i + 1][0], cur), url: `https://${w[i + 1][1]}`, rel: toWon(w[i + 1][0], cur) / kr } : null)).filter(Boolean);
  return { at: w[0], rows: [rows[0], ...rows.slice(1).sort((a, b) => a.won - b.won)] };
}
const middle = (l) => { const s = l.slice().sort((a, b) => a - b); const h = s.length >> 1; return s.length % 2 ? s[h] : (s[h - 1] + s[h]) / 2; };
/** Per house: the middle of its items' prices abroad against Korea, from three items on: [{ b, items, mid: { US, FR, JP } }]. */
export function worldByBrand() {
  const by = new Map();
  for (const id of Object.keys(M.world)) { const p = PROD.get(id); if (p) { if (!by.has(p.b)) by.set(p.b, []); by.get(p.b).push(p); } }
  return [...by].filter(([, l]) => l.length > 2).map(([b, items]) => {
    const all = items.map((p) => worldOf(p.id)); const mid = {};
    for (const [k] of LANDS.slice(1)) { const v = all.flatMap((w) => w.rows.filter((r) => r.k === k).map((r) => r.rel)); if (v.length > 2) mid[k] = middle(v); }
    return { b: BRAND.get(b), items, mid };
  }).filter((x) => Object.keys(x.mid).length).sort((x, y) => Math.min(...Object.values(x.mid)) - Math.min(...Object.values(y.mid)));
}
