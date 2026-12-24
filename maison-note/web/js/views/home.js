// Home: search, this week's theme, the categories, new items, well-known models, what the press is talking about, colours, what reviewers say, brands,
// picks by age, moods, trends and the archive. Everything else is one small grid at the end.
import { TAX, LISTED_CATS, PRODUCTS, BRANDS, hasPhoto, detailsReady, loadDetails } from '../data.js';
import { themeOfWeek, themeProducts, weekOf, PROD, showcase, brandsOf, sortProducts } from '../engine.js';
import { reduced } from '../sales.js';
import { loadMarket, marketReady } from '../prices.js';
import { TREND, GUIDES } from '../editorial.js';
import { topbar, searchBtn, secHead, rail, pImg, heroPicks, footer, bMark, homeNav } from '../comp.js';
import { archivePhotos, archiveNote } from './archive.js';
import { trendItems } from './trend.js';
import { weekName } from './fresh.js';
import { FRONT } from '../front.js';
import { adBanner } from '../ads.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';
import { translate } from '../i18n.js';
import { OFF } from '../official.js';

// Remembered while the app is open, so going back to the home screen keeps the chosen tab.
const pick = { age: '30e', gender: '', lv: 'top' };


export default function home() {
  const now = new Date();
  const seed = `${weekOf(now).y}-${weekOf(now).w}`;
  const t = themeOfWeek(now);
  const own = PRODUCTS.filter((p) => !p.fx || p.id in OFF); // the pictures of the other items come after the first screen
  const [face, ...side] = heroPicks(showcase(themeProducts(t, own), 12, { perBrand: 1, photo: 40, seed }), 4); // the three beside it show on wide screens only
  const nMood = new Map();
  for (const p of PRODUCTS) for (const m of p.m) nMood.set(m, (nMood.get(m) || 0) + 1);

  const agePane = () => {
    const list = own.filter((p) => p.a.includes(pick.age) && (!pick.gender || p.g.includes(pick.gender) || p.g.includes('U')));
    return rail(showcase(list, 12, { perBrand: 1, perCat: 3, photo: 40, seed: `${seed}${pick.age}` }));
  };
  const lvPane = () => `<div class="wall named">${brandsOf(pick.lv).slice(0, 12).map((b) => `<a href="#/b/${b.id}"><span>${bMark(b, 'wall')}</span><small>${esc(b.k)}</small></a>`).join('')}</div>`;
  const hot = TREND.hot.map((h) => h.pid && PROD.get(h.pid)).filter((p, i, a) => p && a.indexOf(p) === i).sort((x, y) => hasPhoto(y) - hasPhoto(x)).slice(0, 10); // items one can see come first
  const nCol = new Set(PRODUCTS.flatMap((p) => p.cl || []));
  const said = showcase(PRODUCTS.filter((p) => p.vo), 12, { perBrand: 1, photo: 40, seed }); // items with reviews, others every week
  const past = archivePhotos(10); // another ten every week
  const moods = TAX.mood.map((m) => ({ m, n: nMood.get(m.id) || 0 })).filter((x) => x.n).sort((x, y) => y.n - x.n).slice(0, 14);
  const catPic = (c) => PROD.get(TAX.cat.find((x) => x.id === c).face) || heroPicks(PRODUCTS.filter((x) => x.c === c), 1)[0];
  const more = [['고르기 도우미', '#/find'], ['분야별 브랜드', '#/known'], ['예산별 보기', '#/cat?v=price'], ['상황별 보기', '#/cat?v=occasion'], ['이번 주 인덱스', '#/index'], ['상품 비교', '#/compare'], ['깊이 알기', '#/deep'],
    ...(GUIDES.firsts?.[0] ? [['처음이라면', `#/howto/${GUIDES.firsts[0].id}`]] : []), ['용어 사전', '#/terms'], ['테마', '#/themes'], ['정가 변동', '#/price?v=move'], ['나라별 정가', '#/price?v=world'], ['세금 계산', '#/price?v=tax'], ['보증과 반품', '#/info/care'], ['정보 기준일', '#/info/dates']];

  // The new items and the well-known models are among those read after the first screen: blank cards keep their place until then.
  const blank = `<div class="rail wait" aria-hidden="true">${'<div class="card"><span class="ph"></span><span class="info"></span></div>'.repeat(6)}</div>`;
  const onSale = () => sortProducts(reduced().filter(hasPhoto), 'mix').slice(0, 14);
  const front = (k) => { if (k === 's') return marketReady() ? rail(onSale()) : blank; const l = (k === 'n' ? FRONT.n.map(([id]) => id) : FRONT.i).map((id) => PROD.get(id)).filter(Boolean); return detailsReady ? rail(l) : blank; };
  const newest = FRONT.n[0]?.[1];

  const html = `
${topbar({ home: true, right: searchBtn() })}
<a class="sfield" href="#/search">${icon('search')}<span>브랜드, 상품을 검색해 보세요</span></a>
${homeNav('home')}
<a class="hero" href="#/t/${t.id}"><span class="hero-t"><small>이번 주 테마</small><b>${esc(t.ko)}</b><span>${esc(t.desc)}</span><em>보러 가기${icon('right')}</em></span>${face ? pImg(face, '', { sizes: '46vw' }) : ''}<span class="hero-m" aria-hidden="true">${side.map((p) => pImg(p, '', { sizes: '200px' })).join('')}</span></a>

<nav class="cats" aria-label="카테고리">${LISTED_CATS.map((c) => { const p = catPic(c.id); return `<a href="#/cat?v=${c.id}">${p ? pImg(p, '', { sizes: '80px', tile: 'thumb' }) : ''}<span>${esc(c.label)}</span></a>`; }).join('')}<a href="#/shop"><span class="pl pl-thumb allc">${icon('grid')}</span><span>전체</span></a></nav>

${!marketReady() || reduced().length ? `<section class="section flush"><div class="pad">${secHead('지금 세일 중', { more: '#/sale' })}</div><div data-front="s">${front('s')}</div></section>` : ''}

${newest ? `<section class="section flush"><div class="pad">${secHead(weekName(newest) === '이번 주' ? '이번 주 신상' : '신상품', { more: '#/new' })}</div><div data-front="n">${front('n')}</div></section>` : ''}

${FRONT.i.length ? `<section class="section flush"><div class="pad">${secHead('베스트 상품', { more: '#/best' })}</div><div data-front="i">${front('i')}</div></section>` : ''}

${hot.length ? `<section class="section flush"><div class="pad">${secHead('지금 화제', { more: '#/trend?v=hot' })}</div>${rail(hot)}</section>` : ''}

<section class="section">${secHead('색상으로 찾기', { more: '#/cat?v=color' })}<div class="hues">${TAX.color.filter((c) => nCol.has(c.id)).map((c) => `<a href="#/shop?cl=${c.id}" aria-label="${esc(c.label)}"><i class="cd c-${c.id}" style="--c:${c.hex || '#fff'}"></i><span>${esc(c.label.split('·')[0])}</span></a>`).join('')}</div></section>

${said.length > 4 ? `<section class="section flush"><div class="pad">${secHead('후기로 고르기', { more: '#/shop?ph=voice' })}</div>
  ${rail(said, { note: (p) => p.vo })}</section>` : ''}

<section class="section flush"><div class="pad">${secHead('브랜드', { more: '#/brands', moreLabel: `${BRANDS.length}개 전체보기` })}</div>
  <div class="chips" role="group" aria-label="브랜드 등급">${TAX.tier.map((x) => `<button class="chip ${pick.lv === x.id ? 'on' : ''}" data-hl="${x.id}" aria-pressed="${pick.lv === x.id}">${esc(x.label)}</button>`).join('')}</div>
  <div class="pad" data-hlp>${lvPane()}</div>
</section>

<section class="section flush"><div class="pad">${secHead('나이대별 추천', { more: `#/g/age/${pick.age}` })}</div>
  <div class="chips" role="group" aria-label="나이대">${TAX.age.map((a) => `<button class="chip ${pick.age === a.id ? 'on' : ''}" data-age="${a.id}" aria-pressed="${pick.age === a.id}">${esc(a.label)}</button>`).join('')}</div>
  <div class="gsw pad" role="group" aria-label="성별"><span>${[['', '전체'], ['W', '여성'], ['M', '남성']].map(([id, l]) => `<button data-ag="${id}" class="${pick.gender === id ? 'on' : ''}" aria-pressed="${pick.gender === id}">${l}</button>`).join('')}</span></div>
  <div data-agepane>${agePane()}</div>
</section>

${TREND.trends.length ? `<section class="section">${secHead('트렌드', { more: '#/trend' })}
  <div class="minis">${TREND.trends.slice(0, 5).map((x) => { const p = heroPicks(showcase(trendItems(x, own), 6, { perBrand: 1, photo: 40, seed: x.id }), 1)[0]; return `<a href="#/trend/${x.id}">${p ? pImg(p, '', { sizes: '64px' }) : '<span></span>'}<span><b>${esc(x.k)}</b><p>${esc(x.d)}</p></span>${icon('right')}</a>`; }).join('')}</div></section>` : ''}

<section class="section">${secHead('무드로 찾기', { more: '#/cat?v=mood' })}
  <div class="chips wrap">${moods.map(({ m }) => `<a class="chip" href="#/g/mood/${m.id}">${esc(m.label)}</a>`).join('')}</div>
</section>

${past.length > 4 ? `<section class="section flush"><div class="pad">${secHead('한정판과 단종 모델', { more: '#/archive' })}</div>
  ${rail(past, { note: archiveNote })}</section>` : ''}

${adBanner('home', true)}

<nav class="morelist" aria-label="더 찾아보기">${more.map(([l, h]) => `<a href="${h}">${esc(l)}</a>`).join('')}</nav>
${footer()}`;

  const mount = (root) => {
    const fill = (q) => root.querySelectorAll(q).forEach((x) => { if (x.isConnected) { x.innerHTML = front(x.dataset.front); translate(x); } });
    if (!detailsReady) loadDetails().then(() => fill('[data-front="n"], [data-front="i"]'), () => { /* app.js says so */ });
    if (!marketReady()) loadMarket().then(() => { if (reduced().length) fill('[data-front="s"]'); else root.querySelector('[data-front="s"]')?.closest('.section').remove(); }, () => { /* app.js says so */ });
    const mark = (attr, val) => root.querySelectorAll(`[${attr}]`).forEach((x) => { const on = x.getAttribute(attr) === val; x.classList.toggle('on', on); x.setAttribute('aria-pressed', String(on)); });
    const onClick = (e) => {
      const lv = e.target.closest('[data-hl]');
      if (lv) { pick.lv = lv.dataset.hl; mark('data-hl', pick.lv); root.querySelector('[data-hlp]').innerHTML = lvPane(); haptic('tick'); return; }
      const a = e.target.closest('[data-age]'); const g = e.target.closest('[data-ag]');
      if (a) {
        pick.age = a.dataset.age; mark('data-age', pick.age);
        root.querySelector('a[href^="#/g/age/"]').href = `#/g/age/${pick.age}`;
      } else if (g) { pick.gender = g.dataset.ag; mark('data-ag', pick.gender); } else return;
      root.querySelector('[data-agepane]').innerHTML = agePane();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '' };
}
