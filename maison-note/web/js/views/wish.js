// Wish list: saved items, total of list prices, sort, and recently viewed.
import { PROD } from '../engine.js';
import { topbar, searchBtn, grid, rail, secHead, empty, footer } from '../comp.js';
import { wishIds, seenIds, subscribe } from '../store.js';
import { esc, won, haptic } from '../ui.js';

const SORTS = [['recent', '담은 순'], ['priceAsc', '낮은 가격순'], ['priceDesc', '높은 가격순']];

export default function wish(ctx) {
  let sort = SORTS.some(([id]) => id === ctx.query.get('sort')) ? ctx.query.get('sort') : 'recent';
  const body = () => {
    let list = wishIds().map((id) => PROD.get(id)).filter(Boolean);
    if (!list.length) {
      return empty('마음에 드는 아이템의 하트를 눌러<br>위시리스트에 담아 보세요.', { glyph: 'heart', action: '<a class="btn sm" href="#/shop">아이템 보러 가기</a>' });
    }
    const total = list.reduce((s, p) => s + p.p, 0);
    if (sort === 'priceAsc') list = list.slice().sort((a, b) => a.p - b.p);
    if (sort === 'priceDesc') list = list.slice().sort((a, b) => b.p - a.p);
    return `<div class="wsum"><div><span class="meta">담은 아이템</span><b>${list.length}개</b></div><div><span class="meta">${list.every((p) => p.pAt) ? '정가 합계' : '정가 합계 · 예시 포함'}</span><b>${won(total)}</b></div></div>
      <div class="sortline">${SORTS.map(([id, l]) => `<button data-ws="${id}" class="${sort === id ? 'on' : ''}" aria-pressed="${sort === id}">${esc(l)}</button>`).join('')}</div>
      ${grid(list)}`;
  };
  const seenBlock = () => {
    const seen = seenIds().map((id) => PROD.get(id)).filter(Boolean).slice(0, 12);
    return seen.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead('최근 본 아이템')}</div>${rail(seen)}</section>` : '';
  };
  const html = `${topbar({ title: '위시리스트', right: searchBtn() })}<div data-res>${body()}</div><div data-seen>${seenBlock()}</div>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    // Re-draw when a heart is toggled here, so removed items leave the list.
    const off = subscribe(() => { res.innerHTML = body(); });
    const onClick = (e) => {
      const t = e.target.closest('[data-ws]');
      if (!t) return;
      sort = t.dataset.ws;
      ctx.setQuery(sort === 'recent' ? '' : `sort=${sort}`);
      res.innerHTML = body();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => { off(); root.removeEventListener('click', onClick); };
  };
  return { html, mount, title: '위시리스트' };
}
