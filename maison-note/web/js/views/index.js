// Weekly index: the app's own ranking (editor score + community signals), never sales data.
import { LISTED_CATS, INDEX_NOTE } from '../data.js';
import { indexBoard, weekLabel } from '../engine.js';
import { topbar, searchBtn, indexRow, footer, empty } from '../comp.js';
import { engage } from '../signals.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';

const TABS = LISTED_CATS; // only categories with listed items
const CATS = new Set(TABS.map((c) => c.id));

export default function indexView(ctx) {
  const now = new Date();
  let cat = CATS.has(ctx.query.get('c')) ? ctx.query.get('c') : '';
  const tabs = () => `<div class="seg" role="tablist" aria-label="카테고리">${[['', '전체'], ...TABS.map((c) => [c.id, c.label])]
    .map(([id, l]) => `<button role="tab" data-ic="${id}" class="${cat === id ? 'on' : ''}" aria-selected="${cat === id}">${esc(l)}</button>`).join('')}</div>`;
  const board = () => {
    const rows = indexBoard({ now, cat, limit: 20, engage });
    if (!rows.length) return empty('이 카테고리에는 아직 소개한 아이템이 없어요.');
    return `<div class="ilist" style="margin:0 var(--gutter)">${rows.map(indexRow).join('')}</div>`;
  };
  const html = `
${topbar({ back: true, title: '위클리 인덱스', right: searchBtn() })}
<header class="ihead"><div class="kicker">${esc(weekLabel(now))} · 매주 월요일 갱신</div>
  <h2 class="h1">이번 주 인덱스</h2>
  <p>${esc(INDEX_NOTE)}</p></header>
<div data-tabs>${tabs()}</div>
<div data-res style="padding-top:8px">${board()}</div>
<section class="section"><div class="explain">
  <h3>인덱스는 이렇게 정해요</h3>
  <ul>
    <li><b>에디터 평가</b> 디자인 완성도, 활용도, 소장 가치를 메종 노트 에디터가 점수로 매겨요.</li>
    <li><b>이번 주 반응</b> 품평과 위시 같은 반응을 주 단위로 반영해요.</li>
    <li><b>판매량이 아니에요</b> 브랜드나 매장의 판매 데이터는 쓰지 않아요. 광고나 제휴로 순위가 바뀌지 않아요.</li>
  </ul>
  <p class="meta">프로토타입에서는 커뮤니티 반응을 시뮬레이션한 값과 이 기기의 위시·품평만 반영돼요.</p>
</div></section>
${footer()}`;
  const mount = (root) => {
    const onClick = (e) => {
      const t = e.target.closest('[data-ic]');
      if (!t) return;
      cat = t.dataset.ic;
      ctx.setQuery(cat ? `c=${cat}` : '');
      root.querySelector('[data-tabs]').innerHTML = tabs();
      root.querySelector('[data-res]').innerHTML = board();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '위클리 인덱스' };
}
