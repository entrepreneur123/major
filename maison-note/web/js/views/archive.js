// Archive: limited editions and what the houses no longer make, on one time line, newest decade first.
// State lives in the URL: ?v= lim | end, ?c= category.
import { PRODUCTS, TAX, hasPhoto } from '../data.js';
import { inArchive, yearsOf, weekOf } from '../engine.js';
import { topbar, searchBtn, homeNav, card, rail, footer, empty } from '../comp.js';
import { esc, haptic, keepFocus } from '../ui.js';

export const archiveItems = () => PRODUCTS.filter(inArchive);
/** The line under a card: how many were made, or the years it was made. */
export const archiveNote = (p) => [yearsOf(p), p.lim].filter(Boolean).join(' · ');
/** Items with a photo, taken evenly from the whole archive and moving on every week. */
export const archivePhotos = (n) => { const l = archiveItems().filter(hasPhoto); const from = weekOf(new Date()).w; const step = Math.max(1, Math.floor(l.length / n)); return l.slice(0, n).map((_, i) => l[(from + i * step) % l.length]); };
const KINDS = [['', '전체'], ['lim', '한정판'], ['end', '단종·판매 종료']];
const FIRST = 12; // cards of a decade before "모두 보기"

export default function archive(ctx) {
  const all = archiveItems();
  let v = KINDS.some(([k]) => k && k === ctx.query.get('v')) ? ctx.query.get('v') : '';
  let c = TAX.cat.some((x) => x.id === ctx.query.get('c')) ? ctx.query.get('c') : '';
  const open = new Set();
  const inKind = (p) => !v || (v === 'lim' ? p.lim : p.end);
  const cats = () => TAX.cat.filter((x) => all.some((p) => p.c === x.id && inKind(p)));
  const ctl = () => `<div class="seg" role="group" aria-label="구분">${KINDS.map(([k, l]) => `<button data-k="${k}" class="${v === k ? 'on' : ''}" aria-pressed="${v === k}">${l}</button>`).join('')}</div>
    <div class="chips tchips" role="group" aria-label="카테고리">${[{ id: '', label: '전체' }, ...cats()].map((x) => `<button class="chip ${c === x.id ? 'on' : ''}" data-c="${x.id}" aria-pressed="${c === x.id}">${esc(x.label)}</button>`).join('')}</div>`;
  const body = () => {
    const list = all.filter((p) => inKind(p) && (!c || p.c === c));
    if (!list.length) return empty('여기에 맞는 제품이 아직 없어요.');
    const by = new Map();
    for (const p of list) { const d = p.y ? Math.floor(p.y / 10) * 10 : 0; if (!by.has(d)) by.set(d, []); by.get(d).push(p); }
    const lead = v || c ? '' : `<section class="section flush eralead">${rail(archivePhotos(10), { note: archiveNote })}</section>`;
    return lead + [...by].sort((x, y) => y[0] - x[0]).map(([d, l]) => {
      l.sort((x, y) => hasPhoto(y) - hasPhoto(x) || (y.y || 0) - (x.y || 0) || y.es - x.es);
      const show = open.has(d) ? l : l.slice(0, FIRST);
      return `<section class="era"><h2>${d ? `<b>${d}</b><small>년대</small>` : '<small>나온 해 미확인</small>'}<span>${l.length}</span></h2><div><div class="grid">${show.map((p) => card(p, { note: archiveNote(p) })).join('')}</div>${l.length > show.length ? `<p class="allp"><button class="btn ghost" data-open="${d}">${l.length}개 모두 보기</button></p>` : ''}</div></section>`;
    }).join('');
  };
  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('archive')}
<header class="ghead"><h2 class="h1">아카이브</h2><p>수량을 정해 판 한정판과 이제는 만들지 않는 제품이에요. 연도와 수량은 출처에서 확인한 것만 적었어요.</p><p class="glink"><a class="link" href="#/deep">레퍼런스 번호, 가죽, 디자이너 시대 알아보기</a></p></header>
<div data-ctl>${ctl()}</div><div data-res>${body()}</div>
<p class="cnote pad gend">단종과 판매 종료는 새 제품 기준이에요. 메종 노트는 중고 판매처를 연결하지 않아요.</p>${footer()}`;
  const mount = (root) => {
    const C = root.querySelector('[data-ctl]'); const R = root.querySelector('[data-res]');
    const onClick = (e) => {
      const o = e.target.closest('[data-open]');
      if (o) { open.add(Number(o.dataset.open)); keepFocus(R, () => { R.innerHTML = body(); }); haptic('tick'); return; }
      const k = e.target.closest('[data-ctl] [data-k]'); const x = e.target.closest('[data-ctl] [data-c]');
      if (k) { v = k.dataset.k; if (c && !cats().some((z) => z.id === c)) c = ''; } else if (x) c = x.dataset.c; else return;
      open.clear();
      ctx.setQuery([v && `v=${v}`, c && `c=${c}`].filter(Boolean).join('&'));
      const at = C.lastElementChild.scrollLeft;
      keepFocus(C, () => { C.innerHTML = ctl(); }); C.lastElementChild.scrollLeft = at;
      R.innerHTML = body(); haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '아카이브' };
}
