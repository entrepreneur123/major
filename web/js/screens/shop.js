// Shop popup: free gift (cooldown), gold for gems, gem packs.
// Gem packs are a TEST MODE mock: a release build must route them through
// Google Play Billing and grant gems only after a verified purchase.
import { ICONS, coinSVG, gemSVG } from '../icons.js';
import { h, esc, onTap, openModal, confirmModal, refreshCoins, toast } from '../ui.js';
import { save, persist } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { fx } from '../fx.js';
import { BONUS_GOLD, BONUS_COOLDOWN_MS } from '../levels.js';

export const GOLD_PACKS = [
  { id: 'g1', gold: 1000, gems: 60 },
  { id: 'g2', gold: 5500, gems: 300, tag: '+10%' },
  { id: 'g3', gold: 12000, gems: 600, tag: '+20%' },
];
export const GEM_PACKS = [
  { id: 'p1', gems: 80, price: '$0.99' },
  { id: 'p2', gems: 500, price: '$4.99', tag: 'POPULAR' },
  { id: 'p3', gems: 1200, price: '$9.99', tag: '+20%' },
  { id: 'p4', gems: 3000, price: '$19.99', tag: 'BEST VALUE' },
];

export function bonusReady() {
  return Date.now() - save.lastBonus >= BONUS_COOLDOWN_MS || save.lastBonus > Date.now();
}

function clock(ms) {
  const s = Math.ceil(ms / 1000);
  return `${Math.floor(s / 3600)}:${String(Math.floor((s % 3600) / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
}

function burstAt(el) {
  const r = el.getBoundingClientRect();
  const fr = document.getElementById('fx').getBoundingClientRect();
  fx.burst(r.left - fr.left + r.width / 2, r.top - fr.top + r.height / 2, { count: 16, size: 8, speed: 240 });
}

/** opts.tab: 'gold' | 'gems' scrolls to that section; opts.onChange runs after any purchase. */
export function openShop({ tab = '', onChange = null } = {}) {
  const body = h(`<div class="shop">
      <div class="shop-sec" data-sec="gift">
        <div class="shop-gift">
          <div class="gift-ico">${ICONS.gift}</div>
          <div class="gift-txt"><b>Free Gift</b><span>${coinSVG()} ${BONUS_GOLD} gold every 4 hours</span></div>
          <button class="btn btn-green btn-sm" data-gift>Claim</button>
        </div>
      </div>
      <div class="shop-sec" data-sec="gold">
        <div class="shop-h">${coinSVG()} Gold</div>
        <div class="shop-grid">
          ${GOLD_PACKS.map((k) => `<button class="shop-card" data-gold="${k.id}">
              ${k.tag ? `<span class="shop-tag">${esc(k.tag)}</span>` : ''}
              <span class="shop-ico">${coinSVG()}</span>
              <span class="shop-amt">${k.gold.toLocaleString('en-US')}</span>
              <span class="btn btn-purple btn-small shop-price">${gemSVG()} ${k.gems}</span>
            </button>`).join('')}
        </div>
      </div>
      <div class="shop-sec" data-sec="gems">
        <div class="shop-h">${gemSVG()} Gems</div>
        <div class="shop-grid">
          ${GEM_PACKS.map((k) => `<button class="shop-card" data-gem="${k.id}">
              ${k.tag ? `<span class="shop-tag">${esc(k.tag)}</span>` : ''}
              <span class="shop-ico">${gemSVG()}</span>
              <span class="shop-amt">${k.gems.toLocaleString('en-US')}</span>
              <span class="btn btn-green btn-small shop-price">${esc(k.price)}</span>
            </button>`).join('')}
        </div>
        <p class="test-note">Test mode: no real payment is made in this prototype.</p>
      </div>
    </div>`);
  let timer = 0;
  const m = openModal({ title: 'Shop', ribbonColor: 'green', body, cls: 'shop-modal', onClose: () => clearInterval(timer) });
  const changed = () => { refreshCoins(true); if (onChange) onChange(); };

  // free gift with live countdown
  const giftBtn = body.querySelector('[data-gift]');
  const syncGift = () => {
    const ready = bonusReady();
    giftBtn.disabled = !ready;
    giftBtn.classList.toggle('disabled', !ready);
    giftBtn.textContent = ready ? 'Claim' : clock(BONUS_COOLDOWN_MS - (Date.now() - save.lastBonus));
  };
  syncGift();
  timer = setInterval(syncGift, 1000);
  onTap(giftBtn, () => {
    if (!bonusReady()) return;
    save.lastBonus = Date.now();
    save.coins += BONUS_GOLD;
    persist(true);
    sfx.coin();
    haptic('success');
    burstAt(giftBtn);
    syncGift();
    changed();
  }, { sound: false });

  body.querySelectorAll('[data-gold]').forEach((b) => onTap(b, async () => {
    const k = GOLD_PACKS.find((x) => x.id === b.dataset.gold);
    if (save.gems < k.gems) {
      sfx.wrong();
      toast('Not enough gems.');
      body.querySelector('[data-sec=gems]').scrollIntoView({ behavior: 'smooth', block: 'start' });
      return;
    }
    const ok = await confirmModal({ title: 'Buy gold?', text: `${k.gold.toLocaleString('en-US')} gold for ${k.gems} gems`, yes: 'Buy', yesColor: 'green' });
    if (!ok || save.gems < k.gems) return;
    save.gems -= k.gems;
    save.coins += k.gold;
    persist(true);
    sfx.coin();
    haptic('success');
    if (b.isConnected) burstAt(b);
    changed();
  }));

  body.querySelectorAll('[data-gem]').forEach((b) => onTap(b, async () => {
    const k = GEM_PACKS.find((x) => x.id === b.dataset.gem);
    const ok = await confirmModal({ title: 'Test purchase', text: `${k.gems} gems (${k.price}). This prototype makes no real payment.`, yes: 'Get', yesColor: 'green' });
    if (!ok) return;
    save.gems += k.gems;
    persist(true);
    sfx.coin();
    haptic('success');
    if (b.isConnected) burstAt(b);
    changed();
  }));

  if (tab) requestAnimationFrame(() => body.querySelector(`[data-sec=${tab}]`)?.scrollIntoView({ block: 'start' }));
  return m;
}


