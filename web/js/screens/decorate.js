// Decorate a photo puzzle: picture Style (baked into the image) + live Magic.
// Premium looks can be tried before buying; unlocks are permanent and work on
// every photo. A new photo is created here (1000 gold, all 4 sizes included).
import { ICONS, ribbon, coinSVG, gemSVG } from '../icons.js';
import { h, esc, onTap, toast, refreshCoins, walletBar } from '../ui.js';
import { save, persist, addPhoto, getPhoto, updatePhoto } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { fx } from '../fx.js';
import { PHOTO_COST } from '../levels.js';
import { STYLES, MAGICS, applyStyle, stylePreview, attachMagic } from '../effects.js';
import { openShop } from './shop.js';
import { SIZES, photoGameParams, dropUrl, OUT_SIZE } from './photo.js';

const PREVIEW = 640;

async function decodeBlob(blob) {
  if ('createImageBitmap' in window) {
    try { return await createImageBitmap(blob); } catch { /* fall through */ }
  }
  const url = URL.createObjectURL(blob);
  try {
    const im = new Image();
    im.src = url;
    await im.decode();
    return im;
  } finally {
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  }
}

const owns = (kind, id) => save.owned[kind].includes(id);

export function createDecorateScreen() {
  let root;
  let nav;
  let src = null;     // decoded original
  let entry = null;   // existing photo (edit mode)
  let blob = null;    // original blob (new photo)
  let style = 'original';
  let magicId = 'none';
  let grid = 5;
  let magic = null;
  let busy = false;
  let elMedia; let elCta; let elLock;

  async function mount(container, params, navigator) {
    nav = navigator;
    const isNew = !params.id;
    root = h(`<section class="screen decorate">
        <div class="topbar">
          <button class="btn btn-blue btn-round" data-a="back" aria-label="Back">${ICONS.back}</button>
          ${ribbon(isNew ? 'Make It Magic' : 'Decorate', 'purple')}
          <div class="topbar-spacer"></div>
        </div>
        <div class="wallet-row"></div>
        <div class="deco-body">
          <div class="board-frame deco-frame"><div class="deco-media"><canvas class="fx-media"></canvas></div><div class="deco-lock" hidden>${ICONS.lock}<span>Preview</span></div></div>
          <div class="deco-sec"><div class="deco-h">Style</div><div class="deco-row" data-row="style"></div></div>
          <div class="deco-sec"><div class="deco-h">Magic <small>moves &amp; shines!</small></div><div class="deco-row" data-row="magic"></div></div>
          ${isNew ? `<div class="deco-sec"><div class="deco-h">Size <small>all 4 sizes included</small></div><div class="size-chips" role="group" aria-label="Puzzle size">${SIZES.map((s) => `<button class="chip size-chip" data-g="${s.grid}" aria-pressed="${s.grid === grid}"><b>${s.grid}×${s.grid}</b><small>${s.name}</small></button>`).join('')}</div></div>` : ''}
        </div>
        <div class="photo-cta"><button class="btn btn-green btn-xl btn-block" data-a="cta"></button></div>
      </section>`);
    root.querySelector('.wallet-row').appendChild(walletBar((k) => openShop({ tab: k === 'gems' ? 'gems' : 'gold', onChange: syncCta })));
    container.appendChild(root);
    elMedia = root.querySelector('.deco-media canvas');
    elCta = root.querySelector('[data-a=cta]');
    elLock = root.querySelector('.deco-lock');
    onTap(root.querySelector('[data-a=back]'), () => nav.back());
    onTap(elCta, () => cta(isNew), { vib: 'medium', sound: false });
    root.querySelectorAll('.size-chip').forEach((c) => onTap(c, () => {
      grid = Number(c.dataset.g);
      root.querySelectorAll('.size-chip').forEach((x) => x.setAttribute('aria-pressed', String(x === c)));
    }));
    elCta.disabled = true;

    try {
      if (isNew) {
        blob = params.blob;
      } else {
        entry = await getPhoto(params.id);
        if (!entry) throw new Error('missing');
        blob = entry.blob;
        style = entry.style || 'original';
        magicId = entry.magic || 'none';
      }
      src = await decodeBlob(blob);
    } catch {
      if (!root.isConnected) return;
      toast("Sorry, we couldn't open that picture.");
      nav.back();
      return;
    }
    if (!root.isConnected) return;
    buildRows();
    renderPreview();
    syncCta();
  }

  function chip(kind, it) {
    const owned = owns(kind === 'style' ? 'styles' : 'magics', it.id);
    const price = owned ? '' : `<span class="deco-price">${gemSVG()}${it.price}</span>`;
    const badge = it.badge && !owned ? `<span class="deco-badge">${esc(it.badge)}</span>` : '';
    const thumb = kind === 'style'
      ? '<canvas class="deco-thumb"></canvas>'
      : `<span class="deco-thumb magic-thumb" style="--m1:${it.colors[0]};--m2:${it.colors[1]}">${it.id === 'none' ? '' : ICONS.wand}</span>`;
    return `<button class="deco-chip${owned ? ' owned' : ''}" data-kind="${kind}" data-id="${it.id}" aria-pressed="false">${badge}${thumb}<span class="deco-name">${esc(it.name)}</span>${price}</button>`;
  }

  function buildRows() {
    const rs = root.querySelector('[data-row=style]');
    const rm = root.querySelector('[data-row=magic]');
    rs.innerHTML = STYLES.map((s) => chip('style', s)).join('');
    rm.innerHTML = MAGICS.map((m) => chip('magic', m)).join('');
    // tiny real previews of each style (spread over frames so the screen opens instantly)
    const cvs = [...rs.querySelectorAll('canvas.deco-thumb')];
    const dpr = Math.min(2, window.devicePixelRatio || 1);
    cvs.forEach((cv, i) => setTimeout(() => {
      if (!root.isConnected) return;
      const pv = stylePreview(src, STYLES[i].id, Math.round(56 * dpr));
      cv.width = pv.width; cv.height = pv.height;
      cv.getContext('2d').drawImage(pv, 0, 0);
    }, 30 + i * 40));
    root.querySelectorAll('.deco-chip').forEach((c) => onTap(c, () => pick(c.dataset.kind, c.dataset.id)));
    syncChips();
  }

  function syncChips() {
    root.querySelectorAll('.deco-chip').forEach((c) => {
      const sel = c.dataset.kind === 'style' ? style : magicId;
      c.setAttribute('aria-pressed', String(c.dataset.id === sel));
      const owned = owns(c.dataset.kind === 'style' ? 'styles' : 'magics', c.dataset.id);
      c.classList.toggle('owned', owned);
      if (owned) c.querySelectorAll('.deco-price, .deco-badge').forEach((x) => x.remove());
    });
  }

  function pick(kind, id) {
    if (busy) return;
    if (kind === 'style') { if (style === id) return; style = id; renderPreview(); } else { if (magicId === id) return; magicId = id; applyMagicPreview(); }
    syncChips();
    syncCta();
  }

  function renderPreview() {
    elMedia.parentElement.classList.add('working');
    // yield a frame so the "working" shimmer shows before the pixel work
    requestAnimationFrame(() => setTimeout(() => {
      if (!root.isConnected || !src) return;
      const cv = applyStyle(src, style, PREVIEW);
      elMedia.width = cv.width;
      elMedia.height = cv.height;
      elMedia.getContext('2d').drawImage(cv, 0, 0);
      elMedia.parentElement.classList.remove('working');
      applyMagicPreview(); // sparkle picks highlights from the picture
    }, 0));
  }

  function applyMagicPreview() {
    magic?.destroy();
    magic = null;
    if (magicId !== 'none') magic = attachMagic(elMedia.parentElement, magicId, { intensity: 1 });
  }

  function lockedCost() {
    let gems = 0;
    if (!owns('styles', style)) gems += STYLES.find((s) => s.id === style)?.price || 0;
    if (!owns('magics', magicId)) gems += MAGICS.find((m) => m.id === magicId)?.price || 0;
    return gems;
  }

  function syncCta() {
    if (!root?.isConnected || !src) return;
    const gems = lockedCost();
    elLock.hidden = gems === 0;
    elCta.disabled = false;
    elCta.classList.remove('btn-green', 'btn-purple');
    if (gems) {
      elCta.classList.add('btn-purple');
      elCta.innerHTML = `<span class="stack">${ICONS.lock} Unlock<span class="sub">${gemSVG('inline-coin')} ${gems}</span></span>`;
    } else if (!entry) {
      elCta.classList.add('btn-green');
      elCta.innerHTML = save.photoTickets > 0
        ? `<span class="stack">${ICONS.play} Create Puzzle<span class="sub">${ICONS.gift} FREE</span></span>`
        : `<span class="stack">${ICONS.play} Create Puzzle<span class="sub">${coinSVG('inline-coin')} ${PHOTO_COST}</span></span>`;
    } else {
      elCta.classList.add('btn-green');
      elCta.innerHTML = `${ICONS.check} Save`;
    }
  }

  async function cta(isNew) {
    if (busy || !src) return;
    const gems = lockedCost();
    if (gems) return unlock(gems);
    const free = isNew && save.photoTickets > 0;
    if (isNew && !free && save.coins < PHOTO_COST) {
      sfx.wrong();
      toast(`You need ${PHOTO_COST} gold to create a photo puzzle.`);
      openShop({ tab: 'gold', onChange: syncCta });
      return;
    }
    busy = true;
    elCta.disabled = true;
    elCta.classList.add('working');
    sfx.whoosh();
    try {
      const view = style === 'original' ? null : await toJpeg(applyStyle(src, style, OUT_SIZE));
      if (isNew) {
        const e = await addPhoto(blob, { style, magic: magicId, view });
        // charge only once the puzzle is safely stored (a free ticket first, else gold)
        if (free) save.photoTickets--;
        else save.coins -= PHOTO_COST;
        persist(true);
        refreshCoins(true);
        sfx.coin();
        haptic('success');
        if (!root.isConnected) return;
        nav.go('game', photoGameParams(e, grid), { popTo: 'photo' });
      } else {
        await updatePhoto(entry.id, { style, magic: magicId, view });
        dropUrl(entry.id);
        haptic('success');
        toast('Saved!');
        if (root.isConnected) nav.back();
      }
    } catch (err) {
      console.error(err);
      toast("Couldn't save this photo. Please free up some space and try again.");
    } finally {
      busy = false;
      if (root.isConnected) { elCta.disabled = false; elCta.classList.remove('working'); }
    }
  }

  function unlock(gems) {
    if (save.gems < gems) {
      sfx.wrong();
      toast('Not enough gems.');
      openShop({ tab: 'gems', onChange: syncCta });
      return;
    }
    save.gems -= gems;
    if (!owns('styles', style)) save.owned.styles.push(style);
    if (!owns('magics', magicId)) save.owned.magics.push(magicId);
    persist(true);
    refreshCoins(true);
    sfx.coin();
    haptic('success');
    const r = root.querySelector('.deco-frame').getBoundingClientRect();
    const fr = document.getElementById('fx').getBoundingClientRect();
    fx.burst(r.left - fr.left + r.width / 2, r.top - fr.top + r.height / 2, { count: 26, size: 10, speed: 340 });
    syncChips();
    syncCta();
  }

  function toJpeg(cv) {
    return new Promise((resolve, reject) => cv.toBlob((b) => (b ? resolve(b) : reject(new Error('encode'))), 'image/jpeg', 0.9));
  }

  function unmount() {
    magic?.destroy();
    magic = null;
    src?.close?.();
    src = null;
    root?.remove();
  }
  function onBack() { return false; }
  return { mount, unmount, onBack };
}
