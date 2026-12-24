// Product page. On top what people come for: the picture (and the way to the brand's own ones), name, price, colours,
// the note and the main facts. Then what reviewers and buyers say. Where things come from waits in the last closed row.
import { TAX, CHECKED, VOICES, hasPhoto } from '../data.js';
import { PROD, BRAND, BY_ID, CAT, SUB, label, eraOf, itemsOf, valsOf, optLabel, gradeOf, availOf, endWord, yearsOf, offerOf } from '../engine.js';
import { TREND } from '../editorial.js';
import { topbar, wishBtn, searchBtn, photoNote, creditList, allShots, abroad, money, nearly, gallery, mountGallery, rail, secHead, priceText, tillWord, footer, oldPrice, fold, materialName } from '../comp.js';
import { gradePanel, priceShort } from '../grade.js';
import { similar, cheaper } from '../similar.js';
import { itemLinks, isOfficial, unread, noLink, AFF_TEXT } from '../links.js';
import { adBanner, countItem } from '../ads.js';
import { reviewsHTML, mountReviews } from '../reviews.js';
import { markSeen } from '../store.js';
import { compose, talkOf } from './talk.js';
import { priceFolds } from '../pricebox.js';
import { beforeFolds } from '../before.js';
import { openMoves } from '../moves.js';
import { stepsOf } from '../prices.js';
import { deepOf, deepLines } from './deep.js';
import { esc, share, won } from '../ui.js';
import { icon } from '../icons.js';
import { AGED, ageRange } from '../age.js';
import { whereToBuy, sizeRow, spanText } from '../buy.js';
import notFound from './notfound.js';

const guideLink = (kind, v, text) => `<a href="#/g/${kind}/${v}">${esc(text)}</a>`;
const link = (k, v, text) => `<a href="#/shop?${k}=${encodeURIComponent(v)}">${esc(text)}</a>`;

function facts(p, b) {
  const c = CAT.get(p.c);
  const rows = [
    ['영문 이름', esc(p.n)],
    ['카테고리', `${link('c', p.c, c.label)}${SUB.get(p.s) ? `<a href="#/type/${p.s}">${esc(SUB.get(p.s).label)}</a>` : ''}`],
    [p.z ? TAX.detailName.find((d) => d.id === p.c)?.label : '', p.z ? `<a href="#/shop?c=${p.c}&z=${p.z}">${esc(label('detail', p.z))}</a>` : ''],
    ['성별', AGED.has(p.c) ? p.g.map((g) => link('g', g, label('gender', g))).join('') : ''],
    ['추천 연령', p.a.length ? `<span>${esc(ageRange(p.a, (a) => label('age', a)))}</span><a href="#/info/age">기준</a>` : ''],
    ['상황', p.o.map((o) => guideLink('occasion', o, label('occasion', o))).join('')],
    ['무드', p.m.map((m) => guideLink('mood', m, label('mood', m))).join('')],
    ['로고', p.lg ? link('lg', p.lg, label('logo', p.lg)) : ''],
    ['시즌', p.se ? link('se', p.se, label('season', p.se)) : ''],
    ['컬러', (p.cl || []).map((x) => link('cl', x, label('color', x))).join('')],
    ['패턴', p.pt && p.pt !== 'solid' ? guideLink('pattern', p.pt, label('pattern', p.pt)) : ''],
    ['소재', `${(p.mt || []).map((x) => guideLink('material', x, materialName(x))).join('')}${p.spec['소재'] && !(p.mt || []).some((x) => label('material', x) === p.spec['소재']) ? `<span>${esc(p.spec['소재'])}</span>` : ''}`],
    ...Object.entries(p.spec).filter(([k]) => k !== '소재').map(([k, v]) => [k, esc(v)]),
    ['처음 나온 해', p.y ? `<a href="#/shop?de=${valsOf(p).de[0]}&sort=year">${p.y}년</a>` : ''],
    ['브랜드', `${link('co', b.co, label('country', b.co))}${b.y ? `<span>${b.y}년 설립</span>` : ''}${eraOf(b) ? link('er', eraOf(b), label('era', eraOf(b))) : ''}`],
  ];
  return `<dl class="facts">${rows.filter(([, v]) => v).map(([k, v]) => `<div class="fact"><dt>${esc(k)}</dt><dd>${v}</dd></div>`).join('')}</dl>`;
}

/**
 * What everyone looks for first, in two columns: size, material and the like as the brand states them; where the record
 * has none of these, the kind of item, its size class, colour, season and maker's country stand in. Short ones only.
 */
const FIRST = ['레퍼런스', '크기', '사이즈', '용량', '소재', '갑피', '케이스', '굽', '보석', '기준 스톤', '길이', '무게', '무브먼트', '기능', '핏', '향', '방수', '파워 리저브', '다이얼', '잠금', '여밈', '별명'];
function keyFacts(p, b) {
  const rows = [...FIRST.filter((k) => p.spec[k]), ...Object.keys(p.spec).filter((k) => !FIRST.includes(k))].map((k) => [k, p.spec[k]]).filter(([, v]) => v.length <= 60).slice(0, 9);
  const most = rows.length > 6 ? 10 : 8; // a watch with a full table shows it whole
  const has = (k) => rows.some(([x]) => x === k);
  const add = (k, v) => { if (v && !has(k) && rows.length < most) rows.push([k, v]); };
  add('종류', SUB.get(p.s)?.label);
  if (!has('소재') && !has('겉감') && !has('갑피')) add('소재', (p.mt || []).map((x) => materialName(x)).join(', '));
  if (!has('크기') && !has('사이즈') && !has('케이스') && !has('굽') && !has('핏')) add(TAX.detailName.find((d) => d.id === p.c)?.label || '크기', p.z ? label('detail', p.z) : '');
  if (![...rows].some(([k]) => /출시|연도|나온 해/.test(k))) add('처음 나온 해', p.y ? `${p.y}년` : '');
  if (AGED.has(p.c)) add('성별', p.g.map((g) => label('gender', g)).join(', '));
  add('추천 연령', ageRange(p.a, (a) => label('age', a)));
  add('브랜드 국가', b.co ? label('country', b.co) : '');
  add('시즌', p.se ? label('season', p.se) : '');
  return `<dl class="keys">${(rows.length % 2 ? rows.slice(0, -1) : rows).map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl>`;
}

/** Colours: the names the brand gives them where we know them, otherwise the colour family. One with a photo jumps to it. */
function colours(p) {
  const pics = allShots(p).map((c) => c.v || '');
  const shows = (v, f) => label('color', f).split('·').some((w) => v.includes(w));
  const list = VOICES[p.id]?.c?.slice() || p.cn?.slice() || (p.cl || []).map((x) => [label('color', x), x]);
  for (const { id, label: l } of TAX.color) if (!list.some(([, f]) => f === id) && pics.some((v) => shows(v, id))) list.push([l.split('·')[0], id]); // colours our own photos show
  if (!list.length) return '';
  const at = (k, f) => pics.findIndex((v, i) => i && (v.includes(k) || shows(v, f)));
  return `<p class="cols-h">색상${list.length > 1 ? `<b>${list.length}가지</b>` : ''}</p><ul class="cols" aria-label="색상">${list.map(([k, f]) => { const n = at(k, f); const in_ = `<i class="cd c-${f}" style="--c:${BY_ID.color.get(f)?.hex || '#fff'}"></i>${esc(k)}`; return `<li>${n > 0 ? `<button data-gi="${n}">${in_}</button>` : `<span>${in_}</span>`}</li>`; }).join('')}</ul>`;
}

const KIND = { official: '공식', home: '공식', find: '검색', shop: '판매처', read: '자료' };
const linkRow = (x) => `<a href="${esc(x.url)}" data-ext${x.aff ? ' rel="sponsored"' : ''}><span class="lk ${x.kind}">${KIND[x.kind]}</span><span class="lt">${x.aff ? `<em>${esc(AFF_TEXT)}</em>` : ''}<b>${esc(x.t)}</b></span></a>`;
/** All links of the item: where to see, buy or check it. Every row says what kind of page it opens. */
function linkRows(p, b, list) {
  if (!list.length) return '';
  return `<div class="lnk">${list.map(linkRow).join('')}</div>
    <p class="cnote">${noLink(p) ? '정보를 확인한 페이지가 중고 상품을 팔거나 누가 운영하는지 알 수 없는 곳이라 링크를 걸지 않았어요. ' : unread(p) ? '출처로 단 페이지는 자동 접속을 막아서 직접 열어 보지 못했어요. 상품 이름과 다른 공개 자료로 정리했으니, 세부는 링크에서 확인해 주세요. ' : p.src ? `상품 정보는 ${CHECKED}에 위 페이지에서 확인했어요. ` : ''}메종 노트는 상품을 팔지 않아요. 정품 여부와 판매, 배송, 환불은 그 사이트가 맡아요. ${list.some((x) => x.aff) ? '' : '지금 걸린 링크에는 수수료가 없어요. '}<a class="link" href="#/info/links">링크 안내</a></p>`;
}

/** Can it be bought now: a word under the price when a source says so; the whole answer stands in the last closed row. */
const SAY = {
  made: '더는 만들지 않는 모델이라 매장에서 새 제품을 살 수 없어요. 같은 이름의 새 모델이 있다면 사양과 가격이 달라요.',
  sold: '지난 시기에 팔았고 지금은 팔지 않는 제품이라 매장에서 새 제품을 살 수 없어요. 같은 이름의 새 모델이 있다면 사양과 가격이 달라요.',
  out: '확인한 날 브랜드 공식 사이트에서 품절로 나왔어요. 다시 들어올 수도 있으니 매장에 재고를 물어보세요.',
  on: '확인한 날 브랜드 공식 사이트에 정가와 함께 올라 있었어요. 매장 재고는 따로 확인하지 않았어요.',
  size: '사이즈별 재고는 확인한 날 브랜드 공식 온라인몰에 나온 그대로예요. 지금은 다를 수 있어요.',
  unk: '지금도 파는지 공식 사이트에서 확인하지 못했어요. 매장이나 공식 홈페이지에 물어보세요.',
  lim: '한정판은 준비한 수량이 끝나면 다시 나오지 않는 경우가 많아요.',
};
/** The sale price, its list price struck above it, and the day and money it was read in. */
function salePrice(o) {
  const f = (n, w) => (o.cur === 'KRW' ? won(n) : nearly(w));
  return `<div class="pdp-price sale"><s><span class="sr-only">정가</span> ${f(o.was, o.wasWon)}</s><span class="v"><em class="offp">${o.off}%</em> ${f(o.now, o.won)}</span><span class="lbl">${o.cur === 'KRW' ? '' : `해외 세일가 ${money(o.now, o.cur)} · `}${o.at.replace(/-/g, '.')} 확인</span>${o.end ? `<span class="lbl till">${tillWord(o)}</span>` : ''}${o.part ? '<span class="lbl">일부 색상이나 사이즈만 이 가격이에요.</span>' : ''}</div>`;
}
/** The sizes that were left at the sale price. */
const saleSizes = (z) => `<p class="cols-h">사이즈<b>세일가로 ${z.length}개 남음</b></p><ul class="szs">${z.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>`;
function avail(p) {
  const state = availOf(p); const y = yearsOf(p); const end = endWord(p);
  const word = state === 'end' ? `${end}${y ? ` · ${y}` : ''}` : state === 'out' ? '공식 사이트 품절' : state === 'on' ? '공식 사이트에 있음' : '';
  const lines = [state === 'end' ? SAY[end === '단종' ? 'made' : 'sold'] : SAY[state], p.st ? SAY.size : '', p.lim && state !== 'end' ? SAY.lim : ''].filter(Boolean);
  return { state, lines, words: [p.lim ? `한정판${p.lim === '한정판' ? '' : ` ${p.lim}`}` : '', word].filter(Boolean) };
}

product.needs = ({ params }) => [params[0]]; // the facts and all pictures of the item (data.js, loadItems)
export default function product(ctx) {
  const p = PROD.get(ctx.params[0]);
  if (!p) return notFound(ctx);
  const b = BRAND.get(p.b);
  const sim = similar(p);
  const same = itemsOf(p.b).filter((q) => q.id !== p.id && !q.end); // best first
  const av = avail(p); const offer = offerOf(p);
  const found = /검색$/.test(p.pAt || ''); // the maker's price as a web search shows it: the date of that copy is not known
  const priceLbl = p.np === 2 && !p.end ? ['브랜드가 가격을 공개하지 않는 제품이에요', esc(spanText(p))].filter(Boolean).join(' · ') : p.np ? (spanText(p) || p.end ? esc(spanText(p)) : p.gp ? `참고 범위 약 ${priceShort(p.gp * 0.65)}–${priceShort(p.gp * 1.35)} 원` : '') : [p.fp ? `해외 정가 ${abroad(p)}` : '정가', p.pz && esc(p.pz), found && '검색 결과 기준', oldPrice(p) && `${p.pAt.replace(/ (확인|보도|검색)$/, '')} 기준`].filter(Boolean).join(' · ');
  const tr = valsOf(p).tr.slice(0, 3);
  const hot = TREND.hot.filter((h) => h.pid === p.id);
  const official = p.src && isOfficial(p.src, b);
  const seeUrl = offer?.u || (official ? p.src : b.web);
  const links = itemLinks(p, b);
  const less = cheaper(p);
  const cmp = `#/compare?ids=${[p, ...sim.filter((q) => q.s === p.s), ...sim].filter((q, i, a) => a.indexOf(q) === i).slice(0, 3).map((q) => q.id).join(',')}`;
  const gr = gradeOf(p);
  const ed = p.ed; const type = SUB.get(p.s)?.label || CAT.get(p.c).label;
  const told = p.fp || p.np ? stepsOf(p.id)[0] : null; // the press named a Korean list price; the house's own site did not show us one
  const toldNote = told ? [`언론이 보도한 한국 정가는 ${won(told.to)}이에요(${told.at}).`] : [];
  const saleNote = offer ? `${[`세일가는 ${offer.at.replace(/-/g, '.')}에 브랜드 공식 온라인몰에서 확인했어요.`, offer.end ? '종료일은 판매처가 밝힌 날짜예요. 그 전에 품절될 수 있어요.' : '세일은 예고 없이 끝나거나 품절될 수 있어요.', ...(offer.cur === 'KRW' && /ko-kr|\/kr\/|\.kr\b|kr\./.test(offer.u || p.src || '') ? [] : ['한국으로 보내는지, 세금과 배송비가 얼마인지는 판매처에서 확인해 주세요.'])].map((x) => `<span>${x}</span>`).join(' ')} ` : '';
  const priceNote = p.pAt ? [ // one element a sentence, so that each can be translated by itself
    `${esc(p.pSrc || '')}${/[가-힣]$/.test(p.pSrc || '') && (p.pSrc.charCodeAt(p.pSrc.length - 1) - 44032) % 28 === 0 ? '예요' : '이에요'}.`, found ? '검색 결과에 실린 값이라 지금 가격과 다를 수 있어요.' : `${esc(p.pAt)}했어요.`,
    ...(p.fp ? [told ? '한국 공식 사이트에서는 정가를 확인하지 못해 해외에서 확인한 정가를 적었어요.' : /공식/.test(p.pSrc || '') ? '한국 정가를 찾지 못해 브랜드의 해외 공식 사이트 가격을 적었어요.' : '한국 정가를 찾지 못해 해외에서 확인한 정가를 적었어요.', '원화는 그날 환율로 바꾼 값이고 세금과 배송비는 빠져 있어요.', '한국 매장 가격은 달라요.', ...toldNote] : []),
    ...(oldPrice(p) ? ['확인한 지 90일이 넘어 지금은 다를 수 있어요.'] : []), '정가는 자주 바뀌니 사기 전에 매장에서 확인해 주세요.'].map((x) => `<span>${x}</span>`).join(' ')
    : told && !p.end ? ['공식 사이트에서는 정가를 확인하지 못했어요.', ...toldNote, '정가는 자주 바뀌니 사기 전에 매장에서 확인해 주세요.'].map((x) => `<span>${x}</span>`).join(' ') : p.end ? '지금 파는 제품이 아니라 정가를 적지 않았어요. 나왔을 때의 가격을 아는 제품은 상품 정보에 적었어요.'
      : p.gp ? `<span>정가를 확인하지 못했어요.</span> <span>${spanText(p) ? '가격 아래 범위는 이 브랜드가 파는 같은 종류 상품의 확인한 정가예요.' : '참고 범위는 메종 노트가 어림한 값이라 실제와 다를 수 있어요.'}</span>` : '국내외 정가를 모두 찾지 못해 숫자를 적지 않았어요. 매장이나 공식 홈페이지에 문의해 주세요.';
  // The brand's own pictures belong to the brand: shown from its site (OFFICIAL in data.js) or one tap away there.
  const look = links.find((x) => x.kind === 'official') || links.find((x) => x.kind === 'find') || links.find((x) => x.kind === 'home');
  const fromBrand = allShots(p).some((x) => !x.k && !x.free);
  const over = look && !p.end ? `<a class="offpic" href="${esc(look.url)}" data-ext>${fromBrand ? '공식 사이트에서 보기' : '공식 사진 보기'}${icon('ext')}</a>` : '';

  const html = `
${topbar({ back: true, title: b.n, titleHtml: ' ', right: `<button class="icon-btn" data-share aria-label="공유">${icon('share')}</button>${searchBtn()}` })}
<div class="pdp"><div class="pdp-l">
${gallery(p, over)}
<div data-credit>${photoNote(p)}</div>
</div><div class="pdp-r">
<div class="pdp-head">
  <a class="brand" href="#/b/${b.id}">${esc(b.k)}${icon('right')}</a>
  <h1>${esc(p.k)}</h1>
  <p class="en" lang="en" translate="no">${esc(p.n)}</p>
  ${offer ? salePrice(offer) : p.end && !p.pAt ? '' : `<div class="pdp-price"><span class="v">${esc(priceText(p))}</span>${told && p.np ? '' : priceLbl ? `<span class="lbl">${priceLbl}</span>` : ''}${told ? `<span class="lbl told">언론이 보도한 한국 정가 ${won(told.to)} · ${told.at.slice(0, 7)}</span>` : ''}</div>`}
  ${av.words.length ? `<p class="avl ${av.state}">${av.words.map((x) => `<span>${esc(x)}</span>`).join('')}</p>` : ''}
  ${colours(p)}
  ${offer?.z ? saleSizes(offer.z) : sizeRow(p)}
</div>

${keyFacts(p, b)}
${ed.note ? `<section class="editor" aria-label="${p.fx ? '한 줄 정보' : '에디터 노트'}">
  ${ed.t ? `<b>${esc(ed.t)}</b>` : ''}
  <p>${esc(ed.note)}</p>
  ${ed.tip ? `<p class="tip">${esc(ed.tip)}</p>` : ''}
</section>` : ''}
<div class="pbar">${wishBtn(p, 'icon-btn')}<a class="btn ghost" href="${cmp}">비교</a>${seeUrl ? `<a class="btn primary" href="${esc(/^https:\/\/[^/]+$/.test(seeUrl) ? `${seeUrl}/` : seeUrl)}" data-ext>${official ? '공식 사이트' : '공식 홈페이지'}</a>` : ''}</div>
${whereToBuy(p, b)}
${priceFolds(p)}
${beforeFolds(p, type)}
</div></div>

<section class="section" id="reviews" data-reviews>${reviewsHTML(p)}</section>
<section class="section flush" data-talk>${talkOf(p)}</section>

<div class="folds">
${fold('상품 정보', `${facts(p, b)}${p.gen ? '<p class="cnote">이 라인의 대표 모습이에요. 레퍼런스, 사이즈, 소재에 따라 세부와 가격이 달라요.</p>' : ''}`)}
${deepOf(p.b, p.c).length ? fold('깊이 알기', deepLines(deepOf(p.b, p.c))) : ''}
${fold('트렌드', `${hot.map((h) => `<a class="hotnote" href="${esc(h.src.url)}" data-ext><p>${esc(h.why)}</p><span class="src">${esc(h.src.pub)}${h.src.date ? ` · ${esc(String(h.src.date).replace(/-/g, '.'))}` : ''}</span></a>`).join('')}${tr.length ? `<div class="lines sm">${tr.map((x) => `<a href="#/trend/${x}">${esc(optLabel('tr', x))}</a>`).join('')}</div>` : ''}`, hot.length ? '화제의 제품' : '')}
${fold('모델 급', gradePanel(p), gr ? label('grade', gr.id) : '')}
${fold('출처와 안내', `${p.c === 'drink' ? '<h3>술 안내</h3><p class="rp">술은 19세 이상만 살 수 있어요. 지나친 음주는 건강을 해쳐요. 메종 노트는 술을 팔거나 돈을 받고 광고하지 않고, 술을 파는 곳으로 연결하지 않아요.</p>' : ''}<h3>가격</h3><p class="rp">${saleNote}${priceNote}</p><p class="rp"><a class="link" href="#/info/dates">정보마다 확인한 날과 바뀌는 주기</a></p><h3>판매 상태</h3>${av.lines.map((x) => `<p class="rp">${esc(x)}</p>`).join('')}${p.a.length ? '<h3>추천 연령</h3><p class="rp">모든 상품에 같은 규칙으로 정한 메종 노트의 제안이에요. <a class="link" href="#/info/age">기준 보기</a></p>' : ''}<h3>링크와 출처</h3>${linkRows(p, b, links)}<h3>사진</h3>${creditList(p)}${fromBrand ? `<p class="rp">${esc(b.k)} 공식 사이트가 공유용으로 내놓은 이미지를 그 사이트에서 바로 불러와 보여 줘요. 사진의 권리는 ${esc(b.k)}에 있고, 메종 노트는 복사하거나 저장하지 않아요.</p>` : ''}${hasPhoto(p) ? '' : '<p class="rp">쓸 수 있는 사진을 아직 찾지 못했어요. 실물 사진은 공식 사이트에서 볼 수 있어요.</p>'}<p class="cnote">${esc(b.k)}의 공식 앱이 아니고 제휴 관계도 없어요.</p>`)}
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
    root.querySelector('.pbox')?.addEventListener('click', (e) => { if (e.target.closest('[data-moves]')) openMoves(p.b); });
    root.querySelector('[data-talk]').addEventListener('click', (e) => { if (e.target.closest('[data-ask]')) compose({ board: 'pick', p: p.id }); }); // removed with the page
    return () => { off(); offG(); send.removeEventListener('click', onShare); };
  };
  return { html, mount, title: `${b.n} ${p.k}` };
}
