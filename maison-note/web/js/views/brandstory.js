// About one brand, for those who want to read: what it is, its level and why, its best known pieces, a first buy.
// Model grades, news and company facts wait in closed rows at the bottom.
import { BRAND, SUB, CAT, STRONG, eraOf, label, itemsOf, gradeOf, sigItem, shopLink, priceSpot } from '../engine.js';
import { TREND } from '../editorial.js';
import { topbar, searchBtn, footer, bMark, secHead, pImg, fold } from '../comp.js';
import { newsRow, hotRow } from './trend.js';
import { ladder, levelLine, spotText, eul } from '../grade.js';
import { brandCats, disclaimer } from './brand.js';
import { deepOf, deepLines } from './deep.js';
import { esc, haptic, keepFocus } from '../ui.js';
import { ageRange } from '../age.js';
import { careFolds } from '../before.js';
import notFound from './notfound.js';

export default function brandStory(ctx) {
  const b = BRAND.get(ctx.params[0]);
  if (!b) return notFound(ctx);
  const items = itemsOf(b.id);
  const news = TREND.news.filter((x) => x.b === b.id).slice(0, 5);
  const hot = TREND.hot.filter((x) => x.b === b.id).slice(0, 5);
  const row = (k, v) => (v ? `<div class="fact"><dt>${k}</dt><dd>${v}</dd></div>` : '');
  // First buy: the best known entry-level item in the fields the brand is known for, not simply its cheapest item.
  const first = items.filter((p) => p.lv === 'entry' && !p.np); const top2 = (STRONG.get(b.id) || []).slice(0, 2).map((x) => x.c);
  const entry = first.find((p) => top2.includes(p.c)) || first[0];
  const deep = deepOf(b.id);
  const lcats = brandCats(b, items).map((c) => c.id).filter((c) => items.filter((p) => p.c === c && gradeOf(p)).length >= 3);
  let lc = lcats[0] || '';
  const ladderPane = () => `${lcats.length > 1 ? `<div class="chips tchips" style="margin:0 calc(-1 * var(--gutter))">${lcats.map((c) => `<button class="chip ${lc === c ? 'on' : ''}" data-lc="${c}" aria-pressed="${lc === c}">${esc(CAT.get(c).label)}</button>`).join('')}</div>` : ''}${ladder(items.filter((p) => p.c === lc))}`;
  const spot = priceSpot(b);
  const what = spot?.c ? CAT.get(spot.c).label : '상품';
  const levelWhy = spot ? `${esc(spotText(b))}. 메종 노트에 실린 모든 브랜드의 ${esc(what)}${eul(what)} 가격순으로 세웠을 때 ${esc(b.k)} ${esc(what)} ${spot.n.toLocaleString('ko-KR')}개가 놓이는 자리예요.` : '';

  const html = `
${topbar({ back: true, title: '브랜드 소개', right: searchBtn() })}
<header class="bhead story">
  <a class="logo" href="#/b/${b.id}" aria-label="${esc(b.k)} 상품 보기">${bMark(b, 'pdp')}</a>
  <h2 class="h1">${esc(b.k)}</h2>
  <p class="ln">${esc(b.note || b.line)}</p>
</header>
<section class="section">${secHead('등급')}${levelLine(b)}${levelWhy ? `<p class="rp">${levelWhy}</p>` : ''}<p class="cnote"><a class="link" href="#/info/grade">기준 보기</a></p></section>
${b.sig?.length ? `<section class="section">${secHead('대표 제품')}<div class="fame">${b.sig.map((x) => { const it = sigItem(b.id, x); return `<a href="${it ? `#/p/${it.id}` : itemsOf(b.id, x.s).length ? shopLink({ br: [b.id], s: [x.s] }) : `#/type/${x.s}`}"><div class="fx"><small>${esc(SUB.get(x.s)?.label ?? '')}</small><b>${esc(x.t)}</b><p>${esc(x.d)}</p></div>${it ? pImg(it, 'th', { sizes: '84px', tile: 'thumb' }) : ''}</a>`; }).join('')}</div></section>` : ''}
${b.first || entry ? `<section class="section">${secHead('첫 구매라면')}${b.first ? `<p class="rp">${esc(b.first)}</p>` : ''}${entry ? `<p class="rp"><a class="link" href="#/p/${entry.id}">${esc(entry.k)}</a></p>` : ''}</section>` : ''}
${hot.length ? `<section class="section">${secHead('지금 화제')}<div class="hots">${hot.map(hotRow).join('')}</div></section>` : ''}
${deep.length ? `<section class="section">${secHead('깊이 알기', { more: '#/deep' })}${deepLines(deep)}</section>` : ''}
<section class="section"><a class="btn primary block" href="#/b/${b.id}">상품 ${items.length.toLocaleString('ko-KR')}개 보기</a></section>
<div class="folds" style="margin-top:56px">
${lcats.length ? fold('모델 급', `<div data-lad>${ladderPane()}</div><p class="gnote">모든 브랜드의 상품과 가격을 견준 메종 노트의 구분이에요. <a class="link" href="#/info/grade">기준 보기</a></p>`) : ''}
${careFolds(b.id)}
${fold('최근 소식', news.length ? `<div class="news">${news.map((n) => newsRow(n, false)).join('')}</div>` : '')}
${fold('브랜드 정보', `<dl class="facts" style="margin:0">
  ${row('나라', `<a href="#/brands?co=${b.co}">${esc(label('country', b.co))}</a>`)}
  ${row('설립', b.y ? `<span>${b.y}년</span>${eraOf(b) ? `<a href="#/brands?er=${eraOf(b)}">${esc(label('era', eraOf(b)))}</a>` : ''}` : '')}
  ${row('창업자', b.fo ? `<span>${esc(b.fo.join(', '))}</span>` : '')}
  ${row('본사', b.hq ? `<span>${esc(b.hq)}</span>` : '')}
  ${row('무드', (b.m || []).map((x) => `<a href="#/g/mood/${x}">${esc(label('mood', x))}</a>`).join(''))}
  ${row('나이대', b.a.length ? `<span>${esc(ageRange(b.a, (a) => label('age', a)))}</span><a href="#/info/age">기준</a>` : '')}
  ${row('소속', b.gr ? `<a href="#/brands?gr=${b.gr}">${esc(label('group', b.gr))}</a>` : '')}
  ${b.cd ? row('디자이너', `<span>${esc(b.cd.n)}</span><span class="meta">${esc(b.cd.at)}</span>`) : ''}
  ${row('홈페이지', b.web ? `<a href="${esc(b.web)}" data-ext>${esc(b.web.replace(/^https:\/\/(www\.)?/, '').replace(/\/$/, ''))}</a>` : '')}
</dl>
${b.facts?.length ? `<ul class="ticks" style="margin-top:14px">${b.facts.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}
${[...(b.src || []), ...(b.cd ? [b.cd.src] : [])].length ? `<p class="psrc">출처: ${[...new Set([...(b.cd ? [b.cd.src] : []), ...(b.src || [])])].slice(0, 4).map((u) => `<a href="${esc(u)}" data-ext>${esc(u.replace(/^https:\/\/(www\.)?/, '').split('/')[0])}</a>`).join(', ')}</p>` : ''}`)}
</div>
${disclaimer(b)}
${footer()}`;

  const mount = (root) => {
    const onClick = (e) => {
      const l = e.target.closest('[data-lc]');
      if (!l) return;
      lc = l.dataset.lc; const box = root.querySelector('[data-lad]'); keepFocus(box, () => { box.innerHTML = ladderPane(); }); haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: `${b.k} 소개` };
}
