// Prices, four ways: what each house asks (from its lowest to its highest price, on one scale), which list prices have
// changed, how the same item is priced abroad, and what it costs with the taxes when it is brought in.
// State in the URL: ?v= move | world | tax, for the first also c, s and all.
import { LISTED_CATS, TAX, PRODUCTS } from '../data.js';
import { priceMap, bandNow, CAT, SUB, BRAND, shopLink } from '../engine.js';
import { topbar, searchBtn, homeNav, footer, empty, money, srcFold, secHead } from '../comp.js';
import { market, changesSince, changeText, worldByBrand, worldOf, LANDS, toWon } from '../prices.js';
import { moveCalendar, timesText, openMoves, moveSources } from '../moves.js';
import { KINDS, kindById, landed } from '../duty.js';
import { taxTable, taxNote } from '../pricebox.js';
import { priceShort } from '../grade.js';
import { esc, haptic, keepFocus, won } from '../ui.js';

const FIRST = 30; // rows before "모두 보기"
const VIEWS = [['', '가격대'], ['move', '정가 변동'], ['world', '나라별'], ['tax', '세금 계산']];
const SINCE = '2025.10'; // the list of changes begins here
const CURS = [['USD', '미국 달러'], ['EUR', '유로'], ['JPY', '일본 엔'], ['GBP', '영국 파운드'], ['CHF', '스위스 프랑'], ['HKD', '홍콩 달러'], ['CNY', '중국 위안'], ['AUD', '호주 달러'], ['CAD', '캐나다 달러']];
const dots = (s) => s.replace(/-/g, '.');
const less = (rel) => { const n = Math.round((rel - 1) * 100); return n === 0 ? '같음' : `${n < 0 ? '−' : '+'}${Math.abs(n)}%`; };

// ---- list prices that changed
const HOUSES = 12; // rows of the calendar before "모두 보기"
const MONTHS = Array.from({ length: 12 }, (_, i) => i + 1);
/** In which months each house changed its prices: the same drawing as the calendar of the sales. */
function months(whole) {
  const l = moveCalendar(); const now = new Date().getMonth() + 1;
  const row = ({ b, marks }) => `<button class="cal mv" data-moves="${b.id}" aria-label="${esc(`${b.k}, ${timesText(b.id) ? `${timesText(b.id)}, ` : ''}${marks.map((x) => x.m).sort((x, y) => x - y).map((m) => `${m}월`).join(', ')}`)}"><span class="k">${esc(b.k)}</span><span class="ln">${marks.map((x) => `<i class="${x.last ? 'last' : ''}" style="left:${(((x.m - 0.5) / 12) * 100).toFixed(1)}%"></i>`).join('')}</span><span class="w">${esc(timesText(b.id))}</span></button>`;
  return `<section class="section">${secHead('브랜드별로 바뀐 달', { sub: '2024년부터 언론이 보도한 한국 정가 변동이에요. 브랜드를 누르면 날짜와 폭이 나와요.' })}
  <div class="calb"><div class="cal-h mv" aria-hidden="true"><span></span><div>${MONTHS.map((m) => `<i class="${m === now ? 'on' : ''}">${m}</i>`).join('')}</div><span></span></div>${(whole ? l : l.slice(0, HOUSES)).map(row).join('')}</div>
  ${!whole && l.length > HOUSES ? `<p class="allp"><button class="btn ghost" data-whole>${l.length}개 모두 보기</button></p>` : ''}
  <p class="cnote"><span class="calk"><i class="last"></i>브랜드마다 가장 최근 해</span><span class="calk"><i></i>그 전</span></p></section>`;
}
function moves(dir, all, whole) {
  const l = changesSince(SINCE).filter((x) => !dir || (dir === 'up' ? x.to > x.from : x.to < x.from));
  const row = (x) => `<a href="${x.id ? `#/p/${x.id}` : `#/b/${x.b}`}"><span class="d"><b>${esc(x.k)}</b><i>${esc(BRAND.get(x.b).k)} · ${esc(x.at)}</i></span><span class="a"><b>${esc(money(x.to, x.cur))}</b><i>${esc(changeText(x, money))}</i></span></a>`;
  return `${months(whole)}<section class="section flush">${`<div class="pad">${secHead('정가가 바뀐 제품')}</div>`}<div class="sortline">${[['', '전체'], ['up', '오른 제품'], ['down', '내린 제품']].map(([id, t]) => `<button data-dir="${id}" class="${dir === id ? 'on' : ''}" aria-pressed="${dir === id}">${t}</button>`).join('')}</div>
  <div class="hs pad">${(all ? l : l.slice(0, FIRST)).map(row).join('')}</div>${!all && l.length > FIRST ? `<p class="allp"><button class="btn ghost" data-all>${l.length}개 모두 보기</button></p>` : ''}
  <p class="cnote pad"><span>2025년 10월부터 언론이 보도한 한국 정가 변동이에요.</span> <span>보도되지 않은 변동은 여기에 없어요.</span></p></section>${srcFold([...l.map((x) => x.src), ...moveSources()])}`;
}

// ---- the same item abroad
function world() {
  const L = worldByBrand(); const ks = LANDS.slice(1);
  const at = [...new Set(L.flatMap((x) => x.items.map((p) => worldOf(p.id).at)))].sort();
  const item = (p) => { const w = worldOf(p.id); return `<a href="#/p/${p.id}"><span class="k">${esc(p.k)}<i>${won(w.rows[0].n)}</i></span>${ks.map(([k]) => { const r = w.rows.find((y) => y.k === k); return `<span>${r ? less(r.rel) : ''}</span>`; }).join('')}</a>`; };
  return `<div class="wt pad"><div class="wt-h"><span>한국 정가와 비교</span>${ks.map(([, n]) => `<span>${n}</span>`).join('')}</div>
  ${L.map(({ b, items, mid }) => `<details><summary><span class="k">${esc(b.k)}</span>${ks.map(([k]) => `<span>${mid[k] ? less(mid[k]) : '·'}</span>`).join('')}</summary><div>${items.map(item).join('')}</div></details>`).join('')}</div>
  <p class="cnote pad"><span>공식 홈페이지에 있는 같은 제품 번호의 정가를 나라끼리 견준 중간값이에요.</span> <span>${at[0]}${at.length > 1 ? `–${at[at.length - 1].slice(5)}` : ''}에 확인했고 환율은 ${dots(market().rates.at)} 유럽중앙은행 기준이에요.</span> <span>프랑스와 일본 값에는 현지 부가세가 들어 있고, 미국 값에는 판매세가 빠져 있어요.</span> <a class="link" href="#/price?v=tax">들여올 때 세금 계산하기</a></p>`;
}

// ---- brought in from abroad
const field = (id, label, inner) => `<div class="tf"><label for="${id}">${label}</label>${inner}</div>`;
const select = (id, list, on) => `<select id="${id}" class="input">${list.map(([v, l]) => `<option value="${v}"${v === on ? ' selected' : ''}>${esc(l)}</option>`).join('')}</select>`;
const digits = (s) => Math.min(Number(String(s).replace(/[^\d.]/g, '')) || 0, 1e12);
function taxForm(t) {
  return `<form class="taxf pad" data-tax autocomplete="off">
    ${field('tx-k', '종류', select('tx-k', KINDS.map((k) => [k.id, k.label]), t.k))}
    ${field('tx-c', '통화', select('tx-c', CURS, t.cur))}
    ${field('tx-n', '상품 가격', `<input id="tx-n" class="input" inputmode="decimal" maxlength="12" value="${t.n || ''}" placeholder="0">`)}
    ${field('tx-s', '배송비', `<input id="tx-s" class="input" inputmode="decimal" maxlength="9" value="${t.s || ''}" placeholder="0">`)}
  </form><div data-out aria-live="polite">${taxOut(t)}</div>
  <p class="cnote pad"><span>일반 세율로 어림한 값이에요.</span> <span>환율은 ${dots(market().rates.at)} 유럽중앙은행 기준이고, 세관이 쓰는 주간 환율과 조금 달라요.</span> <a class="link" href="#/info/tax">계산 방법과 근거</a></p>`;
}
function taxOut(t) {
  const kind = kindById(t.k);
  if (!t.n) return '<p class="rp pad tx0">가격을 적으면 세금을 더한 금액이 나와요.</p>';
  const near = (n) => Math.round(toWon(n, t.cur) / 10) * 10; const price = near(t.n); const ship = near(t.s || 0); const dollars = toWon(t.n, t.cur) / toWon(1, 'USD');
  const r = landed(kind, { price, ship, dollars, fromUS: t.cur === 'USD' });
  const note = taxNote(kind, r);
  return `${taxTable(kind, r, { price, ship }, 'pad')}${note ? `<p class="cnote pad">${note}</p>` : ''}`;
}

export default function price(ctx) {
  const q = (k) => ctx.query.get(k) || '';
  let v = VIEWS.some(([id]) => id === q('v')) ? q('v') : '';
  let cat = LISTED_CATS.some((c) => c.id === q('c')) ? q('c') : LISTED_CATS[0].id;
  let sub = CAT.get(cat).subs.some((s) => s.id === q('s')) ? q('s') : '';
  let all = q('all') === '1'; let whole = q('w') === '1'; let dir = ['up', 'down'].includes(q('d')) ? q('d') : '';
  const tax = { k: kindById(q('k')) ? q('k') : 'bag', cur: CURS.some(([c]) => c === q('cur')) ? q('cur') : 'EUR', n: digits(q('n')), s: digits(q('ship')) };

  const map = () => {
    const rows = sub ? priceMap('s', sub, 2) : priceMap('c', cat);
    if (!rows.length) return empty('비교할 만큼 가격을 모은 브랜드가 아직 없어요.');
    const lo = Math.log10(Math.min(...rows.map((r) => r.lo))); const hi = Math.log10(Math.max(...rows.map((r) => r.hi)));
    const x = (n) => (hi === lo ? 50 : ((Math.log10(n) - lo) / (hi - lo)) * 100);
    const marks = [1e4, 1e5, 1e6, 1e7, 1e8, 1e9].filter((n) => Math.log10(n) >= lo && Math.log10(n) <= hi);
    const shown = all ? rows : rows.slice(0, FIRST);
    const grid = marks.map((n) => `<i style="left:${x(n).toFixed(2)}%"></i>`).join('');
    return `<div class="pmap"><div class="pm-h" aria-hidden="true"><div>${marks.map((n) => `<span style="left:${x(n).toFixed(2)}%">${priceShort(n)}</span>`).join('')}</div></div>
      ${shown.map((r) => `<a class="pm" href="#/b/${r.b.id}?c=${cat}${sub ? `&s=${sub}` : ''}"><span class="k">${esc(r.b.k)}</span><span class="v">${r.lo === r.hi ? priceShort(r.lo) : `${priceShort(r.lo)}–${priceShort(r.hi)}`}</span>
        <span class="ln" aria-hidden="true">${grid}<b style="left:${x(r.lo).toFixed(2)}%;right:${(100 - x(r.hi)).toFixed(2)}%"></b><em style="left:${x(r.mid).toFixed(2)}%"></em></span></a>`).join('')}</div>
      ${shown.length < rows.length ? `<p class="allp"><button class="btn ghost" data-all>${rows.length}개 브랜드 모두 보기</button></p>` : ''}
      <p class="cnote pad">선은 가장 낮은 값부터 가장 높은 값까지, 점은 가운데 값이에요.</p>`;
  };
  const cats = () => `<div class="chips tchips cs" role="group" aria-label="카테고리">${LISTED_CATS.map((c) => `<button class="chip ${cat === c.id ? 'on' : ''}" data-c="${c.id}" aria-pressed="${cat === c.id}">${esc(c.label)}</button>`).join('')}</div>`;
  const kinds = () => {
    const subs = CAT.get(cat).subs.filter((s) => priceMap('s', s.id, 2).length >= 3);
    return subs.length > 1 ? `<div class="sortline subs" role="group" aria-label="종류">${[['', '전체'], ...subs.map((s) => [s.id, s.label])].map(([id, l]) => `<button class="${sub === id ? 'on' : ''}" data-s="${id}" aria-pressed="${sub === id}">${esc(l)}</button>`).join('')}</div>` : '';
  };
  const bands = () => TAX.price.filter((b) => PRODUCTS.some((p) => p.c === cat && (!sub || p.s === sub) && !p.np && bandNow(p).id === b.id)).map((b) => `<a href="${shopLink({ c: [cat], pr: [b.id], ...(sub ? { s: [sub] } : {}) })}">${esc(b.label)}</a>`).join('');
  const PANES = {
    '': () => `${cats()}${kinds()}${map()}<section class="section"><div class="sec-head"><h2 class="h2">예산으로 찾기</h2></div><div class="lines">${bands()}</div></section>`,
    move: () => moves(dir, all, whole), world, tax: () => taxForm(tax),
  };
  const tabs = () => VIEWS.map(([id, l]) => `<button role="tab" data-v="${id}" class="${v === id ? 'on' : ''}" aria-selected="${v === id}">${l}</button>`).join('');
  const query = () => ({
    '': [cat !== LISTED_CATS[0].id || sub ? `c=${cat}` : '', sub && `s=${sub}`, all && 'all=1'], move: ['v=move', dir && `d=${dir}`, all && 'all=1', whole && 'w=1'], world: ['v=world'],
    tax: ['v=tax', `k=${tax.k}`, `cur=${tax.cur}`, tax.n && `n=${tax.n}`, tax.s && `ship=${tax.s}`],
  })[v].filter(Boolean).join('&');

  const html = `${topbar({ home: true, right: searchBtn() })}${homeNav('price')}
<h2 class="sr-only">가격</h2>
<div class="seg" role="tablist" aria-label="가격" data-seg>${tabs()}</div>
<div data-res>${PANES[v]()}</div><p class="cnote pad"><a class="link" href="#/info/dates">정보마다 확인한 날과 바뀌는 주기</a></p>${footer()}`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const upd = () => {
      ctx.setQuery(query());
      const at = ['.cs', '.subs'].map((s) => res.querySelector(s)?.scrollLeft || 0); // the rows stay where the finger left them
      keepFocus(res, () => { res.innerHTML = PANES[v](); });
      ['.cs', '.subs'].forEach((s, i) => { const el = res.querySelector(s); if (el) el.scrollLeft = at[i]; });
      haptic('tick');
    };
    const onClick = (e) => {
      const t = e.target.closest('button'); if (!t) return;
      const d = t.dataset;
      if (d.v !== undefined) { v = d.v; all = false; root.querySelector('[data-seg]').innerHTML = tabs(); root.querySelector('[data-seg] .on').focus({ preventScroll: true }); upd(); window.scrollTo(0, 0); }
      else if (d.c) { cat = d.c; sub = ''; all = false; upd(); const row = res.querySelector('.subs'); if (row) row.scrollLeft = 0; }
      else if (d.s !== undefined) { sub = d.s; all = false; upd(); }
      else if (d.dir !== undefined) { dir = d.dir; all = false; upd(); }
      else if (d.all !== undefined) { all = true; upd(); }
      else if (d.whole !== undefined) { whole = true; upd(); }
      else if (d.moves) openMoves(d.moves);
    };
    // Only the result is drawn again while one types.
    const onInput = (e) => {
      const f = e.target.closest('[data-tax]'); if (!f) return;
      const at = (id) => f.querySelector(id).value; Object.assign(tax, { k: at('#tx-k'), cur: at('#tx-c'), n: digits(at('#tx-n')), s: digits(at('#tx-s')) });
      ctx.setQuery(query()); res.querySelector('[data-out]').innerHTML = taxOut(tax);
    };
    const onSubmit = (e) => { e.preventDefault(); document.activeElement?.blur(); };
    root.addEventListener('click', onClick); root.addEventListener('input', onInput); root.addEventListener('submit', onSubmit);
    return () => { root.removeEventListener('click', onClick); root.removeEventListener('input', onInput); root.removeEventListener('submit', onSubmit); };
  };
  return { html, mount, title: v ? VIEWS.find(([id]) => id === v)[1] : `${SUB.get(sub)?.label || CAT.get(cat).label} 가격대` };
}
