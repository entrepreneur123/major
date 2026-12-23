// What a heart remembers: the list price on the day it was given, so that the app can say when that price has changed.
import { PROD } from './engine.js';
import { wishIds, wishedAt, notePrices } from './store.js';
import { pad2 } from './ui.js';

const today = () => { const d = new Date(); return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`; };
/** The checked list price of an item as we show it now ({ n: amount, c: currency, d: today }), or null. */
export const priceNow = (p) => (p && p.pAt && !p.np && !p.end ? { n: p.fp ? p.fp[0] : p.p, c: p.fp ? p.fp[1] : 'KRW', d: today() } : null);
/** { from, to, c, d, seen } when the list price is not what it was at the time of the heart; else null. */
export function moved(p) {
  const at = wishedAt(p.id); const now = at && priceNow(p);
  return now && now.c === at.c && now.n !== at.n ? { from: at.n, to: now.n, c: at.c, d: at.d, seen: at.k === now.n } : null;
}
/** Items with a heart whose changed price the reader has not seen yet. */
export const priceNews = () => wishIds().map((id) => PROD.get(id)).filter((p) => p && moved(p) && !moved(p).seen);
/** Hearts that have no price yet get the one of today, so that a later change can be told. */
export const startPrices = () => notePrices(wishIds().filter((id) => !wishedAt(id)).map((id) => [id, priceNow(PROD.get(id))]));
