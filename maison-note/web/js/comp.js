// Shared view components (HTML strings). All data strings pass through esc().
import { icon } from './icons.js';
import { esc, won } from './ui.js';
import { BRAND, CAT, SUB, STRONG, bandOf, endWord } from './engine.js';
import { isWished, wishCount } from './store.js';
import { TAX } from './data.js';
import { PHOTOS, LOGOS, MORE, LOOKS } from './media.js';

export const altOf = (p) => `${BRAND.get(p.b).n} ${p.k} 사진`;
/** Price text: the checked list price, or only the estimated band when we could not check it. */
/** Money of the brand's site abroad, the way Korean papers write it: 2,455달러. */
const UNIT = { USD: '달러', EUR: '유로', GBP: '파운드', CAD: '캐나다달러', AUD: '호주달러', AED: '디르함', CNY: '위안', JPY: '엔', CHF: '프랑', HKD: '홍콩달러' };
export const abroad = (p) => `${p.fp[0].toLocaleString('ko-KR')}${UNIT[p.fp[1]]}`;
/** What that is in won, rounded: "약 327만원". */
export const about = (p) => `약 ${p.p >= 1e6 ? `${Math.round(p.p / 1e4).toLocaleString('ko-KR')}만원` : `${(Math.round(p.p / 1e3) / 10).toLocaleString('ko-KR')}만원`}`;
export const priceText = (p) => (p.end && !p.pAt ? endWord(p) : p.np ? '가격 미확인' : p.fp ? abroad(p) : p.pAt ? won(p.p) : `${bandOf(p).label}${/이하|이상/.test(bandOf(p).label) ? '' : '대'}`);
/** Was the price checked more than 90 days ago? pAt is "2026.12.22 확인" or "2026.01 보도" (then: end of that month). */
export function oldPrice(p, now = Date.now()) {
  const m = /^(\d{4})\.(\d{2})(?:\.(\d{2}))?/.exec(p.pAt || '');
  return Boolean(m) && now - new Date(+m[1], m[3] ? m[2] - 1 : +m[2], m[3] ? +m[3] : 0).getTime() > 90 * 864e5;
}
export const priceHTML = (p) => `${p.end && !p.pAt ? `<span class="np">${endWord(p)}</span>` : p.np ? '<span class="np">가격 미확인</span>' : p.fp ? `<b>${abroad(p)}</b> <i>${about(p)}</i>` : p.pAt ? `<b>${won(p.p)}</b>` : `${esc(priceText(p))} <i>추정</i>`}${p.lim && !p.end ? ' <em class="lim">한정</em>' : ''}`;
const COLOR = new Map(TAX.color.map((c) => [c.id, c.hex]));

// ------------------------------------------------------------------ letter plates
// Our own picture language: the first letter of the model name, cut large and printed in the item's own colour: in a
// high-contrast roman for classic houses, in geometric capitals for modern ones (by the brand's moods). Behind a cut-out photo it is a pale tint; for items without a free photo it is the picture.
const GROUND = '#F4F3F1'; const STONE = '#E4DFD6';
const hash = (s) => { let h = 2166136261; for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };
const MODERN = new Set(['minimal', 'officechic', 'street', 'sporty', 'gorp', 'genderless', 'avant', 'dark', 'y2k', 'art']);
const PLAIN = new Map();
const isPlain = (bid) => { if (!PLAIN.has(bid)) { const m = BRAND.get(bid)?.m || []; PLAIN.set(bid, m.length > 0 && m.filter((x) => MODERN.has(x)).length * 2 > m.length); } return PLAIN.get(bid); };
const initial = (p) => (p.n.normalize('NFKD').match(/[A-Za-z0-9]/)?.[0] || BRAND.get(p.b).n.match(/[A-Za-z]/)?.[0] || 'M').toUpperCase();
const mix = (a, b, t) => `#${[1, 3, 5].map((i) => Math.round(parseInt(a.slice(i, i + 2), 16) * t + parseInt(b.slice(i, i + 2), 16) * (1 - t)).toString(16).padStart(2, '0')).join('')}`;
// Crops as [size, centre, baseline] in a 100 x 120 box, and which of them keep each letter readable.
const CROPS = [[150, 50, 112], [200, 62, 150], [175, 30, 128], [215, 50, 152], [140, 66, 110], [235, 40, 170], [185, 78, 126], [170, 50, 118], [190, 42, 108], [180, 54, 108], [132, 50, 107]];
const FIT = { A: [0, 2, 4], B: [0, 1, 2, 3, 5], C: [0, 1, 4, 6], D: [0, 7, 8], E: [0, 1, 2, 3], F: [0, 1, 2, 3], G: [0, 2, 4], H: [0, 2, 3, 5], I: [0, 4, 10], J: [0, 4, 6], K: [0, 1, 2, 3], L: [0, 7, 8, 9], M: [0, 9, 10], N: [0, 7, 9, 10], O: [0, 7, 8, 10], P: [0, 1, 2, 3, 5], Q: [0, 9, 10], R: [0, 1, 2, 3, 5], S: [0, 1, 2, 3, 5], T: [0, 4, 10], U: [7, 8, 9], V: [0, 1, 4], W: [0, 2, 10], X: [0, 1, 2, 4], Y: [0, 1, 2, 3], Z: [0, 4, 10] };
const DIGIT = [0, 7, 9, 10];
function plate(p, kind, behind) {
  const c = (p.cl || [])[0]; const hex = c === 'multi' ? '#B08D57' : COLOR.get(c) || '#C9BBA2';
  const pale = c === 'white' || c === 'clear'; const g = pale ? STONE : GROUND;
  const ch = initial(p); const set = FIT[ch] || DIGIT;
  const [fs, x, y] = kind === 'thumb' ? [118, 50, 101] : CROPS[set[hash(p.id) % set.length]];
  return `<svg viewBox="0 0 100 120" preserveAspectRatio="xMidYMid slice" style="background:${g}" aria-hidden="true" focusable="false"><text x="${x}" y="${y}" font-size="${fs}" text-anchor="middle"${isPlain(p.b) ? ' class="pln"' : ''} fill="${pale ? '#FFFFFF' : behind ? mix(hex, g, 0.24) : hex}">${ch}</text></svg>`;
}
const isCut = (id) => (PHOTOS[id]?.ch || '').includes('배경 제거'); // these files are transparent (tools/photos/alpha.py)
/**
 * Picture of a product: its licence-checked photo (see media.js), standing on its letter plate when the photo is a
 * cut-out, or the letter plate alone. Two files per photo: 450x540 for lists and 900x1080 for the product page.
 * sizes: the CSS width the image takes, so the right file is chosen; tile: 'card', 'thumb' (small rows) or 'hero'.
 */
export function pImg(p, cls = '', { sizes = '(min-width: 560px) 260px, 46vw', hero = false, tile = '' } = {}) {
  const t = tile || (hero ? 'hero' : /^\d\dpx$/.test(sizes) ? 'thumb' : 'card');
  if (!PHOTOS[p.id]) return `<span class="pl pl-${t} ${cls}" role="img" aria-label="${esc(`${BRAND.get(p.b).n} ${p.k}, 사진 준비 중`)}">${plate(p, t, false)}</span>`;
  const sm = `img/p/${p.id}@s.webp`; const lg = `img/p/${p.id}.webp`; const cut = isCut(p.id);
  return `<span class="pl pl-${t} ${cut ? 'cut' : 'full'} ${cls}">${cut && t !== 'thumb' ? plate(p, t, true) : ''}<img src="${hero ? lg : sm}" srcset="${sm} 450w, ${lg} 900w" sizes="${hero ? '(min-width: 560px) 560px, 100vw' : sizes}" alt="${esc(altOf(p))}" width="300" height="360" ${hero ? 'fetchpriority="high"' : 'loading="lazy"'} decoding="async"></span>`;
}
/** Text for a vertical line: numbers of one or two digits stand upright, longer ones and Latin words turn with the line. */
export const vert = (s) => String(s).split(/(\d{1,2}(?![\dA-Za-z.,])|[A-Za-z\d][A-Za-z\d.,&-]*)/).map((x, i) => (i % 2 ? `<span class="${/^\d{1,2}$/.test(x) ? 'tcy' : 'rot'}">${esc(x)}</span>` : esc(x))).join('');
// ------------------------------------------------------------------ voices
// Which typeface sets the name of a mood or theme: plain and bold for the modern ones, the serif for the quiet and
// classic ones, the petal-ended display face for the soft and the eccentric ones. Everything else keeps the sans.
const FACE = new Map(Object.entries({
  read: 'quiet oldmoney classic french preppy resort vintage western boho cashmere weave table wedding gift-parents fifties small-leather voyage',
  bloom: 'feminine romantic ballet glam avant dark art playful guest party scent layer selfgift',
  bold: 'street sporty gorp y2k logo newgen',
}).flatMap(([f, ids]) => ids.split(' ').map((id) => [id, `f-${f}`])));
export const faceOf = (id) => FACE.get(id) || 'f-sans';

/**
 * Cover of a page: a tall picture running off the left edge with the title set vertically beside it.
 * The title shrinks with its length (--n), so it always ends with the picture. after: trusted markup below both.
 */
export const cover = (p, title, { href = '', aria = '', after = '', face = 'f-sans' } = {}) => {
  const inner = `<span class="cover-p">${p ? pImg(p, '', { hero: true }) : ''}</span><span class="cover-t ${face}" style="--n:${[...title].length}"${href ? ' aria-hidden="true"' : ''}>${href ? vert(title) : `<h2>${vert(title)}</h2>`}</span>${after}`;
  return href ? `<a class="cover" href="${href}" aria-label="${esc(aria || title)}">${inner}</a>` : `<div class="cover">${inner}</div>`;
};
/** Up to n items for a photo collage: background-removed photos first (they sit cleanly on the
 *  image ground), then other photos, then letter plates; order within each group is kept. */
export function heroPicks(items, n = 3) {
  const cut = (p) => isCut(p.id);
  const has = items.filter((p) => PHOTOS[p.id]);
  return [...has.filter(cut), ...has.filter((p) => !cut(p)), ...items.filter((p) => !PHOTOS[p.id])].slice(0, n);
}
/** All photos of an item: [{ k: file id, v: what it shows, ...credit }], the main one first. */
export const shots = (p) => (PHOTOS[p.id] ? [{ k: p.id, ...PHOTOS[p.id] }, ...(MORE[p.id] || [])] : []);
/** Share-alike: our edited version of a BY-SA photo is offered under the same licence. */
export const sa = (c) => (/BY-SA/i.test(c.l) ? ' (고친 사진도 같은 라이선스)' : '');
const creditSrc = (c) => (c.s ? `<a href="${esc(c.s)}" data-ext>${c.met ? '메트로폴리탄 미술관' : '위키미디어 공용'}</a>` : '');
const creditLic = (c) => (c.u ? `<a href="${esc(c.u)}" data-ext>${esc(c.l)}</a>` : esc(c.l));
/** One line under the photo, only when it shows another version than the item. Who took it stands in the last closed row. */
export function photoNote(p, i = 0) {
  const c = shots(p)[i];
  return c?.n ? `<p class="credit">${esc(c.n)}</p>` : '';
}
/** Full credits (author, licence, source, changes) of every photo of the item. */
export const creditList = (p) => shots(p).map((c) => `<p class="credit-f">${c.v ? `<b>${esc(c.v)}</b> ` : ''}${esc(c.a)} · ${creditLic(c)}${c.s ? ` · ${creditSrc(c)}` : ''} · ${esc(c.ch)}${sa(c)}${c.n ? `<br>${esc(c.n)}` : ''}</p>`).join('');
/** A closed row at the bottom of a page: secondary information stays out of sight until it is asked for. */
export const fold = (title, body, value = '') => (body ? `<details class="fold"><summary><span>${esc(title)}</span>${value ? `<em>${esc(value)}</em>` : ''}</summary><div class="fold-b">${body}</div></details>` : '');

/** Letter plate for something that is not in the catalogue (a reported item we only link to the brand). */
export const letterTile = (id, b, cls = '') => `<span class="pl pl-thumb ${cls}" aria-hidden="true">${plate({ id, n: b.n, b: b.id }, 'thumb', false)}</span>`;
/**
 * Top of the product page: the picture and, beside it, one line of text set vertically (side: trusted markup).
 * Several photos become a swipeable row with thumbnails that name the angle or colour.
 */
export function gallery(p, side = '', over = '') {
  const list = shots(p);
  if (list.length < 2) return `<div class="stage"><div class="pdp-stage">${pImg(p, '', { hero: true })}${over}</div>${side}</div>`;
  const alt = (c, i) => `${altOf(p)} ${i + 1}/${list.length}${c.v ? `, ${c.v}` : ''}`;
  return `<div class="stage"><div class="pdp-stage many"><div class="gtrack" data-gt tabindex="0" role="group" aria-label="상품 사진 ${list.length}장">${list.map((c, i) => `<span class="pl pl-hero ${(c.ch || '').includes('배경 제거') ? 'cut' : 'full'}">${i || !isCut(p.id) ? '' : plate(p, 'hero', true)}<img src="img/p/${c.k}.webp" alt="${esc(alt(c, i))}" width="300" height="360" ${i ? 'loading="lazy"' : 'fetchpriority="high"'} decoding="async"></span>`).join('')}</div><span class="gcount" data-gc>1/${list.length}</span>${over}</div>${side}</div>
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
    root.querySelector('[data-credit]').innerHTML = photoNote(p, i);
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
/** How a kind of thing is worn: [heading of the type page, row title on an item page]. */
export const WEAR = { clothing: ['이렇게 입어요', '입은 모습'], bag: ['이렇게 들어요', '든 모습'], shoes: ['이렇게 신어요', '신은 모습'], watch: ['이렇게 차요', '찬 모습'], jewelry: ['이렇게 해요', '착용 모습'] };
export function lookRow(list) {
  if (!list.length) return '';
  const ai = list.some((x) => x.ai);
  return `<div class="looks">${list.map((x) => `<figure><div class="lkp"><img src="img/look/${x.k}.webp" alt="${esc(x.v)}" width="300" height="360" loading="lazy" decoding="async">${x.ai ? '<span class="ai-m">AI 이미지 · 가상인물</span>' : ''}</div><figcaption>${esc(x.v)}</figcaption></figure>`).join('')}</div>
    <p class="cnote lknote">${ai ? 'AI로 만든 이미지가 있어요. 실제 인물이 아니고, 모양과 색이 실제 제품과 다를 수 있어요. ' : ''}분위기를 보여 주는 무료 공개 사진이에요. 특정 브랜드의 상품이 아니에요. <a class="link" href="#/info/credits">사진 출처</a></p>`;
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

/** What a brand is known for: its strongest field, and up to two of its famous pieces there. */
const famous = (b) => { const x = STRONG.get(b.id)?.[0]; return x ? { c: CAT.get(x.c).label, t: x.items.slice(0, 2).map((i) => i.t).join(', ') } : { c: '', t: '' }; };
/** A brand in a list: logo and Korean name side by side, its famous pieces below, its field at the far right. */
export const brandRow = (b) => { const f = famous(b); return `<a class="brow" href="#/b/${b.id}"><span class="nm">${bMark(b, 'list')}<span class="ko">${esc(b.k)}</span></span><span class="r">${esc(f.c)}</span>${f.t ? `<span class="fa">${esc(f.t)}</span>` : ''}</a>`; };
/** The same in one line, under a logo: "샤넬 가방". */
export const brandSide = (b) => `<span class="r">${esc(b.k)} <em>${esc(famous(b).c)}</em></span>`;

export const WORDMARK = '<img class="wm-img" src="img/mark/wordmark.svg" alt="MAISON NOTE" decoding="async">';
/** titleHtml: trusted markup (a brand logo) shown instead of the text title. */
export function topbar({ back = false, title = '', caps = false, home = false, right = '', titleHtml = '' } = {}) {
  const l = back ? `<button class="icon-btn" data-act="back" aria-label="뒤로">${icon('back')}</button>` : '';
  const mid = home ? `<h1 class="wordmark">${WORDMARK}</h1>`
    : titleHtml ? `<div class="title logo">${titleHtml}</div>` : `<h1 class="title ${caps ? 'caps' : ''}">${esc(title)}</h1>`;
  return `<header class="topbar ${home ? 'home' : ''} ${back ? '' : 'noback'}"><div class="l">${l}</div>${mid}<div class="r">${right}</div></header>`;
}
/** The screens that belong to the home tab, one tap apart. */
export const HOME_TABS = [['home', '추천', '#/'], ['trend', '트렌드', '#/trend'], ['price', '가격', '#/price'], ['archive', '아카이브', '#/archive'], ['themes', '테마', '#/themes']];
export const homeNav = (on) => `<nav class="hnav" aria-label="홈 메뉴">${HOME_TABS.map(([id, l, h]) => `<a href="${h}" data-tab="${id}" class="${id === on ? 'on' : ''}"${id === on ? ' aria-current="page"' : ''}>${l}</a>`).join('')}</nav>`;
/** Right side of the top bar: two words, search and the wish list (with its count). */
export const wishLink = () => { const n = wishCount(); return `<a class="tl" href="#/wish" data-wishlink aria-label="위시리스트${n ? `, ${n}개` : ''}">위시${n ? `<i class="dot">${n > 99 ? '99+' : n}</i>` : ''}</a>`; };
export const searchBtn = ({ wish = true } = {}) => `<a class="tl" href="#/search">검색</a>${wish ? wishLink() : ''}`;

export const wishLabel = (p, on) => `${p.k} 위시리스트${on ? '에서 빼기' : '에 담기'}`;
export function wishBtn(p, cls = 'wish') {
  const on = isWished(p.id);
  return `<button class="${cls} ${on ? 'on' : ''}" data-wish="${esc(p.id)}" aria-pressed="${on}" aria-label="${esc(wishLabel(p, on))}">${icon('heart')}</button>`;
}

/** own: on the brand's own page the kind of item stands where the logo would repeat. */
export function card(p, { rank, note = '', wish = true, own = false } = {}) {
  return `<div class="card"><a href="#/p/${esc(p.id)}">
    <div class="ph">${pImg(p)}${rank ? `<span class="rankbadge">${rank}</span>` : ''}</div>
    <div class="info">${own ? `<div class="ty">${esc(SUB.get(p.s)?.label ?? '')}</div>` : `<div class="brand">${bMark(BRAND.get(p.b), 'card')}</div>`}<div class="name">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div>${note ? `<div class="lv">${esc(note)}</div>` : ''}</div>
  </a>${wish ? wishBtn(p) : ''}</div>`;
}
/** Dense row for the list view: small picture, brand, name and price. */
export function listRow(p) {
  return `<div class="lrow"><a href="#/p/${esc(p.id)}">${pImg(p, '', { sizes: '84px', tile: 'thumb' })}<div class="li"><div class="b">${bMark(BRAND.get(p.b), 'row')}</div><div class="n">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div></div></a>${wishBtn(p)}</div>`;
}

// ------------------------------------------------------------------ long lists
// A grid shows PAGE items and adds more as the reader nears its end. Lists are kept here by key;
// the marker element after the grid says which list continues. Wired once in app.js (growGrids).
const PAGE = 24;
const LISTS = new Map();
let listSeq = 0;
function paged(list, mode) {
  const draw = mode === 'list' ? listRow : mode === 'own' ? (p) => card(p, { own: true }) : card;
  const wrap = mode === 'list' ? 'llist' : 'grid';
  const first = `<div class="${wrap}">${list.slice(0, PAGE).map((p) => draw(p)).join('')}</div>`;
  if (list.length <= PAGE) return first;
  const key = String(++listSeq);
  LISTS.set(key, { list, at: PAGE, draw });
  if (LISTS.size > 40) LISTS.delete(LISTS.keys().next().value);
  return `${first}<div class="grow" data-grow="${key}" aria-hidden="true"></div>`;
}
export const grid = (list, mode = 'grid') => paged(list, mode);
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
const lists = (root) => [...root.querySelectorAll('.grid, .llist')];
export const grown = (root) => lists(root).map((el) => el.childElementCount);
export function regrow(root, counts) {
  lists(root).forEach((el, i) => { while (el.childElementCount < (counts[i] || 0) && el.nextElementSibling?.matches('[data-grow]') && growOne(el.nextElementSibling)); });
}

export const rail = (list, opts = {}) => `<div class="rail">${list.map((p) => card(p, { wish: false, note: opts.note ? opts.note(p) : '' })).join('')}</div>`;

export function secHead(title, { sub = '', more = '', moreLabel = '전체' } = {}) {
  return `<div class="sec-head"><div><h2 class="h2">${esc(title)}</h2>${sub ? `<div class="meta sub">${esc(sub)}</div>` : ''}</div>${more ? `<a class="more" href="${esc(more)}">${esc(moreLabel)}</a>` : ''}</div>`;
}

export function indexRow(x) {
  const p = x.p; const b = BRAND.get(p.b);
  return `<a class="irow" href="#/p/${esc(p.id)}"><div class="rk">${x.rank}</div>${pImg(p, '', { sizes: '64px' })}<div><div class="b">${bMark(b, 'row')}</div><div class="n">${esc(p.k)}</div><div class="pr">${priceHTML(p)}</div></div></a>`;
}


export function empty(text, { glyph = 'search', action = '' } = {}) {
  return `<div class="empty">${icon(glyph, 'glyph')}<div>${text}</div>${action}</div>`;
}

export function footer() {
  return `<footer class="foot"><p><a href="#/info/about">서비스 안내</a><a href="#/info/credits">사진·로고 출처</a><a href="#/info/licenses">라이선스</a></p></footer>`;
}
