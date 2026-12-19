// Jigsaw Joy — premium photo effects.
//
//  * Styles  (static): baked into the puzzle image with Canvas2D + one or two
//    typed-array pixel passes. Resolution independent (every radius / cell size
//    scales with the output size) so stylePreview() looks like the real thing.
//  * Magics  (live): a few absolutely positioned overlay elements animated with
//    CSS (transform / opacity only where possible). Hologram is the only one that
//    needs JS; all hologram instances share ONE rAF loop + ONE set of
//    deviceorientation / visibility listeners, which exist only while at least
//    one hologram is attached.
//
// Looping work is governed by js/engine/power.js (idle sleep, 30 fps foil, Battery Saver).
//
// No dependencies, no eval, no network. Classes live in css/effects.css (fxm-*).

import { power } from './engine/power.js';

export const STYLES = [
  { id: 'original', name: 'Original', price: 0, tagline: 'Just as you shot it', badge: null, colors: ['#9fd8ff', '#4a9cf0'] },
  { id: 'vivid', name: 'Vivid', price: 0, tagline: 'Pop the colors!', badge: null, colors: ['#ffd84d', '#ff7a2f'] },
  { id: 'popart', name: 'Pop Art', price: 120, tagline: 'Gallery-worthy & loud', badge: 'HOT', colors: ['#ff3d9a', '#ffd23f'] },
  { id: 'comic', name: 'Comic', price: 120, tagline: 'Become a cartoon hero', badge: 'NEW', colors: ['#38c6ff', '#2f3bd6'] },
  { id: 'vintage', name: 'Vintage', price: 90, tagline: 'Warm film memories', badge: null, colors: ['#f2c58a', '#b0703a'] },
  { id: 'dreamy', name: 'Dreamy', price: 90, tagline: 'Soft pastel glow', badge: null, colors: ['#ffc6e6', '#b99cff'] },
];

export const MAGICS = [
  { id: 'none', name: 'None', price: 0, tagline: 'Keep it still', badge: null, colors: ['#e6ecf5', '#b8c4d6'] },
  { id: 'hologram', name: 'Hologram', price: 300, tagline: 'Tilt to see it shimmer', badge: 'HOT', colors: ['#7cf0ff', '#d68bff'] },
  { id: 'sparkle', name: 'Sparkle', price: 200, tagline: 'Glitter that twinkles', badge: null, colors: ['#fff3a6', '#ffb43d'] },
  { id: 'living', name: 'Living', price: 250, tagline: 'Your photo comes alive', badge: 'NEW', colors: ['#ffb38a', '#ff6f91'] },
  { id: 'rainbow', name: 'Rainbow', price: 150, tagline: 'A glowing rainbow aura', badge: null, colors: ['#ff8a8a', '#8ad7ff'] },
];

/* =====================================================================
   Canvas helpers
   ===================================================================== */

function makeCanvas(w, h = w) {
  const c = document.createElement('canvas');
  c.width = Math.max(1, Math.round(w));
  c.height = Math.max(1, Math.round(h));
  return c;
}
function ctx2d(c, read = false) {
  return c.getContext('2d', read ? { willReadFrequently: true } : undefined);
}
function srcSize(src) {
  const w = src.naturalWidth || src.videoWidth || src.width || 0;
  const h = src.naturalHeight || src.videoHeight || src.height || 0;
  return [w, h];
}
/** Draw `src` center-cropped ("cover") into a size×size canvas. */
function drawCover(src, size, read = false) {
  const c = makeCanvas(size);
  const g = ctx2d(c, read);
  const [w, h] = srcSize(src);
  g.imageSmoothingEnabled = true;
  g.imageSmoothingQuality = 'high';
  if (w > 0 && h > 0) {
    const s = Math.min(w, h);
    g.drawImage(src, (w - s) / 2, (h - s) / 2, s, s, 0, 0, size, size);
  }
  return c;
}
/** Gaussian blur with clamped edges (plain ctx.filter blur darkens borders). */
function blurCanvas(src, size, r, read = false) {
  const out = makeCanvas(size);
  const g = ctx2d(out, read);
  if (r < 0.35) { g.drawImage(src, 0, 0); return out; }
  const p = Math.ceil(r * 2.6) + 1;
  const pad = makeCanvas(size + 2 * p);
  const pg = ctx2d(pad);
  const S = size, E = size - 1;
  pg.drawImage(src, p, p);
  pg.drawImage(src, 0, 0, S, 1, p, 0, S, p);           // top
  pg.drawImage(src, 0, E, S, 1, p, S + p, S, p);       // bottom
  pg.drawImage(src, 0, 0, 1, S, 0, p, p, S);           // left
  pg.drawImage(src, E, 0, 1, S, S + p, p, p, S);       // right
  pg.drawImage(src, 0, 0, 1, 1, 0, 0, p, p);           // corners
  pg.drawImage(src, E, 0, 1, 1, S + p, 0, p, p);
  pg.drawImage(src, 0, E, 1, 1, 0, S + p, p, p);
  pg.drawImage(src, E, E, 1, 1, S + p, S + p, p, p);
  g.filter = `blur(${r.toFixed(2)}px)`;
  g.drawImage(pad, -p, -p);
  g.filter = 'none';
  return out;
}
function getData(c) { return ctx2d(c, true).getImageData(0, 0, c.width, c.height); }

const clamp01 = (v) => (v < 0 ? 0 : v > 1 ? 1 : v);
function smooth(e0, e1, x) {
  let t = (x - e0) / (e1 - e0);
  t = t < 0 ? 0 : t > 1 ? 1 : t;
  return t * t * (3 - 2 * t);
}
function hexRGB(h) {
  const n = parseInt(h.slice(1), 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}
/** Fast deterministic PRNG (mulberry32) so a style is reproducible per photo. */
function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Luminance (0..1) of RGBA data into a Float32Array. */
function lumaOf(d, n) {
  const L = new Float32Array(n);
  for (let i = 0, j = 0; i < n; i++, j += 4) {
    L[i] = (0.2126 * d[j] + 0.7152 * d[j + 1] + 0.0722 * d[j + 2]) / 255;
  }
  return L;
}
/** Cumulative histogram → lookup "fraction of pixels darker than L". */
function cdfLUT(L) {
  const hist = new Uint32Array(256);
  const n = L.length;
  for (let i = 0; i < n; i += 3) hist[(L[i] * 255) | 0]++;
  const lut = new Float32Array(256);
  let acc = 0, tot = 0;
  for (let i = 0; i < 256; i++) tot += hist[i];
  for (let i = 0; i < 256; i++) { acc += hist[i]; lut[i] = acc / Math.max(1, tot); }
  return lut;
}
/** Sobel gradient magnitude of a luminance field. */
function sobel(L, w, h) {
  const M = new Float32Array(w * h);
  for (let y = 1; y < h - 1; y++) {
    let i = y * w + 1;
    for (let x = 1; x < w - 1; x++, i++) {
      const a = L[i - w - 1], b = L[i - w], c = L[i - w + 1];
      const d = L[i - 1], f = L[i + 1];
      const g = L[i + w - 1], hh = L[i + w], k = L[i + w + 1];
      const gx = (c + 2 * f + k) - (a + 2 * d + g);
      const gy = (g + 2 * hh + k) - (a + 2 * b + c);
      M[i] = Math.sqrt(gx * gx + gy * gy);
    }
  }
  return M;
}
/** Percentile of a non-negative field (histogram based, sampled). */
function percentile(M, p, maxV = 2) {
  const BINS = 1024, hist = new Uint32Array(BINS);
  let cnt = 0;
  for (let i = 0; i < M.length; i += 5) {
    let b = ((M[i] / maxV) * BINS) | 0;
    if (b >= BINS) b = BINS - 1;
    hist[b]++; cnt++;
  }
  const target = cnt * p;
  let acc = 0;
  for (let b = 0; b < BINS; b++) { acc += hist[b]; if (acc >= target) return ((b + 0.5) / BINS) * maxV; }
  return maxV;
}
/** One-pixel max filter (dilation) — thickens ink lines a touch. */
function dilate(A, w, h) {
  const B = new Float32Array(A.length);
  for (let y = 0; y < h; y++) {
    const y0 = y > 0 ? -w : 0, y1 = y < h - 1 ? w : 0;
    for (let x = 0, i = y * w; x < w; x++, i++) {
      const x0 = x > 0 ? -1 : 0, x1 = x < w - 1 ? 1 : 0;
      let m = A[i];
      const a = A[i + x0], b = A[i + x1], c = A[i + y0], d = A[i + y1];
      if (a > m) m = a; if (b > m) m = b; if (c > m) m = c; if (d > m) m = d;
      B[i] = m;
    }
  }
  return B;
}
function radial(g, size, cx, cy, r0, r1, stops) {
  const gr = g.createRadialGradient(cx * size, cy * size, r0 * size, cx * size, cy * size, r1 * size);
  for (const [o, col] of stops) gr.addColorStop(o, col);
  return gr;
}
function seedFrom(d) {
  let h = 2166136261;
  for (let i = 0; i < d.length; i += 4099) h = Math.imul(h ^ d[i], 16777619);
  return h >>> 0;
}

/* =====================================================================
   Styles
   ===================================================================== */

// VIVID — vibrance (boost muted colours more than already-saturated ones, so
// skin doesn't go orange), gentle S-curve, a touch of warmth + soft vignette.
function styleVivid(base, size) {
  const id = getData(base), d = id.data, n = size * size;
  const curve = new Uint8ClampedArray(256);
  for (let i = 0; i < 256; i++) {
    const t = i / 255;
    const sc = t * t * (3 - 2 * t);                  // mild S-curve
    curve[i] = Math.round(255 * clamp01((0.62 * t + 0.38 * sc) * 1.03));
  }
  for (let i = 0, j = 0; i < n; i++, j += 4) {
    let r = d[j], g = d[j + 1], b = d[j + 2];
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b);
    const sat = (mx - mn) / 255;
    const avg = (r + g + b) / 3;
    const amt = 0.45 * (1 - sat) + 0.1;            // vibrance
    r += (r - avg) * amt; g += (g - avg) * amt; b += (b - avg) * amt;
    r = r * 1.025 + 2; b = b * 0.97;                 // warmth
    d[j] = curve[r < 0 ? 0 : r > 255 ? 255 : r | 0];
    d[j + 1] = curve[g < 0 ? 0 : g > 255 ? 255 : g | 0];
    d[j + 2] = curve[b < 0 ? 0 : b > 255 ? 255 : b | 0];
  }
  const out = makeCanvas(size), g = ctx2d(out);
  g.putImageData(id, 0, 0);
  // clarity: soft-light a blurred copy of itself → richer local contrast
  g.globalCompositeOperation = 'soft-light';
  g.globalAlpha = 0.35;
  g.drawImage(blurCanvas(out, size, size / 90), 0, 0);
  g.globalAlpha = 1;
  g.globalCompositeOperation = 'multiply';
  g.fillStyle = radial(g, size, 0.5, 0.5, 0.45, 0.78, [[0, 'rgba(255,255,255,0)'], [1, 'rgba(120,70,40,0.22)']]);
  g.fillRect(0, 0, size, size);
  g.globalCompositeOperation = 'source-over';
  return out;
}

// POP ART — Warhol screen-print: luminance split into 4 equal-population bands,
// each mapped to a loud flat ink, the original hue bleeding through a little so
// the photo stays readable, Ben-Day halftone dots in the mid-tones and a
// slightly mis-registered dark "key" plate for that silkscreen feel.
const POP_PALETTES = [
  // dark → light
  ['#1d1660', '#e0207a', '#ff8a2a', '#ffe34a'],
  ['#14205e', '#7a2fd1', '#19b8d6', '#ffd23f'],
  ['#2a1248', '#ff3a6b', '#2fd0a0', '#ffe066'],
];
function stylePopArt(base, size) {
  const s = size / 1024;
  const soft = blurCanvas(base, size, Math.max(0.6, 2.2 * s), true);
  const id = getData(soft), d = id.data, n = size * size;
  const L = lumaOf(d, n);
  const cdf = cdfLUT(L);
  // pick a palette from the photo's average hue so different photos feel curated
  let sr = 0, sg = 0, sb = 0;
  for (let j = 0; j < d.length; j += 4 * 97) { sr += d[j]; sg += d[j + 1]; sb += d[j + 2]; }
  const pal = POP_PALETTES[sb > sr * 1.08 ? 2 : sg > sr * 1.02 ? 1 : 0].map(hexRGB);

  // key plate (ink) from edges of a softer image
  const L2 = lumaOf(getData(blurCanvas(base, size, Math.max(0.8, 3.2 * s))).data, n);
  const M = sobel(L2, size, size);
  const lo = percentile(M, 0.90), hi = Math.max(lo + 1e-3, percentile(M, 0.975));

  const cell = Math.max(2.6, 8.5 * s);
  const inv = Math.SQRT1_2 / cell;
  const aa = 0.75 / cell;
  const off = Math.max(1, Math.round(2.5 * s));       // mis-registration
  const W = size;
  const out = makeCanvas(size), og = ctx2d(out);
  const od = og.createImageData(size, size), o = od.data;
  const ink = pal[0];
  for (let y = 0; y < W; y++) {
    for (let x = 0; x < W; x++) {
      const i = y * W + x, j = i * 4;
      const t = cdf[(L[i] * 255) | 0];               // 0..1 rank
      const band = t * 4;                             // 4 bands
      let k = band | 0; if (k > 3) k = 3;
      const f = band - k;
      // soft band edge (anti-aliased posterize)
      const e = smooth(0.9, 1.0, f);
      const c0 = pal[k], c1 = pal[k === 3 ? 3 : k + 1];
      let r = c0[0] + (c1[0] - c0[0]) * e;
      let g = c0[1] + (c1[1] - c0[1]) * e;
      let b = c0[2] + (c1[2] - c0[2]) * e;
      // let the photo's own hue bleed in (keeps skies/skin readable)
      const pr = d[j], pg = d[j + 1], pb = d[j + 2];
      const pm = (pr + pg + pb) / 3;
      const hueMix = 0.28;
      r += (pr - pm) * 1.6 * hueMix; g += (pg - pm) * 1.6 * hueMix; b += (pb - pm) * 1.6 * hueMix;
      // Ben-Day dots in the two middle bands: darker ink dots, size by tone
      if (k === 1 || k === 2) {
        const u = (x + y) * inv, v = (x - y) * inv;
        const fu = u - Math.floor(u) - 0.5, fv = v - Math.floor(v) - 0.5;
        const dist = Math.sqrt(fu * fu + fv * fv);
        const rad = 0.18 + 0.3 * (1 - f);              // bigger dots in darker part of band
        const m = smooth(rad + aa, rad - aa, dist) * 0.55;
        const dc = pal[k - 1];
        r += (dc[0] - r) * m; g += (dc[1] - g) * m; b += (dc[2] - b) * m;
      }
      // key plate, offset by `off` px
      const xi = x - off, yi = y - off;
      if (xi > 0 && yi > 0) {
        const kk = smooth(lo, hi, M[yi * W + xi]) * 0.92;
        r += (ink[0] - r) * kk; g += (ink[1] - g) * kk; b += (ink[2] - b) * kk;
      }
      o[j] = r; o[j + 1] = g; o[j + 2] = b; o[j + 3] = 255;
    }
  }
  og.putImageData(od, 0, 0);
  // paper texture: very faint warm wash so whites aren't clinical
  og.globalCompositeOperation = 'multiply';
  og.fillStyle = 'rgba(255,246,228,0.5)';
  og.fillRect(0, 0, size, size);
  og.globalCompositeOperation = 'source-over';
  return out;
}

// COMIC — cartoon look: smoothed colour with soft 4-step cel shading and a
// saturation boost, single-sided ink lines from a Difference-of-Gaussians plus
// bolder Sobel contours on the strongest shapes (both thresholds adapt to the
// photo), dotted shadows, on a warm paper white.
function styleComic(base, size) {
  const s = size / 1024;
  const col = blurCanvas(base, size, Math.max(0.5, 2.2 * s), true);
  const id = getData(col), d = id.data, n = size * size;
  const L = lumaOf(d, n);
  const cdf = cdfLUT(L);
  // DoG ink: positive where a pixel is darker than its neighbourhood
  const L1 = lumaOf(getData(blurCanvas(col, size, 1.1 * s + 0.3)).data, n);
  const L2 = lumaOf(getData(blurCanvas(col, size, 3.6 * s + 0.6)).data, n);
  const D = new Float32Array(n);
  for (let i = 0; i < n; i++) { const v = L2[i] - L1[i]; D[i] = v > 0 ? v : 0; }
  const lo = Math.max(0.028, percentile(D, 0.9, 0.5));
  const hi = Math.max(lo * 1.8, percentile(D, 0.97, 0.5));
  // bold contour on the strongest shape boundaries (Sobel), a bit thicker
  let M = sobel(L1, size, size);
  if (s > 0.6) M = dilate(M, size, size);
  const mlo = percentile(M, 0.93), mhi = Math.max(mlo + 1e-3, percentile(M, 0.985));
  const tones = [0.2, 0.44, 0.68, 0.89, 1.0];
  const W = size;
  const cell = Math.max(2.4, 6 * s), inv = Math.SQRT1_2 / cell;
  for (let y = 0; y < W; y++) {
    for (let x = 0; x < W; x++) {
      const i = y * W + x, j = i * 4;
      const l = L[i];
      const t = 0.6 * l + 0.4 * cdf[(l * 255) | 0];
      const band = t * 4;
      let k = band | 0; if (k > 3) k = 3;
      const f = band - k;
      const q = tones[k] + (tones[k + 1] - tones[k]) * smooth(0.78, 1.0, f);
      const tone = 0.35 * l + 0.65 * q;
      const ratio = tone / Math.max(0.05, l);
      let r = d[j] * ratio, g = d[j + 1] * ratio, b = d[j + 2] * ratio;
      const m = (r + g + b) / 3;
      r += (r - m) * 0.4; g += (g - m) * 0.4; b += (b - m) * 0.4;
      const mx = Math.max(r, g, b);
      if (mx > 255) { const w = (mx - 255) / mx; r += (255 - r) * w; g += (255 - g) * w; b += (255 - b) * w; }
      r = r * 0.995 + 1; g = g * 0.98 + 2; b = b * 0.94 + 4;       // paper white
      if (k === 0) {                                               // shadow dots
        const u = (x + y) * inv, v = (x - y) * inv;
        const fu = u - Math.floor(u) - 0.5, fv = v - Math.floor(v) - 0.5;
        if (fu * fu + fv * fv < 0.035) { r *= 0.8; g *= 0.8; b *= 0.8; }
      }
      const ink = Math.max(smooth(lo, hi, D[i]), smooth(mlo, mhi, M[i]) * 0.9);
      const keep = 1 - ink * 0.94;
      d[j] = 24 + (r - 24) * keep; d[j + 1] = 16 + (g - 16) * keep; d[j + 2] = 36 + (b - 36) * keep;
    }
  }
  const out = makeCanvas(size), g = ctx2d(out);
  g.putImageData(id, 0, 0);
  return out;
}

// VINTAGE — faded film: per-channel curves (lifted teal-ish blacks, creamy warm
// highlights), reduced saturation, organic grain, warm light-leak and vignette.
function styleVintage(base, size) {
  const s = size / 1024;
  const id = getData(base), d = id.data, n = size * size;
  const rand = rng(seedFrom(d));
  const mk = (lo, hi, gamma) => {
    const lut = new Float32Array(256);
    for (let i = 0; i < 256; i++) {
      const t = Math.pow(i / 255, gamma);
      const sc = t * t * (3 - 2 * t);
      lut[i] = lo + (hi - lo) * (0.55 * t + 0.45 * sc);
    }
    return lut;
  };
  const LR = mk(30, 250, 0.9), LG = mk(30, 238, 0.96), LB = mk(50, 204, 1.08);
  const grainAmt = 22 * Math.min(1, 0.4 + s);
  for (let i = 0, j = 0; i < n; i++, j += 4) {
    const r = d[j], g = d[j + 1], b = d[j + 2];
    const l = 0.299 * r + 0.587 * g + 0.114 * b;
    const k = 0.74;                                     // desaturate
    let rr = l + (r - l) * k, gg = l + (g - l) * k, bb = l + (b - l) * k;
    rr = LR[rr | 0]; gg = LG[gg | 0]; bb = LB[bb | 0];
    // grain, stronger in mid-tones (like film)
    const gr = (rand() + rand() - 1) * grainAmt * (1 - Math.abs(l / 255 - 0.5) * 1.2);
    d[j] = rr + gr; d[j + 1] = gg + gr; d[j + 2] = bb + gr * 0.9;
  }
  const out = makeCanvas(size), g = ctx2d(out);
  g.putImageData(id, 0, 0);
  // soften very slightly (film isn't razor sharp)
  g.globalAlpha = 0.35;
  g.drawImage(blurCanvas(out, size, 0.9 * s + 0.3), 0, 0);
  g.globalAlpha = 1;
  // light leak, top-right warm orange + bottom-left faint magenta
  g.globalCompositeOperation = 'screen';
  g.fillStyle = radial(g, size, 1.02, -0.02, 0, 0.7, [[0, 'rgba(255,150,60,0.55)'], [0.45, 'rgba(255,110,60,0.18)'], [1, 'rgba(255,90,60,0)']]);
  g.fillRect(0, 0, size, size);
  g.fillStyle = radial(g, size, -0.05, 1.05, 0, 0.5, [[0, 'rgba(255,90,140,0.22)'], [1, 'rgba(255,90,140,0)']]);
  g.fillRect(0, 0, size, size);
  // vignette
  g.globalCompositeOperation = 'multiply';
  g.fillStyle = radial(g, size, 0.5, 0.5, 0.32, 0.76, [[0, 'rgba(255,255,255,0)'], [1, 'rgba(110,70,40,0.62)']]);
  g.fillRect(0, 0, size, size);
  g.globalCompositeOperation = 'source-over';
  // dust & tiny scratches
  const specks = Math.round(26 * Math.max(0.3, s));
  for (let i = 0; i < specks; i++) {
    const x = rand() * size, y = rand() * size, r = (0.6 + rand() * 1.4) * Math.max(0.6, s * 1.4);
    g.fillStyle = rand() < 0.65 ? `rgba(255,250,235,${0.25 + rand() * 0.35})` : `rgba(40,25,15,${0.18 + rand() * 0.25})`;
    g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill();
  }
  g.strokeStyle = 'rgba(255,248,230,0.16)';
  g.lineWidth = Math.max(0.5, 1.1 * s);
  for (let i = 0; i < 2; i++) {
    const x = rand() * size;
    g.beginPath(); g.moveTo(x, rand() * size * 0.3); g.lineTo(x + (rand() - 0.5) * 12 * s, size * (0.5 + rand() * 0.5)); g.stroke();
  }
  return out;
}

// DREAMY — Orton-style bloom (blurred bright copy screened on top), lifted
// pastel shadows, pink → lavender soft-light tint and a few soft bokeh orbs.
function styleDreamy(base, size) {
  const s = size / 1024;
  const id = getData(base), d = id.data, n = size * size;
  for (let i = 0, j = 0; i < n; i++, j += 4) {
    let r = d[j], g = d[j + 1], b = d[j + 2];
    const l = 0.299 * r + 0.587 * g + 0.114 * b;
    r = l + (r - l) * 0.82; g = l + (g - l) * 0.82; b = l + (b - l) * 0.82;
    // lift shadows toward lavender, compress highlights
    d[j] = 36 + r * 0.86;
    d[j + 1] = 26 + g * 0.86;
    d[j + 2] = 48 + b * 0.82;
  }
  const out = makeCanvas(size), g = ctx2d(out);
  g.putImageData(id, 0, 0);
  // bloom
  const glow = blurCanvas(out, size, 22 * s + 1);
  g.globalCompositeOperation = 'screen';
  g.globalAlpha = 0.5;
  g.drawImage(glow, 0, 0);
  g.globalAlpha = 1;
  // keep some crispness: soft-light the sharp base back over
  g.globalCompositeOperation = 'soft-light';
  g.globalAlpha = 0.45;
  g.drawImage(base, 0, 0);
  g.globalAlpha = 1;
  // pastel tint
  const lg = g.createLinearGradient(0, 0, size, size);
  lg.addColorStop(0, 'rgba(255,170,215,0.55)');
  lg.addColorStop(0.55, 'rgba(255,214,236,0.25)');
  lg.addColorStop(1, 'rgba(170,150,255,0.55)');
  g.globalCompositeOperation = 'soft-light';
  g.fillStyle = lg;
  g.fillRect(0, 0, size, size);
  // bokeh orbs (deterministic)
  const rand = rng(seedFrom(d) ^ 0x9e3779b9);
  g.globalCompositeOperation = 'screen';
  const orbs = 9;
  for (let i = 0; i < orbs; i++) {
    // keep them near the edges so faces stay clear
    const edge = rand() * 4 | 0;
    const a = rand(), bb = rand() * 0.22;
    const x = edge === 0 ? a : edge === 1 ? a : edge === 2 ? bb : 1 - bb;
    const y = edge === 0 ? bb : edge === 1 ? 1 - bb : a;
    const r = (0.03 + rand() * 0.06);
    const hue = rand() < 0.5 ? '255,210,235' : '225,210,255';
    g.fillStyle = radial(g, size, x, y, 0, r, [[0, `rgba(${hue},0.38)`], [0.55, `rgba(${hue},0.2)`], [1, `rgba(${hue},0)`]]);
    g.fillRect(0, 0, size, size);
  }
  // white haze vignette (opposite of a dark vignette)
  g.fillStyle = radial(g, size, 0.5, 0.5, 0.4, 0.8, [[0, 'rgba(255,240,250,0)'], [1, 'rgba(255,236,248,0.28)']]);
  g.fillRect(0, 0, size, size);
  g.globalCompositeOperation = 'source-over';
  return out;
}

const STYLE_FN = { vivid: styleVivid, popart: stylePopArt, comic: styleComic, vintage: styleVintage, dreamy: styleDreamy };

/**
 * Apply a static style. Returns a NEW size×size canvas. Never throws for a
 * drawable source: on any failure (e.g. a tainted cross-origin image) it falls
 * back to the plain cover-scaled original.
 */
export function applyStyle(src, styleId, size = 1024) {
  size = Math.max(16, Math.round(size) || 1024);
  let base;
  try {
    base = drawCover(src, size, true);
  } catch (e) {
    return makeCanvas(size);
  }
  const fn = STYLE_FN[styleId];
  if (!fn) return base;
  try {
    return fn(base, size);
  } catch (e) {
    return base;
  }
}

/** Fast thumbnail version — identical pipeline at small size. */
export function stylePreview(src, styleId, size = 160) {
  return applyStyle(src, styleId, size);
}

/* =====================================================================
   Magics
   ===================================================================== */

const NOOP = { destroy() {} };
let rmQuery = null;
try { rmQuery = window.matchMedia('(prefers-reduced-motion: reduce)'); } catch (e) { rmQuery = null; }
const reducedMotion = () => !!(rmQuery && rmQuery.matches);
function el(cls, parent) {
  const e = document.createElement('div');
  e.className = cls;
  e.setAttribute('aria-hidden', 'true');
  if (parent) parent.appendChild(e);
  return e;
}
function findMedia(container) {
  return container.querySelector('.fx-media');
}

/* ---------- Hologram: shared tilt / pointer / rAF manager ---------- */

const holo = {
  set: new Set(),
  raf: 0,
  lastT: 0,
  tilt: null,           // {x,y} in -1..1, relative to a slowly drifting baseline
  tiltT: 0,             // last time the phone actually moved (not sensor jitter)
  tiltRef: null,
  base: null,           // baseline {b,g}
  onOri: null,
  onVis: null,
  offPower: null,
  io: null,
  texture: '',
};
// Heat budget: the foil is smooth at 30 fps; the loop runs only while something moves
// (finger, a real tilt, or the slow auto sweep while the player is active) and stops by itself.
const HOLO_FRAME_MS = 1000 / 30 - 3;
const TILT_STEP = 0.05;     // a tilt change this big (≈1°) counts as moving the phone
const HOLO_EPS = 0.003;

function holoTexture() {
  if (holo.texture) return holo.texture;
  try {
    const S = 128, c = makeCanvas(S), g = ctx2d(c);
    const r = rng(1234567);
    // fine diagonal foil lines
    g.strokeStyle = 'rgba(255,255,255,0.10)';
    g.lineWidth = 1;
    for (let i = -S; i < S * 2; i += 4) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i - S, S); g.stroke(); }
    // glitter flecks
    for (let i = 0; i < 160; i++) {
      const x = r() * S, y = r() * S, a = 0.25 + r() * 0.75, sz = r() < 0.85 ? 1 : 2;
      g.fillStyle = `rgba(255,255,255,${a})`;
      g.fillRect(x | 0, y | 0, sz, sz);
    }
    holo.texture = `url(${c.toDataURL('image/png')})`;
  } catch (e) {
    holo.texture = 'none';
  }
  return holo.texture;
}

function holoTick(now) {
  holo.raf = 0;
  if (document.hidden || holo.set.size === 0) return;
  const dt = now - holo.lastT;
  if (dt < HOLO_FRAME_MS) { holo.raf = requestAnimationFrame(holoTick); return; }
  holo.lastT = now;
  const k = 1 - Math.pow(0.91, Math.min(dt, 100) / 16.7); // same easing feel at any frame rate
  const tiltLive = holo.tilt && now - holo.tiltT < 2500;
  const still = reducedMotion() || power.saver;
  const drift = !still && !power.asleep;
  let busy = false;
  for (const inst of holo.set) {
    if (!inst.visible) continue;
    let tx, ty;
    if (inst.ptrT && now - inst.ptrT < 1600) { tx = inst.ptrX; ty = inst.ptrY; busy = true; }
    else if (tiltLive) { tx = holo.tilt.x; ty = holo.tilt.y; busy = true; }
    else if (drift) {
      const t = now / 1000;
      tx = Math.sin(t * 0.55 + inst.phase) * 0.85;
      ty = Math.sin(t * 0.37 + inst.phase * 1.7) * 0.6;
      busy = true;
    } else if (still) { tx = 0.25; ty = -0.15; }
    else { tx = inst.x; ty = inst.y; } // asleep: hold the current shine
    inst.x += (tx - inst.x) * k;
    inst.y += (ty - inst.y) * k;
    if (Math.abs(tx - inst.x) > HOLO_EPS || Math.abs(ty - inst.y) > HOLO_EPS) busy = true;
    if (Math.abs(inst.x - inst.wx) > 0.002 || Math.abs(inst.y - inst.wy) > 0.002) {
      inst.wx = inst.x; inst.wy = inst.y;
      const x = inst.x, y = inst.y;
      // translate % are of each layer's own (oversized) box
      inst.bands.style.transform = `translate3d(${(x * 11).toFixed(3)}%,${(y * 11).toFixed(3)}%,0)`;
      inst.foil.style.transform = `translate3d(${(-x * 22).toFixed(3)}%,0,0)`;
      inst.shine.style.transform = `translate3d(${(-x * 22 - 1.2).toFixed(3)}%,0,0)`;
      inst.glare.style.transform = `translate3d(${(x * 22).toFixed(3)}%,${(y * 22).toFixed(3)}%,0)`;
    }
  }
  if (busy) holo.raf = requestAnimationFrame(holoTick); // otherwise sleep until a wake-up
}
function holoStart() {
  if (!holo.raf && !document.hidden && holo.set.size) holo.raf = requestAnimationFrame(holoTick);
}
function holoAdd(inst) {
  holo.set.add(inst);
  if (holo.set.size === 1) {
    holo.onOri = (e) => {
      if (e.beta == null || e.gamma == null) return;
      const b = e.beta, g = e.gamma;
      if (!holo.base) holo.base = { b, g };
      // baseline drifts so any holding angle works; tilting away from it shows
      holo.base.b += (b - holo.base.b) * 0.02;
      holo.base.g += (g - holo.base.g) * 0.02;
      const x = Math.max(-1, Math.min(1, (g - holo.base.g) / 22));
      const y = Math.max(-1, Math.min(1, (b - holo.base.b) / 22));
      holo.tilt = { x, y };
      const ref = holo.tiltRef;
      if (!ref || Math.abs(x - ref.x) > TILT_STEP || Math.abs(y - ref.y) > TILT_STEP) {
        holo.tiltRef = { x, y };
        holo.tiltT = performance.now();
        holoStart();
      }
    };
    holo.onVis = () => { if (!document.hidden) holoStart(); };
    window.addEventListener('deviceorientation', holo.onOri, { passive: true });
    document.addEventListener('visibilitychange', holo.onVis);
    holo.offPower = power.on(holoStart);
    if (typeof IntersectionObserver === 'function') {
      holo.io = new IntersectionObserver((entries) => {
        for (const en of entries) for (const inst of holo.set) if (inst.container === en.target) inst.visible = en.isIntersecting;
        holoStart();
      });
    }
  }
  if (holo.io) holo.io.observe(inst.container);
  holoStart();
}
function holoRemove(inst) {
  holo.set.delete(inst);
  if (holo.io) holo.io.unobserve(inst.container);
  if (holo.set.size === 0) {
    if (holo.raf) cancelAnimationFrame(holo.raf);
    holo.raf = 0;
    window.removeEventListener('deviceorientation', holo.onOri);
    document.removeEventListener('visibilitychange', holo.onVis);
    if (holo.offPower) holo.offPower();
    if (holo.io) holo.io.disconnect();
    holo.onOri = holo.onVis = holo.offPower = holo.io = null;
    holo.tilt = null; holo.base = null; holo.tiltRef = null;
  }
}

function magicHologram(container, root) {
  root.classList.add('fxm-holo');
  const bands = el('fxm-holo-bands', root);
  const foil = el('fxm-holo-foil', root);
  foil.style.backgroundImage = `${holoTexture()}, var(--fxm-holo-rainbow)`;
  const shine = el('fxm-holo-shine', root);
  const glare = el('fxm-holo-glare', root);
  const inst = { container, visible: true, bands, foil, shine, glare, x: 0, y: 0, wx: 9, wy: 9, phase: Math.random() * 6.28, ptrT: 0, ptrX: 0, ptrY: 0 };
  const onMove = (e) => {
    const r = container.getBoundingClientRect();
    if (!r.width) return;
    inst.ptrX = Math.max(-1, Math.min(1, ((e.clientX - r.left) / r.width) * 2 - 1));
    inst.ptrY = Math.max(-1, Math.min(1, ((e.clientY - r.top) / r.height) * 2 - 1));
    inst.ptrT = performance.now();
    holoStart();
  };
  const onLeave = () => { inst.ptrT = 0; };
  container.addEventListener('pointermove', onMove, { passive: true });
  container.addEventListener('pointerleave', onLeave, { passive: true });
  holoAdd(inst);
  return () => {
    container.removeEventListener('pointermove', onMove);
    container.removeEventListener('pointerleave', onLeave);
    holoRemove(inst);
  };
}

/* ---------- Sparkle ---------- */

/** Bright spots of the picture (normalised coords), so glitter sits on highlights. */
function brightSpots(media, count, rand) {
  const pts = [];
  let L = null, N = 24;
  try {
    if (media && (media.tagName === 'CANVAS' || (media.complete && media.naturalWidth))) {
      const c = makeCanvas(N), g = ctx2d(c, true);
      g.drawImage(media, 0, 0, N, N);
      const d = g.getImageData(0, 0, N, N).data;
      L = new Float32Array(N * N);
      for (let i = 0; i < N * N; i++) L[i] = (d[i * 4] * 0.3 + d[i * 4 + 1] * 0.59 + d[i * 4 + 2] * 0.11) / 255;
    }
  } catch (e) { L = null; }
  const minD = 0.16;
  for (let tries = 0; pts.length < count && tries < count * 30; tries++) {
    const cands = [];
    for (let k = 0; k < 6; k++) {
      const x = 0.06 + rand() * 0.88, y = 0.06 + rand() * 0.88;
      // prefer highlights, and nudge away from the centre (usually the face)
      const cd = Math.hypot(x - 0.5, y - 0.5);
      const w = (L ? L[((y * N) | 0) * N + ((x * N) | 0)] : rand()) * (0.55 + cd);
      cands.push({ x, y, w });
    }
    cands.sort((a, b) => b.w - a.w);
    const p = cands[tries < count * 10 ? 0 : (rand() * cands.length) | 0];
    if (pts.every((q) => (q.x - p.x) ** 2 + (q.y - p.y) ** 2 > minD * minD * (tries > count * 20 ? 0.3 : 1))) pts.push(p);
  }
  while (pts.length < count) pts.push({ x: 0.1 + rand() * 0.8, y: 0.1 + rand() * 0.8 });
  return pts;
}

let glitterURL = '';
function glitterTexture() {
  if (glitterURL) return glitterURL;
  try {
    const S = 160, c = makeCanvas(S), g = ctx2d(c), r = rng(424242);
    const cols = ['255,255,255', '255,246,200', '255,222,245', '210,240,255'];
    for (let i = 0; i < 70; i++) {
      const x = r() * S, y = r() * S, rad = 0.5 + r() * r() * 1.6, a = 0.45 + r() * 0.55;
      const col = cols[(r() * cols.length) | 0];
      const gr = g.createRadialGradient(x, y, 0, x, y, rad * 2.4);
      gr.addColorStop(0, `rgba(${col},${a})`);
      gr.addColorStop(0.4, `rgba(${col},${a * 0.6})`);
      gr.addColorStop(1, `rgba(${col},0)`);
      g.fillStyle = gr;
      g.fillRect(x - rad * 3, y - rad * 3, rad * 6, rad * 6);
    }
    glitterURL = `url(${c.toDataURL('image/png')})`;
  } catch (e) {
    glitterURL = 'none';
  }
  return glitterURL;
}

function magicSparkle(container, root) {
  root.classList.add('fxm-sparkle');
  const gl = el('fxm-glitter', root);
  gl.style.backgroundImage = glitterTexture();
  const w = container.clientWidth || 200;
  const count = w < 150 ? 6 : w < 260 ? 9 : 13;
  const rand = Math.random;
  const pts = brightSpots(findMedia(container), count, rand);
  const stars = [];
  pts.forEach((p, i) => {
    const s = el('fxm-star' + (i % 3 === 0 ? ' fxm-star-lg' : i % 3 === 1 ? '' : ' fxm-star-sm'), root);
    const sz = (i % 3 === 0 ? 24 : i % 3 === 1 ? 16 : 10) * (0.85 + rand() * 0.3);
    s.style.left = (p.x * 100).toFixed(1) + '%';
    s.style.top = (p.y * 100).toFixed(1) + '%';
    s.style.setProperty('--fxm-sz', sz.toFixed(1) + '%');
    s.style.animationDuration = (2.2 + rand() * 1.8).toFixed(2) + 's';
    s.style.animationDelay = (-rand() * 4).toFixed(2) + 's';
    stars.push(s);
  });
  // relocate a star to a fresh spot each time it finishes a twinkle
  const onIter = (e) => {
    const s = e.target;
    if (!s.classList || !s.classList.contains('fxm-star') || rand() < 0.4) return;
    const p = brightSpots(null, 1, rand)[0];
    const q = pts[(rand() * pts.length) | 0];
    const x = rand() < 0.6 ? q.x + (rand() - 0.5) * 0.2 : p.x;
    const y = rand() < 0.6 ? q.y + (rand() - 0.5) * 0.2 : p.y;
    s.style.left = (Math.max(0.04, Math.min(0.96, x)) * 100).toFixed(1) + '%';
    s.style.top = (Math.max(0.04, Math.min(0.96, y)) * 100).toFixed(1) + '%';
  };
  root.addEventListener('animationiteration', onIter);
  return () => root.removeEventListener('animationiteration', onIter);
}

/* ---------- Living ---------- */

function magicLiving(container, root) {
  root.classList.add('fxm-living');
  const media = findMedia(container);
  const r = Math.random;
  const hadStyle = media ? media.hasAttribute('style') : false;
  if (media) {
    media.classList.add('fxm-living-media');
    media.style.setProperty('--fxm-ox', (30 + r() * 40).toFixed(1) + '%');
    media.style.setProperty('--fxm-oy', (30 + r() * 40).toFixed(1) + '%');
    media.style.setProperty('--fxm-dl', (-r() * 18).toFixed(2) + 's');
  }
  el('fxm-leak fxm-leak-a', root);
  el('fxm-leak fxm-leak-b', root);
  const motes = (container.clientWidth || 200) < 150 ? 3 : 6;
  for (let i = 0; i < motes; i++) {
    const m = el('fxm-mote', root);
    m.style.left = (8 + r() * 84).toFixed(1) + '%';
    m.style.top = (30 + r() * 65).toFixed(1) + '%';
    m.style.animationDuration = (7 + r() * 6).toFixed(2) + 's';
    m.style.animationDelay = (-r() * 12).toFixed(2) + 's';
    m.style.setProperty('--fxm-msz', (1.8 + r() * 1.8).toFixed(2) + '%');
  }
  return () => {
    if (media) {
      media.classList.remove('fxm-living-media');
      media.style.removeProperty('--fxm-ox');
      media.style.removeProperty('--fxm-oy');
      media.style.removeProperty('--fxm-dl');
      if (!hadStyle && !media.getAttribute('style')) media.removeAttribute('style');
    }
  };
}

/* ---------- Rainbow ---------- */

function magicRainbow(container, root) {
  root.classList.add('fxm-rainbow');
  const halo = el('fxm-rb-halo', root);
  el('fxm-rb-spin', halo);
  const glow = el('fxm-rb-glow', root);
  el('fxm-rb-spin', glow);
  const line = el('fxm-rb-line', root);
  el('fxm-rb-spin', line);
  root.style.setProperty('--fxm-rb-dl', (-Math.random() * 8).toFixed(2) + 's');
  return null;
}

const MAGIC_FN = { hologram: magicHologram, sparkle: magicSparkle, living: magicLiving, rainbow: magicRainbow };

/**
 * Attach a live magic effect to `container`. Returns { destroy() } which removes
 * every element, class, inline property, listener and loop it added.
 */
export function attachMagic(container, magicId, opts = {}) {
  const fn = MAGIC_FN[magicId];
  if (!fn || !container || !container.appendChild) return NOOP;
  const intensity = Math.max(0, Math.min(1, opts.intensity == null ? 1 : +opts.intensity || 0));
  const root = el('fxm-root');
  root.style.setProperty('--fxm-i', String(intensity));
  container.appendChild(root);
  const hadHost = container.classList.contains('fxm-host');
  container.classList.add('fxm-host');
  let cleanup = null;
  try { cleanup = fn(container, root); } catch (e) { cleanup = null; }
  let dead = false;
  return {
    destroy() {
      if (dead) return;
      dead = true;
      try { if (cleanup) cleanup(); } catch (e) { /* ignore */ }
      root.remove();
      if (!hadHost && !container.querySelector('.fxm-root')) container.classList.remove('fxm-host');
    },
  };
}
