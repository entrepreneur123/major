// "My Photos": the player's own photo puzzles (gallery), adding a new one
// (1000 gold), and the crop step. Everything stays on the device.
import { ICONS, ribbon, starSVG, coinSVG, cameraHeroSVG } from '../icons.js';
import { h, esc, onTap, openModal, confirmModal, toast, walletBar } from '../ui.js';
import { save, persist, listPhotos, deletePhoto, PHOTO_GRIDS, MAX_PHOTOS } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { PHOTO_COST } from '../levels.js';
import { openShop } from './shop.js';

const MAX_FILE_BYTES = 60 * 1024 * 1024;
const WORK_MAX = 2048;   // decoded working copy (long side)
export const OUT_SIZE = 1024;   // puzzle image

// ---- object URLs for stored photos (revoked when no longer listed) ----------
const urlCache = new Map(); // id -> { blob, url }
export function urlFor(entry) {
  const blob = entry.view || entry.blob;
  let c = urlCache.get(entry.id);
  if (c && c.blob !== blob) { URL.revokeObjectURL(c.url); c = null; }
  if (!c) { c = { blob, url: URL.createObjectURL(blob) }; urlCache.set(entry.id, c); }
  return c.url;
}
export function dropUrl(id) {
  const c = urlCache.get(id);
  if (c) { URL.revokeObjectURL(c.url); urlCache.delete(id); }
}
function pruneUrls(keepIds) {
  for (const id of [...urlCache.keys()]) if (!keepIds.has(id)) dropUrl(id);
}

export const SIZES = [
  { grid: 5, name: 'Easy' },
  { grid: 7, name: 'Normal' },
  { grid: 10, name: 'Hard' },
  { grid: 15, name: 'Expert' },
];

const starsOf = (entry) => (entry.stars && typeof entry.stars === 'object' ? entry.stars : {});
const bestStars = (entry) => Math.max(0, ...Object.values(starsOf(entry)));

export function photoGameParams(entry, grid) {
  const run = save.photoProgress[entry.id];
  const resume = run && run.grid === grid ? run : null;
  return {
    mode: 'photo',
    grid,
    imageUrl: urlFor(entry),
    photoId: entry.id,
    photoStars: { ...starsOf(entry) },
    magic: entry.magic || 'none',
    style: entry.style || 'original',
    art: null,
    seed: resume ? resume.seed : 0,
    restore: resume,
  };
}

/** Decide how a new photo starts: checks gold, then camera / gallery. */
export function startAddPhoto(nav, root) {
  const free = save.photoTickets > 0;
  if (!free && save.coins < PHOTO_COST) {
    sfx.wrong();
    const body = h(`<div><p>A new photo puzzle costs <b>${coinSVG('inline-coin')} ${PHOTO_COST}</b> gold.<br>You have ${save.coins}.</p>
        <p class="hint-text">Clear levels for +100 gold each, or visit the shop.</p>
        <div class="actions"><button class="btn btn-green btn-lg btn-block" data-shop>${ICONS.shop} Get Gold</button></div></div>`);
    const m = openModal({ title: 'Need more gold', ribbonColor: 'orange', body });
    onTap(body.querySelector('[data-shop]'), () => { m.close(); openShop({ tab: 'gold' }); });
    return;
  }
  const body = h(`<div>
      ${free ? `<div class="add-cost free">${ICONS.gift} FREE <span>· your first photo puzzle is on us!</span></div>`
    : `<div class="add-cost">${coinSVG()} ${PHOTO_COST} <span>· charged when you create it</span></div>`}
      <div class="actions">
        <button class="btn btn-orange btn-lg btn-block" data-a="camera">${ICONS.camera} Take Photo</button>
        <button class="btn btn-blue btn-block" data-a="gallery">${ICONS.image} Choose Photo</button>
      </div>
      <div class="privacy-line">${ICONS.shield}<span>Your photos never leave this phone</span></div>
    </div>`);
  const m = openModal({ title: 'Add Photo', ribbonColor: 'pink', body });
  const pick = (camera) => {
    // inputs live on the screen root, so they survive the popup closing
    const inp = root.querySelector(camera ? '[data-in=camera]' : '[data-in=gallery]');
    m.close();
    inp.value = '';
    inp.click();
  };
  onTap(body.querySelector('[data-a=camera]'), () => pick(true), { vib: 'medium' });
  onTap(body.querySelector('[data-a=gallery]'), () => pick(false));
}

// ---------------------------------------------------------------------------
export function createPhotoScreen() {
  let root;
  let nav;
  let items = [];
  const magics = [];

  function mount(container, _params, navigator) {
    nav = navigator;
    root = h(`<section class="screen photo">
        <div class="topbar">
          <button class="btn btn-blue btn-round" data-a="back" aria-label="Back">${ICONS.back}</button>
          ${ribbon('My Photos', 'orange')}
          <div class="topbar-spacer"></div>
        </div>
        <div class="wallet-row"></div>
        <div class="photo-body">
          <div class="photo-grid"></div>
        </div>
        <div class="photo-cta">
          <button class="btn btn-pink btn-xl btn-block" data-a="add">
            <span class="stack">${ICONS.camera} Add Photo<span class="sub">${save.photoTickets > 0 ? `${ICONS.gift} FREE` : `${coinSVG('inline-coin')} ${PHOTO_COST}`}</span></span>
          </button>
        </div>
        <input type="file" accept="image/*" capture="environment" data-in="camera" hidden>
        <input type="file" accept="image/*" data-in="gallery" hidden>
      </section>`);
    root.querySelector('.wallet-row').appendChild(walletBar((k) => openShop({ tab: k === 'gems' ? 'gems' : 'gold' })));
    container.appendChild(root);
    onTap(root.querySelector('[data-a=back]'), () => nav.back());
    onTap(root.querySelector('[data-a=add]'), () => {
      if (items.length >= MAX_PHOTOS) { toast(`You can keep up to ${MAX_PHOTOS} photo puzzles. Delete one to add more.`); return; }
      startAddPhoto(nav, root);
    }, { vib: 'medium' });
    const picked = (e) => {
      const f = e.target.files && e.target.files[0];
      if (!f) return;
      if (!/^image\//.test(f.type || 'image/')) { toast('Please choose a picture.'); return; }
      if (f.size > MAX_FILE_BYTES) { toast('That picture is too large.'); return; }
      nav.go('crop', { file: f });
    };
    root.querySelectorAll('input[type=file]').forEach((i) => i.addEventListener('change', picked));
    renderList();
  }

  function clearMagics() { magics.splice(0).forEach((m) => { try { m.destroy(); } catch { /* ignore */ } }); }

  async function renderList() {
    const grid = root.querySelector('.photo-grid');
    items = await listPhotos();
    if (!root.isConnected) return;
    pruneUrls(new Set(items.map((x) => x.id)));
    clearMagics();
    if (!items.length) {
      grid.innerHTML = `<div class="panel photo-hero">
          ${cameraHeroSVG()}
          <h2>Make Your Own Puzzle!</h2>
          <p>Snap a photo and we'll cut it into a puzzle in a blink. Play it in 4 sizes, and give it a magic look!</p>
        </div>`;
      return;
    }
    grid.innerHTML = items.map((p) => {
      const run = save.photoProgress[p.id];
      const best = bestStars(p);
      return `<div class="ph" data-id="${esc(p.id)}" role="button" tabindex="0" aria-label="Open photo puzzle">
        <div class="ph-media"><img class="fx-media" alt="" decoding="async" src="${urlFor(p)}"></div>
        ${run ? `<span class="ph-run">${run.placed.length}/${run.grid * run.grid}</span>` : ''}
        ${p.magic && p.magic !== 'none' ? `<span class="ph-magic">${ICONS.wand}</span>` : ''}
        ${best ? `<div class="stars-mini">${starSVG(best >= 1)}${starSVG(best >= 2)}${starSVG(best >= 3)}</div>` : ''}
      </div>`;
    }).join('');
    // live magic on the tiles (shared loop inside effects.js)
    const withMagic = items.filter((p) => p.magic && p.magic !== 'none');
    if (withMagic.length) {
      import('../effects.js').then((fxm) => {
        if (!root.isConnected) return;
        for (const p of withMagic) {
          const tile = grid.querySelector(`.ph[data-id="${p.id}"] .ph-media`);
          if (tile) magics.push(fxm.attachMagic(tile, p.magic, { intensity: 0.85 }));
        }
      }).catch((e) => console.error(e));
    }
    grid.onclick = (e) => {
      const tile = e.target.closest('.ph');
      if (!tile) return;
      sfx.click();
      haptic('light');
      const entry = items.find((x) => x.id === tile.dataset.id);
      if (entry) openPhotoSheet(entry);
    };
  }

  function openPhotoSheet(entry) {
    const run = save.photoProgress[entry.id];
    const stars = starsOf(entry);
    let g = run ? run.grid : (entry.grid && PHOTO_GRIDS.includes(entry.grid) ? entry.grid : 5);
    const body = h(`<div class="photo-sheet">
        <div class="sheet-media"><img class="fx-media" src="${urlFor(entry)}" alt=""></div>
        <div class="size-chips" role="group" aria-label="Puzzle size">
          ${SIZES.map((s) => `<button class="chip size-chip" data-g="${s.grid}" aria-pressed="${s.grid === g}">
              <b>${s.grid}×${s.grid}</b><small>${s.name}</small>
              <span class="chip-stars">${stars[s.grid] ? [1, 2, 3].map((i) => starSVG(stars[s.grid] >= i)).join('') : ''}</span>
              ${run && run.grid === s.grid ? `<span class="chip-run">${run.placed.length}/${s.grid * s.grid}</span>` : ''}
            </button>`).join('')}
        </div>
        <div class="actions">
          <button class="btn btn-green btn-lg btn-block" data-go>${ICONS.play} <span class="go-txt"></span></button>
          <div class="actions-row" style="margin-top:0">
            <button class="btn btn-purple btn-sm" data-deco>${ICONS.wand} Decorate</button>
            <button class="btn btn-red btn-round small" data-del aria-label="Delete">${ICONS.trash}</button>
          </div>
        </div>
      </div>`);
    const m = openModal({ title: 'My Puzzle', ribbonColor: 'orange', body, onClose: () => sheetMagic?.destroy() });
    let sheetMagic = null;
    if (entry.magic && entry.magic !== 'none') {
      import('../effects.js').then((fxm) => { if (body.isConnected) sheetMagic = fxm.attachMagic(body.querySelector('.sheet-media'), entry.magic, { intensity: 1 }); }).catch(() => {});
    }
    const goTxt = body.querySelector('.go-txt');
    const sync = () => { goTxt.textContent = run && run.grid === g ? 'Continue' : 'Play'; };
    sync();
    body.querySelectorAll('.size-chip').forEach((c) => onTap(c, () => {
      g = Number(c.dataset.g);
      body.querySelectorAll('.size-chip').forEach((x) => x.setAttribute('aria-pressed', String(x === c)));
      sync();
    }));
    onTap(body.querySelector('[data-go]'), async () => {
      if (run && run.grid !== g) {
        const ok = await confirmModal({ title: 'Start new size?', text: `Your ${run.grid}×${run.grid} puzzle (${run.placed.length}/${run.grid * run.grid}) will be reset.`, yes: 'Start', yesColor: 'green' });
        if (!ok || !root.isConnected) return;
        delete save.photoProgress[entry.id];
        persist();
      }
      m.close();
      nav.go('game', photoGameParams(entry, g));
    }, { vib: 'medium' });
    onTap(body.querySelector('[data-deco]'), () => { m.close(); nav.go('decorate', { id: entry.id }); });
    onTap(body.querySelector('[data-del]'), async () => {
      const ok = await confirmModal({ title: 'Delete?', text: 'Remove this photo puzzle from your device? This cannot be undone.', yes: 'Delete' });
      if (!ok || !root.isConnected) return;
      m.close();
      await deletePhoto(entry.id);
      dropUrl(entry.id);
      renderList();
    });
  }

  function unmount() { clearMagics(); root?.remove(); }
  function onBack() { return false; }
  return { mount, unmount, onBack };
}

// ---------------------------------------------------------------------------
async function decodeFile(file) {
  if ('createImageBitmap' in window) {
    // Camera photos can be 12–50 MP (~200 MB decoded). Let the decoder downscale big files
    // so the WebView renderer is never killed for memory. Giving only the width keeps the
    // aspect ratio (resize happens after EXIF rotation in current Chromium).
    const big = file.size > 2.5 * 1024 * 1024;
    const opts = big
      ? { imageOrientation: 'from-image', resizeWidth: WORK_MAX, resizeQuality: 'high' }
      : { imageOrientation: 'from-image' };
    try { return await createImageBitmap(file, opts); } catch { /* fall through */ }
  }
  const url = URL.createObjectURL(file);
  try {
    const im = new Image();
    im.src = url;
    await im.decode();
    return im;
  } finally {
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  }
}

export function createCropScreen() {
  let root;
  let nav;
  let work = null; // downscaled working canvas
  let V = 300; // view size (css px)
  let dpr = 1;
  let scale = 1; let minScale = 1; let tx = 0; let ty = 0;
  let cv; let ctx; let raf = 0;
  const pts = new Map();
  let pinch = null;
  let starting = false;

  async function mount(container, params, navigator) {
    nav = navigator;
    root = h(`<section class="screen crop">
        <div class="topbar">
          <button class="btn btn-blue btn-round" data-a="back" aria-label="Back">${ICONS.back}</button>
          ${ribbon('Frame It', 'orange')}
          <div class="topbar-spacer"></div>
        </div>
        <div class="crop-wrap">
          <div class="crop-hint">Drag and pinch to frame your puzzle</div>
          <div class="board-frame crop-frame"><div class="crop-view"><canvas></canvas><div class="crop-grid"></div></div></div>
          <button class="btn btn-green btn-xl" data-a="next">${ICONS.wand} Next</button>
        </div>
      </section>`);
    container.appendChild(root);
    onTap(root.querySelector('[data-a=back]'), () => nav.back());
    const nextBtn = root.querySelector('[data-a=next]');
    nextBtn.disabled = true;
    onTap(nextBtn, () => next(), { vib: 'medium' });

    cv = root.querySelector('.crop-view canvas');
    ctx = cv.getContext('2d');
    sizeView();

    let src;
    try {
      src = await decodeFile(params.file);
    } catch {
      if (!root.isConnected) return;
      toast("Sorry, we couldn't open that picture.");
      nav.back();
      return;
    }
    if (!root.isConnected) { src.close?.(); return; }
    const sw = src.width; const sh = src.height;
    if (!sw || !sh) { toast("Sorry, we couldn't open that picture."); nav.back(); return; }
    const k = Math.min(1, WORK_MAX / Math.max(sw, sh));
    work = document.createElement('canvas');
    work.width = Math.max(1, Math.round(sw * k));
    work.height = Math.max(1, Math.round(sh * k));
    const wctx = work.getContext('2d');
    wctx.imageSmoothingQuality = 'high';
    wctx.drawImage(src, 0, 0, work.width, work.height);
    src.close?.();
    fitImage();
    nextBtn.disabled = false;
    bindGestures();
  }

  function sizeView() {
    const wrap = root.querySelector('.crop-wrap');
    const avail = Math.min(wrap.clientWidth - 48, wrap.clientHeight - 170, 520);
    V = Math.max(200, Math.floor(avail));
    const view = root.querySelector('.crop-view');
    view.style.width = view.style.height = V + 'px';
    dpr = Math.min(2, window.devicePixelRatio || 1);
    cv.width = cv.height = Math.round(V * dpr);
  }

  function fitImage() {
    minScale = V / Math.min(work.width, work.height);
    scale = minScale;
    tx = (V - work.width * scale) / 2;
    ty = (V - work.height * scale) / 2;
    draw();
  }

  function clamp() {
    scale = Math.min(Math.max(scale, minScale), minScale * 5);
    tx = Math.min(0, Math.max(V - work.width * scale, tx));
    ty = Math.min(0, Math.max(V - work.height * scale, ty));
  }

  function draw() {
    if (raf) return;
    raf = requestAnimationFrame(() => {
      raf = 0;
      if (!work) return;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.imageSmoothingQuality = 'high';
      ctx.clearRect(0, 0, V, V);
      ctx.drawImage(work, tx, ty, work.width * scale, work.height * scale);
    });
  }

  function zoomAt(cx, cy, factor) {
    const ns = Math.min(Math.max(scale * factor, minScale), minScale * 5);
    const f = ns / scale;
    tx = cx - (cx - tx) * f;
    ty = cy - (cy - ty) * f;
    scale = ns;
    clamp();
    draw();
  }

  function bindGestures() {
    const view = root.querySelector('.crop-view');
    const local = (e) => { const r = view.getBoundingClientRect(); return { x: e.clientX - r.left, y: e.clientY - r.top }; };
    view.addEventListener('pointerdown', (e) => {
      try { view.setPointerCapture(e.pointerId); } catch { /* ignore */ }
      pts.set(e.pointerId, local(e));
      if (pts.size === 2) {
        const [a, b] = [...pts.values()];
        pinch = { d: Math.hypot(a.x - b.x, a.y - b.y), s: scale };
      }
    });
    view.addEventListener('pointermove', (e) => {
      if (!pts.has(e.pointerId)) return;
      const prev = pts.get(e.pointerId);
      const cur = local(e);
      pts.set(e.pointerId, cur);
      if (pts.size === 1) {
        tx += cur.x - prev.x;
        ty += cur.y - prev.y;
        clamp();
        draw();
      } else if (pts.size === 2 && pinch) {
        const [a, b] = [...pts.values()];
        const d = Math.hypot(a.x - b.x, a.y - b.y);
        const mid = { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 };
        const target = (pinch.s * d) / Math.max(1, pinch.d);
        zoomAt(mid.x, mid.y, target / scale);
      }
    });
    const end = (e) => { pts.delete(e.pointerId); if (pts.size < 2) pinch = null; };
    view.addEventListener('pointerup', end);
    view.addEventListener('pointercancel', end);
    view.addEventListener('wheel', (e) => { e.preventDefault(); const p = local(e); zoomAt(p.x, p.y, e.deltaY < 0 ? 1.1 : 1 / 1.1); }, { passive: false });
    view.addEventListener('dblclick', (e) => { const p = local(e); zoomAt(p.x, p.y, scale > minScale * 1.5 ? minScale / scale : 2); });
  }

  async function next() {
    if (!work || starting) return;
    starting = true;
    const out = document.createElement('canvas');
    out.width = out.height = OUT_SIZE;
    const octx = out.getContext('2d');
    octx.imageSmoothingQuality = 'high';
    const sx = -tx / scale; const sy = -ty / scale; const ss = V / scale;
    octx.drawImage(work, sx, sy, ss, ss, 0, 0, OUT_SIZE, OUT_SIZE);
    const blob = await new Promise((r) => out.toBlob(r, 'image/jpeg', 0.92));
    starting = false;
    if (!root.isConnected) return; // the player backed out meanwhile
    if (!blob) { toast('Something went wrong. Try again.'); return; }
    sfx.whoosh();
    nav.go('decorate', { blob });
  }

  function unmount() {
    if (raf) cancelAnimationFrame(raf);
    work = null;
    root?.remove();
  }
  function onBack() { return false; }
  return { mount, unmount, onBack };
}
