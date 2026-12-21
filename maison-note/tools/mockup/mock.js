// Static UI mockup (시안) v2, built from the real design system (web/css/app.css) and data.
// Product images here are interim placeholders until web/js/art.js lands.
import { icon } from '../../web/js/icons.js';
import { BRANDS, PRODUCTS, TAX, THEMES, SEED_COMMENTS } from '../../web/js/data.js';

const won = (n) => '₩' + n.toLocaleString('ko-KR');
const brand = (id) => BRANDS.find((b) => b.id === id);
const prod = (id) => PRODUCTS.find((p) => p.id === id);
const lbl = (dim, id) => (TAX[dim].find((x) => x.id === id) || {}).label;

// ---- interim placeholder art: flat product shapes on a plain ground, soft contact shadow ----------------
const SHAPES = {
  flap: `<path d="M100 196C104 120 196 120 200 196" fill="none" stroke="#B9A16C" stroke-width="2.6" stroke-dasharray="5 3"/>
    <rect x="86" y="192" width="128" height="98" rx="6" fill="url(#body)"/>
    <path d="M86 198q0-6 6-6h116q6 0 6 6v40q-64 14-128 0z" fill="#2B2724"/>
    <rect x="141" y="229" width="18" height="12" rx="2" fill="#C8AD72"/>`,
  tote: `<path d="M110 196C110 130 190 130 190 196" fill="none" stroke="#5E432C" stroke-width="6"/>
    <path d="M80 192h140l-12 102H92z" fill="#7A5A3C"/><path d="M80 192h140l-2 16H82z" fill="#6A4C33"/>`,
  tophandle: `<path d="M122 192C122 142 178 142 178 192" fill="none" stroke="#3E2D22" stroke-width="7"/>
    <path d="M94 190h112l10 102H84z" fill="#5C4334"/><path d="M94 190h112l1 12H93z" fill="#4D372A"/>`,
  pendant: `<path d="M98 70C114 158 140 196 150 202C160 196 186 158 202 70" fill="none" stroke="#C8A866" stroke-width="1.6"/>
    <g transform="translate(150 240)"><g fill="#C8A866">${[0, 90, 180, 270].map((a) => `<circle r="19" transform="rotate(${a}) translate(0 -17)"/>`).join('')}</g>
    <g fill="#F4F1EA">${[0, 90, 180, 270].map((a) => `<circle r="14" transform="rotate(${a}) translate(0 -17)"/>`).join('')}<circle r="15"/></g></g>`,
  coat: `<path d="M128 104l-36 14q-8 3-9 11l-16 128 15 3 12-96-2 150h116l-2-150 12 96 15-3-16-128q-1-8-9-11l-36-14-22 28z" fill="#C49C6C"/>
    <path d="M128 104l10 74 12 18 12-18 10-74" fill="none" stroke="#A8825A" stroke-width="2"/><path d="M93 210h114" stroke="#A8825A" stroke-width="4"/>`,
  knit: `<path d="M124 100q26 16 52 0l32 12q8 3 10 11l16 120-17 4-14-90v136H97V157l-14 90-17-4 16-120q2-8 10-11z" fill="#B7B1A7"/>
    <path d="M124 100q26 24 52 0" fill="none" stroke="#9D978D" stroke-width="3"/>`,
  loafer: `<path d="M56 270v-24c0-6 4-10 10-9l28 4c15 2 26-4 32-15l8-13 36 28 56 15c15 4 24 13 24 28v6z" fill="#2A2420"/>
    <path d="M56 270h194v8H56z" fill="#3D3530"/><g fill="none" stroke="#C8AD72" stroke-width="2.4"><circle cx="160" cy="232" r="5"/><circle cx="186" cy="239" r="5"/><path d="M165 233l16 5"/></g>`,
  bangle: `<path fill-rule="evenodd" d="M76 232a74 44 0 1 0 148 0a74 44 0 1 0-148 0zM90 232a60 32 0 1 0 120 0a60 32 0 1 0-120 0z" fill="#CDAE6E"/>
    <path fill-rule="evenodd" d="M90 232a60 32 0 1 0 120 0a60 34 0 1 1-120 0z" fill="#B8975A"/>`,
};
const ART = { 'chanel-classic-1112': 'flap', 'vca-vintage-alhambra-pendant': 'pendant', 'maxmara-101801': 'coat', 'gucci-horsebit-1953-loafer': 'loafer',
  'cartier-love-bracelet': 'bangle', 'lv-neverfull-mm': 'tote', 'the-row-margaux-15': 'tophandle', 'loro-babycashmere-crew': 'knit', 'miumiu-wander-hobo': 'tophandle',
  'lv-speedy-25': 'tophandle', 'hermes-evelyne-16': 'tophandle', 'goyard-saint-louis-pm': 'tote' };
const CAT_ART = { bag: 'flap', clothing: 'coat', shoes: 'loafer', jewelry: 'pendant', watch: 'bangle', acc: 'knit' };
const uri = (k) => 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 360">
  <defs><linearGradient id="body" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2F2A26"/><stop offset="1" stop-color="#1C1917"/></linearGradient>
  <filter id="b" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="6"/></filter></defs>
  <rect width="300" height="360" fill="#F4F3F1"/><ellipse cx="150" cy="300" rx="84" ry="7" fill="#000" opacity=".12" filter="url(#b)"/>${SHAPES[k] || SHAPES.flap}</svg>`);
const img = (id) => uri(ART[id] || 'flap');

// ---- real numbers from data.js -------------------------------------------------------------------------
const QUIET = THEMES.find((t) => t.id === 'quiet');
const QUIET_ITEMS = PRODUCTS.filter((p) => p.lg === 'none' && p.m.includes('quiet')).sort((a, b) => b.es - a.es);
const BASE = PRODUCTS.filter((p) => (p.g.includes('W') || p.g.includes('U')) && p.c === 'bag');
const SEL = { lv: ['entry'], a: ['20'], o: ['daily'] };
const inPr = (p, id) => { const r = TAX.price.find((x) => x.id === id); return p.p >= r.min && (r.max == null || p.p <= r.max); };
const hit = (p, k, v) => (k === 'lv' ? p.lv === v : k === 'pr' ? inPr(p, v) : p[k].includes(v));
const match = (p, skip) => Object.entries(SEL).every(([k, vs]) => k === skip || vs.some((v) => hit(p, k, v)));
const SHOP = BASE.filter((p) => match(p)).sort((a, b) => b.es - a.es);
const LISTS = { lv: TAX.level, a: TAX.age, o: TAX.occasion, pr: TAX.price };
const facet = (k) => LISTS[k].map((o) => BASE.filter((p) => match(p, k) && hit(p, k, o.id)).length);
const now = new Date('2026-12-21T12:00:00');
const wom = Math.ceil((now.getDate() + ((new Date(now.getFullYear(), now.getMonth(), 1).getDay() + 6) % 7)) / 7);
const WEEK = `${now.getMonth() + 1}월 ${wom}주차`;

// ---- shared chrome -------------------------------------------------------------------------------------
const tabbar = (on) => `<nav class="tabbar">${[['home', '홈'], ['shop', '쇼핑'], ['brands', '브랜드'], ['heart', '위시'], ['user', '마이']]
  .map(([k, l]) => `<button class="tab ${on === k ? 'on' : ''}">${icon(k)}<span>${l}</span>${k === 'heart' ? '<i class="dot">3</i>' : ''}</button>`).join('')}</nav>`;
const card = (p, wish) => `<div class="card"><a><div class="ph"><img src="${img(p.id)}" alt=""></div>
  <div class="info"><div class="brand">${brand(p.b).n}</div><div class="name">${p.k}</div><div class="price">${won(p.p)}</div><div class="lv">${lbl('level', p.lv)}</div></div></a>
  <button class="wish ${wish ? 'on' : ''}">${icon('heart')}</button></div>`;

// ---- screens -------------------------------------------------------------------------------------------
const home = () => `
<header class="topbar home"><div class="l"></div><div class="wordmark">MAISON NOTE</div><div class="r"><button class="icon-btn">${icon('search')}</button></div></header>
<a class="hero"><div class="hero-img">${QUIET_ITEMS.slice(0, 3).map((p) => `<img src="${img(p.id)}" alt="">`).join('')}</div>
  <div class="hero-txt"><div class="kicker">이번 주 테마 · ${WEEK}</div><h2 class="h1">${QUIET.ko}</h2><p>${QUIET.desc}</p>
  <span class="go">${QUIET_ITEMS.length}개 아이템 보기 ${icon('right')}</span></div></a>
<div class="section"><div class="sec-head"><h3 class="h2">카테고리</h3></div>
  <div class="cats">${TAX.cat.map((c) => `<a class="cat"><img src="${uri(CAT_ART[c.id])}" alt=""><span>${c.label}</span></a>`).join('')}</div></div>
<div class="section"><div class="sec-head"><div><h3 class="h2">이번 주 인덱스</h3><div class="meta sub">${WEEK} · 메종 노트 자체 기준</div></div><a class="more">전체보기 ${icon('right')}</a></div>
  <div class="ilist">
  ${[['cartier-love-bracelet', 1, 'up', '▲2'], ['vca-vintage-alhambra-pendant', 2, '', '–'], ['the-row-margaux-15', 3, 'new', 'NEW']]
    .map(([id, r, cls, mv]) => { const p = prod(id); return `<div class="irow"><div class="rk">${r}</div><img src="${img(id)}" alt=""><div><div class="b">${brand(p.b).n}</div><div class="n">${p.k}</div><div class="pr">${won(p.p)}</div></div><div class="move ${cls}">${mv}</div></div>`; }).join('')}
  </div></div>
${tabbar('home')}`;

const shop = (withSheet) => `
<header class="topbar"><div class="l"></div><div class="title">쇼핑</div><div class="r"><button class="icon-btn">${icon('search')}</button></div></header>
<div class="seg">${['전체', '여성', '남성', '공용'].map((g, i) => `<button class="${i === 1 ? 'on' : ''}">${g}</button>`).join('')}</div>
<div class="subtabs" style="padding-top:6px">${['전체', ...TAX.cat.map((c) => c.label)].map((l, i) => `<button class="${i === 1 ? 'on' : ''}">${l}</button>`).join('')}</div>
<div class="chips" style="padding-bottom:14px;padding-top:4px">${['전체', ...TAX.cat[0].subs.map((s) => s.label)].map((l, i) => `<button class="chip ${i === 0 ? 'on' : ''}">${l}</button>`).join('')}</div>
<div class="toolbar"><button>${icon('filter')} 필터 <span class="badge">3</span></button><button>에디터 추천순 ${icon('down')}</button></div>
<div style="padding:12px 0 0"><div class="chips">${['입문', '데일리', '20대'].map((l) => `<button class="chip x">${l}${icon('close')}</button>`).join('')}<button class="chip plain">초기화</button></div></div>
<div class="result-meta"><span><b>${SHOP.length}</b>개 상품</span><span class="meta">가격은 예시</span></div>
<div class="grid">${SHOP.slice(0, 4).map((p, i) => card(p, i === 1)).join('')}</div>
${tabbar('shop')}
${withSheet ? filterSheet() : ''}`;

const accRow = (k, s, open, body) => `<div class="acc ${open ? 'open' : ''}"><button class="acc-h"><span class="k">${k}</span><span class="s">${s}</span>${icon('down')}</button>${open ? `<div class="acc-b">${body}</div>` : ''}</div>`;
const chipsOf = (list, onIds, counts) => `<div class="chips wrap">${list.map((o, i) => `<button class="chip ${onIds.includes(o.id) ? 'on' : ''} ${counts[i] === 0 && !onIds.includes(o.id) ? 'dis' : ''}">${o.label} <span class="n">${counts[i]}</span></button>`).join('')}</div>`;
const filterSheet = () => `<div class="scrim on"></div><section class="sheet full on">
  <div class="sheet-head"><button class="icon-btn">${icon('close')}</button><div class="title">필터</div><div></div></div>
  <div class="sheet-body">
  ${accRow('성별', '여성', false)}
  ${accRow('카테고리', '가방', false)}
  ${accRow('레벨', '입문', true, chipsOf(TAX.level, ['entry'], facet('lv')))}
  ${accRow('연령대', '20대', true, chipsOf(TAX.age, ['20'], facet('a')))}
  ${accRow('용도', '데일리', true, chipsOf(TAX.occasion, ['daily'], facet('o')))}
  ${accRow('가격대', '', true, chipsOf(TAX.price, [], facet('pr')))}
  ${['무드', '로고 노출', '브랜드', '시즌', '컬러', '소재', '브랜드 국가', '브랜드 시대'].map((k) => accRow(k, '', false)).join('')}
  </div>
  <div class="sheet-foot"><button class="btn ghost">초기화</button><button class="btn primary">${SHOP.length}개 상품 보기</button></div></section>`;

const brands = () => {
  const fr = BRANDS.filter((b) => b.co === 'fr');
  const cnt = (id) => PRODUCTS.filter((p) => p.b === id).length;
  const coCount = (co) => BRANDS.filter((b) => b.co === co).length;
  return `
<header class="topbar"><div class="l"></div><div class="title">브랜드</div><div class="r"><button class="icon-btn">${icon('search')}</button></div></header>
<div class="seg">${[['전체', BRANDS.length], ['프랑스', coCount('fr')], ['이탈리아', coCount('it')], ['미국', coCount('us')], ['영국', coCount('uk')]].map(([l, n], i) => `<button class="${i === 1 ? 'on' : ''}">${l}<span class="n">${n}</span></button>`).join('')}</div>
<div class="chips" style="padding:12px var(--gutter) 14px">${['전체', ...TAX.era.map((e) => e.label)].map((l, i) => `<button class="chip ${i === 0 ? 'on' : ''}">${l}</button>`).join('')}</div>
<div class="blist">${fr.slice(0, 8).map((b) => `<a class="brow"><div><div><span class="en">${b.n}</span><span class="ko">${b.k}</span></div><div class="ln">${b.line}</div></div>
  <div class="r"><span class="since">${b.y}년 설립</span><span>${cnt(b.id)}개 ${icon('right')}</span></div></a>`).join('')}</div>
${tabbar('brands')}`;
};

const pdp = () => {
  const p = prod('chanel-classic-1112'); const b = brand(p.b);
  const rv = SEED_COMMENTS[p.id] || [];
  const avg = (fn) => Math.round((rv.reduce((s, c) => s + fn(c), 0) / rv.length) * 10) / 10;
  const d = new Date(rv[0].ts);
  const date = `${d.getFullYear()}.${String(d.getMonth() + 1).padStart(2, '0')}.${String(d.getDate()).padStart(2, '0')}`;
  const sub = TAX.cat.find((c) => c.id === p.c).subs.find((s) => s.id === p.s).label;
  const fact = (k, v) => `<div class="fact"><dt>${k}</dt><dd>${v}</dd></div>`;
  const links = (arr) => arr.map((x) => `<a>${x}</a>`).join('');
  return `
<header class="topbar"><div class="l"><button class="icon-btn">${icon('back')}</button></div><div class="title"></div><div class="r"><button class="icon-btn">${icon('heart')}</button></div></header>
<div class="pdp-stage"><img src="${img(p.id)}" alt=""><span class="cap">일러스트 · 실제 제품 사진이 아닙니다</span></div>
<div class="pdp-head"><a class="brand">${b.n} ${icon('right')}</a><h1>${p.k}</h1><div class="en">${p.n}</div></div>
<div class="pdp-price"><span class="v">${won(p.p)}</span><span class="lbl">정가</span></div>
<div class="price-note">${icon('info')}<span>예시 가격입니다. 실제 매장 정가와 다를 수 있어요.</span></div>
<dl class="facts">
  ${fact('레벨', links([lbl('level', p.lv)]))}
  ${fact('카테고리', links([lbl('cat', p.c), sub]))}
  ${fact('추천 연령', links(p.a.map((a) => lbl('age', a))))}
  ${fact('용도', links(p.o.map((a) => lbl('occasion', a))))}
  ${fact('무드', links(p.m.map((a) => lbl('mood', a))))}
  ${fact('로고 노출', links([lbl('logo', p.lg)]))}
  ${Object.entries(p.spec).map(([k, v]) => fact(k, v)).join('')}
</dl>
<section class="editor"><span class="kicker">에디터 노트 · 이 아이템이 추구하는 것</span><h3>${p.ed.t}</h3>
  <div class="kw">${p.ed.kw.map((k) => `<span>#${k}</span>`).join('')}</div>
  <p>${p.ed.note}</p>
  <div class="tip"><b>이렇게 매치해요</b>${p.ed.tip}</div>
  <div class="by">메종 노트 에디터 · 자체 기준</div></section>
<a class="maison"><div><div class="t">${b.n} <span class="meta" style="text-transform:none;letter-spacing:0;font-weight:400">${b.k}</span></div><div class="d">${lbl('country', b.co)} · ${b.y}년 설립 · 아이템 ${PRODUCTS.filter((x) => x.b === b.id).length}개</div></div>${icon('right')}</a>
<section class="section"><div class="sec-head"><h3 class="h2">품평 <span class="meta" style="font-size:15px">${rv.length}</span></h3><a class="more">품평 쓰기 ${icon('edit')}</a></div>
  <div class="rv-summary"><div class="rv-score"><div class="big">${avg((c) => c.r).toFixed(1)}</div>${`<span class="stars">${[1, 2, 3, 4, 5].map((i) => icon('star', i <= Math.round(avg((c) => c.r)) ? 'f' : '')).join('')}</span>`}<div class="cnt">품평 ${rv.length}개</div></div>
    <div class="crit">${[['디자인', avg((c) => c.crit.d)], ['활용도', avg((c) => c.crit.u)], ['소장가치', avg((c) => c.crit.v)]].map(([k, v]) => `<div class="row"><span>${k}</span><div class="bar"><i style="width:${v * 20}%"></i></div><b>${v}</b></div>`).join('')}</div></div>
  <div class="rv-note">예시 품평 ${rv.length}개 포함 · 직접 쓴 품평은 이 기기에만 저장돼요</div>
  <div class="rv-tools"><div class="rv-sort"><button class="on">공감순</button><button>최신순</button><button>보유자만</button></div></div>
  ${rv.map((c, i) => `<article class="rv"><div class="top"><span class="nick">${c.nick}</span><span class="badge-s ${c.own === 'own' ? 'own' : ''}">${c.own === 'own' ? '보유' : '관심'}</span><span class="badge-s sample">예시</span><span class="date">${date}</span></div>
    <span class="stars">${[1, 2, 3, 4, 5].map((j) => icon('star', j <= c.r ? 'f' : '')).join('')}</span>
    <div class="crit-inline"><span>디자인 <b>${c.crit.d}</b></span><span>활용도 <b>${c.crit.u}</b></span><span>소장가치 <b>${c.crit.v}</b></span></div>
    <p class="text">${c.text}</p>
    <div class="acts"><button class="${i === 0 ? 'on' : ''}">${icon('like')} 공감 ${i === 0 ? 1 : 0}</button><button>${icon('flag')} 신고</button></div></article>`).join('')}
</section>
${tabbar('shop')}`;
};

const SAMPLE_TEXT = '데일리로 들기엔 조금 격식 있어 보이지만, 블랙 니트에 들면 잘 어울려요.';
const writeSheet = () => {
  const p = prod('chanel-classic-1112');
  return `<div class="scrim on"></div><section class="sheet full on">
  <div class="sheet-head"><button class="icon-btn">${icon('close')}</button><div class="title">품평 쓰기</div><div></div></div>
  <div class="sheet-body">
    <div class="rv-target"><img src="${img(p.id)}" alt=""><div><div class="b">${brand(p.b).n}</div><div class="n">${p.k}</div></div></div>
    <div class="form-row"><div class="k">이 아이템을</div><div class="toggle"><button class="on">갖고 있어요</button><button>관심 있어요</button></div></div>
    <div class="form-row"><div class="k">총점<span class="counter">4 / 5</span></div>
      <div class="rate">${[1, 2, 3, 4, 5].map((i) => `<button>${icon('star', i <= 4 ? 'f' : '')}</button>`).join('')}</div><div class="rate-cap">만족해요</div></div>
    <div class="form-row"><div class="k">항목별 평가</div><div class="crit-rate">
      ${[['디자인', 5], ['활용도', 3], ['소장가치', 4]].map(([k, v]) => `<div class="row"><span>${k}</span><div class="dots">${[1, 2, 3, 4, 5].map((i) => `<button><i class="${i <= v ? 'f' : ''}"></i></button>`).join('')}</div><b>${v}</b></div>`).join('')}
    </div></div>
    <div class="form-row"><div class="k">품평<span class="counter">${[...SAMPLE_TEXT].length} / 500</span></div>
      <textarea class="textarea">${SAMPLE_TEXT}</textarea>
      <div class="guide">${icon('info')}<span>비방, 개인정보, 외부 링크가 담긴 글은 숨김 처리될 수 있어요.</span></div></div>
  </div>
  <div class="sheet-foot"><button class="btn ghost">취소</button><button class="btn primary">등록</button></div></section>`;
};

// ---- mount ---------------------------------------------------------------------------------------------
const SET = new URLSearchParams(location.search).get('set') || '1';
const frames = SET === '1' ? [
  ['01 홈', '이번 주 테마 · 카테고리 · 인덱스', home(), null],
  ['02 쇼핑', '성별 → 카테고리 → 세부 → 필터', shop(false), null],
  ['03 필터', '15가지 구분 · 조건별 개수', shop(true), null],
  ['04 브랜드', '나라별 · 시대별 디렉터리', brands(), null],
] : [
  ['05 상품', '사진 · 정보 · 정가', pdp(), null],
  ['06 에디터 노트', '이 아이템이 추구하는 것', pdp(), '.editor'],
  ['07 품평', '유저 품평 · 항목별 평가', pdp(), '.rv-summary'],
  ['08 품평 쓰기', '보유/관심 · 별점 · 항목 · 글', pdp() + writeSheet(), '.rv-summary'],
];
document.getElementById('board').innerHTML = frames.map(([t, s]) => `
  <figure class="mframe"><figcaption><b>${t}</b><span>${s}</span></figcaption>
    <div class="phone"><div class="screen"><div class="scroller"><div class="app"></div></div></div></div></figure>`).join('');
const apps = document.querySelectorAll('.app');
frames.forEach(([, , html], i) => { apps[i].innerHTML = html; });
await document.fonts.ready;
await Promise.all([...document.images].map((im) => (im.complete ? 0 : new Promise((r) => { im.onload = im.onerror = r; }))));
frames.forEach(([, , , anchor], i) => {
  if (!anchor) return;
  const sc = apps[i].parentElement; const el = apps[i].querySelector(anchor);
  sc.scrollTop = el.offsetTop - 52 - 16;
});
document.querySelectorAll('.sheet.full .sheet-body').forEach((b) => { if (b.querySelector('.textarea')) b.scrollTop = b.scrollHeight; });
document.body.dataset.ready = '1';
