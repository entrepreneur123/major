// Local persistence. Everything stays on the device (localStorage + IndexedDB).
// Save data is validated on load so a corrupted/edited save can never crash the game.

const KEY = 'jj.save.v1';
const MAX_STAGE = 200;

export const PHOTO_GRIDS = [5, 7, 10, 15];

const DEFAULTS = Object.freeze({
  v: 2,
  coins: 1000,          // enough for the first photo puzzle
  gems: 50,
  hints: 3,
  unlocked: 1,
  stars: {},
  settings: { sound: true, haptics: true, saver: false },
  stageProgress: {},    // stage -> in-progress run (resume exactly where you left off)
  photoProgress: {},    // photoId -> in-progress run
  galleryProgress: {},  // free gallery picture id -> in-progress run (with its grid)
  galleryStars: {},     // gallery id -> { grid: best stars }
  last: null,           // { kind:'stage', stage } | { kind:'photo', id }
  owned: { styles: ['original', 'vivid'], magics: ['none'] },
  attend: { count: 0, last: '' },
  lastBonus: 0,
  tutorialDone: false,
  seenPhotos: false,
  pass: { until: 0 },   // Puzzle Pass subscription (ms timestamp it runs until)
  spreadTrials: 0,      // free Spread tries used
  photoTickets: 1,      // free photo puzzles left (a new player's first one is free)
  peek: { open: false, big: false, x: 1, y: 0 }, // floating reference picture (x/y: 0..1 of the free space)
});

const clone = (o) => JSON.parse(JSON.stringify(o));
const int = (v, lo, hi, d) => (Number.isFinite(v) ? Math.min(hi, Math.max(lo, Math.floor(v))) : d);
const bool = (v, d) => (typeof v === 'boolean' ? v : d);

const num = (v, lo, hi) => (typeof v === 'number' && Number.isFinite(v) && v >= lo && v <= hi);

function sanitizeRun(p, maxPieces) {
  const placed = [...new Set(Array.isArray(p.placed) ? p.placed.filter((i) => Number.isInteger(i) && i >= 0 && i < maxPieces) : [])];
  // pieces parked on the board: [id, u, v] with u, v the piece centre in cell units
  const grid = Math.round(Math.sqrt(maxPieces));
  const seen = new Set(placed);
  const loose = [];
  if (Array.isArray(p.loose)) {
    for (const e of p.loose.slice(0, maxPieces)) {
      if (!Array.isArray(e) || e.length !== 3) continue;
      const [id, u, v] = e;
      if (!Number.isInteger(id) || id < 0 || id >= maxPieces || seen.has(id) || !num(u, 0, grid) || !num(v, 0, grid)) continue;
      seen.add(id);
      loose.push([id, Math.round(u * 100) / 100, Math.round(v * 100) / 100]);
    }
  }
  return {
    seed: int(p.seed, 1, 2 ** 31 - 1, 1),
    placed,
    loose,
    hintsUsed: int(p.hintsUsed, 0, 9999, 0),
    t: int(p.t, 0, 8.64e15, 0),
  };
}

const MAX_RUNS = 20;
/** Keep only the most recently touched runs so the save never grows without bound. */
export function pruneRuns(map) {
  const keys = Object.keys(map);
  if (keys.length <= MAX_RUNS) return;
  keys.sort((a, b) => (map[b].t || 0) - (map[a].t || 0)).slice(MAX_RUNS).forEach((k) => { delete map[k]; });
}

const ID_RE = /^[a-z0-9]{4,40}$/;
const strList = (v, d) => (Array.isArray(v) ? [...new Set(v.filter((x) => typeof x === 'string' && /^[a-z]{2,20}$/.test(x)))] : d);

function sanitize(d) {
  const out = clone(DEFAULTS);
  if (!d || typeof d !== 'object') return out;
  out.coins = int(d.coins, 0, 9_999_999, DEFAULTS.coins);
  out.gems = int(d.gems, 0, 9_999_999, DEFAULTS.gems);
  out.hints = int(d.hints, 0, 999, DEFAULTS.hints);
  out.unlocked = int(d.unlocked, 1, MAX_STAGE, 1);
  if (d.stars && typeof d.stars === 'object') {
    for (const [k, v] of Object.entries(d.stars)) {
      const s = int(Number(k), 1, MAX_STAGE, 0);
      if (s) out.stars[s] = int(v, 0, 3, 0);
    }
  }
  const st = d.settings || {};
  out.settings.sound = bool(st.sound, true);
  out.settings.haptics = bool(st.haptics, true);
  out.settings.saver = bool(st.saver, false);
  const sp = d.stageProgress && typeof d.stageProgress === 'object' ? d.stageProgress : {};
  for (const [k, p] of Object.entries(sp).slice(0, 60)) {
    const st = int(Number(k), 1, MAX_STAGE, 0);
    if (st && p && typeof p === 'object') out.stageProgress[st] = sanitizeRun(p, 400);
  }
  // v1 kept a single in-progress stage
  if (d.inprogress && typeof d.inprogress === 'object') {
    const st = int(d.inprogress.stage, 1, MAX_STAGE, 0);
    if (st && !out.stageProgress[st]) out.stageProgress[st] = sanitizeRun(d.inprogress, 400);
  }
  pruneRuns(out.stageProgress);
  if (d.photoProgress && typeof d.photoProgress === 'object') {
    for (const [id, p] of Object.entries(d.photoProgress).slice(0, 60)) {
      if (!ID_RE.test(id) || !p || typeof p !== 'object') continue;
      const grid = PHOTO_GRIDS.includes(p.grid) ? p.grid : 0;
      if (grid) out.photoProgress[id] = { grid, ...sanitizeRun(p, grid * grid) };
    }
    pruneRuns(out.photoProgress);
  }
  const GID = /^g\d{2,3}$/;
  if (d.galleryProgress && typeof d.galleryProgress === 'object') {
    for (const [id, p] of Object.entries(d.galleryProgress).slice(0, 60)) {
      if (!GID.test(id) || !p || typeof p !== 'object') continue;
      const grid = PHOTO_GRIDS.includes(p.grid) ? p.grid : 0;
      if (grid) out.galleryProgress[id] = { grid, ...sanitizeRun(p, grid * grid) };
    }
    pruneRuns(out.galleryProgress);
  }
  if (d.galleryStars && typeof d.galleryStars === 'object') {
    for (const [id, m] of Object.entries(d.galleryStars).slice(0, 500)) {
      if (!GID.test(id) || !m || typeof m !== 'object') continue;
      const best = {};
      for (const g of PHOTO_GRIDS) { const v = int(m[g], 0, 3, 0); if (v) best[g] = v; }
      if (Object.keys(best).length) out.galleryStars[id] = best;
    }
  }
  const l = d.last;
  if (l && l.kind === 'stage' && int(l.stage, 1, MAX_STAGE, 0)) out.last = { kind: 'stage', stage: int(l.stage, 1, MAX_STAGE, 1) };
  else if (l && l.kind === 'photo' && typeof l.id === 'string' && ID_RE.test(l.id)) out.last = { kind: 'photo', id: l.id };
  else if (l && l.kind === 'gallery' && typeof l.id === 'string' && GID.test(l.id)) out.last = { kind: 'gallery', id: l.id };
  const ow = d.owned || {};
  out.owned.styles = [...new Set([...DEFAULTS.owned.styles, ...strList(ow.styles, [])])];
  out.owned.magics = [...new Set([...DEFAULTS.owned.magics, ...strList(ow.magics, [])])];
  const at = d.attend || {};
  out.attend.count = int(at.count, 0, 30, 0);
  out.attend.last = typeof at.last === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(at.last) ? at.last : '';
  out.lastBonus = int(d.lastBonus, 0, 8.64e15, 0);
  out.tutorialDone = bool(d.tutorialDone, false);
  out.seenPhotos = bool(d.seenPhotos, false);
  out.pass.until = int(d.pass?.until, 0, 8.64e15, 0);
  out.spreadTrials = int(d.spreadTrials, 0, 99, 0);
  out.photoTickets = int(d.photoTickets, 0, 99, DEFAULTS.photoTickets);
  const pk = d.peek || {};
  out.peek = { open: bool(pk.open, false), big: bool(pk.big, false), x: num(pk.x, 0, 1) ? pk.x : 1, y: num(pk.y, 0, 1) ? pk.y : 0 };
  return out;
}

function load() {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) return clone(DEFAULTS);
    return sanitize(JSON.parse(raw));
  } catch {
    return clone(DEFAULTS);
  }
}

export const save = load();

let pending = 0;
export function persist(immediate = false) {
  const write = () => {
    pending = 0;
    try { localStorage.setItem(KEY, JSON.stringify(save)); } catch { /* storage full / disabled: keep playing */ }
  };
  if (immediate) { if (pending) clearTimeout(pending); write(); return; }
  if (!pending) pending = setTimeout(write, 250);
}

export function resetProgress() {
  // progress goes; settings and anything the player paid for stay
  const keep = { settings: clone(save.settings), gems: save.gems, owned: clone(save.owned), pass: clone(save.pass), spreadTrials: save.spreadTrials, photoTickets: save.photoTickets, peek: clone(save.peek) };
  Object.assign(save, clone(DEFAULTS), keep);
  persist(true);
}

export function passActive(now = Date.now()) {
  return save.pass.until > now;
}

export function totalStars() {
  return Object.values(save.stars).reduce((a, b) => a + b, 0);
}

// ---------------------------------------------------------------------------
// IndexedDB: the player's own photo puzzles (never uploaded anywhere)
// ---------------------------------------------------------------------------
const DB_NAME = 'jj-db';
const STORE = 'photos';
export const MAX_PHOTOS = 30; // paid for with gold, so never evicted silently: the player deletes
let dbp = null;

function db() {
  if (dbp) return dbp;
  dbp = new Promise((resolve, reject) => {
    if (!('indexedDB' in window)) { reject(new Error('no-idb')); return; }
    const req = indexedDB.open(DB_NAME, 1);
    req.onupgradeneeded = () => {
      const d = req.result;
      if (!d.objectStoreNames.contains(STORE)) d.createObjectStore(STORE, { keyPath: 'id' });
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
  dbp.catch(() => { dbp = null; });
  return dbp;
}

function tx(mode, fn) {
  return db().then((d) => new Promise((resolve, reject) => {
    const t = d.transaction(STORE, mode);
    const s = t.objectStore(STORE);
    let result;
    Promise.resolve(fn(s, (r) => { result = r; })).catch(reject);
    t.oncomplete = () => resolve(result);
    t.onerror = () => reject(t.error);
    t.onabort = () => reject(t.error);
  }));
}

export async function listPhotos() {
  try {
    const all = await tx('readonly', (s, done) => {
      const r = s.getAll();
      r.onsuccess = () => done(r.result || []);
    });
    return (all || []).filter((p) => p && p.blob instanceof Blob).sort((a, b) => b.created - a.created);
  } catch {
    return [];
  }
}

export async function getPhoto(id) {
  try {
    const r = await tx('readonly', (s, done) => { const q = s.get(id); q.onsuccess = () => done(q.result || null); });
    return r && r.blob instanceof Blob ? r : null;
  } catch {
    return null;
  }
}

/** blob: the cropped original; view: the styled picture the puzzle uses (null = original). */
export async function addPhoto(blob, { style = 'original', magic = 'none', view = null } = {}) {
  const entry = { id: `p${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`, blob, view, created: Date.now(), grid: 5, stars: {}, style, magic };
  await tx('readwrite', (s) => { s.put(entry); });
  return entry;
}

export async function updatePhoto(id, patch) {
  try {
    await tx('readwrite', (s) => {
      const r = s.get(id);
      r.onsuccess = () => { if (r.result) s.put({ ...r.result, ...patch }); };
    });
  } catch { /* ignore */ }
}

export async function deletePhoto(id) {
  try { await tx('readwrite', (s) => { s.delete(id); }); } catch { /* ignore */ }
  delete save.photoProgress[id];
  if (save.last?.kind === 'photo' && save.last.id === id) save.last = null;
  persist();
}

/** Local calendar day, used for the daily check-in. */
export function todayKey(d = new Date()) {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}
