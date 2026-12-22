// What enthusiasts know: how to read a reference number or a stamp, leathers, the eras of the designers.
// Written in tools/data/catalog/deep.json; every topic names the pages it was checked against. Shops that deal in used
// goods (r: 1) are named without a link, as everywhere in the app.
import { DEEP } from '../deep.js';
import { PROD } from '../engine.js';
import { topbar, searchBtn, secHead, rail, footer } from '../comp.js';
import { archiveNote } from './archive.js';
import { esc } from '../ui.js';
import notFound from './notfound.js';

/** Topics about this brand (and, for an item, its category). */
export const deepOf = (b, c = '') => DEEP.filter((t) => t.br?.includes(b) && (!c || !t.c || t.c === c));
export const deepLines = (list) => `<div class="lines sm">${list.map((t) => `<a href="#/deep/${t.id}">${esc(t.k)}</a>`).join('')}</div>`;

export default function deep() {
  const html = `${topbar({ back: true, title: '깊이 알기', right: searchBtn() })}
<header class="ghead"><h2 class="h1">깊이 알기</h2><p>번호 읽는 법, 가죽 이름, 디자이너가 바뀐 해처럼 오래 좋아한 사람들이 보는 것들이에요.</p></header>
${[...new Set(DEEP.map((t) => t.g))].map((g) => `<section class="section">${secHead(g)}<div class="lines">${DEEP.filter((t) => t.g === g).map((t) => `<a href="#/deep/${t.id}">${esc(t.k)}</a>`).join('')}</div></section>`).join('')}
<section class="section">${secHead('함께 보기')}<div class="lines sm"><a href="#/archive">아카이브</a><a href="#/terms">용어 사전</a></div></section>
${footer()}`;
  return { html, title: '깊이 알기' };
}

export function topic(ctx) {
  const t = DEEP.find((x) => x.id === ctx.params[0]);
  if (!t) return notFound(ctx);
  const items = (t.ids || []).map((id) => PROD.get(id)).filter(Boolean);
  const near = DEEP.filter((x) => x.id !== t.id && (x.g === t.g || x.br?.some((b) => t.br?.includes(b)))).slice(0, 5);
  const html = `${topbar({ back: true, title: '깊이 알기', right: searchBtn() })}
<header class="ghead"><h2 class="h1">${esc(t.k)}</h2><p>${esc(t.d)}</p></header>
<section class="section dsec"><dl class="deep">${t.rows.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl>
${t.n ? `<p class="cnote">${esc(t.n)}</p>` : ''}
<p class="psrc">출처: ${t.src.map((s) => (s.r ? `<span>${esc(s.p)}</span>` : `<a href="${esc(s.u)}" data-ext>${esc(s.p)}</a>`)).join(', ')} <span class="meta">2026.12 확인</span></p></section>
${items.length ? `<section class="section flush"><div class="pad">${secHead('관련 제품')}</div>${rail(items, { note: archiveNote })}</section>` : ''}
${near.length ? `<section class="section">${secHead('이어서 보기')}${deepLines(near)}</section>` : ''}
${footer()}`;
  return { html, title: t.k };
}
