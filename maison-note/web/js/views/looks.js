// 착장: pictures of people wearing the items, from the brands' own pages. Each opens the item. Which pictures show a
// person is measured once when the pictures are collected (tools/photos/official.cjs writes worn.js).
import { TAX, OFFICIAL } from '../data.js';
import { PROD, BRAND, SUB } from '../engine.js';
import { topbar, searchBtn, homeNav, footer, empty, grid, wornCard } from '../comp.js';
import { esc, haptic, keepFocus } from '../ui.js';
import { icon } from '../icons.js';

let WORN = null; // [[item id, picture], …], one brand after the other
looks.load = () => (WORN ? null : import('../worn.js').then((m) => { WORN = OFFICIAL ? m.WORN : []; })); // all of them are the brands' own

const group = (cat, i) => TAX.cat.find((c) => c.id === cat).groups[i].subs.map((s) => s.id);
const KINDS = [
  ['outer', '아우터', (p) => group('clothing', 0).includes(p.s)], ['top', '상의', (p) => group('clothing', 1).includes(p.s)], ['bottom', '하의', (p) => group('clothing', 2).includes(p.s)],
  ['dress', '원피스·셋업', (p) => group('clothing', 3).includes(p.s)], ['bag', '가방', (p) => p.c === 'bag'], ['shoes', '신발', (p) => p.c === 'shoes'], ['jewelry', '주얼리', (p) => p.c === 'jewelry'], ['acc', '액세서리', (p) => p.c === 'acc'],
];

export default function looks(ctx) {
  let k = KINDS.some(([id]) => id === ctx.query.get('k')) ? ctx.query.get('k') : '';
  let g = /^[WM]$/.test(ctx.query.get('g') || '') ? ctx.query.get('g') : '';
  let s = SUB.has(ctx.query.get('s')) ? ctx.query.get('s') : ''; let br = BRAND.has(ctx.query.get('br')) ? ctx.query.get('br') : ''; // one type or one brand: from an item's page
  const chip = (on, attr, l) => `<button class="chip ${on ? 'on' : ''}" ${attr} aria-pressed="${on}">${esc(l)}</button>`;
  const body = () => {
    const kind = KINDS.find(([id]) => id === k);
    const list = WORN.map(([id, ...pic]) => ({ p: PROD.get(id), pic })).filter(({ p }) => p && (!g || p.g.includes(g) || p.g.includes('U')) && (!kind || kind[2](p)) && (!s || p.s === s) && (!br || p.b === br));
    return `<div class="chips tchips" role="group" aria-label="성별과 종류">${[[s, 's', SUB.get(s)?.label], [br, 'br', BRAND.get(br)?.k]].filter(([on]) => on).map(([, id, l]) => `<button class="chip on" data-x="${id}" aria-label="${esc(l)} 조건 빼기">${esc(l)}${icon('close')}</button>`).join('')}${[['W', '여성'], ['M', '남성']].map(([id, l]) => chip(g === id, `data-g="${id}"`, l)).join('')}<i class="sep"></i>${[['', '전체'], ...KINDS].map(([id, l]) => chip(k === id, `data-k="${id}"`, l)).join('')}</div>
      <div class="lookg">${list.length ? grid(list, wornCard) : empty('이 조건에 맞는 착용 사진이 아직 없어요.')}</div>`;
  };
  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('looks')}<div data-res>${body()}</div>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const onClick = (e) => {
      const b = e.target.closest('[data-g], [data-k], [data-x]');
      if (!b) return;
      if (b.dataset.x) { if (b.dataset.x === 's') s = ''; else br = ''; } else if (b.dataset.g) g = g === b.dataset.g ? '' : b.dataset.g; else k = b.dataset.k;
      ctx.setQuery([g && `g=${g}`, k && `k=${k}`, s && `s=${s}`, br && `br=${br}`].filter(Boolean).join('&'));
      const x = res.querySelector('.tchips').scrollLeft;
      keepFocus(res, () => { res.innerHTML = body(); }); res.querySelector('.tchips').scrollLeft = x; haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '착장' };
}
