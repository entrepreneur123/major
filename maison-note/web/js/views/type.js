// One garment/product type: what it is, which brands are known for it, what it costs, how to choose.
import { PRODUCTS, TAX, hasPhoto } from '../data.js';
import { SUB, CAT, FAME, BRAND, itemsOf, sortProducts, bandOf, showcase } from '../engine.js';
import { GUIDES, TREND } from '../editorial.js';
import { topbar, searchBtn, secHead, grid, rail, footer, empty, bMark, pImg, looksOf, lookRow } from '../comp.js';
import { ladder } from '../grade.js';
import { adBanner } from '../ads.js';
import { esc } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

/** Small bar chart: how many items fall in each price band. */
export function bandChart(items, linkBase) {
  const m = new Map();
  for (const p of items) { const b = bandOf(p)?.id; if (b) m.set(b, (m.get(b) || 0) + 1); }
  const rows = TAX.price.filter((b) => m.has(b.id));
  if (!rows.length) return '';
  const max = Math.max(...m.values());
  return `<div class="bands">${rows.map((b) => `<a href="${linkBase}&pr=${b.id}"><span class="l">${esc(b.label)}</span><span class="b"><i style="width:${Math.max(3, Math.round((m.get(b.id) / max) * 100))}%"></i></span><span class="n">${m.get(b.id)}</span></a>`).join('')}</div>`;
}

export function fameRows(list, sid) {
  return `<div class="fame">${list.map(({ b, t, d }) => {
    const it = itemsOf(b.id, sid).find(hasPhoto); // no logo tile here: the logo is already on the row
    return `<a href="#/b/${b.id}"><div class="fm">${bMark(b, 'list')}</div><div class="fx"><b>${esc(t)}</b><p>${esc(d)}</p></div>${it ? pImg(it, 'th', { sizes: '56px' }) : icon('right')}</a>`;
  }).join('')}</div>`;
}

export default function type(ctx) {
  const s = SUB.get(ctx.params[0]);
  if (!s) return notFound(ctx);
  const cat = CAT.get(s.cat);
  const items = sortProducts(PRODUCTS.filter((p) => p.s === s.id), 'editor');
  const g = GUIDES.types?.[s.id];
  const fame = (FAME.get(s.id) || []).slice().sort((x, y) => itemsOf(y.b.id, s.id).length - itemsOf(x.b.id, s.id).length || (y.b.y || 0) - (x.b.y || 0));
  const base = `#/shop?c=${cat.id}&s=${s.id}`;
  const brands = [...new Set(items.map((p) => p.b))].map((id) => BRAND.get(id));
  const tr = TREND.trends.filter((t) => t.f?.s?.includes(s.id));
  // Shortcuts into the filtered list; only those that lead somewhere and narrow it down.
  const count = (fn) => items.filter(fn).length;
  const quick = [['g=W', '여성', count((p) => p.g.includes('W'))], ['g=M', '남성', count((p) => p.g.includes('M'))], ['g=U', '공용', count((p) => p.g.includes('U'))], ['lv=entry', '입문', count((p) => p.lv === 'entry')], ['lv=high', '하이엔드', count((p) => p.lv === 'high')], ['lg=none', '로고리스', count((p) => p.lg === 'none')], ['ph=price', '정가 확인', count((p) => p.pAt)]].filter(([, , k]) => k && k < items.length);
  const photos = showcase(items, 8, { perBrand: 1 }); const looks = looksOf(s.id);

  const html = `
${topbar({ back: true, title: s.label, right: searchBtn() })}
<header class="ghead"><div class="kicker"><a href="#/cat?v=${cat.id}">${esc(cat.label)}</a></div><h2 class="h1">${esc(s.label)}</h2>${g?.d ? `<p>${esc(g.d)}</p>` : ''}
  <div class="gmeta"><span>상품 <b>${items.length}</b></span><span>브랜드 <b>${brands.length}</b></span>${fame.length ? `<span>대표 브랜드 <b>${fame.length}</b></span>` : ''}</div></header>
${quick.length ? `<div class="chips gchips">${quick.map(([q, l, k]) => `<a class="chip" href="${base}&${q}">${l} <span class="n">${k}</span></a>`).join('')}</div>` : ''}
${fame.length ? `<section class="section">${secHead(`${s.label}로 유명한 브랜드`)}${fameRows(fame.slice(0, 12), s.id)}</section>` : ''}
${items.length > 5 ? `<section class="section flush"><div class="pad">${secHead('먼저 볼 만한 상품', { sub: '브랜드마다 하나씩 골랐어요', more: base })}</div>${rail(photos)}</section>` : ''}
${looks.length ? `<section class="section">${secHead('이렇게 입어요')}${lookRow(looks.slice(0, 4))}</section>` : ''}
${items.length ? `<section class="section">${secHead('가격대', { sub: '추정 가격을 포함한 상품 수예요' })}${bandChart(items, base)}</section>` : ''}
${items.length >= 12 ? `<section class="section">${secHead('급별 대표 모델', { sub: `${cat.label} 전체 가격과 견준 구분이에요`, more: '#/info/grade', moreLabel: '기준' })}${ladder(items, 12)}</section>` : ''}
${g ? `<section class="section">${secHead('고를 때 볼 것')}<ul class="ticks">${(g.look || []).map((x) => `<li>${esc(x)}</li>`).join('')}</ul>
  <dl class="qa">${g.size ? `<div><dt>사이즈</dt><dd>${esc(g.size)}</dd></div>` : ''}${g.care ? `<div><dt>관리</dt><dd>${esc(g.care)}</dd></div>` : ''}${g.vs ? `<div><dt>비슷한 종류</dt><dd>${esc(g.vs)}</dd></div>` : ''}</dl></section>` : ''}
${adBanner('list')}
${tr.length ? `<section class="section">${secHead('지금 이 종류의 트렌드')}<div class="tlist">${tr.map((t) => `<a class="trow" href="#/trend/${t.id}"><div><div class="k">${esc(t.k)}</div><div class="d">${esc(t.d)}</div></div>${icon('right')}</a>`).join('')}</div></section>` : ''}
<section class="section flush">${items.length ? `<div class="pad">${secHead(`${s.label} 전체`, { sub: `${items.length}개`, more: base, moreLabel: '필터·정렬' })}</div>${grid(items)}` : empty('이 종류에는 아직 소개한 상품이 없어요.')}</section>
${g?.near?.length ? `<section class="section">${secHead('함께 볼 종류')}<div class="chips wrap">${g.near.filter((x) => SUB.has(x)).map((x) => `<a class="chip" href="#/type/${x}">${esc(SUB.get(x).label)}</a>`).join('')}</div></section>` : ''}
${footer()}`;
  return { html, title: s.label };
}
