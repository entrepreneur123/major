// Weekly index: the app's own ranking (editor score + community signals), never sales data.
import { LISTED_CATS, PRODUCTS, INDEX_NOTE, INDEX_HOW } from '../data.js';
import { indexBoard, weekLabel } from '../engine.js';
import { topbar, searchBtn, indexRow, footer, empty, fold } from '../comp.js';
import { engage } from '../signals.js';
import { esc, haptic, keepFocus } from '../ui.js';

const TABS = LISTED_CATS.filter((c) => PRODUCTS.some((p) => p.c === c.id && !p.fx)); // categories with items that have an editor score
const CATS = new Set(TABS.map((c) => c.id));

export default function indexView(ctx) {
  const now = new Date();
  let cat = CATS.has(ctx.query.get('c')) ? ctx.query.get('c') : '';
  const tabs = () => `<div class="seg" role="tablist" aria-label="카테고리">${[['', '전체'], ...TABS.map((c) => [c.id, c.label])]
    .map(([id, l]) => `<button role="tab" data-ic="${id}" class="${cat === id ? 'on' : ''}" aria-selected="${cat === id}">${esc(l)}</button>`).join('')}</div>`;
  const board = () => {
    const rows = indexBoard({ now, cat, limit: 20, engage });
    if (!rows.length) return empty('이 카테고리에는 아직 소개한 상품이 없어요.');
    return `<div class="ilist" style="margin:0 var(--gutter)">${rows.map(indexRow).join('')}</div>`;
  };
  const html = `
${topbar({ back: true, title: '위클리 인덱스', right: searchBtn() })}
<header class="ghead"><h2 class="h1">이번 주 인덱스</h2><p>${esc(weekLabel(now))}. ${esc(INDEX_NOTE)}</p></header>
<div data-tabs>${tabs()}</div>
<div data-res style="padding-top:8px">${board()}</div>
<div class="folds">${fold('이렇게 정해요', `<div class="explain"><ul>${INDEX_HOW.map(([k, t]) => `<li><b>${k}</b> ${t}</li>`).join('')}</ul></div>`)}</div>
${footer()}`;
  const mount = (root) => {
    const onClick = (e) => {
      const t = e.target.closest('[data-ic]');
      if (!t) return;
      cat = t.dataset.ic;
      ctx.setQuery(cat ? `c=${cat}` : '');
      keepFocus(root, () => { root.querySelector('[data-tabs]').innerHTML = tabs(); root.querySelector('[data-res]').innerHTML = board(); });
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '위클리 인덱스' };
}
