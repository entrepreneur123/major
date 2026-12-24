// The closed rows about the price on an item's page: how it changed, what it costs in other countries, what it comes to
// with taxes when it is brought in, and when the house has had sales. A row appears only when we know something.
import { fold, money, nearly } from './comp.js';
import { market, stepsOf, percent, changeText, worldOf, toWon } from './prices.js';
import { kindOf, landed, FREE } from './duty.js';
import { runsHTML, comingOf, noSale } from './sales.js';
import { offerOf } from './engine.js';
import { movesOf, movesHTML, lastText } from './moves.js';
import { priceShort } from './grade.js';
import { esc, won } from './ui.js';

const time = (at) => { const [y, m = 1, d = 1] = at.split('.').map(Number); return Date.UTC(y, m - 1, d); };
/** The way of a list price as one stepped line; every number stands in the rows below it. */
function line(steps) {
  const l = steps.slice().reverse().filter((x) => x.at.length > 4); const cur = l[0]?.cur;
  const pts = [...(l[0]?.from ? [[time(l[0].at), l[0].from]] : []), ...l.map((x) => [time(x.at), x.to])];
  if (pts.length < 4) return '';
  const [t0, t1] = [pts[0][0], pts[pts.length - 1][0]]; const v = pts.map((p) => p[1]); const [lo, hi] = [Math.min(...v), Math.max(...v)];
  if (t1 === t0 || hi === lo) return '';
  const x = (t) => (((t - t0) / (t1 - t0)) * 100).toFixed(2); const y = (n) => (100 - ((n - lo) / (hi - lo)) * 100).toFixed(2);
  const path = pts.map(([t, n], i) => (i ? `H${x(t)}V${y(n)}` : `M${x(t)} ${y(n)}`)).join('');
  const end = (p) => `<span>${l[p].at.slice(0, 7)}<b>${esc(money(p ? l[p].to : pts[0][1], cur))}</b></span>`;
  return `<div class="pline" aria-hidden="true"><div><svg viewBox="0 0 100 100" preserveAspectRatio="none"><path d="${path}"/></svg><i style="top:${y(v[v.length - 1])}%"></i></div><p>${end(0)}${end(l.length - 1)}</p></div>`;
}
/** The list price we show, as the last line, when it is not the one the press reported last. */
function current(p, last) {
  const at = /^\d{4}(\.\d\d){1,2}/.exec(p.pAt || '')?.[0];
  return last && at && !p.np && !p.fp && !p.end && p.p !== last.to && time(at) > time(last.at) ? [{ at, from: 0, to: p.p, cur: 'KRW' }] : [];
}
function history(p) {
  const known = stepsOf(p.id); const l = [...current(p, known[0]), ...known];
  if (l.length < 2 && !l[0]?.from) return '';
  const row = (x) => { const s = `<span class="d">${esc(x.at)}<i>${x.src ? esc(x.src.pub) : '지금 정가'}</i></span><span class="a"><b>${esc(money(x.to, x.cur))}</b>${x.from ? `<i>${esc(changeText(x, money))}</i>` : ''}</span>`; return x.src ? `<a href="${esc(x.src.url)}" data-ext>${s}</a>` : `<div>${s}</div>`; };
  const top = l.find((x) => x.from);
  return fold('정가 기록', `${line(l)}<div class="hs">${l.map(row).join('')}</div><p class="cnote">언론이 보도한 한국 정가예요. 보도되지 않은 변동은 빠져 있을 수 있어요.</p>`, top ? `${top.at.slice(0, 7)} ${percent(top.from, top.to)}` : '');
}

const LESS = (rel) => { const n = Math.round((rel - 1) * 100); return n ? `${n < 0 ? '−' : '+'}${Math.abs(n)}%` : '같음'; };
function abroadRows(p, w) {
  const low = w.rows[1];
  return fold('나라별 정가', `<div class="hs">${w.rows.map((r) => `<a href="${esc(r.url)}" data-ext><span class="d"><b>${r.name}</b><i>${r.cur === 'KRW' ? '' : esc(money(r.n, r.cur))}</i></span><span class="a"><b>${r.cur === 'KRW' ? won(r.n) : nearly(r.won)}</b>${r.cur === 'KRW' ? '' : `<i>${LESS(r.rel)}</i>`}</span></a>`).join('')}</div>
    <p class="cnote"><span>${esc(w.at)}에 각 나라 공식 홈페이지에서 확인했어요.</span> <span>환율은 ${esc(market().rates.at.replace(/-/g, '.'))} 유럽중앙은행 기준이에요.</span> <span>프랑스와 일본 값에는 현지 부가세가 들어 있고, 미국 값에는 판매세가 빠져 있어요.</span></p>`, `${low.name} ${LESS(low.rel)}`);
}

const row = (k, v, cls = '') => `<div${cls ? ` class="${cls}"` : ''}><dt>${k}</dt><dd>${v}</dd></div>`;
/** The sum, line by line. r: from landed(). */
export const taxTable = (kind, r, { price, ship = 0 }, cls = '') => `<dl class="txo ${cls}">${row('상품 가격', won(price))}${ship ? row('배송비', won(ship)) : ''}
  ${r.free ? row('세금', '면세') : `${row(`관세 ${kind.duty * 100}%`, won(r.duty))}${r.special ? `${row('개별소비세', won(r.special))}${row('교육세', won(r.edu))}` : ''}${row('부가세 10%', won(r.vat))}`}
  ${row('모두 더하면', nearly(r.total), 'sum')}</dl>`;
export const taxNote = (kind, r) => (r.free ? `<span>직접 쓸 물건은 ${FREE.other}달러까지, 미국에서 보낸 것은 ${FREE.USD}달러까지 세금이 없어요.</span> <span>넘으면 전체 금액에 매겨요.</span>` : r.special ? `<span>개별소비세는 ${priceShort(kind.over)}원을 넘는 부분에만 붙어요.</span>` : '');
/** From the cheapest country we know, or from where our only price is. */
function brought(p, w) {
  const kind = kindOf(p); const o = offerOf(p); const less = o && o.cur !== 'KRW' ? { n: o.now, cur: o.cur, won: o.won } : null; // what one pays there today
  const low = less || (w ? w.rows[1] : p.fp ? { n: p.fp[0], cur: p.fp[1], won: p.p } : null);
  if (!kind || !low || p.np || p.end) return '';
  const price = Math.round(low.won / 10) * 10; const r = landed(kind, { price, dollars: low.won / toWon(1, 'USD'), fromUS: low.cur === 'USD' });
  const gap = w ? r.total - w.rows[0].n : 0; const round = Math.abs(gap) < 1e5 ? 1e3 : 1e4; const far = Math.abs(gap) >= w?.rows[0].n * 0.01;
  return fold(`${less ? '해외 세일가' : `${w ? low.name : '해외'} 정가`}에 세금을 더하면`, `${w ? `<p class="rp">${far ? `한국 정가보다 ${nearly(Math.round(Math.abs(gap) / round) * round)} ${gap > 0 ? '비싸요' : '낮아요'}.` : '한국 정가와 거의 같아요.'}</p>` : ''}${taxTable(kind, r, { price })}
    <p class="cnote"><span>배송비, 여행자 면세 800달러, 현지 부가세 환급은 넣지 않은 어림값이에요.</span> ${taxNote(kind, r)} <a class="link" href="#/price?v=tax&k=${kind.id}&cur=${market().rates.eur[low.cur] ? `${low.cur}&n=${low.n}` : 'USD'}">직접 계산하기</a> <a class="link" href="#/info/tax">계산 방법</a></p>`, nearly(r.total));
}

/** Things with a season; watches, jewellery and perfume are not what season sales are about. */
const SEASONAL = new Set(['clothing', 'shoes', 'bag', 'acc']);
const sales = (p) => { const s = !SEASONAL.has(p.c) || p.end || offerOf(p) ? null : comingOf(p.b)[0]; return s ? fold('시즌오프', runsHTML(p.b), s.off) : SEASONAL.has(p.c) && !p.end && noSale(p.b) ? fold('세일', runsHTML(p.b), '공식 시즌오프 없음') : ''; };

const changed = (p) => (p.end || !movesOf(p.b, p.c).length ? '' : fold('이 브랜드의 정가가 바뀐 날', movesHTML(p.b, p.c), lastText(p.b, p.c)));

export function priceFolds(p) {
  const w = p.end ? null : worldOf(p.id);
  const rows = `${history(p)}${changed(p)}${w ? abroadRows(p, w) : ''}${brought(p, w)}${sales(p)}`;
  return rows ? `<section class="pbox"><h2>가격 정보</h2><div class="folds">${rows}</div></section>` : '';
}
