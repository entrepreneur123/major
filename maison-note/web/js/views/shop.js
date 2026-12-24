import { LISTED_CATS, SORTS, PRICE_NOTE, CHECKED } from '../data.js';
import { parseFilter, serializeFilter, filterProducts, sortProducts, facets, activeChips, DIMS, DIM, KEYS, TAB_KEYS, CAT, optLabel, norm } from '../engine.js';
import { topbar, searchBtn, grid, empty } from '../comp.js';
import { engage } from '../signals.js';
import { listMode, setListMode } from '../store.js';
import { esc, openSheet, closeSheet, haptic, keepFocus } from '../ui.js';
import { icon } from '../icons.js';
import { AGED } from '../age.js';

const GENDERS = [['W', '여성'], ['M', '남성'], ['U', '공용']];
let lastDim = 'a'; // the filter sheet reopens where it was left

/** o: what makes a screen of its own of the list (listing, below). */
function controls(f, fc, o) {
  const g1 = f.g.length === 1 ? f.g[0] : f.g.length ? null : '';
  const c1 = f.c.length === 1 ? f.c[0] : f.c.length ? null : '';
  const subs = c1 ? CAT.get(c1).subs : [];
  const subN = fc.counts.s; // counts, so a sub-category with no matches is never a dead end
  const chips = activeChips(f);
  const nActive = chips.length + (f.q ? 1 : 0);
  const shown = subs.filter((s) => (subN.get(s.id) || 0) > 0 || f.s.includes(s.id));
  return `
<div class="subtabs" aria-label="카테고리">${[['', '전체'], ...LISTED_CATS.filter((c) => !o.base || c1 === c.id || fc.counts.c.get(c.id)).map((c) => [c.id, c.label])].map(([id, l]) => `<button data-c="${id}" class="${c1 === id ? 'on' : ''}" aria-pressed="${c1 === id}">${l}</button>`).join('')}</div>
${shown.length ? `<div class="chips" aria-label="세부 종류">${[{ id: '', label: '전체' }, ...shown].map((s) => {
    const on = s.id ? f.s.includes(s.id) : !f.s.length;
    return `<button class="chip ${on ? 'on' : ''}" data-s="${s.id}" data-n="${s.id ? subN.get(s.id) || 0 : fc.total}" aria-pressed="${on}">${esc(s.label)}</button>`;
  }).join('')}</div>` : ''}
<div class="toolbar">${c1 && !AGED.has(c1) && g1 === '' ? '<div class="tg3"></div>' : `<div class="tg3" role="group" aria-label="성별">${GENDERS.map(([id, l]) => `<button data-g="${id}" class="${g1 === id ? 'on' : ''}" aria-pressed="${g1 === id}">${l}</button>`).join('')}</div>`}<button data-open="filter">필터${nActive ? ` <span class="badge">${nActive}</span>` : ''}</button><button data-open="sort">정렬</button><button class="vm" data-vm aria-label="${listMode() === 'list' ? '사진으로 보기' : '목록으로 보기'}">${icon(listMode() === 'list' ? 'grid' : 'list')}</button></div>
${nActive ? `<div class="chips picked">${f.q ? `<button class="chip x" data-rmq translate="no" aria-label="검색어 ${esc(f.q)} 지우기">‘${esc(f.q)}’ ${icon('close')}</button>` : ''}${chips.map((c) => `<button class="chip x" data-rm="${c.k}:${esc(c.v)}" aria-label="${esc(c.label)} 조건 지우기">${esc(c.label)} ${icon('close')}</button>`).join('')}<button class="chip plain" data-reset>초기화</button></div>` : ''}`;
}

function results(f, fc, o) {
  if (!fc.total) {
    if (o.none) return o.none();
    return `<div class="result-meta"><span><b>0</b>개 상품</span></div>${empty('조건에 맞는 상품이 없어요.<br>조건을 줄여 보세요.', { glyph: 'filter', action: '<button class="btn sm" data-reset>필터 초기화</button>' })}`;
  }
  const list = sortProducts(filterProducts(withBase(f, o)), o.order && f.sort === 'editor' ? o.order : f.sort, { engage });
  return `<div class="result-meta"><span><b>${list.length.toLocaleString('ko-KR')}</b></span>${o.meta ? o.meta() : ''}<span class="meta">${esc((o.sorts || SORTS).find((s) => s.id === f.sort)?.label ?? (o.sorts || SORTS)[0].label)}</span></div>${listMode() === 'list' ? grid(list, 'list') : grid(list)}`;
}

/** The conditions of a screen that are always on; one of the same kind chosen by the reader takes their place. */
const withBase = (f, o) => { if (!o.base) return f; const n = { ...f }; for (const [k, v] of Object.entries(o.base)) if (!f[k].length) n[k] = v; return n; };
const count = (f, o) => facets(withBase(f, o));

const HINT = {
  sl: '브랜드 공식 온라인몰에서 확인한 할인이에요. 확인하고 7일이 지나면 빠져요.',
  av: '확인한 날의 공식 사이트와 기사 기준이에요. 매장 재고와는 다를 수 있어요.',
  gd: '같은 카테고리의 모든 브랜드 상품과 가격을 견줘 나눈 구분이에요. 브랜드의 공식 등급이 아니에요.', lv: '그 브랜드 안에서 입문용인지, 대표 모델인지, 최고가 라인인지를 메종 노트가 나눴어요.', lg: '로고가 얼마나 드러나는지에 따른 구분이에요.', co: '브랜드 본사가 있는 나라예요.',
  er: '브랜드 설립 연도 기준이에요.', pr: '세일 중인 상품은 할인가로 나눠요. 가격을 모르는 상품은 나오지 않아요.', a: '나이대는 메종 노트의 제안이에요.', ti: '브랜드 전체의 가격 위치를 메종 노트가 나눈 구분이에요.',
  gr: `${CHECKED}에 확인한 소속이에요.`, de: '출처에서 등장 연도를 확인한 상품만 나와요.', tr: '기사와 리포트에 나온 트렌드예요.', z: '<span>카테고리를 고르면 크기, 핏, 굽 높이, 케이스 지름을 고를 수 있어요.</span> <span>들어갈 크기는 기록된 겉 크기로 어림한 구분이에요.</span>', s: '카테고리를 먼저 고르면 그 종류만 보여요.',
};
/** Options of one dimension for the filter sheet, with live counts. */
function dimOptions(d, k, fc, find = '') {
  const dim = DIM.get(k); let opts = dim.opts;
  if (dim.byCat && d.c.length) opts = opts.filter((o) => d.c.includes(o.cat));
  const counts = fc.counts[k]; const sel = d[k];
  if (k === 'br') {
    const q = norm(find);
    opts = opts.filter((o) => sel.includes(o.id) || ((counts.get(o.id) || 0) > 0 && (!q || norm(`${o.label} ${o.sub}`).includes(q))));
    opts = [...opts].sort((x, y) => Number(sel.includes(y.id)) - Number(sel.includes(x.id)));
  } else if (dim.byCat || opts.length > 12) opts = opts.filter((o) => sel.includes(o.id) || (counts.get(o.id) || 0) > 0);
  const row = (o) => {
    const on = sel.includes(o.id); const n = counts.get(o.id) ?? 0; const dis = !on && n === 0;
    const sw = k === 'cl' ? `<i class="swd" style="${o.hex === 'multi' ? 'background:conic-gradient(#A3262A,#C9A764,#41594A,#2F3D56,#E3C1B9,#A3262A)' : `background:${o.hex}`}"></i>` : '';
    return `<button class="fopt ${on ? 'on' : ''}" data-k="${k}" data-v="${esc(o.id)}" aria-pressed="${on}" ${dis ? 'disabled' : ''}><span class="t">${sw}${esc(o.label)}${o.sub ? `<small>${esc(o.sub)}</small>` : o.hint ? `<small>${esc(o.hint)}</small>` : ''}</span><span class="n">${n.toLocaleString('ko-KR')}</span>${on ? icon('check') : ''}</button>`;
  };
  return `${HINT[k] ? `<p class="hint">${HINT[k]}</p>` : ''}${opts.map(row).join('') || '<p class="hint">지금 조건에서는 고를 수 있는 항목이 없어요.</p>'}`;
}

function openFilter(f, apply, dim, o) {
  const d = { ...f }; for (const k of Object.keys(d)) if (Array.isArray(d[k])) d[k] = d[k].slice();
  let k = dim || lastDim; let find = '';
  let fc = count(d, o);
  const side = () => DIMS.map((x) => `<button data-dimtab="${x.k}" class="${k === x.k ? 'on' : ''}" aria-pressed="${k === x.k}">${esc(x.label)}${d[x.k].length ? `<i>${d[x.k].length}</i>` : ''}</button>`).join('');
  const foot = () => `<button class="btn ghost" data-clear>초기화</button><button class="btn primary" data-apply ${fc.total ? '' : 'disabled'}>${fc.total ? `${fc.total.toLocaleString('ko-KR')}개 상품 보기` : '조건에 맞는 상품이 없어요'}</button>`;
  const picked = () => { const c = KEYS.flatMap((x) => d[x].map((v) => ({ k: x, v, l: optLabel(x, v) }))); return c.length ? c.map((x) => `<button class="chip x" data-k="${x.k}" data-v="${esc(x.v)}" aria-label="${esc(x.l)} 조건 지우기">${esc(x.l)} ${icon('close')}</button>`).join('') : '<span class="meta">고른 조건이 여기에 모여요.</span>'; };
  const s = openSheet({
    title: '필터', full: true, cls: 'fsheet',
    body: `<div class="fpick" data-pick>${picked()}</div><div class="fgrid"><div class="fside" data-side>${side()}</div><div class="fmain"><div class="ffind" data-find ${k === 'br' ? '' : 'hidden'}>${icon('search')}<input type="search" placeholder="브랜드 이름" aria-label="브랜드 찾기" autocomplete="off"></div><div data-opts>${dimOptions(d, k, fc, find)}</div></div></div>`,
    foot: foot(),
  });
  const $ = (q) => s.sheet.querySelector(q);
  const main = $('.fmain');
  const refresh = (top = false) => {
    fc = count(d, o);
    const y = main.scrollTop;
    $('[data-opts]').innerHTML = dimOptions(d, k, fc, find);
    main.scrollTop = top ? 0 : y;
    $('[data-side]').innerHTML = side();
    $('[data-pick]').innerHTML = picked();
    $('.sheet-foot').innerHTML = foot();
  };
  $('[data-find] input').addEventListener('input', (e) => { find = e.target.value; $('[data-opts]').innerHTML = dimOptions(d, 'br', fc, find); });
  $(`[data-dimtab="${k}"]`)?.scrollIntoView({ block: 'center' });
  s.sheet.addEventListener('click', (e) => {
    const t = e.target.closest('[data-dimtab]');
    if (t) { k = t.dataset.dimtab; lastDim = k; $('[data-find]').hidden = k !== 'br'; refresh(true); return; }
    const c = e.target.closest('[data-k]');
    if (c && !c.disabled) {
      const key = c.dataset.k; const v = c.dataset.v;
      d[key] = d[key].includes(v) ? d[key].filter((x) => x !== v) : [...d[key], v];
      if (key === 'c') for (const x of ['s', 'z']) d[x] = d[x].filter((id) => !d.c.length || d.c.includes(DIM.get(x).opts.find((o) => o.id === id)?.cat));
      haptic('tick');
      refresh();
      return;
    }
    if (e.target.closest('[data-clear]')) { for (const x of KEYS) d[x] = []; d.q = ''; refresh(); return; }
    if (e.target.closest('[data-apply]')) { apply(d); closeSheet(s); }
  });
}

function openSort(f, apply, o) {
  const s = openSheet({
    title: '정렬',
    body: (o.sorts || SORTS).map((x) => `<button class="list-opt ${f.sort === x.id ? 'on' : ''}" data-sort="${x.id}" aria-pressed="${f.sort === x.id}">${esc(x.label)}${f.sort === x.id ? icon('check') : ''}</button>`).join('')
      + (o.sorts ? '' : '<p class="meta" style="padding:12px var(--gutter) 18px;margin:0">위클리 인덱스순은 판매량이 아닌 메종 노트 자체 기준이에요.</p>'),
  });
  s.sheet.addEventListener('click', (e) => {
    const b = e.target.closest('[data-sort]');
    if (b) { apply(b.dataset.sort); closeSheet(s); }
  });
}

/**
 * A list of items with its tabs, filters and order. The shop screen as it is; other screens (sale.js) add:
 * base: conditions always on, order: the order in place of ours, sorts: the orders to choose from, top: what stands above,
 * meta(): words beside the number of items, none(): shown when nothing fits, click(event): true when it was theirs, title.
 */
export function listing(ctx, o = {}) {
  let f = parseFilter(ctx.qs);
  const fc0 = count(f, o);
  const html = `${o.top || topbar({ back: true, title: f.c.length === 1 ? CAT.get(f.c[0]).label : '상품', right: searchBtn() })}<div data-ctl>${controls(f, fc0, o)}</div><div data-res>${results(f, fc0, o)}</div><p class="meta" style="padding:28px var(--gutter) 0;margin:0">${esc(PRICE_NOTE)}</p>`;

  const mount = (root) => {
    const ctl = root.querySelector('[data-ctl]');
    const res = root.querySelector('[data-res]');
    const update = (next, { keepScroll = false } = {}) => {
      f = next;
      ctx.setQuery(serializeFilter(f));
      const fc = count(f, o);
      // Keep the chip rows where the reader left them.
      const pos = [...ctl.querySelectorAll('.subtabs, .chips')].map((x) => x.scrollLeft);
      keepFocus(ctl, () => { ctl.innerHTML = controls(f, fc, o); });
      ctl.querySelectorAll('.subtabs, .chips').forEach((x, i) => { x.scrollLeft = pos[i] || 0; });
      res.innerHTML = results(f, fc, o);
      if (!keepScroll) {
        // If the user had scrolled into the results, bring the top of the results back under the sticky bars.
        const bar = root.querySelector('.toolbar');
        const top = bar.getBoundingClientRect().top + window.scrollY - parseInt(getComputedStyle(document.documentElement).getPropertyValue('--top-h'), 10);
        if (window.scrollY > top) window.scrollTo(0, top);
      }
    };
    const onClick = (e) => {
      const t = e.target;
      if (o.click?.(e)) return;
      const g = t.closest('[data-g]');
      if (g) { update({ ...f, g: f.g.length === 1 && f.g[0] === g.dataset.g ? [] : [g.dataset.g] }); haptic('tick'); return; } // a second tap shows everyone again
      const c = t.closest('[data-c]');
      if (c) { update({ ...f, c: c.dataset.c ? [c.dataset.c] : [], s: [], z: [] }); haptic('tick'); return; }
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
        for (const k of ['s', 'g', 'c']) if (!filterProducts(withBase(n, o)).length) n[k] = [];
        update(n);
        return;
      }
      if (t.closest('[data-vm]')) { setListMode(listMode() === 'list' ? 'grid' : 'list'); update(f, { keepScroll: false }); haptic('tick'); return; }
      const op = t.closest('[data-open]');
      if (op?.dataset.open === 'filter') openFilter(f, (d) => update(d), op.dataset.dim, o);
      else if (op?.dataset.open === 'sort') openSort(f, (sort) => update({ ...f, sort }), o);
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  const c1 = f.c.length === 1 ? CAT.get(f.c[0]).label : '';
  return { html, mount, title: o.title || c1 || '상품' };
}
export default function shop(ctx) { return listing(ctx); }
