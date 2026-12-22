// One brand: who they are, stats, and their items by category.
import { PRODUCTS, TAX, hasPhoto } from '../data.js';
import { BRAND, SUB, eraOf, label, editorScore, bandOf, itemsOf } from '../engine.js';
import { TREND } from '../editorial.js';
import { topbar, searchBtn, autoGrid, footer, bMark, secHead, pImg } from '../comp.js';
import { newsRow, hotRow } from './trend.js';
import { esc, haptic } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

export default function brand(ctx) {
  const b = BRAND.get(ctx.params[0]);
  if (!b) return notFound(ctx);
  const items = PRODUCTS.filter((p) => p.b === b.id).sort((x, y) => editorScore(y) - editorScore(x));
  const cats = TAX.cat.filter((c) => items.some((p) => p.c === c.id));
  let cat = cats.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : '';
  const bands = [...items].sort((x, y) => x.p - y.p).map((p) => bandOf(p));
  const news = TREND.news.filter((x) => x.b === b.id).slice(0, 5);
  const hot = TREND.hot.filter((x) => x.b === b.id).slice(0, 5);
  const range = !bands.length ? '–' : bands[0].id === bands[bands.length - 1].id ? bands[0].label : `${bands[0].label}부터`;
  const row = (k, v) => (v ? `<div class="fact"><dt>${k}</dt><dd>${v}</dd></div>` : '');
  const entry = items.filter((p) => p.lv === 'entry').sort((x, y) => x.p - y.p)[0];

  const body = () => {
    const list = cat ? items.filter((p) => p.c === cat) : items;
    return `<div class="result-meta"><span><b>${list.length}</b>개 상품</span><a class="link" href="#/shop?br=${b.id}${cat ? `&c=${cat}` : ''}">필터로 더 보기</a></div>${autoGrid(list)}`;
  };
  const tabs = () => `<div class="seg" role="tablist" aria-label="카테고리">${[['', '전체', items.length], ...cats.map((c) => [c.id, c.label, items.filter((p) => p.c === c.id).length])]
    .map(([id, l, n]) => `<button role="tab" data-bc="${id}" class="${cat === id ? 'on' : ''}" aria-selected="${cat === id}">${esc(l)}<span class="n">${n}</span></button>`).join('')}</div>`;

  const html = `
${topbar({ back: true, title: b.n, titleHtml: `<span class="sr-only">${esc(b.n)}</span>`, right: searchBtn() })}
<header class="bhead">
  <div class="kicker">${esc(label('country', b.co))}${b.y ? ` · ${b.y}년 설립` : ''} · ${esc(label('era', eraOf(b)))}</div>
  <h2 class="logo">${bMark(b, 'hero')}</h2><div class="ko">${esc(b.k)}</div>
  <p class="ln">${esc(b.line)}</p>
  <p class="nt">${esc(b.note)}</p>
  <dl class="stats">
    <div><dt>상품</dt><dd>${items.length}</dd></div>
    <div><dt>가격대</dt><dd>${esc(range)}</dd></div>
    <div><dt>입문 추천</dt><dd>${entry ? `<a href="#/p/${entry.id}">${esc(entry.k)}</a>` : '–'}</dd></div>
  </dl>
</header>
${b.sig?.length ? `<section class="section">${secHead('이 브랜드에서 유명한 것')}<div class="fame">${b.sig.map((x) => { const it = itemsOf(b.id, x.s).find(hasPhoto); return `<a href="#/type/${x.s}"><div class="fx"><span class="kicker">${esc(SUB.get(x.s)?.label ?? '')}</span><b>${esc(x.t)}</b><p>${esc(x.d)}</p></div>${it ? pImg(it, 'th', { sizes: '56px' }) : icon('right')}</a>`; }).join('')}</div></section>` : ''}
${b.first ? `<section class="section" style="padding-top:22px"><div class="aside"><b>첫 구매라면</b><p>${esc(b.first)}</p></div></section>` : ''}
${b.tier || b.web || b.cd ? `<section class="section" style="padding-top:26px">${secHead('브랜드 정보')}<dl class="facts" style="margin:0">
  ${row('무드', (b.m || []).map((x) => `<a href="#/g/mood/${x}">${esc(label('mood', x))}</a>`).join(''))}
  ${row('나이대', (b.a || []).map((x) => `<a href="#/g/age/${x}">${esc(label('age', x))}</a>`).join(''))}
  ${row('가격 위치', b.tier ? `<a href="#/brands?ti=${b.tier}">${esc(label('tier', b.tier))}</a>` : '')}
  ${row('소속', b.gr ? `<a href="#/brands?gr=${b.gr}">${esc(label('group', b.gr))}</a>` : '')}
  ${b.cd ? row('디자이너', `<span>${esc(b.cd.n)}</span><span class="meta">${esc(b.cd.at)} · <a href="${esc(b.cd.src)}" data-ext>출처</a></span>`) : ''}
  ${row('홈페이지', b.web ? `<a href="${esc(b.web)}" data-ext>${esc(b.web.replace(/^https:\/\/(www\.)?/, '').replace(/\/$/, ''))}</a>` : '')}
</dl>
${b.facts?.length ? `<ul class="ticks" style="margin-top:14px">${b.facts.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}
${b.src?.length ? `<p class="psrc">브랜드 정보 출처: ${b.src.slice(0, 3).map((u) => `<a href="${esc(u)}" data-ext>${esc(u.replace(/^https:\/\/(www\.)?/, '').split('/')[0])}</a>`).join(', ')}</p>` : ''}</section>` : ''}
${hot.length ? `<section class="section">${secHead('화제의 제품')}<div class="hots">${hot.map(hotRow).join('')}</div></section>` : ''}
${news.length ? `<section class="section">${secHead('최근 소식')}<div class="news">${news.map(newsRow).join('')}</div></section>` : ''}
<div style="height:32px"></div>
<div data-tabs>${tabs()}</div>
<div data-res>${body()}</div>
${footer()}`;

  const mount = (root) => {
    const onClick = (e) => {
      const t = e.target.closest('[data-bc]');
      if (!t) return;
      cat = t.dataset.bc;
      ctx.setQuery(cat ? `c=${cat}` : '');
      root.querySelector('[data-tabs]').innerHTML = tabs();
      root.querySelector('[data-res]').innerHTML = body();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: b.n };
}
