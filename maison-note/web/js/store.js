// Local persistence (localStorage). Everything the user creates lives on the device only.
// Shape is validated on load so a corrupted or hand-edited value can never break rendering.
// Every change is applied to a copy and kept only if it was written to storage, so a failed save
// (storage full, private mode) never leaves the screen showing something that is not stored.
import { PRODUCTS, onGrow } from './data.js';

// Ids of products in this build. Saved ids of products a later update removes stay in storage
// (in case they come back) but are never listed or counted.
// Until all items have arrived (data.js, onGrow) every saved id counts as known.
const KNOWN = new Set(PRODUCTS.map((p) => p.id)); let all = false;
onGrow((late) => { for (const p of late) KNOWN.add(p.id); all = true; });
const known = (id) => !all || KNOWN.has(id);
const TS_MIN = Date.UTC(2024, 0, 1);

const KEY = 'mn.v1';
const LIMITS = { wish: 300, brands: 200, recent: 10, seen: 30, textMax: 500, nickMax: 12, commentsPerItem: 100, titleMax: 60, postMax: 1500, posts: 100, replies: 100, replyMax: 300 };

const fresh = () => ({ v: 1, wish: [], at: {}, brands: [], comments: {}, likes: {}, reports: {}, nick: '', recent: [], seen: [], list: 'grid', pop: '', posts: [], replies: {}, votes: {}, lang: '' });

const isStr = (x) => typeof x === 'string';
const amount = (n) => (Number.isFinite(n) && n > 0 && n < 1e12 ? n : 0);
/** List price of an item when it got its heart: { n: amount, c: currency, d: day, k: the changed amount the reader has already seen }. */
const cleanAt = (x) => (x && amount(x.n) && /^[A-Z]{3}$/.test(x.c) && /^\d{4}-\d\d-\d\d$/.test(x.d) ? { n: x.n, c: x.c, d: x.d, ...(amount(x.k) ? { k: x.k } : {}) } : null);
const strArr = (a, max) => (Array.isArray(a) ? a.filter(isStr).slice(0, max) : []);
const clampInt = (n, lo, hi) => (Number.isInteger(n) && n >= lo && n <= hi ? n : null);

function cleanComment(c) {
  if (!c || !isStr(c.id) || !isStr(c.text)) return null;
  const r = clampInt(c.r, 1, 5);
  const crit = c.crit || {};
  const d = clampInt(crit.d, 1, 5); const u = clampInt(crit.u, 1, 5); const v = clampInt(crit.v, 1, 5);
  if (!r || !d || !u || !v) return null;
  return {
    id: c.id.slice(0, 40), nick: isStr(c.nick) ? c.nick.slice(0, LIMITS.nickMax) : '', own: c.own === 'own' ? 'own' : 'want',
    r, crit: { d, u, v }, text: c.text.slice(0, LIMITS.textMax), ts: Number.isFinite(c.ts) && c.ts >= TS_MIN && c.ts <= Date.now() + 864e5 ? c.ts : Date.now(), mine: true,
  };
}

const stamp = (ts) => (Number.isFinite(ts) && ts >= TS_MIN && ts <= Date.now() + 864e5 ? ts : Date.now());
const cleanPost = (x) => (x && isStr(x.id) && isStr(x.t) && isStr(x.x) && x.t.trim() ? { id: x.id.slice(0, 40), board: isStr(x.board) ? x.board.slice(0, 12) : 'free', t: x.t.slice(0, LIMITS.titleMax), x: x.x.slice(0, LIMITS.postMax), p: isStr(x.p) ? x.p.slice(0, 80) : '', nick: isStr(x.nick) ? x.nick.slice(0, LIMITS.nickMax) : '', ts: stamp(x.ts), mine: true } : null);
const cleanReply = (x) => (x && isStr(x.id) && isStr(x.x) && x.x.trim() ? { id: x.id.slice(0, 40), x: x.x.slice(0, LIMITS.replyMax), nick: isStr(x.nick) ? x.nick.slice(0, LIMITS.nickMax) : '', ts: stamp(x.ts), mine: true } : null);
export const LANGS = ['ko', 'en', 'ja', 'zh'];

function sanitize(raw) {
  const s = fresh();
  if (!raw || typeof raw !== 'object') return s;
  s.wish = [...new Set(strArr(raw.wish, LIMITS.wish))];
  if (raw.at && typeof raw.at === 'object') for (const [id, v] of Object.entries(raw.at)) { const x = s.wish.includes(id) && cleanAt(v); if (x) s.at[id] = x; }
  s.brands = [...new Set(strArr(raw.brands, LIMITS.brands))].map((id) => id.slice(0, 60));
  s.recent = strArr(raw.recent, LIMITS.recent).map((q) => q.slice(0, 40));
  s.seen = [...new Set(strArr(raw.seen, LIMITS.seen))];
  s.list = raw.list === 'list' ? 'list' : 'grid';
  s.pop = /^\d{4}-\d\d-\d\d$/.test(raw.pop) ? raw.pop : '';
  s.nick = isStr(raw.nick) ? raw.nick.slice(0, LIMITS.nickMax) : '';
  if (raw.comments && typeof raw.comments === 'object') {
    for (const [pid, list] of Object.entries(raw.comments)) {
      if (!Array.isArray(list) || pid.length > 80) continue;
      const ok = list.map(cleanComment).filter(Boolean).slice(0, LIMITS.commentsPerItem);
      if (ok.length) s.comments[pid] = ok;
    }
  }
  s.posts = Array.isArray(raw.posts) ? raw.posts.map(cleanPost).filter(Boolean).slice(0, LIMITS.posts) : [];
  if (raw.replies && typeof raw.replies === 'object') {
    for (const [id, list] of Object.entries(raw.replies)) {
      const ok = Array.isArray(list) && id.length <= 80 ? list.map(cleanReply).filter(Boolean).slice(0, LIMITS.replies) : [];
      if (ok.length) s.replies[id] = ok;
    }
  }
  if (raw.votes && typeof raw.votes === 'object') for (const [id, v] of Object.entries(raw.votes)) if (id.length <= 80 && clampInt(v, 0, 9) !== null) s.votes[id] = v;
  s.lang = LANGS.includes(raw.lang) ? raw.lang : '';
  for (const k of ['likes', 'reports']) {
    if (raw[k] && typeof raw[k] === 'object') for (const [id, on] of Object.entries(raw[k])) if (on === true) s[k][id] = true;
  }
  return s;
}

function load() {
  try {
    const raw = localStorage.getItem(KEY);
    return raw ? sanitize(JSON.parse(raw)) : fresh();
  } catch {
    return fresh();
  }
}

let state = load();
const subs = new Set();
const tell = () => subs.forEach((fn) => { try { fn(); } catch { /* a broken listener must not block others */ } });
// The website can be open in several tabs. What another tab saved is taken over at once, so that the next change made
// here is added to it instead of writing over it.
const takeOver = () => { state = load(); tell(); };
window.addEventListener('storage', (e) => { if (e.key === KEY || e.key === null) takeOver(); });
window.addEventListener('pageshow', (e) => { if (e.persisted) takeOver(); });

// Writes `next` and, only if that worked, makes it the current state and notifies subscribers.
function commit(next) {
  try {
    localStorage.setItem(KEY, JSON.stringify(next));
  } catch {
    return false;
  }
  state = next;
  tell();
  return true;
}
const edit = (patch) => commit({ ...state, ...patch });

export const LIMIT = LIMITS;
export const subscribe = (fn) => { subs.add(fn); return () => subs.delete(fn); };

// ---- hearts: items and brands (most recent first)
export const isWished = (id) => state.wish.includes(id);
export const wishIds = () => state.wish.filter(known);
export const wishCount = () => state.wish.filter(known).length;
/** pos: where it stood before, when a heart is given back. */
const put = (l, id, pos) => [...l.slice(0, pos), id, ...l.slice(pos)];
/**
 * at: the list price now ({ n, c, d }), kept with the heart so that a later change can be told. Returns the new state
 * (true = has a heart), 'full' if there is no room, or null if it could not be saved.
 */
export function toggleWish(id, at = null, pos = 0) {
  const on = !isWished(id);
  if (on && state.wish.length >= LIMITS.wish) return 'full';
  const wish = on ? put(state.wish, id, pos) : state.wish.filter((x) => x !== id);
  const map = { ...state.at }; delete map[id];
  const x = on && cleanAt(at); if (x) map[id] = x;
  return edit({ wish, at: map }) ? on : null;
}
/** What the list price was when the item got its heart, or null. */
export const wishedAt = (id) => state.at[id] || null;
/** For hearts without a price (given in an earlier version, or before we knew one): [[id, { n, c, d }]]. */
export function notePrices(list) {
  const map = { ...state.at }; let n = 0;
  for (const [id, at] of list) { const x = isWished(id) && !map[id] && cleanAt(at); if (x) { map[id] = x; n += 1; } }
  return n ? edit({ at: map }) : true;
}
/** The reader has seen these prices: [[id, amount]]. */
export function sawPrices(list) {
  const map = { ...state.at }; let n = 0;
  for (const [id, now] of list) if (map[id] && map[id].k !== now) { map[id] = { ...map[id], k: now }; n += 1; }
  return n ? edit({ at: map }) : true;
}
export const isLoved = (id) => state.brands.includes(id);
export const lovedIds = () => state.brands.slice();
/** Heart of a brand: returns like toggleWish. */
export function toggleLove(id, pos = 0) {
  const on = !isLoved(id);
  if (on && state.brands.length >= LIMITS.brands) return 'full';
  return edit({ brands: on ? put(state.brands, id, pos) : state.brands.filter((x) => x !== id) }) ? on : null;
}

// ---- recently viewed
export const seenIds = () => state.seen.filter(known);
export function markSeen(id) {
  if (state.seen[0] === id) return true;
  return edit({ seen: [id, ...state.seen.filter((x) => x !== id)].slice(0, LIMITS.seen) });
}

// ---- recent searches
export const recentSearches = () => state.recent.slice();
export function addRecent(q) {
  const t = q.trim().slice(0, 40);
  if (!t) return false;
  return edit({ recent: [t, ...state.recent.filter((x) => x !== t)].slice(0, LIMITS.recent) });
}
export const removeRecent = (q) => edit({ recent: state.recent.filter((x) => x !== q) });
export const clearRecent = () => edit({ recent: [] });

// ---- how product lists are shown: 'grid' (photos) or 'list' (dense rows)
export const listMode = () => state.list;
export const setListMode = (m) => edit({ list: m === 'list' ? 'list' : 'grid' });

// ---- pop-up ad: last day it was shown, or a later day while the reader has asked for a break
export const popupDay = () => state.pop;
export const setPopupDay = (d) => edit({ pop: d });

// ---- nickname
export const nick = () => state.nick;
/** Returns false if it could not be saved. */
export const setNick = (n) => edit({ nick: String(n || '').trim().slice(0, LIMITS.nickMax) });

// ---- reviews written on this device
export const myComments = (pid) => (state.comments[pid] || []).slice();
export const allMyComments = () => Object.entries(state.comments)
  .filter(([pid]) => known(pid))
  .flatMap(([pid, list]) => list.map((c) => ({ ...c, pid })));
/** Saves a review (and the nickname, if given) in one write. Returns the review, or null. */
export function addComment(pid, data, newNick) {
  const c = cleanComment({ ...data, id: 'u' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), ts: Date.now() });
  if (!c) return null;
  const patch = { comments: { ...state.comments, [pid]: [c, ...(state.comments[pid] || [])].slice(0, LIMITS.commentsPerItem) } };
  if (newNick !== undefined) patch.nick = String(newNick).trim().slice(0, LIMITS.nickMax);
  return edit(patch) ? c : null;
}
/** Changes a review that is already saved: same place, same id. Returns the review, or null. */
export function editComment(pid, cid, data) {
  const list = state.comments[pid] || [];
  const old = list.find((c) => c.id === cid);
  const c = old && cleanComment({ ...old, ...data, id: cid, nick: old.nick, ts: old.ts });
  return c && edit({ comments: { ...state.comments, [pid]: list.map((x) => (x.id === cid ? c : x)) } }) ? c : null;
}
export function deleteComment(pid, cid) {
  const comments = { ...state.comments };
  const list = (comments[pid] || []).filter((c) => c.id !== cid);
  if (list.length) comments[pid] = list; else delete comments[pid];
  const likes = { ...state.likes };
  delete likes[cid];
  return edit({ comments, likes });
}

// ---- likes & reports (per review id)
export const isLiked = (cid) => state.likes[cid] === true;
/** Returns the new state, or null if it could not be saved. */
export function toggleLike(cid) {
  const likes = { ...state.likes };
  const on = !likes[cid];
  if (on) likes[cid] = true; else delete likes[cid];
  return edit({ likes }) ? on : null;
}
export const isReported = (cid) => state.reports[cid] === true;
export const report = (cid) => edit({ reports: { ...state.reports, [cid]: true } });
export function unreport(cid) {
  const reports = { ...state.reports };
  delete reports[cid];
  return edit({ reports });
}

// ---- community on this device: posts, replies (to any thread) and votes
const uid = () => `u${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`;
export const myPosts = () => state.posts.slice();
/** Saves a post (and the nickname, if given) in one write. Returns the post, 'full', or null. */
export function addPost(data, newNick) {
  if (state.posts.length >= LIMITS.posts) return 'full';
  const x = cleanPost({ ...data, id: uid(), ts: Date.now() });
  if (!x) return null;
  const patch = { posts: [x, ...state.posts] };
  if (newNick !== undefined) patch.nick = String(newNick).trim().slice(0, LIMITS.nickMax);
  return edit(patch) ? x : null;
}
export function editPost(id, data) {
  const old = state.posts.find((x) => x.id === id);
  const x = old && cleanPost({ ...old, ...data, id, ts: old.ts, nick: old.nick });
  return x && edit({ posts: state.posts.map((y) => (y.id === id ? x : y)) }) ? x : null;
}
/** Removes a post together with the replies under it. */
export function deletePost(id) {
  const replies = { ...state.replies }; delete replies[id];
  return edit({ posts: state.posts.filter((x) => x.id !== id), replies });
}
export const myReplies = (thread) => (state.replies[thread] || []).slice();
export function addReply(thread, data, newNick) {
  const x = cleanReply({ ...data, id: uid(), ts: Date.now() });
  const list = state.replies[thread] || [];
  if (!x || list.length >= LIMITS.replies) return null;
  const patch = { replies: { ...state.replies, [thread]: [...list, x] } };
  if (newNick !== undefined) patch.nick = String(newNick).trim().slice(0, LIMITS.nickMax);
  return edit(patch) ? x : null;
}
export function deleteReply(thread, id) {
  const replies = { ...state.replies };
  const list = (replies[thread] || []).filter((x) => x.id !== id);
  if (list.length) replies[thread] = list; else delete replies[thread];
  return edit({ replies });
}
export const voteOf = (id) => (state.votes[id] ?? null);
/** Chooses an option; choosing it again takes the vote back. Returns the option, -1 (taken back) or null (not saved). */
export function vote(id, i) {
  const votes = { ...state.votes };
  const off = votes[id] === i;
  if (off) delete votes[id]; else votes[id] = i;
  return edit({ votes }) ? (off ? -1 : i) : null;
}

// ---- language of the app ('' = follow the device)
export const lang = () => state.lang;
export const setLang = (l) => edit({ lang: LANGS.includes(l) ? l : '' });

// ---- everything
export const resetAll = () => commit({ ...fresh(), lang: state.lang });
export const usage = () => ({ wish: wishCount(), brands: state.brands.length, posts: state.posts.length, comments: allMyComments().length, seen: seenIds().length });
