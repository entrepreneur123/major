// 찜: what this reader gave a heart to, kept on this device only. Items, brands and what was seen last.
// State lives in the URL: ?v= brand | seen, ?sort= for the items.
import { PROD, BRAND, itemsOf, offerOf, costs } from '../engine.js';
import { topbar, searchBtn, grid, card, empty, footer, bMark, loveBtn, money, grown, regrow } from '../comp.js';
import { wishIds, lovedIds, seenIds, subscribe, sawPrices } from '../store.js';
import { moved } from '../hearts.js';
import { saleWord } from '../sales.js';
import { esc, won, haptic, keepFocus } from '../ui.js';

const VIEWS = [['', '상품'], ['brand', '브랜드'], ['seen', '최근 본']];
const SORTS = [['recent', '담은 순'], ['priceAsc', '낮은 가격순'], ['priceDesc', '높은 가격순']];
const items = (ids) => ids.map((id) => PROD.get(id)).filter(Boolean);
const go = (h, l) => `<a class="btn sm" href="${h}">${l}</a>`;

/** "담을 때보다 20만원 올랐어요": only when the list price is another one now. */
function change(p) {
  const m = moved(p);
  if (!m) return '';
  return `${money(m.from, m.c)}에서 ${m.to > m.from ? '올랐어요' : '내렸어요'}`;
}
const brandLine = (b) => { const n = itemsOf(b.id).length; return `<div class="lvb"><a class="brow" href="#/b/${b.id}"><span class="nm">${bMark(b, 'list')}<span class="ko">${esc(b.k)}</span></span><span class="fa">${[n ? `상품 ${n.toLocaleString('ko-KR')}개` : '', saleWord(b.id)].filter(Boolean).map((x) => `<span>${esc(x)}</span>`).join('')}</span></a>${loveBtn(b)}</div>`; };

export default function saved(ctx) {
  let v = VIEWS.some(([id]) => id === ctx.query.get('v')) ? ctx.query.get('v') : '';
  let sort = SORTS.some(([id]) => id === ctx.query.get('sort')) ? ctx.query.get('sort') : 'recent';

  const pane = {
    '': () => {
      let list = items(wishIds());
      if (!list.length) return empty('마음에 드는 상품의 하트를 누르면<br>여기에 모여요.', { glyph: 'heart', action: go('#/shop', '상품 보러 가기') });
      const sure = list.filter((p) => p.pAt && !p.np);
      if (sort === 'priceAsc') list = list.slice().sort((a, b) => (a.np || 0) - (b.np || 0) || costs(a) - costs(b));
      if (sort === 'priceDesc') list = list.slice().sort((a, b) => (a.np || 0) - (b.np || 0) || costs(b) - costs(a));
      const n = list.filter(moved).length; const cut = list.filter(offerOf).length;
      return `<header class="ghead wsum"><h2 class="h1">${sure.length ? won(sure.reduce((s, p) => s + p.p, 0)) : `${list.length}개`}</h2><p>${sure.length ? `담은 ${list.length}개 중 정가를 확인한 ${sure.length}개의 합계예요.` : '정가를 확인한 상품이 아직 없어요.'}</p>${n ? `<p class="mv">담은 뒤 정가가 바뀐 상품이 ${n}개 있어요.</p>` : ''}${cut ? `<p class="mv">담은 상품 ${cut}개가 지금 세일 중이에요.${sure.some(offerOf) ? ` 세일가로 더하면 ${won(sure.reduce((s, p) => s + costs(p), 0))}이에요.` : ''}</p>` : ''}</header>
      <div class="sortline">${SORTS.map(([id, l]) => `<button data-ws="${id}" class="${sort === id ? 'on' : ''}" aria-pressed="${sort === id}">${esc(l)}</button>`).join('')}</div>
      ${grid(list, (p) => card(p, { note: change(p) }))}`;
    },
    brand: () => {
      const list = lovedIds().map((id) => BRAND.get(id)).filter(Boolean);
      return list.length ? `<div class="blist">${list.map(brandLine).join('')}</div>` : empty('브랜드 화면의 하트를 누르면<br>여기에 모여요.', { glyph: 'heart', action: go('#/brands', '브랜드 보러 가기') });
    },
    seen: () => { const list = items(seenIds()); return list.length ? `<div class="seen">${grid(list)}</div>` : empty('최근에 본 상품이 없어요.', { action: go('#/shop', '상품 보러 가기') }); },
  };
  const count = { '': () => items(wishIds()).length, brand: () => lovedIds().filter((id) => BRAND.has(id)).length, seen: () => 0 };
  const tabs = () => VIEWS.map(([id, l]) => { const n = count[id](); return `<button role="tab" data-sv="${id}" class="${v === id ? 'on' : ''}" aria-selected="${v === id}">${l}${n ? `<span class="n">${n}</span>` : ''}</button>`; }).join('');
  const html = `${topbar({ title: '찜', right: `${searchBtn()}<a class="tx" href="#/settings">설정</a>` })}
<div class="seg" role="tablist" aria-label="찜" data-seg>${tabs()}</div>
<div data-res>${pane[v]()}</div>${footer()}`;

  const mount = (root) => {
    const res = root.querySelector('[data-res]'); const seg = root.querySelector('[data-seg]');
    const draw = () => keepFocus(root, () => { seg.innerHTML = tabs(); res.innerHTML = pane[v](); });
    // Drawn again when a heart is taken back here, so that it leaves the list; the reader stays at the same place.
    const redraw = () => { const n = grown(res); const y = window.scrollY; draw(); regrow(res, n); window.scrollTo(0, y); };
    const saw = () => { if (!v) sawPrices(items(wishIds()).map((p) => [p, moved(p)]).filter(([, m]) => m && !m.seen).map(([p, m]) => [p.id, m.to])); };
    saw();
    const off = subscribe(redraw);
    const onClick = (e) => {
      const t = e.target.closest('[data-sv]'); const s = e.target.closest('[data-ws]');
      if (t) v = t.dataset.sv; else if (s) sort = s.dataset.ws; else return;
      ctx.setQuery([v && `v=${v}`, sort !== 'recent' && !v && `sort=${sort}`].filter(Boolean).join('&'));
      draw(); saw(); haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => { off(); root.removeEventListener('click', onClick); };
  };
  return { html, mount, title: '찜' };
}
