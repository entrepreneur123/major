// What one pays when something is bought abroad and brought in: customs duty, the consumption tax on what is dear, the
// education tax on that, and VAT. An estimate with the general rates; sources and limits: views/info.js, page "tax".
// duty: basic rate. over: the individual consumption tax takes 20% of what lies above this amount (0 = it does not apply).
export const KINDS = [
  { id: 'bag', label: '가방·지갑', duty: 0.08, over: 2e6 },
  { id: 'clothing', label: '의류', duty: 0.13, over: 0 },
  { id: 'shoes', label: '신발', duty: 0.13, over: 0 },
  { id: 'jewelry', label: '주얼리', duty: 0.08, over: 5e6 },
  { id: 'watch', label: '시계', duty: 0.08, over: 2e6 },
  { id: 'scarf', label: '스카프·선글라스', duty: 0.08, over: 0 },
  { id: 'belt', label: '벨트·가죽장갑', duty: 0.13, over: 0 },
  { id: 'beauty', label: '향수·화장품', duty: 0.08, over: 0 },
];
const KIND = new Map(KINDS.map((k) => [k.id, k]));
// Our own sub-categories. Left out where the rate hangs on what we do not know (knitted or woven, fur, a tariff line we did not read).
const ACC = { scarf: 'scarf', twilly: 'scarf', hat: 'scarf', cap: 'scarf', beanie: 'scarf', sunglasses: 'scarf', glasses: 'scarf', tie: 'scarf', belt: 'belt', wallet: 'bag', cardholder: 'bag', pouch: 'bag' };
const BEAUTY = new Set(['perfume', 'niche', 'lip', 'base', 'eyecheek', 'nail', 'skincare', 'sun', 'bodycare']);
/** The kind of an item, or null when we cannot tell its rate. */
export function kindOf(p) {
  if (p.c === 'acc') return KIND.get(ACC[p.s]) || null;
  if (p.c === 'beauty') return BEAUTY.has(p.s) ? KIND.get('beauty') : null;
  if (p.s === 'shearling') return null; // fur has rates of its own
  return ['bag', 'clothing', 'shoes', 'jewelry', 'watch'].includes(p.c) ? KIND.get(p.c) : null;
}
export const kindById = (id) => KIND.get(id) || null;

const cut = (n) => Math.floor(n / 10) * 10; // taxes are asked for in tens of won
/** Up to this price (without shipping, in dollars) a parcel for one's own use comes in free of duty and tax. */
export const FREE = { USD: 200, other: 150 };
/**
 * price, ship: in won. dollars: the price in dollars. fromUS: sent from the United States.
 * Returns { free, duty, special, edu, vat, tax, total }.
 */
export function landed(kind, { price, ship = 0, dollars, fromUS = false }) {
  if (dollars <= (fromUS ? FREE.USD : FREE.other)) return { free: true, duty: 0, special: 0, edu: 0, vat: 0, tax: 0, total: price + ship };
  const base = price + ship; const duty = cut(base * kind.duty);
  const special = kind.over ? cut(Math.max(0, base + duty - kind.over) * 0.2) : 0; const edu = cut(special * 0.3);
  const vat = cut((base + duty + special + edu) * 0.1); const tax = duty + special + edu + vat;
  return { free: false, duty, special, edu, vat, tax, total: base + tax };
}
