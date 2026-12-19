import { ICONS, ribbon, starSVG } from '../icons.js';
import { h, esc, onTap, openModal, toast } from '../ui.js';
import { save } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { STAGE_COUNT, PLANNED_STAGES, gridFor, artFor } from '../levels.js';
import { stageParams } from './game.js';

export function createLevelsScreen() {
  let root;

  function mount(container, _params, nav) {
    root = h(`<section class="screen levels">
        <div class="topbar">
          <button class="btn btn-blue btn-round" data-a="back" aria-label="Back">${ICONS.back}</button>
          ${ribbon('Levels', 'purple')}
          <div class="topbar-spacer"></div>
        </div>
        <div class="levels-scroll"></div>
      </section>`);
    const scroll = root.querySelector('.levels-scroll');
    const current = Math.min(save.unlocked, STAGE_COUNT);

    const sections = [
      { from: 1, to: Math.min(20, STAGE_COUNT), label: 'Warm Up · 5×5' },
      { from: 21, to: Math.min(50, STAGE_COUNT), label: 'Masterpieces · 7×7' },
    ];
    let html = '';
    for (const sec of sections) {
      if (sec.from > sec.to) continue;
      html += `<div class="levels-section">${sec.label}</div><div class="levels-grid">`;
      for (let s = sec.from; s <= sec.to; s++) {
        const art = artFor(s);
        const locked = s > save.unlocked;
        const st = save.stars[s] || 0;
        const g = gridFor(s);
        html += `<div class="level-tile panel ${locked ? 'locked' : ''} ${s === current && !save.stars[s] ? 'current' : ''}" data-s="${s}" role="button" aria-label="Level ${s}${locked ? ', locked' : ''}">
            <div class="num">${s}</div>
            <div class="thumb"><img loading="lazy" decoding="async" alt="" src="${esc(art?.thumb || '')}">${locked ? `<div class="lock">${ICONS.lock}</div>` : ''}<span class="size">${g}×${g}</span></div>
            ${locked ? '' : `<div class="stars">${starSVG(st >= 1)}${starSVG(st >= 2)}${starSVG(st >= 3)}</div>`}
            ${save.stageProgress[s] ? `<span class="tile-run">${save.stageProgress[s].placed.length}/${g * g}</span>` : ''}
          </div>`;
      }
      html += '</div>';
    }
    html += `<div class="levels-section">Coming Soon · 10×10</div><div class="levels-grid"><div class="level-tile panel soon">${STAGE_COUNT + 1}–${PLANNED_STAGES}<br>New art on the way!</div></div>`;
    scroll.innerHTML = html;
    container.appendChild(root);

    onTap(root.querySelector('[data-a=back]'), () => nav.back());
    scroll.addEventListener('click', (e) => {
      const tile = e.target.closest('.level-tile[data-s]');
      if (!tile) return;
      const s = Number(tile.dataset.s);
      if (s > save.unlocked) {
        sfx.wrong();
        haptic('error');
        tile.animate([{ transform: 'translateX(0)' }, { transform: 'translateX(-6px)' }, { transform: 'translateX(6px)' }, { transform: 'translateX(0)' }], { duration: 260 });
        toast(`Finish level ${save.unlocked} to unlock`);
        return;
      }
      sfx.click();
      haptic('light');
      if (save.stars[s]) openArtCard(s, nav);
      else nav.go('game', stageParams(s));
    });

    // bring the current level into view
    requestAnimationFrame(() => {
      const cur = scroll.querySelector(`[data-s="${current}"]`);
      if (cur) scroll.scrollTop = Math.max(0, cur.offsetTop - scroll.clientHeight / 2 + cur.offsetHeight / 2);
    });
  }

  function openArtCard(s, nav) {
    const art = artFor(s);
    const st = save.stars[s] || 0;
    const body = h(`<div>
        <div class="win-art" style="flex-direction:column;text-align:center;background:none;padding:0">
          <img src="${esc(art.file)}" alt="${esc(art.title)}" style="width:100%;height:auto;aspect-ratio:1;border-radius:14px;box-shadow:0 4px 0 rgba(150,90,20,.35)">
          <div><div class="t" style="color:var(--brown);font-size:19px">${esc(art.title)}</div><div class="a" style="color:var(--brown-2)">${esc(art.artist)}${art.date ? ', ' + esc(art.date) : ''}</div></div>
        </div>
        <div class="actions-row" style="margin-top:6px">${starSVG(st >= 1)}${starSVG(st >= 2)}${starSVG(st >= 3)}</div>
        <div class="actions"><button class="btn btn-green btn-lg btn-block" data-play>${ICONS.play} ${save.stageProgress[s] ? 'Continue' : 'Play Again'}</button></div>
      </div>`);
    body.querySelectorAll('.actions-row svg').forEach((svg) => { svg.style.width = svg.style.height = '40px'; });
    const m = openModal({ title: `Level ${s}`, ribbonColor: 'pink', body });
    onTap(body.querySelector('[data-play]'), () => { m.close(); nav.go('game', stageParams(s)); });
  }

  function unmount() { root?.remove(); }
  function onBack() { return false; }
  return { mount, unmount, onBack };
}
