// One brand: its logo, level and one short description, then at once its items, category by category.
// The longer story (signature pieces, first buy, model grades, news, facts) is one screen further: brandstory.js.
// State lives in the URL: ?c= category, ?s= garment type inside it.
import { TAX, hasPhoto, showsPhoto } from '../data.js';
import { BRAND, CAT, STRONG, itemsOf, label } from '../engine.js';
import { topbar, searchBtn, ownGrid, footer, bMark, loveBtn } from '../comp.js';
import { levelLine, rangeText } from '../grade.js';
import { saleWord, openSales, reduced } from '../sales.js';
import { movesOf, timesText, lastText, openMoves } from '../moves.js';
import { esc, haptic, keepFocus } from '../ui.js';
import notFound from './notfound.js';

const TOP = 12; // items of each kind on the first view of a brand
/** Categories a brand has items in, the ones it is known for first. */
export function brandCats(b, items = itemsOf(b.id)) {
  const has = new Set(items.map((p) => p.c));
  return [...new Set([...(STRONG.get(b.id) || []).map((x) => x.c), ...TAX.cat.map((c) => c.id)])].filter((c) => has.has(c)).map((c) => CAT.get(c));
}
export const disclaimer = (b) => `<p class="cnote pad bnote">메종 노트는 ${esc(b.k)}의 공식 앱이 아니고, 제휴나 후원 관계가 없어요. 이름과 로고의 권리는 권리자에게 있고, 브랜드를 구분해 알리려고만 써요.</p>`;

export default function brand(ctx) {
  const b = BRAND.get(ctx.params[0]);
  if (!b) return notFound(ctx);
  const items = itemsOf(b.id);
  const cats = brandCats(b, items);
  const inCat = (c) => items.filter((p) => p.c === c);
  const past = items.filter((p) => p.end); // shown apart, after what can still be bought
  const subsOf = (c) => CAT.get(c).subs.map((s) => ({ s, n: items.filter((p) => p.s === s.id).length })).filter((x) => x.n);
  let cat = cats.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : '';
  let sub = cat && subsOf(cat).some((x) => x.s.id === ctx.query.get('s')) ? ctx.query.get('s') : '';

  const tabs = () => `<div class="seg" role="tablist" aria-label="카테고리">${[['', '전체', items.length], ...cats.map((c) => [c.id, c.label, inCat(c.id).length])]
    .map(([id, l, n]) => `<button role="tab" data-bc="${id}" class="${cat === id ? 'on' : ''}" aria-selected="${cat === id}">${esc(l)}<span class="n">${n.toLocaleString('ko-KR')}</span></button>`).join('')}</div>`;
  const chips = () => {
    const subs = subsOf(cat);
    return subs.length > 1 ? `<div class="chips tchips bsub" role="group" aria-label="종류">${[['', '전체'], ...subs.map((x) => [x.s.id, x.s.label])].map(([id, l]) => `<button class="chip ${sub === id ? 'on' : ''}" data-bs="${id}" aria-pressed="${sub === id}">${esc(l)}</button>`).join('')}</div>` : '';
  };
  const body = () => {
    const find = `<div class="pad gend"><a class="btn ghost block" href="#/shop?br=${b.id}${cat ? `&c=${cat}` : ''}${sub ? `&s=${sub}` : ''}">필터로 찾기</a></div>`;
    if (cat) return `${chips()}<div class="bgrp one">${ownGrid(sub ? items.filter((p) => p.s === sub) : inCat(cat))}</div>${find}`;
    return `${cats.map((c) => { const l = inCat(c.id).filter((p) => !p.end); return !l.length ? '' : `<section class="bgrp">${cats.length > 1 ? `<h2>${esc(c.label)}<span>${l.length.toLocaleString('ko-KR')}</span></h2>` : ''}${cats.length > 1 ? ownTop(l, c.id) : ownGrid(l)}</section>`; }).join('')}${past.length ? `<section class="bgrp"><h2>지나간 제품<span>${past.length.toLocaleString('ko-KR')}</span></h2>${ownGrid(past)}</section>` : ''}${find}`;
  };
  /** Everything at once: the first of each kind, so that the next kind stays within reach; the rest behind its tab. */
  function ownTop(l, c) {
    if (l.length <= TOP + 4) return ownGrid(l);
    const pics = [...l.filter(hasPhoto), ...l.filter((p) => !hasPhoto(p) && showsPhoto(p))].slice(0, TOP); const rows = pics.length < TOP / 2 ? l.filter((p) => !showsPhoto(p)).slice(0, 6) : [];
    return `${ownGrid([...pics, ...rows])}<p class="allp"><button class="btn ghost" data-bc="${c}">${l.length.toLocaleString('ko-KR')}개 모두 보기</button></p>`;
  }
  const sale = saleWord(b.id);
  const facts = [b.k, b.co && label('country', b.co), rangeText(b)].filter(Boolean);
  const html = `
${topbar({ back: true, title: b.n, titleHtml: `<h1 class="sr-only">${esc(b.k)} ${esc(b.n)}</h1>`, right: `${loveBtn(b)}${searchBtn()}` })}
<header class="bhead">
  <div class="logo">${bMark(b, 'hero')}</div>
  ${levelLine(b)}
  <p class="ln">${esc(b.line)}</p>
  <div class="bm-l"><span>${esc(facts.join(' · '))}</span><a href="#/b/${b.id}/about">브랜드 소개</a></div>
  ${sale ? `<div class="bm-l"><span>${esc(sale)}</span>${reduced(b.id).length ? `<a href="#/sale?br=${b.id}">세일 상품</a>` : '<button data-sales>자세히</button>'}</div>` : ''}
  ${movesOf(b.id).length ? `<div class="bm-l"><span>${esc(['정가 변동', timesText(b.id), lastText(b.id)].filter(Boolean).join(' · '))}</span><button data-moves>변동 기록</button></div>` : ''}
</header>
${items.length ? `<div class="btabs" data-tabs>${cats.length > 1 ? tabs() : ''}</div><div data-res>${body()}</div>` : ''}
${footer()}`;

  const mount = (root) => {
    const res = root.querySelector('[data-res]'); const bar = root.querySelector('[data-tabs]');
    const show = () => {
      ctx.setQuery([cat && `c=${cat}`, sub && `s=${sub}`].filter(Boolean).join('&'));
      keepFocus(res, () => { res.innerHTML = body(); });
      const top = res.getBoundingClientRect().top + window.scrollY - bar.offsetHeight - 52; // the list starts under the fixed bars
      if (window.scrollY > top) window.scrollTo(0, top);
      haptic('tick');
    };
    const onClick = (e) => {
      if (e.target.closest('[data-sales]')) { openSales(b.id); return; }
      if (e.target.closest('[data-moves]')) { openMoves(b.id); return; }
      const t = e.target.closest('[data-bc]');
      if (t) {
        if (t.dataset.bc === cat && !sub) return;
        cat = t.dataset.bc; sub = '';
        const x = bar.firstElementChild.scrollLeft; keepFocus(bar, () => { bar.innerHTML = tabs(); }); bar.firstElementChild.scrollLeft = x;
        bar.querySelector('.on').scrollIntoView({ inline: 'center', block: 'nearest' });
        show(); return;
      }
      const s = e.target.closest('[data-bs]');
      if (!s || s.dataset.bs === sub) return;
      sub = s.dataset.bs;
      const x = s.parentElement.scrollLeft; show(); const row = res.querySelector('.bsub'); if (row) row.scrollLeft = x;
    };
    root.addEventListener('click', onClick);
    if (cat) bar.querySelector('.on')?.scrollIntoView({ inline: 'center', block: 'nearest' });
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: b.n };
}
