// Procedural sound effects (WebAudio). No audio files to download, zero latency,
// and every sound is tuned short and soft so it stays pleasant on repeat.
import { save } from './storage.js';

let ctx = null;
let out = null;
let noiseBuf = null;

let gestured = false; // browsers only allow audio after the first tap

function ensure() {
  if (!gestured || !save.settings.sound) return null;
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

export function unlockAudio() { gestured = true; ensure(); }
export function suspendAudio() { if (ctx && ctx.state === 'running') ctx.suspend().catch(() => {}); }
export function resumeAudio() {
  if (ctx && save.settings.sound) ctx.resume().catch(() => {});
}
/** Call after toggling a sound setting. */
export function syncAudio() {
  if (!save.settings.sound) suspendAudio(); else resumeAudio();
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
