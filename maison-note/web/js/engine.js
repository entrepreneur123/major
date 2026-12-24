// Catalogue engine: filtering, facet counts, sorting, search and the weekly index.
// Pure functions over data.js; anything device-specific (wish list etc.) is passed in.
import { BRANDS, PRODUCTS, TAX, THEMES, SORTS, hasPhoto, onGrow, detailsReady } from './data.js';
import { SUMMARY } from './summary.js';
import { TREND } from './editorial.js';
import { fitsOf } from './bagsize.js';

export const BRAND = new Map(BRANDS.map((b) => [b.id, b]));
export const PROD = new Map(PRODUCTS.map((p) => [p.id, p]));
onGrow((late) => { for (const p of late) PROD.set(p.id, p); });
export const CAT = new Map(TAX.cat.map((c) => [c.id, c]));
export const SUB = new Map(TAX.cat.flatMap((c) => c.subs.map((s) => [s.id, { ...s, cat: c.id }])));
export const BY_ID = {};
for (const [k, list] of Object.entries(TAX)) BY_ID[k] = new Map(list.map((o) => [o.id, o]));
export const opt = (dim, id) => BY_ID[dim]?.get(id);
export const label = (dim, id) => BY_ID[dim]?.get(id)?.label ?? '';

// founding year -> era bucket (labels/hints in TAX.era)
export const eraOf = (b) => (!b.y ? null : b.y >= 2000 ? 'new' : b.y >= 1980 ? 'modern' : 'heritage'); // null: founding year not confirmed
const inRange = (list, n) => list.find((r) => n >= r.min && (r.max == null || n <= r.max))?.id ?? null;
/** Price band of an item. null when no list price was found (np). */
export const bandOf = (p) => (p.np ? null : BY_ID.price.get(inRange(TAX.price, p.p)));
export const decadeOf = (p) => (p.y ? inRange(TAX.decade, p.y) : null);

// ------------------------------------------------------------------ availability
/** Can it be bought now? 'end' (no longer made or sold), 'out' (sold out on the official site), 'on' (listed there with a price) or 'unk'. */
export const availOf = (p) => (p.end ? 'end' : offerOf(p) ? 'on' : p.av ? 'out' : p.on ? 'on' : 'unk'); // on sale: it was in stock when we read the price
/** Watches, pens and scents are "discontinued"; a bag or a dress of a past collection is simply no longer sold. */
export const endWord = (p) => (['watch', 'beauty', 'acc'].includes(p.c) && !p.lim ? '단종' : '판매 종료');
/** "2003–2010", "2021" or '' : the years an item was made, as far as a source gives them. */
export const yearsOf = (p) => (p.y && p.end > 1 && p.end !== p.y ? `${p.y}–${p.end}` : p.y ? String(p.y) : p.end > 1 ? `~${p.end}` : '');
/** Past and limited items: the archive. */
export const inArchive = (p) => Boolean(p.end || p.lim);

// ------------------------------------------------------------------ filter dimensions
// `grp` groups the dimensions in the filter sheet; `cat` ones only show for the chosen category.
const brandOpts = [...BRANDS].sort((a, b) => a.n.localeCompare(b.n, 'en')).map((b) => ({ id: b.id, label: b.n, sub: b.k }));
export const DIMS = [
  { k: 'c', label: '카테고리', opts: TAX.cat },
  { k: 's', label: '세부 종류', opts: [...SUB.values()], byCat: true },
  { k: 'z', label: '크기·핏', opts: TAX.detail, byCat: true },
  { k: 'g', label: '성별', opts: TAX.gender },
  { k: 'a', label: '나이대', opts: TAX.age },
  { k: 'm', label: '무드', opts: TAX.mood },
  { k: 'o', label: '상황', opts: TAX.occasion },
  { k: 'pr', label: '가격대', opts: TAX.price },
  { k: 'sl', label: '세일', opts: [{ id: 'on', label: '세일 중' }, { id: '30', label: '30% 이상' }, { id: '50', label: '50% 이상' }, { id: '70', label: '70% 이상' }] },
  { k: 'av', label: '판매 상태', opts: TAX.avail },
  { k: 'br', label: '브랜드', opts: brandOpts },
  { k: 'tr', label: '트렌드', opts: TREND.trends.map((t) => ({ id: t.id, label: t.k })) },
  { k: 'gd', label: '모델 급', opts: TAX.grade },
  { k: 'lv', label: '브랜드 안 위치', opts: TAX.level },
  { k: 'lg', label: '로고', opts: TAX.logo },
  { k: 'cl', label: '컬러', opts: TAX.color },
  { k: 'mt', label: '소재', opts: TAX.material },
  { k: 'pt', label: '패턴', opts: TAX.pattern },
  { k: 'se', label: '시즌', opts: TAX.season },
  { k: 'de', label: '등장 시기', opts: TAX.decade },
  { k: 'ti', label: '브랜드 등급', opts: TAX.tier },
  { k: 'co', label: '브랜드 나라', opts: TAX.country },
  { k: 'er', label: '브랜드 시대', opts: TAX.era },
  { k: 'gr', label: '브랜드 소속', opts: TAX.group },
  { k: 'ph', label: '사진·정가·후기', opts: [{ id: 'photo', label: '사진 있는 상품' }, { id: 'price', label: '정가 확인된 상품' }, { id: 'voice', label: '후기 있는 상품' }] },
].filter((d) => d.opts.length);
export const DIM = new Map(DIMS.map((d) => [d.k, d]));
const VALID = new Map(DIMS.map((d) => [d.k, new Set(d.opts.map((o) => o.id))]));
const SORT_IDS = new Set(SORTS.map((s) => s.id));
export const KEYS = DIMS.map((d) => d.k);
export const optLabel = (k, id) => DIM.get(k)?.opts.find((o) => o.id === id)?.label ?? '';

// ------------------------------------------------------------------ sale prices
// What an item costs in the brand's own shop now when that is less than its list price (reduced.js, read by prices.js):
// id -> { was, now, cur, off: per cent, won, z: sizes left, at: day, u: page }.
let OFFERS = new Map();
export const setOffers = (m) => { OFFERS = m; VALS.clear(); };
export const offerOf = (p) => OFFERS.get(p.id) || null;
export const offers = () => OFFERS;
/** What an item costs today in won: the sale price when there is one, else the list price. */
export const costs = (p) => OFFERS.get(p.id)?.won ?? p.p;
/** The price band an item is filtered under: that of what it costs today. */
export const bandNow = (p) => (OFFERS.has(p.id) ? bandOf({ p: costs(p) }) : bandOf(p));

/** Values of a product in every dimension, computed once: { k: [ids] }. */
const VALS = new Map();
// Tens of thousands of items share a few thousand different lists: each is kept once.
const LISTS = new Map(); const NONE = Object.freeze([]);
const listOf = (a) => { if (!a.length) return NONE; const k = a.join(' '); let l = LISTS.get(k); if (!l) { l = Object.freeze([...a]); LISTS.set(k, l); } return l; };
const one = (x) => (x ? listOf([x]) : NONE);
class Vals {
  #p;
  #tr;
  constructor(p) {
    const b = BRAND.get(p.b); this.#p = p;
    this.c = one(p.c); this.s = one(p.s); this.z = p.c === 'bag' ? listOf([...(p.z ? [p.z] : []), ...fitsOf(p.id)]) : one(p.z); this.g = p.g.includes('U') ? listOf(['W', 'M', 'U']) : p.g; this.a = p.a; this.m = p.m; this.o = p.o;
    const o = OFFERS.get(p.id); this.sl = o ? listOf(['on', ...['30', '50', '70'].filter((x) => o.off >= x)]) : NONE;
    this.pr = one(bandNow(p)?.id); this.br = one(p.b); this.lv = one(p.lv); this.lg = one(p.lg); this.cl = p.cl || NONE; this.mt = p.mt || NONE; this.pt = one(p.pt); this.se = one(p.se);
    this.de = one(decadeOf(p)); this.ti = one(b && levelOf(b)); this.co = one(b?.co); this.er = one(b && eraOf(b)); this.gr = one(b?.gr);
    this.ph = listOf([...(hasPhoto(p) ? ['photo'] : []), ...(p.pAt ? ['price'] : []), ...(p.vo ? ['voice'] : [])]);
    this.av = listOf([availOf(p), ...(p.lim ? ['lim'] : [])]);
    this.gd = one(GRADE.get(p.id)?.id);
  }
  get tr() { this.#tr ||= listOf(trendsOf(this.#p, this)); return this.#tr; }
}
const valsBase = (p) => new Vals(p);
/** Built when first asked for: the home screen needs only a few of them. */
export function valsOf(p) {
  let v = VALS.get(p.id);
  if (!v) { v = valsBase(p); VALS.set(p.id, v); }
  return v;
}

// ------------------------------------------------------------------ model grade
// A plain, checkable rule, not an official rank: where an item's price sits among all listed items
// of its category, every brand together. One pool per category keeps a brand's own models in price
// order (a dearer bag never gets a lower grade). The place within its type is given next to it.
// Items without any list price get no grade.
const GRADES = [['g1', 0.9], ['g2', 0.65], ['g3', 0.3], ['g4', 0]];
const GRADE = new Map();
const gradeAll = () => {
  GRADE.clear();
  const by = (k) => { const m = new Map(); for (const p of PRODUCTS) if (!p.np) { if (!m.has(p[k])) m.set(p[k], []); m.get(p[k]).push(p.p); } for (const [id, a] of m) m.set(id, Float64Array.from(a).sort()); return m; }; // typed: sorted as numbers without a call for every pair
  const types = by('s'); const cats = by('c');
  /** Index of the first price above v (upper) or not below v. */
  const at = (a, v, upper) => { let lo = 0; let hi = a.length; while (lo < hi) { const m = (lo + hi) >> 1; if (upper ? a[m] <= v : a[m] < v) lo = m + 1; else hi = m; } return lo; };
  for (const p of PRODUCTS) {
    if (p.np) continue;
    const pool = cats.get(p.c); const type = types.get(p.s);
    const lo = at(pool, p.p, false); const hi = at(pool, p.p, true);
    const pos = (lo + (hi - lo) / 2) / pool.length; // share of the category priced lower; ties count half
    GRADE.set(p.id, { id: GRADES.find(([, min]) => pos >= min)[0], at: pos, n: pool.length, rank: pool.length - hi + 1, tn: type.length, trank: type.length - at(type, p.p, true) + 1 });
  }
};
gradeAll(); onGrow(() => { VALS.clear(); gradeAll(); });
/** { id: 'g1'..'g4', at: 0..1, n, rank: size of and place in the category, tn, trank: the same within the type } or null. */
export const gradeOf = (p) => GRADE.get(p.id) || null;
// Trend tags: an item belongs to a trend when it fits the trend's filter or is named by its sources.
const TRENDS = TREND.trends.map((t) => ({ id: t.id, named: new Set(t.ids || []), want: Object.entries(t.f || {}) }));
const fits = (p, v, t) => t.named.has(p.id) || (t.want.length && t.want.every(([k, ids]) => ids.some((x) => v[k]?.includes(x))));
const trendsOf = (p, v) => TRENDS.filter((t) => fits(p, v, t)).map((t) => t.id);
/** The items of one trend; quicker than asking every item for all its trends. */
export const inTrend = (id, list = PRODUCTS) => { const t = TRENDS.find((x) => x.id === id); return t ? list.filter((p) => fits(p, valsOf(p), t)) : []; };

/** Empty filter state. Every dimension is a list (OR inside, AND across). */
export const emptyFilter = () => ({ ...Object.fromEntries(KEYS.map((k) => [k, []])), sort: 'editor', q: '' });

/** Parse a query string (from the hash) into a validated filter. Unknown keys and values are dropped. */
export function parseFilter(qs) {
  const f = emptyFilter();
  const sp = new URLSearchParams(qs || '');
  for (const k of KEYS) {
    const raw = sp.get(k);
    if (!raw) continue;
    const ok = VALID.get(k);
    f[k] = [...new Set(raw.split(',').filter((v) => ok.has(v)))];
  }
  const s = sp.get('sort');
  if (s && SORT_IDS.has(s)) f.sort = s;
  f.q = (sp.get('q') || '').slice(0, 40);
  return f;
}

export function serializeFilter(f) {
  const parts = [];
  for (const k of KEYS) if (f[k]?.length) parts.push(`${k}=${f[k].map(encodeURIComponent).join(',')}`);
  if (f.sort && f.sort !== 'editor') parts.push(`sort=${f.sort}`);
  if (f.q) parts.push(`q=${encodeURIComponent(f.q)}`);
  return parts.join('&');
}

/** Build a validated filter from a plain object (theme definitions use either 'x' or ['x']). */
export function filterFrom(obj = {}) {
  const f = emptyFilter();
  for (const k of KEYS) {
    const v = obj[k];
    if (v == null) continue;
    f[k] = (Array.isArray(v) ? v : [v]).filter((x) => VALID.get(k).has(x));
  }
  if (SORT_IDS.has(obj.sort)) f.sort = obj.sort;
  if (typeof obj.q === 'string') f.q = obj.q.slice(0, 40);
  return f;
}
/** Link to the shop screen with the given conditions. */
export const shopLink = (obj) => { const q = serializeFilter(filterFrom(obj)); return `#/shop${q ? `?${q}` : ''}`; };

let toOurs = (q) => q;
export const setQueryMap = (f) => { toOurs = f; lastQ = null; };
/** Search words of a list, in Korean whatever the language of the app; the last text is kept (asked once per item). */
let lastQ = null; let lastWords = [];
const listWords = (q) => { if (q !== lastQ) { lastWords = tokens(toOurs(q)); lastQ = q; } return lastWords; };

const activeKeys = (f) => KEYS.filter((k) => f[k]?.length);
export function matches(p, f, skip) {
  const v = valsOf(p);
  for (const k of KEYS) {
    if (k === skip) continue;
    const want = f[k];
    if (want && want.length && !want.some((x) => v[k].includes(x))) return false;
  }
  return !f.q || textScore(p, listWords(f.q)) > 0;
}

export function filterProducts(f, list = PRODUCTS) {
  const act = activeKeys(f); const c = act.includes('c') && f.c; // the category is asked of the item itself: most items end here
  const toks = f.q ? listWords(f.q) : null;
  return list.filter((p) => {
    if (c && !c.includes(p.c)) return false;
    const v = valsOf(p);
    for (const k of act) if (!f[k].some((x) => v[k].includes(x))) return false;
    return !toks || textScore(p, toks) > 0;
  });
}

/**
 * Faceted counts for every dimension after one pass: option counts of dimension k apply all other
 * active conditions but not k itself. An item that fails exactly one dimension still counts there.
 * A dimension is counted when it is first asked for: a list shows two of the twenty-five.
 * Returns { total, counts: { k: Map(option id -> n) } }.
 */
export function facets(f, list = PRODUCTS) {
  const act = activeKeys(f); const catOnly = act.length === 1 && act[0] === 'c';
  const toks = f.q ? listWords(f.q) : null;
  const hit = []; const near = Object.fromEntries(act.map((k) => [k, []])); const others = new Map();
  for (const p of list) {
    if (toks && !textScore(p, toks)) continue;
    if (catOnly && !f.c.includes(p.c)) { others.set(p.c, (others.get(p.c) || 0) + 1); continue; }
    const v = valsOf(p);
    let miss = null; let n = 0;
    for (const k of act) if (!f[k].some((x) => v[k].includes(x))) { miss = k; n += 1; if (n > 1) break; }
    if (n === 1) near[miss].push(v); else if (!n) hit.push(v);
  }
  const counts = {}; const done = {};
  const count = (k) => {
    const m = new Map(k === 'c' ? others : []);
    for (const l of [hit, near[k] || []]) for (const v of l) for (const x of v[k]) m.set(x, (m.get(x) || 0) + 1);
    return m;
  };
  for (const k of KEYS) Object.defineProperty(counts, k, { enumerable: true, get: () => (done[k] ||= count(k)) });
  return { total: hit.length, counts };
}
/** Counts of one dimension. */
export const facet = (f, k, list = PRODUCTS) => facets(f, list).counts[k];

/** Dimensions shown as tabs on the shop screen are not counted as "filters". */
export const TAB_KEYS = new Set(['g', 'c', 's']);
export const activeChips = (f) => KEYS.filter((k) => !TAB_KEYS.has(k)).flatMap((k) => f[k].map((v) => ({ k, v, label: optLabel(k, v) })));

// ------------------------------------------------------------------ sorting
const collKo = new Intl.Collator('ko');
const collEn = new Intl.Collator('en', { sensitivity: 'base' });
export function sortProducts(list, sort, ctx = {}) {
  const a = list.slice();
  switch (sort) {
    case 'priceAsc': return a.sort((x, y) => (x.np || 0) - (y.np || 0) || costs(x) - costs(y) || y.es - x.es);
    case 'priceDesc': return a.sort((x, y) => (x.np || 0) - (y.np || 0) || costs(y) - costs(x) || y.es - x.es);
    case 'off': return a.sort((x, y) => (offerOf(y)?.off || 0) - (offerOf(x)?.off || 0) || hasPhoto(y) - hasPhoto(x) || costs(x) - costs(y));
    case 'mix': return mixed(a);
    case 'name': return a.sort((x, y) => collEn.compare(BRAND.get(x.b).n, BRAND.get(y.b).n) || collKo.compare(x.k, y.k));
    case 'index': { const sc = scores(weekOf(ctx.now || new Date()), ctx.engage); return a.sort((x, y) => sc.get(y.id) - sc.get(x.id)); }
    case 'year': return a.sort((x, y) => (x.y || 9999) - (y.y || 9999) || y.es - x.es);
    default: return a.map((p) => ({ p, s: editorScore(p) })).sort((x, y) => y.s - x.s || x.p.p - y.p.p).map((x) => x.p);
  }
}
/** The order of the sale screen: every brand in turn, the higher houses first, so that no house with many items fills the top.
 * What one wears and carries comes before lenses and plates, and items without a photo come last. */
const WORN = { bag: 40, shoes: 25, clothing: 20, jewelry: 20, watch: 20, acc: 10 };
function mixed(list) {
  const rank = new Map(TAX.tier.map((t, i) => [t.id, i])); const out = [];
  const worth = (p) => { const o = offerOf(p); return (o?.cur === 'KRW' ? 100 : 0) + (WORN[p.c] || 0) + (o?.off || 0) / 2; }; // prices of the Korean shops first, bags and shoes, the larger reduction
  const part = (p) => (!hasPhoto(p) ? 2 : WORN[p.c] ? 0 : 1);
  for (const n of [0, 1, 2]) {
    const by = new Map(); for (const p of list) if (part(p) === n) { if (!by.has(p.b)) by.set(p.b, []); by.get(p.b).push(p); }
    const rows = [...by].map(([b, l]) => ({ r: rank.get(levelOf(BRAND.get(b))) ?? 9, l: l.sort((x, y) => worth(y) - worth(x)) })).sort((x, y) => x.r - y.r || y.l.length - x.l.length);
    for (let i = 0, left = true; left; i += 1) { left = false; for (const { l } of rows) if (l[i]) { out.push(l[i]); left = true; } }
  }
  return out;
}
/** Default order: items with a photo first, each group by its editor score; a checked list price counts five points. */
export const editorScore = (p) => p.es + (hasPhoto(p) ? 15 : 0) + (p.pAt ? 12 : 0) - (p.end ? 300 : 0); // what can no longer be bought comes last

/**
 * A varied pick for rails: best first, but at most `perBrand` per brand and `perCat` per
 * category, so one house never fills a row. Items with a photo are preferred.
 */
export function showcase(list, n = 10, { perBrand = 1, perCat = 99, photo = 10, seed = '', fit = null } = {}) {
  const rank = list.filter((p) => !p.end).map((p) => ({ p, s: p.es + (hasPhoto(p) ? photo : 0) + (p.pAt ? 12 : 0) + (seed ? (hash32(`${seed}:${p.id}`) % 1000) / 100 : 0) + (fit ? fit(p) : 0) })).sort((x, y) => y.s - x.s);
  const out = []; const nb = new Map(); const nc = new Map(); const rest = [];
  for (const { p } of rank) {
    if (out.length >= n) break;
    if ((nb.get(p.b) || 0) >= perBrand || (nc.get(p.c) || 0) >= perCat) { rest.push(p); continue; }
    out.push(p); nb.set(p.b, (nb.get(p.b) || 0) + 1); nc.set(p.c, (nc.get(p.c) || 0) + 1);
  }
  for (const p of rest) { if (out.length >= n) break; out.push(p); }
  return out;
}

// ------------------------------------------------------------------ what each brand is known for
/** sub-category id -> [{ b, t, d }] brands whose record names that garment/product type. */
export const FAME = new Map();
for (const b of BRANDS) for (const x of b.sig || []) { if (!FAME.has(x.s)) FAME.set(x.s, []); FAME.get(x.s).push({ b, t: x.t, d: x.d }); }
/**
 * What each brand is best at, strongest first: brand id -> [{ c, items: [{ s, t, d }] }].
 * The order of a brand's record (`sig`) is its order of fame, so the first entry is the word
 * written beside the brand in lists ("샤넬 가방").
 */
export const STRONG = new Map(BRANDS.map((b) => {
  const m = new Map();
  for (const x of b.sig || []) { const c = SUB.get(x.s)?.cat; if (!c) continue; if (!m.has(c)) m.set(c, []); m.get(c).push(x); }
  return [b.id, [...m].map(([c, items]) => ({ c, items }))];
}));
/** Items of one brand in one sub-category, best first. */
const OF_BRAND = new Map(); // brand id -> its items, best first
const sortBrands = () => {
  OF_BRAND.clear();
  for (const p of PRODUCTS) { const l = OF_BRAND.get(p.b); if (l) l.push(p); else OF_BRAND.set(p.b, [p]); }
  for (const l of OF_BRAND.values()) l.sort((x, y) => editorScore(y) - editorScore(x));
};
sortBrands(); onGrow(sortBrands);
export const itemsOf = (bid, sid) => { const l = OF_BRAND.get(bid) || []; return sid ? l.filter((p) => p.s === sid) : l.slice(); };

// ------------------------------------------------------------------ brand level
/**
 * Where a brand's prices sit in its own field: the median position (0..1, see gradeOf) of its items in its strongest
 * category, or of all its items when it has fewer than three priced ones there. { at, c: category or '', n } or null.
 */
const POS = new Map(); onGrow(() => POS.clear());
export function priceSpot(b) {
  if (!POS.has(b.id)) {
    const all = itemsOf(b.id).filter((p) => GRADE.has(p.id)); const c = STRONG.get(b.id)?.[0]?.c || '';
    const own = all.filter((p) => p.c === c); const l = own.length >= 3 ? own : all.length >= 3 ? all : [];
    const v = l.map((p) => GRADE.get(p.id).at).sort((x, y) => x - y); const h = v.length >> 1;
    POS.set(b.id, v.length ? { at: v.length % 2 ? v[h] : (v[h - 1] + v[h]) / 2, c: l === own ? c : '', n: v.length } : null);
  }
  return POS.get(b.id);
}
/**
 * What the brands ask for one kind of thing: per brand the lowest, the middle and the highest price of its items here.
 * by: 'c' (category) or 's' (type). Dearest first; only brands with at least `min` priced items.
 */
export function priceMap(by, id, min = 3) {
  const m = new Map();
  for (const p of PRODUCTS) if (!p.np && p[by] === id) { if (!m.has(p.b)) m.set(p.b, []); m.get(p.b).push(p); }
  return [...m].filter(([, l]) => l.length >= min).map(([b, l]) => {
    const v = l.map((p) => p.p).sort((x, y) => x - y); const h = v.length >> 1;
    return { b: BRAND.get(b), lo: v[0], hi: v[v.length - 1], mid: v.length % 2 ? v[h] : Math.round((v[h - 1] + v[h]) / 2), n: v.length, checked: l.filter((p) => p.pAt).length };
  }).sort((x, y) => y.mid - x.mid || y.hi - x.hi);
}

/** Level of a brand (TAX.tier id): its record's level, moved one step when its own prices clearly say so. */
/** Worked out from all items when the catalogue is built (summary.js), so that the first screen, which has only some of them, says the same. */
export const levelOf = (b) => SUMMARY.lv[b.id] || levelNow(b);
export function levelNow(b) {
  const x = priceSpot(b);
  if (!x || b.tier === 'top') return b.tier;
  if (x.at >= 0.55) return b.tier === 'core' ? 'high' : 'core';
  return b.tier === 'core' && x.at < 0.15 ? 'access' : b.tier;
}
/** Brands of one level, those with the most items here first. */
export const brandsOf = (lv, list = BRANDS) => list.filter((b) => levelOf(b) === lv).sort((x, y) => (SUMMARY.n[y.id] || 0) - (SUMMARY.n[x.id] || 0) || x.n.localeCompare(y.n, 'en'));

const wordsOf = (t) => String(t).split(/[\s·,()/-]+/).map(norm).filter(Boolean);
const nameWords = (p) => wordsOf([p.k, p.n, ...(p.al || [])].join(' '));
let wordBrands = null; // word of an item name -> the brands that use it (items with our own notes: the brands with such lines are those)
const isOwn = (w) => {
  if (!wordBrands) {
    wordBrands = new Map();
    for (const p of OWN) for (const x of nameWords(p)) { if (!wordBrands.has(x)) wordBrands.set(x, new Set()); wordBrands.get(x).add(p.b); }
  }
  return !(wordBrands.get(w)?.size > 1);
};
/**
 * The item a line of a brand's record is about ({ s: 'furniture', t: '에그 체어' }), or null when we do not list it:
 * the words only this brand uses ("에그") must be in the item's name, so a line never gets another model's picture.
 */
export function sigItem(bid, x) {
  const b = BRAND.get(bid); const brand = wordsOf(`${b.k} ${b.n}`); // "티파니" says nothing about which item
  const words = wordsOf(x.t); const own = words.filter((w) => isOwn(w) && !brand.includes(w));
  const hits = (p) => {
    const n = nameWords(p); const has = (w) => n.some((y) => (w.length > 1 ? y.startsWith(w) : y === w));
    if (own.length && !own.some(has)) return 0;
    const h = words.filter(has).length;
    return own.length || h * 2 > words.length ? h : 0;
  };
  return itemsOf(bid, x.s).map((p) => ({ p, h: hits(p) })).filter((r) => r.h)
    .sort((a, b) => b.h - a.h || editorScore(b.p) - editorScore(a.p))[0]?.p || null;
}
let byType = null; onGrow(() => { byType = null; });
/** All items of one type (sub-category). */
export const itemsOfType = (sid) => {
  if (!byType) { byType = new Map(); for (const p of PRODUCTS) { const l = byType.get(p.s); if (l) l.push(p); else byType.set(p.s, [p]); } }
  return byType.get(sid) || [];
};
/** Number of listed items per sub-category. */
export const SUB_COUNT = new Map();
const countSubs = (list) => { for (const p of list) SUB_COUNT.set(p.s, (SUB_COUNT.get(p.s) || 0) + 1); };
countSubs(PRODUCTS); onGrow(countSubs);

// ------------------------------------------------------------------ weekly index (simulated)
/** ISO-8601 week of a date, in local time. */
export function weekOf(d) {
  const t = new Date(d.getFullYear(), d.getMonth(), d.getDate());
  const day = (t.getDay() + 6) % 7; // Mon=0
  t.setDate(t.getDate() - day + 3); // Thursday of this week decides the year
  const y = t.getFullYear();
  const jan4 = new Date(y, 0, 4);
  const w = 1 + Math.round(((t - jan4) / 864e5 - 3 + ((jan4.getDay() + 6) % 7)) / 7);
  return { y, w };
}
/** Korean week label ("12월 4주차"): the week belongs to the month that holds its Thursday. */
export function weekLabel(d) {
  const thu = new Date(d.getFullYear(), d.getMonth(), d.getDate() - ((d.getDay() + 6) % 7) + 3);
  return `${thu.getMonth() + 1}월 ${Math.ceil(thu.getDate() / 7)}주차`;
}

function hash32(str) { // FNV-1a
  let h = 0x811c9dc5;
  for (let i = 0; i < str.length; i += 1) { h ^= str.charCodeAt(i); h = Math.imul(h, 0x01000193); }
  return h >>> 0;
}
const NOISE = 1.2; // weekly swing in points, small next to the editor score (es): with thousands of items a wider swing would reshuffle the whole board
const noise = (wk, id) => ((hash32(`${wk.y}-${wk.w}:${id}`) % 2001) / 1000 - 1) * NOISE;

function scores(wk, engage) {
  const m = new Map();
  for (const p of PRODUCTS) m.set(p.id, p.es + noise(wk, p.id) + (engage ? engage(p.id) : 0));
  return m;
}

/** The board for the week, of the items that have an editor score: [{ p, rank }], at most two items per brand, so one house cannot fill it. */
export function indexBoard({ now = new Date(), cat = '', limit = 20, engage } = {}) {
  const sc = scores(weekOf(now), engage);
  const n = new Map();
  return PRODUCTS.filter((p) => !p.end && !p.fx && (!cat || p.c === cat)).sort((x, y) => sc.get(y.id) - sc.get(x.id) || y.es - x.es)
    .filter((p) => { const k = (n.get(p.b) || 0) + 1; n.set(p.b, k); return k <= 2; })
    .slice(0, limit).map((p, i) => ({ p, rank: i + 1 }));
}

/** Does any item fit the theme? Stops at the first one. */
export const themeHasItems = (t) => { const f = filterFrom(t.f); return PRODUCTS.some((p) => matches(p, f)); };
/** Items with notes of ours: enough to choose the picture of a card from, and three times fewer than all. */
export const OWN = PRODUCTS.filter((p) => !p.fx);
export const themeProducts = (t, list = PRODUCTS) => sortProducts(filterProducts(filterFrom(t.f), list), 'editor');
/** This week's theme: rotates weekly through the themes that can fill the hero. */
export function themeOfWeek(now = new Date()) {
  const n = THEMES.length; const at = weekOf(now).w % n;
  for (let i = 0; i < n; i += 1) { const t = THEMES[(at + i) % n]; if (enough(t, 3)) return t; }
  return THEMES[at];
}
/** At least `min` items of the first screen (those with our own notes) with a picture fit the theme? Stops as soon as it knows. */
function enough(t, min) {
  const f = filterFrom(t.f); let k = 0;
  for (const p of PRODUCTS) if (!p.fx && hasPhoto(p) && matches(p, f)) { k += 1; if (k >= min) return true; }
  return false;
}

// ------------------------------------------------------------------ reviews (sample + device)
export function reviewSummary(list) {
  if (!list.length) return null;
  const avg = (fn) => Math.round((list.reduce((s, c) => s + fn(c), 0) / list.length) * 10) / 10;
  return { n: list.length, r: avg((c) => c.r), d: avg((c) => c.crit.d), u: avg((c) => c.crit.u), v: avg((c) => c.crit.v) };
}

// ------------------------------------------------------------------ search
const CHO = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const PLAIN = /^[\x20-\x7e\u00b7\u3131-\u318e\uac00-\ud7a3]*$/; // nothing that has another spelling: no need to take the letters apart
const spell = (s) => { const t = String(s); return (PLAIN.test(t) ? t : t.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').normalize('NFC')).toLowerCase(); };
export function norm(s) { return spell(s).replace(/[\s·\-_.,/'’"()&+]+/g, ''); }
function chosung(s) {
  let out = '';
  for (const ch of String(s)) {
    const c = ch.charCodeAt(0);
    if (c >= 0xac00 && c <= 0xd7a3) out += CHO[Math.floor((c - 0xac00) / 588)];
    else if (/\S/.test(ch)) out += ch.toLowerCase();
  }
  return out.replace(/\s+/g, '');
}
const isCho = (t) => /^[ㄱ-ㅎ]+$/.test(t);
// A Korean IME shows the letter being composed as a bare jamo ("샤ㄴ" on the way to "샤넬"):
// drop trailing jamo after a syllable so results do not flash "no results" mid-word.
const dropComposing = (t) => (isCho(t) ? t : t.replace(/([가-힣])[ㄱ-ㅎㅏ-ㅣ]+$/, '$1'));
// "여성코트", "남자지갑": who it is for, stuck to the thing
const unstick = (t) => t.replace(/^(여성용?|여자|남성용?|남자)(?=[가-힣]{2})/, '$1 ').split(' ');
export const tokens = (q) => String(q).trim().split(/\s+/).flatMap(unstick).map(dropComposing).map((t) => (isCho(t) ? t : norm(t))).filter(Boolean);
// 1–2 letter Latin tokens ("lv", "ys") only match from the start of a word, so "lv" does not hit
// "delvaux". Digits are exempt: "12" must find "11.12".
const isShort = (t) => /^([a-z]{1,2}|\d{1,2})$/.test(t);
// A longer Latin word counts fully from the start of a word and only a little inside one: "ring" is a ring before it is a Springbank.
const isLatin = (t) => /^([a-z]{3,}|[가-힣])$/.test(t); // so does a single syllable: "술" is not "애술린"
// The words of a text as one string, a space before each ("begins a word" is then: includes(' ' + x)). One string an item
// takes a tenth of the memory of a list of words, and there are tens of thousands of items.
const wordText = (arr) => {
  const t = spell(arr.join(' ')); const all = ` ${t.replace(/[·\-_.,/'’"()&+]+/g, '').replace(/\s+/g, ' ').trim()}`;
  return /\S[-'’/]\S/.test(t) ? `${all} ${t.replace(/[-'’/]/g, ' ').replace(/[·_.,"()&+]+/g, '').replace(/\s+/g, ' ').trim()}` : all; // "anti-aging": antiaging, anti, aging
};
const inWords = (ws, all, x, full, part) => (ws.includes(` ${x}`) ? full : all.includes(x) ? part : 0);

let themeF = null;
const themesOf = (p) => { themeF ||= THEMES.map((t) => ({ ko: t.ko, f: filterFrom(t.f) })); return themeF.filter((t) => matches(p, t.f)).map((t) => t.ko); };
// the words an item's category and type go by: "와인" is first of all a bottle of wine, then a glass or a colour
const TYPEW = new Map(TAX.cat.flatMap((c) => c.subs.map((x) => [`${c.id} ${x.id}`, new Set([...(/^(moto|bicycle|yacht|jet)$/.test(x.id) ? [] : [c.label, ...c.label.split('·')]), x.label, ...x.label.split('·')].map(norm))])));
const SUBW = new Map(TAX.cat.flatMap((c) => c.subs.map((x) => [`${c.id} ${x.id}`, new Set([x.label, ...x.label.split('·'), ...x.label.split(/[·\s]/).slice(-1)].map(norm))]))); // "니치 향수" is a 향수
const TYPE_WORDS = new Set([...TYPEW.values()].flatMap((x) => [...x]));
const HAY = new Map();
const BW = new Map();
/** The names a brand goes by: joined, word by word, first consonants. */
const brandHay = (b) => {
  let w = BW.get(b.id);
  if (!w) { const l = [b.n, b.k, ...(b.alias || [])]; BW.set(b.id, w = { all: norm(l.join(' ')), words: wordText(l), cho: chosung(b.k) }); }
  return w;
};
const TAGS = new Map(); // tens of thousands of items share a few thousand sets of tags: each is worked out and kept once
function tagText(p, b) {
  // Items known by facts only have no notes of ours, so what they are fully decides their tags.
  const key = p.fx ? [p.s, p.z, p.g, p.a[0], p.a.length, p.cl, p.mt, p.pt, b.id, p.lim ? 1 : 0, p.end ? 1 : 0].join('|') : '';
  let t = key && TAGS.get(key);
  if (!t) {
    t = norm([
      label('cat', p.c), SUB.get(p.s)?.label, label('level', p.lv), BY_ID.level.get(p.lv)?.hint, label('logo', p.lg), label('season', p.se),
      ...p.o.map((x) => label('occasion', x)), ...p.m.map((x) => label('mood', x)), ...(p.cl || []).map((x) => label('color', x)),
      ...(p.mt || []).map((x) => label('material', x).replace('(기타)', '')), ...p.a.map((x) => label('age', x)),
      ...(p.fx ? [] : [...Object.values(p.spec || {}), ...(p.ed?.kw || []), ...themesOf(p), ...valsOf(p).tr.map((x) => optLabel('tr', x))]),
      p.lim ? '한정판 리미티드' : '', p.end ? '단종 판매종료' : '', label('pattern', p.pt), label('detail', p.z), ...p.g.map((x) => label('gender', x)), label('country', b.co), label('group', b.gr),
    ].filter(Boolean).join(' '));
    if (key) TAGS.set(key, t);
  }
  return t;
}
function hay(p) {
  let h = HAY.get(p.id);
  if (h) return h;
  const b = BRAND.get(p.b); const names = [p.n, p.k, ...(p.al || [])]; const tags = tagText(p, b);
  h = { name: norm(names.join(' ')), words: wordText(names), tags, b: brandHay(b), type: TYPEW.get(`${p.c} ${p.s}`), sub: SUBW.get(`${p.c} ${p.s}`) };
  if (detailsReady) HAY.set(p.id, h); // the long texts of our own notes arrive after the first screen: keep only the complete entry
  return h;
}
/** Prepares the filter values, then the search words, of all items in short pieces while nothing else happens, so the first list and the first search are quick. */
export function warmSearch() {
  let i = 0; let work = valsOf;
  const later = globalThis.requestIdleCallback || ((f) => setTimeout(f, 50));
  const step = () => {
    const end = performance.now() + 6;
    while (i < PRODUCTS.length && performance.now() < end) { work(PRODUCTS[i]); i += 1; }
    if (i >= PRODUCTS.length && work === valsOf) { i = 0; work = hay; }
    if (i < PRODUCTS.length) later(step);
  };
  later(step);
}
const PHRASE = {}; // the words of the search being answered, joined
function textScore(p, toks) {
  if (!toks.length) return 1;
  const h = hay(p);
  let s = 0;
  if (toks.length > 1 && PHRASE.of !== toks) { PHRASE.of = toks; PHRASE.text = norm(toks.join('')); PHRASE.tail = toks.length > 2 ? norm(toks.slice(1).join('')) : PHRASE.text; }
  const byTag = toks.length > 1 && h.tags.includes(PHRASE.text); if (byTag) s += 4; // "첫 명품": the name of an occasion or a theme
  for (const t of toks) {
    if (isCho(t)) { if ((h.cho ||= chosung(p.k)).includes(t) || h.b.cho.includes(t)) s += 2; else return 0; continue; }
    const no = (s2, x) => (x === '반지' ? s2.replace(/반지갑/g, '') : x === '피아노' ? s2.replace(/사피아노/g, '') : s2); // a ring is not a half wallet
    const one = (x) => { // the house's own name counts the same whether the item repeats it or not
      const inName = isShort(x) ? (h.words.includes(` ${x} `) || h.words.endsWith(` ${x}`) ? 8 : h.words.includes(` ${x}`) ? 5 : 0)
        : /^[가-힣]$/.test(x) ? (`${h.words} `.includes(` ${x} `) ? 5 : `${h.words} `.includes(`${x} `) ? 3 : toks.length > 1 && h.words.includes(` ${x}`) ? 1 : 0) // "링" is a ring and a "시그넷링", no "링크"; "생 루이" is a "생루이"
        : isLatin(x) ? inWords(h.words, h.name, x, 5, 2) : no(h.name, x).includes(x) ? 5 : 0;
      const ofHouse = isShort(x) ? (h.b.words.includes(` ${x}`) ? 4 : 0) : isLatin(x) ? inWords(h.b.words, h.b.all, x, 4, 1) : h.b.all.includes(x) ? 4 : 0;
      return (ofHouse > 1 ? Math.max(ofHouse + 1, inName) : inName + ofHouse) + (!isShort(x) && x.length > 1 && no(h.tags, x).includes(x) ? 1 : 0);
    };
    // An everyday word is looked for as the words the catalogue uses, but an item that carries the word itself comes first ("스피커").
    const other = alts(t); const own = other.length > 1 && t.length > 1 && !TYPE_WORDS.has(t) && h.name.includes(t) ? 8 : 0;
    const hue = HUE.get(t); if (hue && p.cl?.includes(hue)) { s += p.cl[0] === hue ? 8 : 6; continue; }
    const kd = KIND.get(t); const kind = kd && (kd.has(p.s) || kd.has(`@${p.c}`)) ? (h.name.includes(t) ? 12 : 11) + (kd.values().next().value === p.s ? 1 : 0) : 0; // "반지": every ring, whatever it is called
    const text = kind ? 0 : Math.max(...other.map((x) => one(x) + (h.sub?.has(x) ? 9 : h.type?.has(x) ? 6 : 0))) + own;
    const hit = kind || (kd ? Math.min(text, 8) : text);
    if (!hit) { if (byTag) continue; return 0; }
    s += hit + (p.c === 'bag' && t.length > 2 && t.endsWith('백') ? 6 : 0); // "켈리백" is the bag, not the bracelet
  }
  // words that stand together in the name in this order ("E 클래스", "5 시리즈")
  if (toks.length > 1 && (h.name.includes(PHRASE.text) || h.name.includes(PHRASE.tail))) s += 8;
  return s;
}

/** Everyday words for a kind of thing -> the types they mean (@: a whole category), whatever the item itself is called. */
const KIND = new Map(Object.entries({
  '가방 핸드백': '@bag', '크로스백 크로스바디 크로스바디백': 'crossbody messenger camera saddle', '숄더백': 'shoulder chain hobo baguette', '토트백 토트 쇼퍼백': 'tote', '클러치 클러치백': 'clutch evening', '여행가방 캐리어 수트케이스 트렁크': 'travel', '체인백': 'chain woc', '서류가방': 'briefcase', '탑핸들백 탑핸들': 'tophandle', '보스턴백': 'boston duffle', '배낭': 'backpack', '힙색': 'beltbag',
  '반지 링': 'ring signet band engagement', '커플링 결혼반지 웨딩밴드': 'band', '약혼반지 다이아반지 다이아몬드반지': 'engagement', '목걸이 네크리스 펜던트': 'necklace longneck pearl', '팔찌 브레이슬릿': 'bracelet bangle tennis', '뱅글': 'bangle', '귀걸이 귀고리 이어링': 'stud earring hoop', '브로치': 'brooch', '보석 쥬얼리 주얼리': '@jewelry',
  '시계 손목시계 워치': '@watch', '다이버워치 다이버시계': 'diver',
  '신발 슈즈': '@shoes', '구두': 'loafer derby monk pumps slingback', '운동화 스니커즈 스니커': 'sneakers runner slimsneaker', '힐 하이힐 펌프스': 'pumps slingback kitten', '부츠': 'ankle boots otk combat western rainboots', '워커': 'combat', '장화 레인부츠': 'rainboots', '샌들': 'sandals wedge espadrille slide', '슬리퍼 쪼리': 'slide mule clog', '단화 플랫슈즈 플랫': 'flats maryjane', '모카신': 'driving loafer', '첼시부츠': 'ankle',
  '옷 의류': '@clothing', '코트': 'coat trench', '외투 아우터 겉옷': 'coat trench cape blouson down shearling parka', '자켓 재킷': 'blazer tweed leatherjk blouson denimjk', '패딩 다운 푸퍼 파카': 'down parka', '무스탕': 'shearling', '니트 스웨터': 'knit cardigan turtleneck', '가디건 카디건': 'cardigan', '목폴라 터틀넥': 'turtleneck', '셔츠 남방': 'shirt', '블라우스': 'blouse', '티셔츠 반팔': 'tee polo', '맨투맨 스웨트셔츠': 'sweat', '후드티 후디 집업': 'hoodie', '나시 민소매 슬리브리스': 'top', '바지 팬츠': 'pants denim leatherpt track', '슬랙스': 'pants', '청바지 데님팬츠': 'denim', '반바지': 'shorts', '치마 스커트': 'skirt', '원피스 드레스': 'onepiece knitdress gown', '양복 정장 수트 슈트 턱시도': 'suit', '수영복 비키니': 'swim', '잠옷 파자마 속옷 언더웨어': 'lounge', '조끼 베스트': 'vest', '바람막이': 'parka', '스키복': 'ski',
  '악세사리 액세서리 악세서리': '@acc', '지갑 월렛 월릿': 'wallet cardholder', '반지갑 장지갑': 'wallet', '카드지갑 명함지갑 카드홀더': 'cardholder', '모자': 'hat cap beanie', '볼캡 야구모자': 'cap', '벨트 허리띠': 'belt', '선글라스': 'sunglasses', '안경 안경테': 'glasses', '스카프': 'scarf twilly', '머플러 목도리 숄': 'muffler', '넥타이': 'tie', '장갑': 'gloves', '양말': 'socks', '키링 열쇠고리': 'keyring', '만년필 볼펜 펜': 'writing', '다이어리 노트': 'agenda', '우산': 'umbrella', '폰케이스 핸드폰케이스': 'tech', '머리띠 머리핀 헤어핀': 'hair', '강아지': 'pet',
  '화장품 뷰티': '@beauty', '향수': 'perfume niche', '립스틱 립 립밤': 'lip', '파운데이션 팩트 쿠션팩트': 'base', '캔들 향초': 'candle', '디퓨저 방향제': 'homescent', '크림 세럼 에센스 로션 스킨': 'skincare', '선크림': 'sun', '핸드크림 바디로션': 'bodycare', '샴푸': 'haircare', '비누': 'bath', '아이섀도 블러셔': 'eyecheek', '매니큐어': 'nail',
  '그릇 접시 식기': 'tableware', '찻잔 커피잔 머그 머그컵': 'teaware', '컵': 'teaware glassware', '와인잔 유리잔 샴페인잔': 'glassware', '화병 꽃병': 'vase', '담요 블랭킷': 'blanket', '이불 침구': 'bedding', '의자 가구 소파 테이블': 'furniture', '조명 램프 스탠드': 'lighting', '스피커 헤드폰 이어폰 오디오': 'audio', '카메라': 'cam', '피아노 악기': 'instrument', '수저 포크 나이프 커트러리': 'cutlery', '가전 커피머신': 'kitchen', '책 아트북': 'book', '인테리어 리빙': '@home', '아기선물 출산선물': 'kids',
  '초콜릿 초콜렛 과자 마카롱': 'chocolate', '차 홍차 녹차': 'tea', '간식 디저트': 'chocolate', '술 주류': '@drink', '양주': 'whisky cognac', '데킬라 테킬라': 'tequila', '꼬냑 코냑 브랜디': 'cognac', '와인': 'wine', '위스키': 'whisky', '샴페인': 'champagne', '사케 니혼슈': 'sake', '보드카 진 럼': 'spirits',
  'bag bags handbag handbags': '@bag', 'backpack backpacks': 'backpack', 'tote totes': 'tote', 'clutch clutches': 'clutch evening', 'luggage suitcase': 'travel', 'ring rings': 'ring signet band engagement', 'necklace necklaces pendant': 'necklace longneck pearl', 'bracelet bracelets': 'bracelet bangle tennis', 'earring earrings': 'stud earring hoop', 'brooch brooches': 'brooch', 'jewelry jewellery': '@jewelry', 'watch watches': '@watch',
  'shoe shoes': '@shoes', 'sneaker sneakers trainers': 'sneakers runner slimsneaker', 'loafer loafers': 'loafer', 'boot boots': 'ankle boots otk combat western rainboots', 'heels pumps': 'pumps slingback kitten', 'sandal sandals': 'sandals wedge espadrille slide', 'flats ballerina ballerinas': 'flats maryjane',
  'coat coats': 'coat trench', 'jacket jackets blazer': 'blazer tweed leatherjk blouson denimjk', 'dress dresses': 'onepiece knitdress gown', 'skirt skirts': 'skirt', 'shirt shirts': 'shirt', 'sweater sweaters knitwear': 'knit cardigan turtleneck', 'cardigan cardigans': 'cardigan', 'jeans': 'denim', 'pants trousers': 'pants denim leatherpt track', 'suit suits': 'suit', 'swimwear bikini': 'swim',
  'wallet wallets': 'wallet cardholder', 'belt belts': 'belt', 'scarf scarves': 'scarf twilly', 'sunglasses': 'sunglasses', 'glasses eyewear': 'glasses', 'hat hats': 'hat cap beanie', 'gloves': 'gloves', 'tie ties': 'tie', 'umbrella': 'umbrella', 'perfume perfumes fragrance': 'perfume niche', 'lipstick': 'lip', 'candle candles': 'candle', 'skincare': 'skincare',
  'mug mugs': 'teaware', 'plate plates tableware': 'tableware', 'vase vases': 'vase', 'blanket': 'blanket', 'chair chairs furniture sofa': 'furniture', 'lamp lamps lighting': 'lighting', 'speaker speakers headphones': 'audio', 'camera cameras': 'cam', 'piano': 'instrument', 'chocolate': 'chocolate', 'tea': 'tea', 'wine wines': 'wine', 'whisky whiskey': 'whisky', 'champagne': 'champagne', 'cognac': 'cognac', 'car cars': '@car', 'yacht yachts': 'yacht', 'motorcycle motorcycles': 'moto', 'bicycle bike': 'bicycle',
  '자동차 외제차 수입차': '@car', '오토바이 바이크': 'moto', '스포츠카 슈퍼카': 'coupe hypercar convertible', '오픈카': 'convertible', '전기차': 'ev', '요트 보트': 'yacht', '자전거': 'bicycle', '전용기 비행기': 'jet', '올드카 클래식카': 'classic',
}).flatMap(([k, v]) => k.split(' ').map((x) => [norm(x), new Set(v.split(' '))])));
/** Words for a colour -> its id: an item in that colour, the first of its colours best, before one that only has the word in its name. */
const HUE = new Map(Object.entries({ '블랙 검정 검은 검은색 까만 까만색 검정색 black': 'black', '화이트 흰 흰색 하얀 하얀색 아이보리 크림색 white ivory': 'white', '베이지 카멜 베이지색 beige camel': 'beige', '브라운 갈색 밤색 brown': 'brown', '그레이 회색 grey gray': 'grey', '네이비 남색 navy': 'navy', '블루 파란 파란색 파랑 blue': 'blue', '스카이블루 하늘색': 'sky', '레드 빨간 빨간색 빨강 red': 'red', '버건디 와인색 burgundy': 'burgundy', '오렌지 주황 주황색 orange': 'orange', '옐로 노란 노란색 노랑 yellow': 'yellow', '핑크 분홍 분홍색 pink': 'pink', '퍼플 보라 보라색 purple': 'purple', '그린 초록 초록색 녹색 green': 'green', '카키 올리브 khaki': 'khaki', '골드 금색 gold': 'gold', '실버 은색 silver': 'silver' })
  .flatMap(([k, v]) => k.split(' ').map((x) => [norm(x), v])));
/** Everyday words -> the words the catalogue uses. Keys and values are compared after norm(). */
const SYN = new Map(Object.entries({
  검정: ['블랙'], 검은: ['블랙'], 까만: ['블랙'], 흰: ['화이트'], 흰색: ['화이트'], 하얀: ['화이트'], 하양: ['화이트'], 빨간: ['레드'], 빨강: ['레드'], 파란: ['블루'], 파랑: ['블루'], 남색: ['네이비'], 하늘색: ['스카이블루'],
  노란: ['옐로'], 노랑: ['옐로'], 초록: ['그린'], 녹색: ['그린'], 분홍: ['핑크'], 보라: ['퍼플'], 갈색: ['브라운'], 밤색: ['브라운'], 회색: ['그레이'], 주황: ['오렌지'], 금색: ['골드'], 은색: ['실버'], 와인색: ['버건디'],
  자켓: ['재킷'], 가죽자켓: ['가죽재킷'], 청바지: ['데님팬츠'], 청자켓: ['데님재킷'], 바지: ['팬츠'], 치마: ['스커트'], 양복: ['수트'], 정장: ['수트'], 드레스: ['원피스', '드레스'], 운동화: ['스니커즈'], 구두: ['로퍼', '펌프스', '더비', '옥스퍼드'], 하이힐: ['펌프스'], 단화: ['플랫'],
  바바리: ['버버리', '트렌치'], 구치: ['구찌'], 목도리: ['머플러'], 명함지갑: ['카드지갑'], 월렛: ['지갑'], 월릿: ['지갑'], 카드홀더: ['카드지갑'], 귀고리: ['귀걸이'], 결혼반지: ['웨딩'], 결혼: ['웨딩'], 결혼식: ['하객', '웨딩'], 백팩: ['백팩'], 에코백: ['토트'], 미니백: ['미니백'], 크로스백: ['크로스'], 향수: ['향수'], 만년필: ['필기구'], 펜: ['필기구'],
  그릇: ['테이블웨어'], 접시: ['테이블웨어'], 의자: ['체어'], 조명: ['램프'], 캐리어: ['캐리어'], 여자: ['여성'], 남자: ['남성'], 대학생: ['캠퍼스'], 직장인: ['출근'], 회사: ['출근'], 엄마: ['부모님'], 아빠: ['부모님'],
  마틀라쎄: ['마테라쎄', '마틀라세', '마테라세'], 마테라쎄: ['마테라쎄', '마틀라세', '마테라세'],
  '5번': ['N°5', 'No5'], 술: ['주류'], 양주: ['위스키', '코냑'], 소주: ['소주', '전통주'], 니혼슈: ['사케'], 초콜렛: ['초콜릿'], 홍차: ['홍차', '차'], 자동차: ['자동차'], 외제차: ['자동차'], 오토바이: ['모터사이클'], 바이크: ['모터사이클'], 스포츠카: ['쿠페', '하이퍼카'], 오픈카: ['컨버터블'], 보트: ['요트'], 냄비: ['조리도구'],
}).map(([k, v]) => [norm(k), v.map(norm)]));
const alts = (t) => [...new Set([t, ...(SYN.get(t) || []), ...(t.length > 2 && t.endsWith('백') ? [t.slice(0, -1), ...(SYN.get(t.slice(0, -1)) || [])] : []), ...(t.length > 2 && t.endsWith('색') ? SYN.get(t.slice(0, -1)) || [t.slice(0, -1)] : [])])]; // 버킨백 = 버킨, 검은색 = 검은, 베이지색 = 베이지

/** Guide screens whose name matches the words: types, moods, ages, occasions, materials, patterns, trends, themes. */
const HUBS = [
  ...TAX.cat.flatMap((c) => c.subs.map((x) => ({ href: `#/type/${x.id}`, label: x.label, kind: c.label }))),
  ...[['age', '나이대'], ['mood', '무드'], ['occasion', '상황'], ['material', '소재'], ['pattern', '패턴']].flatMap(([k, kind]) => TAX[k].map((x) => ({ href: `#/g/${k}/${x.id}`, label: x.label, kind }))),
  ...TREND.trends.map((x) => ({ href: `#/trend/${x.id}`, label: x.k, kind: '트렌드' })),
  ...THEMES.map((x) => ({ href: `#/t/${x.id}`, label: x.ko, kind: '테마' })),
].map((h) => ({ ...h, key: norm(h.label) }));
function hubsFor(toks) {
  const raw = toks.join('');
  if (raw.length < 2 || toks.some(isCho)) return [];
  const list = alts(raw);
  return HUBS.filter((h) => list.some((t) => h.key.includes(t) || (h.key.length > 1 && t.includes(h.key))))
    .sort((x, y) => Number(list.includes(y.key)) - Number(list.includes(x.key)) || x.label.length - y.label.length).slice(0, 8);
}

// ---- words that match nothing: a brand spelled another way ("로렉스"), or stuck to the next word ("샤넬가방")
const jamo = (s) => s.normalize('NFD');
function distance(a, b, max) { // edit distance, given up as soon as it must exceed max
  if (Math.abs(a.length - b.length) > max) return max + 1;
  let row = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i += 1) {
    const next = [i];
    for (let j = 1; j <= b.length; j += 1) next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    if (Math.min(...next) > max) return max + 1;
    row = next;
  }
  return row[b.length];
}
let brandKeys = null; // [{ b, key, j }] for every name a brand goes by
function nearBrand(t) {
  brandKeys ||= BRANDS.flatMap((b) => [b.k, b.n, ...(b.alias || [])].map((x) => ({ b, key: norm(x), j: jamo(norm(x)) })));
  const same = brandKeys.find((x) => x.key === t) || (t.length > 3 && brandKeys.find((x) => x.key.startsWith(t))); // "메르세데스" of "메르세데스-벤츠"
  if (same) return { b: same.b, d: 0 };
  const j = jamo(t);
  const max = j.length >= 9 ? 2 : j.length >= 5 ? 1 : 0;
  let best = null; let tie = false;
  for (const x of max ? brandKeys : []) {
    const d = distance(j, x.j, max);
    if (d > max || (best && d > best.d)) continue;
    tie = Boolean(best && d === best.d && x.b !== best.b);
    best = { b: x.b, d };
  }
  return tie ? null : best;
}
/** The words a query without results was probably meant to be, or null. */
const known = (t) => isCho(t) || PRODUCTS.some((p) => textScore(p, [t]) > 0);
/** "알함브라목걸이", "탱크시계": the name and the kind of thing written as one word. */
function apart(t) {
  for (let cut = 2; cut < t.length && !isCho(t); cut += 1) { const rest = t.slice(cut); if ((TYPE_WORDS.has(rest) || SYN.has(rest) || KIND.has(rest)) && known(t.slice(0, cut))) return [t.slice(0, cut), rest]; }
  return null;
}
function repaired(toks) {
  let changed = false;
  const out = toks.flatMap((t) => {
    if (known(t)) return [t];
    const whole = nearBrand(t);
    if (whole?.d) { changed = true; return [norm(whole.b.k)]; }
    const two = apart(t); if (two) { changed = true; return two; }
    const cuts = []; // the longest brand name first, and an exact name before a similar one
    for (let cut = t.length - 1; cut >= 2; cut -= 1) { const b = nearBrand(t.slice(0, cut)); if (b) cuts.push({ b, rest: t.slice(cut) }); }
    const c = cuts.sort((x, y) => x.b.d - y.b.d).find((x) => !isShort(x.rest) && known(x.rest));
    if (c) { changed = true; return [norm(c.b.b.k), c.rest]; }
    return [t];
  });
  return changed ? out : null;
}

// One French or Italian name is written in several ways in Korean ("플레르" and "플뢰르", "까레" and "카레"): sounds that are mixed up count as the same.
const MIX = { '\u1101': '\u110f', '\u1104': '\u1110', '\u1108': '\u1111', '\u110a': '\u1109', '\u110d': '\u110c', '\u1166': '\u1162', '\u1168': '\u1162', '\u1170': '\u116b', '\u116c': '\u116b' };
const soft = (t) => jamo(norm(t)).replace(/[\u1101\u1104\u1108\u110a\u110d\u1166\u1168\u1170\u116c]/g, (c) => MIX[c])
  .replace(/\u11ab(?=\u1102)|\u11af(?=\u1105)|\u11b7(?=\u1106)/g, ''); // "섬머" and "서머", "모놀리스" and "모노리스"
const consonants = (j) => j.replace(/[\u1161-\u1175]/g, '');
/** How far the word is from the nearest piece of the name: only vowels may differ. 9 = not in it. */
function within(word, name, max) {
  for (let i = name.indexOf(word); i >= 0; i = name.indexOf(word, i + 1)) if (!/[\u11a8-\u11ff]/.test(name[i + word.length] || '')) return 0; // "카바" is not in "카반"
  if (max < 1 || !consonants(name).includes(consonants(word))) return 9;
  let row = new Array(name.length + 1).fill(0);
  for (let i = 1; i <= word.length; i += 1) {
    const next = [i];
    for (let j = 1; j <= name.length; j += 1) next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (word[i - 1] === name[j - 1] ? 0 : 1));
    row = next;
  }
  const d = Math.min(...row);
  return d <= max ? d : 9;
}
/** The brand is known but no item has all the words: items with a similar name (`near`), or else what the brand has (`miss`). */
function ofBrand(toks, limit) {
  let b = null; let rest = []; let exact = false;
  for (let n = Math.min(4, toks.length - 1); n > 0 && !b; n -= 1) {
    const head = nearBrand(toks.slice(0, n).join('')); const tail = head ? null : nearBrand(toks.slice(-n).join(''));
    if (head || tail) { b = (head || tail).b; exact = !(head || tail).d; rest = head ? toks.slice(n) : toks.slice(0, -n); }
  }
  if (!b) return null;
  const words = rest.map((t) => alts(t).map((x) => { const w = soft(x); return { w, max: /^\d+$/.test(w) ? -1 : Math.floor(w.length / 5) }; }));
  const list = itemsOf(b.id).map((p) => {
    const h = hay(p); h.soft ||= soft([p.n, p.k, ...(p.al || [])].join(' '));
    const d = words.map((w, i) => (textScore(p, [rest[i]]) > 0 ? 0 : Math.min(...w.map((x) => (x.max < 0 ? 9 : within(x.w, h.soft, x.max))))));
    return { p, all: d.every((v) => v < 9), n: d.filter((v) => v < 9).length, d: d.reduce((x, y) => x + y, 0) };
  }).sort((x, y) => y.n - x.n || x.d - y.d || editorScore(y.p) - editorScore(x.p));
  const near = list.filter((x) => x.all);
  if (near.length) return { brands: [], products: near.slice(0, limit).map((x) => x.p), hubs: [], near: 1 };
  return exact && list.length ? { brands: [b], products: list.slice(0, Math.min(limit, 60)).map((x) => x.p), hubs: [], miss: b } : null;
}

/** Brands, items and guide screens for a query. `fix` is the query that was used instead, when the typed one found nothing. */
export function search(text, limit = Infinity) {
  const q = toOurs(text);
  const words = tokens(q); const r = find(words, limit);
  if (words.length === 1 && r.products.length && r.products.length < 8) { // "발레리나슈즈" stands in two names, "발레리나" is written on many more shoes
    const two = apart(words[0]); const more = two ? find(two, limit).products.filter((p) => !r.products.includes(p)) : [];
    return { ...r, products: [...r.products, ...more].slice(0, limit) };
  }
  if (r.products.length || r.brands.length || !String(q).trim()) return r;
  const toks = repaired(words);
  const again = toks && find(toks, limit);
  if (again && (again.products.length || again.brands.length)) return { ...again, fix: toks.map((t) => BRANDS.find((b) => norm(b.k) === t)?.k || t).join(' ') };
  return (words.length > 1 && !words.some(isCho) && ofBrand(toks || words, limit)) || r;
}
function find(toks, limit) {
  if (!toks.length) return { brands: [], products: [], hubs: [] };
  const brands = BRANDS.map((b) => {
    const { all: nm, words, cho: ch } = brandHay(b);
    const ok = toks.every((t) => (isCho(t) ? ch.includes(t)
      : isShort(t) || (isLatin(t) && t.length < 4) ? words.includes(` ${t}`) || nm.startsWith(t) : alts(t).some((x) => nm.includes(x))));
    return ok ? { b, s: toks.some((t) => norm(b.n) === t || norm(b.k) === t) ? 2 : 1 } : null;
  }).filter(Boolean).sort((x, y) => y.s - x.s || collEn.compare(x.b.n, y.b.n)).map((x) => x.b);
  const products = PRODUCTS.map((p) => ({ p, s: textScore(p, toks) })).filter((x) => x.s > 0)
    .sort((x, y) => y.s - x.s || editorScore(y.p) - editorScore(x.p)).slice(0, limit).map((x) => x.p);
  return { brands, products, hubs: hubsFor(toks) };
}
