// Items like a given one (product page, compare screen).
import { PRODUCTS, hasPhoto } from './data.js';
import { bandOf } from './engine.js';

/** Same category, other brands: as many shared uses, moods and ages as possible. */
export function similar(p, n = 10) {
  const band = bandOf(p)?.id;
  const score = (q) => (q.s === p.s ? 3 : 0) + q.o.filter((x) => p.o.includes(x)).length * 2
    + q.m.filter((x) => p.m.includes(x)).length * 2 + q.a.filter((x) => p.a.includes(x)).length * 0.5 + (p.lv && q.lv === p.lv ? 1 : 0) + (p.g.some((x) => q.g.includes(x)) ? 1 : 0)
    + (p.mt.some((x) => q.mt.includes(x)) ? 1 : 0)
    + (band && bandOf(q)?.id === band ? 2 : 0) + (hasPhoto(q) ? 1.5 : 0);
  return PRODUCTS.filter((q) => q.id !== p.id && !q.end && q.c === p.c && q.b !== p.b)
    .map((q) => ({ q, s: score(q) })).sort((x, y) => y.s - x.s || y.q.es - x.q.es).slice(0, n).map((x) => x.q);
}
/**
 * The same type for clearly less money: at most 60% of this item's price, best shared mood first.
 * Only offered when this item has a price at all.
 */
export function cheaper(p, n = 8) {
  if (p.np) return [];
  const score = (q) => (p.g.some((x) => q.g.includes(x)) ? 1 : 0) + q.m.filter((x) => p.m.includes(x)).length * 2 + q.o.filter((x) => p.o.includes(x)).length + (q.z && q.z === p.z ? 1 : 0) + (hasPhoto(q) ? 1.5 : 0) + q.es / 50;
  return PRODUCTS.filter((q) => q.s === p.s && q.id !== p.id && !q.np && !q.end && q.p <= p.p * 0.6)
    .map((q) => ({ q, s: score(q) })).filter((x) => x.s > 2).sort((x, y) => y.s - x.s).slice(0, n).map((x) => x.q);
}
