import { LISTED_CATS, SORTS, PRICE_NOTE } from '../data.js';
import { parseFilter, serializeFilter, filterProducts, sortProducts, facet, activeChips, DIMS, KEYS, TAB_KEYS, CAT, optLabel } from '../engine.js';
import { topbar, searchBtn, grid, empty } from '../comp.js';
import { engage } from '../signals.js';
import { esc, openSheet, closeSheet, haptic } from '../ui.js';
import { icon } from '../icons.js';

const GENDERS = [['', '전체'], ['W', '여성'], ['M', '남성'], ['U', '공용']];
const OPEN = new Set(['lv', 'a', 'o', 'pr']); // filter groups open by default (kept between openings)

const sortLabel = (id) => SORTS.find((s) => s.id === id)?.label ?? SORTS[0].label;

function controls(f) {
  const g1 = f.g.length === 1 ? f.g[0] : f.g.length ? null : '';
  const c1 = f.c.length === 1 ? f.c[0] : f.c.length ? null : '';
  const subs = c1 ? CAT.get(c1).subs : [];
  const subN = subs.length ? facet(f, 's') : null; // counts so a sub-category with no matches is never a dead end
  const chips = activeChips(f);
  const nActive = chips.length + (f.q ? 1 : 0);
  return `
<div class="seg" role="tablist" aria-label="성별">${GENDERS.map(([id, l]) => `<button role="tab" data-g="${id}" class="${g1 === id ? 'on' : ''}" aria-selected="${g1 === id}">${l}</button>`).join('')}</div>
<div class="subtabs" style="padding-top:4px" aria-label="카테고리">${[['', '전체'], ...LISTED_CATS.map((c) => [c.id, c.label])].map(([id, l]) => `<button data-c="${id}" class="${c1 === id ? 'on' : ''}" aria-pressed="${c1 === id}">${l}</button>`).join('')}</div>
${subs.length ? `<div class="chips" style="padding:4px var(--gutter) 14px" aria-label="세부 카테고리">${[{ id: '', label: '전체' }, ...subs].map((s) => {
    const on = s.id ? f.s.includes(s.id) : !f.s.length;
    const n = s.id ? subN.get(s.id) ?? 0 : null;
    const dis = n === 0 && !on;
    return `<button class="chip ${on ? 'on' : ''} ${dis ? 'dis' : ''}" data-s="${s.id}" aria-pressed="${on}" ${dis ? 'disabled' : ''}>${esc(s.label)}${n === null ? '' : ` <span class="n">${n}</span>`}</button>`;
  }).join('')}</div>` : '<div style="height:10px"></div>'}
<div class="toolbar"><button data-open="filter">${icon('filter')} 필터${nActive ? ` <span class="badge">${nActive}</span>` : ''}</button><button data-open="sort">${esc(sortLabel(f.sort))} ${icon('down')}</button></div>
${nActive ? `<div class="chips" style="padding:12px var(--gutter) 0">${f.q ? `<button class="chip x" data-rmq aria-label="검색어 ${esc(f.q)} 지우기">‘${esc(f.q)}’ ${icon('close')}</button>` : ''}${chips.map((c) => `<button class="chip x" data-rm="${c.k}:${esc(c.v)}" aria-label="${esc(c.label)} 조건 지우기">${esc(c.label)} ${icon('close')}</button>`).join('')}<button class="chip plain" data-reset>초기화</button></div>` : ''}`;
}

function results(f) {
  const list = sortProducts(filterProducts(f), f.sort, { engage });
  if (!list.length) {
    return `<div class="result-meta"><span><b>0</b>개 상품</span></div>${empty('조건에 맞는 아이템이 없어요.<br>조건을 줄여 보세요.', { glyph: 'filter', action: '<button class="btn sm" data-reset>필터 초기화</button>' })}`;
  }
  return `<div class="result-meta"><span><b>${list.length}</b>개 상품</span><span class="meta">${f.sort === 'index' ? '자체 기준 순위' : '가격은 예시'}</span></div>${grid(list)}`;
}

function filterBody(d) {
  return DIMS.map((dim) => {
    let opts = dim.opts;
    if (dim.k === 's') { if (!d.c.length) return ''; opts = opts.filter((o) => d.c.includes(o.cat)); }
    const counts = facet(d, dim.k);
    const sel = d[dim.k];
    const open = OPEN.has(dim.k) || (sel.length && dim.k !== 'br');
    const summary = sel.map((v) => optLabel(dim.k, v)).join(', ');
    const chip = (o) => {
      const on = sel.includes(o.id); const n = counts.get(o.id) ?? 0; const dis = !on && n === 0;
      const sw = dim.k === 'cl' ? `<i class="${o.hex === 'multi' ? 'multi' : ''}" style="${o.hex === 'multi' ? '' : `background:${o.hex}`}"></i>` : '';
      return `<button class="chip ${dim.k === 'cl' ? 'sw' : ''} ${on ? 'on' : ''} ${dis ? 'dis' : ''}" data-k="${dim.k}" data-v="${esc(o.id)}" aria-pressed="${on}" ${dis ? 'disabled' : ''}>${sw}${esc(o.label)} <span class="n">${n}</span></button>`;
    };
    const hint = { lv: '레벨은 메종 노트가 정한 입문·스테디·하이엔드 구분이에요.', lg: '로고가 얼마나 드러나는지에 따른 구분이에요.', co: '브랜드 본사가 있는 나라 기준이에요.', er: '브랜드 설립 연도 기준이에요.', pr: '가격대는 예시 가격 기준이에요.' }[dim.k];
    return `<div class="acc ${open ? 'open' : ''}" data-acc="${dim.k}"><button class="acc-h" aria-expanded="${!!open}"><span class="k">${esc(dim.label)}</span><span class="s">${esc(summary)}</span>${icon('down')}</button>
      <div class="acc-b">${hint ? `<p class="hint">${hint}</p>` : ''}<div class="chips wrap">${opts.map(chip).join('')}</div></div></div>`;
  }).join('');
}

function openFilter(f, apply) {
  const d = structuredClone(f);
  const foot = () => { const n = filterProducts(d).length; return `<button class="btn ghost" data-clear>초기화</button><button class="btn primary" data-apply ${n ? '' : 'disabled'}>${n ? `${n}개 상품 보기` : '조건에 맞는 상품이 없어요'}</button>`; };
  const s = openSheet({ title: '필터', full: true, body: filterBody(d), foot: foot() });
  const body = s.sheet.querySelector('.sheet-body');
  const footEl = s.sheet.querySelector('.sheet-foot');
  const refresh = () => { const y = body.scrollTop; body.innerHTML = filterBody(d); body.scrollTop = y; footEl.innerHTML = foot(); };
  s.sheet.addEventListener('click', (e) => {
    const h = e.target.closest('.acc-h');
    if (h) {
      const acc = h.parentElement; const k = acc.dataset.acc; const open = !acc.classList.contains('open');
      acc.classList.toggle('open', open); h.setAttribute('aria-expanded', String(open));
      if (open) OPEN.add(k); else OPEN.delete(k);
      return;
    }
    const c = e.target.closest('[data-k]');
    if (c && !c.disabled) {
      const k = c.dataset.k; const v = c.dataset.v;
      d[k] = d[k].includes(v) ? d[k].filter((x) => x !== v) : [...d[k], v];
      if (k === 'c') d.s = d.s.filter((sid) => d.c.some((cid) => CAT.get(cid).subs.some((x) => x.id === sid)));
      haptic('tick');
      refresh();
      return;
    }
    if (e.target.closest('[data-clear]')) { for (const k of KEYS) d[k] = []; d.q = ''; refresh(); return; }
    if (e.target.closest('[data-apply]')) { apply(d); closeSheet(s); }
  });
}

function openSort(f, apply) {
  const s = openSheet({
    title: '정렬',
    body: SORTS.map((o) => `<button class="list-opt ${f.sort === o.id ? 'on' : ''}" data-sort="${o.id}" aria-pressed="${f.sort === o.id}">${esc(o.label)}${f.sort === o.id ? icon('check') : ''}</button>`).join('')
      + '<p class="meta" style="padding:12px var(--gutter) 18px;margin:0">위클리 인덱스순은 판매량이 아닌 메종 노트 자체 기준이에요.</p>',
  });
  s.sheet.addEventListener('click', (e) => {
    const b = e.target.closest('[data-sort]');
    if (b) { apply(b.dataset.sort); closeSheet(s); }
  });
}

export default function shop(ctx) {
  let f = parseFilter(ctx.qs);
  const html = `${topbar({ title: '쇼핑', right: searchBtn() })}<div data-ctl>${controls(f)}</div><div data-res>${results(f)}</div><p class="meta" style="padding:28px var(--gutter) 0;margin:0">${esc(PRICE_NOTE)}</p>`;

  const mount = (root) => {
    const ctl = root.querySelector('[data-ctl]');
    const res = root.querySelector('[data-res]');
    const update = (next, { keepScroll = false } = {}) => {
      f = next;
      ctx.setQuery(serializeFilter(f));
      ctl.innerHTML = controls(f);
      res.innerHTML = results(f);
      if (!keepScroll) {
        // If the user had scrolled into the results, bring the top of the results back under the sticky bars.
        const bar = root.querySelector('.toolbar');
        const top = bar.getBoundingClientRect().top + window.scrollY - parseInt(getComputedStyle(document.documentElement).getPropertyValue('--top-h'), 10);
        if (window.scrollY > top) window.scrollTo(0, top);
      }
    };
    const onClick = (e) => {
      const t = e.target;
      const g = t.closest('[data-g]');
      if (g) { update({ ...f, g: g.dataset.g ? [g.dataset.g] : [] }); haptic('tick'); return; }
      const c = t.closest('[data-c]');
      if (c) { update({ ...f, c: c.dataset.c ? [c.dataset.c] : [], s: [] }); haptic('tick'); return; }
      const s = t.closest('[data-s]');
      if (s) {
        const v = s.dataset.s;
        update({ ...f, s: !v ? [] : f.s.includes(v) ? f.s.filter((x) => x !== v) : [...f.s, v] });
        haptic('tick');
        return;
      }
      const rm = t.closest('[data-rm]');
      if (rm) { const [k, v] = rm.dataset.rm.split(':'); update({ ...f, [k]: f[k].filter((x) => x !== v) }); return; }
      if (t.closest('[data-rmq]')) { update({ ...f, q: '' }); return; }
      if (t.closest('[data-reset]')) {
        // Clear the filter conditions; if that still finds nothing, widen the tabs too
        // (sub-category, then gender, then category) so the button always leads somewhere.
        const n = { ...f, q: '' };
        for (const k of KEYS) if (!TAB_KEYS.has(k)) n[k] = [];
        for (const k of ['s', 'g', 'c']) if (!filterProducts(n).length) n[k] = [];
        update(n);
        return;
      }
      const op = t.closest('[data-open]');
      if (op?.dataset.open === 'filter') openFilter(f, (d) => update(d));
      else if (op?.dataset.open === 'sort') openSort(f, (sort) => update({ ...f, sort }));
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  const c1 = f.c.length === 1 ? CAT.get(f.c[0]).label : '';
  return { html, mount, title: c1 || '쇼핑' };
}
