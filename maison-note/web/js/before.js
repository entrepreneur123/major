// "사기 전에 확인" on an item's page: how big it is, what to look at in the shop, warranty and repair, exchange and refund.
// Closed rows; each appears only when we know something. The facts about a house: market.js (tools/data/info/care.jsonl).
import { GUIDES } from './editorial.js';
import { BRAND } from './engine.js';
import { fold } from './comp.js';
import { market, source } from './prices.js';
import { sizeNote } from './bagsize.js';
import { esc } from './ui.js';

const PARTS = [['warranty', '보증'], ['service', '수선과 관리'], ['return', '교환과 환불'], ['shop', '온라인으로 살 때']];
const KIND = { bag: ['가방', /가방|백/], clothing: ['의류', /옷/], shoes: ['신발', /신발/], acc: ['액세서리', /액세서리/], jewelry: ['주얼리', /주얼리|반지/], watch: ['시계', /시계/], beauty: ['뷰티', /뷰티/], home: ['리빙', /리빙/] };
/**
 * What a house says about one matter: [{ t, n, at, src, of }]. cat: the kind of thing, for houses that differ by it.
 * Without cat, a fact that holds for some kinds only says which (of), and so does its short form (n).
 */
export const careOf = (b, k, cat = '') => (market().care[b] || []).filter((x) => x[0] === k && (!cat || !x[5] || x[5].includes(cat))).map(([, t, n, src, at, cats]) => {
  const some = !cat && cats ? cats.map((c) => KIND[c]) : []; const one = some.length === 1;
  return { t, n: n && one ? `${some[0][0]} ${n}` : n, at, src: source(src), of: one && some[0][1].test(t) ? '' : some.map(([w]) => w).join(', ') };
});
const line = (x) => `<li>${esc(x.t)} ${x.of ? `<span class="org">${x.of}</span> ` : ''}<a class="link org" href="${esc(x.src.url)}" data-ext aria-label="${esc(x.src.pub)} 원문">원문</a></li>`;
const day = (l) => l.map((x) => x.at).sort().pop().replace(/-/g, '.');
const told = (l, own = true) => `<p class="cnote"><span>출처 ${esc([...new Set(l.map((x) => x.src.pub))].join(', '))}</span> · <span>${day(l)}에 확인했어요.</span>${own ? ' <span>매장과 상품에 따라 다를 수 있으니 살 때 다시 물어보세요.</span>' : ''}</p>`;
/** When all of them hold for the same kinds of things, that is said once, below. */
const list = (l) => { const of = l[0].of; const all = of && l.length > 1 && l.every((x) => x.of === of); return `<ul class="ticks">${(all ? l.map((x) => ({ ...x, of: '' })) : l).map(line).join('')}</ul>${all ? `<p class="cnote">${of}에 해당하는 규정이에요.</p>` : ''}`; };
const KEPT = ['warranty', 'service']; const BACK = ['return', 'shop'];
/** Several matters of a house as one block. law: what the law says besides. */
function block(b, keys, cat, law = []) {
  const own = PARTS.filter(([k]) => keys.includes(k)).map(([k, t]) => [k === keys[0] && law.length ? '브랜드 규정' : t, careOf(b, k, cat)]).filter(([, l]) => l.length);
  const parts = law.length ? [...own, [LAW, law]] : own; const flat = parts.flatMap(([, l]) => l);
  return flat.length ? { own: own.length > 0, html: `${parts.map(([t, l]) => `${parts.length > 1 || law.length ? `<h3>${t}</h3>` : ''}${list(l)}`).join('')}${told(flat, own.length > 0)}`, hint: flat.find((x) => x.n)?.n || '' } : null;
}
const row = (title, x, before = '', after = '') => (x ? fold(title, before + x.html + after, x.hint) : '');
const LAW = '국내 온라인몰에서 살 때 적용되는 법';
const UNSEEN = '<p class="rp"><span>이 브랜드의 규정은 아직 확인하지 못했어요.</span> <span>살 때 매장에 물어보세요.</span></p>';
const OTHERS = '<p class="rp"><a class="link" href="#/info/care">다른 브랜드와 비교</a></p>';
/** The same for a house, without an item. */
export const careFolds = (b) => `${row('보증과 수선', block(b, KEPT, ''))}${row('교환과 환불', block(b, BACK, ''), '', OTHERS)}`;

/** '브랜드별 보증과 반품' (#/info/care): one closed row a house, with its warranty and return terms side by side. */
export function careBody() {
  const M = market().care; const law = careOf('law', 'return');
  const houses = Object.keys(M).map((id) => BRAND.get(id)).filter(Boolean).sort((x, y) => x.k.localeCompare(y.k, 'ko'));
  const said = (b, k) => careOf(b.id, k).find((x) => x.n)?.n;
  const one = (b) => fold(b.k, block(b.id, [...KEPT, ...BACK], '').html, [said(b, 'warranty'), said(b, 'return')].filter(Boolean).join(', '));
  return `<p><span>브랜드 공식 홈페이지에 적힌 보증과 수선, 반품 규정이에요.</span> <span>공식 홈페이지에서 직접 확인한 브랜드 ${houses.length}곳만 실었어요.</span></p>
    <div class="folds">${houses.map(one).join('')}</div>
    <h3>${LAW}</h3>${list(law)}${told(law, false)}`;
}

export function beforeFolds(p, type) {
  if (p.end) return '';
  const b = BRAND.get(p.b); const sig = (b.sig || []).find((x) => x.s === p.s); const g = GUIDES.types?.[p.s]; const size = sizeNote(p.id);
  const law = ['car', 'food', 'drink'].includes(p.c) ? [] : careOf('law', 'return');
  const kept = block(p.b, KEPT, p.c); const back = block(p.b, BACK, p.c, law);
  const look = `${sig ? `<p class="rp">${esc(sig.d)}</p>` : ''}${g?.look?.length ? `<ul class="ticks">${g.look.slice(0, 3).map((x) => `<li>${esc(x)}</li>`).join('')}</ul><p class="rp"><a class="link" href="#/type/${p.s}">${esc(type)} 더 알아보기</a></p>` : ''}`;
  const all = `${size ? fold('크기 비교', ...size) : ''}${fold(`${type} 고를 때 볼 것`, look)}${row('보증과 수선', kept)}${row('교환과 환불', back, back?.own ? '' : UNSEEN, OTHERS)}`;
  return all ? `<section class="pbox"><h2>사기 전에 확인</h2><div class="folds">${all}</div></section>` : '';
}
