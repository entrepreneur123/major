// The catalogue as short rows: catalog.cjs writes them (pack), catalog.js reads them back (unpack). Lists of ids are
// kept as one letter an id, equal texts once. Both ways are in this file so that they cannot drift apart; the
// build reads every row back and compares.
const ABC = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
const LISTS = ['g', 'cl', 'mt', 'o', 'm']; // several ids of one dimension
const ONES = ['s', 'z', 'lv', 'lg', 'se', 'pt', 'pAt']; // one text that many items share
const COLS = ['id', 'b', 'n', 'k', ...LISTS, ...ONES, 'p', 'es', 'y', 't', 'x']; // x: what few items have (end, lim, av, fp, pz, np, fx, …)
const NONE = Object.freeze([]);
/** The facts of the many items stand in files of this many items each (js/d/): one is read when an item of it is opened. */
export const PER = 300;
/** The many items' rows and first pictures stand in files of this many items (js/d/m<n>.js, o<n>.js), read one after the other. */
export const MANY = 8000;

export function pack(list, brandIds) {
  const dict = {}; const at = {};
  const no = (k, v) => { dict[k] ||= []; at[k] ||= new Map(); if (!at[k].has(v)) { at[k].set(v, dict[k].length); dict[k].push(v); } return at[k].get(v); };
  const bi = new Map(brandIds.map((id, i) => [id, i]));
  const rows = list.map(({ id, b, n, k, p, es, y, ed, ...r }) => {
    delete r.c; // the category follows from the sub-category
    const row = [id, bi.get(b), n, k];
    for (const f of LISTS) { row.push((r[f] || []).map((v) => ABC[no(f, v)]).join('')); delete r[f]; }
    for (const f of ONES) { row.push(r[f] == null ? -1 : no(f, r[f])); delete r[f]; }
    row.push(p, es, y || 0, ed?.t || 0);
    if (Object.keys(r).length) row.push(r);
    return row;
  });
  for (const f of LISTS) if ((dict[f] || []).length > ABC.length) throw new Error(`${f}: more ids than letters`);
  return { dict, rows };
}

/** catOf: sub-category id -> category id. */
export function unpack({ dict, rows }, brandIds, catOf) {
  const seen = {}; for (const f of LISTS) seen[f] = new Map([['', NONE]]);
  const list = (f, s) => { let v = seen[f].get(s); if (!v) { v = Object.freeze([...s].map((ch) => dict[f][ABC.indexOf(ch)])); seen[f].set(s, v); } return v; };
  return rows.map((r) => {
    const s = dict.s[r[9]];
    const p = { id: r[0], b: brandIds[r[1]], n: r[2], k: r[3], c: catOf(s), s, g: list('g', r[4]), cl: list('cl', r[5]), mt: list('mt', r[6]), o: list('o', r[7]), m: list('m', r[8]), p: r[16], es: r[17], ed: { t: r[19] || '' } };
    if (r[10] >= 0) p.z = dict.z[r[10]];
    if (r[11] >= 0) p.lv = dict.lv[r[11]];
    if (r[12] >= 0) p.lg = dict.lg[r[12]];
    if (r[13] >= 0) p.se = dict.se[r[13]];
    if (r[14] >= 0) p.pt = dict.pt[r[14]];
    if (r[15] >= 0) p.pAt = dict.pAt[r[15]];
    if (r[18]) p.y = r[18];
    if (r[20]) Object.assign(p, r[20]);
    return p;
  });
}
export { COLS };
