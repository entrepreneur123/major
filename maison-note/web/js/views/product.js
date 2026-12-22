// Product page. On top only what decides: the picture with one vertical line, brand, name, price, the editor note,
// three facts and where to see it. Then the reviews. Everything secondary waits in closed rows at the bottom.
import { PRODUCTS, TAX, CHECKED } from '../data.js';
import { PROD, BRAND, CAT, SUB, label, eraOf, editorScore, valsOf, optLabel, gradeOf, availOf, endWord, yearsOf } from '../engine.js';
import { TREND, GUIDES } from '../editorial.js';
import { PHOTOS } from '../media.js';
import { topbar, wishBtn, wishLink, photoCredit, creditList, gallery, mountGallery, bMark, rail, secHead, priceText, footer, oldPrice, looksOf, lookRow, WEAR, vert, fold } from '../comp.js';
import { gradePanel } from '../grade.js';
import { similar, cheaper } from '../similar.js';
import { itemLinks, isOfficial, unread, noLink, AFF_TEXT } from '../links.js';
import { adBanner, countItem } from '../ads.js';
import { reviewsHTML, mountReviews } from '../reviews.js';
import { markSeen } from '../store.js';
import { compose } from './talk.js';
import { deepOf, deepLines } from './deep.js';
import { esc, share } from '../ui.js';
import notFound from './notfound.js';

const guideLink = (kind, v, text) => `<a href="#/g/${kind}/${v}">${esc(text)}</a>`;
const link = (k, v, text) => `<a href="#/shop?${k}=${encodeURIComponent(v)}">${esc(text)}</a>`;

function facts(p, b) {
  const c = CAT.get(p.c);
  const rows = [
    ['영문 이름', esc(p.n)],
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

/** The few facts worth reading first: what it is made of, how big it is, which colours, then what is special. */
const FIRST = ['레퍼런스', '별명', '소재', '겉감', '갑피', '케이스', '크기', '사이즈', '용량', '굽', '무브먼트', '핏', '향', '방수', '잠금', '여밈'];
function keyFacts(p) {
  const rows = FIRST.filter((k) => p.spec[k]).map((k) => [k, p.spec[k]]).slice(0, 2);
  if (p.cl?.length) rows.push(['컬러', p.cl.map((x) => label('color', x)).join(', ')]);
  if (p.y) rows.push(['처음 나온 해', `${p.y}년`]);
  return `<dl class="keys">${rows.slice(0, 3).map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl>`;
}

const KIND = { official: '공식', home: '공식', find: '검색', shop: '판매처', read: '자료' };
const linkRow = (x) => `<a href="${esc(x.url)}" data-ext${x.aff ? ' rel="sponsored"' : ''}><span class="lk ${x.kind}">${KIND[x.kind]}</span><span class="lt">${x.aff ? `<em>${esc(AFF_TEXT)}</em>` : ''}<b>${esc(x.t)}</b></span></a>`;
/** All links of the item: where to see, buy or check it. Every row says what kind of page it opens. */
function linkRows(p, b, list) {
  if (!list.length) return '';
  return `<div class="lnk">${list.map(linkRow).join('')}</div>
    <p class="cnote">${noLink(p) ? '정보를 확인한 페이지가 중고 상품을 팔거나 누가 운영하는지 알 수 없는 곳이라 링크를 걸지 않았어요. ' : unread(p) ? '출처로 단 페이지는 자동 접속을 막아서 직접 열어 보지 못했어요. 상품 이름과 다른 공개 자료로 정리했으니, 세부는 링크에서 확인해 주세요. ' : p.src ? `상품 정보는 ${CHECKED}에 위 페이지에서 확인했어요. ` : ''}메종 노트는 상품을 팔지 않아요. 정품 여부와 판매, 배송, 환불은 그 사이트가 맡아요. ${list.some((x) => x.aff) ? '' : '지금 걸린 링크에는 수수료가 없어요. '}<a class="link" href="#/info/links">링크 안내</a></p>`;
}

/** Can it be bought now: one line under the price, and the whole answer in a closed row. Only what a source said, with its date. */
const SAY = {
  made: '더는 만들지 않는 모델이라 매장에서 새 제품을 살 수 없어요. 같은 이름의 새 모델이 있다면 사양과 가격이 달라요.',
  sold: '지난 시기에 팔았고 지금은 팔지 않는 제품이라 매장에서 새 제품을 살 수 없어요. 같은 이름의 새 모델이 있다면 사양과 가격이 달라요.',
  out: '확인한 날 브랜드 공식 사이트에서 품절로 나왔어요. 다시 들어올 수도 있으니 매장에 재고를 물어보세요.',
  on: '확인한 날 브랜드 공식 사이트에 정가와 함께 올라 있었어요. 온라인 재고와 매장 재고는 따로 확인하지 않았어요.',
  unk: '지금도 파는지 공식 사이트에서 확인하지 못했어요. 매장이나 공식 홈페이지에 물어보세요.',
  lim: '한정판은 준비한 수량이 끝나면 다시 나오지 않는 경우가 많아요.',
};
function avail(p) {
  const at = String(p.av?.at || p.pAt || '').replace(/ (확인|보도)$/, '');
  const state = availOf(p); const y = yearsOf(p); const end = endWord(p);
  const word = state === 'end' ? `${end}${y ? ` · ${y}` : ''}` : state === 'out' ? `공식 사이트 품절 · ${at} 확인` : state === 'on' ? `공식 사이트에 있음 · ${at} 확인` : '판매 여부 미확인';
  const lines = [state === 'end' ? SAY[end === '단종' ? 'made' : 'sold'] : SAY[state], p.lim && state !== 'end' ? SAY.lim : ''].filter(Boolean);
  return { state, lines, words: p.lim ? [`한정판${p.lim === '한정판' ? '' : ` ${p.lim}`}`, word] : [word] };
}

export default function product(ctx) {
  const p = PROD.get(ctx.params[0]);
  if (!p) return notFound(ctx);
  const b = BRAND.get(p.b);
  const sim = similar(p);
  const same = PRODUCTS.filter((q) => q.b === p.b && q.id !== p.id && !q.end).sort((x, y) => editorScore(y) - editorScore(x));
  const av = avail(p);
  const priceLbl = p.np ? '' : p.pAt ? `정가, ${esc(p.pAt)}` : '추정 가격대';
  const tr = valsOf(p).tr.slice(0, 3);
  const hot = TREND.hot.filter((h) => h.pid === p.id);
  const sig = (b.sig || []).find((x) => x.s === p.s);
  const official = p.src && isOfficial(p.src, b);
  const seeUrl = official ? p.src : b.web;
  const links = itemLinks(p, b); const shops = links.filter((x) => x.kind === 'shop');
  const less = cheaper(p);
  const cmp = `#/compare?ids=${[p, ...sim.filter((q) => q.s === p.s), ...sim].filter((q, i, a) => a.indexOf(q) === i).slice(0, 3).map((q) => q.id).join(',')}`;
  const g = GUIDES.types?.[p.s]; const gr = gradeOf(p);
  const ed = p.ed; const looks = looksOf(p.s).slice(0, 2); const type = SUB.get(p.s)?.label || CAT.get(p.c).label;
  const priceNote = p.pAt ? `${oldPrice(p) ? '<span>확인한 지 90일이 넘은 가격이라 지금은 다를 수 있어요.</span> ' : ''}${esc(p.pSrc || '')}이에요. 명품 정가는 자주 바뀌니 구매 전 매장에서 확인해 주세요.` : p.end ? '지금 파는 제품이 아니라 정가를 적지 않았어요. 나왔을 때의 가격을 아는 제품은 상품 정보에 적었어요.' : p.np ? '국내외 정가를 모두 찾지 못해 숫자를 적지 않았어요. 매장이나 공식 홈페이지에 문의해 주세요.' : '국내 정가를 확인하지 못해 가격대만 추정해서 적었어요. 실제 정가는 매장이나 공식 홈페이지에서 확인해 주세요.';

  const html = `
${topbar({ back: true, title: b.n, titleHtml: ' ', right: `<button class="tl" data-share>공유</button>${wishLink()}` })}
<div class="pdp"><div class="pdp-l">
${gallery(p, `<p class="vn" style="--n:${[...ed.t].length}">${vert(ed.t)}</p>`)}
<div data-credit>${photoCredit(p)}</div>
</div><div class="pdp-r">
<div class="pdp-head">
  <a class="brand" href="#/b/${b.id}" aria-label="${esc(b.n)} 브랜드 보기">${bMark(b, 'pdp')}</a>
  <h1>${esc(p.k)}</h1>
  ${p.end && !p.pAt ? '' : `<div class="pdp-price"><span class="v">${esc(priceText(p))}</span>${priceLbl ? `<span class="lbl">${priceLbl}</span>` : ''}</div>`}
  <p class="avl ${av.state}">${av.words.map((x) => `<span>${esc(x)}</span>`).join('')}</p>
</div>

<section class="editor" aria-label="에디터 노트">
  <p>${esc(ed.note)}</p>
  ${ed.tip ? `<p class="tip">${esc(ed.tip)}</p>` : ''}
</section>
${keyFacts(p)}
<div class="pbar">${wishBtn(p, 'icon-btn')}<a class="btn ghost" href="${cmp}">비교</a><button class="btn ghost" data-ask>물어보기</button>${seeUrl ? `<a class="btn primary" href="${esc(/^https:\/\/[^/]+$/.test(seeUrl) ? `${seeUrl}/` : seeUrl)}" data-ext>${official ? '공식 사이트' : '공식 홈페이지'}</a>` : ''}</div>
${shops.length ? `<div class="lnk shops">${shops.map(linkRow).join('')}</div>` : ''}
</div></div>

<section class="section" id="reviews" data-reviews>${reviewsHTML(p)}</section>

<div class="folds">
${fold('상품 정보', `${p.gen ? '<p class="cnote" style="margin:0 0 6px">특정 레퍼런스가 아니라 이 라인의 대표 모습으로 소개하는 상품이에요. 레퍼런스, 사이즈, 소재에 따라 세부와 가격이 달라요.</p>' : ''}${facts(p, b)}`)}
${fold('지금 살 수 있나요', av.lines.map((x) => `<p class="rp">${esc(x)}</p>`).join(''), { end: '아니요', out: '품절', on: '공식 사이트', unk: '미확인' }[av.state])}
${fold('가격 안내', `<p class="rp">${priceNote}</p>`, p.end ? '' : p.np ? '미확인' : p.pAt ? p.pAt.replace(/ (확인|보도)$/, '') : '추정')}
${fold('모델 급', gradePanel(p), gr ? `${label('grade', gr.id)}${p.pAt ? '' : ' 추정'}` : '')}
${fold('트렌드', `${hot.map((h) => `<a class="hotnote" href="${esc(h.src.url)}" data-ext><p>${esc(h.why)}</p><span class="src">${esc(h.src.pub)}${h.src.date ? ` · ${esc(String(h.src.date).replace(/-/g, '.'))}` : ''}</span></a>`).join('')}${tr.length ? `<div class="lines sm">${tr.map((x) => `<a href="#/trend/${x}">${esc(optLabel('tr', x))}</a>`).join('')}</div>` : ''}`, hot.length ? '화제의 제품' : '')}
${fold(`${type} 고를 때 볼 것`, `${sig ? `<p class="rp">${esc(sig.d)}</p>` : ''}${g?.look?.length ? `<ul class="ticks">${g.look.slice(0, 3).map((x) => `<li>${esc(x)}</li>`).join('')}</ul><p class="rp"><a class="link" href="#/type/${p.s}">${esc(type)} 더 알아보기</a></p>` : ''}`)}
${looks.length ? fold(`${type} ${WEAR[p.c]?.[1] || '착용 모습'}`, lookRow(looks)) : ''}
${deepOf(p.b, p.c).length ? fold('깊이 알기', deepLines(deepOf(p.b, p.c))) : ''}
${fold('링크와 출처', linkRows(p, b, links))}
${fold('사진 출처', PHOTOS[p.id] ? creditList(p) : `<p class="rp">자유롭게 쓸 수 있는 사진을 아직 찾지 못해, 모델 이름의 첫 글자를 상품의 색으로 그려 넣었어요. 실물 사진은 공식 사이트에서 볼 수 있어요.</p>`)}
</div>

${adBanner('item')}
${less.length > 2 ? `<section class="section flush"><div class="pad">${secHead('더 낮은 가격으로')}</div>${rail(less)}</section>` : ''}
${sim.length ? `<section class="section flush"><div class="pad">${secHead('비슷한 상품')}</div>${rail(sim)}</section>` : ''}
${same.length ? `<section class="section flush"><div class="pad">${secHead(b.k, { more: `#/b/${b.id}` })}</div>${rail(same.slice(0, 10))}</section>` : ''}
${footer()}`;

  const mount = (root) => {
    markSeen(p.id);
    countItem();
    const offG = mountGallery(root, p);
    const sec = root.querySelector('[data-reviews]');
    const off = mountReviews(sec, p);
    const send = root.querySelector('[data-share]');
    const onShare = () => share(`${b.k} ${p.k}`, (links[0] && links[0].url) || b.web || 'https://www.google.com/search?q=' + encodeURIComponent(`${b.n} ${p.n}`));
    send.addEventListener('click', onShare);
    root.querySelector('[data-ask]').addEventListener('click', () => compose({ board: 'pick', p: p.id })); // removed with the page
    return () => { off(); offG(); send.removeEventListener('click', onShare); };
  };
  return { html, mount, title: `${b.n} ${p.k}` };
}
