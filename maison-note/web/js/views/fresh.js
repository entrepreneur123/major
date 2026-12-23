// 신상 and 베스트. New: the day each house put the item in its own shop (picks.js), week by week, counted from today.
// Best: what the press names now, the models a house is known for, and what a house keeps in its own best seller corner.
// No ranking of ours and no sales figures.
import { TAX, hasPhoto } from '../data.js';
import { PROD, BRAND } from '../engine.js';
import { TREND } from '../editorial.js';
import { topbar, searchBtn, homeNav, footer, empty, grid, rail, secHead, fold } from '../comp.js';
import { esc, haptic, keepFocus } from '../ui.js';

let PICKS = null; // { at, NEW: [[id, day]], SEASON: [[id, line]], ICON: [id], BEST: [id] }
const load = () => (PICKS ? null : import('../picks.js').then((m) => { PICKS = m; }));
fresh.load = load; best.load = load;

const DAY = 864e5;
const dayOf = (s) => new Date(`${s}T00:00:00`);
const monday = (d) => { const x = new Date(d.getFullYear(), d.getMonth(), d.getDate()); x.setDate(x.getDate() - ((x.getDay() + 6) % 7)); return x; };
/** The week an item came out in, said from today: this week, last week, then "12월 2주차". */
export function weekName(day, now = new Date()) {
  const m = monday(dayOf(day)); const n = Math.round((monday(now) - m) / DAY / 7);
  if (n <= 0) return '이번 주';
  if (n === 1) return '지난주';
  const th = new Date(m); th.setDate(th.getDate() + 3); // a week belongs to the month of its Thursday
  return `${th.getMonth() + 1}월 ${Math.ceil(th.getDate() / 7)}주차`;
}
const CATS = ['bag', 'clothing', 'shoes', 'jewelry', 'watch', 'acc', 'beauty', 'home'];
const chip = (on, attr, l) => `<button class="chip ${on ? 'on' : ''}" ${attr} aria-pressed="${on}">${esc(l)}</button>`;
const bar = (c, g, has) => `<div class="chips tchips" role="group" aria-label="성별과 종류">${[['W', '여성'], ['M', '남성']].map(([id, l]) => chip(g === id, `data-g="${id}"`, l)).join('')}<i class="sep"></i>${[['', '전체'], ...CATS.filter((id) => has.has(id)).map((id) => [id, TAX.cat.find((x) => x.id === id).label])].map(([id, l]) => chip(c === id, `data-k="${id}"`, l)).join('')}</div>`;
const fits = (p, c, g) => p && (!c || p.c === c) && (!g || p.g.includes(g) || p.g.includes('U'));
const items = (l) => l.map((id) => PROD.get(id)).filter(Boolean);

/** A screen with the wearer and kind chips on top; body(c, g) draws what is under them. */
function screen(ctx, tab, title, has, body) {
  let c = CATS.includes(ctx.query.get('k')) ? ctx.query.get('k') : ''; let g = /^[WM]$/.test(ctx.query.get('g') || '') ? ctx.query.get('g') : '';
  const draw = () => bar(c, g, has) + body(c, g);
  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav(tab)}<div data-res>${draw()}</div>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const onClick = (e) => {
      const b = e.target.closest('[data-g], [data-k]'); if (!b) return;
      if (b.dataset.g) g = g === b.dataset.g ? '' : b.dataset.g; else c = b.dataset.k;
      ctx.setQuery([g && `g=${g}`, c && `k=${c}`].filter(Boolean).join('&'));
      const x = res.querySelector('.tchips').scrollLeft;
      keepFocus(res, () => { res.innerHTML = draw(); }); res.querySelector('.tchips').scrollLeft = x; haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title };
}

export function fresh(ctx) {
  const NEW = PICKS.NEW.map(([id, d]) => [PROD.get(id), d]).filter(([p]) => p); const S = PICKS.SEASON.map(([id, l]) => [PROD.get(id), l]).filter(([p]) => p);
  const body = (c, g) => {
    const weeks = new Map(); for (const [p, d] of NEW) if (fits(p, c, g)) { const w = weekName(d); if (!weeks.has(w)) weeks.set(w, []); weeks.get(w).push(p); }
    const lines = new Map(); for (const [p, l] of S) if (fits(p, c, g)) { const k = `${BRAND.get(p.b).k} ${l}`; if (!lines.has(k)) lines.set(k, []); lines.get(k).push(p); }
    const parts = [...weeks].map(([w, l], i) => ({ h: `<div class="pad">${secHead(w)}</div>`, l, i })); const season = [...lines].map(([k, l]) => `<section class="section flush"><div class="pad">${secHead(k)}</div>${rail(l.slice(0, 14))}</section>`);
    if (!parts.length && !season.length) return empty('이 조건에 맞는 신상품이 아직 없어요.');
    // the newest week first, then the famous houses' current collections, then the weeks before
    return parts.map(({ h, l, i }) => `<section class="section flush">${h}<div class="lookg">${grid(l)}</div></section>${i === 0 ? season.join('') : ''}`).join('') || season.join('');
  };
  return screen(ctx, 'new', '신상', new Set([...NEW, ...S].map(([p]) => p.c)), body);
}

export function best(ctx) {
  const why = new Map(TREND.hot.filter((h) => h.pid && PROD.get(h.pid)).map((h) => [h.pid, h.why])); const hot = items([...why.keys()]).sort((a, b) => hasPhoto(b) - hasPhoto(a));
  const icon = items(PICKS.ICON); const own = items(PICKS.BEST);
  const body = (c, g) => {
    const [h, i, o] = [hot, icon, own].map((l) => l.filter((p) => fits(p, c, g)));
    if (!h.length && !i.length && !o.length) return empty('이 조건에 맞는 상품이 아직 없어요.');
    return [
      h.length > 1 ? `<section class="section flush"><div class="pad">${secHead('지금 화제', { more: '#/trend?v=hot' })}</div>${rail(h)}</section>` : '',
      i.length ? `<section class="section flush"><div class="pad">${secHead('하우스 대표 모델')}</div><div class="lookg">${grid(i)}</div></section>` : '',
      o.length ? `<section class="section flush"><div class="pad">${secHead('공식몰 베스트셀러')}</div><div class="lookg">${grid(o)}</div></section>` : '',
      `<div class="folds">${fold('고른 기준', `<div class="srcs"><span>지금 화제: 언론 보도와 패션 검색 사이트의 발표</span><span>하우스 대표 모델: 브랜드가 오래 이어 온 라인</span><span>공식몰 베스트셀러: 브랜드 공식몰의 베스트셀러 코너에 있던 상품</span><span>${esc(PICKS.AT.slice(0, 7).replace('-', '.'))} 확인</span><span>순위나 판매량은 매기지 않아요.</span></div>`)}</div>`,
    ].join('');
  };
  return screen(ctx, 'best', '베스트 상품', new Set([...hot, ...icon, ...own].map((p) => p.c)), body);
}
