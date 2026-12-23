// Model grade and brand level UI (rules: engine.js gradeOf and levelOf).
import { TAX } from './data.js';
import { gradeOf, label, SUB, CAT, itemsOf, BRAND, levelOf, priceSpot } from './engine.js';
import { priceHTML } from './comp.js';
import { esc } from './ui.js';

/** Korean "with/as" particle: 코트로, 샌들로, 크로스백으로. */
export const ro = (s) => { const c = s.charCodeAt(s.length - 1); const f = c >= 0xac00 && c <= 0xd7a3 ? (c - 0xac00) % 28 : 0; return f && f !== 8 ? '으로' : '로'; };
/** 을 after a final consonant, 를 after a vowel. */
export const eul = (s) => { const c = s.charCodeAt(s.length - 1); return c >= 0xac00 && c <= 0xd7a3 && (c - 0xac00) % 28 ? '을' : '를'; };

/** The four brand levels in one line with the brand's own marked; opens the brands of that level. */
export function levelLine(b) {
  const id = levelOf(b);
  return `<a class="lvl" href="#/brands?ti=${id}" aria-label="브랜드 등급 ${esc(label('tier', id))}, 같은 등급 브랜드 보기">${TAX.tier.map((t) => `<span class="${t.id === id ? 'on' : ''}">${esc(t.label)}</span>`).join('')}</a>`;
}
/** 3400000 -> '340만', 210000000 -> '2.1억' */
export const priceShort = (n) => (n >= 1e8 ? `${(n / 1e8).toFixed(n % 1e8 ? 1 : 0)}억` : `${Math.max(1, Math.round(n / (n >= 1e6 ? 1e5 : 1e4)) * (n >= 1e6 ? 10 : 1)).toLocaleString('ko-KR')}만`);
/** What the brand costs in the field it is known for: "가방 약 640만–1,880만 원" (lowest to highest price we list). */
export function rangeText(b) {
  const x = priceSpot(b);
  if (!x) return '';
  const v = itemsOf(b.id).filter((p) => !p.np && (!x.c || p.c === x.c)).map((p) => p.p); const [a, z] = [Math.min(...v), Math.max(...v)].map(priceShort);
  return `${x.c ? `${CAT.get(x.c).label} ` : ''}약 ${a === z ? a : `${a}–${z}`} 원`;
}
/** Where the brand's prices sit, in a few words: "가방 가격대 상위 3%". Empty when we list too few prices. */
export function spotText(b) {
  const x = priceSpot(b);
  if (!x) return '';
  return `${x.c ? `${CAT.get(x.c).label} ` : ''}가격대 ${x.at >= 0.5 ? `상위 ${Math.max(1, Math.round((1 - x.at) * 100))}%` : x.at >= 0.3 ? '중간' : '낮은 편'}`;
}

export const gradePill = (g) => (g ? `<span class="gp ${g.id}">${esc(label('grade', g.id))}</span>` : '');

/** Product page: where this model sits among all brands' items of its type, and inside its own brand. */
export function gradePanel(p) {
  const g = gradeOf(p);
  if (!g) return '';
  const own = itemsOf(p.b).filter((q) => q.c === p.c && !q.np);
  const place = own.filter((q) => q.p > p.p).length + 1;
  const b = BRAND.get(p.b);
  const segs = TAX.grade.slice().reverse();
  return `<div class="gpanel"><div class="gline"><b>${esc(label('grade', g.id))}</b><span>모든 브랜드의 ${esc(CAT.get(p.c).label)} ${g.n.toLocaleString('ko-KR')}개 중 ${g.rank.toLocaleString('ko-KR')}번째로 높은 가격</span></div>
    <div class="gscale" role="img" aria-label="${esc(label('grade', g.id))}, 같은 카테고리에서 가격이 아래에서 ${Math.round(g.at * 100)}% 지점"><i style="left:${(g.at * 100).toFixed(1)}%"></i>${segs.map((s) => `<span class="${s.id} ${s.id === g.id ? 'on' : ''}">${esc(s.label)}</span>`).join('')}</div>
    <dl class="gx">${g.tn >= 5 ? `<div><dt>${esc(SUB.get(p.s).label)} 안에서</dt><dd><a href="#/shop?c=${p.c}&s=${p.s}&sort=priceDesc">${g.tn.toLocaleString('ko-KR')}개 중 ${g.trank.toLocaleString('ko-KR')}번째</a></dd></div>` : ''}${own.length > 1 ? `<div><dt>${esc(b.k)} 안에서</dt><dd><a href="#/b/${b.id}?c=${p.c}">${esc(CAT.get(p.c).label)} ${own.length.toLocaleString('ko-KR')}개 중 ${place.toLocaleString('ko-KR')}번째</a></dd></div>` : ''}
    ${p.lv ? `<div><dt>브랜드 안 위치</dt><dd><a href="#/shop?br=${p.b}&lv=${p.lv}">${esc(label('level', p.lv))}</a><span>${esc(TAX.level.find((x) => x.id === p.lv)?.hint || '')}</span></dd></div>` : ''}</dl>
    <p class="gnote">가격 순서로 나눈 메종 노트의 구분이에요. 브랜드가 정한 등급이나 품질 점수가 아니에요. <a class="link" href="#/info/grade">기준 보기</a></p></div>`;
}

/** Brand story: its models of one category from the top grade down. */
export function ladder(list, max = 12) {
  const mixed = new Set(list.map((p) => p.b)).size > 1;
  const rows = list.map((p) => ({ p, g: gradeOf(p) })).filter((x) => x.g).sort((x, y) => y.p.p - x.p.p || y.p.es - x.p.es);
  if (!rows.length) return '';
  // Long lists: keep the best known models of every grade instead of only the dearest ones.
  const keep = rows.length <= max ? new Set(rows) : new Set(TAX.grade.flatMap((gr) => { const of = rows.filter((x) => x.g.id === gr.id); return of.slice().sort((x, y) => y.p.es - x.p.es).slice(0, Math.max(1, Math.round((of.length / rows.length) * max))); }));
  return `<div class="ladder">${TAX.grade.map((gr) => {
    const of = rows.filter((x) => x.g.id === gr.id && keep.has(x));
    return of.length ? `<div class="lg"><div class="lk">${gradePill({ id: gr.id })}</div><div class="ll">${of.map(({ p }) => `<a href="#/p/${p.id}"><span class="n">${mixed ? `<small>${esc(BRAND.get(p.b).k)}</small>` : ''}${esc(p.k)}</span><span class="v">${priceHTML(p)}</span></a>`).join('')}</div></div>` : '';
  }).join('')}</div>`;
}
