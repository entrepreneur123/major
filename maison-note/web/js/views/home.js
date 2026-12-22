import { THEMES, TAX, LISTED_CATS, PRODUCTS, BRANDS, INDEX_NOTE } from '../data.js';
import { themeOfWeek, themeProducts, indexBoard, weekLabel, PROD } from '../engine.js';
import { topbar, searchBtn, secHead, indexRow, rail, pImg, heroPicks, footer } from '../comp.js';
import { engage } from '../signals.js';
import { seenIds } from '../store.js';
import { esc } from '../ui.js';
import { icon } from '../icons.js';

export default function home() {
  const now = new Date();
  const wk = weekLabel(now);
  const t = themeOfWeek(now);
  const tItems = themeProducts(t);
  const top = (cat) => PRODUCTS.filter((p) => p.c === cat).sort((a, b) => b.es - a.es)[0];
  const board = indexBoard({ now, limit: 5, engage });
  const entry = PRODUCTS.filter((p) => p.lv === 'entry').sort((a, b) => b.es - a.es).slice(0, 10);
  const seen = seenIds().map((id) => PROD.get(id)).filter(Boolean).slice(0, 10);
  const countries = TAX.country.map((c) => ({ ...c, n: BRANDS.filter((b) => b.co === c.id).length })).filter((c) => c.n);

  const html = `
${topbar({ home: true, right: searchBtn() })}
<a class="hero" href="#/t/${t.id}">
  <div class="hero-img">${heroPicks(tItems).map((p) => pImg(p)).join('')}</div>
  <div class="hero-txt"><div class="kicker">이번 주 테마 · ${esc(wk)}</div><h2 class="h1">${esc(t.ko)}</h2><p>${esc(t.desc)}</p>
    <span class="go">${tItems.length}개 아이템 보기 ${icon('right')}</span></div>
</a>

<section class="section">${secHead('카테고리')}
  <div class="cats">${LISTED_CATS.map((c) => { const p = top(c.id); return `<a class="cat" href="#/shop?c=${c.id}">${p ? pImg(p, '', { sizes: '30vw' }) : ''}<span>${esc(c.label)}</span></a>`; }).join('')}</div>
</section>

<section class="section">${secHead('이번 주 인덱스', { sub: `${wk} · 메종 노트 자체 기준`, more: '#/index' })}
  <div class="ilist">${board.map(indexRow).join('')}</div>
  <div class="note-line">${icon('info')}<span>${esc(INDEX_NOTE)}</span></div>
</section>

<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead('입문 레벨', { sub: TAX.level[0].hint, more: '#/shop?lv=entry' })}</div>
  ${rail(entry)}
</section>

<section class="section">${secHead('테마로 보기')}
  <div class="tlist">${THEMES.map((th) => ({ th, items: themeProducts(th) })).filter((x) => x.items.length).map(({ th, items }) => { return `<a class="trow" href="#/t/${th.id}"><div><div class="k">${esc(th.ko)}${th.id === t.id ? ' <span class="kicker">이번 주</span>' : ''}</div><div class="d">${esc(th.desc)}</div></div>
    <div class="thumbs">${items.slice(0, 2).map((p) => pImg(p, '', { sizes: '56px' })).join('')}</div></a>`; }).join('')}</div>
</section>

<section class="section">${secHead('나라별 브랜드', { more: '#/brands' })}
  <div class="chips wrap">${countries.map((c) => `<a class="chip" href="#/brands?co=${c.id}">${esc(c.label)} <span class="n">${c.n}</span></a>`).join('')}</div>
</section>

${seen.length ? `<section class="section" style="padding-left:0;padding-right:0"><div style="padding:0 var(--gutter)">${secHead('최근 본 아이템')}</div>${rail(seen)}</section>` : ''}
${footer()}`;
  return { html, title: '' };
}
