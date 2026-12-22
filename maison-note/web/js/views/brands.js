// Brand directory: by level (the first view), or A-Z / ㄱ-ㅎ; search by name, filter by country, level, owner, era
// and field; shown as a list or a wall of logos. State lives in the URL (?q=&co=&ti=&gr=&er=&sp=&sort=&w=).
import { LANG } from '../i18n.js';
import { BRANDS, TAX, CHECKED } from '../data.js';
import { eraOf, norm, STRONG, levelOf, brandsOf } from '../engine.js';
import { topbar, searchBtn, empty, footer, bMark, brandRow } from '../comp.js';
import { esc, haptic, openSheet, closeSheet, keepFocus } from '../ui.js';
import { icon } from '../icons.js';

const collEn = new Intl.Collator('en', { sensitivity: 'base' });
const collKo = new Intl.Collator('ko');
const SORT = [['lv', '등급순'], ['en', 'A–Z'], ['ko', 'ㄱ–ㅎ']].filter(([id]) => id !== 'ko' || LANG === 'ko');
const DIM = [
  { k: 'ti', label: '등급', opts: TAX.tier, has: (b, v) => levelOf(b) === v },
  { k: 'sp', label: '분야', opts: TAX.cat, has: (b, v) => STRONG.get(b.id).some((x) => x.c === v) },
  { k: 'co', label: '나라', opts: TAX.country, has: (b, v) => b.co === v },
  { k: 'gr', label: '소속', opts: TAX.group, has: (b, v) => b.gr === v },
  { k: 'er', label: '시대', opts: TAX.era, has: (b, v) => eraOf(b) === v },
];
const HAY = new Map(BRANDS.map((b) => [b.id, norm([b.n, b.k, ...(b.alias || [])].join(' '))]));

function read(qs) {
  const sp = new URLSearchParams(qs);
  const s = { q: (sp.get('q') || '').slice(0, 30), sort: SORT.some(([id]) => id === sp.get('sort')) ? sp.get('sort') : 'lv', w: sp.get('w') === '1' };
  for (const d of DIM) s[d.k] = d.opts.some((o) => o.id === sp.get(d.k)) ? sp.get(d.k) : '';
  return s;
}
const write = (s) => [s.q && `q=${encodeURIComponent(s.q)}`, ...DIM.map((d) => s[d.k] && `${d.k}=${s[d.k]}`), s.sort !== 'lv' && `sort=${s.sort}`, s.w && 'w=1'].filter(Boolean).join('&');
const pass = (b, s, skip) => (!s.q || HAY.get(b.id).includes(norm(s.q))) && DIM.every((d) => d.k === skip || !s[d.k] || d.has(b, s[d.k]));

const CHO = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const PLAIN = { ㄲ: 'ㄱ', ㄸ: 'ㄷ', ㅃ: 'ㅂ', ㅆ: 'ㅅ', ㅉ: 'ㅈ' };
function initial(b, sort) {
  if (sort === 'ko') { const c = b.k.charCodeAt(0); if (c >= 0xac00 && c <= 0xd7a3) { const x = CHO[Math.floor((c - 0xac00) / 588)]; return PLAIN[x] || x; } return 'A–Z'; }
  const x = b.n.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').charAt(0).toUpperCase();
  return /[A-Z]/.test(x) ? x : '#';
}

function list(s) {
  const out = BRANDS.filter((b) => pass(b, s));
  if (s.sort !== 'lv') out.sort((a, b) => (s.sort === 'ko' ? collKo.compare(a.k, b.k) : collEn.compare(a.n, b.n)));
  if (!out.length) return empty('조건에 맞는 브랜드가 없어요.', { glyph: 'globe', action: '<button class="btn sm" data-breset>조건 지우기</button>' });
  const meta = `<div class="result-meta"><span><b>${out.length}</b></span><div class="sortline in">${SORT.map(([id, l]) => `<button data-bsort="${id}" class="${s.sort === id ? 'on' : ''}" aria-pressed="${s.sort === id}">${l}</button>`).join('')}<button class="vmi" data-bw aria-label="${s.w ? '목록으로 보기' : '로고로 보기'}">${icon(s.w ? 'list' : 'grid')}</button></div></div>`;
  const wall = (l) => `<div class="wall big">${l.map((b) => `<a href="#/b/${b.id}"><span>${bMark(b, 'wall')}</span><small>${esc(b.k)}</small></a>`).join('')}</div>`;
  if (s.sort === 'lv') {
    const lv = TAX.tier.map((t) => ({ t, l: brandsOf(t.id, out) })).filter((x) => x.l.length);
    return `${meta}${lv.length > 1 ? `<nav class="alphas lvs" aria-label="등급으로 이동">${lv.map(({ t }) => `<button data-al="${t.id}">${esc(t.label)}</button>`).join('')}</nav>` : ''}
      ${lv.map(({ t, l }) => `<section><div class="lvh" id="al-${t.id}"><b>${esc(t.label)}</b><span>${l.length}</span></div>${s.w ? wall(l) : `<div class="blist">${l.map(brandRow).join('')}</div>`}</section>`).join('')}`;
  }
  if (s.w) return `${meta}${wall(out)}`;
  let prev = '';
  const rows = out.map((b) => {
    const i = initial(b, s.sort); const head = i !== prev ? `<div class="alpha" id="al-${esc(i)}">${esc(i)}</div>` : ''; prev = i;
    return head + brandRow(b);
  }).join('');
  const letters = [...new Set(out.map((b) => initial(b, s.sort)))];
  return `${meta}${letters.length > 6 ? `<nav class="alphas" aria-label="첫 글자로 이동">${letters.map((l) => `<button data-al="${esc(l)}">${esc(l)}</button>`).join('')}</nav>` : ''}<div class="blist">${rows}</div>`;
}

const controls = (s) => `<div class="quick bq">${DIM.map((d) => `<button class="${s[d.k] ? 'on' : ''}" data-bdim="${d.k}">${esc(s[d.k] ? d.opts.find((o) => o.id === s[d.k]).label : d.label)}${icon('down')}</button>`).join('')}${DIM.some((d) => s[d.k]) || s.q ? '<button class="plain" data-breset>초기화</button>' : ''}</div>`;

export default function brands(ctx) {
  let s = read(ctx.qs);
  const html = `${topbar({ title: '브랜드', right: searchBtn() })}
    <div class="bfind"><div class="sbox"><input type="search" value="${esc(s.q)}" placeholder="브랜드 이름으로 찾기" aria-label="브랜드 이름" maxlength="30" autocomplete="off" spellcheck="false" data-bq></div></div>
    <div data-ctl>${controls(s)}</div><div class="bres" data-res>${list(s)}</div>
    <p class="meta" style="padding:20px var(--gutter) 0;margin:0">나라는 현재 본사, 시대는 설립 연도 기준이에요. 등급은 가격으로 나눈 메종 노트의 구분이고 공식 등급이 아니에요(<a class="link" href="#/info/grade">기준 보기</a>). 같은 등급 안에서는 상품이 많은 순서예요. 소속은 ${CHECKED}에 확인했어요.</p>${footer()}`;
  const mount = (root) => {
    const ctl = root.querySelector('[data-ctl]');
    const res = root.querySelector('[data-res]');
    const inp = root.querySelector('[data-bq]');
    const update = (n) => { const x = ctl.firstElementChild?.scrollLeft || 0; s = n; ctx.setQuery(write(s)); keepFocus(root, () => { ctl.innerHTML = controls(s); res.innerHTML = list(s); }); ctl.firstElementChild.scrollLeft = x; };
    let timer;
    inp.addEventListener('input', () => { clearTimeout(timer); timer = setTimeout(() => update({ ...s, q: inp.value.trim() }), 120); });
    const openDim = (k) => {
      const d = DIM.find((x) => x.k === k);
      const opts = d.opts.map((o) => ({ o, n: BRANDS.filter((b) => pass(b, s, k) && d.has(b, o.id)).length })).filter((x) => x.n || s[k] === x.o.id);
      const sh = openSheet({ title: d.label, body: `<button class="list-opt ${s[k] ? '' : 'on'}" data-pick="">전체</button>${opts.map(({ o, n }) => `<button class="list-opt ${s[k] === o.id ? 'on' : ''}" data-pick="${o.id}" aria-pressed="${s[k] === o.id}"><span>${esc(o.label)}${k === 'ti' ? ` <small class="meta">${esc(brandsOf(o.id).slice(0, 3).map((b) => b.k).join(', '))}</small>` : o.hint ? ` <small class="meta">${esc(o.hint)}</small>` : ''}</span><span class="n">${n}</span></button>`).join('')}` });
      sh.sheet.addEventListener('click', (e) => { const b = e.target.closest('[data-pick]'); if (!b) return; update({ ...s, [k]: b.dataset.pick }); haptic('tick'); closeSheet(sh); });
    };
    const onClick = (e) => {
      const d = e.target.closest('[data-bdim]'); if (d) { openDim(d.dataset.bdim); return; }
      const so = e.target.closest('[data-bsort]'); if (so) { update({ ...s, sort: so.dataset.bsort }); haptic('tick'); return; }
      if (e.target.closest('[data-bw]')) { update({ ...s, w: !s.w }); haptic('tick'); return; }
      const al = e.target.closest('[data-al]');
      if (al) {
        // Rows off screen only have an estimated height, so jump and then correct once they are laid out.
        const el = root.querySelector(`#al-${CSS.escape(al.dataset.al)}`);
        const jump = (n) => { if (!el || !el.isConnected) return; const d = el.getBoundingClientRect().top - 60; if (Math.abs(d) > 1) window.scrollTo(0, window.scrollY + d); if (n) requestAnimationFrame(() => jump(n - 1)); };
        jump(4); haptic('tick'); return;
      }
      if (e.target.closest('[data-breset]')) { inp.value = ''; update({ ...s, q: '', co: '', sp: '', ti: '', gr: '', er: '' }); }
    };
    root.addEventListener('click', onClick);
    return () => { clearTimeout(timer); root.removeEventListener('click', onClick); };
  };
  return { html, mount, title: '브랜드' };
}
