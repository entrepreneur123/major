// Local persistence (localStorage). Everything the user creates lives on the device only.
// Shape is validated on load so a corrupted or hand-edited value can never break rendering.
// Every change is applied to a copy and kept only if it was written to storage, so a failed save
// (storage full, private mode) never leaves the screen showing something that is not stored.
import { PRODUCTS } from './data.js';

// Ids of products in this build. Saved ids of products a later update removes stay in storage
// (in case they come back) but are never listed or counted.
const KNOWN = new Set(PRODUCTS.map((p) => p.id));
const known = (id) => KNOWN.has(id);
const TS_MIN = Date.UTC(2024, 0, 1);

const KEY = 'mn.v1';
const LIMITS = { wish: 300, recent: 10, seen: 30, textMax: 500, nickMax: 12, commentsPerItem: 100 };

const fresh = () => ({ v: 1, wish: [], comments: {}, likes: {}, reports: {}, nick: '', recent: [], seen: [], list: 'grid', pop: '' });

const isStr = (x) => typeof x === 'string';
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

function sanitize(raw) {
  const s = fresh();
  if (!raw || typeof raw !== 'object') return s;
  s.wish = [...new Set(strArr(raw.wish, LIMITS.wish))];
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

// Writes `next` and, only if that worked, makes it the current state and notifies subscribers.
function commit(next) {
  try {
    localStorage.setItem(KEY, JSON.stringify(next));
  } catch {
    return false;
  }
  state = next;
  subs.forEach((fn) => { try { fn(); } catch { /* a broken listener must not block others */ } });
  return true;
}
const edit = (patch) => commit({ ...state, ...patch });

export const LIMIT = LIMITS;
export const subscribe = (fn) => { subs.add(fn); return () => subs.delete(fn); };

// ---- wish list (most recent first)
export const isWished = (id) => state.wish.includes(id);
export const wishIds = () => state.wish.filter(known);
export const wishCount = () => state.wish.filter(known).length;
/** Returns the new state (true = in the list), 'full' if there is no room, or null if it could not be saved. */
export function toggleWish(id) {
  const on = !isWished(id);
  if (on && state.wish.length >= LIMITS.wish) return 'full';
  const wish = on ? [id, ...state.wish] : state.wish.filter((x) => x !== id);
  return edit({ wish }) ? on : null;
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

// ---- everything
export const resetAll = () => commit(fresh());
export const usage = () => ({ wish: wishCount(), comments: allMyComments().length, seen: seenIds().length });
