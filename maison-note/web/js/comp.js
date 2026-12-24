// Shared view components (HTML strings). All data strings pass through esc().
import { icon } from './icons.js';
import { esc, won } from './ui.js';
import { BRAND, CAT, PROD, SUB, STRONG, endWord, label, offerOf } from './engine.js';
import { isWished, isLoved, wishCount } from './store.js';
import { TAX, OFFICIAL, OFF_MORE, FREE, SIB, ownPhoto, hasPhoto, showsPhoto } from './data.js';
import { PHOTOS, LOGOS, MORE } from './media.js';
import { FACES } from './faces.js';
import { OFF, offOne, offSrc } from './official.js';
import { LANG, inLang } from './i18n.js';

const COLOR = new Map(TAX.color.map((c) => [c.id, c.hex]));

export const altOf = (p) => `${BRAND.get(p.b).n} ${p.k} 사진`;
/** Money of the brand's site abroad, the way Korean papers write it: 2,455달러. */
const UNIT = { USD: '달러', EUR: '유로', GBP: '파운드', CAD: '캐나다달러', AUD: '호주달러', AED: '디르함', CNY: '위안', JPY: '엔', CHF: '프랑', HKD: '홍콩달러', DKK: '덴마크크로네', SEK: '스웨덴크로나', INR: '루피', ZAR: '랜드', NZD: '뉴질랜드달러', SGD: '싱가포르달러' };
export const money = (n, cur) => (cur === 'KRW' ? won(n) : `${n.toLocaleString('ko-KR')}${UNIT[cur]}`);
export const abroad = (p) => money(p.fp[0], p.fp[1]);
/** An amount in won, rounded: "약 327만원". */
export const nearly = (n) => `약 ${n >= 1e6 ? `${Math.round(n / 1e4).toLocaleString('ko-KR')}만원` : `${(Math.round(n / 1e3) / 10).toLocaleString('ko-KR')}만원`}`;
export const about = (p) => nearly(p.p);
/** No list price: the house does not publish one (np 2), or we did not find it (np 1). */
const noPrice = (p) => (p.np === 2 ? '가격 문의' : '가격 미확인');
/** Price text: the checked list price, or that we have none. */
export const priceText = (p) => (p.end && !p.pAt ? endWord(p) : p.np ? noPrice(p) : p.fp ? about(p) : won(p.p));
/** Was the price checked more than 90 days ago? pAt is "2026.12.22 확인" or "2026.01 보도" (then: end of that month). */
export function oldPrice(p, now = Date.now()) {
  const m = /^(\d{4})\.(\d{2})(?:\.(\d{2}))?/.exec(p.pAt || '');
  return Boolean(m) && now - new Date(+m[1], m[3] ? m[2] - 1 : +m[2], m[3] ? +m[3] : 0).getTime() > 90 * 864e5;
}
/** The sale price behind the rate, under the struck list price. */
/** "1월 9일까지": the last day of a sale, where the shop itself names it. */
export const tillWord = (o) => (o.end ? `${Number(o.end.slice(5, 7))}월 ${Number(o.end.slice(8))}일까지` : '');
const offerHTML = (o) => { const f = (n, w) => (o.cur === 'KRW' ? won(n) : nearly(w)); return `<s><span class="sr-only">정가</span> ${f(o.was, o.wasWon)}</s><span class="nowp"><em class="offp">${o.off}%</em> <b>${f(o.now, o.won)}</b></span>${o.cur === 'KRW' ? '' : ` <i>${money(o.now, o.cur)}</i>`}${o.end ? ` <span class="till">${tillWord(o)}</span>` : ''}`; };
export const priceHTML = (p) => (offerOf(p) ? offerHTML(offerOf(p)) : listHTML(p));
const listHTML = (p) => `${p.end && !p.pAt ? `<span class="np">${endWord(p)}</span>` : p.np ? `<span class="np">${noPrice(p)}</span>` : p.fp ? `<b>${about(p)}</b> <i>${abroad(p)}</i>` : `<b>${won(p.p)}</b>`}${p.lim && !p.end ? ' <em class="lim">한정</em>' : ''}`;

// ------------------------------------------------------------------ pictures
const isCut = (id) => (PHOTOS[id]?.ch || '').includes('배경 제거'); // these files are transparent (tools/photos/alpha.py)
/**
 * The brand's own pictures of an item: [{ u: address, f: how it is shown (tools/photos/official.cjs), v: colour or angle }].
 * They are never copied: the picture its page offers to link previews is shown from the brand's own site and leads there.
 * Switched by OFFICIAL in data.js.
 */
export const officialShots = (p) => { const l = OFF[p.id] ? [offOne(OFF[p.id]), ...(OFF_MORE[p.id] || []).map(offOne)] : []; return OFFICIAL ? l : l.filter((x) => x.free); }; // freely licensed ones are no brand's
/** The brand's logo on the picture ground: stands where there is no picture (yet). */
const tileOf = (b, t) => `<span class="ptile">${bMark(b, t === 'thumb' ? 'thumb' : t === 'hero' ? 'hero' : 'tile')}</span>`;
/** Our own licensed photo stands first only where the house shows none; it steps in when the house's picture does not load. */
const ownFirst = (p) => { if (!ownPhoto(p)) return false; const o = officialShots(p)[0]; return !o || o.free || (!o.f && isCut(p.id)); }; // (or shows it on a busy ground, and ours is a clean cut-out)
const offPic = (o, p, t, cls, { alt, lazy = true }) => `<span class="pl pl-${t} off ${o.f ? 'fit' : ''} ${o.f === 1 ? 'mel' : ''} ${cls}"${o.f && o.f !== 1 ? ` style="background:#${o.f}"` : ''}>${tileOf(BRAND.get(p.b), t)}<img src="${esc(offSrc(o.u, t === 'hero' ? 1100 : t === 'thumb' ? 240 : 540))}" alt="${esc(alt)}" width="300" height="360" referrerpolicy="no-referrer" ${lazy ? 'loading="lazy"' : 'fetchpriority="high"'} decoding="async" data-off${ownPhoto(p) ? ` data-own="${p.id}"` : ''}></span>`;
/** What the picture of the same model shows otherwise than the item: "다른 소재", "다른 크기". */
const sibWord = (p) => ({ m: '다른 소재', c: '다른 색', s: '다른 크기', v: '다른 버전' }[SIB[p.id][1]] || '다른 소재·크기');
/**
 * Picture of a product: a licence-checked photo (media.js; 450x540 for lists, 900x1080 for the product page), else the
 * preview picture of the brand's page, else the brand's logo.
 * sizes: the CSS width the image takes, so the right file is chosen; tile: 'card', 'thumb' (small rows) or 'hero'.
 */
export function pImg(p, cls = '', { sizes = '(min-width: 560px) 260px, 46vw', hero = false, tile = '' } = {}) {
  const t = tile || (hero ? 'hero' : /^\d\dpx$/.test(sizes) ? 'thumb' : 'card');
  if (!ownFirst(p)) {
    const o = officialShots(p)[0];
    if (o) return offPic(o, p, t, cls, { alt: altOf(p), lazy: !hero });
    const q = SIB[p.id] && PROD.get(SIB[p.id][0]);
    if (q) return pImg(q, cls, { sizes, hero, tile }).replace(/<\/span>$/, `${t !== 'card' ? '' : `<em class="sibn">${sibWord(p)} 사진</em>`}</span>`);
    return `<span class="pl pl-${t} ${cls}" role="img" aria-label="${esc(`${BRAND.get(p.b).n} ${p.k}, 사진 준비 중`)}">${tileOf(BRAND.get(p.b), t)}</span>`;
  }
  const sm = `img/p/${p.id}@s.webp`; const lg = `img/p/${p.id}.webp`;
  return `<span class="pl pl-${t} ${isCut(p.id) ? 'cut' : 'full'} ${cls}"><img src="${hero ? lg : sm}" srcset="${sm} 450w, ${lg} 900w" sizes="${hero ? '(min-width: 560px) 560px, 100vw' : sizes}" alt="${esc(altOf(p))}" width="300" height="360" ${hero ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async"></span>`;
}
/** Called once by app.js: an official picture appears when it has loaded; if it does not, the logo stays. */
export function watchPictures(root = document) {
  root.addEventListener('load', (e) => {
    const m = e.target; if (m.dataset?.off === undefined) return;
    const box = m.parentElement;
    // On the product page a brand's picture is never cut: its frame takes the picture's own shape when that is close to it. A car's frame is wide.
    const r = m.naturalWidth / m.naturalHeight; const wide = box.closest('.pdp-stage.wide');
    if (box.classList.contains('pl-hero') && !box.closest('.many') && (wide ? r > 1.1 && r < 2.3 : r > 0.69 && r < 0.93)) box.style.aspectRatio = String(r);
    box.classList.add('ok');
  }, true);
  root.addEventListener('error', (e) => {
    if (e.target.dataset?.off === undefined) return;
    const m = e.target; const box = m.parentElement;
    if (m.dataset.own && !(box.closest('.many') && box.previousElementSibling) && !box.closest('.gthumbs [data-gi]:not([data-gi="0"])')) { // our own photo instead (once in a gallery)
      const id = m.dataset.own; m.removeAttribute('data-off'); m.removeAttribute('data-own'); box.classList.remove('off', 'fit', 'mel'); box.classList.add(isCut(id) ? 'cut' : 'full'); box.removeAttribute('style'); box.querySelector('.ptile')?.remove();
      m.src = `img/p/${id}${box.classList.contains('pl-hero') ? '' : '@s'}.webp`; return;
    }
    box.setAttribute('role', 'img'); box.setAttribute('aria-label', e.target.alt); e.target.remove();
  }, true);
}
/** Head picture of a theme or guide page: three items side by side. */
export const cover = (list) => (list.length > 2 ? `<div class="cover"><div class="covp">${list.slice(0, 3).map((p) => pImg(p, '', { sizes: '33vw' })).join('')}</div></div>` : '');
/** Up to n items for a row of pictures: those that sit cleanly on the ground first, then other pictures, then the rest. */
export function heroPicks(items, n = 3) {
  const cut = (p) => (ownFirst(p) ? isCut(p.id) : officialShots(p)[0]?.f);
  const has = items.filter(hasPhoto);
  return [...has.filter(cut), ...has.filter((p) => !cut(p)), ...items.filter((p) => !hasPhoto(p))].slice(0, n);
}
/** All photos of an item: [{ k: file id, v: what it shows, ...credit }], the main one first. */
export const shots = (p) => (PHOTOS[p.id] ? [{ k: p.id, ...PHOTOS[p.id] }, ...(MORE[p.id] || [])] : []);
/** Share-alike: our edited version of a BY-SA photo is offered under the same licence. */
export const sa = (c) => (/BY-SA/i.test(c.l) ? ' (고친 사진도 같은 라이선스)' : '');
const creditSrc = (c) => (c.s ? `<a href="${esc(c.s)}" data-ext>${c.met ? '메트로폴리탄 미술관' : '위키미디어 공용'}</a>` : '');
const creditLic = (c) => (c.u ? `<a href="${esc(c.u)}" data-ext>${esc(c.l)}</a>` : esc(c.l));
/** One line under the photo, only when it shows another version than the item. Who took it stands in the last closed row. */
export function photoNote(p, i = 0) {
  const c = allShots(p)[i];
  if (!c && SIB[p.id]) return `<p class="credit">${`같은 모델의 ${sibWord(p)} 사진이에요.`}</p>`;
  return c?.n ? `<p class="credit">${esc(c.n)}</p>` : '';
}
/** Full credits (author, licence, source, changes) of every photo of the item. */
const freeCredit = (p) => { const c = FREE[p.id]; return c ? `<p class="credit-f">${esc(c[0])} · ${c[2] ? `<a href="${esc(c[2])}" data-ext>${esc(c[1])}</a>` : esc(c[1])} · <a href="${esc(c[3])}" data-ext>위키미디어 공용</a></p>` : ''; };
export const creditList = (p) => freeCredit(p) + shots(p).map((c) => `<p class="credit-f">${c.v ? `<b>${esc(c.v)}</b> ` : ''}${esc(c.a)} · ${creditLic(c)}${c.s ? ` · ${creditSrc(c)}` : ''} · ${esc(c.ch)}${sa(c)}${c.n ? `<br>${esc(c.n)}` : ''}</p>`).join('');
/** A closed row at the bottom of a page: secondary information stays out of sight until it is asked for. */
export const fold = (title, body, value = '') => (body ? `<details class="fold"><summary><span>${esc(title)}</span>${value ? `<em>${esc(value)}</em>` : ''}</summary><div class="fold-b">${body}</div></details>` : '');

/** Where the facts of a screen come from: a closed row at its very bottom. list: [{ t or pub, url, date }]; one row a page. */
export const srcFold = (list) => {
  const seen = new Set(); const rows = list.filter((s) => s && !seen.has(s.url || s.t) && seen.add(s.url || s.t));
  return rows.length ? `<div class="folds">${fold('출처', `<div class="srcs">${rows.map((s) => { const x = `${esc(s.pub || s.t)}${s.date ? `<i>${esc(String(s.date).replace(/-/g, '.'))}</i>` : ''}`; return s.url ? `<a href="${esc(s.url)}" data-ext>${x}</a>` : `<span>${x}</span>`; }).join('')}</div>`, `${rows.length}곳`)}</div>` : '';
};

/** Logo tile for something that is not in the catalogue (a reported item we only link to the brand). */
export const logoTile = (b, cls = '') => `<span class="pl pl-thumb ${cls}" aria-hidden="true">${tileOf(b, 'thumb')}</span>`;
/**
 * Top of the product page: our own licensed photos and the brand's, as a swipeable row with small pictures that name
 * the angle or colour. over: trusted markup laid over the picture (the way to the brand's page).
 */
export const allShots = (p) => (ownFirst(p) ? [...shots(p), ...officialShots(p)] : [...officialShots(p), ...shots(p)]);
export function gallery(p, over = '') {
  const list = allShots(p).map((c) => (LANG !== 'ko' && c.v && /[가-힣]/.test(inLang(c.v)) ? { ...c, v: '' } : c)); // a colour name of the Korean site without a translation: "photo 3"
  if (list.length < 2) return `<div class="pdp-stage${list.length || SIB[p.id] ? '' : ' none'}${list.length && p.c === 'car' ? ' wide' : ''}">${pImg(p, '', { hero: true })}${over}</div>`;
  const alt = (c, i) => `${altOf(p)} ${i + 1}/${list.length}${c.v ? `, ${c.v}` : ''}`;
  const pic = (c, i, t) => (c.u && !c.k ? offPic(c, p, t, '', { alt: t === 'hero' ? alt(c, i) : '', lazy: i > 0 || t !== 'hero' })
    : `<span class="pl pl-${t} ${(c.ch || '').includes('배경 제거') ? 'cut' : 'full'}"><img src="img/p/${c.k}${t === 'hero' ? '' : '@s'}.webp" alt="${t === 'hero' ? esc(alt(c, i)) : ''}" width="300" height="360" ${i || t !== 'hero' ? 'loading="lazy"' : 'fetchpriority="high"'} decoding="async"></span>`);
  return `<div class="pdp-stage many"><div class="gtrack" data-gt tabindex="0" role="group" aria-label="상품 사진 ${list.length}장">${list.map((c, i) => pic(c, i, 'hero')).join('')}</div><span class="gcount" data-gc>1/${list.length}</span>${over}</div>
    <div class="gthumbs" data-gn>${list.map((c, i) => `<button class="${i ? '' : 'on'}" data-gi="${i}" aria-label="${esc(c.v || `사진 ${i + 1}`)} 보기">${pic(c, i, 'thumb')}<span>${esc(c.v || `사진 ${i + 1}`)}</span></button>`).join('')}</div>`;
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
    root.querySelector('[data-credit]').innerHTML = photoNote(p, i);
  };
  const onScroll = () => { cancelAnimationFrame(raf); raf = requestAnimationFrame(() => show(Math.round(track.scrollLeft / track.clientWidth))); };
  const onClick = (e) => { const b = e.target.closest('[data-gi]'); if (b) track.scrollTo({ left: Number(b.dataset.gi) * track.clientWidth, behavior: 'smooth' }); };
  track.addEventListener('scroll', onScroll, { passive: true });
  root.addEventListener('click', onClick);
  return () => { cancelAnimationFrame(raf); root.removeEventListener('click', onClick); };
}

// Brand logotypes. Logos differ wildly in proportion (BVLGARI vs. the Rolex crown), so each is
// sized for equal visual area (h = sqrt(area / aspect)), then clamped to the slot.
const MARK = {
  tile: { area: 2300, minH: 12, maxH: 42, maxW: 104 },
  list: { area: 2300, minH: 12, maxH: 28, maxW: 176 },
  pdp: { area: 2000, minH: 12, maxH: 26, maxW: 170 },
  hero: { area: 5200, minH: 20, maxH: 60, maxW: 220 },
  thumb: { area: 480, minH: 6, maxH: 22, maxW: 46 },
  wall: { area: 1750, minH: 11, maxH: 34, maxW: 92 },
};
const TEXT = { tile: 12.5, list: 16, pdp: 16, hero: 27, thumb: 8, wall: 13 }; // px, for the names set in a typeface
export function bMark(b, size = 'tile') {
  const L = LOGOS[b.id];
  if (!L) { // no free logo file: the name in a typeface that suits the house, never larger than its widest word and three lines allow
    const [face, k, ls, word, all] = FACES[b.id] || ['', 1, .06, 0.72 * Math.max(...b.n.split(/[\s-]+/).map((w) => w.length)), 0.72 * b.n.length];
    const { maxW } = MARK[size]; const fs = Math.min(TEXT[size] * k, maxW / word, (2.3 * maxW) / all);
    return `<span class="bm-t bm-t-${size}${face.split(' ').map((x) => (x ? ` bf-${x}` : '')).join('')}" style="font-size:${fs.toFixed(1)}px;letter-spacing:${ls}em">${esc(b.n)}</span>`;
  }
  const full = size === 'hero' || !L.wm;
  const ar = full ? L.ar : L.arw;
  const S = MARK[size];
  let h = Math.min(S.maxH, Math.max(S.minH, Math.sqrt(S.area / ar)));
  let w = h * ar;
  if (w > S.maxW) { w = S.maxW; h = w / ar; }
  return `<img class="bm bm-${size}" src="img/brand/${full ? L.f : L.wm}" alt="${esc(b.n)}" style="width:${w.toFixed(1)}px;height:${h.toFixed(1)}px" decoding="async">`;
}

/** What a brand is known for: its strongest field, and up to two of its famous pieces there. */
const famous = (b) => { const x = STRONG.get(b.id)?.[0]; return x ? { c: CAT.get(x.c).label, t: x.items.slice(0, 2).map((i) => i.t).join(', ') } : { c: '', t: '' }; };
/** A brand in a list: logo and Korean name side by side, its famous pieces below, its field at the far right. */
export const brandRow = (b) => { const f = famous(b); return `<a class="brow" href="#/b/${b.id}"><span class="nm">${bMark(b, 'list')}<span class="ko">${esc(b.k)}</span></span><span class="r">${esc(f.c)}</span>${f.t ? `<span class="fa">${esc(f.t)}</span>` : ''}</a>`; };

export const WORDMARK = '<img class="wm-img" src="img/mark/wordmark.svg" alt="MAISON NOTE" decoding="async">';
/** titleHtml: trusted markup (a brand logo) shown instead of the text title. */
export function topbar({ back = false, title = '', caps = false, home = false, right = '', titleHtml = '' } = {}) {
  const l = back ? `<button class="icon-btn" data-act="back" aria-label="뒤로">${icon('back')}</button>` : '';
  const mid = home ? `<h1 class="wordmark">${WORDMARK}</h1>`
    : titleHtml ? `<div class="title logo">${titleHtml}</div>` : `<h1 class="title ${caps ? 'caps' : ''}">${esc(title)}</h1>`;
  return `<header class="topbar ${home ? 'home' : ''} ${back ? '' : 'noback'}"><div class="l">${l}</div>${mid}<div class="r">${right}</div></header>`;
}
/** The screens that belong to the home tab, one tap apart. */
/** Without the brands' own pictures (OFFICIAL in data.js) there is nobody to show wearing an item: no 착장 tab. */
export const HOME_TABS = [['home', '추천', '#/'], ['new', '신상', '#/new'], ['best', 'BEST', '#/best'], ['looks', '착장', '#/looks'], ['trend', '트렌드', '#/trend'], ['price', '가격', '#/price'], ['sale', '세일', '#/sale'], ['archive', '아카이브', '#/archive']].filter(([id]) => OFFICIAL || id !== 'looks');
export const homeNav = (on) => `<nav class="hnav" aria-label="홈 메뉴">${HOME_TABS.map(([id, l, h]) => `<a href="${h}" data-tab="${id}" class="${id === on ? 'on' : ''}"${id === on ? ' aria-current="page"' : ''}>${l}</a>`).join('')}</nav>`;
/** The hearts in the menu of the website, with their number. On the phone they have a tab of their own. */
export const wishLink = () => { const n = wishCount(); return `<a class="icon-btn" href="#/wish" data-tab="wish" data-wishlink aria-label="찜${n ? `, ${n}개` : ''}">${icon('heart')}${n ? `<i class="dot">${n > 99 ? '99+' : n}</i>` : ''}</a>`; };
/** Right side of the top bar. */
export const searchBtn = () => `<a class="icon-btn" href="#/search" aria-label="검색">${icon('search')}</a>`;

export const wishLabel = (x, on) => `${x.k} ${on ? '찜 빼기' : '찜하기'}`; // an item or a brand
export function wishBtn(p, cls = 'wish') {
  const on = isWished(p.id);
  return `<button class="${cls} ${on ? 'on' : ''}" data-wish="${esc(p.id)}" aria-pressed="${on}" aria-label="${esc(wishLabel(p, on))}">${icon('heart')}</button>`;
}

export function loveBtn(b, cls = 'icon-btn') {
  const on = isLoved(b.id);
  return `<button class="${cls} ${on ? 'on' : ''}" data-love="${esc(b.id)}" aria-pressed="${on}" aria-label="${esc(wishLabel(b, on))}">${icon('heart')}</button>`;
}

/** The colours an item comes in, as small dots; one colour alone says nothing. */
const dots = (p) => ((p.cl || []).length > 1 ? `<div class="dots" role="img" aria-label="색상 ${p.cl.length}가지">${p.cl.slice(0, 5).map((x) => `<i class="cd c-${x}" style="--c:${COLOR.get(x) || '#fff'}"></i>`).join('')}${p.cl.length > 5 ? `+${p.cl.length - 5}` : ''}</div>` : '');
/** own: on the brand's own page the kind of item stands where the brand would repeat. */
export function card(p, { rank, note = '', wish = true, own = false } = {}) {
  return `<div class="card${p.c === 'car' ? ' wide' : ''}"><a href="#/p/${esc(p.id)}">
    <div class="ph">${pImg(p)}${rank ? `<span class="rankbadge">${rank}</span>` : ''}</div>
    <div class="info">${own ? `<div class="ty">${esc(SUB.get(p.s)?.label ?? '')}</div>` : `<div class="brand">${esc(BRAND.get(p.b).k)}</div>`}<div class="name">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div>${note ? `<div class="lv">${esc(note)}</div>` : dots(p)}</div>
  </a>${wish ? `<div class="wb">${wishBtn(p)}</div>` : ''}</div>`;
}
/** An item by a picture of someone wearing it: { p, pic: a row of official.js }. */
export const wornCard = ({ p, pic }) => `<div class="card"><a href="#/p/${esc(p.id)}">
    <div class="ph">${offPic(offOne(pic), p, 'card', '', { alt: `${altOf(p)}, 착용 사진` })}</div>
    <div class="info"><div class="brand">${esc(BRAND.get(p.b).k)}</div><div class="name">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div></div>
  </a><div class="wb">${wishBtn(p)}</div></div>`;
/** Dense row for the list view: small picture, brand, name and price. */
export function listRow(p) {
  return `<div class="lrow"><a href="#/p/${esc(p.id)}">${pImg(p, '', { sizes: '84px', tile: 'thumb' })}<div class="li"><div class="b">${esc(BRAND.get(p.b).k)}</div><div class="n">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div></div></a>${wishBtn(p)}</div>`;
}
/** The filter's "가죽(기타)" is simply leather on an item. */
export const materialName = (x) => label('material', x).replace(/\((기타|도금)\)$/, '');
/** One line of text for an item without a picture: a column of equal logos would say nothing. */
export function textRow(p, named = false) {
  const mt = (p.mt || []).slice(0, 2).map(materialName).join(', ');
  return `<div class="xrow"><a href="#/p/${esc(p.id)}"><div class="li">${named ? `<div class="b">${esc(BRAND.get(p.b).k)}</div>` : ''}<div class="n">${esc(p.k)}</div><div class="ty">${esc([SUB.get(p.s)?.label, mt].filter(Boolean).join(' · '))}</div>${dots(p)}</div><div class="price">${priceHTML(p)}</div></a>${wishBtn(p)}</div>`;
}

// ------------------------------------------------------------------ long lists
// A grid shows PAGE items and adds more as the reader nears its end. Lists are kept here by key;
// the marker element after the grid says which list continues. Wired once in app.js (growGrids).
const PAGE = 24;
const LISTS = new Map();
let listSeq = 0;
function paged(list, mode) {
  const draw = typeof mode === 'function' ? mode : mode === 'list' ? listRow : mode === 'text' ? (p) => textRow(p) : mode === 'names' ? (p) => textRow(p, true) : mode === 'own' ? (p) => card(p, { own: true }) : card;
  const wrap = { list: 'llist', text: 'tlist', names: 'tlist' }[mode] || 'grid';
  const first = `<div class="${wrap}">${list.slice(0, PAGE).map((p) => draw(p)).join('')}</div>`;
  if (list.length <= PAGE) return first;
  const key = String(++listSeq);
  LISTS.set(key, { list, at: PAGE, draw });
  if (LISTS.size > 40) LISTS.delete(LISTS.keys().next().value);
  return `${first}<div class="grow" data-grow="${key}" aria-hidden="true"></div>`;
}
/** Cards, or lines of text with the brand's name when hardly any of the first items has a picture. */
const fitting = (list) => { const top = list.slice(0, PAGE); return top.filter(showsPhoto).length * 3 < top.length ? 'names' : 'grid'; };
export const grid = (list, mode = fitting(list)) => paged(list, mode);
/** A brand's own items: those with a picture as cards, the others as lines of text below them. */
export function ownGrid(list) {
  const pics = [...list.filter(hasPhoto), ...list.filter((p) => !hasPhoto(p) && showsPhoto(p))]; const plain = list.filter((p) => !showsPhoto(p));
  return `${pics.length ? grid(pics, 'own') : ''}${plain.length ? grid(plain, 'text') : ''}`;
}
/** The first items of a long list and a way to all of them, so that what follows the list stays within reach. */
export const gridTop = (list, href, n = 24) => grid(list.slice(0, n)) + (list.length > n ? `<p class="allp"><a class="btn ghost" href="${href}">${list.length.toLocaleString('ko-KR')}개 모두 보기</a></p>` : '');
/** Adds one page to the list that the marker belongs to. */
function growOne(el) {
  const st = LISTS.get(el.dataset.grow);
  const host = el.previousElementSibling;
  if (!st || !host) { el.remove(); return false; }
  host.insertAdjacentHTML('beforeend', st.list.slice(st.at, st.at + PAGE).map((p) => st.draw(p)).join(''));
  st.at += PAGE;
  if (st.at >= st.list.length) { LISTS.delete(el.dataset.grow); el.remove(); }
  return true;
}
/** Adds the next page of any list whose end is within `reach` px of the viewport. Returns true if one grew. */
export function growGrids(root = document, reach = 1400) {
  let grew = false;
  root.querySelectorAll('[data-grow]').forEach((el) => {
    if (el.getBoundingClientRect().top - window.innerHeight <= reach && growOne(el)) grew = true;
  });
  return grew;
}
/** How many items each list of the screen shows, to find the same place again on the way back (regrow). */
const lists = (root) => [...root.querySelectorAll('.grid, .llist, .tlist')];
export const grown = (root) => lists(root).map((el) => el.childElementCount);
export function regrow(root, counts) {
  lists(root).forEach((el, i) => { while (el.childElementCount < (counts[i] || 0) && el.nextElementSibling?.matches('[data-grow]') && growOne(el.nextElementSibling)); });
}

export const rail = (list, opts = {}) => `<div class="rail">${list.map((p) => card(p, { wish: false, note: opts.note ? opts.note(p) : '' })).join('')}</div>`;

export function secHead(title, { sub = '', more = '', moreLabel = '전체보기' } = {}) {
  return `<div class="sec-head"><div><h2 class="h2">${esc(title)}</h2>${sub ? `<div class="meta sub">${esc(sub)}</div>` : ''}</div>${more ? `<a class="more" href="${esc(more)}">${esc(moreLabel)}${icon('right')}</a>` : ''}</div>`;
}

export function indexRow(x) {
  const p = x.p; const b = BRAND.get(p.b);
  return `<a class="irow" href="#/p/${esc(p.id)}"><div class="rk">${x.rank}</div>${pImg(p, '', { sizes: '64px' })}<div><div class="b">${esc(b.k)}</div><div class="n">${esc(p.k)}</div><div class="pr">${priceHTML(p)}</div></div></a>`;
}


export function empty(text, { glyph = 'search', action = '' } = {}) {
  return `<div class="empty">${icon(glyph, 'glyph')}<div>${text}</div>${action}</div>`;
}

export function footer() {
  return `<footer class="foot"><p><a href="#/info/about">서비스 안내</a><a href="#/settings">설정</a><a href="#/info/credits">사진·로고 출처</a><a href="#/info/licenses">라이선스</a></p></footer>`;
}
