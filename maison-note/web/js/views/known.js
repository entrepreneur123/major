// "What is each brand best at?": brands grouped by their strongest category, then by garment type.
import { BRANDS, TAX, hasPhoto } from '../data.js';
import { STRONG, CAT, SUB, itemsOf, editorScore } from '../engine.js';
import { topbar, searchBtn, footer, bMark, pImg } from '../comp.js';
import { topic } from '../grade.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';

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
  const tabs = () => `<div class="seg" role="tablist" aria-label="분야">${cats.map((c) => `<button role="tab" data-kc="${c.id}" class="${cat === c.id ? 'on' : ''}" aria-selected="${cat === c.id}">${esc(c.label)}<span class="n">${bestAt(c.id).length}</span></button>`).join('')}</div>`;
  const row = ({ b, s }) => {
    const it = s.items.map((x) => itemsOf(b.id, x.s).sort((x1, y1) => editorScore(y1) - editorScore(x1)).find(hasPhoto)).find(Boolean);
    const also = STRONG.get(b.id).filter((x) => x.c !== cat).map((x) => CAT.get(x.c).label);
    return `<a href="#/b/${b.id}"><div class="fm">${bMark(b, 'list')}<span class="ko">${esc(b.k)}</span></div><div class="fx"><b>${esc(s.items.slice(0, 3).map((x) => x.t).join(', '))}</b><p>${esc([...new Set(s.items.map((x) => SUB.get(x.s).label))].join(' · '))}${also.length ? ` <span class="also">그다음은 ${esc(also.slice(0, 2).join(', '))}</span>` : ''}</p></div>${it ? pImg(it, 'th', { sizes: '56px' }) : icon('right')}</a>`;
  };
  const body = () => {
    const l = CAT.get(cat).label;
    const main = bestAt(cat); const ids = new Set(main.map((x) => x.b.id));
    const more = bestAt(cat, false).filter((x) => !ids.has(x.b.id));
    return `<div class="fame pad">${main.map(row).join('')}</div>
      ${more.length ? `<section class="section"><div class="sec-head"><div><h2 class="h2">${esc(l)}도 잘하는 브랜드</h2><div class="meta sub">다른 분야로 더 유명하지만 함께 볼 만해요</div></div></div><div class="chips wrap">${more.map(({ b }) => `<a class="chip" href="#/b/${b.id}?c=${cat}">${esc(b.k)}</a>`).join('')}</div></section>` : ''}
      <section class="section"><a class="btn ghost block" href="#/cat?v=${cat}">${esc(l)} 종류별로 보기 ${icon('right')}</a></section>`;
  };
  const ex = BRANDS.find((b) => b.id === 'chanel') || BRANDS[0];
  const html = `${topbar({ back: true, title: '브랜드 주특기', right: searchBtn() })}
    <header class="ghead"><h2 class="h1">${esc(ex.k)}${topic(ex.k)} ${esc(CAT.get(STRONG.get(ex.id)?.[0]?.c)?.label || '')}, 그럼 다른 브랜드는?</h2><p>브랜드마다 가장 잘 알려진 분야와 대표 제품을 모았어요. 판매 순위가 아니라 메종 노트가 정리한 내용이에요.</p></header>
    <div data-tabs>${cats.length ? tabs() : ''}</div><div data-res>${cats.length ? body() : ''}</div>${footer()}`;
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
