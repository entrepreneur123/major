// Plain list screens: all themes, the glossary, and step-by-step guides (first purchase, care).
import { THEMES, TAX } from '../data.js';
import { GUIDES } from '../editorial.js';
import { themeHasItems, themeProducts, filterFrom, filterProducts, serializeFilter, showcase, OWN } from '../engine.js';
import { topbar, searchBtn, secHead, footer, empty, rail, homeNav, pImg, heroPicks } from '../comp.js';
import { esc } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

const used = new Set(); // no picture stands for two themes on one screen
const themeRow = (th) => {
  if (!themeHasItems(th)) return '';
  const own = filterProducts(filterFrom(th.f), OWN);
  const p = heroPicks(showcase(own.length ? own : themeProducts(th), 12, { perBrand: 1, photo: 40, seed: th.id }), 12).find((x) => !used.has(x.id));
  if (p) used.add(p.id);
  return `<a href="#/t/${th.id}">${p ? pImg(p, '', { sizes: '64px' }) : '<span></span>'}<span><b>${esc(th.ko)}</b><p>${esc(th.desc)}</p></span>${icon('right')}</a>`;
};

export function themes() {
  const groups = [...new Set(THEMES.map((t) => t.grp))]; used.clear();
  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('themes')}<h2 class="sr-only">테마</h2>
${groups.map((g) => `<section class="section">${secHead(g)}<div class="minis">${THEMES.filter((t) => t.grp === g).map((t) => themeRow(t)).join('')}</div></section>`).join('')}
${footer()}`;
  return { html, title: '테마' };
}

export function terms(ctx) {
  const cat = TAX.cat.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : '';
  const all = (GUIDES.terms || []).slice().sort((a, b) => a.k.localeCompare(b.k, 'ko'));
  const cats = TAX.cat.filter((c) => all.some((t) => t.c === c.id));
  const list = all.filter((t) => !cat || t.c === cat);
  const html = `${topbar({ back: true, title: '용어 사전', right: searchBtn() })}
<header class="ghead"><h2 class="h1">용어 사전</h2><p>매장과 상품 설명에 자주 나오는 말을 짧게 풀었어요.</p></header>
<div class="chips tchips">${[['', '전체'], ...cats.map((c) => [c.id, c.label])].map(([id, l]) => `<a class="chip ${cat === id ? 'on' : ''}" href="#/terms${id ? `?c=${id}` : ''}">${esc(l)}</a>`).join('')}</div>
${list.length ? `<dl class="terms pad">${list.map((t) => `<div><dt>${esc(t.k)}${t.e ? ` <span lang="en">${esc(t.e)}</span>` : ''}</dt><dd>${esc(t.d)}</dd></div>`).join('')}</dl>` : empty('아직 정리한 용어가 없어요.')}${footer()}`;
  return { html, title: '용어 사전' };
}

export function howto(ctx) {
  const id = ctx.params[0];
  const first = (GUIDES.firsts || []).find((x) => x.id === id);
  const care = (GUIDES.care || []).find((x) => x.id === id);
  const g = first || care;
  if (!g) return notFound(ctx);
  const f = first?.f ? filterFrom(first.f) : null;
  const items = f ? filterProducts(f) : [];
  const same = (first ? GUIDES.firsts : GUIDES.care).filter((x) => x.id !== id).slice(0, 6);
  const html = `${topbar({ back: true, title: first ? '처음이라면' : '관리와 보관', right: searchBtn() })}
<header class="ghead"><h2 class="h1">${esc(g.k)}</h2></header>
<section class="section" style="padding-top:18px"><ol class="steps">${(g.steps || []).map((s) => `<li>${esc(s)}</li>`).join('')}</ol>${g.src ? `<p class="rp"><a class="link" href="${esc(g.src)}" data-ext>참고한 자료</a></p>` : ''}</section>
${items.length ? `<section class="section flush"><div class="pad">${secHead('이 기준에 맞는 상품', { more: `#/shop?${serializeFilter(f)}` })}</div>${rail(showcase(items, 12, { perBrand: 1 }))}</section>` : ''}
${same.length ? `<section class="section">${secHead('다른 안내')}<div class="tlist">${same.map((x) => `<a class="trow" href="#/howto/${x.id}"><div class="k">${esc(x.k)}</div></a>`).join('')}</div></section>` : ''}${footer()}`;
  return { html, title: g.k };
}
