// App bootstrap + tiny stack router.
import { fx } from './fx.js';
import { unlockAudio, suspendAudio, resumeAudio } from './audio.js';
import { save, persist } from './storage.js';
import { power } from './engine/power.js';
import { notifyReady } from './native.js';
import { topModal, closeAllModals } from './ui.js';
import { createHomeScreen } from './screens/home.js';
import { createLevelsScreen } from './screens/levels.js';
import { createGameScreen } from './screens/game.js';
import { createPhotoScreen, createCropScreen } from './screens/photo.js';
import { createDecorateScreen } from './screens/decorate.js';
import { createGalleryScreen } from './screens/gallery.js';

const FACTORIES = {
  home: createHomeScreen,
  levels: createLevelsScreen,
  game: createGameScreen,
  photo: createPhotoScreen,
  crop: createCropScreen,
  decorate: createDecorateScreen,
  gallery: createGalleryScreen,
};

const container = document.getElementById('screens');
// The app frame is fixed and never scrolls; undo any programmatic scroll (e.g. a focus jump).
const appEl = document.getElementById('app');
appEl.addEventListener('scroll', () => { if (appEl.scrollTop || appEl.scrollLeft) appEl.scrollTo(0, 0); });
const stack = []; // { name, params, screen }

function mountTop() {
  power.poke();
  const top = stack[stack.length - 1];
  top.screen = FACTORIES[top.name]();
  top.screen.mount(container, top.params, nav);
}

function unmountTop() {
  const top = stack[stack.length - 1];
  if (top?.screen) {
    try { top.screen.unmount(); } catch (e) { console.error(e); }
    top.screen = null;
  }
}

export const nav = {
  /** replace: swap the top screen; popTo: drop screens above the named one first. */
  go(name, params = {}, { replace = false, popTo = '' } = {}) {
    closeAllModals();
    unmountTop();
    if (replace) stack.pop();
    if (popTo) while (stack.length > 1 && stack[stack.length - 1].name !== popTo) stack.pop();
    stack.push({ name, params, screen: null });
    mountTop();
  },
  back() {
    closeAllModals();
    if (stack.length <= 1) return false;
    unmountTop();
    stack.pop();
    mountTop();
    return true;
  },
  home() {
    closeAllModals();
    unmountTop();
    stack.length = 0;
    stack.push({ name: 'home', params: {}, screen: null });
    mountTop();
  },
  current() { return stack[stack.length - 1]; },
};

// ---- Android shell hooks -------------------------------------------------
window.__onAndroidBack = () => {
  try {
    const top = nav.current();
    if (top?.screen?.onBack && top.screen.onBack()) return true;
    const m = topModal();
    if (m) { if (m.closable) m.close(); return true; }
    return nav.back();
  } catch (e) {
    console.error(e);
    return false;
  }
};
function pauseAll() {
  try { nav.current()?.screen?.onPause?.(); } catch (e) { console.error(e); }
  persist(true);
  suspendAudio();
}
window.__onAndroidPause = pauseAll;
window.__onAndroidResume = () => resumeAudio();
document.addEventListener('visibilitychange', () => { if (document.hidden) pauseAll(); else resumeAudio(); });
window.addEventListener('pagehide', () => persist(true));

// ---- global input hygiene ------------------------------------------------
document.addEventListener('pointerdown', unlockAudio, { capture: true, passive: true });
document.addEventListener('contextmenu', (e) => e.preventDefault());
document.addEventListener('gesturestart', (e) => e.preventDefault());
document.addEventListener('dragstart', (e) => e.preventDefault());
window.addEventListener('resize', () => fx.resize());

window.addEventListener('error', (e) => console.error('[jigsaw-joy]', e.message));
window.addEventListener('unhandledrejection', (e) => console.error('[jigsaw-joy]', e.reason));

// ---- boot ----------------------------------------------------------------
async function boot() {
  power.setSaver(save.settings.saver);
  fx.attach(document.getElementById('fx'));
  try {
    await Promise.race([
      Promise.all([document.fonts.load('40px Lilita'), document.fonts.load('600 16px Fredoka')]),
      new Promise((r) => setTimeout(r, 1500)),
    ]);
  } catch { /* ignore */ }
  nav.home();
  const b = document.getElementById('boot');
  b.classList.add('hide');
  setTimeout(() => b.remove(), 400);
  notifyReady();
}

boot();
