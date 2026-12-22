// Trends: what published sources report as in fashion, each with outlet, date and link.
// Nothing here is our own popularity claim: hot items, reports and news all cite their source.
import { TREND } from '../editorial.js';
import { PROD, BRAND, SUB, filterProducts, filterFrom, sortProducts, showcase, label, serializeFilter } from '../engine.js';
import { topbar, searchBtn, secHead, grid, footer, empty, bMark, pImg, priceHTML, heroPicks } from '../comp.js';
import { hasPhoto, TAX } from '../data.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

const dot = (d) => String(d || '').replace(/-/g, '.');
export const srcLine = (s) => `<span class="src">${esc(s.pub)}${s.date ? ` · ${esc(dot(s.date))}` : ''}</span>`;
const KINDS = { bag: '가방', clothing: '의류', shoes: '신발', jewelry: '주얼리', watch: '시계', acc: '액세서리', beauty: '향수·뷰티', color: '컬러', material: '소재', pattern: '패턴', mood: '무드', styling: '스타일링' };
export const trendItems = (t) => {
  const f = filterFrom({ tr: [t.id] });
  const named = new Set(t.ids || []);
  return sortProducts(filterProducts(f), 'editor').sort((x, y) => Number(named.has(y.id)) - Number(named.has(x.id)));
};

/** One reported hot item: linked to the catalogue entry when we have it. */
export function hotRow(h) {
  const b = BRAND.get(h.b); const p = h.pid && PROD.get(h.pid);
  const inner = `${p ? pImg(p, 'th', { sizes: '64px' }) : `<span class="nop nop-thumb th"><span class="nop-m">${bMark(b, 'thumb')}</span></span>`}<div class="hx"><div class="b">${bMark(b, 'row')}</div><b>${esc(h.k)}</b><p>${esc(h.why)}</p>${srcLine(h.src)}${p ? `<span class="price">${priceHTML(p)}</span>` : ''}</div>`;
  return p ? `<a class="hot" href="#/p/${p.id}">${inner}</a>` : `<a class="hot" href="#/b/${b.id}${h.c ? `?c=${h.c}` : ''}">${inner}</a>`;
}
export const newsRow = (n) => { const b = n.b && BRAND.get(n.b); return `<a href="${esc(n.src.url)}" data-ext>${b ? `<div class="b">${bMark(b, 'row')}</div>` : ''}<b>${esc(n.t)}</b><p>${esc(n.d)}</p><span class="src">${esc(dot(n.date))} · ${esc(n.src.pub)}</span></a>`; };

const TABS = [['trend', '트렌드'], ['hot', '화제의 제품'], ['news', '브랜드 소식'], ['korea', '국내 보도'], ['report', '리포트']];

export function trends(ctx) {
  let v = TABS.some(([id]) => id === ctx.query.get('v')) ? ctx.query.get('v') : 'trend';
  let k = KINDS[ctx.query.get('k')] ? ctx.query.get('k') : '';
  const body = () => {
    if (v === 'hot') {
      const cats = TAX.cat.filter((c) => TREND.hot.some((h) => h.c === c.id));
      if (k && !cats.some((c) => c.id === k)) k = '';
      const list = TREND.hot.filter((h) => !k || h.c === k);
      return `<div class="chips tchips">${[['', '전체'], ...cats.map((c) => [c.id, c.label])].map(([id, l]) => `<button class="chip ${k === id ? 'on' : ''}" data-k="${id}" aria-pressed="${k === id}">${esc(l)}</button>`).join('')}</div>
        <p class="cnote pad">기사와 공개 리포트가 화제로 꼽은 제품이에요. 메종 노트가 판매량을 집계한 순위가 아니에요.</p><div class="hots pad">${list.map(hotRow).join('')}</div>`;
    }
    if (v === 'news') return `<div class="news pad">${TREND.news.map(newsRow).join('')}</div>`;
    if (v === 'korea') return `<div class="news pad">${TREND.korea.map((x) => `<a href="${esc(x.src.url)}" data-ext><b>${esc(x.k)}</b><p>${esc(x.d)}</p>${srcLine(x.src)}</a>`).join('')}</div>`;
    if (v === 'report') {
      return TREND.reports.map((r) => `<section class="section">${secHead(r.k, { sub: `${r.src.pub} · ${dot(r.date)}` })}${r.d ? `<p class="rp">${esc(r.d)}</p>` : ''}${r.list?.length ? `<ol class="rank">${r.list.map((x) => `<li><span>${esc(x.rank)}</span>${esc(x.t)}</li>`).join('')}</ol>` : ''}<p class="rp"><a class="link" href="${esc(r.src.url)}" data-ext>원문 보기</a></p></section>`).join('');
    }
    const kinds = [...new Set(TREND.trends.map((t) => t.kind))].filter((x) => KINDS[x]);
    if (k && !kinds.includes(k)) k = '';
    const list = TREND.trends.filter((t) => !k || t.kind === k);
    return `<div class="chips tchips">${[['', '전체'], ...kinds.map((x) => [x, KINDS[x]])].map(([id, l]) => `<button class="chip ${k === id ? 'on' : ''}" data-k="${id}" aria-pressed="${k === id}">${esc(l)}</button>`).join('')}</div>
      <div class="tgrid pad">${list.map((t) => { const items = trendItems(t); const pics = heroPicks(showcase(items, 6, { perBrand: 1, photo: 40, seed: t.id }), 3).filter(hasPhoto);
    return `<a class="tcard" href="#/trend/${t.id}">${pics.length ? `<div class="tp n${pics.length}">${pics.map((p) => pImg(p, '', { sizes: '30vw' })).join('')}</div>` : ''}<div class="tx"><span class="kicker">${esc(KINDS[t.kind] || '')}${t.status ? ` · ${esc(t.status)}` : ''}</span><b>${esc(t.k)}</b><p>${esc(t.d)}</p><span class="src">상품 ${items.length} · 출처 ${t.src.length}</span></div></a>`; }).join('')}</div>`;
  };
  const tabs = () => `<div class="seg" role="tablist" aria-label="트렌드">${TABS.filter(([id]) => ({ trend: TREND.trends, hot: TREND.hot, news: TREND.news, korea: TREND.korea, report: TREND.reports })[id].length).map(([id, l]) => `<button role="tab" data-tv="${id}" class="${v === id ? 'on' : ''}" aria-selected="${v === id}">${l}</button>`).join('')}</div>`;
  const html = `${topbar({ title: '트렌드', right: searchBtn() })}<div data-tabs>${tabs()}</div>
<p class="cnote pad" style="padding-top:12px">${esc(dot(TREND.checked))}에 확인한 기사와 리포트를 바탕으로 정리했어요. 모든 항목에 출처가 있어요.</p>
<div data-res>${TREND.trends.length ? body() : empty('트렌드를 준비하고 있어요.')}</div>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const upd = () => { ctx.setQuery([v !== 'trend' && `v=${v}`, k && `k=${k}`].filter(Boolean).join('&')); root.querySelector('[data-tabs]').innerHTML = tabs(); res.innerHTML = body(); haptic('tick'); };
    const onClick = (e) => {
      const t = e.target.closest('[data-tv]'); if (t) { v = t.dataset.tv; k = ''; upd(); return; }
      const c = e.target.closest('[data-k]'); if (c) { k = c.dataset.k; upd(); }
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
${pics.length === 3 ? `<div class="hero-img slim">${pics.map((p) => pImg(p)).join('')}</div>` : ''}
<header class="ghead"><div class="kicker">${esc([KINDS[t.kind], t.season, t.status].filter(Boolean).join(' · '))}</div><h2 class="h1">${esc(t.k)}</h2><p>${esc(t.body || t.d)}</p></header>
${t.how?.length ? `<section class="section">${secHead('이렇게 입고 들어요')}<ul class="ticks">${t.how.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></section>` : ''}
${brands.length ? `<section class="section">${secHead('기사에 나온 브랜드')}<div class="wall">${brands.map((b) => `<a href="#/b/${b.id}" aria-label="${esc(b.n)}">${bMark(b, 'wall')}</a>`).join('')}</div></section>` : ''}
${t.m?.length || t.a?.length || t.f?.s?.length ? `<section class="section">${secHead('이어서 보기')}<div class="chips wrap">${(t.f?.s || []).filter((x) => SUB.has(x)).map((x) => `<a class="chip" href="#/type/${x}">${esc(SUB.get(x).label)}</a>`).join('')}${(t.m || []).map((x) => `<a class="chip" href="#/g/mood/${x}">${esc(label('mood', x))}</a>`).join('')}${(t.a || []).map((x) => `<a class="chip" href="#/g/age/${x}">${esc(label('age', x))}</a>`).join('')}</div></section>` : ''}
<section class="section flush">${items.length ? `<div class="pad">${secHead('이 트렌드의 상품', { sub: `${items.length}개 · 메종 노트가 조건에 맞춰 골랐어요`, more: link, moreLabel: '필터·정렬' })}</div>${grid(items)}` : empty('아직 이 트렌드에 맞는 상품이 없어요.')}</section>
<section class="section">${secHead('출처')}<div class="news">${t.src.map((s) => `<a href="${esc(s.url)}" data-ext><b>${esc(s.t)}</b>${srcLine(s)}</a>`).join('')}</div></section>
${more.length ? `<section class="section">${secHead('비슷한 트렌드')}<div class="tlist">${more.map((x) => `<a class="trow" href="#/trend/${x.id}"><div><div class="k">${esc(x.k)}</div><div class="d">${esc(x.d)}</div></div>${icon('right')}</a>`).join('')}</div></section>` : ''}
${footer()}`;
  return { html, title: t.k };
}
