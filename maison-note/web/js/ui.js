// UI helpers: escaping, formatting, toast, bottom sheets, dialogs, native bridge.
import { icon } from './icons.js';

const ESC = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
/** Escape any text that is not our own literal markup (user input, data strings). */
export const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ESC[c]);

const nf = new Intl.NumberFormat('ko-KR');
export const won = (n) => `₩${nf.format(n)}`;
export const pad2 = (n) => String(n).padStart(2, '0');
export const ymd = (ts) => { const d = new Date(ts); return `${d.getFullYear()}.${pad2(d.getMonth() + 1)}.${pad2(d.getDate())}`; };
// Stars to the nearest half (4.5 shows four and a half), drawn as an outline row under a clipped
// filled row. The label reads one decimal ("별점 4.3점").
const starRow = (f) => [1, 2, 3, 4, 5].map(() => icon('star', f ? 'f' : '')).join('');
export const stars = (r, cls = '') => {
  const v = Math.round(r * 2) / 2;
  const said = Number.isInteger(r) ? r : r.toFixed(1);
  return `<span class="stars ${cls}" role="img" aria-label="별점 ${said}점 (5점 만점)"><span>${starRow(false)}</span><span class="s-fill" style="width:${v * 20}%">${starRow(true)}</span></span>`;
};

// ------------------------------------------------------------------ native bridge (Android WebView shell)
function post(msg) {
  try { if (window.NativeBridge && typeof window.NativeBridge.postMessage === 'function') window.NativeBridge.postMessage(JSON.stringify(msg)); } catch { /* not in the shell */ }
}
export const isNative = () => !!(window.NativeBridge && typeof window.NativeBridge.postMessage === 'function');
/** Haptic styles understood by the Android shell: tick, light, medium, heavy, success, error. */
export const haptic = (style = 'tick') => post({ type: 'haptic', style });
export const nativeReady = () => post({ type: 'ready' });
export const nativeExit = () => post({ type: 'exit' });
/** Opens an https page outside the app (system browser in the Android shell, a new tab on the web). */
export function openExternal(url) {
  if (!/^https:\/\/[^/\s]+\//.test(url || '')) return;
  if (isNative()) post({ type: 'openUrl', url });
  else window.open(url, '_blank', 'noopener,noreferrer');
}

// ------------------------------------------------------------------ navigation (the router installs itself)
let navImpl = (hash) => { location.hash = hash; };
export const setNav = (fn) => { navImpl = fn; };
/** Navigate inside the app (counts as a forward step: new screens open at the top). */
export const nav = (hash, opts) => navImpl(hash, opts);

// ------------------------------------------------------------------ toast
let toastEl; let toastTimer;
export function toast(text) {
  if (!toastEl) {
    toastEl = document.createElement('div');
    toastEl.className = 'toast';
    toastEl.setAttribute('role', 'status');
    toastEl.setAttribute('aria-live', 'polite');
    document.body.appendChild(toastEl);
  }
  toastEl.textContent = text;
  toastEl.classList.add('on');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toastEl.classList.remove('on'), 2200);
}

// ------------------------------------------------------------------ bottom sheets (stack)
const stack = [];
export const sheetOpen = () => stack.length > 0;

/**
 * Open a sheet. `build(sheet)` fills it and wires events; returns optional cleanup.
 * Options: full (full height), title, foot (html), label (aria).
 */
export function openSheet({ title = '', body = '', foot = '', full = false, cls = '', onClose } = {}) {
  const scrim = document.createElement('div');
  scrim.className = 'scrim';
  const sheet = document.createElement('section');
  sheet.className = `sheet ${full ? 'full' : ''} ${cls}`;
  sheet.setAttribute('role', 'dialog');
  sheet.setAttribute('aria-modal', 'true');
  sheet.setAttribute('aria-label', title);
  sheet.innerHTML = `<div class="sheet-head"><button class="icon-btn" data-close aria-label="닫기">${icon('close')}</button><div class="title">${esc(title)}</div><div></div></div>
    <div class="sheet-body">${body}</div>${foot ? `<div class="sheet-foot">${foot}</div>` : ''}`;
  const prevFocus = document.activeElement;
  // Modal for keyboard and screen readers too: everything behind the sheet (the app, an
  // earlier sheet) becomes inert until this one closes. The toast stays live.
  const inerted = [...document.body.children].filter((el) => !el.inert && !el.classList.contains('toast') && el.tagName !== 'SCRIPT');
  inerted.forEach((el) => { el.inert = true; });
  const entry = { scrim, sheet, onClose, prevFocus, inerted };
  stack.push(entry);
  document.body.append(scrim, sheet);
  document.documentElement.classList.add('locked');
  scrim.addEventListener('click', () => closeSheet(entry));
  sheet.querySelector('[data-close]').addEventListener('click', () => closeSheet(entry));
  requestAnimationFrame(() => { scrim.classList.add('on'); sheet.classList.add('on'); sheet.querySelector('[data-close]').focus({ preventScroll: true }); });
  entry.close = () => closeSheet(entry);
  return entry;
}

export function closeSheet(entry = stack[stack.length - 1]) {
  const i = stack.indexOf(entry);
  if (i < 0) return false;
  stack.splice(i, 1);
  const { scrim, sheet } = entry;
  scrim.classList.remove('on');
  sheet.classList.remove('on');
  const done = () => { scrim.remove(); sheet.remove(); };
  sheet.addEventListener('transitionend', done, { once: true });
  setTimeout(done, 450); // reduced-motion / no transition fallback
  sheet.inert = true; // closing: no more focus or clicks inside it
  entry.inerted.forEach((el) => { el.inert = false; });
  if (!stack.length) document.documentElement.classList.remove('locked');
  try { entry.onClose?.(); } catch { /* ignore */ }
  if (entry.prevFocus && document.contains(entry.prevFocus)) entry.prevFocus.focus({ preventScroll: true });
  return true;
}
export const closeAllSheets = () => { while (stack.length) closeSheet(); };
document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && stack.length) { e.preventDefault(); closeSheet(); } });

/** Small confirm dialog as a sheet. Resolves true/false. */
export function confirmSheet({ title, text, ok = '확인', cancel = '취소', danger = false }) {
  return new Promise((resolve) => {
    let answered = false;
    const s = openSheet({
      title,
      body: `<p class="confirm-text">${esc(text)}</p>`,
      foot: `<button class="btn ghost" data-no>${esc(cancel)}</button><button class="btn ${danger ? 'danger' : 'primary'}" data-yes>${esc(ok)}</button>`,
      onClose: () => { if (!answered) resolve(false); },
    });
    s.sheet.querySelector('[data-no]').addEventListener('click', () => { answered = true; resolve(false); closeSheet(s); });
    s.sheet.querySelector('[data-yes]').addEventListener('click', () => { answered = true; resolve(true); closeSheet(s); });
  });
}
