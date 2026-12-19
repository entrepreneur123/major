// Procedural sound effects (WebAudio). No audio files to download, zero latency,
// and every sound is tuned short and soft so it stays pleasant on repeat.
import { save } from './storage.js';

let ctx = null;
let out = null;
let noiseBuf = null;

let gestured = false; // browsers only allow audio after the first tap

function ensure() {
  if (!gestured || (!save.settings.sound && !save.settings.music)) return null;
  if (!ctx) {
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return null;
    try { ctx = new AC({ latencyHint: 'interactive' }); } catch { return null; }
    const comp = ctx.createDynamicsCompressor();
    comp.threshold.value = -14;
    comp.knee.value = 12;
    comp.ratio.value = 4;
    out = ctx.createGain();
    out.gain.value = 0.7;
    out.connect(comp);
    comp.connect(ctx.destination);
    const len = Math.floor(ctx.sampleRate * 0.4);
    noiseBuf = ctx.createBuffer(1, len, ctx.sampleRate);
    const d = noiseBuf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
  }
  if (ctx.state === 'suspended' && !document.hidden) ctx.resume().catch(() => {});
  return ctx;
}

/** Sound-effects context (null while effects are switched off). */
function ac() {
  if (!save.settings.sound) return null;
  return ensure();
}

export function unlockAudio() { gestured = true; ensure(); music.sync(); }
export function suspendAudio() { if (ctx && ctx.state === 'running') ctx.suspend().catch(() => {}); }
export function resumeAudio() {
  if (ctx && (save.settings.sound || save.settings.music)) ctx.resume().catch(() => {});
  music.sync();
}
/** Call after toggling a sound setting. */
export function syncAudio() {
  if (!save.settings.sound && !save.settings.music) suspendAudio(); else resumeAudio();
}

function tone(c, { type = 'sine', f0, f1 = f0, dur = 0.12, vol = 0.2, at = 0, attack = 0.004, curve = 'exp', dest = out }) {
  const t = c.currentTime + at;
  const o = c.createOscillator();
  const g = c.createGain();
  o.type = type;
  o.frequency.setValueAtTime(f0, t);
  if (f1 !== f0) {
    if (curve === 'exp') o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t + dur);
    else o.frequency.linearRampToValueAtTime(f1, t + dur);
  }
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(vol, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g);
  g.connect(dest);
  o.start(t);
  o.stop(t + dur + 0.02);
}

function noise(c, { dur = 0.05, vol = 0.15, at = 0, type = 'bandpass', freq = 2500, q = 1, f1 }) {
  const t = c.currentTime + at;
  const s = c.createBufferSource();
  s.buffer = noiseBuf;
  const f = c.createBiquadFilter();
  f.type = type;
  f.frequency.setValueAtTime(freq, t);
  if (f1) f.frequency.exponentialRampToValueAtTime(f1, t + dur);
  f.Q.value = q;
  const g = c.createGain();
  g.gain.setValueAtTime(vol, t);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  s.connect(f); f.connect(g); g.connect(out);
  s.start(t, Math.random() * 0.2);
  s.stop(t + dur + 0.02);
}

// C-major pentatonic, climbing with each combo step
const PENTA = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51, 1567.98, 1760.0];

export const sfx = {
  click() {
    const c = ac(); if (!c) return;
    tone(c, { type: 'triangle', f0: 900, f1: 620, dur: 0.06, vol: 0.16 });
    noise(c, { dur: 0.02, vol: 0.05, freq: 3500 });
  },
  pick() {
    const c = ac(); if (!c) return;
    tone(c, { type: 'sine', f0: 420, f1: 760, dur: 0.075, vol: 0.2 });
    noise(c, { dur: 0.03, vol: 0.05, freq: 1800, q: 2 });
  },
  drop() {
    const c = ac(); if (!c) return;
    tone(c, { type: 'sine', f0: 520, f1: 300, dur: 0.08, vol: 0.12 });
  },
  snap(combo = 1) {
    const c = ac(); if (!c) return;
    // woody "thock" + click transient + a bright chime that climbs with combo
    noise(c, { dur: 0.03, vol: 0.32, freq: 3200, q: 1.4 });
    tone(c, { type: 'sine', f0: 210, f1: 95, dur: 0.11, vol: 0.42 });
    tone(c, { type: 'triangle', f0: 420, f1: 260, dur: 0.05, vol: 0.12 });
    const n = PENTA[Math.min(PENTA.length - 1, Math.max(0, combo - 1))];
    tone(c, { type: 'sine', f0: n, dur: 0.22, vol: 0.13, at: 0.025 });
    tone(c, { type: 'sine', f0: n * 2, dur: 0.14, vol: 0.04, at: 0.025 });
  },
  wrong() {
    const c = ac(); if (!c) return;
    tone(c, { type: 'triangle', f0: 330, f1: 220, dur: 0.12, vol: 0.18 });
    tone(c, { type: 'triangle', f0: 262, f1: 165, dur: 0.16, vol: 0.16, at: 0.1 });
  },
  page() {
    const c = ac(); if (!c) return;
    noise(c, { dur: 0.13, vol: 0.09, type: 'bandpass', freq: 700, f1: 2600, q: 0.8 });
  },
  star(i = 0) {
    const c = ac(); if (!c) return;
    const base = [783.99, 987.77, 1318.51][Math.min(2, i)];
    tone(c, { type: 'sine', f0: base, dur: 0.35, vol: 0.2 });
    tone(c, { type: 'sine', f0: base * 2, dur: 0.22, vol: 0.06 });
    tone(c, { type: 'triangle', f0: base * 1.5, dur: 0.18, vol: 0.05, at: 0.05 });
    noise(c, { dur: 0.12, vol: 0.05, type: 'highpass', freq: 6000 });
  },
  win() {
    const c = ac(); if (!c) return;
    const seq = [523.25, 659.25, 783.99, 1046.5];
    seq.forEach((f, i) => {
      tone(c, { type: 'triangle', f0: f, dur: 0.16, vol: 0.2, at: i * 0.085 });
      tone(c, { type: 'sine', f0: f * 2, dur: 0.12, vol: 0.05, at: i * 0.085 });
    });
    [523.25, 659.25, 783.99, 1046.5].forEach((f) => tone(c, { type: 'sine', f0: f, dur: 0.7, vol: 0.09, at: 0.36 }));
    noise(c, { dur: 0.5, vol: 0.04, type: 'highpass', freq: 7000, at: 0.36 });
  },
  coin() {
    const c = ac(); if (!c) return;
    tone(c, { type: 'square', f0: 1318.51, dur: 0.06, vol: 0.05 });
    tone(c, { type: 'square', f0: 1760, dur: 0.16, vol: 0.05, at: 0.055 });
    tone(c, { type: 'sine', f0: 2637, dur: 0.12, vol: 0.04, at: 0.055 });
  },
  pop() {
    const c = ac(); if (!c) return;
    tone(c, { type: 'sine', f0: 300, f1: 900, dur: 0.07, vol: 0.18, curve: 'lin' });
  },
  whoosh() {
    const c = ac(); if (!c) return;
    noise(c, { dur: 0.25, vol: 0.08, type: 'bandpass', freq: 400, f1: 3000, q: 0.7 });
  },
};

// ---------------------------------------------------------------------------
// Background music: a soft, endlessly varied music-box loop generated on the fly
// (I–V–vi–IV in C, pentatonic melody, gentle bass + pad). No files, tiny CPU.
// ---------------------------------------------------------------------------
const BPM = 92;
const STEP = 60 / BPM / 2; // eighth notes
const CHORDS = [
  [60, 64, 67], [55, 59, 62], [57, 60, 64], [53, 57, 60], // C G Am F
];
const SCALE = [0, 2, 4, 7, 9];
const midi = (m) => 440 * Math.pow(2, (m - 69) / 12);

export const music = (() => {
  let gain = null;
  let timer = 0;
  let next = 0;
  let step = 0;
  let deg = 2;
  let rnd = 1;
  const rand = () => { rnd = (rnd * 16807) % 2147483647; return rnd / 2147483647; };

  function note(c, f, t, dur, vol, type = 'sine') {
    const o = c.createOscillator();
    const g = c.createGain();
    o.type = type;
    o.frequency.setValueAtTime(f, t);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g);
    g.connect(gain);
    o.start(t);
    o.stop(t + dur + 0.05);
  }
  function pad(c, f, t, dur, vol) {
    const o = c.createOscillator();
    const g = c.createGain();
    o.type = 'sine';
    o.frequency.setValueAtTime(f, t);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(vol, t + dur * 0.35);
    g.gain.linearRampToValueAtTime(0.0001, t + dur);
    o.connect(g);
    g.connect(gain);
    o.start(t);
    o.stop(t + dur + 0.05);
  }

  function schedule(c, t) {
    const bar = Math.floor(step / 8) % 8;
    const chord = CHORDS[Math.floor(bar / 2) % 4];
    const beat = step % 8;
    if (beat === 0 && bar % 2 === 0) chord.forEach((m) => pad(c, midi(m), t, STEP * 16, 0.022));
    if (beat === 0 || beat === 4) note(c, midi(chord[0] - 12), t, STEP * 3.5, 0.06, 'triangle');
    // melody: wander over the pentatonic scale, rest now and then
    if (rand() < (beat % 2 === 0 ? 0.78 : 0.32)) {
      deg = Math.max(0, Math.min(9, deg + Math.round((rand() - 0.5) * 3)));
      const m = 72 + SCALE[deg % 5] + 12 * Math.floor(deg / 5);
      note(c, midi(m), t, STEP * 2.4, 0.045);
      note(c, midi(m) * 2, t, STEP * 0.9, 0.012); // music-box shimmer
    }
    step++;
    // a fresh melody every 64 bars (seed changes)
    if (step % 512 === 0) rnd = 1 + Math.floor(Math.random() * 1e6);
  }

  function tick() {
    if (!ctx || ctx.state !== 'running') return;
    while (next < ctx.currentTime + 0.35) {
      if (next < ctx.currentTime) next = ctx.currentTime + 0.05;
      schedule(ctx, next);
      next += STEP;
    }
  }

  function start() {
    const c = ensure();
    if (!c || timer) return;
    if (!gain) {
      gain = c.createGain();
      gain.connect(out);
    }
    gain.gain.cancelScheduledValues(c.currentTime);
    gain.gain.setValueAtTime(0.0001, c.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.75, c.currentTime + 1.5);
    rnd = 1 + Math.floor(Math.random() * 1e6);
    next = c.currentTime + 0.1;
    timer = setInterval(tick, 120);
  }
  function stop() {
    if (!timer) return;
    clearInterval(timer);
    timer = 0;
    if (ctx && gain) {
      gain.gain.cancelScheduledValues(ctx.currentTime);
      gain.gain.setValueAtTime(gain.gain.value, ctx.currentTime);
      gain.gain.linearRampToValueAtTime(0.0001, ctx.currentTime + 0.3);
    }
  }
  return {
    /** Start or stop to match the setting (only after the first user gesture created the context). */
    sync() { if (save.settings.music && ctx) start(); else stop(); },
  };
})();
