// 30-day check-in calendar. One claim per local calendar day; missing a day
// never resets the streak (casual-friendly). After day 30 a new cycle starts.
import { ICONS, coinSVG, gemSVG } from '../icons.js';
import { h, onTap, openModal, refreshCoins, scrollWithin } from '../ui.js';
import { save, persist, todayKey } from '../storage.js';
import { sfx } from '../audio.js';
import { haptic } from '../native.js';
import { fx } from '../fx.js';
import { ATTENDANCE } from '../levels.js';

const cycleDone = () => save.attend.count >= ATTENDANCE.length;

export function canCheckIn() {
  return save.attend.last !== todayKey();
}

/** The day (1-based) the next claim gives. */
function nextDay() {
  return cycleDone() ? 1 : save.attend.count + 1;
}

function rewardOf(r) {
  if (r.magic) {
    const owned = save.owned.magics.includes(r.magic);
    return owned ? { gems: r.gemsIfOwned } : { magic: r.magic };
  }
  return r;
}

function cellHTML(r, day) {
  const g = rewardOf(r);
  let ico;
  let amt;
  if (g.magic) { ico = `<span class="att-magic">${ICONS.wand}</span>`; amt = 'Hologram'; } else if (g.gems) { ico = gemSVG(); amt = g.gems; } else { ico = coinSVG(); amt = g.gold; }
  return `<div class="att-cell${r.big ? ' big' : ''}" data-day="${day}"><span class="att-day">Day ${day}</span>${ico}<span class="att-amt">${amt}</span><span class="att-check">${ICONS.check}</span></div>`;
}

export function openAttendance({ onChange = null } = {}) {
  const claimedUpTo = cycleDone() && canCheckIn() ? 0 : save.attend.count;
  const body = h(`<div class="attend">
      <p class="att-sub">Come back every day for a gift!</p>
      <div class="att-grid">${ATTENDANCE.map((r, i) => cellHTML(r, i + 1)).join('')}</div>
      <div class="actions"><button class="btn btn-green btn-lg btn-block" data-claim>Claim</button></div>
    </div>`);
  const m = openModal({ title: 'Daily Gift', ribbonColor: 'pink', body, cls: 'attend-modal' });
  const cells = body.querySelectorAll('.att-cell');
  const paint = (upTo, today) => cells.forEach((c, i) => {
    c.classList.toggle('done', i < upTo);
    c.classList.toggle('today', i + 1 === today);
  });
  const btn = body.querySelector('[data-claim]');
  const ready = canCheckIn();
  paint(claimedUpTo, ready ? nextDay() : 0);
  if (!ready) { btn.disabled = true; btn.classList.add('disabled'); btn.textContent = 'Come back tomorrow!'; }
  requestAnimationFrame(() => scrollWithin(body.querySelector('.att-cell.today, .att-cell:not(.done)'), { block: 'center' }));

  onTap(btn, () => {
    if (!canCheckIn()) return;
    const day = nextDay();
    const g = rewardOf(ATTENDANCE[day - 1]);
    if (g.gold) save.coins += g.gold;
    if (g.gems) save.gems += g.gems;
    if (g.magic && !save.owned.magics.includes(g.magic)) save.owned.magics.push(g.magic);
    save.attend = { count: day, last: todayKey() };
    persist(true);
    sfx.coin();
    haptic('success');
    paint(day, 0);
    const cell = cells[day - 1];
    cell.classList.add('pop');
    const r = cell.getBoundingClientRect();
    const fr = document.getElementById('fx').getBoundingClientRect();
    fx.burst(r.left - fr.left + r.width / 2, r.top - fr.top + r.height / 2, { count: 18, size: 8, speed: 260 });
    refreshCoins(true);
    btn.disabled = true;
    btn.classList.add('disabled');
    btn.textContent = 'See you tomorrow!';
    if (onChange) onChange();
    setTimeout(() => m.close(), 1300);
  }, { sound: false });
  return m;
}
