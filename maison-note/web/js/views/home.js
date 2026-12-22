// Home: a cover for this week's theme, the categories, the houses by level, the items the press is talking about,
// age bands, moods and trends. Everything else is one quiet list at the end.
import { TAX, LISTED_CATS, PRODUCTS, BRANDS, hasPhoto } from '../data.js';
import { themeOfWeek, themeProducts, weekOf, PROD, BRAND, showcase, label, brandsOf } from '../engine.js';
import { TREND, GUIDES } from '../editorial.js';
import { topbar, searchBtn, secHead, rail, pImg, heroPicks, footer, bMark, vert, cover, faceOf, brandRow, homeNav, priceHTML } from '../comp.js';
import { archivePhotos, archiveNote } from './archive.js';
import { adBanner } from '../ads.js';
import { esc, haptic } from '../ui.js';

// Remembered while the app is open, so going back to the home screen keeps the chosen tab.
const pick = { age: '30e', gender: '', lv: 'top' };
const AGE = { '20e': ['20', '초반'], '20l': ['20', '후반'], '30e': ['30', '초반'], '30l': ['30', '후반'], 40: ['40', '대'], 50: ['50', '대'], 60: ['60', '이상'] };

export default function home() {
  const now = new Date();
  const seed = `${weekOf(now).y}-${weekOf(now).w}`;
  const t = themeOfWeek(now);
  const [front, ...side] = heroPicks(themeProducts(t), 4); // the three beside it show on wide screens only
  const nMood = new Map();
  for (const p of PRODUCTS) for (const m of p.m) nMood.set(m, (nMood.get(m) || 0) + 1);

  const agePane = () => {
    const list = PRODUCTS.filter((p) => p.a.includes(pick.age) && (!pick.gender || p.g.includes(pick.gender) || p.g.includes('U')));
    return rail(showcase(list, 10, { perBrand: 1, perCat: 3, seed: `${seed}${pick.age}` }));
  };
  const lvPane = () => brandsOf(pick.lv).slice(0, 8).map(brandRow).join('');
  const hot = TREND.hot.map((h) => ({ h, p: h.pid && PROD.get(h.pid) })).filter((x) => x.p).sort((x, y) => hasPhoto(y.p) - hasPhoto(x.p)).slice(0, 8); // items one can see come first
  const nCol = new Set(PRODUCTS.flatMap((p) => p.cl || []));
  const said = showcase(PRODUCTS.filter((p) => p.vo), 10, { perBrand: 1, seed }); // items with reviews, others every week
  const past = archivePhotos(8); // another eight every week
  const moods = TAX.mood.map((m) => ({ m, n: nMood.get(m.id) || 0 })).filter((x) => x.n).sort((x, y) => y.n - x.n).slice(0, 14);
  const more = [['분야별 브랜드', '#/known'], ['예산', '#/cat?v=price'], ['상황', '#/cat?v=occasion'], ['테마', '#/themes'], ['이번 주 인덱스', '#/index'], ['상품 비교', '#/compare'], ['깊이 알기', '#/deep'],
    ...(GUIDES.firsts?.[0] ? [['처음이라면', `#/howto/${GUIDES.firsts[0].id}`]] : []), ['용어 사전', '#/terms']];

  const html = `
${topbar({ home: true, right: searchBtn() })}${homeNav('home')}
${cover(front, t.ko, { face: faceOf(t.id), href: `#/t/${t.id}`, aria: `이번 주 테마, ${t.ko}`, after: `<span class="cover-m" aria-hidden="true">${side.map((p) => pImg(p, '', { sizes: '200px' })).join('')}</span><span class="cover-d"><small>이번 주 테마</small>${esc(t.desc)}</span>` })}

<nav class="words" aria-label="카테고리">${LISTED_CATS.map((c) => `<a href="#/cat?v=${c.id}">${esc(c.label)}</a>`).join('')}</nav>

${hot.length ? `<section class="section flush"><div class="pad">${secHead('지금 화제', { more: '#/trend?v=hot' })}</div>
  <div class="rail big">${hot.map(({ p }) => `<div class="card"><a href="#/p/${p.id}"><div class="ph">${pImg(p, '', { sizes: '66vw' })}</div><div class="info"><div class="brand">${bMark(BRAND.get(p.b), 'card')}</div><div class="name">${esc(p.k)}</div><div class="price">${priceHTML(p)}</div></div></a></div>`).join('')}</div></section>` : ''}

<section class="section"><div class="hues" aria-label="색으로 보기">${TAX.color.filter((c) => nCol.has(c.id)).map((c) => `<a href="#/shop?cl=${c.id}" aria-label="${esc(c.label)}"><i class="cd c-${c.id}" style="--c:${c.hex || '#fff'}"></i><span>${esc(c.label.split('·')[0])}</span></a>`).join('')}</div></section>

${said.length > 4 ? `<section class="section flush"><div class="pad">${secHead('써 본 사람들의 말', { more: '#/shop?ph=voice' })}</div>
  ${rail(said, { note: (p) => p.vo })}</section>` : ''}

<section class="section flush"><div class="pad">${secHead('브랜드', { more: '#/brands', moreLabel: `${BRANDS.length}개 전체` })}</div>
  <div class="seg hlv" role="group" aria-label="브랜드 등급">${TAX.tier.map((x) => `<button data-hl="${x.id}" class="${pick.lv === x.id ? 'on' : ''}" aria-pressed="${pick.lv === x.id}">${esc(x.label)}</button>`).join('')}</div>
  <div class="blist" data-hlp>${lvPane()}</div>
</section>

${past.length > 4 ? `<section class="section flush"><div class="pad">${secHead('아카이브', { more: '#/archive' })}</div>
  ${rail(past, { note: archiveNote })}</section>` : ''}

<section class="section flush" aria-label="나이대로 보기">
  <div class="ages" role="group" aria-label="나이대">${TAX.age.map((a) => `<button data-age="${a.id}" class="${pick.age === a.id ? 'on' : ''}" aria-pressed="${pick.age === a.id}" aria-label="${esc(a.label)}"><b>${AGE[a.id][0]}</b><small>${AGE[a.id][1]}</small></button>`).join('')}</div>
  <div class="gsw pad"><span role="group" aria-label="성별">${[['', '전체'], ['W', '여성'], ['M', '남성']].map(([id, l]) => `<button data-ag="${id}" class="${pick.gender === id ? 'on' : ''}" aria-pressed="${pick.gender === id}">${l}</button>`).join('')}</span><a href="#/g/age/${pick.age}" data-ageg>${esc(label('age', pick.age))} 가이드</a></div>
  <div data-agepane>${agePane()}</div>
</section>

<section class="section flush"><div class="pad">${secHead('무드', { more: '#/cat?v=mood' })}</div>
  <div class="vcols">${moods.map(({ m }) => `<a class="${faceOf(m.id)}" href="#/g/mood/${m.id}">${vert(m.label)}</a>`).join('')}</div>
</section>

${TREND.trends.length ? `<section class="section">${secHead('트렌드', { more: '#/trend' })}
  <div class="lines">${TREND.trends.slice(0, 5).map((x) => `<a href="#/trend/${x.id}">${esc(x.k)}</a>`).join('')}</div></section>` : ''}

${adBanner('home')}

<nav class="morelist" aria-label="더 찾아보기">${more.map(([l, h]) => `<a href="${h}">${esc(l)}</a>`).join('')}</nav>
${footer()}`;

  const mount = (root) => {
    const mark = (attr, val) => root.querySelectorAll(`[${attr}]`).forEach((x) => { const on = x.getAttribute(attr) === val; x.classList.toggle('on', on); x.setAttribute('aria-pressed', String(on)); });
    const onClick = (e) => {
      const lv = e.target.closest('[data-hl]');
      if (lv) { pick.lv = lv.dataset.hl; mark('data-hl', pick.lv); root.querySelector('[data-hlp]').innerHTML = lvPane(); haptic('tick'); return; }
      const a = e.target.closest('[data-age]'); const g = e.target.closest('[data-ag]');
      if (a) {
        pick.age = a.dataset.age; mark('data-age', pick.age);
        const l = root.querySelector('[data-ageg]'); l.href = `#/g/age/${pick.age}`; l.textContent = `${label('age', pick.age)} 가이드`;
      } else if (g) { pick.gender = g.dataset.ag; mark('data-ag', pick.gender); } else return;
      root.querySelector('[data-agepane]').innerHTML = agePane();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '' };
}
