// When each house changed its list prices in Korea, as the press reported it: the months on one line, the days with what
// changed and by how much, how long it was between two reports. Nothing here says when the next change comes.
import { BRAND, levelOf } from './engine.js';
import { TAX } from './data.js';
import { market, source } from './prices.js';
import { esc, openSheet } from './ui.js';

const FROM = 2024; // earlier reports are too few to say how often
const num = (at) => Number(at.replace(/\./g, '').padEnd(8, '0'));
const today = () => { const d = new Date(); return d.getFullYear() * 1e4 + (d.getMonth() + 1) * 100 + d.getDate(); };
const months = (at) => { const [y, m] = at.split('.').map(Number); return y * 12 + m; };
let BY = null;
const all = () => {
  if (BY) return BY;
  BY = new Map();
  for (const [b, at, what, dir, lo, hi, plan, src, kinds] of market().moves) {
    if (!BRAND.has(b) || Number(at.slice(0, 4)) < FROM) continue;
    if (!BY.has(b)) BY.set(b, []);
    BY.get(b).push({ at, what, dir, lo, hi, plan: Boolean(plan), src, kinds: kinds ? kinds.split(' ') : null });
  }
  for (const l of BY.values()) l.sort((x, y) => num(y.at) - num(x.at));
  return BY;
};
/**
 * Reported changes of a house, latest first: [{ at, what, dir, lo, hi, plan, src }]. cat: only those that touch this
 * category; a report that names no kind of goods counts for all. plan: announced, and no report that it was done.
 */
export const movesOf = (b, cat = '') => (all().get(b) || []).filter((x) => !cat || !x.kinds || x.kinds.includes(cat));
const done = (b, cat) => movesOf(b, cat).filter((x) => !x.plan);
/** Different days with a change in a year; two kinds of goods on one day are one change. */
const times = (b, y, cat) => new Set(done(b, cat).filter((x) => !y || Number(x.at.slice(0, 4)) === y).map((x) => x.at)).size;
/** Different months with a change, latest first. A report that gives only the year is left out. */
const monthsOf = (b, cat) => [...new Set(done(b, cat).filter((x) => x.at.length > 4).map((x) => months(x.at)))];

/** "올해 4번", "작년 1번"; empty when nothing was reported in these two years. */
export function timesText(b) {
  const y = new Date().getFullYear(); const [now, before] = [times(b, y), times(b, y - 1)];
  return now ? `올해 ${now}번` : before ? `작년 ${before}번` : '';
}
/** Beside the title of a closed row: "마지막 2026.07". */
export const lastText = (b, cat) => { const x = done(b, cat).find((y) => y.at.length > 4); return x ? `마지막 ${x.at.slice(0, 7)}` : ''; };
/** How often, in one sentence, from the reports since FROM. */
function often(b, cat) {
  const n = times(b, 0, cat); if (!n) return '';
  const l = monthsOf(b, cat); const g = l.slice(1).map((m, i) => l[i] - m); const [lo, hi] = [Math.min(...g), Math.max(...g)];
  return `${FROM}년부터 ${n}번 보도됐${g.length ? `고, ${lo === hi ? lo : `${lo}–${hi}`}개월 만에 다시 바뀌었어요.` : '어요.'}`;
}
export const pctText = (x) => { const w = x.dir < 0 ? '내림' : x.dir > 0 ? '오름' : ''; return x.hi ? `${x.lo ? (x.lo === x.hi ? '' : `${x.lo}–`) : '최대 '}${x.hi}% ${w}` : w; };

/** Houses with a change since FROM, dear ones first: [{ b, marks: [{ m, last }] }]. last: in the latest year of the house. */
export function moveCalendar() {
  const rank = new Map(TAX.tier.map((t, i) => [t.id, i]));
  return [...all().keys()].map((id) => {
    const by = new Map(); for (const m of monthsOf(id)) { const y = Math.floor((m - 1) / 12); const mo = m - y * 12; if ((by.get(mo) || 0) < y) by.set(mo, y); }
    const top = Math.max(0, ...by.values());
    return { b: BRAND.get(id), marks: [...by].map(([m, y]) => ({ m, last: y === top })) };
  }).filter((x) => x.marks.length).sort((x, y) => (rank.get(levelOf(x.b)) ?? 9) - (rank.get(levelOf(y.b)) ?? 9) || y.marks.length - x.marks.length || x.b.k.localeCompare(y.b.k, 'ko'));
}
/** The house with the most changes this year, or else last year: { b, y, n }. */
export function busiest() {
  const y = new Date().getFullYear();
  for (const k of [y, y - 1]) { const l = [...all().keys()].map((id) => ({ b: BRAND.get(id), y: k, n: times(id, k) })).filter((x) => x.n > 1).sort((a, c) => c.n - a.n); if (l.length) return l[0]; }
  return null;
}
export const moveSources = () => [...new Set(market().moves.map((m) => m[7]))].map(source).sort((x, y) => String(y.date).localeCompare(String(x.date)));

const SHORT = 6; // rows on an item's page
/** All reports about one house, or, with cat, the latest about one kind of goods. */
export function movesHTML(b, cat = '') {
  const l = movesOf(b, cat); const top = cat ? l.slice(0, SHORT) : l; const up = l.filter((x) => x.plan && num(x.at) > today()).pop(); const how = often(b, cat);
  return `${up ? `<p class="rp">${esc(up.at)}에 바뀐다고 예고됐어요.</p>` : ''}${how ? `<p class="rp">${how}</p>` : ''}
  <div class="hs">${top.map((x) => { const s = source(x.src); return `<a href="${esc(s.url)}" data-ext><span class="d"><b>${esc(x.at)}</b><i>${esc(s.pub)}</i></span><span class="a"><b>${esc(pctText(x))}</b><i>${esc(x.what || '일부 제품')}${x.plan ? ' · 예고' : ''}</i></span></a>`; }).join('')}</div>
  ${top.length < l.length || movesOf(b).length > l.length ? '<p class="rp"><button class="link" data-moves>이 브랜드의 변동 모두 보기</button></p>' : ''}
  <p class="cnote"><span>언론이 보도한 한국 정가 변동이에요.</span> <span>폭은 기사에 나온 평균이나 일부 제품의 수치예요.</span> ${top.some((x) => x.plan && num(x.at) <= today()) ? '<span>예고는 미리 보도됐지만 실제로 바뀌었다는 기사를 찾지 못한 날이에요.</span> ' : ''}<span>보도되지 않은 변동이 있으면 간격은 더 짧을 수 있어요.</span> <span>다음에 언제 바뀔지는 예상해서 적지 않아요.</span></p>`;
}
export function openMoves(b) {
  openSheet({ title: `${BRAND.get(b).k} 정가 변동`, body: `<div class="sales-s">${movesHTML(b)}${window.location.hash.split('?')[0] === `#/b/${b}` ? '' : `<p class="rp"><a class="link" href="#/b/${b}">브랜드 보기</a></p>`}</div>` });
}
