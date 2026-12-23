// Items like a given one (product page, compare screen).
import { PRODUCTS, hasPhoto, onGrow } from './data.js';
import { bandOf } from './engine.js';

const shared = (a, b) => { let n = 0; for (const x of a) if (b.includes(x)) n += 1; return n; };
/** The n best of a list in one pass, without sorting tens of thousands of items. score(q): higher is better, null: left out. */
function best(list, score, n) {
  const top = []; // best first
  for (const q of list) {
    const s = score(q);
    if (s === null || (top.length === n && s <= top[n - 1].s)) continue;
    let i = top.length; while (i && top[i - 1].s < s) i -= 1;
    top.splice(i, 0, { q, s }); if (top.length > n) top.pop();
  }
  return top.map((x) => x.q);
}
let types = null; onGrow(() => { types = null; });
/** All items of a type; of a rare type, all items of its category. */
const near = (p, min) => {
  if (!types) { types = new Map(); for (const q of PRODUCTS) for (const k of [q.s, `c:${q.c}`]) { const l = types.get(k); if (l) l.push(q); else types.set(k, [q]); } }
  const l = types.get(p.s); return l.length >= min ? l : types.get(`c:${p.c}`);
};

/** Same kind of thing, other brands: as many shared uses, moods and ages as possible; two of one brand at most. */
export function similar(p, n = 10) {
  const band = bandOf(p)?.id;
  const seen = {};
  return best(near(p, 60), (q) => (q.id === p.id || q.end || q.b === p.b ? null
    : (q.s === p.s ? 3 : 0) + shared(q.o, p.o) * 2 + shared(q.m, p.m) * 2 + shared(q.a, p.a) * 0.5 + (p.lv && q.lv === p.lv ? 1 : 0) + (shared(q.g, p.g) ? 1 : 0)
      + (shared(q.mt, p.mt) ? 1 : 0) + (band && bandOf(q)?.id === band ? 2 : 0) + (hasPhoto(q) ? 1.5 : 0) + q.es / 1000), n * 5).filter((q) => { seen[q.b] = (seen[q.b] || 0) + 1; return seen[q.b] <= 2; }).slice(0, n);
}
/**
 * The same type for clearly less money: at most 60% of this item's price, best shared mood first.
 * Only offered when this item has a price at all.
 */
export function cheaper(p, n = 8) {
  if (p.np) return [];
  const max = p.p * 0.6;
  return best(near(p, 0), (q) => {
    if (q.id === p.id || q.np || q.end || q.p > max) return null;
    const s = (shared(q.g, p.g) ? 1 : 0) + shared(q.m, p.m) * 2 + shared(q.o, p.o) + (q.z && q.z === p.z ? 1 : 0) + (hasPhoto(q) ? 1.5 : 0) + q.es / 50;
    return s > 2 ? s : null;
  }, n);
}
