// Prices at a glance: per category, what each house asks, from its lowest to its highest price, on one common scale.
import { LISTED_CATS, TAX, PRODUCTS } from '../data.js';
import { priceMap, bandOf, CAT, SUB, shopLink } from '../engine.js';
import { topbar, searchBtn, homeNav, footer, empty } from '../comp.js';
import { priceShort } from '../grade.js';
import { esc, haptic, keepFocus } from '../ui.js';

const FIRST = 30; // rows before "모두 보기"

export default function price(ctx) {
  let cat = LISTED_CATS.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : LISTED_CATS[0].id;
  let sub = CAT.get(cat).subs.some((s) => s.id === ctx.query.get('s')) ? ctx.query.get('s') : '';
  let all = ctx.query.get('all') === '1';

  const body = () => {
    const rows = sub ? priceMap('s', sub, 2) : priceMap('c', cat);
    if (!rows.length) return empty('비교할 만큼 가격을 모은 브랜드가 아직 없어요.');
    const lo = Math.log10(Math.min(...rows.map((r) => r.lo))); const hi = Math.log10(Math.max(...rows.map((r) => r.hi)));
    const x = (v) => (hi === lo ? 50 : ((Math.log10(v) - lo) / (hi - lo)) * 100);
    const marks = [1e4, 1e5, 1e6, 1e7, 1e8, 1e9].filter((v) => Math.log10(v) >= lo && Math.log10(v) <= hi);
    const shown = all ? rows : rows.slice(0, FIRST);
    const grid = marks.map((v) => `<i style="left:${x(v).toFixed(2)}%"></i>`).join('');
    return `<div class="pmap"><div class="pm-h" aria-hidden="true"><div>${marks.map((v) => `<span style="left:${x(v).toFixed(2)}%">${priceShort(v)}</span>`).join('')}</div></div>
      ${shown.map((r) => `<a class="pm" href="#/b/${r.b.id}?c=${cat}${sub ? `&s=${sub}` : ''}"><span class="k">${esc(r.b.k)}</span><span class="v">${r.lo === r.hi ? priceShort(r.lo) : `${priceShort(r.lo)}–${priceShort(r.hi)}`}</span>
        <span class="ln" aria-hidden="true">${grid}<b style="left:${x(r.lo).toFixed(2)}%;right:${(100 - x(r.hi)).toFixed(2)}%"></b><em style="left:${x(r.mid).toFixed(2)}%"></em></span></a>`).join('')}</div>
      ${shown.length < rows.length ? `<p class="allp"><button class="btn ghost" data-all>${rows.length}개 브랜드 모두 보기</button></p>` : ''}
      <p class="cnote pad">선은 가장 낮은 값부터 가장 높은 값까지, 점은 가운데 값이에요. 메종 노트에 실린 상품 ${rows.reduce((n, r) => n + r.n, 0).toLocaleString('ko-KR')}개 기준이고 ${rows.reduce((n, r) => n + r.checked, 0).toLocaleString('ko-KR')}개는 정가를 확인했어요. 나머지는 추정 가격이에요.</p>`;
  };
  const chips = () => {
    const subs = CAT.get(cat).subs.filter((s) => priceMap('s', s.id, 2).length >= 3);
    return subs.length > 1 ? `<div class="chips tchips" role="group" aria-label="종류">${[['', '전체'], ...subs.map((s) => [s.id, s.label])].map(([id, l]) => `<button class="chip ${sub === id ? 'on' : ''}" data-s="${id}" aria-pressed="${sub === id}">${esc(l)}</button>`).join('')}</div>` : '';
  };
  const bands = () => TAX.price.filter((b) => PRODUCTS.some((p) => p.c === cat && (!sub || p.s === sub) && !p.np && bandOf(p).id === b.id)).map((b) => `<a href="${shopLink({ c: [cat], pr: [b.id], ...(sub ? { s: [sub] } : {}) })}">${esc(b.label)}</a>`).join('');
  const seg = () => LISTED_CATS.map((c) => `<button role="tab" data-c="${c.id}" class="${cat === c.id ? 'on' : ''}" aria-selected="${cat === c.id}">${esc(c.label)}</button>`).join('');
  const pane = () => `${chips()}${body()}<section class="section"><div class="sec-head"><h2 class="h2">예산으로 찾기</h2></div><div class="lines">${bands()}</div></section>`;

  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('price')}
<h2 class="sr-only">브랜드별 가격대</h2>
<div class="seg" role="tablist" aria-label="카테고리" data-seg>${seg()}</div>
<div data-res>${pane()}</div>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const upd = () => { ctx.setQuery(`c=${cat}${sub ? `&s=${sub}` : ''}${all ? '&all=1' : ''}`); keepFocus(res, () => { res.innerHTML = pane(); }); haptic('tick'); };
    const onClick = (e) => {
      const c = e.target.closest('[data-c]');
      if (c) {
        cat = c.dataset.c; sub = ''; all = false;
        root.querySelectorAll('[data-c]').forEach((b) => { const on = b === c; b.classList.toggle('on', on); b.setAttribute('aria-selected', String(on)); });
        c.scrollIntoView({ inline: 'center', block: 'nearest' }); upd(); return;
      }
      const s = e.target.closest('[data-s]');
      if (s) { sub = s.dataset.s; all = false; const x = s.parentElement.scrollLeft; upd(); const row = res.querySelector('.tchips'); if (row) row.scrollLeft = x; return; }
      if (e.target.closest('[data-all]')) { all = true; upd(); }
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: `${SUB.get(sub)?.label || CAT.get(cat).label} 가격대` };
}
