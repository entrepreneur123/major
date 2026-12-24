// Trends: what published sources report as in fashion, each with outlet, date and link.
// Nothing here is our own popularity claim: hot items, reports and news all cite their source.
import { TREND } from '../editorial.js';
import { PROD, BRAND, SUB, filterFrom, sortProducts, showcase, label, serializeFilter, inTrend, OWN } from '../engine.js';
import { topbar, searchBtn, secHead, gridTop, footer, empty, bMark, pImg, heroPicks, logoTile, homeNav, cover, srcFold } from '../comp.js';
import { hasPhoto, TAX } from '../data.js';
import { esc, haptic, keepFocus } from '../ui.js';
import notFound from './notfound.js';

const dot = (d) => String(d || '').replace(/-/g, '.');
const KINDS = { bag: '가방', clothing: '의류', shoes: '신발', jewelry: '주얼리', watch: '시계', acc: '액세서리', beauty: '향수·뷰티', color: '컬러', material: '소재', pattern: '패턴', mood: '무드', styling: '스타일링' };
export const trendItems = (t, list) => {
  const named = new Set(t.ids || []);
  return sortProducts(inTrend(t.id, list), 'editor').sort((x, y) => Number(named.has(y.id)) - Number(named.has(x.id)));
};

/** One reported hot item: linked to the catalogue entry when we have it. */
export function hotRow(h) {
  const b = BRAND.get(h.b); const p = h.pid && PROD.get(h.pid);
  const inner = `${p ? pImg(p, 'th', { sizes: '84px', tile: 'thumb' }) : logoTile(b, 'th')}<div class="hx"><div class="b">${esc(b.k)}</div><b>${esc(h.k)}</b><p>${esc(h.why)}</p></div>`;
  return p ? `<a class="hot" href="#/p/${p.id}">${inner}</a>` : `<a class="hot" href="#/b/${b.id}${h.c ? `?c=${h.c}` : ''}">${inner}</a>`;
}
export const newsRow = (n, logo = true) => { const b = logo && n.b && BRAND.get(n.b); return `<a href="${esc(n.src.url)}" data-ext>${b ? `<div class="b">${esc(b.k)}</div>` : ''}<b>${esc(n.t)}</b><p>${esc(n.d)}</p><span class="src">${esc(dot(n.date))}</span></a>`; };

const FIRST = 20; // reported items shown before "더 보기"
const TABS = [['trend', '트렌드'], ['hot', '화제의 제품'], ['news', '브랜드 소식'], ['korea', '국내 보도'], ['report', '리포트']];

export function trends(ctx) {
  let v = TABS.some(([id]) => id === ctx.query.get('v')) ? ctx.query.get('v') : 'trend';
  let k = KINDS[ctx.query.get('k')] ? ctx.query.get('k') : ''; let all = false;
  const body = () => {
    if (v === 'hot') {
      const cats = TAX.cat.filter((c) => TREND.hot.some((h) => h.c === c.id));
      if (k && !cats.some((c) => c.id === k)) k = '';
      const list = TREND.hot.filter((h) => !k || h.c === k);
      return `<div class="chips tchips">${[['', '전체'], ...cats.map((c) => [c.id, c.label])].map(([id, l]) => `<button class="chip ${k === id ? 'on' : ''}" data-k="${id}" aria-pressed="${k === id}">${esc(l)}</button>`).join('')}</div><div class="hots pad">${(all ? list : list.slice(0, FIRST)).map(hotRow).join('')}</div>${!all && list.length > FIRST ? `<div class="pad"><button class="btn ghost block" data-all>${list.length - FIRST}개 더 보기</button></div>` : ''}${srcFold(list.map((h) => h.src))}`;
    }
    if (v === 'news') return `<div class="news pad">${TREND.news.map((n) => newsRow(n)).join('')}</div>${srcFold(TREND.news.map((n) => ({ ...n.src, date: n.date })))}`;
    if (v === 'korea') return `<div class="news pad">${TREND.korea.map((x) => `<a href="${esc(x.src.url)}" data-ext><b>${esc(x.k)}</b><p>${esc(x.d)}</p></a>`).join('')}</div>${srcFold(TREND.korea.map((x) => x.src))}`;
    if (v === 'report') {
      return TREND.reports.map((r) => `<section class="section">${secHead(r.k, { sub: dot(r.date) })}${r.d ? `<p class="rp">${esc(r.d)}</p>` : ''}${r.list?.length ? `<ol class="rank">${r.list.map((x) => `<li><span>${esc(x.rank)}</span>${esc(x.t)}</li>`).join('')}</ol>` : ''}</section>`).join('') + srcFold(TREND.reports.map((r) => ({ ...r.src, date: r.date })));
    }
    const kinds = Object.keys(KINDS).filter((x) => TREND.trends.some((t) => t.kind === x));
    if (k && !kinds.includes(k)) k = '';
    const list = TREND.trends.filter((t) => !k || t.kind === k);
    return `<div class="chips tchips">${[['', '전체'], ...kinds.map((x) => [x, KINDS[x]])].map(([id, l]) => `<button class="chip ${k === id ? 'on' : ''}" data-k="${id}" aria-pressed="${k === id}">${esc(l)}</button>`).join('')}</div>
      <div class="tgrid pad">${list.map((t) => { const few = inTrend(t.id, OWN); const items = few.filter(hasPhoto).length > 2 ? few : inTrend(t.id); const pics = heroPicks(showcase(items, 6, { perBrand: 1, photo: 40, seed: t.id }), 3).filter(hasPhoto);
    return `<a class="tcard" href="#/trend/${t.id}">${pics.length ? `<div class="tp n${pics.length}">${pics.map((p) => pImg(p, '', { sizes: '30vw' })).join('')}</div>` : ''}<div class="tx"><b>${esc(t.k)}</b><p>${esc(t.d)}</p></div></a>`; }).join('')}</div>`;
  };
  const tabs = () => `<div class="seg" role="tablist" aria-label="트렌드">${TABS.filter(([id]) => ({ trend: TREND.trends, hot: TREND.hot, news: TREND.news, korea: TREND.korea, report: TREND.reports })[id].length).map(([id, l]) => `<button role="tab" data-tv="${id}" class="${v === id ? 'on' : ''}" aria-selected="${v === id}">${l}</button>`).join('')}</div>`;
  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('trend')}<h2 class="sr-only">트렌드</h2><div data-tabs>${tabs()}</div>
<p class="cnote pad">${esc(dot(TREND.checked))} 확인 · 최근 4개월 보도만 모았어요</p>
<div data-res>${TREND.trends.length ? body() : empty('트렌드를 준비하고 있어요.')}</div>
${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const upd = () => { ctx.setQuery([v !== 'trend' && `v=${v}`, k && `k=${k}`].filter(Boolean).join('&')); keepFocus(root, () => { root.querySelector('[data-tabs]').innerHTML = tabs(); res.innerHTML = body(); }); haptic('tick'); };
    const onClick = (e) => {
      const t = e.target.closest('[data-tv]'); if (t) { v = t.dataset.tv; k = ''; all = false; upd(); return; }
      if (e.target.closest('[data-all]')) { all = true; upd(); return; }
      const c = e.target.closest('[data-k]'); if (c) { k = c.dataset.k; all = false; upd(); }
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '트렌드' };
}

export function trend(ctx) {
  const t = TREND.trends.find((x) => x.id === ctx.params[0]);
  if (!t) return notFound(ctx);
  const items = trendItems(t);
  const pics = heroPicks(showcase(items, 8, { perBrand: 1, photo: 40, seed: t.id }), 3).filter(hasPhoto);
  const brands = (t.brands || []).map((id) => BRAND.get(id)).filter(Boolean);
  const link = `#/shop?${serializeFilter(filterFrom({ tr: [t.id] }))}`;
  const more = TREND.trends.filter((x) => x.id !== t.id && x.kind === t.kind).slice(0, 5);
  const html = `
${topbar({ back: true, title: '트렌드', right: searchBtn() })}
${cover(pics)}
<header class="ghead"><h2 class="h1">${esc(t.k)}</h2><p>${esc(t.body || t.d)}</p></header>
${t.how?.length ? `<section class="section">${secHead('이렇게 입고 들어요')}<ul class="ticks">${t.how.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></section>` : ''}
${brands.length ? `<section class="section">${secHead('기사에 나온 브랜드')}<div class="wall">${brands.map((b) => `<a href="#/b/${b.id}" aria-label="${esc(b.n)}">${bMark(b, 'wall')}</a>`).join('')}</div></section>` : ''}
${t.m?.length || t.a?.length || t.f?.s?.length ? `<section class="section">${secHead('이어서 보기')}<div class="chips wrap">${(t.f?.s || []).filter((x) => SUB.has(x)).map((x) => `<a class="chip" href="#/type/${x}">${esc(SUB.get(x).label)}</a>`).join('')}${(t.m || []).map((x) => `<a class="chip" href="#/g/mood/${x}">${esc(label('mood', x))}</a>`).join('')}${(t.a || []).map((x) => `<a class="chip" href="#/g/age/${x}">${esc(label('age', x))}</a>`).join('')}</div></section>` : ''}
<section class="section flush">${items.length ? `<div class="pad">${secHead('상품', { more: link, moreLabel: '필터·정렬' })}</div>${gridTop(items, link)}` : empty('아직 이 트렌드에 맞는 상품이 없어요.')}</section>
${more.length ? `<section class="section">${secHead('비슷한 트렌드')}<div class="tlist">${more.map((x) => `<a class="trow" href="#/trend/${x.id}"><div class="k">${esc(x.k)}</div></a>`).join('')}</div></section>` : ''}
${srcFold(t.src.map((x) => ({ url: x.url, pub: [x.pub, x.t].filter(Boolean).join(' · '), date: x.date })))}
${footer()}`;
  return { html, title: t.k };
}
