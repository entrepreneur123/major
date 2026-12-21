// MAISON NOTE identity drafts: every letter is constructed here from rectangles, parallelograms,
// ellipses and an elliptical-pen stroke. No font file is read, traced or converted.
// Usage: node design/identity/src/build.cjs   (writes the SVGs and board.html next to this folder)
'use strict';
const fs = require('fs');
const path = require('path');

const OUT = path.resolve(__dirname, '..');
const INK = '#111111';
const r = (v) => { const x = Math.round(v * 100) / 100; return Object.is(x, -0) ? 0 : x; };
const rad = (d) => (d * Math.PI) / 180;

// ------------------------------------------------------------------ contours
// Solid contours run clockwise on screen, holes anticlockwise, so one nonzero path unions them.
const area = (p) => { let a = 0; for (let i = 0; i < p.length; i++) { const [x1, y1] = p[i], [x2, y2] = p[(i + 1) % p.length]; a += x1 * y2 - x2 * y1; } return a / 2; };
const dedupe = (p) => p.filter((q, i) => i === 0 || Math.hypot(q[0] - p[i - 1][0], q[1] - p[i - 1][1]) > 1e-6);
const poly = (pts, hole = false) => { const p = dedupe(pts); return { k: 'p', pts: (area(p) > 0) !== hole ? p : p.slice().reverse() }; };
const rect = (x, y, w, h) => poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]]);
const para = (xt, yt, xb, yb, hw) => poly([[xt, yt], [xt + hw, yt], [xb + hw, yb], [xb, yb]]);
const ell = (cx, cy, rx, ry, hole = false) => ({ k: 'e', cx, cy, rx, ry, cw: !hole });
const rr = (x, y, w, h, rx, ry, hole = false) => ({ k: 'r', x, y, w, h, rx, ry, cw: !hole });

function tf(c, s, tx, ty) {
  if (c.k === 'p') return { k: 'p', pts: c.pts.map(([x, y]) => [x * s + tx, y * s + ty]) };
  if (c.k === 'e') return { ...c, cx: c.cx * s + tx, cy: c.cy * s + ty, rx: c.rx * s, ry: c.ry * s };
  return { ...c, x: c.x * s + tx, y: c.y * s + ty, w: c.w * s, h: c.h * s, rx: c.rx * s, ry: c.ry * s };
}
const tfAll = (cs, s, tx, ty) => cs.map((c) => tf(c, s, tx, ty));

function bounds(cs) {
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
  const add = (x, y) => { x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y); };
  for (const c of cs) {
    if (c.k === 'p') c.pts.forEach(([x, y]) => add(x, y));
    else if (c.k === 'e') { add(c.cx - c.rx, c.cy - c.ry); add(c.cx + c.rx, c.cy + c.ry); }
    else { add(c.x, c.y); add(c.x + c.w, c.y + c.h); }
  }
  return { x0, y0, x1, y1, w: x1 - x0, h: y1 - y0 };
}

function dOf(c) {
  if (c.k === 'p') return 'M' + c.pts.map(([x, y]) => `${r(x)} ${r(y)}`).join('L') + 'Z';
  if (c.k === 'e') {
    const sw = c.cw ? 1 : 0, { cx, cy, rx, ry } = c;
    return `M${r(cx + rx)} ${r(cy)}A${r(rx)} ${r(ry)} 0 1 ${sw} ${r(cx - rx)} ${r(cy)}A${r(rx)} ${r(ry)} 0 1 ${sw} ${r(cx + rx)} ${r(cy)}Z`;
  }
  const { x, y, w, h, rx, ry } = c, A = (X, Y, sw) => `A${r(rx)} ${r(ry)} 0 0 ${sw} ${r(X)} ${r(Y)}`;
  if (c.cw) return `M${r(x + rx)} ${r(y)}H${r(x + w - rx)}${A(x + w, y + ry, 1)}V${r(y + h - ry)}${A(x + w - rx, y + h, 1)}H${r(x + rx)}${A(x, y + h - ry, 1)}V${r(y + ry)}${A(x + rx, y, 1)}Z`;
  return `M${r(x + rx)} ${r(y)}${A(x, y + ry, 0)}V${r(y + h - ry)}${A(x + rx, y + h, 0)}H${r(x + w - rx)}${A(x + w, y + h - ry, 0)}V${r(y + ry)}${A(x + w - rx, y, 0)}Z`;
}
const dAll = (cs) => cs.map(dOf).join('');

// ------------------------------------------------------------------ skeleton + elliptical pen
const arcPts = (cx, cy, rx, ry, t0, t1, step = 1.5) => {
  const n = Math.max(2, Math.ceil(Math.abs(t1 - t0) / step)), out = [];
  for (let i = 0; i <= n; i++) { const t = rad(t0 + ((t1 - t0) * i) / n); out.push([cx + rx * Math.cos(t), cy + ry * Math.sin(t)]); }
  return out;
};
const linePts = (p, q, n = 8) => Array.from({ length: n + 1 }, (_, i) => [p[0] + ((q[0] - p[0]) * i) / n, p[1] + ((q[1] - p[1]) * i) / n]);
const cubicPts = (p0, p1, p2, p3, n = 60) => Array.from({ length: n + 1 }, (_, i) => {
  const t = i / n, u = 1 - t;
  return [0, 1].map((k) => u * u * u * p0[k] + 3 * u * u * t * p1[k] + 3 * u * t * t * p2[k] + t * t * t * p3[k]);
});

// An axis-aligned elliptical pen (half-widths a = vertical-stroke/2, b = horizontal-stroke/2)
// gives the optical contrast of a drawn letter: sides of bowls = stem weight, tops = bar weight.
function penStroke(pts, a, b) {
  const p = dedupe(pts), L = [], R = [];
  for (let i = 0; i < p.length; i++) {
    const A = p[Math.max(0, i - 1)], B = p[Math.min(p.length - 1, i + 1)];
    let tx = B[0] - A[0], ty = B[1] - A[1]; const l = Math.hypot(tx, ty); tx /= l; ty /= l;
    const nx = -ty, ny = tx, den = Math.sqrt(a * a * nx * nx + b * b * ny * ny);
    const sx = (a * a * nx) / den, sy = (b * b * ny) / den;
    L.push([p[i][0] + sx, p[i][1] + sy]); R.push([p[i][0] - sx, p[i][1] - sy]);
  }
  return poly(L.concat(R.reverse()));
}

// horizontal width of a diagonal whose perpendicular thickness is td
function hwFor(dy, dxOf, td) { let hw = td; for (let i = 0; i < 8; i++) hw = td * Math.sqrt(1 + (dxOf(hw) / dy) ** 2); return hw; }

// ------------------------------------------------------------------ glyphs (cap height H = 100, y down)
const G = {
  I: (s) => ({ adv: s.sv, c: [rect(0, 0, s.sv, s.H)], L: 1, R: 1 }),
  E: (s) => {
    const W = s.w.E, H = s.H, ym = H * (s.eMidY ?? 0.49) - s.sh / 2;
    return { adv: W, c: [rect(0, 0, s.sv, H), rect(0, 0, W * (s.eTop ?? 0.95), s.sh), rect(0, ym, W * (s.eMid ?? 0.86), s.sh), rect(0, H - s.sh, W, s.sh)], L: 1, R: 0.42 };
  },
  T: (s) => { const W = s.w.T; return { adv: W, c: [rect(0, 0, W, s.sh), rect((W - s.sv) / 2, 0, s.sv, s.H)], L: 0.2, R: 0.2 }; },
  N: (s) => {
    const W = s.w.N, H = s.H, hw = hwFor(H, (h) => W - h, s.sd);
    return { adv: W, c: [rect(0, 0, s.sv, H), rect(W - s.sv, 0, s.sv, H), para(0, 0, W - hw, H, hw)], L: 1, R: 1 };
  },
  M: (s) => {
    const W = s.w.M, H = s.H, cx = W / 2, vy = s.mV ?? H, hw = hwFor(vy, (h) => cx - h / 2, s.sd);
    return { adv: W, c: [rect(0, 0, s.sv, H), rect(W - s.sv, 0, s.sv, H), para(0, 0, cx - hw / 2, vy, hw), para(W - hw, 0, cx - hw / 2, vy, hw)], L: 1, R: 1 };
  },
  A: (s) => {
    const W = s.w.A, H = s.H, cx = W / 2, fa = s.aFlat ?? 0, yA = fa > 0 ? 0 : -s.ov * 1.4;
    const dx = cx - fa / 2, dy = H - yA, hw = s.sd * Math.sqrt(1 + (dx / dy) ** 2);
    const yi = H - ((cx - hw) / dx) * dy;
    const c = [poly([[0, H], [cx - fa / 2, yA], [cx + fa / 2, yA], [W, H], [W - hw, H], [cx, yi], [hw, H]])];
    const yc = s.aBar ?? 68, xL = hw + ((H - yc) / dy) * dx, bh = s.sh * 0.95;
    c.push(rect(xL - hw / 2, yc - bh / 2, W - 2 * xL + hw, bh));
    return { adv: W, c, L: s.aSide ?? 0.06, R: s.aSide ?? 0.06 };
  },
  O: (s) => {
    const W = s.w.O, H = s.H, ov = s.ov;
    if (s.round === 'stadium') {
      const cr = s.capR;
      return { adv: W, c: [rr(0, -ov, W, H + 2 * ov, W / 2, cr), rr(s.sv, -ov + s.sh, W - 2 * s.sv, H + 2 * ov - 2 * s.sh, W / 2 - s.sv, cr - s.sh, true)], L: 0.6, R: 0.6 };
    }
    return { adv: W, c: [ell(W / 2, H / 2, W / 2, H / 2 + ov), ell(W / 2, H / 2, W / 2 - s.sv, H / 2 + ov - s.sh, true)], L: 0.58, R: 0.58 };
  },
  S: (s) => (s.round === 'stadium' ? sStadium(s) : sEllipse(s)),
};

// Geometric S: two elliptical bowls joined by their common inner tangent (the spine).
function sEllipse(s) {
  const W = s.w.S, H = s.H, ov = s.ov, a = s.sv / 2, b = s.sh / 2;
  const yt = -ov + b, yb = H + ov - b, Hc = yb - yt;
  const ryL = Hc * (s.sq ?? 0.235), ryU = ryL * (s.su ?? 0.92), RxL = W / 2 - a, k = RxL / ryL, cxn = W / 2 / k;
  const c1 = [cxn, yt + ryU], c2 = [cxn, yb - ryL], D = c2[1] - c1[1];
  const alpha = Math.acos((ryU + ryL) / D), ang = Math.PI / 2 + alpha, deg = (ang * 180) / Math.PI;
  const P1 = [c1[0] + ryU * Math.cos(ang), c1[1] + ryU * Math.sin(ang)], P2 = [c2[0] - ryL * Math.cos(ang), c2[1] - ryL * Math.sin(ang)];
  const pts = [
    ...arcPts(c1[0], c1[1], ryU, ryU, s.sTop ?? -32, deg - 360),
    ...linePts(P1, P2, 10).slice(1, -1),
    ...arcPts(c2[0], c2[1], ryL, ryL, deg - 180, s.sBot ?? 148),
  ].map(([x, y]) => [x * k, y]);
  return { adv: W, c: [penStroke(pts, a, b)], L: 0.7, R: 0.7 };
}

// Condensed S: straight sides, half-elliptical caps (same as the stadium O), curved spine.
function sStadium(s) {
  const W = s.w.S, H = s.H, ov = s.ov, a = s.sv / 2, b = s.sh / 2;
  const xl = a, xr = W - a, xc = W / 2, rx = (xr - xl) / 2, yt = -ov + b, yb = H + ov - b, cr = s.capR - b;
  const [t1, sp1, sp2, t2, kk] = s.sCond;
  const pts = [
    ...linePts([xr, t1], [xr, yt + cr], 4),
    ...arcPts(xc, yt + cr, rx, cr, 0, -180).slice(1),
    ...linePts([xl, yt + cr], [xl, sp1], 4).slice(1),
    ...cubicPts([xl, sp1], [xl, sp1 + kk], [xr, sp2 - kk], [xr, sp2]).slice(1),
    ...linePts([xr, sp2], [xr, yb - cr], 4).slice(1),
    ...arcPts(xc, yb - cr, rx, cr, 0, 180).slice(1),
    ...linePts([xl, yb - cr], [xl, t2], 4).slice(1),
  ];
  return { adv: W, c: [penStroke(pts, a, b)], L: 0.78, R: 0.78 };
}

// ------------------------------------------------------------------ setting
const EM = 100 / 0.7; // cap height = 0.7 em, so tracking can be quoted in em
function setLine(s, text) {
  const out = [], pos = {};
  let x = 0, prev = null, space = false;
  [...text].forEach((ch, i) => {
    if (ch === ' ') { space = true; return; }
    const g = G[ch](s);
    if (prev) x += prev.R * s.sb + s.track + g.L * s.sb + ((s.kern || {})[prev.ch + ch] || 0) + (space ? s.space + s.track : 0);
    space = false;
    out.push(...tfAll(g.c, 1, x, 0));
    pos[i] = { x, adv: g.adv };
    x += g.adv; prev = { ...g, ch };
  });
  return { c: out, pos, width: x };
}

// ------------------------------------------------------------------ the four directions
const BASE = { H: 100 };
const STYLES = {
  a: { ...BASE, name: 'A 라인', sv: 8, sh: 7.2, sd: 7.4, ov: 1.8, w: { M: 90, A: 86, S: 56, O: 103.6, N: 80, T: 72, E: 54 }, mV: 100, aFlat: 0, aBar: 69, sb: 11, track: 0.18 * EM, space: 24, sq: 0.235, su: 0.9 },
  b: { ...BASE, name: 'B 톨', sv: 8.6, sh: 7.6, sd: 8.2, ov: 1.2, w: { M: 62, A: 56, S: 46, O: 48, N: 50, T: 46, E: 39 }, mV: 84, aFlat: 8, aBar: 70, round: 'stadium', capR: 24, sCond: [31, 33, 67, 69, 20], sb: 10, track: 0.12 * EM, space: 20 },
  c: { ...BASE, name: 'C 그로테스크', sv: 15, sh: 13.4, sd: 14, ov: 1.6, w: { M: 86, A: 76, S: 62, O: 84, N: 72, T: 64, E: 56 }, mV: 100, aFlat: 13, aBar: 71, aSide: 0.2, sb: 11, track: 0.05 * EM, space: 34, sq: 0.24, su: 0.92, ligTE: true },
  d: { ...BASE, name: 'D 스택', sv: 10.5, sh: 9.4, sd: 10, ov: 1.7, w: { M: 86, A: 80, S: 58, O: 94, N: 76, T: 66, E: 54 }, mV: 100, aFlat: 5, aBar: 69, sb: 10.5, track: 0.1 * EM, space: 28, sq: 0.235, su: 0.91, lead: 134 },
};

function wordmark(key) {
  const s = STYLES[key];
  if (key === 'd') {
    const l1 = setLine(s, 'MAISON'), l2 = setLine(s, 'NOTE');
    return [...l1.c, ...tfAll(l2.c, 1, 0, s.lead)];
  }
  const line = setLine(s, 'MAISON NOTE');
  if (s.ligTE) { // T's bar runs on into E's top arm: the one custom detail of direction C
    const t = line.pos[8], e = line.pos[10];
    line.c.push(rect(t.x + t.adv - 1, 0, e.x - (t.x + t.adv) + 2, s.sh));
  }
  return line.c;
}

// ------------------------------------------------------------------ monograms
function monogram(key) {
  if (key === 'a') { // M standing on a ruled line
    const s = { ...STYLES.a, sv: 10.5, sh: 9.4, sd: 9.8, w: { ...STYLES.a.w, M: 96 } };
    const m = G.M(s);
    return [...m.c, rect(0, 100 + 20, 96, 9.4)];
  }
  if (key === 'b') { // condensed M + N pair
    const s = { ...STYLES.b, sv: 10, sh: 8.8, sd: 9.6, track: 0, sb: 9 };
    return setLine(s, 'MN').c;
  }
  if (key === 'c') { // M and N share the middle stem
    const s = { ...STYLES.c, sv: 16, sh: 14.4, sd: 15, w: { ...STYLES.c.w, M: 88, N: 74 } };
    const m = G.M(s), n = G.N(s);
    return [...m.c, ...tfAll(n.c, 1, s.w.M - s.sv, 0)];
  }
  // d: M over N, centred
  const s = { ...STYLES.d, sv: 14, sh: 12.6, sd: 13.4, w: { ...STYLES.d.w, M: 104, N: 92 } };
  const m = G.M(s), n = G.N(s), W = 104;
  return [...m.c, ...tfAll(n.c, 1, (W - 92) / 2, 100 + 24)];
}

// fit contours into a square box of side `box`, content at most `fill` of it, optically centred
function fitSquare(cs, box, fill, dy = 0) {
  const b = bounds(cs), sc = (box * fill) / Math.max(b.w, b.h);
  return tfAll(cs, sc, (box - b.w * sc) / 2 - b.x0 * sc, (box - b.h * sc) / 2 - b.y0 * sc + dy);
}

// ------------------------------------------------------------------ reaction marks (24 grid, stroke 1.5)
const REACT = [
  ['empathy', '공감', '<path d="M5 4.5h14a1.5 1.5 0 0 1 1.5 1.5v9.5a1.5 1.5 0 0 1-1.5 1.5h-8.5l-4.5 3.5V17H5a1.5 1.5 0 0 1-1.5-1.5V6A1.5 1.5 0 0 1 5 4.5z"/><path d="M8.75 10.9l2.3 2.3 4.2-4.4"/>'],
  ['want', '갖고 싶어요', '<path d="M12 19.5s-7.25-4.3-7.25-9.7A3.9 3.9 0 0 1 12 7.35a3.9 3.9 0 0 1 7.25 2.45c0 5.4-7.25 9.7-7.25 9.7z"/>'],
  ['daily', '데일리 추천', '<rect x="4" y="5.5" width="16" height="14.5" rx="1.5"/><path d="M4 9.5h16M8.5 3.5v3.5M15.5 3.5v3.5"/><rect x="13.25" y="13.25" width="3" height="3" rx=".5"/>'],
  ['gift', '선물 추천', '<rect x="4" y="9" width="16" height="4" rx=".75"/><path d="M5.5 13v7.5h13V13M12 9v11.5"/><path d="M12 9c-1.4-2.9-4.8-3.6-4.8-1.6 0 1.2 1.6 1.6 4.8 1.6zM12 9c1.4-2.9 4.8-3.6 4.8-1.6 0 1.2-1.6 1.6-4.8 1.6z"/>'],
  ['keep', '소장 가치', '<path d="M6.5 3.5h11M6.5 20.5h11"/><path d="M8 3.5c0 4.6 4 5.4 4 8.5s-4 3.9-4 8.5M16 3.5c0 4.6-4 5.4-4 8.5s4 3.9 4 8.5"/>'],
  ['weigh', '고민 중', '<path d="M12 4v15.5M8.5 19.5h7M4.5 8.2l15-1.4"/><path d="M4.5 8.2l-2 5.3h4zM19.5 6.8l-2 5.3h4z"/>'],
  ['store', '매장에서 봤어요', '<path d="M3.5 9.5L5 4.5h14l1.5 5"/><path d="M3.5 9.5a2.125 2.125 0 0 0 4.25 0 2.125 2.125 0 0 0 4.25 0 2.125 2.125 0 0 0 4.25 0 2.125 2.125 0 0 0 4.25 0"/><path d="M5 12v8.5h14V12M10 20.5v-5h4v5"/>'],
  ['price', '가격이 아쉬워요', '<path d="M3.5 10.6V4.5a1 1 0 0 1 1-1h6.1l7 7a1.2 1.2 0 0 1 0 1.7l-5.2 5.2a1.2 1.2 0 0 1-1.7 0z"/><circle cx="7.4" cy="7.4" r="1.2"/><path d="M19.5 13.5v7M17.25 18.25l2.25 2.25 2.25-2.25"/>'],
];
const reactSvg = (inner, title) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" role="img" aria-label="${title}"><title>${title}</title>${inner}</svg>`;

// ------------------------------------------------------------------ files
const svgDoc = (cs, title, { pad = 0, fill = INK, scale = 1 } = {}) => {
  const b = bounds(cs), x0 = b.x0 - pad, y0 = b.y0 - pad, w = b.w + 2 * pad, h = b.h + 2 * pad;
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${r(x0)} ${r(y0)} ${r(w)} ${r(h)}" width="${r(w * scale)}" height="${r(h * scale)}" role="img" aria-label="${title}"><title>${title}</title><path fill="${fill}" d="${dAll(cs)}"/></svg>\n`;
};
const squareDoc = (cs, size, title, { bg = null, fill = INK } = {}) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${size} ${size}" width="${size}" height="${size}" role="img" aria-label="${title}"><title>${title}</title>${bg ? `<rect width="${size}" height="${size}" fill="${bg}"/>` : ''}<path fill="${fill}" d="${dAll(cs)}"/></svg>\n`;

const write = (rel, txt) => { const f = path.join(OUT, rel); fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, txt); return f; };

const WM = {}, MONO = {}, ICON = {};
for (const k of Object.keys(STYLES)) {
  WM[k] = wordmark(k);
  write(`wordmark/wordmark_${k}.svg`, svgDoc(WM[k], `MAISON NOTE wordmark, direction ${k.toUpperCase()} (draft)`, { scale: 0.4 }));
  MONO[k] = fitSquare(monogram(k), 100, 0.8);
  write(`monogram/monogram_${k}.svg`, squareDoc(MONO[k], 100, `MAISON NOTE monogram, direction ${k.toUpperCase()} (draft)`));
}
// Adaptive icon: 108 x 108 canvas, launcher shows the central 72, mask-safe circle is 66 across.
// The mark is kept inside a 40 x 40 box so its corners stay well inside the 66 circle.
const ICON_DIRS = (process.env.ICON_DIRS || 'c,a').split(',');
for (const k of ICON_DIRS) {
  const mark = monogram(k), b = bounds(mark), sc = 40 / Math.max(b.w, b.h);
  ICON[k] = tfAll(mark, sc, 54 - (b.w * sc) / 2 - b.x0 * sc, 54 - (b.h * sc) / 2 - b.y0 * sc);
  write(`app-icon/icon_${k}_foreground.svg`, squareDoc(ICON[k], 108, `Adaptive icon foreground ${k.toUpperCase()}`));
  write(`app-icon/icon_${k}_on_white.svg`, squareDoc(ICON[k], 108, `Icon ${k.toUpperCase()} on white`, { bg: '#FFFFFF' }));
  write(`app-icon/icon_${k}_on_black.svg`, squareDoc(ICON[k], 108, `Icon ${k.toUpperCase()} on black`, { bg: INK, fill: '#FFFFFF' }));
}
for (const [id, label, inner] of REACT) write(`reactions/react_${id}.svg`, reactSvg(inner, label) + '\n');

module.exports = { STYLES, WM, MONO, ICON, ICON_DIRS, REACT, bounds, dAll, reactSvg, EM };
if (require.main === module) require('./board.cjs');
