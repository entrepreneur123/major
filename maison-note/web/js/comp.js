// Shared view components (HTML strings). All data strings pass through esc().
import { icon } from './icons.js';
import { esc, won } from './ui.js';
import { BRAND, label, SUB, bandOf, valsOf, optLabel, gradeOf } from './engine.js';
import { isWished, wishCount } from './store.js';
import { PRICE_NOTE, TAX } from './data.js';
import { PHOTOS, LOGOS, MORE, LOOKS } from './media.js';

export const altOf = (p) => `${BRAND.get(p.b).n} ${p.k} 사진`;
/** Price text: the checked list price, or only the estimated band when we could not check it. */
export const priceText = (p) => (p.np ? '가격 미확인' : p.pAt ? won(p.p) : `${bandOf(p).label}${/이하|이상/.test(bandOf(p).label) ? '' : '대'}`);
/** Was the price checked more than 90 days ago? pAt is "2026.12.22 확인" or "2026.01 보도" (then: end of that month). */
export function oldPrice(p, now = Date.now()) {
  const m = /^(\d{4})\.(\d{2})(?:\.(\d{2}))?/.exec(p.pAt || '');
  return Boolean(m) && now - new Date(+m[1], m[3] ? m[2] - 1 : +m[2], m[3] ? +m[3] : 0).getTime() > 90 * 864e5;
}
export const priceHTML = (p) => (p.np ? '<span class="np">가격 미확인</span>' : p.pAt ? `<b>${won(p.p)}</b>` : `${esc(priceText(p))} <i>추정</i>`);
/** Colours the item comes in, as small dots (logo tiles only: photos show the colour themselves). */
const COLOR = new Map(TAX.color.map((c) => [c.id, c.hex]));
const dots = (p) => { const l = (p.cl || []).filter((x) => COLOR.has(x)).slice(0, 4); return l.length ? `<span class="dots">${l.map((x) => `<i style="background:${COLOR.get(x) === 'multi' ? 'conic-gradient(#A3262A,#C9A764,#41594A,#2F3D56,#E3C1B9,#A3262A)' : COLOR.get(x)}"></i>`).join('')}</span>` : ''; };
/**
 * Product photo (licence-checked, see media.js). Two files per product: 450x540 for lists and
 * 900x1080 for the product page; srcset lets the WebView pick by screen density.
 * sizes: the CSS width the image takes, so the right file is chosen.
 * Items without a usable photo get a quiet tile with the brand's own logo (never a drawing):
 * tile 'card' (lists), 'thumb' (small rows) or 'hero' (product page).
 */
export function pImg(p, cls = '', { sizes = '(min-width: 560px) 260px, 46vw', hero = false, tile = '' } = {}) {
  if (!PHOTOS[p.id]) {
    const t = tile || (hero ? 'hero' : /^\d\dpx$/.test(sizes) ? 'thumb' : 'card');
    return `<span class="nop nop-${t} ${cls}" role="img" aria-label="${esc(`${BRAND.get(p.b).n} ${p.k}, 사진 준비 중`)}"><span class="nop-m">${bMark(BRAND.get(p.b), t === 'hero' ? 'tileL' : t === 'thumb' ? 'thumb' : 'tile')}</span>${t === 'thumb' ? '' : `<span class="nop-s">${esc(SUB.get(p.s)?.label ?? '')}${dots(p)}</span>`}</span>`;
  }
  const sm = `img/p/${p.id}@s.webp`; const lg = `img/p/${p.id}.webp`;
  return `<img class="${cls}" src="${hero ? lg : sm}" srcset="${sm} 450w, ${lg} 900w" sizes="${hero ? '(min-width: 560px) 560px, 100vw' : sizes}" alt="${esc(altOf(p))}" width="300" height="360" ${hero ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async">`;
}
/** Up to n items for a photo collage: background-removed photos first (they sit cleanly on the
 *  image ground), then other photos, then logo tiles; order within each group is kept. */
export function heroPicks(items, n = 3) {
  const cut = (p) => (PHOTOS[p.id]?.ch || '').includes('배경 제거');
  const has = items.filter((p) => PHOTOS[p.id]);
  return [...has.filter(cut), ...has.filter((p) => !cut(p)), ...items.filter((p) => !PHOTOS[p.id])].slice(0, n);
}
/** All photos of an item: [{ k: file id, v: what it shows, ...credit }], the main one first. */
export const shots = (p) => (PHOTOS[p.id] ? [{ k: p.id, ...PHOTOS[p.id] }, ...(MORE[p.id] || [])] : []);
/** Share-alike: our edited version of a BY-SA photo is offered under the same licence. */
export const sa = (c) => (/BY-SA/i.test(c.l) ? ' (고친 사진도 같은 라이선스)' : '');
/** Photo credit line for the product page (TASL: author, licence, source, changes). */
export function photoCredit(p, i = 0) {
  const c = shots(p)[i];
  if (!c) return '';
  const lic = c.u ? `<a href="${esc(c.u)}" data-ext>${esc(c.l)}</a>` : esc(c.l);
  const src = c.s ? `<a href="${esc(c.s)}" data-ext>${c.met ? '메트로폴리탄 미술관' : '위키미디어 공용'}</a>` : '';
  const note = c.n ? `<p class="credit-note">${esc(c.n)}</p>` : '';
  return `${note}<p class="credit">사진 ${esc(c.a)} · ${lic}${src ? ` · ${src}` : ''} · ${esc(c.ch)}${sa(c)}</p>`;
}
/** Product page photos: one, or a swipeable row with thumbnails naming the angle or colour. */
export function gallery(p) {
  const list = shots(p);
  if (list.length < 2) return `<div class="pdp-stage">${pImg(p, '', { hero: true })}</div>`;
  const alt = (c, i) => `${altOf(p)} ${i + 1}/${list.length}${c.v ? `, ${c.v}` : ''}`;
  return `<div class="pdp-stage many"><div class="gtrack" data-gt tabindex="0" role="group" aria-label="상품 사진 ${list.length}장">${list.map((c, i) => `<img src="img/p/${c.k}.webp" alt="${esc(alt(c, i))}" width="300" height="360" ${i ? 'loading="lazy"' : 'fetchpriority="high"'} decoding="async">`).join('')}</div><span class="gcount" data-gc>1/${list.length}</span></div>
    <div class="gthumbs" data-gn>${list.map((c, i) => `<button class="${i ? '' : 'on'}" data-gi="${i}" aria-label="${esc(c.v || `사진 ${i + 1}`)} 보기"><img src="img/p/${c.k}@s.webp" alt="" width="56" height="67" loading="lazy" decoding="async"><span>${esc(c.v || `사진 ${i + 1}`)}</span></button>`).join('')}</div>`;
}
export function mountGallery(root, p) {
  const track = root.querySelector('[data-gt]');
  if (!track) return () => {};
  const n = track.children.length; let at = 0; let raf = 0;
  const show = (i) => {
    if (i === at || i < 0 || i >= n) return;
    at = i;
    root.querySelector('[data-gc]').textContent = `${i + 1}/${n}`;
    root.querySelectorAll('[data-gi]').forEach((b, j) => b.classList.toggle('on', j === i));
    root.querySelector('[data-credit]').innerHTML = photoCredit(p, i); // each photo has its own author and licence
  };
  const onScroll = () => { cancelAnimationFrame(raf); raf = requestAnimationFrame(() => show(Math.round(track.scrollLeft / track.clientWidth))); };
  const onClick = (e) => { const b = e.target.closest('[data-gi]'); if (b) track.scrollTo({ left: Number(b.dataset.gi) * track.clientWidth, behavior: 'smooth' }); };
  track.addEventListener('scroll', onScroll, { passive: true });
  root.addEventListener('click', onClick);
  return () => { cancelAnimationFrame(raf); root.removeEventListener('click', onClick); };
}

/**
 * "이렇게 입어요": licence-checked photos of a garment type being worn. They show no brand and no face,
 * and say so. A picture made with AI (ai: 1) carries its label on the picture itself.
 */
export const looksOf = (sid) => LOOKS.filter((x) => x.t.includes(sid)).sort((x, y) => x.t.indexOf(sid) - y.t.indexOf(sid));
export function lookRow(list) {
  if (!list.length) return '';
  const ai = list.some((x) => x.ai);
  return `<div class="looks">${list.map((x) => `<figure><div class="lkp"><img src="img/look/${x.k}.webp" alt="${esc(x.v)}" width="300" height="360" loading="lazy" decoding="async">${x.ai ? '<span class="ai-m">AI 이미지 · 가상인물</span>' : ''}</div><figcaption>${esc(x.v)}</figcaption></figure>`).join('')}</div>
    <p class="cnote lknote">${ai ? 'AI로 만든 이미지가 있어요. 실제 인물이 아니고, 모양과 색이 실제 제품과 다를 수 있어요. ' : ''}입는 모습을 보여 주는 무료 공개 사진이에요. 특정 브랜드의 상품이 아니에요. <a class="link" href="#/info/credits">사진 출처</a></p>`;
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
  tile: { area: 3000, minH: 14, maxH: 46, maxW: 122 },
  tileL: { area: 7600, minH: 24, maxH: 90, maxW: 230 },
  thumb: { area: 480, minH: 6, maxH: 22, maxW: 46 },
  wall: { area: 1750, minH: 11, maxH: 34, maxW: 92 },
};
export function bMark(b, size = 'card') {
  const L = LOGOS[b.id];
  if (!L) { // no free logo file: plain name (in small tiles sized so the longest word stays whole)
    const long = size === 'thumb' ? Math.max(...b.n.split(/[\s-]+/).map((w) => w.length)) : 0;
    return `<span class="bm-t bm-t-${size}"${long > 6 ? ` style="font-size:${Math.max(4.5, 46 / long).toFixed(1)}px"` : ''}>${esc(b.n)}</span>`;
  }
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
/** Right side of the top bar: search and the wish list (with its count). */
export const wishLink = () => { const n = wishCount(); return `<a class="icon-btn" href="#/wish" data-wishlink aria-label="위시리스트${n ? `, ${n}개` : ''}">${icon('heart')}${n ? `<i class="dot">${n > 99 ? '99+' : n}</i>` : ''}</a>`; };
export const searchBtn = ({ wish = true } = {}) => `<a class="icon-btn" href="#/search" aria-label="검색">${icon('search')}</a>${wish ? wishLink() : ''}`;

export function wishBtn(p, cls = 'wish') {
  const on = isWished(p.id);
  return `<button class="${cls} ${on ? 'on' : ''}" data-wish="${esc(p.id)}" aria-pressed="${on}" aria-label="${esc(p.k)} 위시리스트${on ? '에서 빼기' : '에 담기'}">${icon('heart')}</button>`;
}

export function card(p, { rank, note = '' } = {}) {
  const b = BRAND.get(p.b);
  const has = Boolean(PHOTOS[p.id]); // the logo tile already names the brand: show the Korean name instead
  return `<div class="card"><a href="#/p/${esc(p.id)}">
    <div class="ph">${pImg(p)}${rank ? `<span class="rankbadge">${rank}</span>` : ''}</div>
    <div class="info"><div class="brand">${has ? bMark(b, 'card') : `<span class="bk">${esc(b.k)}</span>`}</div><div class="name">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div><div class="lv">${note ? esc(note) : `${esc(SUB.get(p.s)?.label ?? '')}${gradeOf(p) ? ` · ${esc(label('grade', gradeOf(p).id))}` : ''}`}</div></div>
  </a>${wishBtn(p)}</div>`;
}
/** Dense row for the list view: small image, name, price and the main tags. */
export function listRow(p) {
  const b = BRAND.get(p.b); const has = Boolean(PHOTOS[p.id]);
  const tags = [...p.m.slice(0, 2).map((x) => label('mood', x)), ...p.o.slice(0, 1).map((x) => label('occasion', x))];
  return `<div class="lrow"><a href="#/p/${esc(p.id)}">${pImg(p, '', { sizes: '84px', tile: 'thumb' })}<div class="li"><div class="b">${has ? bMark(b, 'row') : `<span class="bk">${esc(b.k)}</span>`}</div><div class="n">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div><div class="tg">${esc([SUB.get(p.s)?.label, label('grade', gradeOf(p)?.id), ...tags].filter(Boolean).join(' · '))}</div></div></a>${wishBtn(p)}</div>`;
}

// ------------------------------------------------------------------ long lists
// A grid shows PAGE items and adds more as the reader nears its end. Lists are kept here by key;
// the marker element after the grid says which list continues. Wired once in app.js (growGrids).
const PAGE = 24;
const LISTS = new Map();
let listSeq = 0;
function paged(list, mode) {
  const draw = mode === 'list' ? listRow : card;
  const wrap = mode === 'list' ? 'llist' : 'grid';
  const first = `<div class="${wrap}">${list.slice(0, PAGE).map((p) => draw(p)).join('')}</div>`;
  if (list.length <= PAGE) return first;
  const key = String(++listSeq);
  LISTS.set(key, { list, at: PAGE, draw });
  if (LISTS.size > 40) LISTS.delete(LISTS.keys().next().value);
  return `${first}<div class="grow" data-grow="${key}" aria-hidden="true"></div>`;
}
export const grid = (list, mode = 'grid') => paged(list, mode);
/** One brand's items: with few photos a grid is the same logo over and over, so use dense rows. */
export const autoGrid = (list) => paged(list, list.filter((p) => PHOTOS[p.id]).length >= list.length * 0.4 ? 'grid' : 'list');
/** Adds the next page of any list whose end is within `reach` px of the viewport. Returns true if one grew. */
export function growGrids(root = document, reach = 1400) {
  let grew = false;
  root.querySelectorAll('[data-grow]').forEach((el) => {
    const r = el.getBoundingClientRect();
    if (r.top - window.innerHeight > reach) return;
    const st = LISTS.get(el.dataset.grow);
    const host = el.previousElementSibling;
    if (!st || !host) { el.remove(); return; }
    host.insertAdjacentHTML('beforeend', st.list.slice(st.at, st.at + PAGE).map((p) => st.draw(p)).join(''));
    st.at += PAGE; grew = true;
    if (st.at >= st.list.length) { LISTS.delete(el.dataset.grow); el.remove(); }
  });
  return grew;
}

export const rail = (list, opts = {}) => `<div class="rail">${list.map((p) => card(p, opts.note ? { note: opts.note(p) } : {})).join('')}</div>`;

/** Trend tags of an item (at most n). */
export const trendTags = (p, n = 3) => valsOf(p).tr.slice(0, n).map((id) => ({ id, label: optLabel('tr', id) }));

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
  return `<a class="irow" href="#/p/${esc(p.id)}"><div class="rk">${x.rank}</div>${pImg(p, '', { sizes: '64px' })}<div><div class="b">${PHOTOS[p.id] ? bMark(b, 'row') : `<span class="bk">${esc(b.k)}</span>`}</div><div class="n">${esc(p.k)}</div><div class="pr">${priceHTML(p)}</div></div>${mv}</a>`;
}

export const subLabel = (p) => SUB.get(p.s)?.label ?? '';
export const priceNote = (text = PRICE_NOTE) => `<div class="price-note">${icon('info')}<span>${esc(text)}</span></div>`;

export function empty(text, { glyph = 'search', action = '' } = {}) {
  return `<div class="empty">${icon(glyph, 'glyph')}<div>${text}</div>${action}</div>`;
}

export function footer() {
  return `<footer class="foot"><p class="wordmark"><img class="lockup-img" src="img/mark/lockup.svg" alt="MAISON NOTE 메종 노트" width="200" height="41" loading="lazy" decoding="async"></p>
    <p>${esc(PRICE_NOTE)} 인덱스와 테마는 판매량이 아닌 메종 노트 자체 기준이에요.</p>
    <p>상품 사진은 자유 이용이 허락된 공개 사진만 출처와 함께 쓰고, 없으면 브랜드 로고로 대신해요. 로고와 상표권은 각 브랜드에 있고, 메종 노트는 브랜드와 제휴 관계가 없어요.</p>
    <p><a class="link" href="#/info/about">서비스 안내</a> · <a class="link" href="#/info/credits">사진·로고 출처</a> · <a class="link" href="#/info/licenses">오픈소스 라이선스</a></p></footer>`;
}
