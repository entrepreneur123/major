// Guide page for one age band, mood, occasion, pattern or material.
import { BRANDS, TAX } from '../data.js';
import { filterProducts, filterFrom, showcase, SUB, sortProducts, optLabel, serializeFilter, opt, bandOf } from '../engine.js';
import { GUIDES, TREND } from '../editorial.js';
import { topbar, searchBtn, secHead, gridTop, rail, footer, empty, bMark, heroPicks, cover, faceOf, fold } from '../comp.js';
import { bandChart } from './type.js';
import { esc } from '../ui.js';
import notFound from './notfound.js';

const KIND = {
  age: { dim: 'a', tax: 'age', key: 'ages', word: '나이대', view: 'age' },
  mood: { dim: 'm', tax: 'mood', key: 'moods', word: '무드', view: 'mood' },
  occasion: { dim: 'o', tax: 'occasion', key: 'occasions', word: '상황', view: 'occasion' },
  pattern: { dim: 'pt', tax: 'pattern', key: 'patterns', word: '패턴', view: 'pattern' },
  material: { dim: 'mt', tax: 'material', key: 'materials', word: '소재', view: 'material' },
};
const chips = (list, href, lab) => `<div class="chips wrap">${list.map((x) => `<a class="chip" href="${href(x)}">${esc(lab(x))}</a>`).join('')}</div>`;

export default function guide(ctx) {
  const [kind, id] = ctx.params;
  const K = KIND[kind]; const o = K && opt(K.tax, id);
  if (!o) return notFound(ctx);
  const g = GUIDES[K.key]?.[id] || {};
  const items = sortProducts(filterProducts(filterFrom({ [K.dim]: [id] })), 'editor');
  // An item tagged with this mood alone represents it better than one tagged with four.
  const fit = (p) => { const v = p[K.dim]; return Array.isArray(v) ? 14 / v.length : 0; };
  const base = `#/shop?${serializeFilter(filterFrom({ [K.dim]: [id] }))}`;
  const front = heroPicks(showcase(items, 12, { perBrand: 1, photo: 40, seed: kind + id, fit }), 1)[0];
  const byCat = TAX.cat.map((c) => ({ c, list: items.filter((p) => p.c === c.id) })).filter((x) => x.list.length > 1);
  const brands = kind === 'mood' ? BRANDS.filter((b) => b.m?.includes(id)) : kind === 'age' ? BRANDS.filter((b) => b.a?.includes(id)) : [];
  const topBrands = brands.map((b) => ({ b, n: items.filter((p) => p.b === b.id).length })).sort((x, y) => y.n - x.n).slice(0, 16);
  const tr = kind === 'mood' ? TREND.trends.filter((t) => t.m?.includes(id)) : kind === 'age' ? TREND.trends.filter((t) => t.a?.includes(id)) : [];
  const kr = kind === 'age' ? TREND.korea.filter((k) => k.a?.includes(id)) : [];
  const siblings = TAX[K.tax].filter((x) => x.id !== id);
  const inItems = (fn) => items.some(fn);
  const plan = (g.plan || []).filter((x) => opt('price', x.p) && inItems((p) => bandOf(p)?.id === x.p));
  const types = (g.s || []).filter((x) => inItems((p) => p.s === x));
  const near = (g.near || []).map((x) => opt(K.tax, x)).filter(Boolean);

  const html = `
${topbar({ back: true, title: o.label, right: searchBtn() })}
${front && items.length > 5 ? cover(front, o.label, { face: kind === 'mood' ? faceOf(id) : 'f-sans' }) : ''}
<header class="ghead">${front && items.length > 5 ? '' : `<h2 class="h1">${esc(o.label)}</h2>`}${g.t ? `<p class="lead">${esc(g.t)}</p>` : ''}${g.d ? `<p>${esc(g.d)}</p>` : ''}</header>
${g.look?.length ? `<section class="section">${secHead('이런 것들이 이 무드를 만들어요')}<ul class="ticks">${g.look.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></section>` : ''}
${topBrands.length ? `<section class="section">${secHead('브랜드')}<div class="wall">${topBrands.map(({ b }) => `<a href="#/b/${b.id}" aria-label="${esc(b.n)}">${bMark(b, 'wall')}</a>`).join('')}</div></section>` : ''}
${byCat.slice(0, 4).map(({ c, list }) => `<section class="section flush"><div class="pad">${secHead(c.label, { more: `${base}&c=${c.id}` })}</div>${rail(showcase(list, 10, { perBrand: 1, seed: kind + id, fit }))}</section>`).join('')}
<section class="section flush">${items.length ? `<div class="pad">${secHead('전체', { more: base, moreLabel: '필터·정렬' })}</div>${gridTop(items, base)}` : empty(`아직 ${esc(o.label)} 상품이 없어요.`)}</section>
<div class="folds">
${fold('예산별로 먼저 볼 것', plan.length ? `<div class="plan">${plan.map((x) => `<a href="${base}&pr=${x.p}"><b>${esc(opt('price', x.p).label)}</b><span>${esc(x.t)}</span></a>`).join('')}</div>` : '')}
${fold('고르기 전에 확인할 것', `${g.do?.length ? `<ul class="ticks">${g.do.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}${[g.wear, g.care, g.avoid || g.dont || g.tip].filter(Boolean).map((x) => `<p class="rp">${esc(x)}</p>`).join('')}`)}
${fold('먼저 볼 종류', types.length ? chips(types, (x) => `${base}&c=${SUB.get(x).cat}&s=${x}`, (x) => SUB.get(x).label) : '')}
${fold('어울리는 컬러와 소재', g.cl?.length || g.mt?.length ? `<div class="chips wrap">${(g.cl || []).map((x) => { const c = opt('color', x); return c && inItems((p) => p.cl?.includes(x)) ? `<a class="chip sw" href="${base}&cl=${x}"><i class="${c.hex === 'multi' ? 'multi' : ''}" style="${c.hex === 'multi' ? '' : `background:${c.hex}`}"></i>${esc(c.label)}</a>` : ''; }).join('')}${(g.mt || []).filter((x) => inItems((p) => p.mt?.includes(x))).map((x) => `<a class="chip" href="${base}&mt=${x}">${esc(optLabel('mt', x))}</a>`).join('')}</div>` : '')}
${fold('이어지는 트렌드', `${tr.length ? `<div class="lines sm">${tr.slice(0, 6).map((t) => `<a href="#/trend/${t.id}">${esc(t.k)}</a>`).join('')}</div>` : ''}${kr.length ? `<div class="news">${kr.map((k) => `<a href="${esc(k.src.url)}" data-ext><b>${esc(k.k)}</b><p>${esc(k.d)}</p><span class="src">${esc(k.src.pub)}${k.src.date ? ` · ${esc(k.src.date)}` : ''}</span></a>`).join('')}</div>` : ''}`)}
${fold('가격대', items.length ? `${bandChart(items, base)}<p class="cnote">추정 가격을 포함한 상품 수예요.</p>` : '')}
</div>
${kind === 'age' ? '<p class="cnote pad">나이대 구분은 메종 노트의 제안이에요. 규칙이 아니라 출발점으로 봐 주세요.</p>' : ''}
<section class="section">${secHead(near.length ? '가까운 무드' : `다른 ${K.word}`)}${chips(near.length ? near : siblings, (x) => `#/g/${kind}/${x.id}`, (x) => x.label)}</section>
${footer()}`;
  return { html, title: o.label };
}
