// Can it be had, in which sizes, for about how much, and where: the part of an item's page people act on.
import { SHOPS_OF, onGrow } from './data.js';
import { itemsOf, SUB, CAT } from './engine.js';
import { itemLinks, isOfficial } from './links.js';
import { priceShort } from './grade.js';
import { LANG } from './i18n.js';
import { esc } from './ui.js';

// Department stores and shops that list the brand (tools/data/catalog/shops.json: read from their public lists of brands).
// f: what they sell. No shop that sells alcohol, no second-hand seller, no shop we earn from.
const MART = {
  moda: ['모다 오페란디', '미국 편집숍', 'f'], fwrd: ['FWRD', '미국 편집숍', 'f'], shopbop: ['샵밥', '미국 편집숍', 'f'], end: ['END. 남성', '영국 편집숍', 'fM'], end2: ['END. 여성', '영국 편집숍', 'fW'],
  liberty: ['리버티', '영국 백화점', 'fbh'], breuninger: ['브로이닝거', '독일 백화점', 'fbw'],
  cult: ['컬트 뷰티', '영국 뷰티숍', 'b'], spacenk: ['스페이스 NK', '영국 뷰티숍', 'b'], bluemercury: ['블루머큐리', '미국 뷰티숍', 'b'], mecca: ['메카', '호주 뷰티숍', 'b'],
};
const FIELD = { clothing: 'f', bag: 'f', shoes: 'f', acc: 'f', jewelry: 'f', beauty: 'b', home: 'h', watch: 'w' };

/** Shops for this item: those that carry its brand, sell its kind of thing, and where that kind is not a side line of the brand. */
function marts(p) {
  const f = FIELD[p.c]; const own = itemsOf(p.b);
  if (!f || own.filter((q) => q.c === p.c).length < own.length * 0.15) return [];
  return (SHOPS_OF[p.b] || []).map(([k, url]) => ({ m: MART[k], url })).filter(({ m }) => m && m[2].includes(f) && !(/M/.test(m[2]) && !p.g.some((g) => g !== 'W')) && !(/W/.test(m[2]) && !p.g.some((g) => g !== 'M')))
    .map(({ m, url }) => ({ t: m[0], d: m[1], url }));
}
/** A search on the map people use: the brand's stores nearby. */
const mapUrl = (b) => (LANG === 'ko' ? `https://map.naver.com/p/search/${encodeURIComponent(`${b.k} 매장`)}` : `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(`${b.n} store`)}`);

/** Houses that show their prices online but sell in stores only. */
const STORES_ONLY = new Set(['patek-philippe', 'rolex', 'audemars-piguet', 'a-lange-soehne', 'richard-mille', 'fp-journe', 'tudor']);

const row = (x) => `<a href="${esc(x.url)}" data-ext><b>${esc(x.t)}</b><span>${esc(x.d)}</span></a>`;
/** "살 수 있는 곳": the item's page at the brand, shops that carry the brand, stores nearby. */
export function whereToBuy(p, b) {
  if (p.end || p.c === 'drink') return '';
  const links = itemLinks(p, b); const own = p.src && isOfficial(p.src, b); const won = /한국/.test(p.pSrc || '');
  const list = [
    ...links.filter((x) => (own ? x.kind === 'official' : x.kind === 'home')).slice(0, 1).map((x) => ({ t: own ? (STORES_ONLY.has(p.b) ? '공식 사이트' : '공식 온라인몰') : '공식 홈페이지', d: own ? (won ? '이 상품 · 원화 가격' : '이 상품') : '첫 화면', url: x.url })),
    ...links.filter((x) => x.kind === 'shop').map((x) => ({ t: x.t.replace(/에서 보기$/, ''), d: '이 상품', url: x.url })),
    ...marts(p),
  ];
  const near = { t: '가까운 매장 찾기', d: '지도에서 검색', url: mapUrl(b) }; const top = list.length > 5 ? 4 : 5; const rest = list.slice(top);
  return `<section class="buy"><h2>살 수 있는 곳</h2><div class="shl">${list.slice(0, top).map(row).join('')}${rest.length ? `<details><summary>${rest.length}곳 더 보기</summary>${rest.map(row).join('')}</details>` : ''}${row(near)}</div></section>`;
}

/** Sizes the brand's own shop listed on the day we looked: those sold out are struck through. st: ['S', 'M', '!L']. */
export function sizeRow(p) {
  if (!p.st?.length) return '';
  const left = p.st.filter((x) => x[0] !== '!').length;
  return `<p class="cols-h">사이즈<b>${p.st.length}개 중 ${left}개 재고 있음</b></p><ul class="szs">${p.st.map((x) => (x[0] === '!' ? `<li class="no"><s>${esc(x.slice(1))}</s><span class="sr-only">품절</span></li>` : `<li>${esc(x)}</li>`)).join('')}</ul>`;
}

// ---- price range of an item without a checked price: what the brand asks for the same kind of thing
let spans = new Map(); onGrow(() => { spans = new Map(); });
/** { lo, hi, n, what } from the checked prices of the same brand and type (three or more), else of its category; or null. */
export function priceSpan(p) {
  const by = (k) => {
    const key = `${p.b} ${p[k]}`;
    if (!spans.has(key)) {
      const v = itemsOf(p.b).filter((q) => q[k] === p[k] && !q.np && !q.end && q.p > 0).map((q) => q.p).sort((x, y) => x - y);
      const cut = v.length >= 10 ? Math.floor(v.length / 10) : 0; // leaves out the few far off the rest
      spans.set(key, v.length >= 3 ? { lo: v[cut], hi: v[v.length - 1 - cut], n: v.length } : null);
    }
    return spans.get(key);
  };
  const s = by('s'); if (s) return { ...s, what: SUB.get(p.s)?.label };
  const c = by('c'); return c && c.n >= 5 ? { ...c, what: CAT.get(p.c).label } : null;
}
/** One line for it: "이 브랜드 토트백 정가 180만–420만 원". */
export const spanText = (p) => { const x = priceSpan(p); return x ? `이 브랜드 ${x.what} 정가 ${priceShort(x.lo)}–${priceShort(x.hi)} 원` : ''; };
