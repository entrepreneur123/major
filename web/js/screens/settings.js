import { ICONS } from '../icons.js';
import { h, esc, onTap, openModal, confirmModal, toast, refreshCoins } from '../ui.js';
import { save, persist, resetProgress } from '../storage.js';
import { sfx, syncAudio } from '../audio.js';
import { haptic } from '../native.js';
import { power } from '../engine/power.js';
import { ARTWORKS } from '../data/artworks.js';

export const APP_VERSION = '0.5.0-proto';

export function openSettings(nav) {
  const row = (key, label, icon) => `<div class="set-row"><span class="lbl">${icon}${label}</span><button class="toggle" role="switch" aria-label="${label}" aria-checked="${save.settings[key]}" data-k="${key}"></button></div>`;
  const tint = (svg) => svg.replace(/fill="#fff"/g, 'fill="#8C5424"').replace(/stroke="#fff"/g, 'stroke="#8C5424"');
  const body = h(`<div>
      ${row('sound', 'Sound', tint(ICONS.soundOn))}
      ${row('haptics', 'Vibration', tint(ICONS.vibrate))}
      ${row('saver', 'Battery Saver', tint(ICONS.leaf))}
      <div class="set-note">Keeps the phone cool: effects hold still.</div>
      <div class="actions">
        <button class="btn btn-blue btn-block" data-a="credits">${ICONS.info} Art Credits</button>
        <button class="btn btn-green btn-block" data-a="privacy">${ICONS.check} Privacy</button>
        <button class="link-btn" data-a="reset">Reset progress</button>
      </div>
      <div class="small-note">Jigsaw Joy v${APP_VERSION}</div>
    </div>`);
  const m = openModal({ title: 'Settings', ribbonColor: 'blue', body });
  body.querySelectorAll('.toggle').forEach((t) => onTap(t, () => {
    const k = t.dataset.k;
    save.settings[k] = !save.settings[k];
    t.setAttribute('aria-checked', String(save.settings[k]));
    persist();
    if (k === 'sound') { syncAudio(); if (save.settings.sound) sfx.click(); }
    if (k === 'haptics' && save.settings.haptics) haptic('medium');
    if (k === 'saver') power.setSaver(save.settings.saver);
  }, { sound: false, vib: false }));
  onTap(body.querySelector('[data-a=credits]'), () => openCredits());
  onTap(body.querySelector('[data-a=privacy]'), () => openPrivacy());
  onTap(body.querySelector('[data-a=reset]'), async () => {
    const ok = await confirmModal({ title: 'Reset?', text: 'This erases your levels, stars and gold on this device. Your photo puzzles, gems, unlocks and Puzzle Pass stay.', yes: 'Reset' });
    if (!ok) return;
    resetProgress();
    refreshCoins();
    m.close();
    toast('Progress reset');
    nav?.home(true);
  });
}

function openCredits() {
  const items = ARTWORKS.map((a) => `<div class="c"><b>${a.stage}. ${esc(a.title)}</b><br><span>${esc(a.artist)}${a.date ? ' · ' + esc(a.date) : ''}<br>${esc(a.museum)} · ${esc(a.license)}</span></div>`).join('');
  const body = h(`<div>
      <p>All artworks are in the public domain, courtesy of museum open-access programs.</p>
      <div class="credits-list">${items}
        <div class="c"><b>Fonts</b><br><span>Lilita One by Juan Montoreano · Fredoka by The Fredoka Project Authors — SIL Open Font License 1.1</span></div>
      </div>
    </div>`);
  // No outbound links inside the game (kid-safe): sources are listed in docs/ART_CREDITS.md.
  openModal({ title: 'Art Credits', ribbonColor: 'purple', body });
}

function openPrivacy() {
  const body = h(`<div>
      <h3>Your photos stay yours</h3>
      <p>Photos you turn into puzzles are processed and stored only on this device. Nothing is uploaded — the game works fully offline and has no accounts, ads or tracking in this version.</p>
      <p>Deleting a photo puzzle removes it from the device. If Android backup is on, only your level progress (not your photos) may be included in your own encrypted device backup.</p>
    </div>`);
  openModal({ title: 'Privacy', ribbonColor: 'green', body });
}
