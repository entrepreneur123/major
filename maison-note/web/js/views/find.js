// A few plain questions for someone who does not know the brands: what, for whom, how much, when, what goes in.
// The answers are the filter of the shop screen, kept in the URL with the number of questions passed (n).
import { LISTED_CATS } from '../data.js';
import { parseFilter, serializeFilter, emptyFilter, filterProducts, facets, showcase, CAT, SUB, optLabel, availOf } from '../engine.js';
import { GUIDES } from '../editorial.js';
import { topbar, searchBtn, grid, card, secHead, footer, empty } from '../comp.js';
import { sizeOf } from '../bagsize.js';
import { esc, haptic, keepFocus } from '../ui.js';
import { icon } from '../icons.js';
import { AGED } from '../age.js';

const BANDS = ['b1', 'b2', 'b3', 'b4', 'b5', 'b6', 'b7', 'b8'];
const UPTO = [['b2', '50만원까지'], ['b3', '100만원까지'], ['b4', '200만원까지'], ['b5', '300만원까지'], ['b6', '500만원까지'], ['b7', '1,000만원까지'], ['b8', '3,000만원까지']].map(([b, t]) => ({ v: BANDS.slice(0, BANDS.indexOf(b) + 1), t }));
const of = (k, ids) => ids.map((id) => ({ v: [id], t: optLabel(k, id) }));
const worn = (c) => AGED.has(c) && c !== 'beauty';
/** [filter key, short name, question, options, asked for this category?] */
const ASK = [
  ['c', '종류', '무엇을 찾나요?', () => LISTED_CATS.map((c) => ({ v: [c.id], t: c.label })), () => true],
  ['g', '쓰는 사람', '누가 쓰나요?', () => [{ v: ['W'], t: '여성' }, { v: ['M'], t: '남성' }], (c) => AGED.has(c)],
  ['pr', '예산', '예산은 얼마까지인가요?', () => UPTO, () => true],
  ['o', '상황', '주로 언제 쓰나요?', () => of('o', ['daily', 'office', 'weekend', 'date', 'formal', 'wedding', 'travel', 'gift', 'parents']), worn],
  ['z', '넣을 물건', '무엇을 넣고 다니나요?', () => [{ v: ['q11'], t: '태블릿' }, { v: ['qa4'], t: 'A4 서류' }, { v: ['q13'], t: '13인치 노트북' }, { v: ['q15'], t: '15인치 노트북' }], (c) => c === 'bag'],
  ['lg', '로고', '로고는 어느 쪽이 좋나요?', () => [{ v: ['none'], t: '안 보이게' }, { v: ['subtle'], t: '은은하게' }, { v: ['bold'], t: '한눈에 보이게' }], (c) => ['bag', 'clothing', 'shoes', 'acc'].includes(c)],
];
const asked = (f) => ASK.filter(([, , , , when]) => when(f.c[0]));
const hits = (counts, o) => o.v.reduce((n, v) => n + (counts.get(v) || 0), 0);
const same = (a, b) => a.length === b.length && b.every((x) => a.includes(x));
/** A question that would not narrow anything, after the answers before it: every answer it offers leaves the same items. */
const idle = (f, list, i) => {
  const [k, , , opts] = list[i]; if (!i || f[k].length) return false;
  const g = emptyFilter(); for (const [x] of list.slice(0, i)) g[x] = f[x];
  const { counts } = facets(g); const all = filterProducts(g).length;
  return opts().every((o) => { const h = hits(counts[k], o); return !h || h >= all; });
};
const answer = (f, [k, , , opts]) => opts().find((o) => same(f[k], o.v))?.t || '상관없음';

/** What is worth knowing at a glance: the kind, and the size of a bag. */
const line = (p) => { const s = sizeOf(p.id); return [SUB.get(p.s)?.label, s?.sure && `${s.w} × ${s.h}cm`].filter(Boolean).join(' · '); };

export default function find(ctx) {
  const got = parseFilter(ctx.qs); const f = emptyFilter();
  for (const [k, , , opts] of ASK) { const o = opts().find((x) => same(got[k], x.v)); if (o) f[k] = o.v; }
  let n = Math.min(Math.max(0, Math.floor(Number(ctx.query.get('n')) || 0)), ASK.length); if (!f.c.length) n = 0;

  const pass = () => { const list = asked(f); n = Math.min(n, list.length); while (n < list.length && idle(f, list, n)) n += 1; return list; };
  const body = () => {
    const list = pass();
    const done = list.slice(0, n).map((q, i) => (idle(f, list, i) ? '' : `<button data-back="${i}" aria-label="${esc(`${q[1]}: ${answer(f, q)}. 바꾸기`)}"><span>${q[1]}</span><b>${esc(answer(f, q))}</b><i>바꾸기</i></button>`)).join('');
    const q = list[n];
    if (q) {
      const counts = facets({ ...f, [q[0]]: [] }).counts[q[0]]; const left = q[0] === 'c' ? 0 : filterProducts(f).length;
      return `${done ? `<div class="fdone">${done}</div>` : ''}
      <section class="fask"><h2 class="h1" tabindex="-1">${q[2]}</h2><div class="chips wrap">${q[3]().map((o, i) => { const k = hits(counts, o); return k || same(f[q[0]], o.v) ? `<button class="chip${same(f[q[0]], o.v) ? ' on' : ''}" data-pick="${i}">${esc(o.t)}</button>` : ''; }).join('')}${n ? '<button class="chip" data-pick="-1">상관없어요</button>' : ''}</div>
      ${left ? `<p class="cnote">지금까지 ${left.toLocaleString('ko-KR')}개가 맞아요.</p>` : ''}</section>`;
    }
    const all = filterProducts(f).filter((p) => !p.end); const top = showcase(all, 6, { perBrand: 1, photo: 40, fit: (p) => (availOf(p) === 'on' ? 10 : 0) });
    const guide = (GUIDES.firsts || []).filter((x) => x.f?.c?.length === 1 && x.f.c[0] === f.c[0]).slice(0, 3);
    const cat = CAT.get(f.c[0]).label;
    return `<div class="fdone two">${done}</div>
    ${top.length ? `<section class="section flush"><div class="pad">${secHead('먼저 볼 만한 상품', all.length > top.length ? { more: `#/shop?${serializeFilter(f)}`, moreLabel: `${all.length.toLocaleString('ko-KR')}개 모두 보기` } : {})}</div>${grid(top, (p) => card(p, { note: line(p) }))}
    <p class="cnote pad"><span>조건에 맞는 상품에서 브랜드마다 하나씩 골랐어요.</span> <span>판매 순위가 아니에요.</span></p>
    ${top.length > 1 ? `<p class="allp"><a class="btn ghost" href="#/compare?ids=${top.slice(0, 3).map((p) => p.id).join(',')}">앞의 ${Math.min(3, top.length)}개 비교하기</a></p>` : ''}</section>` : empty('조건에 맞는 상품이 없어요.<br>위에서 조건을 바꿔 보세요.', { glyph: 'filter' })}
    ${guide.length ? `<section class="section">${secHead(`${cat} 사기 전에`)}<div class="lines sm">${guide.map((x) => `<a href="#/howto/${x.id}">${esc(x.k)}</a>`).join('')}</div></section>` : ''}
    <p class="allp"><button class="btn ghost" data-back="0">${icon('left')}처음부터 다시</button></p>`;
  };
  const query = () => [serializeFilter(f), n ? `n=${n}` : ''].filter(Boolean).join('&');
  const html = `${topbar({ back: true, title: '고르기 도우미', right: searchBtn() })}<div class="finder" data-find>${body()}</div>${footer()}`;
  const mount = (root) => {
    const el = root.querySelector('[data-find]');
    const upd = () => { pass(); ctx.setQuery(query()); keepFocus(el, () => { el.innerHTML = body(); }); el.querySelector('.fask h2')?.focus({ preventScroll: true }); window.scrollTo(0, 0); haptic('tick'); };
    const onClick = (e) => {
      const b = e.target.closest('button'); if (!b) return;
      if (b.dataset.pick !== undefined) {
        const [k, , , opts] = asked(f)[n]; const o = opts()[Number(b.dataset.pick)];
        if (k === 'c' && !same(f.c, o.v)) for (const [x] of ASK) f[x] = []; // another kind of thing: the other answers may not apply
        f[k] = o ? o.v : []; n += 1; upd();
      } else if (b.dataset.back !== undefined) {
        n = Number(b.dataset.back); for (const [k] of asked(f).slice(n + 1)) f[k] = []; upd(); // the answers after it were given for the one that changes
      }
    };
    root.addEventListener('click', onClick); return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '고르기 도우미' };
}
