// Power governor — the engine core that keeps the phone cool.
//
// The game renders on demand: nothing redraws unless something changes. Looping
// decorations (logo bob, pulsing tiles, Magic effects, hologram foil) are the only
// things that would keep the GPU busy on a still screen, so they are governed here:
//   - awake:  input in the last IDLE_MS → decorations run (hologram capped at 30 fps)
//   - idle:   no input for IDLE_MS      → html.is-idle pauses every looping animation
//             and the hologram loop stops; the next touch wakes everything
//   - hidden: page hidden / Android onPause → everything sleeps (plus pauseTimers natively)
//   - saver:  Battery Saver setting      → decorations never loop (static frames)

const IDLE_MS = 8000;
const POKE_GAP_MS = 200; // pointermove floods: re-arm the idle timer at most this often

const root = document.documentElement;
let idle = false;
let saver = false;
let timer = 0;
let lastPoke = -1e9;
const subs = new Set();

function emit() {
  for (const f of subs) {
    try { f(); } catch (e) { console.error(e); }
  }
}

function sleep() {
  timer = 0;
  if (idle) return;
  idle = true;
  root.classList.add('is-idle');
  emit();
}

function poke() {
  const now = performance.now();
  if (!idle && now - lastPoke < POKE_GAP_MS) return;
  lastPoke = now;
  clearTimeout(timer);
  timer = setTimeout(sleep, IDLE_MS);
  if (idle) {
    idle = false;
    root.classList.remove('is-idle');
    emit();
  }
}

export const power = {
  /** True when looping decorations should not run. */
  get asleep() { return idle || saver || document.hidden; },
  get idle() { return idle; },
  get saver() { return saver; },
  setSaver(on) {
    on = !!on;
    if (on === saver) return;
    saver = on;
    root.classList.toggle('power-saver', saver);
    emit();
  },
  /** Treat as user activity (e.g. a screen change). */
  poke,
  /** Subscribe to awake/asleep changes. Returns an unsubscribe function. */
  on(f) { subs.add(f); return () => subs.delete(f); },
};

const opts = { capture: true, passive: true };
for (const ev of ['pointerdown', 'pointermove', 'wheel', 'keydown', 'touchstart']) document.addEventListener(ev, poke, opts);
document.addEventListener('visibilitychange', () => { if (!document.hidden) poke(); emit(); });
poke();
