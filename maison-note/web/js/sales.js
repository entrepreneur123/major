// Sales of a house: how many of its items are reduced now (reduced.js, read by prices.js), whether it holds season sales at
// all, and the next one the shops themselves have announced. Nothing old and nothing guessed: an announced day leaves the
// app two weeks after it, a sale price seven days after we read it.
import { BRAND, PROD, offers, itemsOf, offerOf } from './engine.js';
import { market, source, daysAgo } from './prices.js';
import { esc, openSheet } from './ui.js';

const dots = (s) => s.replace(/-/g, '.');
const LATE = 14; const AHEAD = 45; // days an announced sale is shown after and before it starts
/** Items on sale now, of one house or of all. */
export const reduced = (b) => (b ? itemsOf(b).filter(offerOf) : [...offers().keys()].map((id) => PROD.get(id)));
/** The day we read the sale prices, latest first. */
export const readOn = () => [...new Set([...offers().values()].map((o) => o.at))].sort().pop() || '';
/** Announced season sales of a house that began in the last two weeks or begin soon: [{ at, where, off, src }]. */
export const comingOf = (b) => market().sales.filter((e) => e.b.includes(b) && e.at.length > 7 && daysAgo(e.at) <= LATE && daysAgo(e.at) >= -AHEAD);
export const noSale = (b) => market().rest.none.b.includes(b);

/** In a few words: "세일 중 37개", "1.2부터 시즌오프", "공식 시즌오프 없음"; empty when there is nothing to say. */
export function saleWord(b) {
  const n = reduced(b).length; if (n) return `세일 중 ${n.toLocaleString('ko-KR')}개`;
  const e = comingOf(b)[0]; if (e) return `${Number(e.at.slice(5, 7))}.${Number(e.at.slice(8))}부터 시즌오프`;
  return noSale(b) ? '공식 시즌오프 없음' : '';
}
const said = (i) => { const s = source(i); return `<a class="link" href="${esc(s.url)}" data-ext>${esc(s.pub)} ${dots(s.date)}</a>`; };
/** What was announced or reported about a house, with its source. */
export function runsHTML(id) {
  const l = comingOf(id); const { none } = market().rest;
  return `${l.map((e) => `<p class="rp"><b>${dots(e.at)}부터 ${esc(e.off || '시즌오프')}</b> ${esc(e.where)}</p><p class="cnote">${said(e.src)}</p>`).join('')}${!l.length && noSale(id) ? `<p class="rp">${esc(none.say)}</p><p class="cnote">${said(none.src)}</p>` : ''}`;
}
export const openSales = (id) => openSheet({ title: `${BRAND.get(id).k} 세일`, body: `<div class="sales-s">${runsHTML(id)}</div>` });

/** How the sale prices were read: the sheet behind "세일 안내". */
export const saleNotes = () => ['브랜드 공식 온라인몰에서 정가와 할인가가 함께 적힌 상품만 실어요.', '여러 브랜드를 파는 쇼핑몰의 세일은 넣지 않아요.', '확인하고 7일이 지나면 자동으로 사라져요.', '종료일은 판매처가 날짜를 분명히 밝힌 상품에만 적어요.', '세일은 예고 없이 끝날 수 있고, 재고와 사이즈도 바뀌어요.', '해외 공식몰은 한국으로 보내는지, 세금이 더 붙는지 살 때 확인해 주세요.'];
