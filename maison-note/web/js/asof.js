// "정보 기준일": for each kind of information in the app, the day it was last checked and how often it changes in the
// shops. Counted from the data itself, so that this page cannot fall behind it.
import { PRODUCTS } from './data.js';
import { TREND } from './editorial.js';
import { market, source } from './prices.js';
import { busiest } from './moves.js';
import { esc } from './ui.js';

const dots = (s) => String(s || '').replace(/-/g, '.');
const num = (n) => n.toLocaleString('ko-KR');
const last = (l) => dots(l.filter(Boolean).sort().pop());
/** First and last day in short: "2026.12.22–12.23". */
const span = (l) => { const s = [...new Set(l.map(dots))].sort(); const [a, b] = [s[0], s[s.length - 1]]; return a === b ? a : `${a}–${a.slice(0, 4) === b.slice(0, 4) ? b.slice(5) : b}`; };

export function asOfRows() {
  const M = market(); const day = (p) => /^\d{4}\.\d\d/.exec(p.pAt || '')?.[0];
  const priced = PRODUCTS.map(day).filter(Boolean); const recent = last(priced); const top = busiest();
  const care = Object.values(M.care).flat().map((x) => x[4]); const world = Object.values(M.world).map((w) => w[0]);
  return [
    ['상품 정가', `${num(priced.filter((d) => d === recent).length)}개를 ${recent.replace('.', '년 ').replace(/ 0?(\d+)$/, ' $1월')}에 확인`, top ? `한 해에 여러 번 바뀌기도 해요. ${top.y}년에는 ${top.b.k} 변동이 ${top.n}번 보도됐어요.` : '한 해에 여러 번 바뀌기도 해요.', '#/price'],
    ['정가 변동', `${last(M.moves.map((m) => source(m[7]).date))} 보도까지`, '기사가 나오지 않은 변동은 빠져 있을 수 있어요.', '#/price?v=move'],
    ['나라별 정가', `${num(world.length)}개를 ${span(world)}에 확인`, '나라마다 따로 바뀌어요.', '#/price?v=world'],
    ['환율', dots(M.rates.at), '매일 바뀌어요.', '#/price?v=tax'],
    ['지금 세일하는 쇼핑몰', `${span(M.shops.map((x) => x.at))}에 확인`, '행사마다 기간이 달라요. 확인하고 7일이 지나면 숨겨요.', '#/sale'],
    ['브랜드 시즌오프', `${last(M.sales.map((e) => source(e.src).date))} 보도까지`, '보통 여름과 겨울에 한 번씩 시작해요.', '#/sale'],
    ...(care.length ? [['보증, 수선, 교환', `${span(care)}에 확인`, '브랜드가 규정을 고칠 때 바뀌어요.', '#/info/care']] : []),
    ['트렌드', `${dots(TREND.checked)}에 확인`, '시즌마다 바뀌어요.', '#/trend'],
  ];
}
export const asOfBody = () => `
    <p>정보마다 마지막으로 확인한 날과, 실제로 얼마나 자주 바뀌는지예요.</p>
    <div class="hs asof">${asOfRows().map(([k, at, how, to]) => { const s = `<span class="d"><b>${k}</b><i>${esc(how).replace(/\. /g, '.</i><i>')}</i></span><span class="a"><i>${esc(at)}</i></span>`; return to ? `<a href="${to}">${s}</a>` : `<div>${s}</div>`; }).join('')}</div>
    <h3>앱에는 언제 들어가나요</h3>
    <ul><li>확인한 정보는 앱 안에 담겨 있어서 저절로 바뀌지 않아요. 다시 확인한 내용은 새 버전에 담아요.</li>
    <li>상품 정가는 확인한 지 90일이 지나면 지금은 다를 수 있다고 적어요.</li>
    <li>찜한 상품의 정가가 새 버전에서 바뀌면 하트에 점이 찍혀요.</li>
    <li>다음 정가 변동이나 다음 세일 날짜는 예상해서 적지 않아요. 브랜드가 예고했다고 보도된 날짜만 '예고'로 적어요.</li></ul>`;
