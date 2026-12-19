// Lightweight particle layer (one full-screen canvas, runs only while particles live).

let rmQ = null;
try { rmQ = matchMedia('(prefers-reduced-motion: reduce)'); } catch (e) { rmQ = null; }
/** Reduced motion or Battery Saver: fewer particles. */
const calm = () => !!(rmQ && rmQ.matches) || document.documentElement.classList.contains('power-saver');

const COLORS = ['#FFD21F', '#FF5A7A', '#2BB6F5', '#62CF2C', '#9A5BF0', '#FF9A1F', '#ffffff'];

class FX {
  constructor() {
    this.cv = null;
    this.ctx = null;
    this.parts = [];
    this.running = false;
    this.dpr = 1;
    this.tick = this.tick.bind(this);
  }

  attach(canvas) {
    this.cv = canvas;
    this.ctx = canvas.getContext('2d');
    this.resize();
  }

  resize() {
    if (!this.cv) return;
    const r = this.cv.getBoundingClientRect();
    this.dpr = Math.min(2, window.devicePixelRatio || 1);
    this.cv.width = Math.max(1, Math.round(r.width * this.dpr));
    this.cv.height = Math.max(1, Math.round(r.height * this.dpr));
    this.w = r.width;
    this.h = r.height;
  }

  start() {
    if (!this.running) { this.running = true; this.last = performance.now(); requestAnimationFrame(this.tick); }
  }

  /** sparkle burst at (x,y) in fx-canvas CSS pixels */
  burst(x, y, { count = 14, speed = 220, size = 7, colors = COLORS, ring = true } = {}) {
    if (calm()) count = Math.ceil(count / 3);
    for (let i = 0; i < count; i++) {
      const a = (Math.PI * 2 * i) / count + Math.random() * 0.5;
      const v = speed * (0.55 + Math.random() * 0.6);
      this.parts.push({
        kind: Math.random() < 0.55 ? 'star' : 'dot',
        x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 40,
        g: 380, life: 0, max: 0.55 + Math.random() * 0.3,
        size: size * (0.6 + Math.random() * 0.7), rot: Math.random() * 6, vr: (Math.random() - 0.5) * 10,
        color: colors[(Math.random() * colors.length) | 0],
      });
    }
    if (ring) this.parts.push({ kind: 'ring', x, y, life: 0, max: 0.38, size: size * 4, color: '#fff' });
    this.start();
  }

  confetti(count = 110) {
    if (calm()) count = 30;
    for (let i = 0; i < count; i++) {
      const fromLeft = i % 2 === 0;
      this.parts.push({
        kind: 'paper',
        x: fromLeft ? -10 : this.w + 10,
        y: this.h * (0.35 + Math.random() * 0.35),
        vx: (fromLeft ? 1 : -1) * (180 + Math.random() * 320),
        vy: -(420 + Math.random() * 420),
        g: 520, drag: 0.985,
        life: 0, max: 2.2 + Math.random() * 1.2,
        size: 7 + Math.random() * 7, rot: Math.random() * 6, vr: (Math.random() - 0.5) * 14,
        flip: Math.random() * 6, vf: 6 + Math.random() * 8,
        color: COLORS[(Math.random() * (COLORS.length - 1)) | 0],
      });
    }
    this.start();
  }

  tick(now) {
    const dt = Math.min(0.05, (now - this.last) / 1000);
    this.last = now;
    const ctx = this.ctx;
    ctx.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
    ctx.clearRect(0, 0, this.w, this.h);
    const keep = [];
    for (const p of this.parts) {
      p.life += dt;
      if (p.life >= p.max) continue;
      keep.push(p);
      const k = p.life / p.max;
      if (p.kind === 'ring') {
        ctx.globalAlpha = (1 - k) * 0.9;
        ctx.strokeStyle = p.color;
        ctx.lineWidth = 4 * (1 - k) + 1;
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.size * (0.4 + k * 1.1), 0, Math.PI * 2);
        ctx.stroke();
        continue;
      }
      if (p.drag) { p.vx *= p.drag; p.vy *= p.drag; }
      p.vy += p.g * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.rot += p.vr * dt;
      ctx.globalAlpha = p.kind === 'paper' ? Math.min(1, (1 - k) * 3) : 1 - k * k;
      ctx.fillStyle = p.color;
      ctx.save();
      ctx.translate(p.x, p.y);
      ctx.rotate(p.rot);
      if (p.kind === 'star') {
        drawStar(ctx, p.size * (1 - k * 0.4));
      } else if (p.kind === 'paper') {
        p.flip += p.vf * dt;
        ctx.scale(1, Math.cos(p.flip));
        ctx.fillRect(-p.size / 2, -p.size / 3, p.size, p.size * 0.66);
      } else {
        ctx.beginPath();
        ctx.arc(0, 0, p.size * 0.45 * (1 - k * 0.5), 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
    }
    ctx.globalAlpha = 1;
    this.parts = keep;
    if (keep.length) requestAnimationFrame(this.tick);
    else { this.running = false; ctx.clearRect(0, 0, this.w, this.h); }
  }

  clear() { this.parts = []; }
}

function drawStar(ctx, r) {
  ctx.beginPath();
  for (let i = 0; i < 10; i++) {
    const rr = i % 2 ? r * 0.45 : r;
    const a = (i * Math.PI) / 5 - Math.PI / 2;
    ctx[i ? 'lineTo' : 'moveTo'](Math.cos(a) * rr, Math.sin(a) * rr);
  }
  ctx.closePath();
  ctx.fill();
}

export const fx = new FX();
