// Sales: which shops have one now, which season sales start soon, the months in which each house started one before, and
// the department stores' regular sales. Only what a page or a report said, each with its day; old sightings disappear.
import { BRAND } from '../engine.js';
import { topbar, searchBtn, homeNav, secHead, footer, srcFold } from '../comp.js';
import { market, source } from '../prices.js';
import { calendar, soon, openShops, storeSales, yearAt, monthDay, openSales, saleSources } from '../sales.js';
import { esc } from '../ui.js';

const FIRST = 12; // houses before "모두 보기"
const MONTHS = Array.from({ length: 12 }, (_, i) => i + 1);
const mid = (m) => ((m - 0.5) / 12) * 100;
const names = (ids) => ids.map((b) => BRAND.get(b).k).join(', ');
const axis = () => `<div class="cal-h" aria-hidden="true"><span></span><div>${MONTHS.map((m) => `<i class="${m === new Date().getMonth() + 1 ? 'on' : ''}">${m}</i>`).join('')}</div></div>`;

function shopsNow() {
  const l = openShops();
  if (!l.length) return '<p class="rp">최근 7일 안에 확인한 세일이 없어요. 오래된 정보는 자동으로 숨겨요.</p>';
  return `<div class="shl">${l.map((x) => `<a href="${esc(x.url)}" data-ext><b>${esc(x.t)}</b><small>${esc(x.d)}</small><span>${esc(x.off || '세일 코너')}</span></a>`).join('')}</div>
  <p class="cnote"><span>${esc(l.map((x) => x.at).sort()[0].replace(/-/g, '.'))}에 각 쇼핑몰의 세일 화면에서 확인했어요.</span> <span>7일이 지나면 여기에서 자동으로 사라져요.</span> <span>한국으로 보내는지는 쇼핑몰마다 달라요.</span> <span>수수료를 받는 링크는 없어요.</span> <a class="link" href="#/price?v=tax">들여올 때 세금 계산하기</a></p>`;
}
const soonRow = (e) => {
  const ids = Object.keys(e.b); const off = e.off || (ids.length === 1 && e.b[ids[0]]) || '';
  const inner = `<span class="d">${Number(e.at.slice(5, 7))}.${Number(e.at.slice(8, 10))}</span><span class="x"><b>${esc(names(ids))}</b><i>${esc(e.where)}</i></span><span class="o">${esc(off)}</span>`;
  return ids.length > 1 ? `<a class="evt" href="${esc(source(e.src).url)}" data-ext>${inner}</a>` : `<button class="evt" data-sale="${ids[0]}">${inner}</button>`; // several houses: straight to the report
};
const calRow = ({ b, marks }) => `<button class="cal" data-sale="${b.id}" aria-label="${esc(`${b.k}, ${marks.map((x) => x.m).sort((x, y) => x - y).map((m) => `${m}월`).join(', ')}`)}"><span class="k">${esc(b.k)}</span><span class="ln">${marks.map((x) => `<i class="${x.last ? 'last' : ''}" style="left:${mid(x.m).toFixed(1)}%"></i>`).join('')}</span></button>`;
const storeRow = (x) => `<div class="cal st"><span class="k">${esc(x.t)}</span><span class="ln"><b style="left:${yearAt(x.from).toFixed(1)}%;width:${(yearAt(x.to) - yearAt(x.from)).toFixed(1)}%"></b></span><span class="w">${x.runs.map((r) => `<span>${x.runs.length > 1 ? `${r.names.map((n) => `<i>${esc(n)}</i>`).join('·')} ` : ''}<b>${monthDay(r.from)}–${monthDay(r.to)}</b></span>`).join('')}</span></div>`;

export default function sale() {
  const list = calendar(); const next = soon(); const mall = storeSales(); const { none, some } = market().rest;
  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('sale')}<h2 class="sr-only">세일</h2>
<section class="section s0">${secHead('지금 세일하는 쇼핑몰')}${shopsNow()}</section>
${next.length ? `<section class="section">${secHead('이번 시즌오프', { sub: '2주 안에 시작했거나 45일 안에 시작하는 세일이에요.' })}<div class="evts">${next.map(soonRow).join('')}</div></section>` : ''}
<section class="section">${secHead('브랜드별 시즌오프', { sub: '봄·여름 상품은 5–6월, 가을·겨울 상품은 11–1월에 시작한 경우가 많았어요.' })}
  <div class="calb" data-cal>${axis()}${list.slice(0, FIRST).map(calRow).join('')}</div>
  ${list.length > FIRST ? `<p class="allp"><button class="btn ghost" data-all>${list.length}개 모두 보기</button></p>` : ''}
  <p class="cnote"><span class="calk"><i class="last"></i>브랜드마다 가장 최근 해</span><span class="calk"><i></i>그 전</span></p>
</section>
<section class="section">${secHead('달력에 없는 브랜드')}<p class="rp">${esc(names(none.b))}</p><p class="cnote">${esc(none.say)}</p><p class="rp gap">${esc(names(some.b))}</p><p class="cnote">${esc(some.say)}</p></section>
<section class="section">${secHead('백화점 정기 세일', { sub: `롯데, 신세계, 현대백화점의 ${mall[0].from.slice(0, 4)}년 일정이에요.` })}<div class="calb wide">${mall.map(storeRow).join('')}</div>
  <p class="cnote">점포와 브랜드마다 날짜와 참여 여부가 달라요.</p></section>
${srcFold(saleSources())}${footer()}`;
  const mount = (root) => {
    const onClick = (e) => {
      const s = e.target.closest('[data-sale]'); if (s) { openSales(s.dataset.sale); return; }
      const a = e.target.closest('[data-all]');
      if (a) { const first = root.querySelectorAll('[data-cal] .cal').length; root.querySelector('[data-cal]').insertAdjacentHTML('beforeend', list.slice(FIRST).map(calRow).join('')); a.parentElement.remove(); root.querySelectorAll('[data-cal] .cal')[first]?.focus({ preventScroll: true }); }
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '세일' };
}
