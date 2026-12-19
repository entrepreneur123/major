// Per-piece detail for a photo's magic effect, baked into each piece image when it is rendered
// (so a 225-piece board costs nothing extra while playing). Board-space gradients run on
// across pieces, so the assembled picture reads as one foil / glow; per-piece extras (glints,
// rims) are seeded by the piece position, so a piece looks the same every time.
// Live motion on top (tray / held pieces only) is CSS: .pfx.m-<magic> in style.css.
import { mulberry32 } from './shapes.js';

const HOLO = ['#ff6fd8', '#ffd36e', '#7dffb0', '#6fe6ff', '#9d8bff', '#ff6fd8'];

function star(ctx, x, y, R, rot) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(rot);
  ctx.beginPath();
  for (let i = 0; i < 8; i++) {
    const a = (i * Math.PI) / 4;
    const rr = i % 2 ? R * 0.22 : R;
    ctx.lineTo(Math.cos(a) * rr, Math.sin(a) * rr);
  }
  ctx.closePath();
  ctx.fill();
  ctx.restore();
}

const DECO = {
  hologram(ctx, path, r, c, s, n) {
    const B = n * s;
    // iridescent foil: rainbow bands across the whole board (three cycles on the diagonal)
    const g = ctx.createLinearGradient(0, 0, B, B * 0.8);
    const cyc = 3;
    for (let k = 0; k < cyc; k++) HOLO.forEach((col, i) => g.addColorStop(Math.min(1, (k + i / (HOLO.length - 1)) / cyc), col));
    ctx.save();
    ctx.globalAlpha = 0.32;
    ctx.globalCompositeOperation = 'soft-light';
    ctx.fillStyle = g;
    ctx.fillRect(c * s - s, r * s - s, s * 3, s * 3);
    ctx.globalAlpha = 0.16;
    ctx.globalCompositeOperation = 'screen';
    ctx.fillRect(c * s - s, r * s - s, s * 3, s * 3);
    ctx.restore();
    // foil edge: a thin rainbow rim catches the light
    ctx.save();
    const e = ctx.createLinearGradient(c * s, r * s, (c + 1) * s, (r + 1) * s);
    HOLO.forEach((col, i) => e.addColorStop(i / (HOLO.length - 1), col));
    ctx.globalAlpha = 0.55;
    ctx.globalCompositeOperation = 'screen';
    ctx.strokeStyle = e;
    ctx.lineWidth = Math.max(1.4, s * 0.07);
    ctx.stroke(path);
    ctx.restore();
  },
  sparkle(ctx, path, r, c, s) {
    const rnd = mulberry32(r * 7919 + c * 104729 + 17);
    ctx.save();
    ctx.globalCompositeOperation = 'screen';
    const dots = 5 + ((rnd() * 4) | 0);
    for (let i = 0; i < dots; i++) {
      const x = (c + 0.05 + rnd() * 0.9) * s;
      const y = (r + 0.05 + rnd() * 0.9) * s;
      const rad = s * (0.012 + rnd() * 0.022);
      const gr = ctx.createRadialGradient(x, y, 0, x, y, rad * 2.6);
      const col = rnd() < 0.5 ? '255,255,255' : '255,240,180';
      gr.addColorStop(0, `rgba(${col},0.95)`);
      gr.addColorStop(0.35, `rgba(${col},0.55)`);
      gr.addColorStop(1, `rgba(${col},0)`);
      ctx.fillStyle = gr;
      ctx.fillRect(x - rad * 3, y - rad * 3, rad * 6, rad * 6);
    }
    if (rnd() < 0.55) {
      ctx.fillStyle = 'rgba(255,255,255,0.92)';
      ctx.shadowColor = 'rgba(255,230,140,0.9)';
      ctx.shadowBlur = s * 0.05;
      star(ctx, (c + 0.2 + rnd() * 0.6) * s, (r + 0.2 + rnd() * 0.6) * s, s * (0.08 + rnd() * 0.06), rnd() * 0.6);
    }
    ctx.restore();
  },
  rainbow(ctx, path, r, c, s) {
    const cx = (c + 0.5) * s, cy = (r + 0.5) * s;
    let g;
    if (ctx.createConicGradient) {
      g = ctx.createConicGradient(((r * 3 + c * 5) % 12) * 0.52, cx, cy);
      ['#ff5f6d', '#ffc371', '#fff36b', '#6bff95', '#5fd4ff', '#a879ff', '#ff5f6d'].forEach((col, i, a) => g.addColorStop(i / (a.length - 1), col));
    } else {
      g = ctx.createLinearGradient(c * s, r * s, (c + 1) * s, (r + 1) * s);
      ['#ff5f6d', '#ffc371', '#6bff95', '#5fd4ff', '#a879ff'].forEach((col, i, a) => g.addColorStop(i / (a.length - 1), col));
    }
    ctx.save();
    ctx.globalAlpha = 0.75;
    ctx.globalCompositeOperation = 'screen';
    ctx.strokeStyle = g;
    ctx.lineWidth = Math.max(2, s * 0.13); // clipped: half of it shows, inside the piece
    ctx.stroke(path);
    ctx.restore();
  },
  living(ctx, path, r, c, s, n) {
    const B = n * s;
    // warm sunlight from the top left of the picture, continuous across pieces
    ctx.save();
    const g = ctx.createRadialGradient(B * 0.22, B * 0.12, 0, B * 0.22, B * 0.12, B * 0.95);
    g.addColorStop(0, 'rgba(255,214,150,0.24)');
    g.addColorStop(0.5, 'rgba(255,170,120,0.08)');
    g.addColorStop(1, 'rgba(255,150,120,0)');
    ctx.globalCompositeOperation = 'screen';
    ctx.fillStyle = g;
    ctx.fillRect(c * s - s, r * s - s, s * 3, s * 3);
    // a floating mote or two
    const rnd = mulberry32(r * 6151 + c * 3079 + 5);
    const motes = rnd() < 0.6 ? 1 + ((rnd() * 2) | 0) : 0;
    for (let i = 0; i < motes; i++) {
      const x = (c + 0.15 + rnd() * 0.7) * s, y = (r + 0.15 + rnd() * 0.7) * s, rad = s * (0.05 + rnd() * 0.06);
      const m = ctx.createRadialGradient(x, y, 0, x, y, rad);
      m.addColorStop(0, 'rgba(255,240,200,0.6)');
      m.addColorStop(1, 'rgba(255,240,200,0)');
      ctx.fillStyle = m;
      ctx.fillRect(x - rad, y - rad, rad * 2, rad * 2);
    }
    ctx.restore();
  },
};

/** The baking function for a magic id, or null (none / unknown). */
export function pieceDeco(magic) {
  return DECO[magic] || null;
}
