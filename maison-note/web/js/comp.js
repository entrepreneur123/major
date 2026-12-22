// Shared view components (HTML strings). All data strings pass through esc().
import { icon } from './icons.js';
import { esc, won } from './ui.js';
import { BRAND, label, SUB } from './engine.js';
import { isWished } from './store.js';
import { PRICE_NOTE } from './data.js';
import { PHOTOS, LOGOS } from './media.js';

export const altOf = (p) => `${BRAND.get(p.b).n} ${p.k} 사진`;
/**
 * Product photo (licence-checked, see media.js). Two files per product: 450x540 for lists and
 * 900x1080 for the product page; srcset lets the WebView pick by screen density.
 * sizes: the CSS width the image takes, so the right file is chosen.
 */
export function pImg(p, cls = '', { sizes = '(min-width: 560px) 260px, 46vw', hero = false } = {}) {
  if (!PHOTOS[p.id]) return `<span class="${cls} noimg" role="img" aria-label="${esc(altOf(p))}"></span>`;
  const sm = `img/p/${p.id}@s.webp`; const lg = `img/p/${p.id}.webp`;
  return `<img class="${cls}" src="${hero ? lg : sm}" srcset="${sm} 450w, ${lg} 900w" sizes="${hero ? '(min-width: 560px) 560px, 100vw' : sizes}" alt="${esc(altOf(p))}" width="300" height="360" ${hero ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async">`;
}
/** Up to n items for a photo collage, background-removed photos first (they sit cleanly on the
 *  image ground); order within each group is kept. */
export function heroPicks(items, n = 3) {
  const cut = (p) => (PHOTOS[p.id]?.ch || '').includes('배경 제거');
  return [...items.filter(cut), ...items.filter((p) => !cut(p))].slice(0, n);
}
/** Photo credit line for the product page (TASL: author, licence, source, changes). */
export function photoCredit(p) {
  const c = PHOTOS[p.id];
  if (!c) return '';
  const lic = c.u ? `<a href="${esc(c.u)}" data-ext>${esc(c.l)}</a>` : esc(c.l);
  const src = c.s ? `<a href="${esc(c.s)}" data-ext>${c.met ? '메트로폴리탄 미술관' : '위키미디어 공용'}</a>` : '';
  const note = c.n ? `<p class="credit-note">${esc(c.n)}</p>` : '';
  return `${note}<p class="credit">사진 ${esc(c.a)} · ${lic}${src ? ` · ${src}` : ''} · ${esc(c.ch)}</p>`;
}

// Brand logotypes. Logos differ wildly in proportion (BVLGARI vs. the Rolex crown), so each is
// sized for equal visual area (h = sqrt(area / aspect)), then clamped to the slot.
const MARK = {
  card: { area: 1150, minH: 9, maxH: 17, maxW: 118 },
  row: { area: 800, minH: 8, maxH: 15, maxW: 104 },
  bar: { area: 1500, minH: 11, maxH: 20, maxW: 150 },
  list: { area: 2300, minH: 12, maxH: 28, maxW: 176 },
  pdp: { area: 2000, minH: 12, maxH: 26, maxW: 170 },
  hero: { area: 8200, minH: 26, maxH: 72, maxW: 250 },
};
export function bMark(b, size = 'card') {
  const L = LOGOS[b.id];
  if (!L) return `<span class="bm-t bm-t-${size}">${esc(b.n)}</span>`; // no free logo file: plain name
  const full = size === 'hero' || !L.wm;
  const ar = full ? L.ar : L.arw;
  const S = MARK[size] || MARK.card;
  let h = Math.min(S.maxH, Math.max(S.minH, Math.sqrt(S.area / ar)));
  let w = h * ar;
  if (w > S.maxW) { w = S.maxW; h = w / ar; }
  return `<img class="bm bm-${size}" src="img/brand/${full ? L.f : L.wm}" alt="${esc(b.n)}" style="width:${w.toFixed(1)}px;height:${h.toFixed(1)}px" decoding="async">`;
}

export const WORDMARK = '<img class="wm-img" src="img/mark/wordmark.svg" alt="MAISON NOTE" decoding="async">';
/** titleHtml: trusted markup (a brand logo) shown instead of the text title. */
export function topbar({ back = false, title = '', caps = false, home = false, right = '', titleHtml = '' } = {}) {
  const l = back ? `<button class="icon-btn" data-act="back" aria-label="뒤로">${icon('back')}</button>` : '';
  const mid = home ? `<h1 class="wordmark">${WORDMARK}</h1>`
    : titleHtml ? `<h1 class="title logo">${titleHtml}</h1>` : `<h1 class="title ${caps ? 'caps' : ''}">${esc(title)}</h1>`;
  return `<header class="topbar ${home ? 'home' : ''}"><div class="l">${l}</div>${mid}<div class="r">${right}</div></header>`;
}
export const searchBtn = () => `<a class="icon-btn" href="#/search" aria-label="검색">${icon('search')}</a>`;

export function wishBtn(p, cls = 'wish') {
  const on = isWished(p.id);
  return `<button class="${cls} ${on ? 'on' : ''}" data-wish="${esc(p.id)}" aria-pressed="${on}" aria-label="${esc(p.k)} 위시리스트${on ? '에서 빼기' : '에 담기'}">${icon('heart')}</button>`;
}

export function card(p, { rank } = {}) {
  const b = BRAND.get(p.b);
  return `<div class="card"><a href="#/p/${esc(p.id)}">
    <div class="ph">${pImg(p)}${rank ? `<span class="rankbadge">${rank}</span>` : ''}</div>
    <div class="info"><div class="brand">${bMark(b, 'card')}</div><div class="name">${esc(p.k)}</div><div class="price">${won(p.p)}</div><div class="lv">${esc(label('level', p.lv))}</div></div>
  </a>${wishBtn(p)}</div>`;
}
export const grid = (list) => `<div class="grid">${list.map((p) => card(p)).join('')}</div>`;
export const rail = (list) => `<div class="rail">${list.map((p) => card(p)).join('')}</div>`;

export function secHead(title, { sub = '', more = '', moreLabel = '전체보기' } = {}) {
  return `<div class="sec-head"><div><h2 class="h2">${esc(title)}</h2>${sub ? `<div class="meta sub">${esc(sub)}</div>` : ''}</div>${more ? `<a class="more" href="${esc(more)}">${esc(moreLabel)} ${icon('right')}</a>` : ''}</div>`;
}

export function indexRow(x) {
  const p = x.p; const b = BRAND.get(p.b);
  // Triangles are drawn as SVG: the bundled Pretendard subset has no ▲▼ glyphs.
  const tri = (up) => `<svg class="tri" viewBox="0 0 8 8" aria-hidden="true"><path d="${up ? 'M4 1.5 7.5 6.5H.5z' : 'M4 6.5 .5 1.5h7z'}"/></svg>`;
  const mv = x.move === 'new' ? '<span class="move new">NEW</span>'
    : x.move === 'up' ? `<span class="move up" aria-label="${x.delta}계단 상승">${tri(true)}${x.delta}</span>`
      : x.move === 'down' ? `<span class="move" aria-label="${x.delta}계단 하락">${tri(false)}${x.delta}</span>`
        : '<span class="move" aria-label="변동 없음">–</span>';
  return `<a class="irow" href="#/p/${esc(p.id)}"><div class="rk">${x.rank}</div>${pImg(p, '', { sizes: '64px' })}<div><div class="b">${bMark(b, 'row')}</div><div class="n">${esc(p.k)}</div><div class="pr">${won(p.p)}</div></div>${mv}</a>`;
}

export const subLabel = (p) => SUB.get(p.s)?.label ?? '';
export const priceNote = (text = PRICE_NOTE) => `<div class="price-note">${icon('info')}<span>${esc(text)}</span></div>`;

export function empty(text, { glyph = 'search', action = '' } = {}) {
  return `<div class="empty">${icon(glyph, 'glyph')}<div>${text}</div>${action}</div>`;
}

export function footer() {
  return `<footer class="foot"><p class="wordmark"><img class="lockup-img" src="img/mark/lockup.svg" alt="MAISON NOTE 메종 노트" width="200" height="41" loading="lazy" decoding="async"></p>
    <p>${esc(PRICE_NOTE)} 인덱스와 테마는 판매량이 아닌 메종 노트 자체 기준이에요.</p>
    <p>상품 사진은 자유 이용이 허락된 공개 사진(위키미디어 공용 등)을 출처와 함께 쓰고, 같은 모델의 다른 색상·연식일 수 있어요. 로고와 상표권은 각 브랜드에 있고, 메종 노트는 브랜드와 제휴 관계가 없어요.</p>
    <p><a class="link" href="#/info/about">서비스 안내</a> · <a class="link" href="#/info/credits">사진·로고 출처</a> · <a class="link" href="#/info/licenses">오픈소스 라이선스</a></p></footer>`;
}
