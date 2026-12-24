// Compare two or three items line by line. The picks live in the URL (?ids=a,b,c), so nothing is stored.
import { PRODUCTS, loadItems } from '../data.js';
import { PROD, BRAND, SUB, label, gradeOf, search, sortProducts } from '../engine.js';
import { topbar, pImg, priceHTML, footer, empty } from '../comp.js';
import { gradePill } from '../grade.js';
import { similar } from '../similar.js';
import { itemLinks } from '../links.js';
import { wishIds, seenIds } from '../store.js';
import { esc, openSheet, closeSheet, haptic, keepFocus, toast } from '../ui.js';
import { icon } from '../icons.js';
import { ageRange } from '../age.js';
import { sameScale } from '../bagsize.js';

const MAX = 3;
const names = (dim, ids) => (ids || []).map((x) => label(dim, x)).filter(Boolean).join(', ');
function rows(list) {
  const drawn = sameScale(list.map((p) => p.id));
  const base = [
    ['가격', (p) => priceHTML(p), true],
    ['모델 급', (p) => gradePill(gradeOf(p)), true],
    ['브랜드 안 위치', (p) => label('level', p.lv)],
    ['크기 비교', (p) => drawn?.[p.id], true],
    ['종류', (p) => SUB.get(p.s)?.label],
    ['크기·핏', (p) => label('detail', p.z)],
    ['소재', (p) => p.spec['소재'] || names('material', p.mt)],
    ['컬러', (p) => names('color', p.cl)],
    ['로고', (p) => label('logo', p.lg)],
    ['계절', (p) => label('season', p.se)],
    ['추천 연령', (p) => ageRange(p.a, (a) => label('age', a))],
    ['상황', (p) => names('occasion', p.o)],
    ['무드', (p) => names('mood', p.m)],
  ];
  const seen = new Set(['소재']);
  const spec = [];
  for (const p of list) for (const k of Object.keys(p.spec)) if (!seen.has(k)) { seen.add(k); spec.push([k, (q) => q.spec[k]]); }
  // Spec lines most of the items share come first; a line only one item has tells little.
  spec.sort((x, y) => list.filter((p) => y[1](p)).length - list.filter((p) => x[1](p)).length);
  return [...base, ...spec, ['처음 나온 해', (p) => (p.y ? `${p.y}년` : '')], ['한 줄 평', (p) => p.ed.t]]
    .map(([k, fn, raw]) => ({ k, raw, v: list.map((p) => fn(p) || '') })).filter((r) => r.v.some(Boolean));
}

const idsOf = (query) => [...new Set((query.get('ids') || '').split(','))].filter((id) => PROD.has(id)).slice(0, MAX);
compare.needs = ({ query }) => idsOf(query);
export default function compare(ctx) {
  let ids = idsOf(ctx.query);
  let diff = false;
  const body = () => {
    const list = ids.map((id) => PROD.get(id));
    if (!list.length) return empty('비교할 상품을 골라 주세요.<br>두세 개를 나란히 볼 수 있어요.', { glyph: 'layers', action: '<button class="btn sm" data-add>상품 고르기</button>' });
    const n = Math.min(MAX, list.length + (list.length < MAX ? 1 : 0));
    const slot = (p) => `<div class="cs"><a href="#/p/${p.id}">${pImg(p, '', { sizes: '33vw' })}<div class="b">${esc(BRAND.get(p.b).k)}</div><div class="n">${esc(p.k)}</div></a><button class="rm" data-rm="${p.id}" aria-label="${esc(p.k)} 빼기">${icon('close')}</button></div>`;
    const all = rows(list);
    const same = (r) => r.v.every((x) => x === r.v[0]);
    const show = diff && list.length > 1 ? all.filter((r) => !same(r)) : all;
    return `<div class="cmp" style="--n:${n}"><div class="chead">${list.map(slot).join('')}${list.length < MAX ? `<button class="cadd" data-add>${icon('plus')}<span>추가</span></button>` : ''}</div>
      ${list.length > 1 ? `<div class="ctool"><span class="meta">${all.filter((r) => !same(r)).length}개 항목이 달라요</span><button class="chip ${diff ? 'on' : ''}" data-diff aria-pressed="${diff}">다른 것만 보기</button></div>` : ''}
      <dl class="ctab">${show.map((r) => `<div class="cr ${list.length > 1 && !same(r) ? 'df' : ''}"><dt>${esc(r.k)}</dt><dd>${r.v.map((x) => `<span>${x ? (r.raw ? x : esc(x)) : '–'}</span>`).join('')}</dd></div>`).join('')}
      <div class="cr"><dt>공식 링크</dt><dd>${list.map((p) => { const l = itemLinks(p, BRAND.get(p.b)).find((x) => x.kind === 'official' || x.kind === 'home'); return `<span>${l ? `<a class="link" href="${esc(l.url)}" data-ext>${l.kind === 'official' ? '상품 페이지' : '홈페이지'}</a>` : '–'}</span>`; }).join('')}</dd></div></dl></div>`;
  };
  const html = `${topbar({ back: true, title: '비교하기' })}<div data-res>${body()}</div>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const upd = () => { ctx.setQuery(ids.length ? `ids=${ids.join(',')}` : ''); keepFocus(res, () => { res.innerHTML = body(); }); };
    const openPick = () => {
      const pool = (l) => l.map((x) => (typeof x === 'string' ? PROD.get(x) : x)).filter((p) => p && !ids.includes(p.id));
      const item = (p) => `<button class="pickrow" data-pick="${p.id}">${pImg(p, '', { sizes: '48px', tile: 'thumb' })}<span><small>${esc(BRAND.get(p.b).k)}</small>${esc(p.k)}</span><span class="pv">${priceHTML(p)}</span></button>`;
      const block = (t, l) => (l.length ? `<div class="gt">${t}</div>${l.map(item).join('')}` : '');
      const first = ids.length ? PROD.get(ids[0]) : null;
      const start = () => `${block('비슷한 상품', first ? pool(similar(first)).slice(0, 8) : [])}${block('찜한 상품', pool(wishIds()).slice(0, 8))}${block('최근 본 상품', pool(seenIds()).slice(0, 8))}${first ? '' : block('많이 알려진 상품', sortProducts(PRODUCTS, 'editor').slice(0, 8))}`;
      const s = openSheet({ title: '비교할 상품', full: true, body: `<div class="ffind in">${icon('search')}<input type="search" placeholder="브랜드나 상품 이름" aria-label="비교할 상품 찾기" autocomplete="off" maxlength="40"></div><div data-list>${start()}</div>` });
      const box = s.sheet.querySelector('[data-list]');
      s.sheet.querySelector('input').addEventListener('input', (e) => { const q = e.target.value.trim(); box.innerHTML = q ? block('검색 결과', pool(search(q, 40).products)) || '<p class="hint">찾는 상품이 없어요.</p>' : start(); });
      s.sheet.addEventListener('click', (e) => { const b = e.target.closest('[data-pick]'); if (!b) return; const id = b.dataset.pick; haptic('tick'); closeSheet(s); loadItems([id]).then(() => { ids = [...ids, id].slice(0, MAX); if (root.isConnected) upd(); }, () => toast('상품 정보를 불러오지 못했어요. 잠시 뒤에 다시 골라 주세요.')); });
    };
    const onClick = (e) => {
      if (e.target.closest('[data-add]')) { openPick(); return; }
      const r = e.target.closest('[data-rm]'); if (r) { ids = ids.filter((x) => x !== r.dataset.rm); haptic('tick'); upd(); return; }
      if (e.target.closest('[data-diff]')) { diff = !diff; haptic('tick'); upd(); }
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '비교하기' };
}
