// Product page: image, name, list price, facts (each links to the matching filter), editor note,
// the brand, user reviews (품평) and related items.
import { PRODUCTS, TAX } from '../data.js';
import { PROD, BRAND, CAT, SUB, label, eraOf, editorScore, valsOf, optLabel } from '../engine.js';
import { TREND, GUIDES } from '../editorial.js';
import { PHOTOS } from '../media.js';
import { topbar, wishBtn, pImg, photoCredit, gallery, mountGallery, bMark, rail, secHead, priceText, footer, oldPrice, looksOf, lookRow } from '../comp.js';
import { gradePanel } from '../grade.js';
import { similar, cheaper } from '../similar.js';
import { itemLinks, isOfficial, unread, AFF_TEXT } from '../links.js';
import { adBanner, countItem } from '../ads.js';
import { reviewsHTML, reviewHeadHTML, mountReviews } from '../reviews.js';
import { markSeen } from '../store.js';
import { esc } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

const guideLink = (kind, v, text) => `<a href="#/g/${kind}/${v}">${esc(text)}</a>`;
const link = (k, v, text) => `<a href="#/shop?${k}=${encodeURIComponent(v)}">${esc(text)}</a>`;

function facts(p, b) {
  const c = CAT.get(p.c);
  const rows = [
    ['카테고리', `${link('c', p.c, c.label)}${SUB.get(p.s) ? `<a href="#/type/${p.s}">${esc(SUB.get(p.s).label)}</a>` : ''}`],
    [p.z ? TAX.detailName.find((d) => d.id === p.c)?.label : '', p.z ? `<a href="#/shop?c=${p.c}&z=${p.z}">${esc(label('detail', p.z))}</a>` : ''],
    ['성별', p.g.map((g) => link('g', g, label('gender', g))).join('')],
    ['추천 연령', p.a.map((a) => guideLink('age', a, label('age', a))).join('')],
    ['상황', p.o.map((o) => guideLink('occasion', o, label('occasion', o))).join('')],
    ['무드', p.m.map((m) => guideLink('mood', m, label('mood', m))).join('')],
    ['로고', link('lg', p.lg, label('logo', p.lg))],
    ['시즌', link('se', p.se, label('season', p.se))],
    ['컬러', (p.cl || []).map((x) => link('cl', x, label('color', x))).join('')],
    ['패턴', p.pt && p.pt !== 'solid' ? guideLink('pattern', p.pt, label('pattern', p.pt)) : ''],
    ['소재', `${(p.mt || []).map((x) => guideLink('material', x, label('material', x))).join('')}${p.spec['소재'] && !(p.mt || []).some((x) => label('material', x) === p.spec['소재']) ? `<span>${esc(p.spec['소재'])}</span>` : ''}`],
    ...Object.entries(p.spec).filter(([k]) => k !== '소재').map(([k, v]) => [k, esc(v)]),
    ['처음 나온 해', p.y ? `<a href="#/shop?de=${valsOf(p).de[0]}&sort=year">${p.y}년</a>` : ''],
    ['브랜드', `${link('co', b.co, label('country', b.co))}${b.y ? `<span>${b.y}년 설립</span>` : ''}${eraOf(b) ? link('er', eraOf(b), label('era', eraOf(b))) : ''}`],
  ];
  return `<dl class="facts">${rows.filter(([, v]) => v).map(([k, v]) => `<div class="fact"><dt>${esc(k)}</dt><dd>${v}</dd></div>`).join('')}</dl>`;
}

const KIND = { official: '공식', home: '공식', find: '검색', shop: '판매처', read: '자료' };
/** Where to see, buy or check the item. Every row says what kind of page it opens. */
function linkRows(p, b) {
  const list = itemLinks(p, b);
  if (!list.length) return '';
  return `<section class="section" id="links">${secHead('링크와 출처', { sub: '누르면 브라우저에서 그 사이트가 열려요' })}
    <div class="lnk">${list.map((x) => `<a href="${esc(x.url)}" data-ext${x.aff ? ' rel="sponsored"' : ''}><span class="lk ${x.kind}">${KIND[x.kind]}</span><span class="lt">${x.aff ? `<em>${esc(AFF_TEXT)}</em>` : ''}<b>${esc(x.t)}</b><small>${esc(x.d)}</small></span>${icon('ext')}</a>`).join('')}</div>
    <p class="cnote">${unread(p) ? '출처로 단 페이지는 자동 접속을 막아서 직접 열어 보지 못했어요. 상품 이름과 다른 공개 자료로 정리했으니, 세부는 링크에서 확인해 주세요. ' : p.src ? '상품 정보는 2026년 12월에 위 페이지에서 확인했어요. ' : ''}메종 노트는 상품을 팔지 않아요. 정품 여부와 판매, 배송, 환불은 그 사이트가 맡아요. ${list.some((x) => x.aff) ? '' : '지금 걸린 링크에는 수수료가 없어요. '}<a class="link" href="#/info/links">링크 안내</a></p></section>`;
}

export default function product(ctx) {
  const p = PROD.get(ctx.params[0]);
  if (!p) return notFound(ctx);
  const b = BRAND.get(p.b);
  const sim = similar(p);
  const same = PRODUCTS.filter((q) => q.b === p.b && q.id !== p.id).sort((x, y) => editorScore(y) - editorScore(x));
  const priceLbl = p.np ? '정가 정보를 찾지 못했어요' : p.pAt ? `정가 · ${esc(p.pAt)}` : '추정 가격대';
  const tr = valsOf(p).tr.slice(0, 4);
  const hot = TREND.hot.filter((h) => h.pid === p.id);
  const sig = (b.sig || []).find((x) => x.s === p.s);
  const official = p.src && isOfficial(p.src, b);
  const seeUrl = official ? p.src : b.web;
  const less = cheaper(p);
  const cmp = `#/compare?ids=${[p, ...sim.filter((q) => q.s === p.s), ...sim].filter((q, i, a) => a.indexOf(q) === i).slice(0, 3).map((q) => q.id).join(',')}`;
  const g = GUIDES.types?.[p.s];
  const ed = p.ed; const looks = looksOf(p.s).slice(0, 2);

  const html = `
${topbar({ back: true, title: b.n, titleHtml: bMark(b, 'bar'), right: wishBtn(p, 'icon-btn') })}
${PHOTOS[p.id] ? `${gallery(p)}<div data-credit>${photoCredit(p)}</div>` : `<div class="pdp-stage nophoto">${pImg(p, '', { hero: true })}</div><p class="nophoto-note">자유롭게 쓸 수 있는 사진을 아직 찾지 못했어요. 실물 사진은 공식 사이트에서 볼 수 있어요.</p>`}
<div class="pdp-head">
  <a class="brand" href="#/b/${b.id}" aria-label="${esc(b.n)} 브랜드 보기">${bMark(b, 'pdp')} ${icon('right')}</a>
  <h1>${esc(p.k)}</h1>
  <div class="en">${esc(p.n)}</div>
  ${reviewHeadHTML(p.id)}
</div>
<div class="pdp-price"><span class="v">${esc(priceText(p))}</span><span class="lbl">${priceLbl}</span></div>
<div class="price-note">${icon('info')}<span>${p.pAt ? `${esc(p.pSrc || '')}이에요. ${oldPrice(p) ? '확인한 지 90일이 넘은 가격이라 지금은 다를 수 있어요. ' : ''}명품 정가는 자주 바뀌니 구매 전 매장에서 확인해 주세요.` : p.np ? '국내외 정가를 모두 찾지 못해 숫자를 적지 않았어요. 매장이나 공식 홈페이지에 문의해 주세요.' : '국내 정가를 확인하지 못해 가격대만 추정해서 적었어요. 실제 정가는 매장이나 공식 홈페이지에서 확인해 주세요.'}</span></div>
<div class="pacts">${seeUrl ? `<a class="btn primary" href="${esc(/^https:\/\/[^/]+$/.test(seeUrl) ? `${seeUrl}/` : seeUrl)}" data-ext>${official ? '공식 사이트에서 보기' : '공식 홈페이지'} ${icon('ext')}</a>` : ''}<a class="btn ghost" href="${cmp}">비슷한 상품과 비교</a></div>
${p.gen ? `<div class="price-note">${icon('info')}<span>특정 레퍼런스가 아니라 이 라인의 대표 모습으로 소개하는 상품이에요. 레퍼런스·사이즈·소재에 따라 세부와 가격이 달라요.</span></div>` : ''}
${tr.length || hot.length ? `<div class="chips wrap ptags">${tr.map((x) => `<a class="chip" href="#/trend/${x}">${icon('trend')}${esc(optLabel('tr', x))}</a>`).join('')}</div>` : ''}
${hot.map((h) => `<a class="hotnote" href="${esc(h.src.url)}" data-ext><b>화제의 제품</b><p>${esc(h.why)}</p><span class="src">${esc(h.src.pub)}${h.src.date ? ` · ${esc(String(h.src.date).replace(/-/g, '.'))}` : ''}</span></a>`).join('')}
${gradePanel(p)}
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
${looks.length ? `<section class="section">${secHead('이런 종류를 입은 모습', { more: `#/type/${p.s}`, moreLabel: SUB.get(p.s).label })}${lookRow(looks)}</section>` : ''}
<a class="maison" style="margin-top:20px;border-top:1px solid var(--line)" href="#/b/${b.id}"><div><div class="t">${bMark(b, 'pdp')}<span class="meta">${esc(b.k)}</span></div><div class="d">${esc(b.line)}</div></div>${icon('right')}</a>

${linkRows(p, b)}

<section class="section" id="reviews" data-reviews>${reviewsHTML(p)}</section>

${adBanner('item')}
${less.length > 2 ? `<section class="section flush"><div class="pad">${secHead('비슷한 분위기, 더 낮은 가격', { sub: `${SUB.get(p.s).label} 중 가격이 60% 이하인 상품이에요` })}</div>${rail(less)}</section>` : ''}
${sim.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead('비슷한 상품', { sub: `${CAT.get(p.c).label} · 상황과 무드가 겹치는 순` })}</div>${rail(sim)}</section>` : ''}
${same.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead(`${b.k}의 다른 상품`, { more: `#/b/${b.id}` })}</div>${rail(same.slice(0, 10))}</section>` : ''}
${footer()}`;

  const mount = (root) => {
    markSeen(p.id);
    countItem();
    const offG = mountGallery(root, p);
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
    return () => { off(); offG(); root.removeEventListener('click', onClick); };
  };
  return { html, mount, title: `${b.n} ${p.k}` };
}
