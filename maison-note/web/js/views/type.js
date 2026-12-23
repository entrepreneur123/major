// One garment/product type: what it is, which brands are known for it, what it costs, how to choose.
import { PRODUCTS, TAX, hasPhoto } from '../data.js';
import { SUB, CAT, FAME, itemsOf, sigItem, sortProducts, bandOf, showcase } from '../engine.js';
import { GUIDES, TREND } from '../editorial.js';
import { topbar, searchBtn, secHead, grid, rail, footer, empty, bMark, pImg, looksOf, lookRow, WEAR, fold } from '../comp.js';
import { ladder, ro } from '../grade.js';
import { adBanner } from '../ads.js';
import { esc } from '../ui.js';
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
  const by = new Map(); // a brand known for several models of this type gets one row
  for (const { b, t } of list) by.set(b, [...(by.get(b) || []), t]);
  return `<div class="fame">${[...by].map(([b, ts]) => {
    const it = ts.map((t) => sigItem(b.id, { s: sid, t })).find((p) => p && hasPhoto(p)); // no logo tile here: the logo is already on the row
    return `<a href="#/b/${b.id}"><div class="fm">${bMark(b, 'list')}<span class="ko">${esc(b.k)}</span></div><div class="fx"><p>${esc(ts.join(', '))}</p></div>${it ? pImg(it, 'th', { sizes: '64px' }) : ''}</a>`;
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
  const tr = TREND.trends.filter((t) => t.f?.s?.includes(s.id));
  // Shortcuts into the filtered list; only those that lead somewhere and narrow it down.
  const count = (fn) => items.filter(fn).length;
  const quick = [['g=W', '여성', count((p) => p.g.includes('W'))], ['g=M', '남성', count((p) => p.g.includes('M'))], ['g=U', '공용', count((p) => p.g.includes('U'))], ['lv=entry', '입문', count((p) => p.lv === 'entry')], ['lv=high', '상위 라인', count((p) => p.lv === 'high')], ['lg=none', '로고리스', count((p) => p.lg === 'none')], ['ph=price', '정가 확인', count((p) => p.pAt)]].filter(([, , k]) => k && k < items.length);
  const photos = showcase(items, 8, { perBrand: 1 }); const looks = looksOf(s.id);

  const few = items.length < 6; // few items: show them first instead of a rail
  const rest = items.length > 36 ? items.slice(0, 36) : items; // a long list goes on in the shop screen, which loads as one scrolls
  const full = `<section class="section flush">${items.length ? `<div class="pad">${secHead('전체', { more: base, moreLabel: '필터·정렬' })}</div>${grid(rest)}${items.length > 36 ? `<div class="pad"><a class="btn ghost block" href="${base}">${items.length.toLocaleString('ko-KR')}개 모두 보기</a></div>` : ''}` : empty('이 종류에는 아직 소개한 상품이 없어요.')}</section>`;
  const html = `
${topbar({ back: true, title: s.label, right: searchBtn() })}
<header class="ghead"><h2 class="h1">${esc(s.label)}</h2>${g?.d ? `<p>${esc(g.d)}</p>` : ''}</header>
${quick.length ? `<div class="chips gchips">${quick.map(([q, l]) => `<a class="chip" href="${base}&${q}">${l}</a>`).join('')}</div>` : ''}
${fame.length ? `<section class="section">${secHead(`${s.label}${ro(s.label)} 유명한 브랜드`)}${fameRows(fame.slice(0, 12), s.id)}</section>` : ''}
${items.length > 5 ? `<section class="section flush"><div class="pad">${secHead('먼저 볼 만한 상품', { more: base })}</div>${rail(photos)}</section>` : full}
${looks.length ? `<section class="section">${secHead(WEAR[s.cat]?.[0] || '이렇게 써요')}${lookRow(looks.slice(0, 4))}</section>` : ''}
${g ? `<section class="section">${secHead('고를 때 볼 것')}<ul class="ticks">${(g.look || []).map((x) => `<li>${esc(x)}</li>`).join('')}</ul>
  <dl class="qa">${g.size ? `<div><dt>사이즈</dt><dd>${esc(g.size)}</dd></div>` : ''}${g.care ? `<div><dt>관리</dt><dd>${esc(g.care)}</dd></div>` : ''}${g.vs ? `<div><dt>비슷한 종류</dt><dd>${esc(g.vs)}</dd></div>` : ''}</dl></section>` : ''}
${adBanner('list')}
${tr.length ? `<section class="section">${secHead('지금 이 종류의 트렌드')}<div class="tlist">${tr.map((t) => `<a class="trow" href="#/trend/${t.id}"><div class="k">${esc(t.k)}</div></a>`).join('')}</div></section>` : ''}
${few ? '' : full}
<div class="folds">
${fold('가격대', items.length ? `${bandChart(items, base)}` : '')}
${fold('급별 대표 모델', items.length >= 12 ? `${ladder(items, 12)}<p class="cnote"><a class="link" href="#/info/grade">기준 보기</a></p>` : '')}
</div>
${g?.near?.length ? `<section class="section">${secHead('함께 볼 종류')}<div class="chips wrap">${g.near.filter((x) => SUB.has(x)).map((x) => `<a class="chip" href="#/type/${x}">${esc(SUB.get(x).label)}</a>`).join('')}</div></section>` : ''}
${footer()}`;
  return { html, title: s.label };
}
