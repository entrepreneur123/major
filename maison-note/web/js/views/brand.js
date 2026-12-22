// One brand: its logo, what it does best in one large word, its best known pieces, and its items by category.
// Grades, news and company facts wait in closed rows at the bottom.
import { PRODUCTS, TAX } from '../data.js';
import { BRAND, SUB, CAT, STRONG, eraOf, label, editorScore, itemsOf, gradeOf, sigItem, shopLink } from '../engine.js';
import { TREND } from '../editorial.js';
import { topbar, searchBtn, grid, footer, bMark, secHead, pImg, fold } from '../comp.js';
import { newsRow, hotRow } from './trend.js';
import { topic, ladder } from '../grade.js';
import { esc, haptic } from '../ui.js';
import notFound from './notfound.js';

export default function brand(ctx) {
  const b = BRAND.get(ctx.params[0]);
  if (!b) return notFound(ctx);
  const items = PRODUCTS.filter((p) => p.b === b.id).sort((x, y) => editorScore(y) - editorScore(x));
  const cats = TAX.cat.filter((c) => items.some((p) => p.c === c.id));
  let cat = cats.some((c) => c.id === ctx.query.get('c')) ? ctx.query.get('c') : '';
  const news = TREND.news.filter((x) => x.b === b.id).slice(0, 5);
  const hot = TREND.hot.filter((x) => x.b === b.id).slice(0, 5);
  const row = (k, v) => (v ? `<div class="fact"><dt>${k}</dt><dd>${v}</dd></div>` : '');
  const strong = STRONG.get(b.id) || [];
  // First buy: the best known entry-level item in the fields the brand is known for, not simply its cheapest item.
  const first = items.filter((p) => p.lv === 'entry' && !p.np); const top2 = strong.slice(0, 2).map((x) => x.c);
  const entry = first.find((p) => top2.includes(p.c)) || first[0];

  // Model grades by category, the brand's strongest field first.
  const order = [...new Set([...strong.map((x) => x.c), ...cats.map((c) => c.id)])];
  const lcats = order.filter((c) => items.filter((p) => p.c === c && gradeOf(p)).length >= 3);
  let lc = lcats[0] || '';
  const ladderPane = () => `${lcats.length > 1 ? `<div class="chips tchips" style="margin:0 calc(-1 * var(--gutter))">${lcats.map((c) => `<button class="chip ${lc === c ? 'on' : ''}" data-lc="${c}" aria-pressed="${lc === c}">${esc(CAT.get(c).label)}</button>`).join('')}</div>` : ''}${ladder(items.filter((p) => p.c === lc))}`;

  const body = () => {
    const list = cat ? items.filter((p) => p.c === cat) : items;
    return `${grid(list)}<div class="pad gend"><a class="btn ghost block" href="#/shop?br=${b.id}${cat ? `&c=${cat}` : ''}">필터로 찾기</a></div>`;
  };
  // Two panes: what the brand is, and its items. A link with ?c=… (a category) opens the items.
  let pane = ctx.query.get('t') === 'items' || cat ? 'items' : 'info';
  const panes = () => `<div class="ptabs" role="tablist" aria-label="${esc(b.k)}">${[['info', '소개', ''], ['items', '상품', items.length]].map(([id, l, n]) => `<button role="tab" data-pane="${id}" class="${pane === id ? 'on' : ''}" aria-selected="${pane === id}">${l}${n ? ` <span class="n">${n}</span>` : ''}</button>`).join('')}</div>`;
  const itemsPane = () => `${cats.length > 1 ? `<div data-tabs>${tabs()}</div>` : ''}<div data-res>${body()}</div>`;
  const tabs = () => `<div class="seg" role="tablist" aria-label="카테고리">${[['', '전체'], ...cats.map((c) => [c.id, c.label])]
    .map(([id, l]) => `<button role="tab" data-bc="${id}" class="${cat === id ? 'on' : ''}" aria-selected="${cat === id}">${esc(l)}</button>`).join('')}</div>`;

  const info = () => `${b.sig?.length ? `<section class="section" style="padding-top:36px"><div class="fame">${b.sig.map((x) => { const it = sigItem(b.id, x); return `<a href="${it ? `#/p/${it.id}` : itemsOf(b.id, x.s).length ? shopLink({ br: [b.id], s: [x.s] }) : `#/type/${x.s}`}"><div class="fx"><small>${esc(SUB.get(x.s)?.label ?? '')}</small><b>${esc(x.t)}</b><p>${esc(x.d)}</p></div>${it ? pImg(it, 'th', { sizes: '84px', tile: 'thumb' }) : ''}</a>`; }).join('')}</div></section>` : ''}
${b.first || entry ? `<section class="section">${secHead('첫 구매라면')}${b.first ? `<p class="rp">${esc(b.first)}</p>` : ''}${entry ? `<p class="rp"><a class="link" href="#/p/${entry.id}">${esc(entry.k)}</a></p>` : ''}</section>` : ''}
${hot.length ? `<section class="section">${secHead('지금 화제')}<div class="hots">${hot.map(hotRow).join('')}</div></section>` : ''}
<section class="section"><button class="btn primary block" data-pane="items">상품 ${items.length}개 보기</button></section>
<div class="folds" style="margin-top:56px">
${lcats.length ? fold('모델 급', `<div data-lad>${ladderPane()}</div><p class="gnote">모든 브랜드의 상품과 가격을 견준 메종 노트의 구분이에요. <a class="link" href="#/info/grade">기준 보기</a></p>`) : ''}
${fold('최근 소식', news.length ? `<div class="news">${news.map((n) => newsRow(n, false)).join('')}</div>` : '')}
${fold('브랜드 정보', `<dl class="facts" style="margin:0">
  ${row('나라', `<a href="#/brands?co=${b.co}">${esc(label('country', b.co))}</a>`)}
  ${row('설립', b.y ? `<span>${b.y}년</span>${eraOf(b) ? `<a href="#/brands?er=${eraOf(b)}">${esc(label('era', eraOf(b)))}</a>` : ''}` : '')}
  ${row('무드', (b.m || []).map((x) => `<a href="#/g/mood/${x}">${esc(label('mood', x))}</a>`).join(''))}
  ${row('나이대', (b.a || []).map((x) => `<a href="#/g/age/${x}">${esc(label('age', x))}</a>`).join(''))}
  ${row('가격 위치', b.tier ? `<a href="#/brands?ti=${b.tier}">${esc(label('tier', b.tier))}</a>` : '')}
  ${row('소속', b.gr ? `<a href="#/brands?gr=${b.gr}">${esc(label('group', b.gr))}</a>` : '')}
  ${b.cd ? row('디자이너', `<span>${esc(b.cd.n)}</span><span class="meta">${esc(b.cd.at)} · <a href="${esc(b.cd.src)}" data-ext>출처</a></span>`) : ''}
  ${row('홈페이지', b.web ? `<a href="${esc(b.web)}" data-ext>${esc(b.web.replace(/^https:\/\/(www\.)?/, '').replace(/\/$/, ''))}</a>` : '')}
</dl>
${b.facts?.length ? `<ul class="ticks" style="margin-top:14px">${b.facts.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : ''}
${b.src?.length ? `<p class="psrc">출처: ${b.src.slice(0, 3).map((u) => `<a href="${esc(u)}" data-ext>${esc(u.replace(/^https:\/\/(www\.)?/, '').split('/')[0])}</a>`).join(', ')}</p>` : ''}`)}
</div>`;
  // "샤넬은 / 가방": the brand's strongest field, set as large as the screen allows.
  const top = strong[0] ? CAT.get(strong[0].c) : null;
  const html = `
${topbar({ back: true, title: b.n, titleHtml: `<h1 class="sr-only">${esc(b.n)}</h1>`, right: searchBtn() })}
<header class="bhead">
  <div class="logo">${bMark(b, 'hero')}</div>
  ${top ? `<h2 class="best"><small>${esc(b.k)}${topic(b.k)}</small> ${esc(top.label)}</h2>` : `<h2 class="best"><small>${esc(b.k)}</small></h2>`}
  <p class="ln">${esc(b.line)}</p>
  <p class="nt">${esc(b.note)}</p>
</header>
<div data-panes>${panes()}</div>
<div data-view>${pane === 'items' ? itemsPane() : info()}</div>
<p class="cnote pad bnote">메종 노트는 ${esc(b.k)}의 공식 앱이 아니고, 제휴나 후원 관계가 없어요. 이름과 로고의 권리는 권리자에게 있고, 브랜드를 구분해 알리려고만 써요.</p>
${footer()}`;

  const mount = (root) => {
    const onClick = (e) => {
      const l = e.target.closest('[data-lc]');
      if (l) { lc = l.dataset.lc; root.querySelector('[data-lad]').innerHTML = ladderPane(); haptic('tick'); return; }
      const v = e.target.closest('[data-pane]');
      if (v) {
        if (v.dataset.pane === pane) return;
        pane = v.dataset.pane; cat = '';
        ctx.setQuery(pane === 'items' ? 't=items' : '');
        root.querySelector('[data-panes]').innerHTML = panes();
        root.querySelector('[data-view]').innerHTML = pane === 'items' ? itemsPane() : info();
        const top = root.querySelector('[data-panes]').getBoundingClientRect().top + window.scrollY - 52;
        if (window.scrollY > top) window.scrollTo(0, top);
        haptic('tick'); return;
      }
      const t = e.target.closest('[data-bc]');
      if (!t) return;
      cat = t.dataset.bc;
      ctx.setQuery(cat ? `c=${cat}` : 't=items');
      root.querySelector('[data-tabs]').innerHTML = tabs();
      root.querySelector('[data-res]').innerHTML = body();
      haptic('tick');
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: b.n };
}
