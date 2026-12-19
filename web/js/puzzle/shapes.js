// Classic jigsaw piece geometry.
// Every interior edge is a 3-segment cubic Bézier "knob" with a little random
// jitter, shared by both neighbouring pieces so they interlock exactly.

export function mulberry32(seed) {
  let a = seed >>> 0;
  return function rng() {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function shuffle(arr, rng) {
  for (let i = arr.length - 1; i > 0; i--) {
    const j = Math.floor(rng() * (i + 1));
    [arr[i], arr[j]] = [arr[j], arr[i]];
  }
  return arr;
}

// How far knobs can stick out beyond a cell, as a fraction of the cell size.
export const PAD_RATIO = 0.34;

function makeEdge(rng) {
  const j = 0.035;
  const r = () => (rng() * 2 - 1) * j;
  return {
    dir: rng() < 0.5 ? 1 : -1,
    t: 0.085 + rng() * 0.02,
    a: r(), b: r(), c: r(), d: r(), e: r(),
  };
}

/** Normalised control points (x along the edge 0..1, y = bulge, +1 side). */
function edgePoints(E) {
  const { t, a, b, c, d, e } = E;
  return [
    [0, 0],
    [0.2, a], [0.5 + b + d, -t + c], [0.5 - t + b, t + c],
    [0.5 - 2 * t + b - d, 3 * t + c], [0.5 + 2 * t + b - d, 3 * t + c], [0.5 + t + b, t + c],
    [0.5 + b + d, -t + c], [0.8, e], [1, 0],
  ];
}

/**
 * Build the shared edge map for an n×n puzzle.
 * h[r][c]: edge between row r and r+1 in column c (bulge +1 = downward)
 * v[r][c]: edge between column c and c+1 in row r (bulge +1 = rightward)
 */
export function makeEdges(n, rng) {
  const h = []; const hd = [];
  const v = []; const vd = [];
  for (let r = 0; r < n - 1; r++) {
    h.push([]); hd.push([]);
    for (let c = 0; c < n; c++) { const e = makeEdge(rng); h[r].push(edgePoints(e)); hd[r].push(e.dir); }
  }
  for (let r = 0; r < n; r++) {
    v.push([]); vd.push([]);
    for (let c = 0; c < n - 1; c++) { const e = makeEdge(rng); v[r].push(edgePoints(e)); vd[r].push(e.dir); }
  }
  return { n, h, v, hd, vd };
}

// Map canonical points into board coordinates.
function hEdgeCoords(E, r, c, s) {
  const pts = E.h[r][c];
  const dir = E.hd[r][c];
  const X = c * s;
  const Y = (r + 1) * s;
  return pts.map(([x, y]) => [X + x * s, Y + y * s * dir]);
}
function vEdgeCoords(E, r, c, s) {
  const pts = E.v[r][c];
  const dir = E.vd[r][c];
  const X = (c + 1) * s;
  const Y = r * s;
  return pts.map(([x, y]) => [X + y * s * dir, Y + x * s]);
}

function bez(path, P, reverse) {
  const p = reverse ? P.slice().reverse() : P;
  path.bezierCurveTo(p[1][0], p[1][1], p[2][0], p[2][1], p[3][0], p[3][1]);
  path.bezierCurveTo(p[4][0], p[4][1], p[5][0], p[5][1], p[6][0], p[6][1]);
  path.bezierCurveTo(p[7][0], p[7][1], p[8][0], p[8][1], p[9][0], p[9][1]);
}

/** Trace piece (r,c) into a Path2D / CanvasRenderingContext2D in board coordinates. */
export function tracePiece(path, E, r, c, s) {
  const n = E.n;
  const x0 = c * s;
  const y0 = r * s;
  path.moveTo(x0, y0);
  // top: left → right
  if (r === 0) path.lineTo(x0 + s, y0); else bez(path, hEdgeCoords(E, r - 1, c, s), false);
  // right: top → bottom
  if (c === n - 1) path.lineTo(x0 + s, y0 + s); else bez(path, vEdgeCoords(E, r, c, s), false);
  // bottom: right → left
  if (r === n - 1) path.lineTo(x0, y0 + s); else bez(path, hEdgeCoords(E, r, c, s), true);
  // left: bottom → top
  if (c === 0) path.lineTo(x0, y0); else bez(path, vEdgeCoords(E, r, c - 1, s), true);
  path.closePath();
  return path;
}

export function piecePath(E, r, c, s) {
  return tracePiece(new Path2D(), E, r, c, s);
}

export function isEdgePiece(n, r, c) {
  return r === 0 || c === 0 || r === n - 1 || c === n - 1;
}

/**
 * Render one piece to its own canvas (image + bevel).
 * @param src  canvas/image already scaled to the board size in device pixels
 * @param shadow  bake a small drop shadow into the canvas (loose pieces). Baking it is much
 *   cheaper than a CSS drop-shadow filter on hundreds of elements, which re-runs on every repaint.
 * @param deco  optional (ctx, path, r, c, s, n) => void drawing extra detail on the picture
 *   (photo magic effects), in board coordinates, clipped to the piece
 * @returns canvas of size (s + 2*pad) * dpr
 */
export function renderPiece(src, E, r, c, s, dpr, shadow = false, deco = null) {
  const pad = Math.ceil(s * PAD_RATIO);
  const size = s + pad * 2;
  const cv = document.createElement('canvas');
  cv.width = Math.ceil(size * dpr);
  cv.height = Math.ceil(size * dpr);
  const ctx = cv.getContext('2d', { willReadFrequently: true });
  ctx.scale(dpr, dpr);
  ctx.translate(pad - c * s, pad - r * s);
  const p = piecePath(E, r, c, s);
  const n = E.n;

  if (shadow) {
    // two stacked offset fills read as a soft drop shadow at piece size, without the cost of
    // shadowBlur (a blur pass per piece; hundreds of pieces are rendered at once)
    ctx.save();
    ctx.fillStyle = 'rgba(60,30,5,0.24)';
    ctx.translate(0.4, 1.9);
    ctx.fill(p);
    ctx.translate(-0.2, -0.8);
    ctx.fill(p);
    ctx.restore();
  }

  ctx.save();
  ctx.clip(p);
  // draw only the needed source window (fast even for big boards)
  const sx = Math.max(0, (c * s - pad)) * dpr;
  const sy = Math.max(0, (r * s - pad)) * dpr;
  const sw = Math.min(n * s * dpr - sx, size * dpr);
  const sh = Math.min(n * s * dpr - sy, size * dpr);
  ctx.drawImage(src, sx, sy, sw, sh, sx / dpr, sy / dpr, sw / dpr, sh / dpr);
  if (deco) deco(ctx, p, r, c, s, n);

  // bevel: light top-left inner rim, dark bottom-right inner rim
  const lw = Math.max(1.6, s * 0.055);
  const off = lw * 0.45;
  ctx.lineJoin = 'round';
  ctx.lineWidth = lw;
  ctx.translate(off, off);
  ctx.strokeStyle = 'rgba(255,255,255,0.55)';
  ctx.stroke(p);
  ctx.translate(-2 * off, -2 * off);
  ctx.strokeStyle = 'rgba(40,20,0,0.38)';
  ctx.stroke(p);
  ctx.restore();

  // crisp thin outline
  ctx.lineWidth = Math.max(0.8, s * 0.014);
  ctx.strokeStyle = 'rgba(40,20,0,0.35)';
  ctx.stroke(p);
  return { canvas: cv, pad, size };
}
