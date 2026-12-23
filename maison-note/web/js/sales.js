// When sales start, as the press and the department stores reported it, and which shops had a sale when we last looked.
// Nothing here is a forecast: a year without a report is a gap, not a "no".
import { BRAND, levelOf } from './engine.js';
import { TAX } from './data.js';
import { market, source } from './prices.js';
import { esc, openSheet } from './ui.js';

const FRESH = 7; // days a shop's sale stays on the screen after we saw it
const day = (s) => Date.UTC(...s.split('-').map((x, i) => (i === 1 ? x - 1 : Number(x))));
const now = () => { const d = new Date(); return Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()); };
const exact = (e) => e.at.length > 7;
const dots = (s) => s.replace(/-/g, '.');
export const monthOf = (e) => Number(e.at.slice(5, 7));
const WHEN = { 초: '초', 중순: '중순', 말: '말', 중: '' };
/** "2026.06.26–07.12", "2024년 5월 말부터", "2025년 11월" */
export function whenText(e) {
  if (!exact(e)) return `${e.at.slice(0, 4)}년 ${monthOf(e)}월${WHEN[e.w] ? ` ${WHEN[e.w]}` : ''}`;
  return e.to ? `${dots(e.at)}–${dots(e.to.slice(0, 4) === e.at.slice(0, 4) ? e.to.slice(5) : e.to)}` : `${dots(e.at)}부터`;
}

/** Reported sales of a house, latest first: [{ at, to, w, where, se, off, say, src }]. */
export const runsOf = (b) => market().sales.filter((e) => b in e.b).map((e) => ({ ...e, off: e.b[b] || e.off || '' })).sort((x, y) => y.at.localeCompare(x.at));
const restOf = (b) => Object.values(market().rest).find((r) => r.b.includes(b)) || null;
export const noSale = (b) => market().rest.none.b.includes(b);
const span = (l) => l.map((m) => `${m}월`).join('·');
/** In a few words: "시즌오프 6월·11월", "공식 시즌오프 없음"; empty when nothing was reported. */
export function saleWord(b) {
  if (noSale(b)) return '공식 시즌오프 없음';
  const m = [...new Set(runsOf(b).map(monthOf))].sort((x, y) => x - y);
  return m.length ? `시즌오프 ${span(m)}` : restOf(b) ? '시즌오프 있음' : '';
}
/** Houses with a reported sale, dear ones first: [{ b, marks: [{ m: month, last }] }]. */
export function calendar() {
  const rank = new Map(TAX.tier.map((t, i) => [t.id, i])); const by = new Map();
  for (const e of market().sales) for (const b of Object.keys(e.b)) { if (!by.has(b)) by.set(b, new Map()); const m = monthOf(e); const y = e.at.slice(0, 4); if ((by.get(b).get(m) || '') < y) by.get(b).set(m, y); }
  return [...by].map(([b, m]) => { const last = [...m.values()].sort().pop(); return { b: BRAND.get(b), marks: [...m].map(([mo, y]) => ({ m: mo, last: y === last })) }; })
    .sort((x, y) => (rank.get(levelOf(x.b)) ?? 9) - (rank.get(levelOf(y.b)) ?? 9) || x.b.k.localeCompare(y.b.k, 'ko'));
}
/** Sales with a known day that start within 45 days or started no more than 14 days ago (or still run), by day. */
export const soon = () => market().sales.filter((e) => exact(e) && day(e.at) <= now() + 45 * 864e5 && (e.to ? day(e.to) >= now() : day(e.at) >= now() - 14 * 864e5)).sort((x, y) => x.at.localeCompare(y.at));
/** Shops whose own sale page we saw within the last week. Older sightings are not shown at all. */
export const openShops = () => market().shops.filter((x) => { const d = (now() - day(x.at)) / 864e5; return d >= -1 && d <= FRESH; });
/** The three department stores' regular sales on one year's axis: [{ t, runs: [{ names, from, to }], from, to }]; stores with the same days share a run. */
export function storeSales() {
  const by = new Map(); const name = { lt: '롯데', ss: '신세계', hd: '현대' }; const order = Object.values(name);
  for (const [t, s, from, to] of market().mall) { if (!by.has(t)) by.set(t, []); by.get(t).push([name[s], from, to]); }
  const runs = (rows) => { const m = new Map(); for (const [n, from, to] of rows.sort((x, y) => order.indexOf(x[0]) - order.indexOf(y[0]))) { const k = from + to; if (!m.has(k)) m.set(k, { names: [], from, to }); m.get(k).names.push(n); } return [...m.values()]; };
  return [...by].map(([t, rows]) => ({ t, runs: runs(rows), from: rows.map((r) => r[1]).sort()[0], to: rows.map((r) => r[2]).sort().pop() }));
}
export const yearAt = (s) => { const y = Number(s.slice(0, 4)); return ((day(s) - Date.UTC(y, 0, 1)) / (Date.UTC(y + 1, 0, 1) - Date.UTC(y, 0, 1))) * 100; };
export const monthDay = (s) => `${Number(s.slice(5, 7))}.${Number(s.slice(8, 10))}`;
export const saleSources = () => [...new Set([...market().sales.map((e) => e.src), ...Object.values(market().rest).map((r) => r.src), ...market().mall.map((m) => m[4])])].map(source);

/** All reports about one house, each with its place, reduction and source. */
export function runsHTML(id) {
  const rest = restOf(id); const said = (r) => { const s = source(r.src); return `<a class="link" href="${esc(s.url)}" data-ext>${esc(s.pub)}</a>`; };
  const list = runsOf(id);
  return `${rest ? `<p class="rp">${esc(rest.say)} ${said(rest)}</p>` : ''}${list.length ? `<div class="hs">${list.map((e) => { const s = source(e.src); return `<a href="${esc(s.url)}" data-ext><span class="d">${esc(whenText(e))}<i>${esc(s.pub)}</i></span><span class="a"><b>${esc(e.off || '할인율 보도 없음')}</b><i>${esc(e.where)}</i></span></a>${e.say ? `<p class="cnote">${esc(e.say)}</p>` : ''}`; }).join('')}</div>` : ''}
  ${list.length ? '<p class="cnote">보도에 나온 날짜예요. 해마다, 매장마다 다르고 빠지는 상품도 있어요.</p>' : ''}`;
}
export function openSales(id) {
  openSheet({ title: `${BRAND.get(id).k} 세일`, body: `<div class="sales-s">${runsHTML(id)}${window.location.hash.split('?')[0] === `#/b/${id}` ? '' : `<p class="rp"><a class="link" href="#/b/${id}">브랜드 보기</a></p>`}</div>` });
}
