// Model grade UI (rule: engine.js gradeOf) and "what the brand is best at" wording.
import { TAX } from './data.js';
import { gradeOf, label, SUB, CAT, STRONG, itemsOf, BRAND } from './engine.js';
import { priceHTML } from './comp.js';
import { esc } from './ui.js';

/** Korean topic particle for a name: 샤넬은, 구찌는. Names that do not end in Hangul get "은(는)". */
export const topic = (s) => { const c = s.charCodeAt(s.length - 1); return c >= 0xac00 && c <= 0xd7a3 ? ((c - 0xac00) % 28 ? '은' : '는') : '은(는)'; };

/** "샤넬은 가방": the brand's strongest category, or null when its record names nothing. */
export function strongLine(b) {
  const s = STRONG.get(b.id);
  return s?.length ? `${b.k}${topic(b.k)} ${CAT.get(s[0].c).label}` : '';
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
  return `<section class="gpanel" aria-labelledby="gp-t"><div class="gh"><h2 id="gp-t">모델 급</h2><a href="#/info/grade">기준 보기</a></div>
    <div class="gline"><b>${esc(label('grade', g.id))}${p.pAt ? '' : ' <i>추정</i>'}</b><span>모든 브랜드의 ${esc(CAT.get(p.c).label)} ${g.n.toLocaleString('ko-KR')}개 중 ${g.rank}번째로 높은 가격</span></div>
    <div class="gscale" role="img" aria-label="${esc(label('grade', g.id))}, 같은 카테고리에서 가격이 아래에서 ${Math.round(g.at * 100)}% 지점"><i style="left:${(g.at * 100).toFixed(1)}%"></i>${segs.map((s) => `<span class="${s.id} ${s.id === g.id ? 'on' : ''}">${esc(s.label)}</span>`).join('')}</div>
    <dl class="gx">${g.tn >= 5 ? `<div><dt>${esc(SUB.get(p.s).label)} 안에서</dt><dd><a href="#/shop?c=${p.c}&s=${p.s}&sort=priceDesc">${g.tn}개 중 ${g.trank}번째</a></dd></div>` : ''}${own.length > 1 ? `<div><dt>${esc(b.k)} 안에서</dt><dd><a href="#/b/${b.id}?c=${p.c}">${esc(CAT.get(p.c).label)} ${own.length}개 중 ${place}번째</a></dd></div>` : ''}
    <div><dt>브랜드 안 위치</dt><dd><a href="#/shop?br=${p.b}&lv=${p.lv}">${esc(label('level', p.lv))}</a><span>${esc(TAX.level.find((x) => x.id === p.lv)?.hint || '')}</span></dd></div></dl>
    <p class="gnote">가격 순서로 나눈 메종 노트의 구분이에요. 브랜드가 정한 등급이나 품질 점수가 아니에요.</p></section>`;
}

/** Brand page: its models of one category from the top grade down. */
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
