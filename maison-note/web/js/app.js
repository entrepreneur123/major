// App shell: hash router, tab bar, scroll restoration, Android back button, global actions.
import { icon } from './icons.js';
import * as store from './store.js';
import { LANG, NAMES, start as startLang, translate, inLang, noteKorean } from './i18n.js';
import { openSheet, toast, haptic, nativeReady, sheetOpen, closeSheet, closeAllSheets, setNav, openExternal, isNative } from './ui.js';
import { loadDetails, detailsReady, loadItems, itemsReady } from './data.js';
import { loadMarket, marketReady } from './prices.js';
import { weekOf, warmSearch, PROD, BRAND } from './engine.js';
import { priceNow, priceNews, startPrices } from './hearts.js';
import { growGrids, grown, regrow, wishLink, wishLabel, searchBtn, watchPictures, WORDMARK, HOME_TABS } from './comp.js';
import home from './views/home.js';
import category from './views/category.js';
import type from './views/type.js';
import guide from './views/guide.js';
import { trends, trend } from './views/trend.js';
import { themes, terms, howto } from './views/lists.js';
import shop from './views/shop.js';
import product from './views/product.js';
import brands from './views/brands.js';
import brand from './views/brand.js';
import brandStory from './views/brandstory.js';
import theme from './views/theme.js';
import looks from './views/looks.js';
import { fresh, best } from './views/fresh.js';
import indexView from './views/index.js';
import saved from './views/saved.js';
import settings from './views/settings.js';
import search from './views/search.js';
import info from './views/info.js';
import known from './views/known.js';
import archive from './views/archive.js';
import deep, { topic } from './views/deep.js';
import price from './views/price.js';
import sale from './views/sale.js';
import talk, { thread } from './views/talk.js';
import compare from './views/compare.js';
import find from './views/find.js';
import { mountSideAds, openPopup, popupDue } from './ads.js';
import notFound from './views/notfound.js';

// [pattern, tab that owns it (null = keep the current tab), view]
const ROUTES = [
  [/^\/$/, 'home', home],
  [/^\/cat$/, 'cat', category],
  [/^\/shop$/, 'cat', shop],
  [/^\/type\/([a-z0-9]+)$/, 'cat', type],
  [/^\/g\/(age|mood|occasion|pattern|material)\/([a-z0-9]+)$/, 'cat', guide],
  [/^\/trend$/, 'home', trends],
  [/^\/trend\/([a-z0-9-]+)$/, 'home', trend],
  [/^\/new$/, 'home', fresh],
  [/^\/best$/, 'home', best],
  [/^\/looks$/, 'home', looks],
  [/^\/price$/, 'home', price],
  [/^\/sale$/, 'home', sale],
  [/^\/archive$/, 'home', archive],
  [/^\/deep$/, null, deep],
  [/^\/deep\/([a-z0-9-]+)$/, null, topic],
  [/^\/talk$/, 'talk', talk],
  [/^\/talk\/([a-z0-9-]+)$/, 'talk', thread],
  [/^\/known$/, 'brands', known],
  [/^\/compare$/, null, compare],
  [/^\/find$/, null, find],
  [/^\/themes$/, 'home', themes],
  [/^\/terms$/, null, terms],
  [/^\/howto\/([a-z0-9-]+)$/, null, howto],
  [/^\/p\/([a-z0-9-]+)$/, null, product],
  [/^\/brands$/, 'brands', brands],
  [/^\/b\/([a-z0-9-]+)$/, 'brands', brand],
  [/^\/b\/([a-z0-9-]+)\/about$/, 'brands', brandStory],
  [/^\/t\/([a-z0-9-]+)$/, null, theme],
  [/^\/index$/, null, indexView],
  [/^\/wish$/, 'wish', saved],
  [/^\/settings$/, 'wish', settings],
  [/^\/search$/, null, search],
  [/^\/info\/([a-z-]+)$/, null, info],
];
const TABS = [['home', '홈', '#/', 'home'], ['cat', '카테고리', '#/cat', 'list'], ['brands', '브랜드', '#/brands', 'tag'], ['talk', '커뮤니티', '#/talk', 'talk'], ['wish', '찜', '#/wish', 'heart']];
const MOVED = { '/my': '/wish' }; // screens of earlier versions

const viewEl = document.getElementById('view');
const appEl = document.querySelector('.app');
watchPictures(document);
const tabEl = document.getElementById('tabbar');
const siteEl = document.getElementById('sitebar'); // the menu of the website: wide screens only
const topBtn = document.getElementById('totop');
topBtn.innerHTML = icon('up');
let tab = 'home';
let cleanup = null;
let curKey = '';
// How the next hashchange came about: 'push' (link, new history entry), 'replace' (tab switch or
// redirect, no new entry) or null (system back/forward). Drives `depth` and scroll restoration.
let navKind = null;
let freshNav = false;   // the screen being rendered was reached by a link, not by back/forward
let depth = history.state?.d || 0; // how many in-app steps we can go back; kept with the history entry, so that a reload knows it too
let renderedWeek = '';
const scrolls = new Map(); // address -> { y, n }: how far the screen was scrolled and how many items its lists had

const parseHash = () => {
  const h = location.hash.slice(1) || '/'; // left encoded: URLSearchParams decodes the query once
  const i = h.indexOf('?');
  return { path: (i < 0 ? h : h.slice(0, i)) || '/', qs: i < 0 ? '' : h.slice(i + 1) };
};
/** All items with their notes, and what we know about prices and sales: every screen but the first needs both. */
const loadAll = () => Promise.all([loadDetails(), loadMarket()]); const allReady = () => detailsReady && marketReady();
const weekKey = () => { const w = weekOf(new Date()); return `${w.y}-${w.w}`; };

function renderTabs() {
  tabEl.innerHTML = TABS.map(([id, labelText, href, ic]) => `<a class="tab ${tab === id ? 'on' : ''}" href="${href}" data-tab="${id}" ${tab === id ? 'aria-current="page"' : ''}>${icon(ic)}<span>${labelText}</span></a>`).join('');
  renderNews();
  const path = parseHash().path;
  const cell = ([id, l, href], on) => `<a href="${href}" data-tab="${id}" class="${on ? 'on' : ''}"${on ? ' aria-current="page"' : ''}>${l}</a>`;
  siteEl.innerHTML = `<div class="sb"><a class="sb-m" href="#/" data-tab="home" aria-label="MAISON NOTE 홈">${WORDMARK}</a>
    <nav class="sb-n" aria-label="주 메뉴">${HOME_TABS.map((t) => cell(t, t[0] === 'home' ? path === '/' : path.startsWith(`/${t[0]}`))).join('')}<i></i>${TABS.slice(1, 4).map((t) => cell(t, tab === t[0])).join('')}</nav>
    <div class="sb-r">${searchBtn()}${wishLink()}<button data-lang aria-label="언어 선택">${LANG.toUpperCase()}</button></div></div>`;
}
/** A dot on the hearts: the list price of an item with a heart has changed since the reader last looked. */
function renderNews() {
  const el = tabEl.querySelector('[data-tab="wish"]'); const n = tab === 'wish' ? 0 : priceNews().length;
  el.classList.toggle('news', n > 0); el.setAttribute('aria-label', n ? `찜, 정가가 바뀐 상품 ${n}개` : '찜');
}
/** Number of hearts in the menu of the website. */
function renderWishCount() {
  siteEl.querySelectorAll('[data-wishlink]').forEach((el) => { el.outerHTML = wishLink(); });
  if (tabEl.firstElementChild) renderNews();
}

function go(hash, { replace = false } = {}) {
  const before = location.href;
  navKind = replace ? 'replace' : 'push';
  if (replace) location.replace(hash); else location.hash = hash;
  if (location.href === before) navKind = null; // same URL: no hashchange will come to consume it
}

function render() {
  closeAllSheets();
  const { path, qs } = parseHash();
  if (MOVED[path]) { history.replaceState(history.state, '', `#${MOVED[path]}`); render(); return; }
  if (path !== '/' && !allReady()) { // only right after the start, or when the app opens on an inner screen
    const at = location.hash;
    loadAll().then(() => { if (location.hash === at) render(); }, (e) => { console.error(e); toast('상품 정보를 불러오지 못했어요. 앱을 다시 열어 주세요.'); });
    return;
  }
  let view = notFound; let params = []; let owner = null;
  for (const [re, t, v] of ROUTES) {
    const m = path.match(re);
    if (m) { view = v; params = m.slice(1); owner = t; break; }
  }
  const need = view.needs ? view.needs({ params, query: new URLSearchParams(qs) }) : []; // items whose facts the screen shows
  const more = itemsReady(need) ? view.load?.() : loadItems(need); // or the data only this screen uses
  if (more) {
    const at = location.hash;
    more.then(() => { if (location.hash === at) render(); }, (e) => { console.error(e); toast('상품 정보를 불러오지 못했어요. 잠시 뒤에 다시 열어 주세요.'); });
    return;
  }
  if (owner) tab = owner;
  if (cleanup) { try { cleanup(); } catch { /* ignore */ } cleanup = null; }
  const ctx = {
    path, qs, params, query: new URLSearchParams(qs), fresh: freshNav,
    /** Update the query without a new history entry or a re-render (filters, sort, search text). */
    setQuery(q) { history.replaceState(history.state, '', `#${path}${q ? `?${q}` : ''}`); curKey = location.hash; },
    rerender: render,
  };
  let out;
  try { out = view(ctx); } catch (e) { console.error(e); out = notFound(ctx); }
  viewEl.innerHTML = `<div class="view">${out.html}</div>`;
  appEl.classList.toggle('has-pbar', !!viewEl.querySelector('.pbar')); // not :has(), which older phones do not know
  appEl.classList.toggle('has-fab', !!viewEl.querySelector('.fab'));
  translate(viewEl); noteKorean(viewEl.firstElementChild);
  document.title = out.title ? `${inLang(out.title)} · MAISON NOTE` : 'MAISON NOTE';
  try { cleanup = out.mount ? out.mount(viewEl.firstElementChild, ctx) || null : null; } catch (e) { console.error(e); }
  // The chosen word of a sideways row must be on screen, wherever it stands in the row.
  viewEl.querySelectorAll('.hnav, .subtabs, .chips, .seg').forEach((row) => {
    const on = row.scrollWidth > row.clientWidth && row.querySelector('.on');
    if (on) { const r = row.getBoundingClientRect(); const o = on.getBoundingClientRect(); if (o.right > r.right || o.left < r.left) row.scrollLeft += o.left - r.left - (r.width - o.width) / 2; }
  });
  renderTabs();
  renderedWeek = weekKey();
  const { y, n } = (!freshNav && scrolls.get(location.hash)) || { y: 0, n: [] };
  // Long lists load in pages: every list first gets back to the length it had, then the page to its place.
  if (y) regrow(viewEl, n);
  while (y && document.documentElement.scrollHeight < y + window.innerHeight + 200 && growGrids(viewEl, Infinity));
  window.scrollTo(0, y);
  growGrids(viewEl);
  topBtn.classList.remove('on');
  viewEl.focus({ preventScroll: true });
  freshNav = false;
  curKey = location.hash;
  // Pop-up ad: only when returning to the home screen after some browsing. It opens together with the
  // screen, never later, so it cannot slide under a finger that is already aiming at something else.
  if (path === '/' && popupDue() && !sheetOpen()) openPopup();
}

window.addEventListener('hashchange', () => {
  scrolls.set(curKey, { y: window.scrollY, n: grown(viewEl) });
  if (scrolls.size > 60) scrolls.delete(scrolls.keys().next().value);
  const known = history.state?.d; // back and forward come with the depth of their entry; a new entry has none yet
  if (navKind === null && known === undefined) navKind = 'push'; // an address typed by hand
  if (navKind === 'push') depth += 1;
  else if (navKind === null) depth = known;
  if (known !== depth) history.replaceState({ d: depth }, '');
  freshNav = navKind !== null;
  navKind = null;
  render();
});

function goBack() {
  if (depth > 0) history.back();
  else go('#/', { replace: true });
}

// ---- global clicks: wish hearts, back buttons, internal links ----------------------------------------
/** Shows the new state on every heart of this item or brand. */
function markHeart(attr, x, on) {
  document.querySelectorAll(`[${attr}="${CSS.escape(x.id)}"]`).forEach((b) => {
    b.classList.toggle('on', on);
    b.setAttribute('aria-pressed', String(on));
    b.setAttribute('aria-label', wishLabel(x, on));
  });
}
/** kind: what the storage does with it and what is said about it. */
const HEARTS = {
  'data-wish': { of: (id) => PROD.get(id), ids: () => store.wishIds(), flip: (id, at, pos) => store.toggleWish(id, at, pos), keep: (id) => store.wishedAt(id), now: priceNow, max: store.LIMIT.wish, what: '상품은' },
  'data-love': { of: (id) => BRAND.get(id), ids: () => store.lovedIds(), flip: (id, at, pos) => store.toggleLove(id, pos), keep: () => null, now: () => null, max: store.LIMIT.brands, what: '브랜드는' },
};
function onHeart(el, attr) {
  const h = HEARTS[attr]; const x = h.of(el.getAttribute(attr)); const before = h.keep(x.id); const pos = Math.max(0, h.ids().indexOf(x.id));
  const on = h.flip(x.id, h.now(x));
  if (on === null) { haptic('error'); toast('저장하지 못했어요. 기기 저장 공간을 확인해 주세요.'); return; }
  if (on === 'full') { haptic('error'); toast(`${h.what} ${h.max}개까지 찜할 수 있어요. 몇 개를 뺀 뒤 담아 주세요.`); return; }
  markHeart(attr, x, on);
  haptic(on ? 'success' : 'tick');
  if (on) toast('찜했어요', { t: '보기', fn: () => go(attr === 'data-love' ? '#/wish?v=brand' : '#/wish') });
  else toast('찜에서 뺐어요', { t: '되돌리기', fn: () => { if (h.flip(x.id, before || h.now(x), pos) === true) { markHeart(attr, x, true); haptic('success'); } } });
}
// The facts of an item are on their way as soon as a finger touches its card.
document.addEventListener('pointerdown', (e) => {
  const id = /^#\/p\/([a-z0-9-]+)/.exec(e.target.closest?.('a[href^="#/p/"]')?.getAttribute('href') || '')?.[1];
  if (id && detailsReady) loadItems([id]).catch(() => {}); // the page itself says so when it does not work
}, { passive: true });
document.addEventListener('click', (e) => {
  if (e.ctrlKey || e.metaKey || e.shiftKey) return; // a new tab or window, as the browser does it
  for (const attr of Object.keys(HEARTS)) {
    const h = e.target.closest(`[${attr}]`);
    if (h) { e.preventDefault(); onHeart(h, attr); return; }
  }
  if (e.target.closest('[data-lang]')) { langSheet(); return; }
  if (e.target.closest('[data-act="back"]')) { e.preventDefault(); goBack(); return; }
  const ext = e.target.closest('a[data-ext]');
  if (ext) { e.preventDefault(); openExternal(ext.getAttribute('href')); return; } // credits, licences
  const a = e.target.closest('a[href^="#/"]');
  if (a) {
    const href = a.getAttribute('href');
    if (href === location.hash || (href === '#/' && parseHash().path === '/')) {
      e.preventDefault(); closeAllSheets();
      window.scrollTo({ top: 0, behavior: 'smooth' }); // re-tap on the current screen = back to top
      return;
    }
    e.preventDefault();
    if (a.dataset.tab) {
      // In the app tab switches replace the current entry (Android bottom-navigation convention): they never
      // pile up, so the back button walks real steps and then leaves the app. In a browser every page counts.
      haptic('tick');
      go(href, { replace: isNative() });
    } else {
      go(href);
    }
  }
});

/** Another language needs its dictionary from the first line on, so the app starts again. */
function langSheet() {
  const s = openSheet({ title: '언어', body: `<div class="langs">${Object.entries(NAMES).map(([k, l]) => `<button data-code="${k}" lang="${k}" translate="no" class="${k === LANG ? 'on' : ''}"${k === LANG ? ' aria-current="true"' : ''}>${l}</button>`).join('')}</div>` });
  s.sheet.querySelector('.langs').addEventListener('click', (e) => { // removed with the sheet
    const b = e.target.closest('[data-code]'); if (!b) return;
    if (b.dataset.code === LANG) { closeSheet(s); return; }
    if (!store.setLang(b.dataset.code)) { toast('저장하지 못했어요. 기기 저장 공간을 확인해 주세요.'); return; }
    location.reload();
  });
}

store.subscribe(renderWishCount);

// ---- long lists and the back-to-top button --------------------------------------------------------------
let ticking = false;
window.addEventListener('scroll', () => {
  if (ticking) return;
  ticking = true;
  requestAnimationFrame(() => {
    ticking = false;
    growGrids(viewEl);
    topBtn.classList.toggle('on', window.scrollY > 2400);
  });
}, { passive: true });
topBtn.addEventListener('click', () => window.scrollTo({ top: 0, behavior: 'smooth' }));
setNav(go);

// ---- Android shell hooks ---------------------------------------------------------------------------------
let lastBack = 0;
window.__onAndroidBack = () => {
  if (sheetOpen()) { closeSheet(); return true; }
  if (depth > 0) { history.back(); return true; }
  if (parseHash().path !== '/') { go('#/', { replace: true }); return true; }
  const now = Date.now();
  if (now - lastBack < 2000) return false; // the shell closes the app
  lastBack = now;
  toast("'뒤로' 버튼을 한 번 더 누르면 종료돼요");
  return true;
};
window.__onAndroidPause = () => {};
window.__onAndroidResume = () => {
  // The weekly index and theme change on Monday: refresh if the app was left open across the change.
  const p = parseHash().path;
  if (weekKey() !== renderedWeek && (p === '/' || p === '/index')) { scrolls.delete(location.hash); render(); }
};

// ---- start ---------------------------------------------------------------------------------------------
if ('scrollRestoration' in history) history.scrollRestoration = 'manual';
history.replaceState({ d: depth }, '', location.hash.length > 1 ? location.href : '#/');
function boot() {
  render();
  // The long texts are read once the first screen is on the display (see data.js).
  requestAnimationFrame(() => setTimeout(() => loadAll().then(() => { startPrices(); renderWishCount(); setTimeout(warmSearch, 1500); }).catch(console.error), 60));
  mountSideAds();
  nativeReady();
}
startLang().catch((e) => console.error(e)).then(boot); // without the dictionary the app stays in Korean
window.addEventListener('error', (e) => { console.error(e.error || e.message); });
