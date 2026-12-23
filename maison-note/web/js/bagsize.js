// How big a bag really is: its outer size beside a phone and a sheet of A4, all on one scale, and which everyday things
// are smaller than it. Data: sizes.js (tools/data/sizes.mjs), from the measures in the record; read with the other details.
import { SIZES } from './data.js';

/** Longer and shorter side in cm. Paper: ISO 216. The others: Apple's specifications of iPhone 17, iPad (A16), MacBook Air 13 and 15. */
const THINGS = [
  { id: 'phone', t: '휴대폰', w: 15, h: 7.2, d: 0.8 }, { id: 'a5', t: 'A5 책', w: 21, h: 14.8, d: 1.5 }, { id: 'q11', t: '11인치 태블릿', w: 24.9, h: 18, d: 0.7 }, { id: 'qa4', t: 'A4 서류', w: 29.7, h: 21, d: 0 },
  { id: 'q13', t: '13인치 노트북', w: 30.4, h: 21.5, d: 1.2 }, { id: 'q15', t: '15인치 노트북', w: 34, h: 23.8, d: 1.2 },
];
const ROOM = 1; // cm: seams and lining, before a thing counts as going in
/** { w, h, d, sure } in cm; sure: we know which side is the width. null when the record states no three measures. */
export const sizeOf = (id) => { const s = SIZES[id]; if (!s) return null; const [w, h, d, open] = s.split(' ').map(Number); return { w, h, d, sure: !open }; };
/** 2: larger than the thing with room to spare, 1: hardly larger, 0: smaller. Turned whichever way fits. */
function room({ w, h, d }, x) {
  const [a, b] = [Math.max(w, h), Math.min(w, h)];
  return a < x.w || b < x.h || d < x.d ? 0 : a < x.w + ROOM || b < x.h + ROOM || d < x.d + 0.5 ? 1 : 2;
}
/** For the filter: ids of TAX.detail the bag belongs to. */
export const fitsOf = (id) => { const s = sizeOf(id); return s ? THINGS.filter((x) => x.id[0] === 'q' && room(s, x) === 2).map((x) => x.id) : []; };

const cm = (n) => String(Math.round(n * 10) / 10);
const box = (w, h, cls) => `<i class="${cls}" style="aspect-ratio:${w}/${h}"></i>`;
/** Phone, bag and A4 side by side. */
function figure(s) {
  const l = [[7.2, 15, 'ph', '휴대폰', ''], [s.w, s.h, 'me', '이 가방', `${cm(s.w)} × ${cm(s.h)}cm`], [21, 29.7, '', 'A4', '']];
  return `<div class="szf" aria-hidden="true" style="grid-template-columns:${l.map(([w]) => `minmax(0,${w}fr)`).join(' ')}">${l.map(([w, h, c]) => box(w, h, c)).join('')}${l.map(([, , , t, n]) => `<span>${t}${n ? `<b>${n}</b>` : ''}</span>`).join('')}</div>`;
}
/** The same scale for several bags: { id: html } for a row of the comparison, or null when fewer than two can be drawn. */
export function sameScale(ids) {
  const l = ids.map((id) => [id, sizeOf(id)]).filter(([, s]) => s?.sure); if (l.length < 2) return null;
  const max = Math.max(...l.map(([, s]) => s.w));
  return Object.fromEntries(l.map(([id, s]) => [id, `<i class="szb" style="width:${((s.w / max) * 100).toFixed(1)}%;aspect-ratio:${s.w}/${s.h}"></i>`]));
}

const SAY = ['안 들어가요', '빠듯해요', '들어갈 크기예요'];
/** For the closed row of an item's page: [text, the word beside its title], or null. */
export function sizeNote(id) {
  const s = sizeOf(id); if (!s) return null;
  const r = THINGS.map((x) => [x, room(s, x)]); const best = r.filter(([, n]) => n === 2).pop();
  return [`${s.sure ? figure(s) : ''}<dl class="txo">${r.map(([x, n]) => `<div><dt>${x.t}</dt><dd${n ? '' : ' class="off"'}>${SAY[n]}</dd></div>`).join('')}</dl>
    <p class="cnote"><span>기록에 적힌 겉 크기로 견준 어림이에요.</span> <span>안쪽 크기와 입구 모양에 따라 들어가지 않을 수 있어요.</span> <span>휴대폰은 6.3인치, 태블릿은 아이패드, 노트북은 맥북 에어의 크기예요.</span></p>`, best ? `${best[0].t} 들어갈 크기` : r[0][1] ? '휴대폰이 빠듯한 크기' : '휴대폰보다 작은 크기'];
}
