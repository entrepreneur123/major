// Category browser: every classification on one screen. The left rail picks what to browse by
// (product categories, then age, mood, occasion, price ...), the right pane lists its options
// with the number of items. State lives in ?v=.
import { TAX, THEMES } from '../data.js';
import { CAT, SUB_COUNT, FAME, facets, emptyFilter, filterFrom, shopLink, BRAND, themeProducts } from '../engine.js';
import { TREND, GUIDES } from '../editorial.js';
import { topbar, searchBtn, bMark } from '../comp.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';

const EXTRA = [
  ['age', '나이대'], ['mood', '무드'], ['occasion', '상황'], ['price', '예산'], ['trend', '트렌드'], ['theme', '테마'],
  ['color', '컬러'], ['material', '소재'], ['pattern', '패턴'], ['logo', '로고·레벨'], ['decade', '등장 시기'], ['house', '브랜드 분류'],
];
const VIEWS = new Set([...TAX.cat.map((c) => c.id), ...EXTRA.map(([id]) => id)]);

const n = (m, id) => m.get(id) || 0;
const row = (href, text, count, sub = '') => `<a class="crow" href="${href}"><span class="t">${esc(text)}${sub ? `<small>${esc(sub)}</small>` : ''}</span><span class="n">${count}</span></a>`;
const swatch = (o) => `<i class="swd" style="${o.hex === 'multi' ? 'background:conic-gradient(#A3262A,#C9A764,#41594A,#2F3D56,#E3C1B9,#A3262A)' : `background:${o.hex}`}"></i>`;
const block = (title, body) => `<section class="cblock"><h3>${esc(title)}</h3>${body}</section>`;

function pane(v) {
  const all = facets(emptyFilter());
  const C = all.counts;
  const cat = CAT.get(v);
  if (cat) {
    const f = facets(filterFrom({ c: [v] }));
    const fame = [...FAME.entries()].filter(([sid]) => cat.subs.some((s) => s.id === sid)).flatMap(([, list]) => list.map((x) => x.b.id));
    const top = [...new Set(fame)].map((id) => ({ b: BRAND.get(id), n: f.counts.br.get(id) || 0 })).sort((x, y) => y.n - x.n).slice(0, 8);
    const det = TAX.detail.filter((d) => d.cat === v && n(f.counts.z, d.id));
    return `<a class="call" href="#/shop?c=${v}">${esc(cat.label)} 전체 <span class="n">${f.total}</span>${icon('right')}</a>
      <div class="cg3">${[['W', '여성'], ['M', '남성'], ['U', '공용']].map(([g, l]) => `<a href="#/shop?c=${v}&g=${g}">${l} <span class="n">${n(f.counts.g, g)}</span></a>`).join('')}</div>
      ${cat.groups.map((g) => ({ g, subs: g.subs.filter((s) => SUB_COUNT.get(s.id)) })).filter((x) => x.subs.length).map(({ g, subs }) => block(g.label, subs.map((s) => row(`#/type/${s.id}`, s.label, SUB_COUNT.get(s.id))).join(''))).join('')}
      ${det.length ? block(TAX.detailName.find((d) => d.id === v)?.label || '세부', det.map((d) => row(`#/shop?c=${v}&z=${d.id}`, d.label, n(f.counts.z, d.id))).join('')) : ''}
      ${top.length ? block(`${cat.label}로 알려진 브랜드`, `<div class="wall sm">${top.map((x) => `<a href="#/b/${x.b.id}" aria-label="${esc(x.b.n)}">${bMark(x.b, 'wall')}</a>`).join('')}</div>`) : ''}
      ${block('예산', TAX.price.filter((p) => n(f.counts.pr, p.id)).map((p) => row(`#/shop?c=${v}&pr=${p.id}`, p.label, n(f.counts.pr, p.id))).join(''))}`;
  }
  const hint = (kind, id) => GUIDES[kind]?.[id]?.d || '';
  switch (v) {
    case 'age': return block('나이대로 찾기', TAX.age.map((a) => row(`#/g/age/${a.id}`, a.label, n(C.a, a.id), GUIDES.ages?.[a.id]?.t || '')).join(''))
      + '<p class="cnote">나이대는 메종 노트가 제안하는 구분이에요. 정해진 규칙이 아니니 마음에 드는 것부터 보세요.</p>';
    case 'mood': return block('무드로 찾기', TAX.mood.filter((m) => n(C.m, m.id)).map((m) => row(`#/g/mood/${m.id}`, m.label, n(C.m, m.id), hint('moods', m.id))).join(''));
    case 'occasion': return block('상황으로 찾기', TAX.occasion.filter((o) => n(C.o, o.id)).map((o) => row(`#/g/occasion/${o.id}`, o.label, n(C.o, o.id), hint('occasions', o.id))).join(''));
    case 'price': return block('예산으로 찾기', TAX.price.filter((p) => n(C.pr, p.id)).map((p) => row(`#/shop?pr=${p.id}`, p.label, n(C.pr, p.id))).join(''));
    case 'trend': return block('트렌드로 찾기', TREND.trends.map((t) => row(`#/trend/${t.id}`, t.k, n(C.tr, t.id), t.d)).join('') || '<p class="cnote">준비 중이에요.</p>');
    case 'theme': return [...new Set(THEMES.map((t) => t.grp))].map((g) => block(g, THEMES.filter((t) => t.grp === g).map((t) => ({ t, c: themeProducts(t).length })).filter((x) => x.c).map(({ t, c }) => row(`#/t/${t.id}`, t.ko, c, t.desc)).join(''))).join('');
    case 'color': return block('컬러', TAX.color.filter((o) => n(C.cl, o.id)).map((o) => `<a class="crow" href="#/shop?cl=${o.id}"><span class="t">${swatch(o)}${esc(o.label)}</span><span class="n">${n(C.cl, o.id)}</span></a>`).join(''));
    case 'material': return block('소재', TAX.material.filter((o) => n(C.mt, o.id)).map((o) => row(`#/g/material/${o.id}`, o.label, n(C.mt, o.id))).join(''));
    case 'pattern': return block('패턴', TAX.pattern.filter((o) => n(C.pt, o.id)).map((o) => row(`#/g/pattern/${o.id}`, o.label, n(C.pt, o.id))).join(''));
    case 'logo': return block('로고가 드러나는 정도', TAX.logo.map((o) => row(`#/shop?lg=${o.id}`, o.label, n(C.lg, o.id), o.hint)).join(''))
      + block('레벨', TAX.level.map((o) => row(`#/shop?lv=${o.id}`, o.label, n(C.lv, o.id), o.hint)).join('')) + block('시즌', TAX.season.map((o) => row(`#/shop?se=${o.id}`, o.label, n(C.se, o.id))).join(''));
    case 'decade': return block('처음 나온 시기', TAX.decade.filter((o) => n(C.de, o.id)).map((o) => row(`${shopLink({ de: [o.id], sort: 'year' })}`, o.label, n(C.de, o.id))).join(''))
      + '<p class="cnote">출처에서 등장 연도를 확인한 상품만 세었어요.</p>';
    default: return block('브랜드 가격대', TAX.tier.map((o) => row(`#/brands?ti=${o.id}`, o.label, n(C.ti, o.id), o.hint)).join(''))
      + block('나라', TAX.country.filter((o) => n(C.co, o.id)).map((o) => row(`#/brands?co=${o.id}`, o.label, n(C.co, o.id))).join(''))
      + block('소속 그룹', TAX.group.filter((o) => n(C.gr, o.id)).map((o) => row(`#/brands?gr=${o.id}`, o.label, n(C.gr, o.id))).join(''))
      + block('시대', TAX.era.map((o) => row(`#/brands?er=${o.id}`, o.label, n(C.er, o.id), o.hint)).join(''));
  }
}

export default function category(ctx) {
  let v = VIEWS.has(ctx.query.get('v')) ? ctx.query.get('v') : 'bag';
  const btn = (id, l) => `<button role="tab" data-v="${id}" class="${v === id ? 'on' : ''}" aria-selected="${v === id}">${esc(l)}</button>`;
  const side = () => `${TAX.cat.map((c) => btn(c.id, c.label)).join('')}<hr>${EXTRA.map(([id, l]) => btn(id, l)).join('')}`;
  const html = `${topbar({ title: '카테고리', right: searchBtn() })}
<div class="cbrowse"><div class="cside" role="tablist" aria-orientation="vertical" aria-label="분류 기준" data-side>${side()}</div><div class="cpane" data-pane role="tabpanel">${pane(v)}</div></div>`;
  const mount = (root) => {
    const paneEl = root.querySelector('[data-pane]');
    const sideEl = root.querySelector('[data-side]');
    const onClick = (e) => {
      const b = e.target.closest('[data-v]');
      if (!b || b.dataset.v === v) return;
      v = b.dataset.v;
      ctx.setQuery(`v=${v}`);
      sideEl.querySelectorAll('[data-v]').forEach((x) => { const on = x.dataset.v === v; x.classList.toggle('on', on); x.setAttribute('aria-selected', String(on)); });
      paneEl.innerHTML = pane(v);
      window.scrollTo(0, 0);
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    sideEl.querySelector('.on')?.scrollIntoView({ block: 'nearest' });
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '카테고리' };
}
