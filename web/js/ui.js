// Small DOM/UI toolkit shared by all screens.
import { ICONS, ribbon, coinSVG, gemSVG } from './icons.js';
import { sfx } from './audio.js';
import { haptic } from './native.js';
import { save } from './storage.js';

export function h(html) {
  const t = document.createElement('template');
  t.innerHTML = html.trim();
  return t.content.firstElementChild;
}

export function esc(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

/** Attach a tap handler with candy-button feedback (sound + haptic). */
export function onTap(el, fn, { sound = true, vib = 'light' } = {}) {
  el.addEventListener('click', (e) => {
    if (el.disabled) return;
    // a popup that is fading out must not take a second tap (double navigation)
    if (el.closest('.modal-backdrop.closing')) return;
    if (sound) sfx.click();
    if (vib) haptic(vib);
    fn(e);
  });
  return el;
}

// ---------------------------------------------------------------------------
// Modals (stacked; Android back closes the top one)
// ---------------------------------------------------------------------------
const modalStack = [];

export function openModal({ title = '', ribbonColor = 'pink', body = '', closable = true, cls = '', backdropCls = '', onClose = null, beforeInner = '' } = {}) {
  const root = document.getElementById('modal-root');
  const bd = h(`<div class="modal-backdrop ${backdropCls}" role="dialog" aria-modal="true">
      ${beforeInner}
      <div class="modal ${cls}">
        ${title ? `<div class="modal-ribbon">${ribbon(esc(title), ribbonColor)}</div>` : ''}
        ${closable ? `<button class="btn btn-red btn-round small modal-close" aria-label="Close">${ICONS.close}</button>` : ''}
        <div class="modal-inner"></div>
      </div>
    </div>`);
  const inner = bd.querySelector('.modal-inner');
  if (typeof body === 'string') inner.innerHTML = body; else if (body) inner.appendChild(body);
  root.appendChild(bd);
  let closed = false;
  const m = {
    el: bd,
    body: inner,
    closable,
    close(result) {
      if (closed) return;
      closed = true;
      const i = modalStack.indexOf(m);
      if (i >= 0) modalStack.splice(i, 1);
      bd.classList.add('closing');
      setTimeout(() => bd.remove(), 170);
      if (onClose) onClose(result);
    },
  };
  if (closable) {
    onTap(bd.querySelector('.modal-close'), () => m.close());
    bd.addEventListener('pointerdown', (e) => { if (e.target === bd) { m.close(); } });
  }
  modalStack.push(m);
  sfx.pop();
  return m;
}

export function topModal() { return modalStack[modalStack.length - 1] || null; }
export function closeAllModals() { [...modalStack].forEach((m) => m.close()); }

export function confirmModal({ title, text, yes = 'Yes', no = 'Cancel', yesColor = 'red' }) {
  return new Promise((resolve) => {
    const m = openModal({
      title,
      ribbonColor: 'orange',
      body: `<p>${esc(text)}</p><div class="actions-row"><button class="btn btn-blue btn-sm" data-no>${esc(no)}</button><button class="btn btn-${yesColor} btn-sm" data-yes>${esc(yes)}</button></div>`,
      onClose: (r) => resolve(r === true),
    });
    onTap(m.body.querySelector('[data-no]'), () => m.close(false));
    onTap(m.body.querySelector('[data-yes]'), () => m.close(true));
  });
}

/**
 * Scroll el into view inside its own scrolling panel only. (Element.scrollIntoView also scrolls
 * every ancestor, including the fixed, overflow:hidden app frame, which then stays shifted.)
 */
export function scrollWithin(el, { block = 'start', smooth = false } = {}) {
  let sc = el?.parentElement;
  while (sc && sc !== document.body) {
    const oy = getComputedStyle(sc).overflowY;
    if ((oy === 'auto' || oy === 'scroll') && sc.scrollHeight > sc.clientHeight) break;
    sc = sc.parentElement;
  }
  if (!sc || sc === document.body) return;
  const er = el.getBoundingClientRect();
  const sr = sc.getBoundingClientRect();
  let top = sc.scrollTop + er.top - sr.top;
  if (block === 'center') top -= (sr.height - er.height) / 2;
  sc.scrollTo({ top: Math.max(0, top), behavior: smooth ? 'smooth' : 'auto' });
}

// ---------------------------------------------------------------------------
// Toast
// ---------------------------------------------------------------------------
export function toast(text) {
  const root = document.getElementById('toast-root');
  while (root.children.length > 1) root.firstElementChild.remove();
  const t = h(`<div class="toast">${esc(text)}</div>`);
  root.appendChild(t);
  setTimeout(() => t.remove(), 2300);
}

// ---------------------------------------------------------------------------
// Currency pills (HUD): gold + gems
// ---------------------------------------------------------------------------
const pills = new Set();

/** kind: 'coins' | 'gems' */
export function coinPill(onPlus, kind = 'coins') {
  const gem = kind === 'gems';
  const el = h(`<div class="pill ${gem ? 'pill-gem' : ''}" aria-label="${gem ? 'Gems' : 'Gold'}">
      ${gem ? gemSVG('pill-ico') : coinSVG('pill-ico')}
      <span class="num">${fmt(save[kind])}</span>
      <button class="btn btn-green pill-plus" aria-label="${gem ? 'Get gems' : 'Get gold'}">${ICONS.plus}</button>
    </div>`);
  el.dataset.kind = kind;
  el._v = save[kind];
  onTap(el.querySelector('.pill-plus'), onPlus);
  pills.add(el);
  return el;
}

/** Gold + gem pills side by side. */
export function walletBar(onPlus) {
  const w = h('<div class="wallet"></div>');
  w.append(coinPill(() => onPlus('gold'), 'coins'), coinPill(() => onPlus('gems'), 'gems'));
  return w;
}

export const fmt = (v) => (v >= 100000 ? `${Math.floor(v / 1000)}K` : String(v));

export function refreshCoins(animate = false) {
  for (const p of [...pills]) {
    if (!p.isConnected) { pills.delete(p); continue; }
    const v = save[p.dataset.kind];
    if (p._v === v) continue;
    p._v = v;
    p.querySelector('.num').textContent = fmt(v);
    if (animate) { p.classList.remove('bump'); void p.offsetWidth; p.classList.add('bump'); }
  }
}

/** Animate a number counting up inside an element. */
export function countUp(el, from, to, ms = 700, onStep) {
  const t0 = performance.now();
  return new Promise((resolve) => {
    const step = (now) => {
      const k = Math.min(1, (now - t0) / ms);
      const e = 1 - Math.pow(1 - k, 3);
      const v = Math.round(from + (to - from) * e);
      el.textContent = v;
      if (onStep) onStep(v);
      if (k < 1) requestAnimationFrame(step); else resolve();
    };
    requestAnimationFrame(step);
  });
}

export const wait = (ms) => new Promise((r) => setTimeout(r, ms));
