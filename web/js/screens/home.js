// Lobby: always shows the puzzle you were last playing, ready to continue.
import { ICONS, logoSVG, ribbon, starSVG } from '../icons.js';
import { h, onTap, walletBar } from '../ui.js';
import { save, persist, totalStars, getPhoto } from '../storage.js';
import { STAGE_COUNT, gridFor, artFor } from '../levels.js';
import { mulberry32, makeEdges, piecePath } from '../puzzle/shapes.js';
import { openShop, bonusReady } from './shop.js';
import { openAttendance, canCheckIn } from './attend.js';
import { openSettings } from './settings.js';
import { stageParams } from './game.js';
import { photoGameParams, urlFor } from './photo.js';
import { galleryParams } from './gallery.js';
import { galleryById } from '../data/gallery.js';

let autoDailyShown = false; // once per app session

export function createHomeScreen() {
  let root;
  let nav;
  let magic = null;

  /** What "Continue" opens: the last photo puzzle, else the last / next stage. */
  async function resolveTarget() {
    const l = save.last;
    if (l?.kind === 'photo') {
      const entry = await getPhoto(l.id);
      if (entry) return { kind: 'photo', entry };
    }
    if (l?.kind === 'gallery') {
      const entry = galleryById(l.id);
      if (entry) return { kind: 'gallery', entry };
    }
    const frontier = Math.min(save.unlocked, STAGE_COUNT);
    const stage = l?.kind === 'stage' ? Math.min(l.stage, frontier) : frontier;
    return { kind: 'stage', stage };
  }

  function mount(container, _params, navigator) {
    nav = navigator;
    root = h(`<section class="screen home">
        <div class="topbar">
          <div class="wallet-slot"></div>
          <button class="btn btn-blue btn-round" data-a="settings" aria-label="Settings">${ICONS.gear}</button>
        </div>
        <div class="home-side">
          <button class="btn btn-pink btn-round side-btn" data-a="daily" aria-label="Daily gift">${ICONS.calendar}<span class="side-lbl">Daily</span></button>
          <button class="btn btn-green btn-round side-btn" data-a="shop" aria-label="Shop">${ICONS.shop}<span class="side-lbl">Shop</span></button>
        </div>
        <div class="home-body">
          ${logoSVG()}
          <div class="feature panel">
            <div class="feature-img"><img class="fx-media" alt="" decoding="async"><canvas></canvas></div>
            <div class="feature-meta"></div>
          </div>
          <div class="home-actions">
            <button class="btn btn-green btn-xl btn-block" data-a="play" disabled>
              <span class="stack"><span class="play-txt">Play</span><span class="sub"></span></span>
            </button>
            <div class="home-row">
              <button class="btn btn-blue" data-a="levels">${ICONS.grid}<span>Levels</span></button>
              <button class="btn btn-purple" data-a="gallery">${ICONS.gallery}<span>Gallery</span></button>
              <button class="btn btn-pink" data-a="photo">${ICONS.camera}<span>My Photos</span>${save.seenPhotos ? '' : '<span class="badge new">NEW</span>'}</button>
            </div>
          </div>
          <div class="home-foot">${starSVG(true)}<span>${totalStars()} / ${STAGE_COUNT * 3}</span></div>
        </div>
      </section>`);
    root.querySelector('.wallet-slot').appendChild(walletBar((k) => openShop({ tab: k === 'gems' ? 'gems' : 'gold', onChange: refreshBadges })));
    container.appendChild(root);

    onTap(root.querySelector('[data-a=levels]'), () => nav.go('levels'));
    onTap(root.querySelector('[data-a=gallery]'), () => nav.go('gallery'));
    onTap(root.querySelector('[data-a=photo]'), () => {
      if (!save.seenPhotos) { save.seenPhotos = true; persist(); }
      nav.go('photo');
    });
    onTap(root.querySelector('[data-a=settings]'), () => openSettings(nav));
    onTap(root.querySelector('[data-a=daily]'), () => openAttendance({ onChange: refreshBadges }));
    onTap(root.querySelector('[data-a=shop]'), () => openShop({ onChange: refreshBadges }));
    refreshBadges();
    fill();

    if (!autoDailyShown && canCheckIn()) {
      autoDailyShown = true;
      setTimeout(() => { if (root.isConnected) openAttendance({ onChange: refreshBadges }); }, 600);
    }
  }

  function refreshBadges() {
    if (!root?.isConnected) return;
    const mark = (sel, on) => {
      const b = root.querySelector(sel);
      let dot = b.querySelector('.dot');
      if (on && !dot) { dot = h('<span class="badge dot">!</span>'); b.appendChild(dot); } else if (!on && dot) dot.remove();
    };
    mark('[data-a=daily]', canCheckIn());
    mark('[data-a=shop]', bonusReady());
  }

  async function fill() {
    const t = await resolveTarget();
    if (!root.isConnected) return;
    const img = root.querySelector('.feature-img img');
    const cv = root.querySelector('.feature-img canvas');
    const meta = root.querySelector('.feature-meta');
    const playBtn = root.querySelector('[data-a=play]');
    const txt = root.querySelector('.play-txt');
    const sub = root.querySelector('[data-a=play] .sub');
    let grid; let run; let go;
    if (t.kind === 'photo') {
      run = save.photoProgress[t.entry.id];
      grid = run?.grid || t.entry.grid || 5;
      img.src = urlFor(t.entry);
      root.querySelector('.feature').insertAdjacentHTML('beforeend', `<div class="feature-tag">${ribbon('My Photo', 'orange')}</div>`);
      meta.textContent = `${grid}×${grid} photo puzzle`;
      go = () => nav.go('game', photoGameParams(t.entry, grid));
      if (t.entry.magic && t.entry.magic !== 'none') {
        import('../effects.js').then((m) => { if (root.isConnected) magic = m.attachMagic(root.querySelector('.feature-img'), t.entry.magic, { intensity: 0.9 }); }).catch(() => {});
      }
    } else if (t.kind === 'gallery') {
      run = save.galleryProgress[t.entry.id];
      grid = run?.grid || 5;
      img.src = t.entry.thumb;
      root.querySelector('.feature').insertAdjacentHTML('beforeend', `<div class="feature-tag">${ribbon('Gallery', 'blue')}</div>`);
      meta.textContent = t.entry.title;
      go = () => nav.go('game', galleryParams(t.entry, grid));
    } else {
      const art = artFor(t.stage);
      run = save.stageProgress[t.stage];
      grid = gridFor(t.stage);
      img.src = art?.thumb || art?.file || '';
      root.querySelector('.feature').insertAdjacentHTML('beforeend', `<div class="feature-tag">${ribbon(`Level ${t.stage}`, 'pink')}</div>`);
      meta.textContent = art ? `${art.title}` : '';
      go = () => nav.go('game', stageParams(t.stage));
    }
    const total = grid * grid;
    txt.textContent = run ? 'Continue' : 'Play';
    sub.textContent = run ? `${grid}×${grid} · ${run.placed.length} / ${total} placed` : `${grid}×${grid} · ${total} pieces`;
    if (run) {
      const prog = h(`<div class="feature-progress"><div class="bar" style="width:${(run.placed.length / total) * 100}%"></div></div>`);
      root.querySelector('.feature').appendChild(prog);
    }
    playBtn.disabled = false;
    onTap(playBtn, go, { vib: 'medium' });
    requestAnimationFrame(() => drawCuts(cv, grid, t.kind === 'stage' ? t.stage : 7, run));
    meta.title = meta.textContent;
  }

  function drawCuts(cv, grid, seed, run) {
    const r = cv.getBoundingClientRect();
    if (!r.width) return;
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    cv.width = Math.round(r.width * dpr);
    cv.height = Math.round(r.height * dpr);
    const ctx = cv.getContext('2d');
    ctx.scale(dpr, dpr);
    const s = r.width / grid;
    const E = makeEdges(grid, mulberry32(seed * 7919));
    const placed = new Set(run?.placed || []);
    // cover the pieces that are still missing, so the card shows real progress
    if (run) {
      const miss = new Path2D();
      for (let y = 0; y < grid; y++) for (let x = 0; x < grid; x++) if (!placed.has(y * grid + x)) miss.addPath(piecePath(E, y, x, s));
      ctx.fillStyle = 'rgba(255,244,222,.82)';
      ctx.fill(miss);
    }
    const all = new Path2D();
    for (let y = 0; y < grid; y++) for (let x = 0; x < grid; x++) all.addPath(piecePath(E, y, x, s));
    ctx.lineJoin = 'round';
    ctx.lineWidth = grid > 10 ? 1.2 : 2.4;
    ctx.strokeStyle = 'rgba(255,255,255,.55)';
    ctx.stroke(all);
    ctx.lineWidth = grid > 10 ? 0.6 : 1;
    ctx.strokeStyle = 'rgba(60,30,5,.35)';
    ctx.stroke(all);
    if (!run) {
      // one piece "lifted" for flavour
      const p = piecePath(E, Math.floor(grid / 2), grid - 2, s);
      ctx.fillStyle = 'rgba(255,244,222,.92)';
      ctx.fill(p);
    }
  }

  function unmount() { magic?.destroy(); magic = null; root?.remove(); }
  function onBack() { return false; }
  return { mount, unmount, onBack };
}
