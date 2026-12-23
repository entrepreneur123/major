// Search: brands and items by name (Korean, English, 초성), tags, themes. Query lives in ?q=.
import { SEARCH_SUGGEST } from '../data.js';
import { search } from '../engine.js';
import { grid, empty, brandRow } from '../comp.js';
import * as store from '../store.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';

function results(q) {
  if (!q.trim()) {
    const rec = store.recentSearches();
    return `${rec.length ? `<section class="sblock"><div class="sec-head"><h2 class="h2 sm">최근 검색어</h2><button class="more" data-clearrec>전체 삭제</button></div>
      <div class="chips wrap">${rec.map((r) => `<span class="chip rec" translate="no"><button data-q="${esc(r)}">${esc(r)}</button><button class="x" data-rmrec="${esc(r)}" aria-label="${esc(r)} 삭제">${icon('close')}</button></span>`).join('')}</div></section>` : ''}
      <section class="sblock"><div class="sec-head"><h2 class="h2 sm">이렇게 찾아보세요</h2></div>
      <div class="chips wrap">${SEARCH_SUGGEST.map((s) => `<button class="chip" data-q="${esc(s)}">${esc(s)}</button>`).join('')}</div>
      <p class="meta" style="margin:12px 0 0">브랜드·제품 이름(한글·영문·초성), 상황, 무드, 나이대, 소재로 찾을 수 있어요.</p>
      <p class="meta" style="margin:16px 0 0"><a class="link" href="#/find">무엇을 살지 모르겠다면 고르기 도우미</a></p></section>`;
  }
  const r = search(q);
  if (!r.brands.length && !r.products.length && !r.hubs.length) {
    return empty(`‘${esc(q)}’에 맞는 결과가 없어요.<br>철자를 확인하거나 다른 말로 찾아보세요.`);
  }
  const used = r.fix || q;
  const said = r.fix ? `<p class="sfix"><b>${esc(r.fix)}</b> 결과예요</p>` : r.near ? '<p class="sfix">비슷한 이름으로 찾았어요</p>' : r.miss ? '<p class="sfix">똑같은 이름은 아직 없어요. 같은 브랜드에서 가까운 상품이에요.</p>' : '';
  const more = r.near ? '' : `<a class="more" href="${r.miss ? `#/b/${r.miss.id}` : `#/shop?q=${encodeURIComponent(used)}`}">${r.miss ? '브랜드 보기' : '필터로 보기'} ${icon('right')}</a>`;
  return `${said}${r.hubs.length ? `<section class="sblock"><div class="sec-head"><h2 class="h2 sm">바로가기</h2></div><div class="chips wrap">${r.hubs.map((h) => `<a class="chip" href="${h.href}">${esc(h.label)} <span class="n">${esc(h.kind)}</span></a>`).join('')}</div></section>` : ''}
  ${r.brands.length ? `<section class="sblock"><div class="sec-head"><h2 class="h2 sm">브랜드 <span class="meta">${r.brands.length}</span></h2></div>
    <div class="blist" style="margin:0">${r.brands.map(brandRow).join('')}</div></section>` : ''}
  ${r.products.length ? `<section class="sblock flush"><div class="sec-head" style="padding:0 var(--gutter)"><h2 class="h2 sm">상품 <span class="meta">${r.products.length}</span></h2>${more}</div>
    ${grid(r.products)}</section>` : ''}`;
}

export default function searchView(ctx) {
  let q = (ctx.query.get('q') || '').slice(0, 40);
  const html = `<header class="topbar search-top"><div class="l"><button class="icon-btn" data-act="back" aria-label="뒤로">${icon('back')}</button></div>
    <form class="sbox" role="search" data-form><input type="search" enterkeyhint="search" maxlength="40" value="${esc(q)}" placeholder="브랜드, 상품, 무드 검색" aria-label="검색어" autocomplete="off" spellcheck="false" data-in>
    <button type="button" class="clr" data-clr aria-label="검색어 지우기" ${q ? '' : 'hidden'}>${icon('close')}</button></form><div class="r"></div></header><h1 class="sr-only">검색</h1>
    <div data-res>${results(q)}</div>`;
  const mount = (root) => {
    const inp = root.querySelector('[data-in]');
    const res = root.querySelector('[data-res]');
    const clr = root.querySelector('[data-clr]');
    let timer;
    const run = (v, { commit = false } = {}) => {
      q = v.slice(0, 40);
      ctx.setQuery(q.trim() ? `q=${encodeURIComponent(q)}` : '');
      res.innerHTML = results(q);
      clr.hidden = !q;
      if (commit && q.trim()) store.addRecent(q);
    };
    inp.addEventListener('input', () => { clearTimeout(timer); timer = setTimeout(() => run(inp.value), 150); });
    root.querySelector('[data-form]').addEventListener('submit', (e) => { e.preventDefault(); clearTimeout(timer); run(inp.value, { commit: true }); inp.blur(); });
    const onClick = (e) => {
      const t = e.target;
      const chip = t.closest('[data-q]');
      if (chip) { inp.value = chip.dataset.q; run(inp.value, { commit: true }); haptic('tick'); return; }
      const rm = t.closest('[data-rmrec]');
      if (rm) { store.removeRecent(rm.dataset.rmrec); res.innerHTML = results(q); return; }
      if (t.closest('[data-clearrec]')) { store.clearRecent(); res.innerHTML = results(q); return; }
      if (t.closest('[data-clr]')) { inp.value = ''; run(''); inp.focus(); return; }
      // Leaving to a result counts as a finished search, so keep it in recent searches.
      if (t.closest('a[href^="#/p/"], a[href^="#/b/"]') && q.trim()) store.addRecent(q);
    };
    root.addEventListener('click', onClick);
    if (!q && ctx.fresh) setTimeout(() => inp.focus(), 60);
    return () => { clearTimeout(timer); root.removeEventListener('click', onClick); };
  };
  return { html, mount, title: '검색' };
}
