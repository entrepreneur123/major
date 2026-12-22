// Home: search, this week's theme, categories, then the ways in: hot items, age, mood, what each
// garment type's famous brands are, trends, the weekly index, brands, budget and themes.
import { THEMES, TAX, LISTED_CATS, PRODUCTS, BRANDS, INDEX_NOTE } from '../data.js';
import { themeOfWeek, themeProducts, indexBoard, weekLabel, weekOf, PROD, SUB, FAME, facets, emptyFilter, showcase, label, itemsOf } from '../engine.js';
import { TREND, GUIDES } from '../editorial.js';
import { topbar, searchBtn, secHead, indexRow, rail, pImg, heroPicks, footer, bMark } from '../comp.js';
import { hotRow, trendItems } from './trend.js';
import { fameRows } from './type.js';
import { themeRow } from './lists.js';
import { engage } from '../signals.js';
import { seenIds } from '../store.js';
import { LOGOS } from '../media.js';
import { bestAt } from './known.js';
import { adBanner } from '../ads.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';

// Remembered while the app is open, so going back to the home screen keeps the chosen tab.
const pick = { age: '30e', fame: '', gender: '' };
// Garment types that several brands are known for, clothing first (the owner's question was
// "which garment types are famous, and whose").
const FAME_TYPES = ['trench', 'coat', 'tweed', 'knit', 'down', 'blazer', 'suit', 'denim', 'shirt', 'onepiece', 'leatherjk', 'tophandle', 'chain', 'hobo', 'tote', 'loafer', 'flats', 'pumps', 'sneakers', 'boots', 'ring', 'bangle', 'necklace', 'diver', 'chrono', 'scarf', 'sunglasses', 'niche', 'tableware'];

export default function home() {
  const now = new Date();
  const wk = weekLabel(now);
  const seed = `${weekOf(now).y}-${weekOf(now).w}`;
  const t = themeOfWeek(now);
  const tItems = themeProducts(t);
  const C = facets(emptyFilter()).counts;
  const board = indexBoard({ now, limit: 5, engage });
  const seen = seenIds().map((id) => PROD.get(id)).filter(Boolean).slice(0, 10);
  const fameTypes = FAME_TYPES.filter((s) => (FAME.get(s) || []).length > 1);
  if (!fameTypes.includes(pick.fame)) pick.fame = fameTypes[0] || '';

  const agePane = () => {
    const list = PRODUCTS.filter((p) => p.a.includes(pick.age) && (!pick.gender || p.g.includes(pick.gender) || p.g.includes('U')));
    const g = GUIDES.ages?.[pick.age];
    return `${g?.d ? `<p class="pad agep">${esc(g.d)}</p>` : ''}${rail(showcase(list, 12, { perBrand: 1, perCat: 3, seed: `${seed}${pick.age}` }))}
      <div class="pad"><a class="btn ghost block" href="#/g/age/${pick.age}">${esc(label('age', pick.age))} 가이드 보기 ${icon('right')}</a></div>`;
  };
  const famePane = () => { const list = (FAME.get(pick.fame) || []).slice().sort((x, y) => (itemsOf(y.b.id, pick.fame)[0]?.es || 0) - (itemsOf(x.b.id, pick.fame)[0]?.es || 0)); return `${fameRows(list.slice(0, 5), pick.fame)}<a class="btn ghost block" href="#/type/${pick.fame}">${esc(SUB.get(pick.fame)?.label || '')} 더 보기 ${icon('right')}</a>`; };
  const moodPick = TAX.mood.map((m) => ({ m, n: C.m.get(m.id) || 0 })).filter((x) => x.n).sort((x, y) => y.n - x.n).slice(0, 12);
  const wall = BRANDS.filter((b) => LOGOS[b.id]).map((b) => ({ b, n: C.br.get(b.id) || 0 })).sort((x, y) => y.n - x.n).slice(0, 15);
  const hot = TREND.hot.slice().sort((x, y) => Number(Boolean(y.pid)) - Number(Boolean(x.pid))).slice(0, 5);
  const chipTabs = (attr, list, on) => `<div class="chips tchips">${list.map(([id, l]) => `<button class="chip ${on === id ? 'on' : ''}" ${attr}="${id}" aria-pressed="${on === id}">${esc(l)}</button>`).join('')}</div>`;

  const strong = LISTED_CATS.map((c) => ({ c, list: bestAt(c.id).slice(0, 6) })).filter((x) => x.list.length);

  const html = `
${topbar({ home: true, right: searchBtn() })}
<a class="hsearch" href="#/search">${icon('search')}<span>브랜드, 상품, 무드로 찾기</span></a>
<nav class="caticons" aria-label="카테고리">${LISTED_CATS.map((c) => `<a href="#/cat?v=${c.id}">${icon(c.icon)}<span>${esc(c.label)}</span></a>`).join('')}</nav>
<a class="hero" href="#/t/${t.id}">
  <div class="hero-img">${heroPicks(tItems).map((p) => pImg(p)).join('')}</div>
  <div class="hero-txt"><div class="kicker">이번 주 테마 · ${esc(wk)}</div><h2 class="h1">${esc(t.ko)}</h2><p>${esc(t.desc)}</p>
    <span class="go">${tItems.length}개 상품 보기 ${icon('right')}</span></div>
</a>

${hot.length ? `<section class="section">${secHead('지금 화제인 제품', { sub: '기사와 공개 리포트가 꼽은 제품', more: '#/trend?v=hot' })}<div class="hots">${hot.map(hotRow).join('')}</div></section>` : ''}

<section class="section flush"><div class="pad">${secHead('나이대로 보기', { more: '#/cat?v=age', moreLabel: '전체 나이대' })}</div>
  ${chipTabs('data-age', TAX.age.map((a) => [a.id, a.label]), pick.age)}
  <div class="gsw pad" role="group" aria-label="성별">${[['', '전체'], ['W', '여성'], ['M', '남성']].map(([id, l]) => `<button data-ag="${id}" class="${pick.gender === id ? 'on' : ''}" aria-pressed="${pick.gender === id}">${l}</button>`).join('')}</div>
  <div data-agepane>${agePane()}</div>
</section>

<section class="section">${secHead('무드로 보기', { more: '#/cat?v=mood', moreLabel: `${TAX.mood.length}가지 무드` })}
  <div class="moods">${moodPick.map(({ m, n }) => `<a href="#/g/mood/${m.id}"><b>${esc(m.label)}</b><span>${n}</span></a>`).join('')}</div>
</section>

<section class="section">${secHead('브랜드 주특기', { sub: '브랜드마다 가장 잘 알려진 분야예요', more: '#/known' })}
  <div class="kn">${strong.map(({ c, list }) => `<a href="#/known?c=${c.id}"><span class="kc">${icon(c.icon)}${esc(c.label)}</span><span class="kb">${esc(list.map((x) => x.b.k).join(', '))}</span></a>`).join('')}</div>
</section>

${adBanner('home')}

${fameTypes.length ? `<section class="section flush"><div class="pad">${secHead('종류별 대표 브랜드', { sub: '어떤 종류를 어느 브랜드가 잘하는지 모았어요', more: '#/cat?v=clothing' })}</div>
  ${chipTabs('data-fame', fameTypes.map((s) => [s, SUB.get(s).label]), pick.fame)}
  <div class="pad" data-famepane>${famePane()}</div></section>` : ''}

${TREND.trends.length ? `<section class="section">${secHead('트렌드', { sub: '출처가 있는 것만 모았어요', more: '#/trend' })}
  <div class="tlist">${TREND.trends.slice(0, 6).map((x) => `<a class="trow" href="#/trend/${x.id}"><div><div class="k">${esc(x.k)}</div><div class="d">${esc(x.d)}</div></div><div class="thumbs">${heroPicks(showcase(trendItems(x), 4, { photo: 40 }), 2).map((p) => pImg(p, '', { sizes: '56px' })).join('')}</div></a>`).join('')}</div></section>` : ''}

<section class="section">${secHead('이번 주 인덱스', { sub: `${wk} · 메종 노트 자체 기준`, more: '#/index' })}
  <div class="ilist">${board.map(indexRow).join('')}</div>
  <div class="note-line">${icon('info')}<span>${esc(INDEX_NOTE)}</span></div>
</section>

<section class="section">${secHead('브랜드', { more: '#/brands', moreLabel: `${BRANDS.length}개 전체보기` })}
  <div class="wall">${wall.map(({ b }) => `<a href="#/b/${b.id}" aria-label="${esc(b.n)}">${bMark(b, 'wall')}</a>`).join('')}</div>
</section>

<section class="section">${secHead('예산으로 보기')}
  <div class="budget">${TAX.price.filter((p) => C.pr.get(p.id)).map((p) => `<a href="#/shop?pr=${p.id}"><b>${esc(p.label)}</b><span>${C.pr.get(p.id)}</span></a>`).join('')}</div>
</section>

<section class="section">${secHead('상황으로 보기', { more: '#/cat?v=occasion' })}
  <div class="chips wrap">${TAX.occasion.filter((o) => C.o.get(o.id)).map((o) => `<a class="chip" href="#/g/occasion/${o.id}">${esc(o.label)} <span class="n">${C.o.get(o.id)}</span></a>`).join('')}</div>
</section>

${GUIDES.firsts?.length ? `<section class="section">${secHead('처음이라면')}<div class="tlist">${GUIDES.firsts.slice(0, 5).map((x) => `<a class="trow" href="#/howto/${x.id}"><div class="k">${esc(x.k)}</div>${icon('right')}</a>`).join('')}<a class="trow" href="#/terms"><div class="k">용어 사전</div>${icon('right')}</a></div></section>` : ''}

<section class="section">${secHead('테마로 보기', { more: '#/themes', moreLabel: `${THEMES.length}개 전체보기` })}
  <div class="tlist">${[t, ...THEMES.filter((x) => x.id !== t.id && ['first', 'quiet', 'guest', 'gift-parents', 'winter'].includes(x.id))].map((th) => themeRow(th, th.id === t.id)).join('')}</div>
</section>

${seen.length ? `<section class="section flush"><div class="pad">${secHead('최근 본 상품')}</div>${rail(seen)}</section>` : ''}
${footer()}`;

  const mount = (root) => {
    const mark = (attr, val) => root.querySelectorAll(`[${attr}]`).forEach((x) => { const on = x.getAttribute(attr) === val; x.classList.toggle('on', on); x.setAttribute('aria-pressed', String(on)); });
    const onClick = (e) => {
      const a = e.target.closest('[data-age]'); const g = e.target.closest('[data-ag]'); const f = e.target.closest('[data-fame]');
      if (a) { pick.age = a.dataset.age; mark('data-age', pick.age); } else if (g) { pick.gender = g.dataset.ag; mark('data-ag', pick.gender); } else if (f) { pick.fame = f.dataset.fame; mark('data-fame', pick.fame); } else return;
      if (f) root.querySelector('[data-famepane]').innerHTML = famePane(); else root.querySelector('[data-agepane]').innerHTML = agePane();
      (a || f)?.scrollIntoView({ inline: 'center', block: 'nearest', behavior: 'smooth' });
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '' };
}
