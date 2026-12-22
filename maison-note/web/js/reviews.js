// Review (후기) section of the product page: summary, list, like/report/delete, and the write sheet.
import * as store from './store.js';
import { VOICES } from './data.js';
import { reviewSummary, BRAND } from './engine.js';
import { pImg, bMark } from './comp.js';
import { esc, ymd, stars, toast, haptic, openSheet, closeSheet, confirmSheet, keepFocus } from './ui.js';
import { icon } from './icons.js';
import { blocked, badNick } from './rules.js';

const CRIT = [['d', '디자인'], ['u', '활용도'], ['v', '소장가치']];
const RATE_CAP = ['', '별로예요', '아쉬워요', '보통이에요', '만족해요', '아주 만족해요'];
const drafts = new Map(); // unfinished reviews per product, kept for this app session

const allReviews = (pid) => store.myComments(pid);
const isHidden = (c) => !c.mine && store.isReported(c.id);
/** Summary of the reviews this user sees (reported ones excluded), or null if there are none. */
export const visibleSummary = (pid) => reviewSummary(allReviews(pid).filter((c) => !isHidden(c)));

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
    return `<article class="rv hidden"><p class="text">숨긴 후기예요.</p><div class="acts"><button data-unreport="${esc(c.id)}">다시 보기</button></div></article>`;
  }
  return `<article class="rv">
    <div class="top">${`<span class="nick"${c.mine ? ' translate="no"' : ''}>${esc(c.nick || '익명')}</span>`}<span class="badge-s ${c.own === 'own' ? 'own' : ''}">${c.own === 'own' ? '보유' : '관심'}</span>${c.mine ? '<span class="badge-s">내 후기</span>' : ''}<span class="date">${ymd(c.ts)}</span></div>
    ${stars(c.r)}
    <div class="crit-inline">${CRIT.map(([k, l]) => `<span>${l} <b>${c.crit[k]}</b></span>`).join('')}</div>
    <p class="text"${c.mine ? ' translate="no"' : ''}>${esc(c.text)}</p>
    <div class="acts">
      <button data-like="${esc(c.id)}" class="${liked ? 'on' : ''}" aria-pressed="${liked}">${icon('like')} 공감 ${likeCount(c)}</button>
      ${c.mine ? `<button data-edit="${esc(c.id)}">고치기</button><button data-del="${esc(c.id)}">삭제</button>` : `<button data-report="${esc(c.id)}">숨기기</button>`}
    </div></article>`;
}

const points = (list, cls, title) => (list?.length ? `<div class="${cls}"><h3>${title}</h3><ul>${list.map(([t]) => `<li>${esc(t)}</li>`).join('')}</ul></div>` : '');
/** What published reviews and real buyers of a shop say, in short words; which ones is one tap away. */
function voiceHTML(v) {
  if (!v || !(v.s?.length || v.r)) return '';
  const src = [...new Map((v.s || []).map((x) => [x.u, x])).values()];
  const pubs = [...new Set(src.map((x) => x.p))];
  return `<div class="voice">${v.r ? `<p class="vr"><b>${v.r[0].toFixed(1)}</b>${stars(v.r[0])}<a href="${esc(v.r[3])}" data-ext>${esc(v.r[2])} 구매자 ${v.r[1].toLocaleString('ko-KR')}명</a></p>` : ''}
    ${v.g?.length || v.b?.length ? `<div class="pc">${points(v.g, 'pro', '좋다는 점')}${points(v.b, 'con', '아쉽다는 점')}</div>` : ''}
    ${src.length ? `<details class="vsrc"><summary>${esc(pubs.join(', '))} 후기 요약</summary>${src.map((x) => `<a href="${esc(x.u)}" data-ext>${esc(x.p)}${x.d ? ` · ${esc(x.d.replace(/-/g, '.'))}` : ''}</a>`).join('')}</details>` : ''}</div>`;
}

export function reviewsHTML(p, mode = 'best') {
  const list = allReviews(p.id);
  const sum = visibleSummary(p.id);
  const voice = voiceHTML(VOICES[p.id]);
  const head = `<div class="sec-head"><h2 class="h2">후기</h2><button class="more" data-write>쓰기</button></div>${voice}`;
  if (!list.length) return voice ? head : `${head}<p class="rp">써 보셨다면 첫 후기를 남겨 주세요.</p>`;
  const shown = sorted(list, mode);
  const summary = sum && sum.n > 1 ? `<div class="rv-summary"><div class="rv-score"><div class="big">${sum.r.toFixed(1)}</div>${stars(sum.r)}<div class="cnt">후기 ${sum.n}개</div></div>
    <div class="crit">${CRIT.map(([k, l]) => `<div class="row"><span>${l}</span><div class="bar"><i style="width:${sum[k] * 20}%"></i></div><b>${sum[k].toFixed(1)}</b></div>`).join('')}</div></div>` : '';
  return `${head}
  ${summary}
  ${list.length > 1 ? `<div class="rv-tools"><div class="rv-sort" role="tablist">${[['best', '공감순'], ['new', '최신순'], ['own', '보유자만']].map(([id, l]) => `<button role="tab" data-rvsort="${id}" class="${mode === id ? 'on' : ''}" aria-selected="${mode === id}">${l}</button>`).join('')}</div></div>` : ''}
  ${shown.length ? shown.map(item).join('') : '<div class="empty">보유자가 쓴 후기가 아직 없어요.</div>'}`;
}

/** Wire the section. */
export function mountReviews(sec, p) {
  let mode = 'best';
  const redraw = () => keepFocus(sec, () => { sec.innerHTML = reviewsHTML(p, mode); });
  const fail = () => { toast(SAVE_FAIL); haptic('error'); };
  const onClick = async (e) => {
    const t = e.target;
    const so = t.closest('[data-rvsort]');
    if (so) { mode = so.dataset.rvsort; redraw(); return; }
    const lk = t.closest('[data-like]');
    if (lk) {
      const on = store.toggleLike(lk.dataset.like);
      if (on === null) { fail(); return; }
      haptic(on ? 'light' : 'tick'); redraw(); return;
    }
    const rp = t.closest('[data-report]');
    if (rp) {
      const ok = await confirmSheet({ title: '후기 숨기기', text: '이 기기에서 이 후기를 숨길까요? 숨긴 후기는 다시 볼 수 있어요.', ok: '숨기기' });
      if (!ok) return;
      if (store.report(rp.dataset.report)) { toast('후기를 숨겼어요'); redraw(); } else fail();
      return;
    }
    const ur = t.closest('[data-unreport]');
    if (ur) { if (store.unreport(ur.dataset.unreport)) redraw(); else fail(); return; }
    const del = t.closest('[data-del]');
    if (del) {
      const ok = await confirmSheet({ title: '후기 삭제', text: '내 후기를 삭제할까요? 삭제하면 되돌릴 수 없어요.', ok: '삭제', danger: true });
      if (!ok) return;
      if (store.deleteComment(p.id, del.dataset.del)) { toast('삭제했어요'); redraw(); } else fail();
      return;
    }
    const mod = t.closest('[data-edit]');
    if (mod) { openWrite(p, redraw, store.myComments(p.id).find((c) => c.id === mod.dataset.edit)); return; }
    if (t.closest('[data-write]')) openWrite(p, redraw);
  };
  sec.addEventListener('click', onClick);
  return () => sec.removeEventListener('click', onClick);
}

// ---- write sheet ----------------------------------------------------------------------------------------
const MIN = 10;

/** The write sheet; with `old` it changes that review instead of adding one. */
function openWrite(p, done, old) {
  const key = old ? old.id : p.id; // an unfinished text is kept while the app is open; 취소 on a saved review gives it up
  const st = drafts.get(key) || (old ? { own: old.own, r: old.r, ...old.crit, text: old.text } : null) || { own: '', r: 0, d: 0, u: 0, v: 0, text: '' };
  const needNick = !store.nick();
  const b = BRAND.get(p.b);
  const body = `
    <div class="rv-target">${pImg(p, '', { sizes: '52px' })}<div><div class="b">${bMark(b, 'row')}</div><div class="n">${esc(p.k)}</div></div></div>
    <div class="form-row"><div class="k">이 상품을</div><div class="toggle" role="radiogroup" aria-label="보유 여부">
      <button role="radio" data-own="own">갖고 있어요</button><button role="radio" data-own="want">관심 있어요</button></div></div>
    <div class="form-row"><div class="k">총점<span class="counter" data-rlabel></span></div>
      <div class="rate" role="radiogroup" aria-label="총점">${[1, 2, 3, 4, 5].map((i) => `<button role="radio" data-r="${i}" aria-label="${i}점">${icon('star')}</button>`).join('')}</div><div class="rate-cap" data-rcap></div></div>
    <div class="form-row"><div class="k">항목별 평가</div><div class="crit-rate">
      ${CRIT.map(([k, l]) => `<div class="row"><span>${l}</span><div class="dots" role="radiogroup" aria-label="${l}">${[1, 2, 3, 4, 5].map((i) => `<button role="radio" data-c="${k}" data-n="${i}" aria-label="${l} ${i}점"><i></i></button>`).join('')}</div><b data-cv="${k}"></b></div>`).join('')}
    </div></div>
    <div class="form-row"><div class="k"><label for="rv-text">후기</label><span class="counter" data-count></span></div>
      <textarea id="rv-text" class="textarea" maxlength="${store.LIMIT.textMax}" placeholder="실제로 써 보거나 매장에서 본 느낌을 적어 주세요. (10자 이상)">${esc(st.text)}</textarea>
      <div class="guide">${icon('info')}<span>링크, 연락처, 사고파는 글과 욕설은 걸러요. 후기는 이 기기에만 저장돼요.</span></div></div>
    ${needNick ? `<div class="form-row"><div class="k"><label for="rv-nick">닉네임</label><span class="opt">2–12자</span></div><input id="rv-nick" class="input" maxlength="${store.LIMIT.nickMax}" autocomplete="off" placeholder="후기에 표시될 이름"></div>` : `<div class="form-row meta">닉네임 <b style="color:var(--ink)" translate="no">${esc(store.nick())}</b> 으로 등록돼요 · 마이에서 바꿀 수 있어요</div>`}
    <div class="form-row" style="border:0;padding-top:0"><div class="err" data-err role="alert"></div></div>`;
  const s = openSheet({ title: old ? '후기 고치기' : '후기 쓰기', full: true, body, foot: '<button class="btn ghost" data-cancel>취소</button><button class="btn primary" data-submit>저장</button>', onClose: () => { drafts.set(key, st); } });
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
    if (t.closest('[data-cancel]')) { if (old) { s.onClose = null; drafts.delete(key); } closeSheet(s); return; }
    if (t.closest('[data-submit]')) submit();
  });
  ta.addEventListener('input', () => { st.text = ta.value; sync(); errEl.textContent = ''; });

  function submit() {
    const text = st.text.trim();
    let err = '';
    if (!st.own) err = '갖고 있는지, 관심만 있는지 선택해 주세요.';
    else if (!st.r) err = '총점을 선택해 주세요.';
    else if (!st.d || !st.u || !st.v) err = '항목별 평가를 모두 선택해 주세요.';
    else if ([...text].length < MIN) err = `후기는 ${MIN}자 이상 적어 주세요.`;
    else err = blocked(text);
    let nk = store.nick();
    if (!err && needNick) {
      nk = el.querySelector('#rv-nick').value.trim();
      err = badNick(nk);
    }
    if (err) { errEl.textContent = err; haptic('error'); return; }
    // Review and (first-time) nickname are saved in one write: both or neither.
    const data = { own: st.own, r: st.r, crit: { d: st.d, u: st.u, v: st.v }, text };
    const saved = old ? store.editComment(p.id, old.id, data) : store.addComment(p.id, { ...data, nick: nk }, needNick ? nk : undefined);
    if (!saved) { errEl.textContent = '저장하지 못했어요. 기기 저장 공간을 확인한 뒤 다시 등록해 주세요.'; haptic('error'); return; }
    drafts.delete(key);
    Object.assign(st, { own: '', r: 0, d: 0, u: 0, v: 0, text: '' });
    s.onClose = null;
    closeSheet(s);
    haptic('success');
    toast(old ? '후기를 고쳤어요' : '후기를 등록했어요');
    done();
  }
}
