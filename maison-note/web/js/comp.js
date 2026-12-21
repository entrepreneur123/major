// Shared view components (HTML strings). All data strings pass through esc().
import { icon } from './icons.js';
import { artURI } from './art.js';
import { esc, won } from './ui.js';
import { BRAND, label, SUB } from './engine.js';
import { isWished } from './store.js';
import { PRICE_NOTE } from './data.js';

const IMG = new Map();
/** Product illustration as a data URI (cached: building SVG strings is the costly part). */
export function imgOf(p) {
  let u = IMG.get(p.id);
  if (!u) { u = artURI(p.art); IMG.set(p.id, u); }
  return u;
}
export const altOf = (p) => `${BRAND.get(p.b).n} ${p.k} 일러스트`;
export const pImg = (p, cls = '') => `<img class="${cls}" src="${imgOf(p)}" alt="${esc(altOf(p))}" width="300" height="360" decoding="async">`;

export function topbar({ back = false, title = '', caps = false, home = false, right = '' } = {}) {
  const l = back ? `<button class="icon-btn" data-act="back" aria-label="뒤로">${icon('back')}</button>` : '';
  const mid = home ? '<h1 class="wordmark">MAISON NOTE</h1>' : `<h1 class="title ${caps ? 'caps' : ''}">${esc(title)}</h1>`;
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
    <div class="info"><div class="brand">${esc(b.n)}</div><div class="name">${esc(p.k)}</div><div class="price">${won(p.p)}</div><div class="lv">${esc(label('level', p.lv))}</div></div>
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
  return `<a class="irow" href="#/p/${esc(p.id)}"><div class="rk">${x.rank}</div>${pImg(p)}<div><div class="b">${esc(b.n)}</div><div class="n">${esc(p.k)}</div><div class="pr">${won(p.p)}</div></div>${mv}</a>`;
}

export const subLabel = (p) => SUB.get(p.s)?.label ?? '';
export const priceNote = (text = PRICE_NOTE) => `<div class="price-note">${icon('info')}<span>${esc(text)}</span></div>`;

export function empty(text, { glyph = 'search', action = '' } = {}) {
  return `<div class="empty">${icon(glyph, 'glyph')}<div>${text}</div>${action}</div>`;
}

export function footer() {
  return `<footer class="foot"><p class="wordmark">MAISON NOTE</p>
    <p>${esc(PRICE_NOTE)} 인덱스와 테마는 판매량이 아닌 메종 노트 자체 기준이에요.</p>
    <p>상품 이미지는 실제 제품 사진이 아닌 일러스트예요. 각 상표권은 해당 브랜드에 있고, 메종 노트는 브랜드와 제휴 관계가 없어요.</p>
    <p><a class="link" href="#/info/about">서비스 안내</a> · <a class="link" href="#/info/licenses">오픈소스 라이선스</a></p></footer>`;
}
