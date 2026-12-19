// The puzzle screen: zoomable board + paged piece tray + drag & snap.
import { ICONS, ribbon, starSVG, coinSVG, popWordSVG } from '../icons.js';
import { h, esc, onTap, openModal, confirmModal, toast, refreshCoins, countUp, wait, topModal } from '../ui.js';
import { save, persist, updatePhoto, pruneRuns, PHOTO_GRIDS, passActive } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { fx } from '../fx.js';
import { mulberry32, shuffle, makeEdges, renderPiece, isEdgePiece, PAD_RATIO } from '../puzzle/shapes.js';
import { pieceDeco } from '../puzzle/piecefx.js';
import {
  STAGE_COUNT, gridFor, artFor, stageReward, photoReward, starsFor, assistsFor,
  HINT_COST, snapTolerance,
} from '../levels.js';
import { openShop, openPassOffer, spreadTrialsLeft } from './shop.js';

const COMBO_WINDOW = 4000;
const COMBO_WORDS = { 3: 'Nice!', 5: 'Great!', 8: 'Awesome!', 12: 'Amazing!', 16: 'Unstoppable!' };
const SPREAD_EACH_MAX = 60; // above this, Spread animates the whole layer instead of each piece

export function createGameScreen() {
  let nav;
  let root;
  let p; // params
  let n; // grid size
  let img; // decoded source image
  let E; // edges
  let pieces = [];
  let order = []; // ids in the tray, in tray order (pieces parked on the board have pc.loose)
  let placedCount = 0;
  let hintsUsed = 0;
  let combo = 0;
  let lastSnap = 0;
  let page = 0;
  let edgesOnly = false;
  let finished = false;
  let settled = null; // rewards granted (set once)
  let busy = false; // during hint flight / completion
  let drag = null;
  let L = null; // layout
  let srcCanvas = null;
  let placedCtx = null;
  let tutorialHand = null;
  let gatherMode = false;
  let imageGen = 0;
  let deco = null; // photo magic baked into every piece (piecefx.js)
  let resizeTimer = 0;
  let needLayout = false;
  let renderGen = 0;
  let seed = 1;
  let magic = null;
  let boardPts = null; // fingers currently panning / pinching the board
  const Z = { z: 1, tx: 0, ty: 0, max: 1 }; // board zoom
  const cleanups = [];
  const timers = new Set();
  const later = (fn, ms) => { const id = setTimeout(() => { timers.delete(id); fn(); }, ms); timers.add(id); return id; };

  // DOM refs
  let elBoard, elView, elFrame, elPlaced, elFinal, elPeek, elLoose, elSlots, elTray, elLayer, elStage, elBar, elLabel, elPage, elPrev, elNext, elHint, elEdges, elEye, elZoom, elSpread;

  // ------------------------------------------------------------------ mount
  async function mount(container, params, navigator) {
    nav = navigator;
    p = params;
    n = p.grid;
    const titleText = p.mode === 'stage' ? `Level ${p.stage}` : p.mode === 'gallery' ? `Gallery · ${n}×${n}` : `My Photo · ${n}×${n}`;
    root = h(`<section class="screen game">
        <div class="game-top">
          <button class="btn btn-blue btn-round" data-act="home" aria-label="Back">${ICONS.home}</button>
          <div class="game-title">${ribbon(esc(titleText), p.mode === 'stage' ? 'pink' : p.mode === 'gallery' ? 'blue' : 'orange')}
            <div class="progress"><div class="bar"></div><div class="label">0 / ${n * n}</div></div>
          </div>
          <button class="btn btn-orange btn-round" data-act="pause" aria-label="Pause">${ICONS.pause}</button>
        </div>
        <div class="game-stage">
          <div class="peek-card" hidden><img alt="The whole picture" decoding="async" draggable="false"><button class="peek-x" aria-label="Hide the picture">${ICONS.close}</button></div>
          <div class="board-frame"><div class="board-view"><div class="board">
            <canvas class="placed"></canvas>
            <div class="loose"></div>
            <img class="final fx-media" alt="" decoding="async">
            <div class="shine"></div>
          </div></div></div>
          <div class="tools">
            <div class="tool"><button class="btn btn-purple btn-round" data-act="eye" aria-label="Show the whole picture" aria-pressed="false">${ICONS.eye}</button><span class="tool-label">Peek</span></div>
            <div class="tool"><button class="btn btn-blue btn-round" data-act="edges" aria-label="Show edge pieces only" aria-pressed="false">${ICONS.edges}</button><span class="tool-label">Edges</span></div>
            <div class="tool" hidden><button class="btn btn-green btn-round" data-act="zoom" aria-label="Zoom board" aria-pressed="false">${ICONS.zoom}</button><span class="tool-label">Zoom</span></div>
            <div class="tool"><button class="btn btn-pink btn-round" data-act="spread" aria-label="Spread every piece on the board">${ICONS.spread}<span class="badge"></span></button><span class="tool-label">Spread</span></div>
            <div class="tool"><button class="btn btn-yellow btn-round" data-act="hint" aria-label="Hint">${ICONS.bulb}<span class="badge"></span></button><span class="tool-label">Hint</span></div>
          </div>
          <div class="tray panel">
            <button class="btn btn-orange arrow" data-act="prev" aria-label="Previous pieces">${ICONS.left}</button>
            <div class="tray-slots"></div>
            <button class="btn btn-orange arrow" data-act="next" aria-label="Next pieces">${ICONS.right}</button>
            <div class="tray-page"></div>
          </div>
        </div>
        <div id="drag-layer"></div>
      </section>`);
    container.appendChild(root);
    const q = (s) => root.querySelector(s);
    elStage = q('.game-stage'); elFrame = q('.board-frame'); elView = q('.board-view'); elBoard = q('.board');
    elPlaced = q('canvas.placed'); elFinal = q('img.final'); elPeek = q('.peek-card'); elLoose = q('.board .loose');
    elSlots = q('.tray-slots'); elTray = q('.tray'); elLayer = q('#drag-layer');
    elBar = q('.progress .bar'); elLabel = q('.progress .label'); elPage = q('.tray-page');
    elPrev = q('[data-act=prev]'); elNext = q('[data-act=next]'); elHint = q('[data-act=hint]'); elEdges = q('[data-act=edges]'); elEye = q('[data-act=eye]'); elZoom = q('[data-act=zoom]'); elSpread = q('[data-act=spread]');

    onTap(q('[data-act=home]'), () => leave());
    onTap(q('[data-act=pause]'), () => openPause());
    onTap(elPrev, () => turnPage(-1), { sound: false });
    onTap(elNext, () => turnPage(1), { sound: false });
    onTap(elEdges, () => toggleEdges());
    onTap(elHint, () => useHint(), { sound: false });
    onTap(elZoom, () => toggleZoom());
    onTap(elSpread, () => (gatherMode ? gatherAll() : useSpread()));
    bindEye();
    bindTraySwipe();
    bindBoardGestures();

    // The board starts empty, like a real puzzle mat (no ghost picture, no cut lines).
    // Peek floats the whole picture in a small card you can move or enlarge (free).

    // image
    img = new Image();
    img.decoding = 'async';
    img.src = p.imageUrl;
    elPeek.querySelector('img').src = p.imageUrl;
    elFinal.src = p.imageUrl;
    try { await img.decode(); } catch {
      if (!root.isConnected) return;
      toast('Could not load this picture.');
      nav.back();
      return;
    }
    if (!root.isConnected) return;

    deco = p.mode === 'photo' ? pieceDeco(p.magic) : null;
    // deterministic shapes + shuffle (lets us resume a puzzle exactly)
    seed = p.seed || ((Math.random() * 2 ** 31) | 0) || 1;
    const rng = mulberry32(seed);
    E = makeEdges(n, rng);
    pieces = [];
    for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) pieces.push({ id: r * n + c, r, c, edge: isEdgePiece(n, r, c), placed: false, loose: null, baked: false, el: null, canvas: null });
    order = shuffle(pieces.map((x) => x.id), rng);
    // gentle start: make sure the first tray page holds a few edge pieces
    const lead = order.filter((id) => pieces[id].edge).slice(0, 3);
    order = order.filter((id) => !lead.includes(id));
    for (const id of lead) order.splice(Math.floor(rng() * 6), 0, id);

    if (p.restore) {
      hintsUsed = p.restore.hintsUsed || 0;
      for (const id of p.restore.placed || []) if (pieces[id]) pieces[id].placed = true;
      for (const [id, u, v] of p.restore.loose || []) {
        const pc = pieces[id];
        if (pc && !pc.placed) pc.loose = { u: clampCell(u), v: clampCell(v) };
      }
      order = order.filter((id) => !pieces[id].placed && !pieces[id].loose);
      placedCount = pieces.filter((x) => x.placed).length;
    }

    layout(true);
    const onResize = () => {
      clearTimeout(resizeTimer);
      resizeTimer = setTimeout(() => {
        if (!root.isConnected) return;
        if (drag || busy) { needLayout = true; return; } // run it once the piece is down
        layout();
      }, 120);
    };
    window.addEventListener('resize', onResize);
    cleanups.push(() => window.removeEventListener('resize', onResize));
    cleanups.push(() => pieces.forEach(dropVisual));

    updateHintBadge();
    updateSpreadTool();
    syncPeek();
    updateProgress(false);
    if (p.mode === 'stage' && p.stage === 1 && !save.tutorialDone && placedCount === 0) later(showTutorial, 450);
    if (placedCount === n * n) later(complete, 300);
  }

  function unmount() {
    clearTimeout(resizeTimer);
    cancelDrag();
    removeTutorial();
    timers.forEach(clearTimeout);
    timers.clear();
    cleanups.forEach((f) => f());
    stopMagic();
    // the last piece went in but the win screen never showed: still pay out
    if (pieces.length && placedCount === n * n && !settled) settle();
    saveProgress();
    root?.remove();
  }

  function flushLayout() {
    if (needLayout && !drag && !busy && root.isConnected) { needLayout = false; layout(); }
  }

  // ------------------------------------------------------------------ layout
  function layout(initial = false) {
    const W = elStage.clientWidth;
    const H = elStage.clientHeight;
    const availW = Math.min(W, 560) - 24;
    const arrowW = 44;
    const trayPadX = 6 * 2 + 4 * 2 + 6; // tray padding + grid gaps + panel border
    const slotsW = availW - arrowW * 2 - trayPadX;
    const toolsH = 74;
    const frameExtra = 24; // frame padding + border
    let rows = 2;
    let cols = Math.max(3, Math.min(4, Math.floor(slotsW / 74))); // 6–8 pieces per page
    let slot = slotsW / cols;
    let board = Math.min(availW - frameExtra, H - (rows * slot + 30) - toolsH - frameExtra - 24);
    if (board < Math.min(260, availW * 0.7)) {
      // short screen: one tray row with more, slightly smaller slots
      rows = 1;
      cols = Math.max(4, Math.min(6, Math.floor(slotsW / 60)));
      slot = slotsW / cols;
      board = Math.min(availW - frameExtra, H - (slot + 30) - toolsH - frameExtra - 16);
    }
    board = Math.floor(Math.max(150, board));
    const s = board / n;
    const dpr = Math.min(2, window.devicePixelRatio || 1);

    // zoom: let small cells grow to a comfortable ~64px
    Z.max = Math.min(3, Math.max(1, 64 / s));
    const canZoom = Z.max > 1.15;
    elZoom.parentElement.hidden = !canZoom;
    if (!canZoom) Z.z = 1;
    Z.z = Math.min(Z.z, Z.max);

    elView.style.width = elView.style.height = board + 'px';
    elBoard.style.width = elBoard.style.height = board + 'px';
    elTray.style.width = availW + 'px';
    elSlots.style.height = rows * slot + 'px';
    elPrev.style.height = elNext.style.height = Math.min(rows * slot, 120) + 'px';
    L = { W, H, board, s, n, dpr, rows, cols, slot, per: rows * cols, pad: Math.ceil(s * PAD_RATIO) };
    L.size = s + L.pad * 2;
    // small pieces (10×10, 15×15) are shown bigger in the tray so they are easy to read
    L.trayScale = Math.min(2.4, (slot * 1.2) / L.size);
    // pieces are rasterised at the largest size they are ever shown at (tray / zoomed board)
    L.R = Math.min(3.5, dpr * Math.max(1, L.trayScale, Z.max));
    // board layers are drawn for the zoomed view too, capped at 2048 px: bigger canvases cost a
    // lot of memory and re-raster time on phones for a barely visible gain
    L.Q = Math.min(dpr * Z.max, 2048 / board);

    srcCanvas = document.createElement('canvas');
    srcCanvas.width = srcCanvas.height = Math.round(board * L.R);
    const sctx = srcCanvas.getContext('2d', { willReadFrequently: true });
    sctx.imageSmoothingQuality = 'high';
    sctx.drawImage(img, 0, 0, srcCanvas.width, srcCanvas.height);

    // placed layer (resizing the canvas clears it: everything is baked again below)
    elPlaced.width = elPlaced.height = Math.round(board * L.Q);
    placedCtx = elPlaced.getContext('2d');

    // render pieces (placed ones are only painted onto the board layer, without a shadow)
    for (const pc of pieces) {
      if (pc.placed) {
        bake(pc);
        if (pc.el && !pc.el.classList.contains('snapping')) { pc.el.remove(); pc.el = null; }
        if (!pc.el) dropVisual(pc); // a snapping piece still shows its picture for a moment
        continue;
      }
      dropVisual(pc);
      pc.canvas = renderPiece(srcCanvas, E, pc.r, pc.c, s, L.R, true, deco).canvas;
      pc.canvas.className = 'pimg';
      if (!pc.el) {
        pc.el = document.createElement('div');
        pc.el.className = 'piece off';
        pc.el.dataset.id = String(pc.id);
        pc.el.style.visibility = 'hidden';
        pc.el.addEventListener('pointerdown', (e) => startDrag(e, pc));
        (pc.loose ? elLoose : elLayer).appendChild(pc.el);
      }
      const hit = document.createElement('div');
      hit.className = 'hit';
      pc.el.replaceChildren(pc.canvas, hit);
      pc.el.style.width = pc.el.style.height = L.size + 'px';
      pc.canvas.style.width = pc.canvas.style.height = L.size + 'px';
      fitHit(pc);
      if (pc.loose) showLoose(pc);
    }
    applyZoom(false);
    renderTray(initial, 0);
    syncPeek();
    // after the first frames are up (the canvases already look the same)
    const gen = ++imageGen;
    later(() => { if (gen === imageGen) for (const pc of pieces) if (pc.canvas?.tagName === 'CANVAS') toImage(pc, pc.canvas); }, 120);
  }

  /**
   * Every canvas on a page becomes its own GPU layer (and pieces stacked on them more), so a
   * 225-piece board ran ~460 layers. Once rendered, a piece swaps its canvas for a plain image:
   * images paint into shared layers. The PNG is encoded off the main thread; until it is ready
   * (or if it fails) the canvas simply stays.
   */
  function toImage(pc, cv, tries = 0) {
    if (!cv.toBlob) return;
    cv.toBlob((blob) => {
      if (!blob || pc.canvas !== cv || !root.isConnected) return;
      const url = URL.createObjectURL(blob);
      const img = new Image();
      img.alt = '';
      img.draggable = false;
      img.src = url;
      img.decode().then(() => {
        if (pc.canvas !== cv || !pc.el || !root.isConnected) { URL.revokeObjectURL(url); return; }
        // don't swap mid-animation (the copy would jump to the end of the transition)
        if (pc.busy || pc === drag?.pc || pc.el.classList.contains('snapping') || pc.el.classList.contains('spread-in') || pc.el.classList.contains('flying')) {
          URL.revokeObjectURL(url);
          if (tries < 8) later(() => { if (pc.canvas === cv) toImage(pc, cv, tries + 1); }, 500);
          return;
        }
        // a wrapper takes the canvas' place (and its transform); it holds the picture and, for
        // a photo with magic, a live sheen masked to the piece (shown in the tray / in hand only)
        const wrap = document.createElement('div');
        wrap.className = cv.className;
        wrap.style.cssText = cv.style.cssText;
        img.className = 'pimg-i';
        wrap.appendChild(img);
        if (deco) {
          const o = document.createElement('i');
          o.className = `pfx m-${p.magic}`;
          o.style.webkitMaskImage = o.style.maskImage = `url("${url}")`;
          wrap.appendChild(o);
        }
        cv.replaceWith(wrap);
        pc.canvas = wrap;
        pc.url = url;
      }, () => URL.revokeObjectURL(url));
    });
  }
  /** Forget a piece's picture element (and free its image data). */
  function dropVisual(pc) {
    if (pc.url) { URL.revokeObjectURL(pc.url); pc.url = null; }
    pc.canvas = null;
  }

  function bake(pc) {
    const { s, pad, Q, size } = L;
    const cv = renderPiece(srcCanvas, E, pc.r, pc.c, s, L.R, false, deco).canvas; // no shadow on the board
    placedCtx.drawImage(cv, (pc.c * s - pad) * Q, (pc.r * s - pad) * Q, size * Q, size * Q);
    pc.baked = true;
  }

  // ------------------------------------------------------------------ zoom
  function clampZoom() {
    Z.z = Math.min(Z.max, Math.max(1, Z.z));
    const b = L.board;
    Z.tx = Math.min(0, Math.max(b - b * Z.z, Z.tx));
    Z.ty = Math.min(0, Math.max(b - b * Z.z, Z.ty));
  }
  let zoomedUI = null;
  function applyZoom(animate) {
    if (!L) return;
    clampZoom();
    elBoard.classList.toggle('zoom-anim', !!animate);
    elBoard.style.transform = Z.z === 1 ? '' : `translate(${Z.tx.toFixed(1)}px, ${Z.ty.toFixed(1)}px) scale(${Z.z.toFixed(3)})`;
    const zoomed = Z.z > 1.01;
    if (zoomed === zoomedUI) return; // the button only changes when crossing 1×
    zoomedUI = zoomed;
    elZoom.innerHTML = zoomed ? ICONS.zoomOut : ICONS.zoom;
    elZoom.classList.toggle('active', zoomed);
    elZoom.setAttribute('aria-pressed', String(zoomed));
    elView.classList.toggle('zoomed', zoomed);
  }
  /** Zoom to z keeping the board point under view point (vx,vy) where it is. */
  function zoomAt(z, vx, vy, animate) {
    const bx = (vx - Z.tx) / Z.z;
    const by = (vy - Z.ty) / Z.z;
    Z.z = Math.min(Z.max, Math.max(1, z));
    Z.tx = vx - bx * Z.z;
    Z.ty = vy - by * Z.z;
    applyZoom(animate);
  }
  function toggleZoom() {
    if (!L || Z.max <= 1.15) return;
    if (Z.z > 1.01) zoomAt(1, L.board / 2, L.board / 2, true);
    else zoomAt(Z.max, L.board / 2, L.board / 2, true);
    haptic('tick');
  }
  /** Pan so the cell of pc is in view (used by hints). */
  function revealCell(pc) {
    if (Z.z <= 1.01) return;
    const cx = (pc.c + 0.5) * L.s * Z.z;
    const cy = (pc.r + 0.5) * L.s * Z.z;
    const vx = cx + Z.tx;
    const vy = cy + Z.ty;
    const m = L.s * Z.z;
    if (vx > m && vx < L.board - m && vy > m && vy < L.board - m) return;
    Z.tx = L.board / 2 - cx;
    Z.ty = L.board / 2 - cy;
    applyZoom(true);
  }

  function bindBoardGestures() {
    const pts = new Map();
    boardPts = pts;
    let pinch = null;
    let pan = null;
    let lastTap = 0;
    const local = (e) => { const r = elView.getBoundingClientRect(); return { x: e.clientX - r.left, y: e.clientY - r.top }; };
    // one board update per frame, however many touch events arrive
    let raf = 0;
    const schedule = () => { if (!raf) raf = requestAnimationFrame(() => { raf = 0; applyZoom(false); }); };
    // while fingers are down the board is its own GPU layer (moves without repainting 200+
    // pieces); afterwards it is repainted once, sharp, at the new zoom
    const gesturing = (on) => elBoard.classList.toggle('gesturing', on);
    cleanups.push(() => cancelAnimationFrame(raf));
    const startPinch = () => {
      const [a, b] = [...pts.values()];
      pinch = { d0: Math.hypot(a.x - b.x, a.y - b.y) || 1, z0: Z.z, tx0: Z.tx, ty0: Z.ty, mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2 };
      pan = null;
    };
    elView.addEventListener('pointerdown', (e) => {
      if (!L || finished) return;
      if (drag) {
        // the finger holding a piece (its pointerdown bubbles up here) is not a gesture
        if (e.pointerId === drag.id || pts.size || Z.max <= 1.15) return;
        // a second finger while a piece is held: put the piece back and pinch instead,
        // so a board covered in pieces can still be zoomed and moved
        const lr = layerRect();
        const vr = elView.getBoundingClientRect();
        const first = { x: drag.x + lr.left - vr.left, y: drag.y + lr.top - vr.top };
        const firstId = drag.id;
        cancelDrag();
        pts.set(firstId, first);
        pts.set(e.pointerId, local(e));
        gesturing(true);
        startPinch();
        return;
      }
      pts.set(e.pointerId, local(e));
      gesturing(true);
      try { elView.setPointerCapture(e.pointerId); } catch { /* ignore */ }
      if (pts.size === 2 && Z.max > 1.15) startPinch();
      else if (pts.size === 1) {
        const l = pts.get(e.pointerId);
        pan = { x: l.x, y: l.y, tx0: Z.tx, ty0: Z.ty, moved: false };
      }
    });
    const move = (e) => {
      if (!pts.has(e.pointerId)) return;
      pts.set(e.pointerId, local(e));
      if (pinch && pts.size >= 2) {
        const [a, b] = [...pts.values()];
        const d = Math.hypot(a.x - b.x, a.y - b.y);
        const z = Math.min(Z.max, Math.max(1, (pinch.z0 * d) / pinch.d0));
        // keep the board point under the starting midpoint under the current midpoint
        const bx = (pinch.mx - pinch.tx0) / pinch.z0;
        const by = (pinch.my - pinch.ty0) / pinch.z0;
        const mx = (a.x + b.x) / 2;
        const my = (a.y + b.y) / 2;
        Z.z = z; Z.tx = mx - bx * z; Z.ty = my - by * z;
        schedule();
      } else if (pan && Z.z > 1.01) {
        const l = pts.get(e.pointerId);
        if (Math.abs(l.x - pan.x) + Math.abs(l.y - pan.y) > 6) pan.moved = true;
        Z.tx = pan.tx0 + (l.x - pan.x);
        Z.ty = pan.ty0 + (l.y - pan.y);
        schedule();
      }
    };
    const up = (e) => {
      if (!pts.has(e.pointerId)) return;
      const l = pts.get(e.pointerId);
      pts.delete(e.pointerId);
      if (!pts.size) gesturing(false);
      if (pinch) { if (pts.size < 2) pinch = null; pan = null; return; }
      if (pan && !pan.moved && e.type === 'pointerup' && Z.max > 1.15) {
        const now = performance.now();
        if (now - lastTap < 320) { lastTap = 0; zoomAt(Z.z > 1.01 ? 1 : Z.max, l.x, l.y, true); haptic('tick'); } else lastTap = now;
      }
      pan = null;
    };
    // window-level: the finger that held a piece stays captured by that piece
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
    window.addEventListener('pointercancel', up);
    cleanups.push(() => {
      window.removeEventListener('pointermove', move);
      window.removeEventListener('pointerup', up);
      window.removeEventListener('pointercancel', up);
    });
  }

  // ------------------------------------------------------------------ geometry helpers (drag-layer coords)
  function layerRect() { return elLayer.getBoundingClientRect(); }
  function viewOrigin() {
    const lr = layerRect();
    const vr = elView.getBoundingClientRect();
    return { x: vr.left - lr.left, y: vr.top - lr.top };
  }
  function slotCenter(i) {
    const lr = layerRect();
    const sr = elSlots.getBoundingClientRect();
    const col = i % L.cols;
    const row = Math.floor(i / L.cols);
    return { x: sr.left - lr.left + (col + 0.5) * L.slot, y: sr.top - lr.top + (row + 0.5) * L.slot };
  }
  function targetCenter(pc) {
    const o = viewOrigin();
    return { x: o.x + Z.tx + (pc.c + 0.5) * L.s * Z.z, y: o.y + Z.ty + (pc.r + 0.5) * L.s * Z.z };
  }
  function place(pc, x, y, scale) {
    // 2D translate: a 3D one would give every piece its own GPU layer (hundreds on big boards)
    pc.el.style.transform = `translate(${(x - L.size / 2).toFixed(1)}px, ${(y - L.size / 2).toFixed(1)}px)`;
    if (scale !== undefined) pc.canvas.style.transform = `scale(${scale})`;
    pc.cx = x; pc.cy = y;
  }
  /** Set the piece's scale without its bounce transition (used when it changes layer). */
  function setScaleNow(pc, scale) {
    pc.canvas.style.transition = 'none';
    pc.canvas.style.transform = `scale(${scale})`;
    void pc.canvas.offsetWidth;
    pc.canvas.style.transition = '';
  }

  // ------------------------------------------------------------------ pieces parked on the board
  // Like a real puzzle mat, a piece can be left anywhere on the board. Parked ("loose") pieces
  // live inside the board element, so they zoom and pan with it; u, v = centre in cell units.
  function clampCell(x) { return Math.min(n - 0.3, Math.max(0.3, Number(x) || 0.5)); }

  /** Touch target = the visible piece body only, so transparent knob padding never steals taps. */
  function fitHit(pc) {
    const hit = pc.el?.querySelector('.hit');
    if (!hit) return;
    const hs = pc.loose ? L.s * 0.9 : Math.min(L.slot * 0.96, (L.s + L.pad) * L.trayScale);
    hit.style.width = hit.style.height = hs + 'px';
    hit.style.left = hit.style.top = (L.size - hs) / 2 + 'px';
  }
  function showLoose(pc) {
    const { s, size } = L;
    pc.el.style.transform = `translate(${(pc.loose.u * s - size / 2).toFixed(2)}px, ${(pc.loose.v * s - size / 2).toFixed(2)}px)`;
    pc.el.style.visibility = 'visible';
    pc.el.style.opacity = '1';
    pc.el.classList.remove('off', 'in-tray', 'flying', 'snapping', 'dragging');
    pc.canvas.style.transform = 'scale(1)'; // no transition on the board (see CSS), so no reflow needed
  }
  function looseScreen(pc) {
    const o = viewOrigin();
    return { x: o.x + Z.tx + pc.loose.u * L.s * Z.z, y: o.y + Z.ty + pc.loose.v * L.s * Z.z };
  }
  /** Park pc on the board at (u, v); glide animates a piece that is already on the board. */
  function setLoose(pc, u, v, glide = false) {
    if (!pc.el || pc.placed) return;
    const oi = order.indexOf(pc.id);
    if (oi >= 0) order.splice(oi, 1);
    pc.loose = { u: clampCell(u), v: clampCell(v) };
    if (pc.el.parentNode !== elLoose) { elLoose.appendChild(pc.el); glide = false; } else if (!glide) elLoose.appendChild(pc.el); // on top
    if (glide) { pc.el.classList.add('glide'); later(() => pc.el?.classList.remove('glide'), 320); }
    fitHit(pc);
    showLoose(pc);
    if (oi >= 0) renderTray(false);
  }
  /** Move a parked piece into the drag layer at the same spot on screen. */
  function liftToLayer(pc) {
    if (!pc.loose) return;
    const at = looseScreen(pc);
    pc.loose = null;
    elLayer.appendChild(pc.el);
    pc.el.classList.remove('glide');
    place(pc, at.x, at.y);
    setScaleNow(pc, Z.z);
    fitHit(pc);
  }
  /** Parked pieces sitting on the cell of pc (they make room when pc snaps in). */
  function occupantsOf(pc) {
    return pieces.filter((x) => x !== pc && x.loose && !x.placed && Math.abs(x.loose.u - (pc.c + 0.5)) < 0.5 && Math.abs(x.loose.v - (pc.r + 0.5)) < 0.5);
  }

  // ------------------------------------------------------------------ tray
  function visibleList() {
    return edgesOnly ? order.filter((id) => pieces[id].edge) : order;
  }
  function pageCount() { return Math.max(1, Math.ceil(visibleList().length / L.per)); }

  function renderTray(animate = true, dir = 0) {
    if (!L) return;
    const gen = ++renderGen;
    const list = visibleList();
    const pages = pageCount();
    if (page >= pages) page = pages - 1;
    if (page < 0) page = 0;
    const vis = new Set(list.slice(page * L.per, page * L.per + L.per));
    let i = 0;
    for (const id of order) {
      const pc = pieces[id];
      if (!pc.el || pc === drag?.pc || pc.busy) continue;
      if (vis.has(id)) {
        const idx = list.indexOf(id) - page * L.per;
        const c = slotCenter(idx);
        const wasHidden = pc.el.style.visibility === 'hidden';
        pc.el.classList.add('in-tray');
        if (wasHidden && animate) {
          // pop in from the paging direction
          pc.el.classList.remove('in-tray');
          place(pc, c.x + dir * 40, c.y, 0.2);
          pc.el.style.opacity = '0';
          pc.el.style.visibility = 'visible';
          void pc.el.offsetWidth;
          pc.el.classList.add('in-tray');
          const delay = (i++) * 22;
          later(() => {
            if (gen !== renderGen || !pc.el || pc.placed || pc.busy || pc === drag?.pc) return;
            place(pc, c.x, c.y, L.trayScale);
            pc.el.style.opacity = '1';
          }, delay);
        } else {
          pc.el.style.visibility = 'visible';
          pc.el.style.opacity = '1';
          place(pc, c.x, c.y, L.trayScale);
        }
        pc.el.classList.remove('off');
      } else if (pc.el.style.visibility !== 'hidden' || !pc.el.classList.contains('off')) {
        pc.el.style.visibility = 'hidden';
        pc.el.classList.add('off');
      }
    }
    elPage.textContent = list.length ? `${page + 1} / ${pages}` : '';
    elPage.style.display = pages > 1 ? '' : 'none';
    const canPage = pages > 1;
    elPrev.disabled = elNext.disabled = !canPage;
    elPrev.classList.toggle('disabled', !canPage);
    elNext.classList.toggle('disabled', !canPage);
    let empty = elSlots.querySelector('.tray-empty');
    if (!list.length && !finished) {
      if (!empty) { empty = h('<div class="tray-empty"></div>'); elSlots.appendChild(empty); }
      empty.textContent = edgesOnly ? 'All edges done! Tap Edges again.' : (placedCount < n * n ? 'All pieces are on the board!' : '');
    } else if (empty) empty.remove();
  }

  /** Hide every tray piece that is not in motion (dragged / flying / shaking). */
  function hideIdlePieces() {
    for (const id of order) {
      const pc = pieces[id];
      if (pc.el && pc !== drag?.pc && !pc.busy) pc.el.style.visibility = 'hidden';
    }
  }

  function turnPage(d) {
    if (!L) return;
    const pages = pageCount();
    if (pages <= 1) return;
    page = (page + d + pages) % pages;
    sfx.page();
    haptic('tick');
    hideIdlePieces();
    renderTray(true, d);
  }

  function toggleEdges() {
    if (!L || finished) return;
    const hasEdges = order.some((id) => pieces[id].edge);
    if (!edgesOnly && !hasEdges) { toast(pieces.some((x) => x.edge && x.loose) ? 'The edge pieces are on the board.' : 'All edge pieces are placed!'); return; }
    edgesOnly = !edgesOnly;
    elEdges.classList.toggle('active', edgesOnly);
    elEdges.setAttribute('aria-pressed', String(edgesOnly));
    page = 0;
    hideIdlePieces();
    renderTray(true, 1);
    toast(edgesOnly ? 'Showing edge pieces' : 'Showing all pieces');
  }

  function bindTraySwipe() {
    let sx = 0; let sy = 0; let id = null;
    elSlots.addEventListener('pointerdown', (e) => { if (e.target !== elSlots && !e.target.classList.contains('tray-empty')) return; id = e.pointerId; sx = e.clientX; sy = e.clientY; });
    const end = (e) => {
      if (id !== e.pointerId) return;
      id = null;
      const dx = e.clientX - sx;
      if (Math.abs(dx) > 40 && Math.abs(dx) > Math.abs(e.clientY - sy)) turnPage(dx < 0 ? 1 : -1);
    };
    elSlots.addEventListener('pointerup', end);
    elSlots.addEventListener('pointercancel', () => { id = null; });
  }

  // ------------------------------------------------------------------ peek (free reference picture)
  // Like the picture on a puzzle box: a small card that stays up while you play. Drag it
  // anywhere; tap it to switch between small and big. Free and unlimited.
  let syncPeek = () => {};
  function bindEye() {
    const st = save.peek;
    let d = null;
    const xy = { x: 0, y: 0 };
    const M = 12; // keep the card (and its close button) clear of the screen edges
    const room = () => ({
      w: Math.max(0, elStage.clientWidth - elPeek.offsetWidth - 2 * M),
      h: Math.max(0, elStage.clientHeight - elPeek.offsetHeight - 2 * M),
    });
    // x, y: offset inside the free room (0..room)
    const put = (x, y) => {
      xy.x = Math.round(x); xy.y = Math.round(y);
      elPeek.style.transform = `translate(${xy.x + M}px,${xy.y + M}px)`;
    };
    const place = () => {
      if (elPeek.hidden || !L) return;
      const w = Math.round(Math.min(elStage.clientWidth - 2 * M, Math.max(92, L.board * (st.big ? 0.62 : 0.3))));
      elPeek.style.width = w + 'px';
      const r = room();
      put(st.x * r.w, st.y * r.h);
    };
    syncPeek = () => {
      const open = !!st.open && !!L && !finished;
      elPeek.hidden = !open;
      elEye.setAttribute('aria-pressed', String(open));
      elEye.classList.toggle('active', open);
      if (open) place();
    };
    onTap(elEye, () => {
      if (!L || finished) return;
      st.open = !st.open;
      persist();
      syncPeek();
      haptic('tick');
    });
    onTap(elPeek.querySelector('.peek-x'), () => { st.open = false; persist(); syncPeek(); });
    elPeek.addEventListener('pointerdown', (e) => {
      if (d || e.target.closest('.peek-x')) return;
      e.preventDefault();
      d = { id: e.pointerId, sx: e.clientX, sy: e.clientY, x0: xy.x, y0: xy.y, moved: false };
      try { elPeek.setPointerCapture(e.pointerId); } catch { /* ignore */ }
    });
    elPeek.addEventListener('pointermove', (e) => {
      if (!d || e.pointerId !== d.id) return;
      const dx = e.clientX - d.sx, dy = e.clientY - d.sy;
      if (!d.moved && Math.hypot(dx, dy) < 8) return;
      d.moved = true;
      elPeek.classList.add('moving');
      const r = room();
      put(Math.max(0, Math.min(r.w, d.x0 + dx)), Math.max(0, Math.min(r.h, d.y0 + dy)));
    });
    const end = (e) => {
      if (!d || e.pointerId !== d.id) return;
      const moved = d.moved;
      d = null;
      elPeek.classList.remove('moving');
      if (e.type === 'pointercancel') { place(); return; }
      if (moved) {
        const r = room();
        st.x = r.w ? xy.x / r.w : 0;
        st.y = r.h ? xy.y / r.h : 0;
      } else {
        st.big = !st.big; // tap: small <-> big
        sfx.pop();
        place();
      }
      persist();
    };
    elPeek.addEventListener('pointerup', end);
    elPeek.addEventListener('pointercancel', end);
    elPeek.addEventListener('contextmenu', (e) => e.preventDefault());
  }

  // ------------------------------------------------------------------ drag
  function startDrag(e, pc) {
    if (drag || finished || busy || pc.placed || pc.busy || topModal()) return;
    if (e.button !== undefined && e.button !== 0) return;
    // a finger is already moving the board: this second finger pinches, it does not grab a piece
    if (boardPts?.size) return;
    e.preventDefault();
    removeTutorial();
    const origin = pc.loose ? { loose: { ...pc.loose } } : { tray: true };
    if (pc.loose) liftToLayer(pc);
    const lr = layerRect();
    drag = { pc, origin, id: e.pointerId, x: e.clientX - lr.left, y: e.clientY - lr.top, t0: performance.now(), lift: 0, raf: 0, lr };
    try { pc.el.setPointerCapture(e.pointerId); } catch { /* ignore */ }
    pc.el.classList.remove('in-tray', 'flying', 'snapping');
    pc.el.classList.add('dragging');
    pc.canvas.style.transform = `scale(${Z.z})`;
    sfx.pick();
    haptic('tick');
    const move = (ev) => {
      if (!drag || ev.pointerId !== drag.id) return;
      drag.x = ev.clientX - drag.lr.left;
      drag.y = ev.clientY - drag.lr.top;
      if (!drag.raf) drag.raf = requestAnimationFrame(frame);
    };
    const up = (ev) => { if (drag && ev.pointerId === drag.id) endDrag(ev.type === 'pointercancel'); };
    pc.el.addEventListener('pointermove', move);
    pc.el.addEventListener('pointerup', up);
    pc.el.addEventListener('pointercancel', up);
    drag.unbind = () => {
      pc.el?.removeEventListener('pointermove', move);
      pc.el?.removeEventListener('pointerup', up);
      pc.el?.removeEventListener('pointercancel', up);
    };
    frame();
    // keep the lift easing even without movement
    const ease = () => { if (!drag || drag.pc !== pc) return; frame(); if (drag.lift < 1) requestAnimationFrame(ease); };
    requestAnimationFrame(ease);
  }

  function frame() {
    if (!drag) return;
    drag.raf = 0;
    drag.lift = Math.min(1, (performance.now() - drag.t0) / 110);
    // lift the piece above the finger so it stays visible (at least ~40px for tiny cells)
    const lift = Math.max(L.s * Z.z * 0.55, 40) * drag.lift;
    place(drag.pc, drag.x, drag.y - lift);
  }

  function endDrag(cancelled) {
    const d = drag;
    if (!d) return;
    if (d.raf) cancelAnimationFrame(d.raf);
    d.unbind();
    drag = null;
    const pc = d.pc;
    pc.el.classList.remove('dragging');
    if (cancelled) { putBack(pc, d.origin); flushLayout(); return; }
    const t = targetCenter(pc);
    const dist = Math.hypot(pc.cx - t.x, pc.cy - t.y);
    const o = viewOrigin();
    const overBoard = pc.cx > o.x && pc.cx < o.x + L.board && pc.cy > o.y && pc.cy < o.y + L.board;
    if (overBoard && dist <= snapTolerance(L.s * Z.z)) { snap(pc, t, false, d.origin); return; }
    if (overBoard) {
      // not its spot: leave it on the board where it was dropped (no penalty, no hint)
      setLoose(pc, (pc.cx - o.x - Z.tx) / (L.s * Z.z), (pc.cy - o.y - Z.ty) / (L.s * Z.z));
      sfx.drop();
      haptic('light');
      saveProgress();
    } else {
      sfx.drop();
      toTray(pc);
      if (d.origin.loose) saveProgress();
    }
    flushLayout();
  }

  function cancelDrag() {
    if (!drag) return;
    const { pc, origin } = drag;
    drag.unbind();
    if (drag.raf) cancelAnimationFrame(drag.raf);
    drag = null;
    pc.el?.classList.remove('dragging');
    putBack(pc, origin);
  }

  function putBack(pc, origin) {
    if (origin?.loose) setLoose(pc, origin.loose.u, origin.loose.v);
    else toTray(pc);
  }

  /** Put pc into the tray, at the front of the current page so it lands where the player is looking. */
  function toTray(pc) {
    if (!pc.el || pc.placed) return;
    liftToLayer(pc);
    pc.loose = null;
    const idx = order.indexOf(pc.id);
    const pageIds = visibleList().slice(page * L.per, page * L.per + L.per);
    if (idx < 0 || !pageIds.includes(pc.id)) {
      if (idx >= 0) order.splice(idx, 1);
      const firstVisible = pageIds.find((id) => id !== pc.id);
      const at = firstVisible !== undefined ? order.indexOf(firstVisible) : 0;
      order.splice(Math.max(0, at), 0, pc.id);
    }
    pc.el.style.visibility = 'visible';
    pc.el.style.opacity = '1';
    pc.el.classList.remove('off');
    pc.el.classList.add('in-tray');
    fitHit(pc);
    renderTray(false);
  }

  // ------------------------------------------------------------------ snap / place
  function snap(pc, t, viaHint = false, origin = null) {
    pc.placed = true;
    pc.loose = null;
    placedCount++;
    const oi = order.indexOf(pc.id);
    if (oi >= 0) order.splice(oi, 1);
    // parked pieces on this spot make room: they take the snapped piece's old spot on the
    // board, or go back to the tray
    occupantsOf(pc).forEach((x, i) => {
      if (origin?.loose) setLoose(x, origin.loose.u + i * 0.18, origin.loose.v + i * 0.18, true);
      else toTray(x);
    });
    const now = performance.now();
    if (!viaHint) combo = now - lastSnap < COMBO_WINDOW ? combo + 1 : 1;
    else combo = Math.max(1, combo);
    lastSnap = now;
    pc.el.classList.remove('in-tray', 'flying');
    pc.el.classList.add('snapping', 'off');
    place(pc, t.x, t.y, Z.z);
    renderTray(false);
    updateProgress(true);
    saveProgress();
    later(() => {
      if (!pc.baked) bake(pc);
      if (pc.el) {
        pc.el.classList.remove('snapping');
        pc.canvas.style.transform = `scale(${Z.z * 1.12})`;
        later(() => { if (pc.el) pc.canvas.style.transform = `scale(${Z.z})`; }, 70);
        later(() => { pc.el?.remove(); pc.el = null; dropVisual(pc); }, 230);
      }
      const lr = layerRect();
      const fr = document.getElementById('fx').getBoundingClientRect();
      fx.burst(t.x + lr.left - fr.left, t.y + lr.top - fr.top, { count: combo >= 5 ? 20 : 12, size: Math.max(6, L.s * Z.z * 0.13), speed: 160 + L.s * Z.z * 1.2 });
      sfx.snap(combo);
      haptic(combo >= 5 ? 'heavy' : 'medium');
      if (COMBO_WORDS[combo]) popWord(COMBO_WORDS[combo]);
      if (!save.tutorialDone) { save.tutorialDone = true; persist(); }
      if (placedCount === n * n) later(complete, 260);
      else flushLayout();
    }, 110);
  }

  function popWord(word) {
    const br = elView.getBoundingClientRect();
    const rr = root.getBoundingClientRect();
    const el = h(`<div class="pop-word">${popWordSVG(word, Math.max(34, Math.min(52, L.board / 8)))}</div>`);
    el.style.top = (br.top - rr.top + br.height * 0.42) + 'px';
    root.appendChild(el);
    later(() => el.remove(), 1100);
  }

  function updateProgress(animate) {
    const total = n * n;
    elBar.style.width = `${(placedCount / total) * 100}%`;
    elLabel.textContent = `${placedCount} / ${total}`;
    elBar.style.transition = animate ? '' : 'none';
  }

  // ------------------------------------------------------------------ hints
  function updateHintBadge() {
    const b = elHint.querySelector('.badge');
    if (save.hints > 0) { b.className = 'badge'; b.textContent = save.hints; } else { b.className = 'badge coin-badge'; b.innerHTML = `${coinSVG()}${HINT_COST}`; }
  }

  function useHint() {
    if (!L || finished || busy || drag || placedCount >= n * n) return;
    const list = visibleList();
    const free = (i) => !pieces[i].busy && pieces[i].el;
    // a tray piece first (the page being looked at), otherwise one parked on the board
    const id = list.slice(page * L.per).find(free) ?? order.find(free);
    const pc = id !== undefined ? pieces[id] : pieces.find((x) => x.loose && !x.placed && !x.busy && x.el) || null;
    if (!pc) return; // every remaining piece is mid-animation: try again in a moment
    let paidWith;
    if (save.hints > 0) {
      save.hints--;
      paidWith = 'hint';
    } else {
      if (save.coins < HINT_COST) {
        sfx.wrong();
        haptic('error');
        toast(`A hint costs ${HINT_COST} gold.`);
        openShop({ tab: 'gold', onChange: updateHintBadge });
        return;
      }
      save.coins -= HINT_COST;
      paidWith = 'gold';
      refreshCoins(true);
    }
    hintsUsed++;
    persist();
    updateHintBadge();
    const origin = pc.loose ? { loose: { ...pc.loose } } : { tray: true };
    if (pc.loose) liftToLayer(pc);
    else if (pc.el.style.visibility === 'hidden') {
      const c = slotCenter(0);
      pc.el.classList.remove('in-tray');
      place(pc, c.x, c.y, L.trayScale);
      pc.el.style.visibility = 'visible';
      pc.el.style.opacity = '1';
      void pc.el.offsetWidth;
    }
    busy = true;
    sfx.whoosh();
    haptic('light');
    revealCell(pc);
    pc.busy = true;
    pc.el.classList.remove('in-tray', 'off');
    pc.el.classList.add('flying', 'hint-glow');
    later(() => {
      if (!pc.el || pc.placed) { busy = false; pc.busy = false; refund(paidWith); return; }
      const t = targetCenter(pc);
      flashTarget(pc);
      place(pc, t.x, t.y, Z.z);
      later(() => {
        pc.busy = false;
        pc.el?.classList.remove('hint-glow');
        busy = false;
        snap(pc, targetCenter(pc), true, origin);
      }, 270);
    }, Z.z > 1.01 ? 260 : 60);
  }

  function refund(paidWith) {
    hintsUsed = Math.max(0, hintsUsed - 1);
    if (paidWith === 'hint') save.hints++; else { save.coins += HINT_COST; refreshCoins(); }
    persist();
    updateHintBadge();
  }

  function flashTarget(pc) {
    const t = targetCenter(pc);
    const sz = L.s * Z.z;
    const f = h('<div class="target-flash"></div>');
    f.style.left = (t.x - sz / 2) + 'px';
    f.style.top = (t.y - sz / 2) + 'px';
    f.style.width = f.style.height = sz + 'px';
    elLayer.appendChild(f);
    later(() => f.remove(), 1250);
  }

  // ------------------------------------------------------------------ spread (Puzzle Pass) / gather (free)
  /** The Spread button turns into Gather while any unplaced piece is parked on the board. */
  function updateSpreadTool() {
    if (!elSpread) return;
    const g = pieces.some((x) => x.loose && !x.placed);
    if (g !== gatherMode) {
      gatherMode = g;
      elSpread.querySelector('svg.ico').outerHTML = g ? ICONS.gather : ICONS.spread;
      elSpread.nextElementSibling.textContent = g ? 'Gather' : 'Spread';
      elSpread.setAttribute('aria-label', g ? 'Bring every loose piece back to the tray' : 'Spread every piece on the board');
    }
    updateSpreadBadge();
  }
  function updateSpreadBadge() {
    const b = elSpread.querySelector('.badge');
    if (passActive() || gatherMode) { b.className = 'badge'; b.hidden = true; return; }
    b.hidden = false;
    const trial = spreadTrialsLeft() > 0;
    b.className = 'badge pass-badge';
    b.textContent = trial ? 'FREE' : 'PASS';
  }

  async function useSpread() {
    if (!L || finished || busy || drag) return;
    if (n * n - placedCount < 2) { toast('Only one piece left!'); return; }
    if (!passActive()) {
      const r = await openPassOffer();
      updateSpreadTool();
      if (!root.isConnected || finished || busy || drag) return;
      if (r === 'trial') { save.spreadTrials++; persist(); updateSpreadBadge(); }
      else if (r !== 'pass') return;
    }
    spreadAll();
  }

  /** Pour every unplaced piece onto the empty spots of the board, one piece per spot, none on its own spot. */
  function spreadAll() {
    removeTutorial();
    const rest = pieces.filter((x) => !x.placed && x.el && !x.busy);
    if (rest.length < 2) return;
    const ids = rest.map((x) => x.id);
    const cells = shuffle([...ids], Math.random); // a piece's own spot has the piece's id
    // one pass makes it a derangement: swapping a fixed point with its neighbour can't create a new one
    for (let i = 0; i < cells.length; i++) {
      if (cells[i] === ids[i]) { const j = (i + 1) % cells.length; [cells[i], cells[j]] = [cells[j], cells[i]]; }
    }
    if (edgesOnly) { edgesOnly = false; elEdges.classList.remove('active'); elEdges.setAttribute('aria-pressed', 'false'); }
    order = []; // emptied up front so each setLoose skips its tray re-render
    // a few dozen pieces pop in one by one; a big board fades in as one layer (hundreds of
    // separately animated pieces stutter on mid-range phones)
    const each = rest.length <= SPREAD_EACH_MAX;
    rest.forEach((pc, i) => {
      const cell = cells[i];
      setLoose(pc, (cell % n) + 0.5, Math.floor(cell / n) + 0.5);
      if (each) {
        pc.el.style.animationDelay = `${Math.round(Math.random() * 320)}ms`;
        pc.el.classList.add('spread-in');
      }
    });
    if (each) later(() => rest.forEach((pc) => { pc.el?.classList.remove('spread-in'); if (pc.el) pc.el.style.animationDelay = ''; }), 900);
    else {
      elLoose.classList.remove('spread-in-all');
      void elLoose.offsetWidth;
      elLoose.classList.add('spread-in-all');
      later(() => elLoose.classList.remove('spread-in-all'), 600);
    }
    page = 0;
    renderTray(false);
    sfx.whoosh();
    haptic('medium');
    saveProgress();
  }

  /** Bring every unplaced piece parked on the board back to the front of the tray (free; placed pieces stay). */
  function gatherAll() {
    if (!L || finished || busy || drag) return;
    removeTutorial();
    const back = shuffle(pieces.filter((x) => x.loose && !x.placed && x.el && !x.busy), Math.random);
    if (!back.length) return;
    for (const pc of back) {
      pc.loose = null;
      elLayer.appendChild(pc.el);
      pc.el.classList.remove('glide', 'spread-in');
      pc.el.classList.add('off');
      pc.el.style.visibility = 'hidden'; // renderTray pops the first page in
      fitHit(pc);
    }
    if (edgesOnly) { edgesOnly = false; elEdges.classList.remove('active'); elEdges.setAttribute('aria-pressed', 'false'); }
    order = [...back.map((x) => x.id), ...order];
    page = 0;
    hideIdlePieces();
    renderTray(true, -1);
    sfx.whoosh();
    haptic('medium');
    saveProgress(true);
    toast(back.length === 1 ? '1 piece is back in the tray.' : `${back.length} pieces are back in the tray.`);
  }

  // ------------------------------------------------------------------ tutorial hand
  function showTutorial() {
    if (!root.isConnected || placedCount > 0 || drag) return;
    const list = visibleList();
    const pc = pieces[list[0]];
    if (!pc?.el) return;
    const from = slotCenter(0);
    const to = targetCenter(pc);
    tutorialHand = h(`<div class="tutorial-hand"><svg viewBox="0 0 64 64" width="64" height="64" aria-hidden="true"><path d="M24 6a5 5 0 0 1 5 5v17l3-1a5 5 0 0 1 4 1 5 5 0 0 1 6 2 5 5 0 0 1 7 4v12c0 8-6 14-14 14h-4c-5 0-9-2-12-6l-9-12a5 5 0 0 1 7-7l2 2V11a5 5 0 0 1 5-5Z" fill="#fff" stroke="#173A7A" stroke-width="3.5" stroke-linejoin="round"/></svg><div class="tutorial-tip">Drag the piece to its spot!</div></div>`);
    tutorialHand.style.position = 'absolute';
    tutorialHand.style.left = '0';
    tutorialHand.style.top = '0';
    tutorialHand.style.zIndex = '35';
    tutorialHand.style.pointerEvents = 'none';
    elLayer.appendChild(tutorialHand);
    pc.el.classList.add('hint-glow');
    tutorialHand._pc = pc;
    tutorialHand.animate([
      { transform: `translate(${from.x - 18}px, ${from.y - 6}px) scale(1)`, opacity: 0 },
      { transform: `translate(${from.x - 18}px, ${from.y - 6}px) scale(.88)`, opacity: 1, offset: 0.15 },
      { transform: `translate(${to.x - 18}px, ${to.y - 6}px) scale(.88)`, opacity: 1, offset: 0.7 },
      { transform: `translate(${to.x - 18}px, ${to.y - 6}px) scale(1)`, opacity: 0 },
    ], { duration: 1900, iterations: Infinity, easing: 'ease-in-out' });
  }
  function removeTutorial() {
    if (!tutorialHand) return;
    tutorialHand._pc?.el?.classList.remove('hint-glow');
    tutorialHand.remove();
    tutorialHand = null;
  }

  // ------------------------------------------------------------------ persistence
  /** Every stage / photo keeps its own run, so opening another puzzle never wipes this one. */
  function saveProgress(force = false) {
    if (!pieces.length || !p) return;
    updateSpreadTool();
    const map = p.mode === 'stage' ? save.stageProgress : p.mode === 'gallery' ? save.galleryProgress : save.photoProgress;
    const key = p.mode === 'stage' ? p.stage : p.mode === 'gallery' ? p.galleryId : p.photoId;
    if (!key) return;
    if (settled || finished) { if (map[key]) { delete map[key]; persist(); } return; }
    // nothing done yet: keep whatever older run is stored (don't clobber it with an empty one)
    const loose = pieces.filter((x) => x.loose && !x.placed).map((x) => [x.id, Math.round(x.loose.u * 100) / 100, Math.round(x.loose.v * 100) / 100]);
    // (but a stored copy of this same run must follow it, e.g. after its last parked piece went back)
    if (!force && placedCount === 0 && !loose.length && hintsUsed === 0 && map[key]?.seed !== seed) return;
    const run = { seed, placed: pieces.filter((x) => x.placed).map((x) => x.id), loose, hintsUsed, t: Date.now() };
    map[key] = p.mode === 'stage' ? run : { grid: n, ...run };
    pruneRuns(map);
    // the lobby continues whatever the player last actually worked on
    save.last = p.mode === 'stage' ? { kind: 'stage', stage: p.stage } : p.mode === 'gallery' ? { kind: 'gallery', id: p.galleryId } : { kind: 'photo', id: p.photoId };
    persist();
  }

  // ------------------------------------------------------------------ completion
  /** Grant the rewards exactly once (also used when the player leaves during the win animation). */
  function settle() {
    if (settled) return settled;
    const total = n * n;
    const stars = starsFor(assistsFor(hintsUsed), total);
    let reward = 0;
    let firstClear = false;
    if (p.mode === 'stage') {
      firstClear = !(save.stars[p.stage] > 0);
      reward = stageReward(firstClear);
      save.stars[p.stage] = Math.max(save.stars[p.stage] || 0, stars);
      save.unlocked = Math.max(save.unlocked, Math.min(STAGE_COUNT, p.stage + 1));
      delete save.stageProgress[p.stage];
      // the lobby then offers the next level to beat
      save.last = { kind: 'stage', stage: Math.min(save.unlocked, STAGE_COUNT) };
    } else if (p.mode === 'gallery') {
      const prev = save.galleryStars[p.galleryId] || {};
      firstClear = !(prev[n] > 0);
      reward = photoReward(n, firstClear);
      save.galleryStars[p.galleryId] = { ...prev, [n]: Math.max(stars, prev[n] || 0) };
      delete save.galleryProgress[p.galleryId];
    } else {
      const prev = p.photoStars || {};
      firstClear = !(prev[n] > 0);
      reward = photoReward(n, firstClear);
      const next = { ...prev, [n]: Math.max(stars, prev[n] || 0) };
      p.photoStars = next;
      if (p.photoId) {
        updatePhoto(p.photoId, { stars: next, grid: n });
        delete save.photoProgress[p.photoId];
      }
    }
    save.coins += reward;
    persist(true);
    settled = { stars, reward, firstClear };
    return settled;
  }

  async function complete() {
    if (finished) return;
    finished = true;
    syncPeek(); // the finished picture shows on the board itself
    busy = true;
    removeTutorial();
    if (Z.z > 1.01) zoomAt(1, L.board / 2, L.board / 2, true);
    const { stars, reward, firstClear } = settle();

    elBoard.classList.add('done');
    elTray.classList.add('done');
    elFrame.classList.add('done');
    sfx.win();
    haptic('success');
    const fr = document.getElementById('fx').getBoundingClientRect();
    const br = elView.getBoundingClientRect();
    fx.burst(br.left - fr.left + br.width / 2, br.top - fr.top + br.height / 2, { count: 26, size: 10, speed: 360 });
    later(() => fx.confetti(), 250);
    stopMagic();
    if (p.magic && p.magic !== 'none') startMagic(1);
    // let the finished picture be admired before the popup
    await wait(1800);
    if (!root.isConnected) return;
    showWin(stars, reward, firstClear);
  }

  function showWin(stars, reward, firstClear) {
    const art = p.art;
    const isLast = p.mode === 'stage' && p.stage >= STAGE_COUNT;
    const nextGrid = p.mode !== 'stage' ? PHOTO_GRIDS.find((g) => g > n) : 0;
    let primary;
    if (p.mode === 'stage') primary = isLast ? '<button class="btn btn-green btn-lg btn-block" data-w="home">More soon!</button>' : '<button class="btn btn-green btn-lg btn-block" data-w="next">Next Level</button>';
    else primary = nextGrid ? `<button class="btn btn-green btn-lg btn-block" data-w="bigger">Try ${nextGrid}×${nextGrid}</button>` : '<button class="btn btn-green btn-lg btn-block" data-w="again">Play Again</button>';
    const body = h(`<div>
        <div class="win-stars">${starSVG(stars >= 1)}${starSVG(stars >= 2)}${starSVG(stars >= 3)}</div>
        <div class="otext win-title">${stars === 3 ? 'Perfect!' : 'You win!'}</div>
        ${art ? `<div class="win-art"><img src="${esc(art.thumb || art.file)}" alt=""><div><div class="t">${esc(art.title)}</div><div class="a">${esc(art.artist)}${art.date ? ', ' + esc(art.date) : ''}</div></div></div>` : ''}
        <div class="reward">${coinSVG()}<span>+<span class="rv">0</span></span>${firstClear ? '' : '<small>replay</small>'}</div>
        <div class="actions" style="margin-top:20px">
          ${primary}
          <div class="actions-row" style="margin-top:0">
            <button class="btn btn-blue btn-round" data-w="home" aria-label="Home">${ICONS.home}</button>
            <button class="btn btn-orange btn-round" data-w="replay" aria-label="Replay">${ICONS.restart}</button>
            <button class="btn btn-purple btn-round" data-view aria-label="Hold to see the picture">${ICONS.eye}</button>
            ${p.mode === 'photo' ? `<button class="btn btn-pink btn-round" data-w="photo" aria-label="My photos">${ICONS.image}</button>` : ''}
            ${p.mode === 'gallery' ? `<button class="btn btn-pink btn-round" data-w="photo" aria-label="Gallery">${ICONS.gallery}</button>` : ''}
          </div>
        </div>
      </div>`);
    const m = openModal({ body, closable: false, cls: 'win', backdropCls: 'win-backdrop', beforeInner: '<div class="rays"></div>' });
    // stars sit on the frame edge, outside the scrollable inner panel
    m.el.querySelector('.modal').appendChild(body.querySelector('.win-stars'));
    const starsEls = m.el.querySelectorAll('.win-stars svg');
    starsEls.forEach((s, i) => later(() => {
      s.classList.add('show');
      if (i < stars) { sfx.star(i); haptic('medium'); } else { sfx.pop(); }
    }, 350 + i * 300));
    later(async () => {
      sfx.coin();
      await countUp(body.querySelector('.rv'), 0, reward, 600);
      refreshCoins(true);
    }, 350 + 3 * 300 + 100);
    // hold the eye to look at the finished picture behind the popup
    const view = body.querySelector('[data-view]');
    const seeOn = (e) => { e.preventDefault(); m.el.classList.add('see-through'); };
    const seeOff = () => m.el.classList.remove('see-through');
    view.addEventListener('pointerdown', seeOn);
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((t) => view.addEventListener(t, seeOff));
    body.querySelectorAll('[data-w]').forEach((b) => onTap(b, () => {
      const w = b.dataset.w;
      m.close();
      if (w === 'next') nav.go('game', stageParams(p.stage + 1), { replace: true });
      else if (w === 'replay' || w === 'again') nav.go('game', restartParams(), { replace: true });
      else if (w === 'bigger') nav.go('game', { ...p, grid: nextGrid, seed: 0, restore: null }, { replace: true });
      else if (w === 'photo') nav.back();
      else nav.home();
    }));
  }

  function restartParams() {
    if (p.mode === 'stage') return stageParams(p.stage, true);
    if (p.photoId) delete save.photoProgress[p.photoId];
    if (p.galleryId) delete save.galleryProgress[p.galleryId];
    persist();
    return { ...p, seed: 0, restore: null };
  }

  // ------------------------------------------------------------------ magic effects
  function startMagic(intensity) {
    if (magic || !p.magic || p.magic === 'none') return;
    import('../effects.js').then((m) => {
      if (!root.isConnected || magic) return;
      try { magic = m.attachMagic(elBoard, p.magic, { intensity }); } catch (e) { console.error(e); }
    }).catch((e) => console.error(e));
  }
  function stopMagic() {
    try { magic?.destroy(); } catch { /* ignore */ }
    magic = null;
  }

  // ------------------------------------------------------------------ pause / leave
  function openPause() {
    if (finished) return;
    cancelDrag();
    const body = h(`<div>
        <div class="actions">
          <button class="btn btn-green btn-lg btn-block" data-a="resume">${ICONS.play} Resume</button>
          <button class="btn btn-orange btn-block" data-a="restart">${ICONS.restart} Restart</button>
          <button class="btn btn-blue btn-block" data-a="home">${ICONS.home} ${p.mode === 'stage' ? 'Levels' : p.mode === 'gallery' ? 'Gallery' : 'My Photos'}</button>
        </div>
        <p class="hint-text">Your progress is saved automatically.</p>
        <div class="actions-row">
          <button class="btn btn-purple btn-round" data-a="sound" aria-label="Sound">${save.settings.sound ? ICONS.soundOn : ICONS.soundOff}</button>
          <button class="btn btn-purple btn-round" data-a="vib" aria-label="Vibration">${ICONS.vibrate}</button>
        </div>
      </div>`);
    const m = openModal({ title: 'Paused', ribbonColor: 'blue', body });
    const vib = body.querySelector('[data-a=vib]');
    const snd = body.querySelector('[data-a=sound]');
    const syncVib = () => { vib.classList.toggle('disabled', !save.settings.haptics); };
    syncVib();
    onTap(body.querySelector('[data-a=resume]'), () => m.close());
    onTap(body.querySelector('[data-a=restart]'), async () => {
      m.close();
      const ok = await confirmModal({ title: 'Restart?', text: 'Start this puzzle over from the beginning?', yes: 'Restart' });
      if (ok && root.isConnected) nav.go('game', restartParams(), { replace: true });
    });
    onTap(body.querySelector('[data-a=home]'), () => { m.close(); leave(); });
    onTap(snd, () => {
      save.settings.sound = !save.settings.sound;
      persist();
      snd.innerHTML = save.settings.sound ? ICONS.soundOn : ICONS.soundOff;
      if (save.settings.sound) sfx.click();
    }, { sound: false });
    onTap(vib, () => { save.settings.haptics = !save.settings.haptics; persist(); syncVib(); haptic('medium'); }, { vib: false });
  }

  function leave() {
    if (!root.isConnected) return;
    nav.back();
  }

  function onBack() {
    const m = topModal();
    if (m) { if (m.closable) m.close(); return true; }
    if (drag) { cancelDrag(); return true; }
    if (finished) { nav.back(); return true; }
    openPause();
    return true;
  }

  function onPause() { cancelDrag(); saveProgress(); }

  return { mount, unmount, onBack, onPause };
}

export function stageParams(stage, fresh = false) {
  const art = artFor(stage);
  if (fresh && save.stageProgress[stage]) { delete save.stageProgress[stage]; persist(); }
  const run = save.stageProgress[stage] || null;
  return {
    mode: 'stage',
    stage,
    grid: gridFor(stage),
    imageUrl: art?.file,
    art,
    seed: run ? run.seed : 0,
    restore: run,
  };
}
