// "Gallery": free public-domain pictures, playable from the start in every size.
import { ICONS, ribbon, starSVG } from '../icons.js';
import { h, esc, onTap, openModal, confirmModal, walletBar } from '../ui.js';
import { save, persist } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { GALLERY, GALLERY_CATS, galleryById } from '../data/gallery.js';
import { openShop } from './shop.js';
import { SIZES } from './photo.js';

export function galleryParams(entry, grid) {
  const run = save.galleryProgress[entry.id];
  const resume = run && run.grid === grid ? run : null;
  return {
    mode: 'gallery',
    grid,
    imageUrl: entry.file,
    galleryId: entry.id,
    art: entry,
    seed: resume ? resume.seed : 0,
    restore: resume,
  };
}

const bestOf = (id) => Math.max(0, ...Object.values(save.galleryStars[id] || {}));

export function createGalleryScreen() {
  let root;
  let nav;
  let cat = 'all';

  function mount(container, params, navigator) {
    nav = navigator;
    if (params?.cat) cat = params.cat;
    root = h(`<section class="screen photo gallery">
        <div class="topbar">
          <button class="btn btn-blue btn-round" data-a="back" aria-label="Back">${ICONS.back}</button>
          ${ribbon('Gallery', 'blue')}
          <div class="topbar-spacer"></div>
        </div>
        <div class="wallet-row"></div>
        <div class="cat-chips" role="tablist" aria-label="Category">
          ${[{ id: 'all', name: 'All' }, ...GALLERY_CATS].map((c) => `<button class="chip cat-chip" role="tab" data-c="${c.id}" aria-selected="${c.id === cat}">${esc(c.name)}</button>`).join('')}
        </div>
        <div class="photo-body">
          <div class="photo-grid"></div>
          <p class="gallery-credit">Free to play · public-domain art from the Art Institute of Chicago</p>
        </div>
      </section>`);
    root.querySelector('.wallet-row').appendChild(walletBar((k) => openShop({ tab: k === 'gems' ? 'gems' : 'gold' })));
    container.appendChild(root);
    onTap(root.querySelector('[data-a=back]'), () => nav.back());
    root.querySelectorAll('.cat-chip').forEach((b) => onTap(b, () => {
      cat = b.dataset.c;
      root.querySelectorAll('.cat-chip').forEach((x) => x.setAttribute('aria-selected', String(x === b)));
      renderList();
      root.querySelector('.photo-body').scrollTop = 0;
    }));
    renderList();
  }

  function renderList() {
    const grid = root.querySelector('.photo-grid');
    const list = cat === 'all' ? GALLERY : GALLERY.filter((g) => g.cat === cat);
    grid.innerHTML = list.map((g) => {
      const run = save.galleryProgress[g.id];
      const best = bestOf(g.id);
      return `<div class="ph" data-id="${g.id}" role="button" tabindex="0" aria-label="${esc(g.title)}">
        <div class="ph-media"><img alt="" decoding="async" loading="lazy" src="${esc(g.thumb)}"></div>
        ${run ? `<span class="ph-run">${run.placed.length}/${run.grid * run.grid}</span>` : ''}
        ${best ? `<div class="stars-mini">${starSVG(best >= 1)}${starSVG(best >= 2)}${starSVG(best >= 3)}</div>` : ''}
      </div>`;
    }).join('');
    grid.onclick = (e) => {
      const tile = e.target.closest('.ph');
      if (!tile) return;
      sfx.click();
      haptic('light');
      const entry = galleryById(tile.dataset.id);
      if (entry) openSheet(entry);
    };
  }

  function openSheet(entry) {
    const run = save.galleryProgress[entry.id];
    const stars = save.galleryStars[entry.id] || {};
    let g = run ? run.grid : 5;
    const body = h(`<div class="photo-sheet">
        <div class="sheet-media"><img src="${esc(entry.file)}" alt=""></div>
        <div class="sheet-credit"><b>${esc(entry.title)}</b><span>${esc(entry.artist || '')}${entry.date && entry.date !== 'n.d.' ? ', ' + esc(entry.date) : ''}</span></div>
        <div class="size-chips" role="group" aria-label="Puzzle size">
          ${SIZES.map((s) => `<button class="chip size-chip" data-g="${s.grid}" aria-pressed="${s.grid === g}">
              <b>${s.grid}×${s.grid}</b><small>${s.name}</small>
              <span class="chip-stars">${stars[s.grid] ? [1, 2, 3].map((i) => starSVG(stars[s.grid] >= i)).join('') : ''}</span>
              ${run && run.grid === s.grid ? `<span class="chip-run">${run.placed.length}/${s.grid * s.grid}</span>` : ''}
            </button>`).join('')}
        </div>
        <div class="actions">
          <button class="btn btn-green btn-lg btn-block" data-go>${ICONS.play} <span class="go-txt"></span></button>
        </div>
      </div>`);
    const m = openModal({ title: 'Free Puzzle', ribbonColor: 'blue', body });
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
        delete save.galleryProgress[entry.id];
        persist();
      }
      m.close();
      nav.go('game', galleryParams(entry, g));
    }, { vib: 'medium' });
  }

  function unmount() { root?.remove(); }
  function onBack() { return false; }
  return { mount, unmount, onBack };
}

