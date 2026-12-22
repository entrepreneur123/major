// One brand: who they are, stats, and their items by category.
import { PRODUCTS, TAX } from '../data.js';
import { BRAND, eraOf, label } from '../engine.js';
import { topbar, searchBtn, grid, footer, bMark } from '../comp.js';
import { esc, won, haptic } from '../ui.js';
import notFound from './notfound.js';

export default function brand(ctx) {
  const b = BRAND.get(ctx.params[0]);
  if (!b) return notFound(ctx);
  const items = PRODUCTS.filter((p) => p.b === b.id).sort((x, y) => y.es - x.es);
  const cats = TAX.cat.filter((c) => items.some((p) => p.c === c.id));
  let cat = cats.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : '';
  const prices = items.map((p) => p.p);
  const entry = items.filter((p) => p.lv === 'entry').sort((x, y) => x.p - y.p)[0];

  const body = () => {
    const list = cat ? items.filter((p) => p.c === cat) : items;
    return `<div class="result-meta"><span><b>${list.length}</b>개 아이템</span><a class="link" href="#/shop?br=${b.id}${cat ? `&c=${cat}` : ''}">필터로 더 보기</a></div>${grid(list)}`;
  };
  const tabs = () => `<div class="seg" role="tablist" aria-label="카테고리">${[['', '전체', items.length], ...cats.map((c) => [c.id, c.label, items.filter((p) => p.c === c.id).length])]
    .map(([id, l, n]) => `<button role="tab" data-bc="${id}" class="${cat === id ? 'on' : ''}" aria-selected="${cat === id}">${esc(l)}<span class="n">${n}</span></button>`).join('')}</div>`;

  const html = `
${topbar({ back: true, title: b.n, titleHtml: `<span class="sr-only">${esc(b.n)}</span>`, right: searchBtn() })}
<header class="bhead">
  <div class="kicker">${esc(label('country', b.co))}${b.y ? ` · ${b.y}년 설립` : ''} · ${esc(label('era', eraOf(b)))}</div>
  <h2 class="logo">${bMark(b, 'hero')}</h2><div class="ko">${esc(b.k)}</div>
  <p class="ln">${esc(b.line)}</p>
  <p class="nt">${esc(b.note)}</p>
  <dl class="stats">
    <div><dt>아이템</dt><dd>${items.length}</dd></div>
    <div><dt>예시 가격대</dt><dd>${prices.length ? `${won(Math.min(...prices))}~` : '–'}</dd></div>
    <div><dt>입문 추천</dt><dd>${entry ? `<a href="#/p/${entry.id}">${esc(entry.k)}</a>` : '–'}</dd></div>
  </dl>
</header>
<div data-tabs>${tabs()}</div>
<div data-res>${body()}</div>
${footer()}`;

  const mount = (root) => {
    const onClick = (e) => {
      const t = e.target.closest('[data-bc]');
      if (!t) return;
      cat = t.dataset.bc;
      ctx.setQuery(cat ? `c=${cat}` : '');
      root.querySelector('[data-tabs]').innerHTML = tabs();
      root.querySelector('[data-res]').innerHTML = body();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: b.n };
}
