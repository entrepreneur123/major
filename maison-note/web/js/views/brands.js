// Brand directory: filter by country and era, sort A–Z or ㄱ–ㅎ. State lives in the URL (?co=&er=&sort=).
import { BRANDS, PRODUCTS, TAX } from '../data.js';
import { eraOf } from '../engine.js';
import { topbar, searchBtn, empty, footer, bMark } from '../comp.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';

const COUNT = new Map();
for (const p of PRODUCTS) COUNT.set(p.b, (COUNT.get(p.b) || 0) + 1);
const collEn = new Intl.Collator('en', { sensitivity: 'base' });
const collKo = new Intl.Collator('ko');
const ERA = new Set(TAX.era.map((e) => e.id));
const CO = new Set(TAX.country.map((c) => c.id));

function read(qs) {
  const sp = new URLSearchParams(qs);
  return {
    co: CO.has(sp.get('co')) ? sp.get('co') : '',
    er: ERA.has(sp.get('er')) ? sp.get('er') : '',
    sort: sp.get('sort') === 'ko' ? 'ko' : 'en',
  };
}
const write = (s) => [s.co && `co=${s.co}`, s.er && `er=${s.er}`, s.sort === 'ko' && 'sort=ko'].filter(Boolean).join('&');

function list(s) {
  const out = BRANDS.filter((b) => (!s.co || b.co === s.co) && (!s.er || eraOf(b) === s.er))
    .sort((a, b) => (s.sort === 'ko' ? collKo.compare(a.k, b.k) : collEn.compare(a.n, b.n)));
  if (!out.length) return empty('조건에 맞는 브랜드가 없어요.', { glyph: 'globe', action: '<button class="btn sm" data-breset>조건 지우기</button>' });
  const coLabel = (id) => TAX.country.find((c) => c.id === id)?.label ?? '';
  return `<div class="result-meta"><span><b>${out.length}</b>개 브랜드</span></div><div class="blist">${out.map((b) => `<a class="brow" href="#/b/${b.id}">
    <div><div class="nm">${bMark(b, 'list')}<span class="ko">${esc(b.k)}</span></div><div class="ln">${esc(b.line)}</div></div>
    <div class="r"><span>${esc(coLabel(b.co))}${b.y ? ` · ${b.y}` : ''}</span><span>아이템 ${COUNT.get(b.id) || 0}</span></div></a>`).join('')}</div>`;
}

function controls(s) {
  const nCo = (id) => BRANDS.filter((b) => b.co === id && (!s.er || eraOf(b) === s.er)).length;
  const nEr = (id) => BRANDS.filter((b) => eraOf(b) === id && (!s.co || b.co === s.co)).length;
  return `
<div class="seg" role="tablist" aria-label="나라">${[['', '전체'], ...TAX.country.map((c) => [c.id, c.label])].filter(([id]) => !id || nCo(id) || s.co === id)
    .map(([id, l]) => `<button role="tab" data-co="${id}" class="${s.co === id ? 'on' : ''}" aria-selected="${s.co === id}">${l}${id ? `<span class="n">${nCo(id)}</span>` : ''}</button>`).join('')}</div>
<div class="chips" style="padding:14px var(--gutter) 2px" aria-label="브랜드 시대">${TAX.era.map((e) => {
    const on = s.er === e.id; const n = nEr(e.id); const dis = !on && !n;
    return `<button class="chip ${on ? 'on' : ''} ${dis ? 'dis' : ''}" data-er="${e.id}" aria-pressed="${on}" aria-label="${esc(`${e.label}, ${e.hint}`)}" ${dis ? 'disabled' : ''}>${esc(e.label)} <span class="n">${n}</span></button>`;
  }).join('')}</div>
<div class="sortline"><button data-bsort="en" class="${s.sort === 'en' ? 'on' : ''}" aria-pressed="${s.sort === 'en'}">A–Z</button><button data-bsort="ko" class="${s.sort === 'ko' ? 'on' : ''}" aria-pressed="${s.sort === 'ko'}">ㄱ–ㅎ</button></div>`;
}

export default function brands(ctx) {
  let s = read(ctx.qs);
  const html = `${topbar({ title: '브랜드', right: searchBtn() })}<div data-ctl>${controls(s)}</div><div data-res>${list(s)}</div>
    <p class="meta" style="padding:20px var(--gutter) 0;margin:0">나라는 현재 본사 기준이에요. 시대는 설립 연도 기준으로 ${TAX.era.map((e) => `${esc(e.label)}(${esc(e.hint)})`).join(', ')}로 나눠요.</p>${footer()}`;
  const mount = (root) => {
    const ctl = root.querySelector('[data-ctl]');
    const res = root.querySelector('[data-res]');
    const update = (n) => { s = n; ctx.setQuery(write(s)); ctl.innerHTML = controls(s); res.innerHTML = list(s); haptic('tick'); };
    const onClick = (e) => {
      const co = e.target.closest('[data-co]'); if (co) { update({ ...s, co: co.dataset.co }); return; }
      const er = e.target.closest('[data-er]'); if (er && !er.disabled) { update({ ...s, er: s.er === er.dataset.er ? '' : er.dataset.er }); return; }
      const so = e.target.closest('[data-bsort]'); if (so) { update({ ...s, sort: so.dataset.bsort }); return; }
      if (e.target.closest('[data-breset]')) update({ co: '', er: '', sort: s.sort });
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '브랜드' };
}
