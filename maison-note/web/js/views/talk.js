// Community: questions with votes, posts by board, and what the press says about items ("여론").
// There is no server yet: posts, replies and votes stay on this device and every screen that shows them says so.
import { PROD, BRAND, search } from '../engine.js';
import { TREND } from '../editorial.js';
import { topbar, searchBtn, secHead, footer, pImg, priceText, srcFold, empty } from '../comp.js';
import { BOARDS, TOPICS, SAMPLES } from '../talkdata.js';
import { blocked, badNick } from '../rules.js';
import { adBanner } from '../ads.js';
import * as store from '../store.js';
import { hotRow } from './trend.js';
import { esc, ymd, stars, toast, haptic, openSheet, closeSheet, confirmSheet, nav, keepFocus } from '../ui.js';
import { icon } from '../icons.js';
import notFound from './notfound.js';

const LOCAL = '시험판이라 글과 투표가 이 기기에만 저장돼요. 다른 사람과 나누는 기능은 정식판에서 열려요.';
const FAIL = '저장하지 못했어요. 기기 저장 공간을 확인해 주세요.';
const boardName = (id) => BOARDS.find((b) => b[0] === id)?.[1] || '자유';
const TABS = [['', '전체'], ['vote', '투표'], ['post', '글'], ['press', '여론'], ['mine', '내 글']];
/** Today's question: they take turns by day. */
const today = () => { const d = new Date(); return TOPICS[Math.round(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 864e5) % TOPICS.length]; };
const posts = () => [...store.myPosts(), ...SAMPLES].filter((x) => !store.isReported(x.id));
const replies = (x) => [...(x.replies || []), ...store.myReplies(x.id)].filter((r) => !store.isReported(r.id));
/** What readers write is never translated. */
const raw = (x) => (x.sample ? '' : ' translate="no"');
/** Who wrote it. Our own samples have no name, only the mark. */
const by = (x) => (x.sample ? '<span class="badge-s sample">예시</span>' : `<span${raw(x)}>${esc(x.nick || '익명')}</span>`);

/** The vote of one question. Two items stand side by side as pictures, written options as lines. */
function voteBox(t) {
  const v = store.voteOf(t.id);
  const opt = (i, inner, cls) => `<button class="${cls} ${v === i ? 'on' : ''}" data-vote="${t.id}" data-i="${i}" aria-pressed="${v === i}">${inner}</button>`;
  const mine = '<i class="mine">내 선택</i>';
  if (t.p) return `<div class="duel">${t.p.map((id, i) => { const p = PROD.get(id); return opt(i, `${pImg(p, '', { sizes: '46vw' })}<span class="dk"><small>${esc(BRAND.get(p.b).k)}</small>${esc(p.k)}</span>${mine}`, 'dl'); }).join('')}</div>`;
  return `<div class="opts">${t.o.map((o, i) => opt(i, `<span>${esc(o)}</span>${mine}`, 'op')).join('')}</div>`;
}
const topicCard = (t, h = 'h3') => `<article class="tq" data-topic="${t.id}"><${h} class="tqt"><a href="#/talk/${t.id}">${esc(t.t)}</a></${h}><div data-vb="${t.id}">${voteBox(t)}</div><a class="tqr" href="#/talk/${t.id}">댓글 ${replies(t).length}</a></article>`;

function postRow(x, pic = true) {
  const p = pic && PROD.get(x.p);
  return `<a class="pw" href="#/talk/${x.id}"><span class="pwx"><span class="meta">${esc(boardName(x.board))}</span><b${raw(x)}>${esc(x.t)}</b><span class="pwt"${raw(x)}>${esc(x.x)}</span><span class="meta">${by(x)} ${ymd(x.ts)} · 댓글 ${replies(x).length}</span></span>${p ? pImg(p, 'th', { sizes: '72px', tile: 'thumb' }) : ''}</a>`;
}
const list = (l) => (l.length ? `<div class="pws">${l.map((x) => postRow(x)).join('')}</div>` : '<p class="rp pad">아직 글이 없어요. 첫 글을 남겨 주세요.</p>');

/** What is said about one item: votes it takes part in and posts it is attached to. */
export function talkOf(p) {
  const votes = TOPICS.filter((t) => t.p?.includes(p.id)); const l = posts().filter((x) => x.p === p.id);
  const ask = '<button class="more" data-ask>글쓰기</button>';
  return `<div class="pad"><div class="sec-head"><div><h2 class="h2">이야기${votes.length + l.length ? ` <span class="meta">${votes.length + l.length}</span>` : ''}</h2></div>${ask}</div></div>
    ${votes.length || l.length ? `${votes.length ? `<div class="lines pad">${votes.map((t) => `<a href="#/talk/${t.id}">${esc(t.t)}<span>투표</span></a>`).join('')}</div>` : ''}${l.length ? `<div class="pws">${l.slice(0, 5).map((x) => postRow(x, false)).join('')}</div>` : ''}` : '<p class="rp pad">이 상품을 두고 궁금한 점이나 써 본 이야기를 남겨 보세요.</p>'}`;
}

/** Redraws the vote that was tapped; the rest of the page stays as it is. */
function onVote(e) {
  const b = e.target.closest('[data-vote]');
  if (!b) return false;
  const r = store.vote(b.dataset.vote, Number(b.dataset.i));
  if (r === null) { toast(FAIL); haptic('error'); return true; }
  haptic(r < 0 ? 'tick' : 'success');
  document.querySelectorAll(`[data-vote="${b.dataset.vote}"]`).forEach((o) => { const on = Number(o.dataset.i) === r; o.classList.toggle('on', on); o.setAttribute('aria-pressed', String(on)); });
  return true;
}

/** What this reader wrote: posts and reviews. */
const review = (c) => { const p = PROD.get(c.pid); return p ? `<a class="myrv" href="#/p/${p.id}">${pImg(p, '', { sizes: '64px' })}<div><div class="b">${esc(BRAND.get(p.b).k)}</div><div class="n">${esc(p.k)}</div>${stars(c.r)}<p translate="no">${esc(c.text)}</p><div class="meta">${ymd(c.ts)}</div></div></a>` : ''; };
function mine() {
  const l = store.myPosts(); const r = store.allMyComments().sort((a, b) => b.ts - a.ts).map(review).filter(Boolean);
  if (!l.length && !r.length) return empty('쓴 글과 후기가 여기에 모여요.', { glyph: 'edit' });
  return `${l.length ? list(l) : ''}${r.length ? `<section class="section flush"><div class="pad">${secHead('내 후기')}</div><div class="pad">${r.join('')}</div></section>` : ''}`;
}

export default function talk(ctx) {
  let v = TABS.some(([id]) => id === ctx.query.get('v')) ? ctx.query.get('v') : '';
  let board = BOARDS.some(([id]) => id === ctx.query.get('b')) ? ctx.query.get('b') : '';
  const seen = new Set();
  const hot = TREND.hot.filter((h) => h.pid && PROD.has(h.pid) && !seen.has(h.pid) && seen.add(h.pid));

  const body = () => {
    if (v === 'mine') return mine();
    if (v === 'vote') return `<div class="tqs">${TOPICS.map((t) => topicCard(t)).join('')}</div>`;
    if (v === 'press') return `<p class="rp pad">언론과 리포트가 이 상품을 두고 한 말이에요.</p><div class="hots pad">${TREND.hot.map(hotRow).join('')}</div>${srcFold(TREND.hot.map((h) => h.src))}`;
    if (v === 'post') return `<div class="chips tchips" role="group" aria-label="게시판">${[['', '전체'], ...BOARDS].map(([id, l]) => `<button class="chip ${board === id ? 'on' : ''}" data-b="${id}" aria-pressed="${board === id}">${esc(l)}</button>`).join('')}</div>${list(posts().filter((x) => !board || x.board === board))}`;
    const t = today();
    return `<section class="tday"><p class="meta pad">오늘의 투표</p>${topicCard(t, 'h2')}</section>
      <section class="section flush"><div class="pad">${secHead('새 글', { more: '#/talk?v=post' })}</div>${list(posts().slice(0, 5))}</section>
      ${adBanner('talk')}
      <section class="section flush"><div class="pad">${secHead('여론', { more: '#/talk?v=press' })}</div><div class="hots pad">${hot.slice(0, 4).map(hotRow).join('')}</div></section>
      <section class="section">${secHead('다른 투표', { more: '#/talk?v=vote' })}<div class="lines">${TOPICS.filter((x) => x !== t).slice(0, 5).map((x) => `<a href="#/talk/${x.id}">${esc(x.t)}</a>`).join('')}</div></section>`;
  };
  const wrote = store.usage(); const tabs = () => TABS.filter(([id]) => id !== 'mine' || v === 'mine' || wrote.posts + wrote.comments).map(([id, l]) => `<button role="tab" data-v="${id}" class="${v === id ? 'on' : ''}" aria-selected="${v === id}">${l}</button>`).join('');
  const html = `${topbar({ title: '커뮤니티', right: searchBtn() })}
<div class="seg" role="tablist" aria-label="커뮤니티" data-seg>${tabs()}</div>
<div data-res>${body()}</div>
<p class="cnote pad tlocal">${LOCAL} <a class="link" href="#/info/talk">이용 규칙</a></p>
${footer()}<button class="fab" data-write>${icon('edit')}글쓰기</button>`;
  const mount = (root) => {
    const res = root.querySelector('[data-res]');
    const upd = () => { ctx.setQuery([v && `v=${v}`, board && `b=${board}`].filter(Boolean).join('&')); keepFocus(root, () => { root.querySelector('[data-seg]').innerHTML = tabs(); res.innerHTML = body(); }); haptic('tick'); };
    const onClick = (e) => {
      if (onVote(e)) return;
      const t = e.target.closest('[data-v]'); if (t) { v = t.dataset.v; board = ''; upd(); return; }
      const b = e.target.closest('[data-b]'); if (b) { board = b.dataset.b; upd(); return; }
      if (e.target.closest('[data-write]')) compose({ board: board || 'pick' });
    };
    root.addEventListener('click', onClick);
    return () => root.removeEventListener('click', onClick);
  };
  return { html, mount, title: '커뮤니티' };
}

/** One question or post with its replies. */
export function thread(ctx) {
  const id = ctx.params[0];
  const find = () => TOPICS.find((x) => x.id === id) || [...store.myPosts(), ...SAMPLES].find((x) => x.id === id);
  if (!find()) return notFound(ctx);
  const isTopic = TOPICS.some((x) => x.id === id);
  let draft = unsent.get(`r:${id}`) || '';
  const view = () => {
    const x = find(); const rs = replies(x); const p = !isTopic && PROD.get(x.p);
    if (!isTopic && store.isReported(id)) return `<div class="empty"><div>숨긴 글이에요.</div><button class="btn ghost" data-unhide>다시 보기</button></div>`;
    return `<article class="th1"><p class="meta">${isTopic ? '투표' : esc(boardName(x.board))}</p><h2 class="h1"${isTopic ? '' : raw(x)}>${esc(x.t)}</h2>
    ${isTopic ? '' : `<p class="meta by">${by(x)} ${ymd(x.ts)}</p><p class="thx"${raw(x)}>${esc(x.x)}</p>`}</article>
    ${isTopic ? `<div class="tq one">${voteBox(x)}</div>${x.p ? `<nav class="lines pad sm">${x.p.map((q) => `<a href="#/p/${q}">${esc(PROD.get(q).k)} 보기</a>`).join('')}<a href="#/compare?ids=${x.p.join(',')}">나란히 비교하기</a></nav>` : ''}` : ''}
    ${p ? `<a class="tprod" href="#/p/${p.id}">${pImg(p, 'th', { sizes: '72px', tile: 'thumb' })}<span><span class="b">${esc(BRAND.get(p.b).k)}</span><span class="n">${esc(p.k)}</span><span class="meta">${esc(priceText(p))}</span></span></a>` : ''}
    ${isTopic ? '' : `<div class="acts pad">${x.mine ? '<button data-edit>고치기</button><button data-del>삭제</button>' : '<button data-hide>숨기기</button>'}</div>`}
    <section class="section">${secHead(`댓글 ${rs.length}`)}${rs.map((r) => `<div class="rp1"><p class="meta">${by(r)} ${ymd(r.ts)}</p><p${raw(r)}>${esc(r.x)}</p>${r.mine ? `<button class="link" data-rdel="${esc(r.id)}">삭제</button>` : `<button class="link" data-rhide="${esc(r.id)}">숨기기</button>`}</div>`).join('') || '<p class="rp">아직 댓글이 없어요.</p>'}
      <form class="rpf" data-form><label class="sr-only" for="rp-x">댓글</label><textarea id="rp-x" class="textarea" rows="2" maxlength="${store.LIMIT.replyMax}" placeholder="생각을 남겨 주세요">${esc(draft)}</textarea><button class="btn primary">남기기</button><div class="err" data-err role="alert"></div></form></section>`;
  };
  const html = `${topbar({ back: true, title: '커뮤니티', right: searchBtn() })}<div data-th>${view()}</div><p class="cnote pad tlocal">${LOCAL} <a class="link" href="#/info/talk">이용 규칙</a></p>${footer()}`;
  const mount = (root) => {
    const box = root.querySelector('[data-th]');
    const redraw = () => keepFocus(box, () => { box.innerHTML = view(); });
    const act = (ok, msg) => { if (!ok) { toast(FAIL); haptic('error'); return; } if (msg) toast(msg); redraw(); };
    const onClick = async (e) => {
      if (onVote(e)) return;
      const t = e.target;
      if (t.closest('[data-edit]')) { compose({ old: find(), done: redraw }); return; }
      if (t.closest('[data-del]')) {
        if (!(await confirmSheet({ title: '글 삭제', text: '이 글과 내가 단 댓글을 삭제할까요? 되돌릴 수 없어요.', ok: '삭제', danger: true }))) return;
        if (store.deletePost(id)) { toast('삭제했어요'); nav('#/talk?v=post', { replace: true }); } else act(false);
        return;
      }
      if (t.closest('[data-hide]')) { act(store.report(id), '글을 숨겼어요'); return; }
      if (t.closest('[data-unhide]')) { act(store.unreport(id)); return; }
      const rh = t.closest('[data-rhide]'); if (rh) { act(store.report(rh.dataset.rhide), '댓글을 숨겼어요'); return; }
      const rd = t.closest('[data-rdel]');
      if (rd && (await confirmSheet({ title: '댓글 삭제', text: '이 댓글을 삭제할까요?', ok: '삭제', danger: true }))) act(store.deleteReply(id, rd.dataset.rdel), '삭제했어요');
    };
    const onInput = (e) => { if (e.target.id === 'rp-x') { draft = e.target.value; unsent.set(`r:${id}`, draft); } };
    const onSubmit = async (e) => {
      e.preventDefault();
      const x = draft.trim(); const err = !x ? '댓글을 적어 주세요.' : blocked(x);
      const show = (m) => { const el = box.querySelector('[data-err]'); if (el) el.textContent = m; };
      if (err) { show(err); haptic('error'); return; }
      const nick = await needNick();
      if (nick === null) return;
      if (!store.addReply(id, { x, nick }, nick)) { show(FAIL); haptic('error'); return; }
      draft = ''; unsent.delete(`r:${id}`); haptic('success'); redraw();
    };
    root.addEventListener('click', onClick); root.addEventListener('input', onInput); root.addEventListener('submit', onSubmit);
    return () => { root.removeEventListener('click', onClick); root.removeEventListener('input', onInput); root.removeEventListener('submit', onSubmit); };
  };
  return { html, mount, title: find().t };
}

/** The saved nickname, or one asked for now; null when the reader closes the sheet. */
function needNick() {
  if (store.nick()) return Promise.resolve(store.nick());
  return new Promise((done) => {
    let val = null;
    const s = openSheet({ title: '닉네임', body: `<div class="form-row" style="border:0"><div class="k"><label for="tk-nick">글과 후기에 표시될 이름</label><span class="opt">2–12자</span></div><input id="tk-nick" class="input" maxlength="${store.LIMIT.nickMax}" autocomplete="off" placeholder="닉네임"><div class="err" data-err role="alert"></div></div>`,
      foot: '<button class="btn ghost" data-no>취소</button><button class="btn primary" data-ok>확인</button>', onClose: () => done(val) });
    const inp = s.sheet.querySelector('#tk-nick');
    const ok = () => { const v = inp.value.trim(); const err = badNick(v); if (err) { s.sheet.querySelector('[data-err]').textContent = err; haptic('error'); return; } val = v; closeSheet(s); };
    s.sheet.querySelector('[data-no]').addEventListener('click', () => closeSheet(s));
    s.sheet.querySelector('[data-ok]').addEventListener('click', ok);
    inp.addEventListener('keydown', (e) => { if (e.key === 'Enter') ok(); });
    setTimeout(() => inp.focus(), 320);
  });
}

/** Unfinished posts, kept while the app is open: one per item asked about, one for the board, one per saved post. */
const unsent = new Map();
/** The write sheet. old: change that post; p: id of the item the post is about. */
export function compose({ board = '', old = null, p = '', done = null } = {}) {
  const key = old ? old.id : p;
  const st = unsent.get(key) || (old ? { board: old.board, t: old.t, x: old.x, p: old.p } : { board: 'pick', t: '', x: '', p });
  if (!old && board && !st.t && !st.x) st.board = board;
  unsent.set(key, st);
  const s = openSheet({
    title: old ? '글 고치기' : '글쓰기', full: true,
    body: `<div class="form-row"><div class="chips wrap" role="radiogroup" aria-label="게시판">${BOARDS.map(([id, l]) => `<button class="chip" role="radio" data-board="${id}">${esc(l)}</button>`).join('')}</div></div>
      <div class="form-row"><div class="k"><label for="pw-t">제목</label></div><input id="pw-t" class="input" maxlength="${store.LIMIT.titleMax}" autocomplete="off" value="${esc(st.t)}" placeholder="한 줄로 적어 주세요"></div>
      <div class="form-row"><div class="k"><label for="pw-x">내용</label><span class="counter" data-count></span></div><textarea id="pw-x" class="textarea" rows="7" maxlength="${store.LIMIT.postMax}" placeholder="궁금한 점이나 써 본 느낌을 적어 주세요">${esc(st.x)}</textarea></div>
      <div class="form-row"><div class="k"><label for="pw-p">상품 붙이기</label><span class="opt">선택</span></div><div data-pick></div></div>
      <div class="guide pad">${icon('info')}<span>링크, 연락처, 사고파는 글과 욕설은 걸러요. ${LOCAL}</span></div><div class="err pad" data-err role="alert"></div>`,
    foot: `<button class="btn ghost" data-cancel>취소</button><button class="btn primary" data-save>${old ? '저장' : '올리기'}</button>`,
  });
  const el = s.sheet; const pick = el.querySelector('[data-pick]');
  const mark = () => el.querySelectorAll('[data-board]').forEach((b) => { const on = b.dataset.board === st.board; b.classList.toggle('on', on); b.setAttribute('aria-checked', String(on)); });
  const count = () => { el.querySelector('[data-count]').textContent = `${st.x.length} / ${store.LIMIT.postMax}`; };
  const row = (q, attr, end) => `<div class="pickrow" ${attr}>${pImg(q, '', { sizes: '48px', tile: 'thumb' })}<span><small>${esc(BRAND.get(q.b).k)}</small>${esc(q.k)}</span>${end}</div>`;
  const drawPick = () => {
    const q = PROD.get(st.p);
    pick.innerHTML = q ? row(q, '', '<button class="link" data-unpick>빼기</button>') : `<input id="pw-p" class="input" type="search" autocomplete="off" placeholder="상품 이름으로 찾기"><div data-found></div>`;
  };
  mark(); count(); drawPick();
  el.addEventListener('input', (e) => {
    if (e.target.id === 'pw-t') st.t = e.target.value;
    else if (e.target.id === 'pw-x') { st.x = e.target.value; count(); }
    else if (e.target.id === 'pw-p') {
      const q = e.target.value.trim();
      pick.querySelector('[data-found]').innerHTML = q ? search(q, 6).products.map((x) => row(x, `role="button" tabindex="0" data-p="${x.id}"`, '')).join('') || '<p class="meta" style="padding:10px 0">찾는 상품이 없어요.</p>' : '';
    }
    el.querySelector('[data-err]').textContent = '';
  });
  el.addEventListener('keydown', (e) => { if ((e.key === 'Enter' || e.key === ' ') && e.target.dataset?.p) { e.preventDefault(); st.p = e.target.dataset.p; drawPick(); } });
  el.addEventListener('click', async (e) => {
    const b = e.target.closest('[data-board]'); if (b) { st.board = b.dataset.board; mark(); haptic('tick'); return; }
    const x = e.target.closest('[data-p]'); if (x) { st.p = x.dataset.p; drawPick(); haptic('tick'); return; }
    if (e.target.closest('[data-unpick]')) { st.p = ''; drawPick(); return; }
    if (e.target.closest('[data-cancel]')) { if (old) unsent.delete(key); closeSheet(s); return; }
    if (!e.target.closest('[data-save]')) return;
    const fail = (m) => { el.querySelector('[data-err]').textContent = m; haptic('error'); };
    const t = st.t.trim(); const text = st.x.trim();
    if (t.length < 2) { fail('제목을 2자 이상 적어 주세요.'); return; }
    if (text.length < 5) { fail('내용을 5자 이상 적어 주세요.'); return; }
    const bad = blocked(`${t}\n${text}`); if (bad) { fail(bad); return; }
    const nick = old ? old.nick : await needNick();
    if (nick === null) return;
    const saved = old ? store.editPost(old.id, { ...st, t, x: text }) : store.addPost({ ...st, t, x: text, nick }, nick);
    if (saved === 'full') { fail(`글은 ${store.LIMIT.posts}개까지 저장할 수 있어요.`); return; }
    if (!saved) { fail(FAIL); return; }
    unsent.delete(key);
    closeSheet(s); haptic('success'); toast(old ? '글을 고쳤어요' : '글을 올렸어요');
    if (old) done?.(); else nav(`#/talk/${saved.id}`);
  });
}
