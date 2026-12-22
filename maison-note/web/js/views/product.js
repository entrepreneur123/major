// Product page: image, name, list price, facts (each links to the matching filter), editor note,
// the brand, user reviews (품평) and related items.
import { PRODUCTS, TAX } from '../data.js';
import { PROD, BRAND, CAT, SUB, label, eraOf, editorScore, valsOf, optLabel } from '../engine.js';
import { TREND, GUIDES } from '../editorial.js';
import { PHOTOS } from '../media.js';
import { topbar, wishBtn, pImg, photoCredit, bMark, rail, secHead, priceText, footer } from '../comp.js';
import { reviewsHTML, reviewHeadHTML, mountReviews } from '../reviews.js';
import { markSeen } from '../store.js';
import { esc, won } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

const guideLink = (kind, v, text) => `<a href="#/g/${kind}/${v}">${esc(text)}</a>`;
const host = (u) => { try { return new URL(u).hostname.replace(/^www\./, ''); } catch { return ''; } };
/** Is the item's source page on the brand's own site? Then it doubles as "see the real thing". */
const isOfficial = (p, b) => { const h = host(p.src); const w = host(b.web); return Boolean(h && w && (h === w || h.endsWith(`.${w}`) || w.endsWith(`.${h}`) || h.split('.').slice(-2)[0] === w.split('.').slice(-2)[0])); };
const link = (k, v, text) => `<a href="#/shop?${k}=${encodeURIComponent(v)}">${esc(text)}</a>`;

function facts(p, b) {
  const c = CAT.get(p.c);
  const rows = [
    ['카테고리', `${link('c', p.c, c.label)}${SUB.get(p.s) ? `<a href="#/type/${p.s}">${esc(SUB.get(p.s).label)}</a>` : ''}`],
    [p.z ? TAX.detailName.find((d) => d.id === p.c)?.label : '', p.z ? `<a href="#/shop?c=${p.c}&z=${p.z}">${esc(label('detail', p.z))}</a>` : ''],
    ['성별', p.g.map((g) => link('g', g, label('gender', g))).join('')],
    ['레벨', `${link('lv', p.lv, label('level', p.lv))}<span class="meta">${esc(TAX.level.find((x) => x.id === p.lv)?.hint || '')}</span>`],
    ['추천 연령', p.a.map((a) => guideLink('age', a, label('age', a))).join('')],
    ['상황', p.o.map((o) => guideLink('occasion', o, label('occasion', o))).join('')],
    ['무드', p.m.map((m) => guideLink('mood', m, label('mood', m))).join('')],
    ['로고', link('lg', p.lg, label('logo', p.lg))],
    ['시즌', link('se', p.se, label('season', p.se))],
    ['컬러', (p.cl || []).map((x) => link('cl', x, label('color', x))).join('')],
    ['패턴', p.pt && p.pt !== 'solid' ? guideLink('pattern', p.pt, label('pattern', p.pt)) : ''],
    ['소재', `${(p.mt || []).map((x) => guideLink('material', x, label('material', x))).join('')}${p.spec['소재'] ? `<span>${esc(p.spec['소재'])}</span>` : ''}`],
    ...Object.entries(p.spec).filter(([k]) => k !== '소재').map(([k, v]) => [k, esc(v)]),
    ['처음 나온 해', p.y ? `<a href="#/shop?de=${valsOf(p).de[0]}&sort=year">${p.y}년</a>` : ''],
    ['브랜드', `${link('co', b.co, label('country', b.co))}${b.y ? `<span>${b.y}년 설립</span>` : ''}${link('er', eraOf(b), label('era', eraOf(b)))}`],
  ];
  return `<dl class="facts">${rows.filter(([, v]) => v).map(([k, v]) => `<div class="fact"><dt>${esc(k)}</dt><dd>${v}</dd></div>`).join('')}</dl>`;
}

/** Items that share the category and as many uses/moods/ages as possible. */
function similar(p) {
  const score = (q) => (q.s === p.s ? 3 : 0) + q.o.filter((x) => p.o.includes(x)).length * 2
    + q.m.filter((x) => p.m.includes(x)).length * 2 + q.a.filter((x) => p.a.includes(x)).length * 0.5 + (q.lv === p.lv ? 1 : 0) + (PHOTOS[q.id] ? 1.5 : 0);
  return PRODUCTS.filter((q) => q.id !== p.id && q.c === p.c && q.b !== p.b)
    .map((q) => ({ q, s: score(q) })).sort((x, y) => y.s - x.s || y.q.es - x.q.es).slice(0, 10).map((x) => x.q);
}

export default function product(ctx) {
  const p = PROD.get(ctx.params[0]);
  if (!p) return notFound(ctx);
  const b = BRAND.get(p.b);
  const sim = similar(p);
  const same = PRODUCTS.filter((q) => q.b === p.b && q.id !== p.id).sort((x, y) => editorScore(y) - editorScore(x));
  const priceLbl = p.pAt ? `정가 · ${esc(p.pAt)}` : '추정 가격대';
  const tr = valsOf(p).tr.slice(0, 4);
  const hot = TREND.hot.filter((h) => h.pid === p.id);
  const sig = (b.sig || []).find((x) => x.s === p.s);
  const official = p.src && isOfficial(p, b);
  const seeUrl = official ? p.src : b.web;
  const g = GUIDES.types?.[p.s];
  const ed = p.ed;

  const html = `
${topbar({ back: true, title: b.n, titleHtml: bMark(b, 'bar'), right: wishBtn(p, 'icon-btn') })}
<div class="pdp-stage ${PHOTOS[p.id] ? '' : 'nophoto'}">${pImg(p, '', { hero: true })}</div>
${PHOTOS[p.id] ? '' : `<div class="nophoto-note"><p>자유롭게 쓸 수 있는 사진을 아직 찾지 못했어요. 실물은 공식 홈페이지에서 확인해 주세요.</p>${seeUrl ? `<a class="btn sm" href="${esc(seeUrl)}" data-ext>${official ? '공식 상품 페이지' : `${esc(b.k)} 홈페이지`} ${icon('ext')}</a>` : ''}</div>`}
${photoCredit(p)}
<div class="pdp-head">
  <a class="brand" href="#/b/${b.id}" aria-label="${esc(b.n)} 브랜드 보기">${bMark(b, 'pdp')} ${icon('right')}</a>
  <h1>${esc(p.k)}</h1>
  <div class="en">${esc(p.n)}</div>
  ${reviewHeadHTML(p.id)}
</div>
<div class="pdp-price"><span class="v">${esc(priceText(p))}</span><span class="lbl">${priceLbl}</span></div>
<div class="price-note">${icon('info')}<span>${p.pAt ? `${esc(p.pSrc || '')}이에요. 명품 정가는 자주 바뀌니 구매 전 매장에서 확인해 주세요.` : '국내 정가를 확인하지 못해 가격대만 추정해서 적었어요. 실제 정가는 매장이나 공식 홈페이지에서 확인해 주세요.'}</span></div>
${p.gen ? `<div class="price-note">${icon('info')}<span>특정 레퍼런스가 아니라 이 라인의 대표 모습으로 소개하는 상품이에요. 레퍼런스·사이즈·소재에 따라 세부와 가격이 달라요.</span></div>` : ''}
${tr.length || hot.length ? `<div class="chips wrap ptags">${tr.map((x) => `<a class="chip" href="#/trend/${x}">${icon('trend')}${esc(optLabel('tr', x))}</a>`).join('')}</div>` : ''}
${hot.map((h) => `<a class="hotnote" href="${esc(h.src.url)}" data-ext><b>화제의 제품</b><p>${esc(h.why)}</p><span class="src">${esc(h.src.pub)}${h.src.date ? ` · ${esc(String(h.src.date).replace(/-/g, '.'))}` : ''}</span></a>`).join('')}
${facts(p, b)}

<section class="editor" aria-labelledby="ed-t">
  <span class="kicker">에디터 노트</span>
  <h3 id="ed-t">${esc(ed.t)}</h3>
  <div class="kw">${ed.kw.map((k) => `<span>${esc(k)}</span>`).join('')}</div>
  <p>${esc(ed.note)}</p>
  <div class="tip"><b>${p.c === 'beauty' || p.c === 'home' ? '이렇게 써 보세요' : '이렇게 매치해 보세요'}</b>${esc(ed.tip)}</div>
  <div class="by">메종 노트 에디터의 자체 의견이에요. 브랜드의 공식 설명이 아니에요.</div>
</section>
${sig ? `<section class="section" style="padding-top:24px">${secHead(`${b.k}와 ${SUB.get(p.s).label}`)}<p class="rp">${esc(sig.d)}</p></section>` : ''}
${g?.look?.length ? `<section class="section" style="padding-top:24px">${secHead(`${SUB.get(p.s).label} 고를 때 볼 것`, { more: `#/type/${p.s}`, moreLabel: '더 보기' })}<ul class="ticks">${g.look.slice(0, 3).map((x) => `<li>${esc(x)}</li>`).join('')}</ul></section>` : ''}
<a class="maison" style="margin-top:20px;border-top:1px solid var(--line)" href="#/b/${b.id}"><div><div class="t">${bMark(b, 'pdp')}<span class="meta">${esc(b.k)}</span></div><div class="d">${esc(b.line)}</div></div>${icon('right')}</a>

<section class="section" id="reviews" data-reviews>${reviewsHTML(p)}</section>

${p.src ? `<p class="psrc pad">상품 정보 확인: <a href="${esc(p.src)}" data-ext>${esc(host(p.src))}</a> (2026.12)</p>` : ''}
${sim.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead('비슷한 상품', { sub: `${CAT.get(p.c).label} · 상황과 무드가 겹치는 순` })}</div>${rail(sim)}</section>` : ''}
${same.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead(`${b.n}의 다른 상품`, { more: `#/b/${b.id}` })}</div>${rail(same.slice(0, 10))}</section>` : ''}
${footer()}`;

  const mount = (root) => {
    markSeen(p.id);
    const sec = root.querySelector('[data-reviews]');
    const off = mountReviews(sec, p, () => { root.querySelector('[data-rvhead]').outerHTML = reviewHeadHTML(p.id); });
    const onClick = (e) => {
      const g = e.target.closest('[data-goto]');
      if (!g) return;
      const el = root.querySelector(`#${g.dataset.goto}`);
      const top = el.getBoundingClientRect().top + window.scrollY - 52;
      window.scrollTo({ top, behavior: 'smooth' });
    };
    root.addEventListener('click', onClick);
    return () => { off(); root.removeEventListener('click', onClick); };
  };
  return { html, mount, title: `${b.n} ${p.k}` };
}
