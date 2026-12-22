// Review (품평) section of the product page: summary, list, like/report/delete, and the write sheet.
import * as store from './store.js';
import { sampleReviews, reviewSummary, BRAND } from './engine.js';
import { pImg, bMark } from './comp.js';
import { esc, ymd, stars, toast, haptic, openSheet, closeSheet, confirmSheet } from './ui.js';
import { icon } from './icons.js';

const CRIT = [['d', '디자인'], ['u', '활용도'], ['v', '소장가치']];
const RATE_CAP = ['', '별로예요', '아쉬워요', '보통이에요', '만족해요', '아주 만족해요'];
const drafts = new Map(); // unfinished reviews per product, kept for this app session

const allReviews = (pid) => [...store.myComments(pid), ...sampleReviews(pid)];
const isHidden = (c) => !c.mine && store.isReported(c.id);
/** Summary of the reviews this user sees (reported ones excluded), or null if there are none. */
export const visibleSummary = (pid) => reviewSummary(allReviews(pid).filter((c) => !isHidden(c)));

/** The rating line under the product name; `data-rvhead` lets the section refresh it. */
export function reviewHeadHTML(pid) {
  const sum = visibleSummary(pid);
  return sum
    ? `<button class="pdp-rv" data-goto="reviews" data-rvhead>${stars(sum.r)}<span><b>${sum.r.toFixed(1)}</b> · 품평 ${sum.n}개</span></button>`
    : '<button class="pdp-rv none" data-goto="reviews" data-rvhead>아직 품평이 없어요 · 첫 품평 쓰기</button>';
}
const SAVE_FAIL = '저장하지 못했어요. 기기 저장 공간을 확인해 주세요.';
const likeCount = (c) => (store.isLiked(c.id) ? 1 : 0);

function sorted(list, mode) {
  const a = mode === 'own' ? list.filter((c) => c.own === 'own') : list.slice();
  if (mode === 'new') return a.sort((x, y) => y.ts - x.ts);
  return a.sort((x, y) => (y.mine ? 1 : 0) - (x.mine ? 1 : 0) || likeCount(y) - likeCount(x) || y.ts - x.ts);
}

function item(c) {
  const liked = store.isLiked(c.id);
  if (isHidden(c)) {
    return `<article class="rv hidden"><p class="text">신고한 품평이라 숨겼어요.</p><div class="acts"><button data-unreport="${esc(c.id)}">다시 보기</button></div></article>`;
  }
  return `<article class="rv">
    <div class="top"><span class="nick">${esc(c.nick || '익명')}</span><span class="badge-s ${c.own === 'own' ? 'own' : ''}">${c.own === 'own' ? '보유' : '관심'}</span>${c.sample ? '<span class="badge-s sample">예시</span>' : ''}${c.mine ? '<span class="badge-s">내 품평</span>' : ''}<span class="date">${ymd(c.ts)}</span></div>
    ${stars(c.r)}
    <div class="crit-inline">${CRIT.map(([k, l]) => `<span>${l} <b>${c.crit[k]}</b></span>`).join('')}</div>
    <p class="text">${esc(c.text)}</p>
    <div class="acts">
      <button data-like="${esc(c.id)}" class="${liked ? 'on' : ''}" aria-pressed="${liked}">${icon('like')} 공감 ${likeCount(c)}</button>
      ${c.mine ? `<button data-del="${esc(c.id)}">${icon('trash')} 삭제</button>` : `<button data-report="${esc(c.id)}">${icon('flag')} 신고</button>`}
    </div></article>`;
}

export function reviewsHTML(p, mode = 'best') {
  const list = allReviews(p.id);
  const sum = visibleSummary(p.id);
  const head = `<div class="sec-head"><h2 class="h2">품평 <span class="meta" style="font-size:15px">${sum ? sum.n : 0}</span></h2><button class="more" data-write>품평 쓰기 ${icon('edit')}</button></div>`;
  if (!list.length) {
    return `${head}<div class="empty" style="border-top:1px solid var(--ink)">${icon('edit', 'glyph')}<div>아직 품평이 없어요.<br>이 아이템의 첫 품평을 남겨 주세요.</div><button class="btn sm" data-write>품평 쓰기</button></div>`;
  }
  const shown = sorted(list, mode);
  const summary = sum ? `<div class="rv-summary"><div class="rv-score"><div class="big">${sum.r.toFixed(1)}</div>${stars(sum.r)}<div class="cnt">품평 ${sum.n}개</div></div>
    <div class="crit">${CRIT.map(([k, l]) => `<div class="row"><span>${l}</span><div class="bar"><i style="width:${sum[k] * 20}%"></i></div><b>${sum[k].toFixed(1)}</b></div>`).join('')}</div></div>
  <div class="rv-note">${sum.samples ? `예시 품평 ${sum.samples}개 포함 · ` : ''}직접 쓴 품평은 이 기기에만 저장돼요</div>` : '';
  return `${head}
  ${summary}
  <div class="rv-tools"><div class="rv-sort" role="tablist">${[['best', '공감순'], ['new', '최신순'], ['own', '보유자만']].map(([id, l]) => `<button role="tab" data-rvsort="${id}" class="${mode === id ? 'on' : ''}" aria-selected="${mode === id}">${l}</button>`).join('')}</div></div>
  ${shown.length ? shown.map(item).join('') : '<div class="empty">보유자가 쓴 품평이 아직 없어요.</div>'}
  <button class="btn block write-cta" data-write>품평 쓰기</button>`;
}

/** Wire the section. `onChange` runs after the reviews changed (to refresh the summary elsewhere). */
export function mountReviews(sec, p, onChange = () => {}) {
  let mode = 'best';
  const redraw = (changed = true) => { sec.innerHTML = reviewsHTML(p, mode); if (changed) onChange(); };
  const fail = () => { toast(SAVE_FAIL); haptic('error'); };
  const onClick = async (e) => {
    const t = e.target;
    const so = t.closest('[data-rvsort]');
    if (so) { mode = so.dataset.rvsort; redraw(false); return; }
    const lk = t.closest('[data-like]');
    if (lk) {
      const on = store.toggleLike(lk.dataset.like);
      if (on === null) { fail(); return; }
      haptic(on ? 'light' : 'tick'); redraw(); return;
    }
    const rp = t.closest('[data-report]');
    if (rp) {
      const ok = await confirmSheet({ title: '품평 신고', text: '이 품평을 신고하고 숨길까요? 숨긴 품평은 다시 볼 수 있어요.', ok: '신고하고 숨기기' });
      if (!ok) return;
      if (store.report(rp.dataset.report)) { toast('신고했어요. 이 품평은 숨겨져요.'); redraw(); } else fail();
      return;
    }
    const ur = t.closest('[data-unreport]');
    if (ur) { if (store.unreport(ur.dataset.unreport)) redraw(); else fail(); return; }
    const del = t.closest('[data-del]');
    if (del) {
      const ok = await confirmSheet({ title: '품평 삭제', text: '내 품평을 삭제할까요? 삭제하면 되돌릴 수 없어요.', ok: '삭제', danger: true });
      if (!ok) return;
      if (store.deleteComment(p.id, del.dataset.del)) { toast('삭제했어요'); redraw(); } else fail();
      return;
    }
    if (t.closest('[data-write]')) openWrite(p, redraw);
  };
  sec.addEventListener('click', onClick);
  return () => sec.removeEventListener('click', onClick);
}

// ---- write sheet ----------------------------------------------------------------------------------------
const BLOCK = [
  [/(https?:\/\/|www\.)\S+/i, '외부 링크는 등록할 수 없어요.'],
  [/\b[\w.+-]+@[\w-]+\.[\w.]+\b/, '이메일 주소는 등록할 수 없어요.'],
  [/(01[016789]|0\d{1,2})[-.\s]?\d{3,4}[-.\s]?\d{4}/, '전화번호는 등록할 수 없어요.'],
  [/[a-z0-9-]+\.(com|net|kr|co|io|me)\b/i, '외부 링크는 등록할 수 없어요.'],
];
const MIN = 10;

function openWrite(p, done) {
  const st = drafts.get(p.id) || { own: '', r: 0, d: 0, u: 0, v: 0, text: '' };
  const needNick = !store.nick();
  const b = BRAND.get(p.b);
  const body = `
    <div class="rv-target">${pImg(p, '', { sizes: '52px' })}<div><div class="b">${bMark(b, 'row')}</div><div class="n">${esc(p.k)}</div></div></div>
    <div class="form-row"><div class="k">이 아이템을</div><div class="toggle" role="radiogroup" aria-label="보유 여부">
      <button role="radio" data-own="own">갖고 있어요</button><button role="radio" data-own="want">관심 있어요</button></div></div>
    <div class="form-row"><div class="k">총점<span class="counter" data-rlabel></span></div>
      <div class="rate" role="radiogroup" aria-label="총점">${[1, 2, 3, 4, 5].map((i) => `<button role="radio" data-r="${i}" aria-label="${i}점">${icon('star')}</button>`).join('')}</div><div class="rate-cap" data-rcap></div></div>
    <div class="form-row"><div class="k">항목별 평가</div><div class="crit-rate">
      ${CRIT.map(([k, l]) => `<div class="row"><span>${l}</span><div class="dots" role="radiogroup" aria-label="${l}">${[1, 2, 3, 4, 5].map((i) => `<button role="radio" data-c="${k}" data-n="${i}" aria-label="${l} ${i}점"><i></i></button>`).join('')}</div><b data-cv="${k}"></b></div>`).join('')}
    </div></div>
    <div class="form-row"><div class="k"><label for="rv-text">품평</label><span class="counter" data-count></span></div>
      <textarea id="rv-text" class="textarea" maxlength="${store.LIMIT.textMax}" placeholder="실제로 써 보거나 매장에서 본 느낌을 적어 주세요. (10자 이상)">${esc(st.text)}</textarea>
      <div class="guide">${icon('info')}<span>비방, 개인정보, 외부 링크가 담긴 글은 등록되지 않아요. 품평은 이 기기에만 저장돼요.</span></div></div>
    ${needNick ? `<div class="form-row"><div class="k"><label for="rv-nick">닉네임</label><span class="opt">2–12자</span></div><input id="rv-nick" class="input" maxlength="${store.LIMIT.nickMax}" autocomplete="off" placeholder="품평에 표시될 이름"></div>` : `<div class="form-row meta">닉네임 <b style="color:var(--ink)">${esc(store.nick())}</b> 으로 등록돼요 · 마이에서 바꿀 수 있어요</div>`}
    <div class="form-row" style="border:0;padding-top:0"><div class="err" data-err role="alert"></div></div>`;
  const s = openSheet({ title: '품평 쓰기', full: true, body, foot: '<button class="btn ghost" data-cancel>취소</button><button class="btn primary" data-submit>등록</button>', onClose: () => drafts.set(p.id, st) });
  const el = s.sheet;
  const ta = el.querySelector('#rv-text');
  const errEl = el.querySelector('[data-err]');
  const sync = () => {
    el.querySelectorAll('[data-own]').forEach((x) => { const on = x.dataset.own === st.own; x.classList.toggle('on', on); x.setAttribute('aria-checked', String(on)); });
    el.querySelectorAll('[data-r]').forEach((x) => { const i = +x.dataset.r; x.querySelector('svg').classList.toggle('f', i <= st.r); x.setAttribute('aria-checked', String(i === st.r)); });
    el.querySelector('[data-rlabel]').textContent = st.r ? `${st.r} / 5` : '선택해 주세요';
    el.querySelector('[data-rcap]').textContent = RATE_CAP[st.r];
    el.querySelectorAll('[data-c]').forEach((x) => { const v = st[x.dataset.c]; const i = +x.dataset.n; x.querySelector('i').classList.toggle('f', i <= v); x.setAttribute('aria-checked', String(i === v)); });
    for (const [k] of CRIT) el.querySelector(`[data-cv="${k}"]`).textContent = st[k] || '';
    // UTF-16 length, the unit the textarea's maxlength counts (an emoji counts as 2).
    el.querySelector('[data-count]').textContent = `${st.text.length} / ${store.LIMIT.textMax}`;
  };
  sync();
  el.addEventListener('click', (e) => {
    const t = e.target;
    const o = t.closest('[data-own]'); if (o) { st.own = o.dataset.own; haptic('tick'); sync(); return; }
    const r = t.closest('[data-r]'); if (r) { st.r = +r.dataset.r; haptic('tick'); sync(); return; }
    const c = t.closest('[data-c]'); if (c) { st[c.dataset.c] = +c.dataset.n; haptic('tick'); sync(); return; }
    if (t.closest('[data-cancel]')) { closeSheet(s); return; }
    if (t.closest('[data-submit]')) submit();
  });
  ta.addEventListener('input', () => { st.text = ta.value; sync(); errEl.textContent = ''; });

  function submit() {
    const text = st.text.trim();
    let err = '';
    if (!st.own) err = '갖고 있는지, 관심만 있는지 선택해 주세요.';
    else if (!st.r) err = '총점을 선택해 주세요.';
    else if (!st.d || !st.u || !st.v) err = '항목별 평가를 모두 선택해 주세요.';
    else if ([...text].length < MIN) err = `품평은 ${MIN}자 이상 적어 주세요.`;
    else { const hit = BLOCK.find(([re]) => re.test(text)); if (hit) err = hit[1]; }
    let nk = store.nick();
    if (!err && needNick) {
      nk = el.querySelector('#rv-nick').value.trim();
      if ([...nk].length < 2) err = '닉네임을 2자 이상 적어 주세요.';
      else if (/^예시/.test(nk)) err = "'예시'로 시작하는 닉네임은 쓸 수 없어요.";
    }
    if (err) { errEl.textContent = err; haptic('error'); return; }
    // Review and (first-time) nickname are saved in one write: both or neither.
    const saved = store.addComment(p.id, { own: st.own, r: st.r, crit: { d: st.d, u: st.u, v: st.v }, text, nick: nk }, needNick ? nk : undefined);
    if (!saved) { errEl.textContent = '저장하지 못했어요. 기기 저장 공간을 확인한 뒤 다시 등록해 주세요.'; haptic('error'); return; }
    drafts.delete(p.id);
    Object.assign(st, { own: '', r: 0, d: 0, u: 0, v: 0, text: '' });
    s.onClose = null;
    closeSheet(s);
    haptic('success');
    toast('품평을 등록했어요');
    done();
  }
}
