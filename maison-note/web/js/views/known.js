// "What is each brand best at?": brands grouped by their strongest category, then by garment type.
import { BRANDS, TAX, hasPhoto } from '../data.js';
import { STRONG, CAT, itemsOf, editorScore } from '../engine.js';
import { topbar, searchBtn, footer, bMark, pImg } from '../comp.js';
import { topic } from '../grade.js';
import { esc, haptic } from '../ui.js';

/** How prominent a brand is in a category: the mean editor score of its three best items there. */
const lead = (bid, c) => { const l = itemsOf(bid).filter((p) => p.c === c).slice(0, 3); return l.length ? l.reduce((s, p) => s + p.es, 0) / 3 : 0; };
/** Brands whose first strength (or, with first = false, any strength) is in category c, most prominent first. */
const MEMO = new Map();
export function bestAt(c, first = true) {
  const key = `${c}${first}`;
  if (!MEMO.has(key)) MEMO.set(key, rank(c, first));
  return MEMO.get(key);
}
const rank = (c, first) => BRANDS.filter((b) => { const s = STRONG.get(b.id); return first ? s?.[0]?.c === c : s?.some((x) => x.c === c); })
  .map((b) => ({ b, s: STRONG.get(b.id).find((x) => x.c === c), v: lead(b.id, c) }))
  .sort((x, y) => y.v - x.v || x.b.n.localeCompare(y.b.n, 'en'));

export default function known(ctx) {
  const cats = TAX.cat.filter((c) => bestAt(c.id).length);
  let cat = cats.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : cats[0]?.id;
  const tabs = () => `<div class="seg" role="tablist" aria-label="분야">${cats.map((c) => `<button role="tab" data-kc="${c.id}" class="${cat === c.id ? 'on' : ''}" aria-selected="${cat === c.id}">${esc(c.label)}</button>`).join('')}</div>`;
  const row = ({ b, s }) => {
    const it = s.items.map((x) => itemsOf(b.id, x.s).sort((x1, y1) => editorScore(y1) - editorScore(x1)).find(hasPhoto)).find(Boolean);
    return `<a href="#/b/${b.id}"><div class="fm">${bMark(b, 'list')}</div><div class="fx"><p>${esc(s.items.slice(0, 3).map((x) => x.t).join(', '))}</p></div>${it ? pImg(it, 'th', { sizes: '64px' }) : ''}</a>`;
  };
  const body = () => {
    const l = CAT.get(cat).label;
    const main = bestAt(cat); const ids = new Set(main.map((x) => x.b.id));
    const more = bestAt(cat, false).filter((x) => !ids.has(x.b.id));
    return `<div class="fame pad">${main.map(row).join('')}</div>
      ${more.length ? `<section class="section"><div class="sec-head"><h2 class="h2">${esc(l)}도 잘하는 브랜드</h2></div><div class="chips wrap">${more.map(({ b }) => `<a class="chip" href="#/b/${b.id}?c=${cat}">${esc(b.k)}</a>`).join('')}</div></section>` : ''}
      <section class="section"><a class="btn ghost block" href="#/cat?v=${cat}">${esc(l)} 종류별로 보기</a></section>`;
  };
  const ex = BRANDS.find((b) => b.id === 'chanel') || BRANDS[0];
  const html = `${topbar({ back: true, title: '브랜드 주특기', right: searchBtn() })}
    <header class="ghead"><h2 class="h1">${esc(ex.k)}${topic(ex.k)} ${esc(CAT.get(STRONG.get(ex.id)?.[0]?.c)?.label || '')},<br>다른 브랜드는?</h2></header>
    <div data-tabs>${cats.length ? tabs() : ''}</div><div data-res>${cats.length ? body() : ''}</div><p class="cnote pad" style="padding-top:28px">판매 순위가 아니라 메종 노트가 정리한 내용이에요.</p>${footer()}`;
  const mount = (root) => {
    const onClick = (e) => {
      const t = e.target.closest('[data-kc]'); if (!t) return;
      cat = t.dataset.kc; ctx.setQuery(`c=${cat}`);
      root.querySelector('[data-tabs]').innerHTML = tabs(); root.querySelector('[data-res]').innerHTML = body();
      root.querySelector(`[data-kc="${cat}"]`).scrollIntoView({ inline: 'center', block: 'nearest' });
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '브랜드 주특기' };
}
