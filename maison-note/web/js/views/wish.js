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
      return empty('마음에 드는 상품의 하트를 눌러<br>위시리스트에 담아 보세요.', { glyph: 'heart', action: '<a class="btn sm" href="#/shop">상품 보러 가기</a>' });
    }
    const sure = list.filter((p) => p.pAt);
    const total = sure.reduce((s, p) => s + p.p, 0);
    if (sort === 'priceAsc') list = list.slice().sort((a, b) => (a.np || 0) - (b.np || 0) || a.p - b.p);
    if (sort === 'priceDesc') list = list.slice().sort((a, b) => (a.np || 0) - (b.np || 0) || b.p - a.p);
    return `<div class="wsum"><div><span class="meta">담은 상품</span><b>${list.length}개</b></div><div><span class="meta">확인된 정가 합계 (${sure.length}개)</span><b>${sure.length ? won(total) : '–'}</b></div></div>${sure.length < list.length ? `<p class="cnote pad">정가를 확인하지 못한 ${list.length - sure.length}개는 합계에서 뺐어요.</p>` : ''}
      <div class="sortline">${SORTS.map(([id, l]) => `<button data-ws="${id}" class="${sort === id ? 'on' : ''}" aria-pressed="${sort === id}">${esc(l)}</button>`).join('')}</div>
      ${grid(list)}`;
  };
  const seenBlock = () => {
    const seen = seenIds().map((id) => PROD.get(id)).filter(Boolean).slice(0, 12);
    return seen.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead('최근 본 상품')}</div>${rail(seen)}</section>` : '';
  };
  const html = `${topbar({ back: true, title: '위시리스트', right: searchBtn({ wish: false }) })}<div data-res>${body()}</div><div data-seen>${seenBlock()}</div>${footer()}`;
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
