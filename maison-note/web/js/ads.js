// Ad slots. The app earns from ads, never from the editorial lists: ads are chosen here, are always
// labelled "광고", never sit inside a ranked list or a product grid, and never look like one of our items.
//
// To run a real campaign, add a record to ADS (and its image to web/ads/). Slots:
//   'home' 'list' 'item' 'talk'  banner between sections (phones and up)
//   'side'                columns beside the app on wide screens (tablets, foldables, web)
//   'popup'               bottom sheet on the home screen, at most once a day
// { id, slots, t, d, cta, href, img?, w?, h?, from?, to?, sample? }
// from/to are dates ('2026-12-01'); href is '#/…' (in the app) or 'https://…' (opens the browser).
import { esc, openSheet, closeSheet, openExternal, nav } from './ui.js';
import * as store from './store.js';
import { DEMO } from './data.js';
import { icon } from './icons.js';

export const ADS = [
  { id: 'sample-banner', sample: 1, slots: ['home'], t: '브랜드 배너가 들어가는 자리예요', d: '화면 사이에 한 칸만 놓고, 추천 목록과는 섞지 않아요.', cta: '광고 원칙 보기', href: '#/info/ads' },
  { id: 'sample-side', sample: 1, slots: ['side'], t: '옆 배너 자리', d: '태블릿과 웹처럼 넓은 화면에서만 보여요.', cta: '광고 원칙', href: '#/info/ads' },
  { id: 'sample-popup', sample: 1, slots: ['popup'], t: '팝업 광고가 들어가는 자리예요', d: '하루에 한 번만, 상품을 몇 개 둘러본 뒤 홈에서만 보여요. 앱을 켜자마자 뜨지 않아요.', cta: '광고 원칙 보기', href: '#/info/ads' },
];
export const RULES = { itemsBeforePopup: 3 };

const day = (d = new Date()) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
const live = (a, now) => (!a.from || a.from <= now) && (!a.to || now <= a.to);
/** The ad for a slot today: campaigns take turns by day. An empty slot stays empty; a sample shows only where it is asked for. */
export function adFor(slot, now = day(), sample = false) {
  const all = ADS.filter((a) => a.slots.includes(slot) && live(a, now));
  const paid = all.filter((a) => !a.sample);
  const pool = paid.length || !DEMO || !sample ? paid : all;
  return pool.length ? pool[Math.floor(Date.parse(now) / 864e5) % pool.length] : null;
}

const mark = (a) => `<span class="ad-m">광고${a.sample ? ' 예시' : ''}</span>`;
const inner = (a) => `${a.img ? `<img src="${esc(a.img)}" alt="${esc(a.t)}" width="${a.w || 600}" height="${a.h || 300}" loading="lazy" decoding="async">` : ''}<span class="ad-t">${esc(a.t)}</span>${a.d ? `<span class="ad-d">${esc(a.d)}</span>` : ''}<span class="ad-c">${esc(a.cta || '자세히 보기')} ${icon('right')}</span>`;
const linkAttr = (a) => (a.href.startsWith('#/') ? `href="${esc(a.href)}"` : `href="${esc(a.href)}" data-ext rel="sponsored"`);

/** Banner between sections. */
export function adBanner(slot, sample) {
  const a = adFor(slot, day(), sample);
  return a ? `<aside class="ad" aria-label="광고"><a ${linkAttr(a)}>${mark(a)}${inner(a)}</a></aside>` : '';
}
/** Fills the columns beside the app (shown by CSS only where there is room). */
export function mountSideAds() {
  const a = adFor('side');
  if (!a) return;
  document.body.classList.add('has-side'); // the page moves over a little to make room (wide.css)
  for (const side of ['l', 'r']) {
    const el = document.createElement('aside');
    el.className = `ad-side ${side}`; el.setAttribute('aria-label', '광고');
    el.innerHTML = `<a ${linkAttr(a)}>${mark(a)}${inner(a)}</a>`;
    document.body.append(el);
  }
}

let closedUntil = ''; // also kept here, so that the choice holds when the device cannot store anything
let itemsSeen = 0; // product pages opened since the app started
export const countItem = () => { itemsSeen += 1; };
/** Opens the pop-up. Closing is always one tap (X, 닫기, the dimmed area or the back button). */
export function openPopup(a = adFor('popup', day(), true)) {
  if (!a) return null;
  closedUntil = day();
  store.setPopupDay(closedUntil);
  const s = openSheet({
    title: a.sample ? '광고 예시' : '광고', cls: 'ad-pop',
    body: `<a class="ad-pb" ${linkAttr(a)}>${inner(a)}</a>`,
    foot: '<button class="btn ghost" data-week>7일 동안 보지 않기</button><button class="btn primary" data-ok>닫기</button>',
  });
  s.sheet.querySelector('[data-ok]').addEventListener('click', () => closeSheet(s));
  s.sheet.querySelector('[data-week]').addEventListener('click', () => { closedUntil = day(new Date(Date.now() + 7 * 864e5)); store.setPopupDay(closedUntil); closeSheet(s); });
  // The app's own link handler sits on document; close first, then follow the link.
  s.sheet.querySelector('.ad-pb').addEventListener('click', (e) => { e.preventDefault(); e.stopPropagation(); closeSheet(s); if (a.href.startsWith('#/')) nav(a.href); else openExternal(a.href); });
  return s;
}
/** Is the pop-up due? Never at launch, only after some browsing, and at most once a day. */
export const popupDue = () => itemsSeen >= RULES.itemsBeforePopup && store.popupDay() < day() && closedUntil < day() && Boolean(adFor('popup'));
