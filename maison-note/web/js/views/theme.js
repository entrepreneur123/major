// One curated theme: the rule behind it, and its items.
import { THEMES } from '../data.js';
import { themeProducts, filterFrom, serializeFilter, showcase } from '../engine.js';
import { topbar, searchBtn, heroPicks, grid, empty, footer, cover } from '../comp.js';
import { esc } from '../ui.js';

export default function theme(ctx) {
  const t = THEMES.find((x) => x.id === ctx.params[0]);
  if (!t) return notFoundTheme();
  const items = themeProducts(t);
  const f = filterFrom(t.f);
  const html = `
${topbar({ back: true, title: '테마', right: searchBtn() })}
<header class="thead">
  ${cover(heroPicks(showcase(items, 8, { perBrand: 1, photo: 40, seed: t.id }), 3))}
  <div class="ghead"><h2 class="h1">${esc(t.ko)}</h2><p>${esc(t.desc)}</p></div>
</header>
${items.length ? grid(items) : empty('이 테마에 해당하는 상품이 아직 없어요.')}
<div class="pad gend">${items.length ? `<a class="btn ghost block" href="#/shop?${serializeFilter(f)}">필터로 찾기</a>` : ''}</div>
${footer()}`;
  return { html, title: t.ko };
}

function notFoundTheme() {
  return { html: `${topbar({ back: true, title: '테마' })}${empty('찾는 테마가 없어요.', { action: '<a class="btn sm" href="#/">홈으로</a>' })}`, title: '테마' };
}
