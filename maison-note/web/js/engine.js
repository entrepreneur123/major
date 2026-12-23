// Catalogue engine: filtering, facet counts, sorting, search and the weekly index.
// Pure functions over data.js; anything device-specific (wish list etc.) is passed in.
import { BRANDS, PRODUCTS, TAX, THEMES, SORTS, hasPhoto } from './data.js';
import { TREND } from './editorial.js';

export const BRAND = new Map(BRANDS.map((b) => [b.id, b]));
export const PROD = new Map(PRODUCTS.map((p) => [p.id, p]));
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
export const availOf = (p) => (p.end ? 'end' : p.av ? 'out' : p.on ? 'on' : 'unk');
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

/** Values of a product in every dimension, computed once: { k: [ids] }. */
const VALS = new Map();
function valsBase(p) {
  const b = BRAND.get(p.b);
  const one = (x) => (x ? [x] : []);
  return {
    c: [p.c], s: [p.s], z: one(p.z), g: p.g.includes('U') ? ['W', 'M', 'U'] : p.g, a: p.a, m: p.m, o: p.o,
    pr: one(bandOf(p)?.id), br: [p.b], lv: one(p.lv), lg: one(p.lg), cl: p.cl || [], mt: p.mt || [], pt: one(p.pt), se: one(p.se),
    de: one(decadeOf(p)), ti: one(b && levelOf(b)), co: one(b?.co), er: one(b && eraOf(b)), gr: one(b?.gr),
    ph: [...(hasPhoto(p) ? ['photo'] : []), ...(p.pAt ? ['price'] : []), ...(p.vo ? ['voice'] : [])],
    av: [availOf(p), ...(p.lim ? ['lim'] : [])],
    gd: GRADE.has(p.id) ? [GRADE.get(p.id).id] : [],
    get tr() { const list = trendsOf(p, this); Object.defineProperty(this, 'tr', { value: list }); return list; },
  };
}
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
{
  const by = (k) => { const m = new Map(); for (const p of PRODUCTS) if (!p.np) { if (!m.has(p[k])) m.set(p[k], []); m.get(p[k]).push(p.p); } for (const a of m.values()) a.sort((x, y) => x - y); return m; };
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
}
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
  const act = activeKeys(f);
  const toks = f.q ? listWords(f.q) : null;
  return list.filter((p) => {
    const v = valsOf(p);
    for (const k of act) if (!f[k].some((x) => v[k].includes(x))) return false;
    return !toks || textScore(p, toks) > 0;
  });
}

/**
 * Faceted counts for every dimension in one pass: option counts of dimension k apply all other
 * active conditions but not k itself. An item that fails exactly one dimension still counts there.
 * Returns { total, counts: { k: Map(option id -> n) } }.
 */
export function facets(f, list = PRODUCTS) {
  const act = activeKeys(f);
  const toks = f.q ? listWords(f.q) : null;
  const counts = Object.fromEntries(KEYS.map((k) => [k, new Map()]));
  const add = (k, vals) => { const m = counts[k]; for (const x of vals) m.set(x, (m.get(x) || 0) + 1); };
  let total = 0;
  for (const p of list) {
    if (toks && !textScore(p, toks)) continue;
    const v = valsOf(p);
    let miss = null; let n = 0;
    for (const k of act) if (!f[k].some((x) => v[k].includes(x))) { miss = k; n += 1; if (n > 1) break; }
    if (n > 1) continue;
    if (n === 1) { add(miss, v[miss]); continue; }
    total += 1;
    for (const k of KEYS) add(k, v[k]);
  }
  return { total, counts };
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
    case 'priceAsc': return a.sort((x, y) => (x.np || 0) - (y.np || 0) || x.p - y.p || y.es - x.es);
    case 'priceDesc': return a.sort((x, y) => (x.np || 0) - (y.np || 0) || y.p - x.p || y.es - x.es);
    case 'name': return a.sort((x, y) => collEn.compare(BRAND.get(x.b).n, BRAND.get(y.b).n) || collKo.compare(x.k, y.k));
    case 'index': { const sc = scores(weekOf(ctx.now || new Date()), ctx.engage); return a.sort((x, y) => sc.get(y.id) - sc.get(x.id)); }
    case 'year': return a.sort((x, y) => (x.y || 9999) - (y.y || 9999) || y.es - x.es);
    default: return a.map((p) => ({ p, s: editorScore(p) })).sort((x, y) => y.s - x.s || x.p.p - y.p.p).map((x) => x.p);
  }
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
const OF_BRAND = new Map(); // brand id -> its items, best first (built once)
for (const p of PRODUCTS) { const l = OF_BRAND.get(p.b); if (l) l.push(p); else OF_BRAND.set(p.b, [p]); }
for (const l of OF_BRAND.values()) l.sort((x, y) => editorScore(y) - editorScore(x));
export const itemsOf = (bid, sid) => { const l = OF_BRAND.get(bid) || []; return sid ? l.filter((p) => p.s === sid) : l.slice(); };

// ------------------------------------------------------------------ brand level
/**
 * Where a brand's prices sit in its own field: the median position (0..1, see gradeOf) of its items in its strongest
 * category, or of all its items when it has fewer than three priced ones there. { at, c: category or '', n } or null.
 */
const POS = new Map();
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
export function levelOf(b) {
  const x = priceSpot(b);
  if (!x || b.tier === 'top') return b.tier;
  if (x.at >= 0.55) return b.tier === 'core' ? 'high' : 'core';
  return b.tier === 'core' && x.at < 0.15 ? 'access' : b.tier;
}
/** Brands of one level, those with the most items here first. */
export const brandsOf = (lv, list = BRANDS) => list.filter((b) => levelOf(b) === lv).sort((x, y) => itemsOf(y.id).length - itemsOf(x.id).length || x.n.localeCompare(y.n, 'en'));

const wordsOf = (t) => String(t).split(/[\s·,()/-]+/).map(norm).filter(Boolean);
const nameWords = (p) => wordsOf([p.k, p.n, ...(p.al || [])].join(' '));
let wordBrands = null; // word of an item name -> the brands that use it
const isOwn = (w) => {
  if (!wordBrands) {
    wordBrands = new Map();
    for (const p of PRODUCTS) for (const x of nameWords(p)) { if (!wordBrands.has(x)) wordBrands.set(x, new Set()); wordBrands.get(x).add(p.b); }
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
/** Number of listed items per sub-category. */
export const SUB_COUNT = new Map();
for (const p of PRODUCTS) SUB_COUNT.set(p.s, (SUB_COUNT.get(p.s) || 0) + 1);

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
export function norm(s) {
  return String(s).normalize('NFKD').replace(/[\u0300-\u036f]/g, '').normalize('NFC').toLowerCase().replace(/[\s·\-_.,/'’"()&+]+/g, '');
}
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
const dropComposing = (t) => (isCho(t) ? t : t.replace(/(?<=[가-힣])[ㄱ-ㅎㅏ-ㅣ]+$/, ''));
export const tokens = (q) => String(q).trim().split(/\s+/).map(dropComposing).map((t) => (isCho(t) ? t : norm(t))).filter(Boolean);
// 1–2 letter Latin tokens ("lv", "ys") only match from the start of a word, so "lv" does not hit
// "delvaux". Digits are exempt: "12" must find "11.12".
const isShort = (t) => /^[a-z]{1,2}$/.test(t);
// A longer Latin word counts fully from the start of a word and only a little inside one: "ring" is a ring before it is a Springbank.
const isLatin = (t) => /^([a-z]{3,}|[가-힣])$/.test(t); // so does a single syllable: "술" is not "애술린"
const wordList = (arr) => arr.join(' ').split(/\s+/).flatMap((w) => (/.[-'’/]./.test(w) ? [w, ...w.split(/[-'’/]/)] : [w])).map(norm).filter(Boolean);
const inWords = (ws, all, x, full, part) => (ws.some((w) => w.startsWith(x)) ? full : all.includes(x) ? part : 0);

let themeF = null;
const themesOf = (p) => { themeF ||= THEMES.map((t) => ({ ko: t.ko, f: filterFrom(t.f) })); return themeF.filter((t) => matches(p, t.f)).map((t) => t.ko); };
// the words an item's category and type go by: "와인" is first of all a bottle of wine, then a glass or a colour
const TYPEW = new Map(TAX.cat.flatMap((c) => c.subs.map((x) => [`${c.id} ${x.id}`, new Set([...(/^(moto|bicycle|yacht|jet)$/.test(x.id) ? [] : [c.label, ...c.label.split('·')]), x.label, ...x.label.split('·')].map(norm))])));
const HAY = new Map();
const BW = new Map();
const brandWords = (b) => { let w = BW.get(b.id); if (!w) BW.set(b.id, w = wordList([b.n, b.k, ...(b.alias || [])])); return w; };
function hay(p) {
  let h = HAY.get(p.id);
  if (h) return h;
  const b = BRAND.get(p.b);
  const name = norm([p.n, p.k, ...(p.al || [])].join(' '));
  const brand = norm([b.n, b.k, ...(b.alias || [])].join(' '));
  const tags = norm([
    label('cat', p.c), SUB.get(p.s)?.label, label('level', p.lv), BY_ID.level.get(p.lv)?.hint, label('logo', p.lg), label('season', p.se),
    ...p.o.map((x) => label('occasion', x)), ...p.m.map((x) => label('mood', x)), ...(p.cl || []).map((x) => label('color', x)),
    ...(p.mt || []).map((x) => label('material', x).replace('(기타)', '')), ...p.a.map((x) => label('age', x)), ...Object.values(p.spec || {}), ...(p.ed?.kw || []), ...themesOf(p),
    p.lim ? '한정판 리미티드' : '', p.end ? '단종 판매종료' : '', label('pattern', p.pt), label('detail', p.z), ...p.g.map((x) => label('gender', x)), label('country', b.co), label('group', b.gr), ...valsOf(p).tr.map((x) => optLabel('tr', x)),
  ].filter(Boolean).join(' '));
  h = { name, brand, tags, cho: chosung(p.k) + ' ' + chosung(b.k), nameW: wordList([p.n, p.k, ...(p.al || [])]), brandW: brandWords(b), type: TYPEW.get(`${p.c} ${p.s}`) };
  if (p.spec) HAY.set(p.id, h); // the long texts arrive after the first screen: keep only the complete entry
  return h;
}
/** Prepares the search words of all items in short pieces while nothing else happens, so the first search is quick. */
export function warmSearch() {
  let i = 0;
  const later = globalThis.requestIdleCallback || ((f) => setTimeout(f, 50));
  const step = () => {
    const end = performance.now() + 6;
    while (i < PRODUCTS.length && performance.now() < end) { hay(PRODUCTS[i]); i += 1; }
    if (i < PRODUCTS.length) later(step);
  };
  later(step);
}
function textScore(p, toks) {
  if (!toks.length) return 1;
  const h = hay(p);
  let s = 0;
  for (const t of toks) {
    if (isCho(t)) { if (h.cho.includes(t)) s += 2; else return 0; continue; }
    const no = (s2, x) => (x === '반지' ? s2.replace(/반지갑/g, '') : s2); // a ring is not a half wallet
    const one = (x) => (isShort(x)
      ? (h.nameW.some((w) => w.startsWith(x)) ? 5 : 0) + (h.brandW.some((w) => w.startsWith(x)) ? 4 : 0)
      : isLatin(x) ? inWords(h.nameW, h.name, x, 5, 2) + inWords(h.brandW, h.brand, x, 4, 1) + (h.tags.includes(x) ? 1 : 0)
      : (no(h.name, x).includes(x) ? 5 : 0) + (h.brand.includes(x) ? 4 : 0) + (no(h.tags, x).includes(x) ? 1 : 0));
    const hit = Math.max(...alts(t).map((x) => one(x) + (h.type?.has(x) ? 6 : 0)));
    if (!hit) return 0;
    s += hit;
  }
  return s;
}

/** Everyday words -> the words the catalogue uses. Keys and values are compared after norm(). */
const SYN = new Map(Object.entries({
  검정: ['블랙'], 검은: ['블랙'], 까만: ['블랙'], 흰: ['화이트'], 흰색: ['화이트'], 하얀: ['화이트'], 하양: ['화이트'], 빨간: ['레드'], 빨강: ['레드'], 파란: ['블루'], 파랑: ['블루'], 남색: ['네이비'], 하늘색: ['스카이블루'],
  노란: ['옐로'], 노랑: ['옐로'], 초록: ['그린'], 녹색: ['그린'], 분홍: ['핑크'], 보라: ['퍼플'], 갈색: ['브라운'], 밤색: ['브라운'], 회색: ['그레이'], 주황: ['오렌지'], 금색: ['골드'], 은색: ['실버'], 와인색: ['버건디'],
  자켓: ['재킷'], 가죽자켓: ['가죽재킷'], 청바지: ['데님팬츠'], 청자켓: ['데님재킷'], 바지: ['팬츠'], 치마: ['스커트'], 양복: ['수트'], 정장: ['수트'], 드레스: ['원피스', '드레스'], 운동화: ['스니커즈'], 구두: ['로퍼', '펌프스', '더비', '옥스퍼드'], 하이힐: ['펌프스'], 단화: ['플랫'],
  바바리: ['버버리', '트렌치'], 구치: ['구찌'], 목도리: ['머플러'], 명함지갑: ['카드지갑'], 카드홀더: ['카드지갑'], 귀고리: ['귀걸이'], 결혼반지: ['웨딩'], 결혼: ['웨딩'], 결혼식: ['하객', '웨딩'], 백팩: ['백팩'], 에코백: ['토트'], 미니백: ['미니백'], 크로스백: ['크로스'], 향수: ['향수'], 만년필: ['필기구'], 펜: ['필기구'],
  그릇: ['테이블웨어'], 접시: ['테이블웨어'], 의자: ['체어', '가구'], 조명: ['램프', '가구'], 스피커: ['오디오'], 헤드폰: ['오디오'], 이어폰: ['오디오'], 캐리어: ['캐리어'], 여자: ['여성'], 남자: ['남성'], 대학생: ['캠퍼스'], 직장인: ['출근'], 회사: ['출근'], 엄마: ['부모님'], 아빠: ['부모님'],
  '5번': ['N°5', 'No5'], 술: ['주류'], 양주: ['위스키', '코냑'], 소주: ['소주', '전통주'], 니혼슈: ['사케'], 초콜렛: ['초콜릿'], 홍차: ['홍차', '차'], 자동차: ['자동차'], 외제차: ['자동차'], 오토바이: ['모터사이클'], 바이크: ['모터사이클'], 스포츠카: ['쿠페', '하이퍼카'], 오픈카: ['컨버터블'], 보트: ['요트'], 냄비: ['조리도구'],
}).map(([k, v]) => [norm(k), v.map(norm)]));
const alts = (t) => [...new Set([t, ...(SYN.get(t) || []), ...(t.length > 2 && t.endsWith('백') ? [t.slice(0, -1)] : []), ...(t.length > 2 && t.endsWith('색') ? SYN.get(t.slice(0, -1)) || [t.slice(0, -1)] : [])])]; // 버킨백 = 버킨, 검은색 = 검은, 베이지색 = 베이지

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
  const same = brandKeys.find((x) => x.key === t);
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
function repaired(toks) {
  const known = (t) => isCho(t) || PRODUCTS.some((p) => textScore(p, [t]) > 0);
  let changed = false;
  const out = toks.flatMap((t) => {
    if (known(t)) return [t];
    const whole = nearBrand(t);
    if (whole?.d) { changed = true; return [norm(whole.b.k)]; }
    const cuts = []; // the longest brand name first, and an exact name before a similar one
    for (let cut = t.length - 1; cut >= 2; cut -= 1) { const b = nearBrand(t.slice(0, cut)); if (b) cuts.push({ b, rest: t.slice(cut) }); }
    const c = cuts.sort((x, y) => x.b.d - y.b.d).find((x) => !isShort(x.rest) && known(x.rest));
    if (c) { changed = true; return [norm(c.b.b.k), c.rest]; }
    return [t];
  });
  return changed ? out : null;
}

/** Brands, items and guide screens for a query. `fix` is the query that was used instead, when the typed one found nothing. */
/** What a word of another language means in ours (set by i18n.js). */
export function search(text, limit = Infinity) {
  const q = toOurs(text);
  const r = find(tokens(q), limit);
  if (r.products.length || r.brands.length || !String(q).trim()) return r;
  const toks = repaired(tokens(q));
  const again = toks && find(toks, limit);
  return again && (again.products.length || again.brands.length) ? { ...again, fix: toks.map((t) => BRANDS.find((b) => norm(b.k) === t)?.k || t).join(' ') } : r;
}
function find(toks, limit) {
  if (!toks.length) return { brands: [], products: [], hubs: [] };
  const brands = BRANDS.map((b) => {
    const names = [b.n, b.k, ...(b.alias || [])];
    const nm = norm(names.join(' '));
    const words = brandWords(b);
    const ch = chosung(b.k);
    const ok = toks.every((t) => (isCho(t) ? ch.includes(t)
      : isShort(t) || (isLatin(t) && t.length < 4) ? words.some((w) => w.startsWith(t)) || nm.startsWith(t) : alts(t).some((x) => nm.includes(x))));
    return ok ? { b, s: toks.some((t) => norm(b.n) === t || norm(b.k) === t) ? 2 : 1 } : null;
  }).filter(Boolean).sort((x, y) => y.s - x.s || collEn.compare(x.b.n, y.b.n)).map((x) => x.b);
  const products = PRODUCTS.map((p) => ({ p, s: textScore(p, toks) })).filter((x) => x.s > 0)
    .sort((x, y) => y.s - x.s || editorScore(y.p) - editorScore(x.p)).slice(0, limit).map((x) => x.p);
  return { brands, products, hubs: hubsFor(toks) };
}
