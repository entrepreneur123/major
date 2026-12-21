// MAISON NOTE: original product illustrations, drawn as SVG at runtime.
//
// Style: an e-commerce cutout seen at thumbnail size. One flat background colour, the product
// large and centred, real material colours with soft volume (gradients, a blurred contact
// shadow, a faint highlight). No outlines, no text, no letters, no brand logos: hardware is
// generic and patterns are abstract and low-contrast.
//
//   artSVG(spec[, uid]) -> standalone SVG string (viewBox 0 0 300 360, no width/height).
//                          Every gradient / filter / pattern / clipPath id carries a per-call
//                          suffix so many inline copies never collide. Pass `uid` to fix it
//                          (then the output is fully deterministic for that spec).
//   artURI(spec)        -> data: URI for <img src>, memoised per spec.
//   TONES               -> tone name -> { fill, line, hi, lo, ... } material colours.
//
// spec = PRODUCTS[i].art = { k: kind, tone, ...flags }. Unknown kinds fall back to a small
// generic gem; nothing here throws.

export const BG = '#F3F2EF';

// fill: base colour · hi/lo: lit/shaded ends of the material gradient · line: seam ink
// (same hue, darker) · pat: pattern ink · dark: dark material · trim: leather trim key
export const TONES = {
  noir:      { fill: '#211F1D', hi: '#4A453F', lo: '#0D0C0B', line: '#000000', pat: '#000000', dark: 1 },
  ivoire:    { fill: '#ECE6DA', hi: '#FBF9F4', lo: '#CBC2B1', line: '#B3A792', pat: '#A99C85' },
  camel:     { fill: '#B98A5A', hi: '#D5A877', lo: '#8C6036', line: '#6E4A26', pat: '#6E4A26' },
  cognac:    { fill: '#8A4A24', hi: '#B26A3B', lo: '#572B11', line: '#3E1E0A', pat: '#3E1E0A', dark: 1 },
  rouge:     { fill: '#85202A', hi: '#B23B45', lo: '#4F0E15', line: '#3A080E', pat: '#3A080E', dark: 1 },
  vert:      { fill: '#2C4636', hi: '#4D6E58', lo: '#16261D', line: '#0F1B14', pat: '#0F1B14', dark: 1 },
  bleu:      { fill: '#1F2942', hi: '#3B4B72', lo: '#0E1424', line: '#080C17', pat: '#A8B4D2', dark: 1 },
  rose:      { fill: '#E3BAB2', hi: '#F4D7D0', lo: '#BF9087', line: '#9C6F66', pat: '#9C6F66' },
  gris:      { fill: '#9C9891', hi: '#BDB9B2', lo: '#76726B', line: '#57534E', pat: '#57534E' },
  or:        { fill: '#CDAB66', hi: '#F2E2B5', lo: '#93702F', line: '#765722', metal: 'au' },
  argent:    { fill: '#CDCFD1', hi: '#F7F8F8', lo: '#979A9F', line: '#73767B', metal: 'ag' },
  nacre:     { fill: '#F3EEE6', hi: '#FFFFFF', lo: '#D8CEC0', line: '#B4A794', metal: 'nc' },
  beige:     { fill: '#D9C5A2', hi: '#EDDFC6', lo: '#B39B76', line: '#8F7856', pat: '#8F7856' },
  brun:      { fill: '#4E3324', hi: '#7A543C', lo: '#2B1A10', line: '#1E120A', pat: '#1E120A', dark: 1 },
  mono:      { fill: '#5B402C', hi: '#7D5B40', lo: '#36251A', line: '#24180F', pat: '#CDAF7C', trim: 'vach', dark: 1 },
  goyardine: { fill: '#1F1D1C', hi: '#423D38', lo: '#0C0B0A', line: '#000000', pat: '#B3A893', trim: 'noir', dark: 1 },
  ggsupreme: { fill: '#C9B28C', hi: '#DECCAA', lo: '#A48B64', line: '#6A5234', pat: '#5A4129', trim: 'choc' },
  multi:     { fill: '#EFE5D2', hi: '#FBF6EC', lo: '#D6C6AA', line: '#A8884E', pat: '#2E3B5C' },
};

// Leather trims and straps for canvas tones.
const TRIM = {
  vach: { fill: '#C9935D', hi: '#E7B987', lo: '#93653A' },
  noir: { fill: '#211F1D', hi: '#4A453F', lo: '#0D0C0B', dark: 1 },
  choc: { fill: '#4A3022', hi: '#71503B', lo: '#28190F', dark: 1 },
};

// Muted metals: [offset, colour] stops for a diagonal linear gradient.
const METALS = {
  au: [[0, '#F0E2B8'], [0.32, '#D3B273'], [0.58, '#A98545'], [0.8, '#E2CB92'], [1, '#B7924F']],
  ag: [[0, '#FAFAFA'], [0.32, '#D6D8DA'], [0.58, '#A0A3A8'], [0.8, '#E8E9EB'], [1, '#B6B9BD']],
  ro: [[0, '#F6DDCD'], [0.32, '#DCA78D'], [0.58, '#B37862'], [0.8, '#ECC8B4'], [1, '#C48D76']],
  dk: [[0, '#B8954F'], [0.5, '#8A6A30'], [1, '#6B4F20']],
};
const METAL_EDGE = { au: '#8C6A31', ag: '#878A8F', ro: '#9A604B', nc: '#C8BCA8' };

// ---------------------------------------------------------------------------------------------
// String helpers. Every number is rounded to 0.1 so output stays small and stable.
// ---------------------------------------------------------------------------------------------
const r1 = (v) => Math.round(v * 10) / 10 + 0; // + 0 turns -0 into 0
const fmt = (v) => (typeof v === 'number' ? String(r1(v)) : v);
const P = (s, ...v) => { let o = s[0]; for (let i = 0; i < v.length; i++) o += fmt(v[i]) + s[i + 1]; return o; };
const ALIAS = { sw: 'stroke-width', da: 'stroke-dasharray', dof: 'stroke-dashoffset', lc: 'stroke-linecap',
  op: 'opacity', fo: 'fill-opacity', so: 'stroke-opacity', fr: 'fill-rule', cp: 'clip-path', tf: 'transform', pl: 'pathLength' };
const at = (o) => {
  let s = '';
  for (const k in o) { const v = o[k]; if (v !== undefined && v !== null && v !== false && v !== '') s += ` ${ALIAS[k] || k}="${fmt(v)}"`; }
  return s;
};
const el = (t, o, inner) => (inner == null ? `<${t}${at(o)}/>` : `<${t}${at(o)}>${inner}</${t}>`);
const pth = (d, o) => el('path', { d, ...o });
const stops = (list) => list.map(([off, col, a]) => `<stop offset="${off}" stop-color="${col}"${a == null ? '' : ` stop-opacity="${a}"`}/>`).join('');
const linG = (id, list, x1 = 0, y1 = 0, x2 = 0, y2 = 1, extra = '') =>
  `<linearGradient id="${id}" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}"${extra}>${stops(list)}</linearGradient>`;
const radG = (id, list, cx = 0.5, cy = 0.5, r = 0.5, extra = '') =>
  `<radialGradient id="${id}" cx="${cx}" cy="${cy}" r="${r}"${extra}>${stops(list)}</radialGradient>`;

// Rounded rectangle; r = number or [tl, tr, br, bl].
function rr(x, y, w, h, r = 0) {
  const [a, b, c, d] = Array.isArray(r) ? r : [r, r, r, r];
  return P`M${x + a} ${y}H${x + w - b}Q${x + w} ${y} ${x + w} ${y + b}V${y + h - c}Q${x + w} ${y + h} ${x + w - c} ${y + h}H${x + d}Q${x} ${y + h} ${x} ${y + h - d}V${y + a}Q${x} ${y} ${x + a} ${y}Z`;
}
// Polygon with rounded corners: pts = [[x, y, r?], ...].
function rpoly(pts, rd = 0) {
  const n = pts.length; let d = '';
  for (let i = 0; i < n; i++) {
    const [x, y, r = rd] = pts[i];
    if (!r) { d += P`${i ? 'L' : 'M'}${x} ${y}`; continue; }
    const p = pts[(i + n - 1) % n], q = pts[(i + 1) % n];
    const l1 = Math.hypot(p[0] - x, p[1] - y) || 1, l2 = Math.hypot(q[0] - x, q[1] - y) || 1;
    const k = Math.min(r, l1 / 2, l2 / 2);
    d += P`${i ? 'L' : 'M'}${x + (p[0] - x) / l1 * k} ${y + (p[1] - y) / l1 * k}Q${x} ${y} ${x + (q[0] - x) / l2 * k} ${y + (q[1] - y) / l2 * k}`;
  }
  return d + 'Z';
}
// Mirror a right half-outline (dx from the centre line, top to bottom) into a full polygon.
const mir = (half, cx = 150) => [...half.map(([dx, y, r]) => [cx + dx, y, r]),
  ...half.slice(0, -1).reverse().filter(([dx]) => dx !== 0).map(([dx, y, r]) => [cx - dx, y, r])];
const flipX = (pts, cx = 150) => pts.map(([x, y, r]) => [2 * cx - x, y, r]);

// ---------------------------------------------------------------------------------------------
// Render context: defs registry with per-call unique ids.
// ---------------------------------------------------------------------------------------------
let SEQ = 0;
class Ctx {
  constructor(spec, uid) {
    this.s = spec;
    this.t = TONES[spec.tone] || TONES.camel;
    this.u = uid;
    this.defs = '';
    this.have = {};
  }
  id(n) { return `${n}_${this.u}`; }
  def(n, make) {
    const id = this.id(n);
    if (!this.have[n]) { this.have[n] = 1; const d = make(id); this.defs += d; } // make() may add nested defs first
    return `url(#${id})`;
  }
  // Material gradient for a tone (or trim) object.
  mat(t = this.t, n = 'g') { return this.def(n, (id) => linG(id, [[0, t.hi], [0.48, t.fill], [1, t.lo]], 0.15, 0, 0.75, 1)); }
  get g() { return this.mat(); }
  // Darker variant for back panels and insides.
  // Soft puff highlight used inside quilted patterns.
  get puff() { const t = this.t; return this.def('pf', (id) => radG(id, [[0, '#fff', t.dark ? 0.1 : 0.3], [1, '#fff', 0]])); }
  get gb() { const t = this.t; return this.def('gb', (id) => linG(id, [[0, t.fill], [0.25, t.lo], [1, t.lo]], 0, 0, 0.4, 1)); }
  // Volume overlay: darker at the sides, soft light just left of centre.
  get v() {
    return this.def('v', (id) => linG(id, [[0, '#000', 0.3], [0.16, '#000', 0.05], [0.38, '#fff', 0.1], [0.56, '#fff', 0],
      [0.82, '#000', 0.06], [1, '#000', 0.34]], 0, 0, 1, 0));
  }
  // Vertical light falloff overlay (top lit).
  get vv() { return this.def('vv', (id) => linG(id, [[0, '#fff', 0.14], [0.35, '#fff', 0], [0.8, '#000', 0.05], [1, '#000', 0.22]])); }
  metal(k = 'au') {
    if (k === 'nc') return this.def('nc', (id) => radG(id, [[0, '#FFFFFF'], [0.45, '#F6F1EA'], [0.75, '#E9E1DE'], [0.92, '#DCD1C2'], [1, '#CFC2AE']], 0.38, 0.32, 0.7));
    return this.def(k, (id) => linG(id, METALS[k] || METALS.au, 0, 0, 1, 1));
  }
  // Blur filters: contact (wide), tight (contact core / flap shadows), drop (flat lays).
  blur(n, sd, flat = 1) {
    const r = flat ? 'x="-40%" y="-300%" width="180%" height="700%"' : 'x="-15%" y="-15%" width="130%" height="130%"';
    return this.def(n, (id) => `<filter id="${id}" ${r}><feGaussianBlur stdDeviation="${sd}"/></filter>`);
  }
  get drop() {
    return this.def('ds', (id) => `<filter id="${id}" x="-15%" y="-15%" width="130%" height="140%"><feGaussianBlur in="SourceAlpha" stdDeviation="4"/>`
      + '<feOffset dy="5"/><feComponentTransfer><feFuncA type="linear" slope=".2"/></feComponentTransfer>'
      + '<feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter>');
  }
  clip(n, d) { const id = this.id(n); this.defs += `<clipPath id="${id}"><path d="${d}"/></clipPath>`; return `url(#${id})`; }
  pat(n, ink) {
    const t = this.t; const k = ink || t.pat || t.line;
    return this.def('p' + n, (id) => { const [w, h, body, tr] = PATS[n](k, t, this); return `<pattern id="${id}" width="${w}" height="${h}" patternUnits="userSpaceOnUse"${tr ? ` patternTransform="${tr}"` : ''}>${body}</pattern>`; });
  }
}

// Abstract patterns: [tileW, tileH, content, transform?]. Low contrast by design.
const PATS = {
  mono: (k) => [26, 26, `<g fill="${k}" opacity=".5"><path d="M6.5 2.6l1 2.9 2.9 1-2.9 1-1 2.9-1-2.9-2.9-1 2.9-1z"/><circle cx="19.5" cy="19.5" r="1.5"/><circle cx="19.5" cy="6.5" r=".8"/><circle cx="6.5" cy="19.5" r=".8"/></g>`],
  quilt: (k, t, c) => [28, 28, `<g fill="${c.puff}"><ellipse cx="14" cy="13" rx="12" ry="11"/><ellipse cx="0" cy="27" rx="12" ry="11"/><ellipse cx="28" cy="27" rx="12" ry="11"/><ellipse cx="0" cy="-1" rx="12" ry="11"/><ellipse cx="28" cy="-1" rx="12" ry="11"/></g>`
    + `<path d="M0 0L28 28M28 0L0 28" stroke="${k}" stroke-width="3.2" opacity="${t.dark ? 0.35 : 0.1}"/>`
    + `<path d="M0 0L28 28M28 0L0 28" stroke="${k}" stroke-width="1" opacity="${t.dark ? 0.7 : 0.38}"/>`
    + `<path d="M1.5 0L28 26.5M26.5 0L0 26.5" stroke="#fff" stroke-width=".9" opacity="${t.dark ? 0.08 : 0.35}"/>`],
  cannage: (k, t, c) => [24, 24, `<path d="M0 0L24 24M24 0L0 24" stroke="${k}" stroke-width="1.5" opacity=".8"/>`
    + `<path d="M1.6 0L24 22.4M22.4 0L0 22.4" stroke="#fff" stroke-width=".9" opacity=".1"/>`
    + `<g fill="${c.puff}"><ellipse cx="12" cy="10.5" rx="7.5" ry="6"/><ellipse cx="0" cy="22.5" rx="7.5" ry="6"/><ellipse cx="24" cy="22.5" rx="7.5" ry="6"/></g>`
    + '<g fill="#57534E"><circle cx="0" cy="0" r="1.1"/><circle cx="24" cy="0" r="1.1"/><circle cx="0" cy="24" r="1.1"/><circle cx="24" cy="24" r="1.1"/><circle cx="12" cy="12" r="1.1"/></g>'],
  saffiano: (k, t) => [3, 3, `<path d="M0 3L3 0M0 0L3 3" stroke="${t.dark ? '#fff' : k}" stroke-width=".35" opacity="${t.dark ? 0.08 : 0.25}"/>`],
  oblique: (k) => [9, 9, `<path d="M-1 10L10 -1M-1 1L1 -1M8 10L10 8" stroke="${k}" stroke-width="1.6" opacity=".28"/><path d="M3.5 10L10 3.5M-1 5.5L5.5 -1" stroke="${k}" stroke-width=".6" opacity=".2"/>`],
  chevron: (k) => [8, 6, `<path d="M0 5L4 1.5L8 5" fill="none" stroke="${k}" stroke-width="1.1" opacity=".42"/><circle cx="4" cy="4.4" r=".6" fill="${k}" opacity=".35"/>`],
  gg: (k) => [12, 12, `<g fill="none" stroke="${k}" stroke-width="1" opacity=".38"><circle cx="6" cy="6" r="4.6"/><circle cx="0" cy="0" r="4.6"/><circle cx="12" cy="0" r="4.6"/><circle cx="0" cy="12" r="4.6"/><circle cx="12" cy="12" r="4.6"/></g>`],
  triomphe: (k) => [16, 12, `<g fill="none" stroke="${k}" stroke-width="1" opacity=".3"><path d="M5 2.5a4 3.5 0 0 1 0 7M11 2.5a4 3.5 0 0 0 0 7"/></g>`],
  weave: (k, t) => [32, 32, `<g fill="none" stroke="${k}" stroke-width="1.2" opacity="${t.dark ? 0.6 : 0.3}"><path d="M0 0H32V32H0ZM16 0V32M0 16H32M0 8H16M16 24H32M24 0V16M8 16V32"/></g>`
    + `<g fill="#fff" opacity="${t.dark ? 0.06 : 0.16}"><rect x="1" y="1" width="14" height="3"/><rect x="17" y="17" width="14" height="3"/><rect x="1" y="9" width="14" height="3"/><rect x="17" y="25" width="14" height="3"/><rect x="17" y="1" width="3" height="14"/><rect x="25" y="1" width="3" height="14"/><rect x="1" y="17" width="3" height="14"/><rect x="9" y="17" width="3" height="14"/></g>`],
  weave45: (k, t) => [...PATS.weave(k, t).slice(0, 3), 'rotate(45) scale(.75)'],
  perf: () => [7, 7, '<circle cx="3.5" cy="3.5" r="1.4" fill="#000" opacity=".28"/>'],
  check: () => [26, 26, '<path d="M0 1H26M1 0V26" stroke="#2E241C" stroke-width="2.2" opacity=".55"/><path d="M0 9H26M9 0V26M0 17H26M17 0V26" stroke="#FBF6EC" stroke-width="1.1" opacity=".75"/><path d="M0 13H26M13 0V26" stroke="#A43A30" stroke-width=".9" opacity=".6"/>'],
  tweed: () => [14, 14, '<g stroke-width="1.3" stroke-linecap="round" opacity=".7"><path d="M2 3l2 1" stroke="#1E1C1B"/><path d="M8 2l2-1" stroke="#C9A3A0"/><path d="M11 8l2 1" stroke="#1E1C1B"/><path d="M4 9l-1 2" stroke="#BFA06A"/><path d="M7 12l2 0" stroke="#7D8AA6"/><path d="M6 6l1 1" stroke="#C9A3A0"/><path d="M12 13l1-1" stroke="#BFA06A"/></g>'],
  curl: (k, t) => [10, 10, `<g fill="none" stroke-width="1.1"><path d="M1 5a2.5 2.5 0 0 1 5 0M6 10a2.5 2.5 0 0 1 5 0M-4 10a2.5 2.5 0 0 1 5 0" stroke="#fff" opacity=".13"/><path d="M1 6.2a2.5 2.5 0 0 0 5 0M6 1.2a2.5 2.5 0 0 0 5 0M-4 1.2a2.5 2.5 0 0 0 5 0" stroke="${t.lo}" opacity=".3"/></g>`, 'rotate(17)'],
  rib: () => [4, 8, '<path d="M2 0V8" stroke="#000" stroke-width="1.2" opacity=".12"/><path d="M3.2 0V8" stroke="#fff" stroke-width=".7" opacity=".25"/>'],
  linen: () => [9, 5, '<path d="M0 1.5H5M3 3.8H9" stroke="#8C7F6A" stroke-width=".6" opacity=".22"/>'],
  scale: () => [10, 8, '<g fill="none" stroke="#5E4519" stroke-width=".9" opacity=".55"><path d="M0 4a5 4 0 0 1 10 0M-5 8a5 4 0 0 1 10 0M5 8a5 4 0 0 1 10 0"/></g>'],
  down: (k, t, c) => [300, 30, `<rect width="300" height="30" fill="${c.def('dg', (id) => linG(id, t.dark
    ? [[0, '#000', 0.55], [0.1, '#000', 0.08], [0.34, '#fff', 0.13], [0.62, '#fff', 0.02], [0.9, '#000', 0.12], [1, '#000', 0.55]]
    : [[0, '#6B5E4C', 0.3], [0.1, '#6B5E4C', 0.04], [0.34, '#fff', 0.32], [0.62, '#fff', 0.04], [0.9, '#6B5E4C', 0.07], [1, '#6B5E4C', 0.3]]))}"/>`],
};

// ---------------------------------------------------------------------------------------------
// Shared drawing pieces.
// ---------------------------------------------------------------------------------------------
// A material shape: base gradient, optional pattern, volume overlay, faint same-hue edge.
function body(c, d, o = {}) {
  let s = pth(d, { fill: o.fill || c.g, fr: o.fr });
  if (o.pat) s += pth(d, { fill: c.pat(o.pat, o.ink), fr: o.fr });
  if (o.vol !== false) s += pth(d, { fill: o.vv ? c.vv : c.v, fr: o.fr });
  if (o.vv && o.vol2) s += pth(d, { fill: c.v, fr: o.fr });
  if (o.edge) s += pth(d, { fill: 'none', stroke: o.edge, sw: 0.8, so: 0.5 });
  return s;
}
// Soft cast shadow of a shape (flap edges, handles on the body).
const softShadow = (c, d, dy = 3, op = 0.35, sd = 2.2) => pth(d, { fill: '#000', op, filter: c.blur('fb' + String(sd).replace('.', ''), sd, 0), tf: `translate(0 ${dy})` });
// Contact shadow under a standing object.
function contact(c, cx, cy, rx, ry = 9) {
  return el('ellipse', { cx, cy, rx, ry, fill: '#2B2219', op: 0.17, filter: c.blur('f1', 7) })
    + el('ellipse', { cx, cy: cy - 1, rx: rx * 0.84, ry: ry * 0.34, fill: '#21190F', op: 0.32, filter: c.blur('f2', 2.4) });
}
// Seam line, faint, same hue.
const seam = (c, d, o = {}) => pth(d, { fill: 'none', stroke: c.t.dark ? '#fff' : c.t.line, so: c.t.dark ? 0.12 : 0.28, sw: o.w || 1, da: o.da });
const stitch = (c, d, op) => pth(d, { fill: 'none', stroke: c.t.dark ? '#fff' : c.t.line, so: op || (c.t.dark ? 0.16 : 0.3), sw: 0.8, da: '2.2 2' });
// Light streak.
const shine = (d, w = 2, op = 0.25) => pth(d, { fill: 'none', stroke: '#fff', sw: w, so: op });
// Round tube (rolled handle, cord, nylon strap) in a tone or trim.
function tube(d, w, t) {
  return pth(d, { fill: 'none', stroke: t.lo, sw: w })
    + pth(d, { fill: 'none', stroke: t.fill, sw: w * 0.66 })
    + pth(d, { fill: 'none', stroke: t.hi, sw: w * 0.2, so: 0.75, tf: `translate(${-w * 0.14} ${-w * 0.14})` });
}
// Flat leather strap.
function strap(d, w, t) {
  return pth(d, { fill: 'none', stroke: t.lo, sw: w }) + pth(d, { fill: 'none', stroke: t.fill, sw: w - 2.2 })
    + pth(d, { fill: 'none', stroke: t.hi, sw: 0.9, so: 0.45, tf: 'translate(-1 -1)' });
}
// Metal chain with leather threaded through.
function chain(c, d, w = 6.5) {
  return pth(d, { fill: 'none', stroke: '#7A5E2E', sw: w, da: '7.5 2.6', lc: 'butt' })
    + pth(d, { fill: 'none', stroke: '#DCC48C', sw: w * 0.58, da: '7.5 2.6', lc: 'butt' })
    + pth(d, { fill: 'none', stroke: '#1E1C1A', sw: w * 0.3, da: '3.6 6.5', dof: -2, lc: 'butt' })
    + pth(d, { fill: 'none', stroke: '#fff', sw: 1, so: 0.5, da: '3 7.1', dof: -1, tf: 'translate(-1 -1)' });
}
// Metal plate / hardware piece.
const metalShape = (c, d, k = 'au', o = {}) => pth(d, { fill: c.metal(k), ...o })
  + pth(d, { fill: 'none', stroke: METAL_EDGE[k] || METAL_EDGE.au, sw: 0.8, so: 0.7 });
const metalRing = (c, cx, cy, r, w, k = 'au') => el('circle', { cx, cy, r, fill: 'none', stroke: METAL_EDGE[k], sw: w })
  + el('circle', { cx, cy, r, fill: 'none', stroke: c.metal(k), sw: w * 0.6 });
const disc = (c, cx, cy, r, k = 'au') => el('circle', { cx, cy, r, fill: c.metal(k) })
  + el('circle', { cx, cy, r, fill: 'none', stroke: METAL_EDGE[k], sw: 0.8, so: 0.7 });

const trimOf = (c) => TRIM[c.t.trim] || c.t;

// ---------------------------------------------------------------------------------------------
// BAGS (front view, slight depth to the right; ground y = 296)
// ---------------------------------------------------------------------------------------------
function bagBack(c, d, dx = 9, dy = -6) { return pth(d, { fill: c.gb, tf: `translate(${dx} ${dy})` }); }

function flap(c) {
  const s = c.s, t = c.t, tr = trimOf(c);
  const x0 = 56, x1 = 244, y0 = 150, y1 = 296, fy = 240;
  const pat = s.quilt ? 'quilt' : s.pat;
  const bodyD = rr(x0, y0, x1 - x0, y1 - y0, [7, 7, 13, 13]);
  const flapD = rr(x0, y0, x1 - x0, fy - y0, [7, 7, 15, 15]);
  const strapD = P`M${x0 + 16} ${y0 + 2}C${x0 + 8} 34 ${x1 - 8} 34 ${x1 - 16} ${y0 + 2}`;
  let o = contact(c, 154, 296, 106);
  o += s.chain ? chain(c, strapD) : strap(strapD, 9, s.pat ? tr : t);
  o += bagBack(c, bodyD) + body(c, bodyD, { pat });
  o += softShadow(c, flapD, 4, t.dark ? 0.5 : 0.3);
  if (s.horsebit) {
    o += body(c, flapD, { fill: c.mat(tr, 'gt') });
    const inner = rr(x0 + 7, y0 + 7, x1 - x0 - 14, fy - y0 - 14, [3, 3, 10, 10]);
    o += body(c, inner, { pat, vol: false });
    o += pth(P`M${x0 + 8} ${y0 + 3}H${x1 - 8}`, { stroke: '#fff', so: 0.25, sw: 1.2, fill: 'none' });
  } else {
    o += body(c, flapD, { pat });
  }
  o += shine(P`M${x0 + 12} ${y0 + 3}H${x1 - 12}`, 1.4, t.dark ? 0.16 : 0.35);
  if (s.horsebit) {
    o += metalShape(c, rr(112, fy - 4, 76, 8, 4)) + metalRing(c, 110, fy, 11, 5) + metalRing(c, 190, fy, 11, 5);
  } else if (s.clasp === 'round') {
    o += disc(c, 150, fy, 14) + el('circle', { cx: 150, cy: fy, r: 8.5, fill: c.metal('dk') }) + disc(c, 150, fy, 4.5);
  } else {
    o += metalShape(c, rr(134, fy - 11, 32, 20, 4)) + metalShape(c, rr(144, fy - 5, 12, 9, 2.5), 'dk');
  }
  return o;
}

function bucket(c) {
  const t = c.t;
  let o = contact(c, 152, 296, 88);
  o += tube('M78 142C82 50 218 50 222 142', 11, t) + tube('M92 144C98 66 202 66 208 144', 9, { ...t, fill: t.lo, hi: t.fill });
  o += el('ellipse', { cx: 150, cy: 140, rx: 94, ry: 15, fill: c.def('in', (id) => linG(id, [[0, t.lo], [1, '#000']])) });
  const d = 'M56 140L72 284Q74 296 88 296H212Q226 296 228 284L244 140A94 15 0 0 1 56 140Z';
  o += body(c, d);
  o += shine('M60 143A90 13 0 0 0 240 143', 1.6, t.dark ? 0.15 : 0.35) + stitch(c, 'M64 152A88 13 0 0 0 236 152');
  const tab = 'M137 128H163V186Q163 197 150 201Q137 197 137 186Z';
  o += softShadow(c, tab, 3, 0.3) + body(c, tab, { fill: c.mat(t, 'g') });
  o += pth('M142 222V211A8 8 0 0 1 158 211V222', { fill: 'none', stroke: '#8C8F94', sw: 4 })
    + metalShape(c, rr(135, 218, 30, 26, 6), 'ag') + el('circle', { cx: 150, cy: 229, r: 2.2, fill: '#6E7277' });
  return o;
}

function crossbody(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 152, 296, 96);
  if (s.weave) {
    o += strap('M78 176C76 46 224 46 222 176', 7, t);
    const bd = rr(50, 166, 200, 130, 26);
    o += bagBack(c, bd, 8, -5) + body(c, bd, { pat: 'weave' });
    const fl = 'M50 192Q50 166 76 166H224Q250 166 250 192V226Q250 240 236 240H64Q50 240 50 226Z';
    o += softShadow(c, fl, 4, 0.45) + body(c, fl, { pat: 'weave' }) + shine('M66 169H234', 1.4, 0.15);
    o += metalShape(c, rr(142, 234, 16, 6, 3));
    return o;
  }
  const strapT = { fill: '#D8CCB4', hi: '#ECE3D2', lo: '#B3A68C' };
  o += strap('M74 150C66 46 234 46 226 150', 17, strapT) + pth('M74 150C66 46 234 46 226 150', { fill: 'none', stroke: t.fill, sw: 2.2, so: 0.7 });
  const bd = 'M62 140H238V206C238 262 202 296 150 296S62 262 62 206Z';
  o += bagBack(c, bd, 8, -5) + body(c, bd);
  o += body(c, rr(64, 134, 22, 30, 5)) + body(c, rr(214, 134, 22, 30, 5));
  o += stitch(c, 'M70 146V206C70 256 104 288 150 288S230 256 230 206V146');
  if (s.perf) o += pth(rr(108, 172, 84, 84, 10), { fill: c.pat('perf') });
  o += shine('M70 143H230', 1.4, t.dark ? 0.15 : 0.3);
  return o;
}

function tote(c) {
  const s = c.s, t = c.t, tr = trimOf(c);
  let o = '';
  if (s.tall) { // structured book tote
    o += contact(c, 152, 296, 100);
    o += strap('M104 120C104 44 196 44 196 120', 15, { fill: t.lo, hi: t.fill, lo: '#000' });
    const bd = rr(54, 114, 192, 182, [4, 4, 8, 8]);
    o += bagBack(c, bd, 7, -4) + body(c, bd, { pat: s.pat });
    o += pth('M54 126H246', { stroke: '#000', so: 0.25, sw: 1.2, fill: 'none' }) + stitch(c, 'M58 122H242', 0.35);
    o += strap('M94 126C94 34 206 34 206 126', 16, t) + pth('M94 126C94 34 206 34 206 126', { fill: 'none', stroke: c.pat(s.pat), sw: 13 });
    o += pth(rr(54, 114, 192, 182, [4, 4, 8, 8]), { fill: c.vv });
    return o;
  }
  if (s.open) { // open shopper with leather trims
    o += contact(c, 152, 296, 92);
    o += strap('M104 146C104 54 196 54 196 146', 7, { ...tr, fill: tr.lo });
    o += pth('M50 156C90 144 210 144 250 156L244 170H56Z', { fill: c.def('in', (id) => linG(id, [[0, '#3A3532'], [1, '#141312']])) });
    const bd = 'M42 156C90 168 210 168 258 156L226 286Q223 296 212 296H88Q77 296 74 286Z';
    o += body(c, bd, { pat: s.pat });
    o += pth('M42 156C90 168 210 168 258 156', { fill: 'none', stroke: tr.fill, sw: 5 }) + pth('M75 290L42 156M225 290L258 156', { fill: 'none', stroke: tr.fill, sw: 4 });
    o += strap('M92 162C92 50 208 50 208 162', 8, tr);
    o += metalShape(c, 'M88 160a4 4 0 1 0 .1 0Z', 'ag') + metalShape(c, 'M212 160a4 4 0 1 0 .1 0Z', 'ag');
    return o;
  }
  // soft shopper with trims (canvas or leather)
  o += contact(c, 152, 296, 92);
  o += tube('M106 140C108 48 192 48 194 140', 8, { fill: tr.lo, hi: tr.fill, lo: tr.lo });
  o += pth('M44 140C90 130 210 130 256 140Z', { fill: '#2B2019' });
  const bd = 'M42 140C54 188 66 244 74 284Q76 296 90 296H210Q224 296 226 284C234 244 246 188 258 140Z';
  o += body(c, bd, { pat: s.pat });
  o += body(c, 'M42 140H258L256.4 149H43.6Z', { fill: c.mat(tr, 'gt') });
  o += pth('M43 141L58 176M257 141L242 176', { fill: 'none', stroke: tr.fill, sw: 2.6 });
  o += tube('M92 146C92 26 208 26 208 146', 9, tr);
  o += disc(c, 92, 152, 3.2) + disc(c, 208, 152, 3.2);
  return o;
}

function boston(c) {
  const s = c.s, tr = trimOf(c);
  let o = contact(c, 152, 296, 106);
  if (s.strap) o += tube('M56 196C48 26 252 26 244 196', 6, tr);
  o += tube('M112 150C114 96 186 96 188 150', 10, { ...tr, fill: tr.lo });
  const bd = 'M46 286V200C46 162 90 142 150 142S254 162 254 200V286Q254 296 244 296H56Q46 296 46 286Z';
  o += bagBack(c, bd, 8, -4) + body(c, bd, { pat: s.pat });
  o += pth('M66 176C84 156 114 150 150 150S216 156 234 176', { fill: 'none', stroke: '#2A1D13', sw: 4, so: 0.8 })
    + pth('M66 176C84 156 114 150 150 150S216 156 234 176', { fill: 'none', stroke: '#C7A66A', sw: 1.6, da: '1.2 1.4' });
  o += body(c, 'M46 266H254V286Q254 296 244 296H56Q46 296 46 286Z', { fill: c.mat(tr, 'gt') });
  o += body(c, rr(94, 146, 30, 22, 7), { fill: c.mat(tr, 'gt') }) + body(c, rr(176, 146, 30, 22, 7), { fill: c.mat(tr, 'gt') });
  o += tube('M104 158C104 82 196 82 196 158', 11, tr);
  o += pth('M222 172V184', { stroke: '#8E6C37', sw: 2, fill: 'none' }) + pth('M214 194V188A7 7 0 0 1 228 188V194', { fill: 'none', stroke: '#8E6C37', sw: 3 })
    + metalShape(c, rr(210, 191, 22, 20, 5));
  return o;
}

function duffle(c) {
  const s = c.s, tr = trimOf(c);
  let o = contact(c, 150, 296, 124);
  o += tube('M40 236C30 6 270 6 260 236', 6, tr);
  o += tube('M112 184C114 126 186 126 188 184', 10, { ...tr, fill: tr.lo });
  const bd = 'M30 296C14 246 22 196 74 182C116 170 184 170 226 182C278 196 286 246 270 296Z';
  o += body(c, bd, { pat: s.pat });
  o += body(c, 'M30 296C22 270 20 246 26 226L56 238L60 296Z', { fill: c.mat(tr, 'gt') }) + body(c, 'M270 296C278 270 280 246 274 226L244 238L240 296Z', { fill: c.mat(tr, 'gt') });
  o += pth('M66 196C110 182 190 182 234 196', { fill: 'none', stroke: '#2A1D13', sw: 4, so: 0.8 }) + pth('M66 196C110 182 190 182 234 196', { fill: 'none', stroke: '#C7A66A', sw: 1.6, da: '1.2 1.4' });
  o += body(c, rr(92, 178, 30, 22, 7), { fill: c.mat(tr, 'gt') }) + body(c, rr(178, 178, 30, 22, 7), { fill: c.mat(tr, 'gt') });
  o += tube('M104 190C104 108 196 108 196 190', 11, tr);
  o += body(c, rr(78, 204, 22, 32, 4), { fill: c.mat(tr, 'gt') }) + metalRing(c, 89, 202, 4, 2.4);
  return o;
}

function tophandle(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 152, 296, 104);
  if (s.double) { // structured double-handle tote
    o += tube('M110 156C110 70 190 70 190 156', 9, { ...t, fill: t.lo }) + tube('M118 154C118 84 182 84 182 154', 8, { ...t, fill: t.lo });
    const bd = 'M76 150H224L252 286Q254 296 242 296H58Q46 296 48 286Z';
    o += bagBack(c, bd, 7, -4) + body(c, bd, { pat: 'saffiano' });
    o += pth('M84 152L60 294M216 152L240 294', { fill: 'none', stroke: '#000', so: 0.35, sw: 1.2 }) + seam(c, 'M85 153L62 294M215 153L238 294');
    o += pth('M88 166H212', { fill: 'none', stroke: '#000', so: 0.3, sw: 2 });
    o += tube('M98 158C98 58 202 58 202 158', 10, t) + tube('M108 160C108 74 192 74 192 160', 9, t);
    o += metalShape(c, rr(140, 182, 20, 10, 2), 'au');
    return o;
  }
  if (s.buckle) { // trapezoid with a central buckle strap
    o += strap('M108 148C108 42 192 42 192 148', 16, { ...t, fill: t.lo });
    const bd = 'M70 146H230L254 286Q256 296 244 296H56Q44 296 46 286Z';
    o += bagBack(c, bd, 7, -4) + body(c, bd);
    const fl = 'M70 146H230L240 222Q241 230 232 232H68Q59 230 60 222Z';
    o += softShadow(c, fl, 4, 0.4) + body(c, fl);
    o += softShadow(c, rr(138, 146, 24, 116, [0, 0, 6, 6]), 2, 0.35) + body(c, rr(138, 146, 24, 116, [0, 0, 6, 6]), { vol: false });
    o += pth(rr(124, 214, 52, 36, 9), { fill: 'none', stroke: '#8C6A31', sw: 7 }) + pth(rr(124, 214, 52, 36, 9), { fill: 'none', stroke: c.metal(), sw: 4.6 })
      + metalShape(c, rr(147, 210, 6, 44, 3));
    return o;
  }
  // structured lady bag with cannage and charms
  o += tube('M108 152C108 72 192 72 192 152', 10, { ...t, fill: t.lo });
  const bd = 'M68 150H232L246 286Q247 296 236 296H64Q53 296 54 286Z';
  o += bagBack(c, bd, 7, -4) + body(c, bd, { pat: s.cannage ? 'cannage' : null });
  o += pth('M68 151H232', { fill: 'none', stroke: '#fff', so: 0.14, sw: 1.4 });
  o += tube('M98 156C98 62 202 62 202 156', 11, t);
  o += metalRing(c, 98, 156, 6, 3.4) + metalRing(c, 202, 156, 6, 3.4);
  if (s.charm) {
    o += pth('M206 160L212 172L206 186L213 200L207 214', { fill: 'none', stroke: '#A9884C', sw: 1.4 });
    o += disc(c, 214, 176, 8) + disc(c, 204, 192, 7.5) + disc(c, 215, 207, 7) + disc(c, 205, 222, 6.5);
  }
  return o;
}

function saddle(c) {
  const t = c.t;
  let o = contact(c, 152, 294, 102);
  o += strap('M66 166C52 88 194 54 248 112', 12, t);
  const bd = 'M60 166C30 190 28 252 62 280C98 306 178 304 222 284C258 268 270 228 260 188C254 164 248 138 250 108C218 140 140 172 60 166Z';
  o += bagBack(c, bd, 7, -4) + body(c, bd);
  const fl = 'M60 166C40 184 38 222 54 244C76 270 140 272 190 258C228 248 250 222 252 190C252 166 248 138 250 108C218 140 140 172 60 166Z';
  o += softShadow(c, fl, 4, 0.3) + body(c, fl) + stitch(c, 'M52 192C50 218 60 238 80 250C108 262 150 262 186 250C218 240 238 220 242 192');
  o += shine('M74 176C120 178 190 156 238 126', 1.6, 0.3);
  o += metalRing(c, 247, 126, 6, 3) + metalShape(c, rr(237, 134, 20, 28, [4, 4, 10, 10]));
  return o;
}

function baguette(c) {
  const s = c.s, t = c.t, tr = trimOf(c);
  let o = contact(c, 152, 294, 112);
  if (s.pat) { // half-moon canvas shoulder bag
    o += strap('M66 182C62 40 238 40 234 182', 8, tr);
    const bd = 'M40 178H260C262 248 214 294 150 294S38 248 40 178Z';
    o += bagBack(c, bd, 7, -4) + body(c, bd, { pat: s.pat });
    o += body(c, 'M40 178H260L259.6 192H40.4Z', { fill: c.mat(tr, 'gt') });
    o += metalShape(c, rr(140, 194, 20, 10, 3));
    return o;
  }
  o += strap('M62 194C62 52 238 52 238 194', 14, t);
  const bd = rr(32, 186, 236, 108, [10, 10, 14, 14]);
  o += bagBack(c, bd, 7, -4) + body(c, bd);
  const fl = rr(32, 186, 236, 90, [10, 10, 16, 16]);
  o += softShadow(c, fl, 4, 0.3) + body(c, fl) + stitch(c, 'M40 196V262Q40 268 46 268H254Q260 268 260 262V196');
  if (s.buckle) o += metalShape(c, rr(124, 254, 52, 30, 7)) + body(c, rr(133, 261, 34, 16, 4), { vol: false }) + metalShape(c, rr(146, 261, 8, 16, 2), 'dk');
  return o;
}

function hobo(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 152, 296, 96);
  const bd = 'M50 158C94 172 206 172 250 158C268 222 246 292 150 298C54 292 32 222 50 158Z';
  if (s.piston) {
    o += strap('M64 166C58 54 242 54 236 166', 11, t);
    o += bagBack(c, bd, 7, -4) + body(c, bd) + stitch(c, 'M58 170C98 182 202 182 242 170');
    o += metalShape(c, rr(200, 212, 34, 9, 4.5)) + disc(c, 202, 216, 9) + el('circle', { cx: 202, cy: 216, r: 4.5, fill: c.metal('dk') });
    return o;
  }
  const gus = 'M50 160C58 108 100 70 132 62H168C200 70 242 108 250 160L236 162C228 116 196 86 166 78H134C104 86 72 116 64 162Z';
  o += body(c, gus) + bagBack(c, bd, 6, -4) + body(c, bd);
  const fl = 'M56 164C96 176 204 176 244 164C238 196 214 218 150 222C86 218 62 196 56 164Z';
  o += softShadow(c, fl, 3, 0.4) + body(c, fl) + metalShape(c, rr(136, 208, 28, 6, 3));
  return o;
}

function crescent(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 152, 294, 104);
  const sd = 'M48 184C44 40 256 40 252 184';
  o += tube(sd, 10, t);
  if (true) { // mini pouch on the strap
    o += metalRing(c, 66, 120, 5, 2.4);
    const pd = rr(44, 126, 44, 30, 9);
    o += body(c, pd) + pth('M50 134H82', { fill: 'none', stroke: '#000', so: 0.4, sw: 1.4 }) + shine('M52 131H80', 1, 0.2);
  }
  const bd = 'M36 180C40 172 50 172 60 176C100 192 200 192 240 176C250 172 260 172 264 180C266 250 214 294 150 294S34 250 36 180Z';
  o += body(c, bd);
  o += pth('M58 188C102 204 198 204 242 188', { fill: 'none', stroke: '#000', sw: 2.4, so: 0.6 }) + shine('M58 186C102 202 198 202 242 186', 1, 0.18);
  o += shine('M66 220C84 262 120 280 150 284', 5, 0.08) + shine('M80 214C100 252 126 268 150 272', 1.6, 0.18) + shine('M196 210C214 232 226 240 236 236', 1.4, 0.12);
  if (s.plaque) o += metalShape(c, rr(136, 222, 28, 16, 3), 'ag') + pth(rr(140, 226, 20, 8, 1.5), { fill: '#1A1A1A', op: 0.85 });
  return o;
}

function oval(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 152, 296, 100);
  o += tube('M94 166C94 66 206 66 206 166', 11, t);
  const bd = 'M38 226A112 70 0 1 0 262 226A112 70 0 1 0 38 226Z';
  o += body(c, bd, { pat: s.quilt ? 'quilt' : null, edge: t.lo });
  o += pth('M66 184C110 164 190 164 234 184', { fill: 'none', stroke: t.lo, sw: 3 }) + pth('M66 184C110 164 190 164 234 184', { fill: 'none', stroke: '#A8A196', sw: 1.2, da: '1 1.3' });
  o += metalShape(c, rr(222, 176, 8, 22, 3), 'ag');
  return o;
}

function knot(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 150, 296, 100);
  const hd = 'M64 158C46 58 196 28 234 126';
  o += strap(hd, 24, t) + pth(hd, { fill: 'none', stroke: c.pat('weave45'), sw: 21 }) + pth(hd, { fill: 'none', stroke: c.v, sw: 21 });
  const bd = 'M54 152C100 170 196 166 246 138C268 196 256 296 150 298C50 298 26 214 54 152Z';
  o += body(c, bd, { pat: s.weave ? 'weave45' : null });
  o += shine('M64 160C110 174 196 170 240 146', 1.4, 0.14);
  const kn = 'M216 132C212 112 232 102 248 108C266 114 268 138 254 148C240 158 220 152 216 132Z';
  o += softShadow(c, kn, 4, 0.45) + body(c, kn, { pat: 'weave45' });
  o += pth('M222 118C232 128 244 134 262 128M220 140C234 142 248 142 260 140', { fill: 'none', stroke: '#000', so: 0.55, sw: 2 });
  return o;
}

function puzzle(c) {
  const t = c.t;
  let o = contact(c, 152, 296, 106);
  o += tube('M60 170C52 28 248 28 240 170', 5, { ...t, fill: t.lo });
  o += strap('M114 156C114 92 186 92 186 156', 13, t);
  const TL = [54, 152], TR = [246, 152], BR = [254, 296], BL = [46, 296], T = [150, 152], M1 = [116, 224], M2 = [184, 224];
  const poly = (...p) => 'M' + p.map(([x, y]) => `${x} ${y}`).join('L') + 'Z';
  const shade = (op, col) => (d) => pth(d, { fill: c.g }) + pth(d, { fill: col, op });
  o += pth(rpoly([[...TL, 4], [...TR, 4], [...BR, 6], [...BL, 6]]), { fill: c.gb, tf: 'translate(8 -5)' });
  o += shade(0.14, '#fff')(poly(TL, T, M1)) + shade(0, '#000')(poly(T, TR, M2)) + shade(0.16, '#000')(poly(T, M2, M1))
    + shade(0.22, '#000')(poly(TL, M1, BL)) + shade(0.08, '#fff')(poly(TR, BR, M2)) + shade(0.06, '#000')(poly(M1, M2, BR, BL));
  o += pth(poly(TL, T, M1) + poly(T, TR, M2) + poly(M1, M2, BR, BL), { fill: 'none', stroke: '#000', so: 0.12, sw: 1 });
  o += pth(rpoly([[...TL, 4], [...TR, 4], [...BR, 6], [...BL, 6]]), { fill: c.v });
  return o;
}

function soft(c) {
  const t = c.t;
  let o = contact(c, 150, 296, 104);
  o += tube('M112 150C112 62 188 62 188 150', 11, { ...t, fill: t.lo });
  const bd = 'M40 146C34 210 44 262 66 288Q74 296 88 296H212Q226 296 234 288C256 262 266 210 260 146C210 158 90 158 40 146Z';
  o += body(c, bd);
  o += shine('M80 172C84 220 90 258 104 286', 6, 0.05) + seam(c, 'M84 164C90 216 96 256 110 290') + seam(c, 'M216 164C210 216 204 256 190 290');
  o += strap('M42 170L70 176', 9, t) + metalShape(c, rr(60, 168, 10, 14, 2)) + strap('M258 170L230 176', 9, t) + metalShape(c, rr(230, 168, 10, 14, 2));
  o += tube('M100 154C100 40 200 40 200 154', 12, t);
  return o;
}

// ---------------------------------------------------------------------------------------------
// CLOTHING (ghost-mannequin front view)
// ---------------------------------------------------------------------------------------------
// Garment: torso half-outline, sleeve polygon (right side), drawn with volume.
function garment(c, half, sleeve, o = {}) {
  const torso = rpoly(mir(half), 3);
  const sl = rpoly(sleeve, 3), sl2 = rpoly(flipX(sleeve), 3);
  let s = contact(c, 150, o.gy || 298, o.sw || 80, 7);
  s += el('ellipse', { cx: 150, cy: half[0][1] + 1, rx: half[0][0] + 2, ry: 7, fill: o.inside || '#2E2924' });
  s += body(c, sl2, { pat: o.pat }) + body(c, sl, { pat: o.pat });
  s += softShadow(c, torso, 0, 0.25, 3);
  s += body(c, torso, { pat: o.pat });
  return { s, torso, sl, sl2 };
}
const X = (dx) => 150 + dx;
// Side edge from (x0, y0) to (x1, y1) bulging by `amp` (sign sgn) between down-channel seams.
function scallop(x0, y0, x1, y1, sgn, per = 30, amp = 3.6) {
  const dir = y1 > y0 ? 1 : -1, xa = (y) => x0 + (x1 - x0) * (y - y0) / (y1 - y0);
  let d = '', ya = y0;
  for (let n = 0; ya !== y1 && n < 40; n++) {
    let yb = dir > 0 ? (Math.floor(ya / per) + 1) * per : (Math.ceil(ya / per) - 1) * per;
    if (dir > 0 ? yb > y1 : yb < y1) yb = y1;
    const ym = (ya + yb) / 2, k = Math.abs(yb - ya) / per;
    d += P`Q${xa(ym) + sgn * amp * 2 * k} ${ym} ${xa(yb)} ${yb}`;
    ya = yb;
  }
  return d;
}
// Band across a polygon edge pair: x on segment p-q at height y.
const edgeX = (p, q, y) => p[0] + (q[0] - p[0]) * (y - p[1]) / (q[1] - p[1]);

function coat(c) {
  const s = c.s, t = c.t, k = s.teddy ? 1.1 : 1;
  const half = [[22, 66], [74 * k, 80, 8], [70 * k, 140], [86 * k, 296, 4], [0, 298]];
  const sleeve = [[X(74 * k), 78], [X(90 * k), 92], [X(104 * k), 264], [X(76 * k), 270], [X(64 * k), 142]];
  const g = garment(c, half, sleeve, { pat: s.teddy ? 'curl' : null, sw: 96 });
  let o = g.s;
  const off = s.db ? -14 : 0; // double-breasted overlap moves the front edge left
  // inner V and lapels
  o += pth(P`M128 66L${150 + off} ${s.db ? 170 : 160}L172 66Z`, { fill: '#2E2924' });
  const lapR = s.trench
    ? [[172, 66], [196, 76], [194, 96], [208, 104], [150 + off + 4, 176]]
    : [[172, 66], [194, 74], [190, 94], [212, 102], [150 + off + 4, s.db ? 176 : 166]];
  const lapL = [[128, 66], [106, 74], [110, 94], [92, 104], [150 + off - 2, s.db ? 172 : 162]];
  o += softShadow(c, rpoly(lapR, 2), 3, 0.25) + body(c, rpoly(lapR, 2), { pat: s.teddy ? 'curl' : null })
    + softShadow(c, rpoly(lapL, 2), 3, 0.25) + body(c, rpoly(lapL, 2), { pat: s.teddy ? 'curl' : null });
  o += seam(c, P`M${150 + off} ${s.db ? 176 : 166}V296`, { w: 1.4 });
  const btn = (x, y, r = 5) => el('circle', { cx: x, cy: y, r, fill: c.def('bt', (id) => radG(id, [[0, '#7A5A3E'], [0.7, '#4A3222'], [1, '#2E1E14']], 0.4, 0.35, 0.6)) });
  if (s.db) { for (const y of [190, 226, 262]) o += btn(150 + off - 18, y) + btn(150 + off + 30, y); }
  else { for (const y of [184, 222, 260]) o += btn(150, y, 5.5); }
  if (s.trench) {
    o += body(c, 'M98 76L124 70L126 140L100 152Z') + seam(c, 'M100 152L126 140');
    o += body(c, rr(76, 76, 30, 9, 3)) + body(c, rr(194, 76, 30, 9, 3));
    o += strap('M72 244L100 238', 10, t) + strap('M228 244L200 238', 10, t);
  }
  if (s.belt) {
    const by = s.trench ? 182 : 176;
    o += softShadow(c, P`M${78 * k + 0} ${by}H${300 - 78 * k}V${by + 14}H${78 * k}Z`, 2, 0.3) + body(c, P`M${150 - 76 * k} ${by}H${150 + 76 * k}V${by + 14}H${150 - 76 * k}Z`);
    if (s.trench) o += pth(rr(140, by - 3, 24, 20, 3), { fill: 'none', stroke: '#3B2C1E', sw: 3.2 }) + strap(P`M152 ${by + 16}L146 ${by + 64}`, 12, t);
    else o += body(c, rr(138, by - 4, 24, 22, 7)) + strap(P`M142 ${by + 16}L128 ${by + 76}`, 13, t) + strap(P`M158 ${by + 16}L168 ${by + 70}`, 13, t);
  }
  if (!s.trench) o += seam(c, 'M92 238L94 268M208 238L206 268') + seam(c, 'M90 238H118M210 238H182');
  return `<g transform="translate(150 0) scale(${s.teddy ? 0.9 : 0.84} 1) translate(-150 0)">${o}</g>`;
}

function puffer(c) {
  const s = c.s, t = c.t;
  let o = contact(c, 150, 270, 96, 7);
  const dn = c.pat('down');
  if (s.hood) {
    const hd = 'M96 110C82 58 112 30 150 30S218 58 204 110Z';
    o += body(c, hd) + pth(hd, { fill: dn }) + el('ellipse', { cx: 150, cy: 92, rx: 34, ry: 30, fill: '#0A0908' });
  }
  const sleeve = (m) => { const x = (dx) => 150 + m * dx; return P`M${x(66)} 92L${x(88)} 104` + scallop(x(88), 104, x(104), 250, m)
    + P`Q${x(106)} 262 ${x(96)} 264L${x(82)} 266Q${x(76)} 266 ${x(76)} 258` + scallop(x(76), 258, x(68), 140, -m) + 'Z'; };
  const sl = sleeve(1), sl2 = sleeve(-1);
  o += body(c, sl2) + pth(sl2, { fill: dn }) + body(c, sl) + pth(sl, { fill: dn });
  const torso = 'M128 78L172 78Q204 82 216 92Q222 98 222 112L222 120' + scallop(222, 120, 224, 260, 1)
    + 'Q224 266 216 266H84Q76 266 76 260' + scallop(76, 260, 78, 120, -1) + 'L78 112Q78 98 84 92Q96 82 128 78Z';
  o += softShadow(c, torso, 0, 0.25, 3) + body(c, torso) + pth(torso, { fill: dn });
  o += body(c, rr(118, 72, 64, 22, 8)) + pth(rr(118, 72, 64, 22, 8), { fill: dn });
  o += pth('M150 86V266', { fill: 'none', stroke: t.dark ? '#000' : t.line, sw: 3, so: 0.5 }) + metalShape(c, rr(146, 94, 8, 16, 2), 'ag');
  return o;
}

// Ribbed hem and cuffs for knitwear: hem band from y0 to the hem, cuff bands at the sleeve ends.
function ribBands(c, half, sl, y0) {
  const n = half.length, hem = half[n - 1][1], side = half[n - 2];
  const hb = P`M${150 - side[0]} ${y0}H${150 + side[0]}V${hem - 3}Q${150 + side[0]} ${hem} ${150 + side[0] - 3} ${hem}H${150 - side[0] + 3}Q${150 - side[0]} ${hem} ${150 - side[0]} ${hem - 3}Z`;
  const cy0 = sl[2][1] - 18;
  const cuff = (m) => rpoly([[edgeX(sl[1], sl[2], cy0), cy0], sl[2], sl[3], [edgeX(sl[3], sl[4], cy0 + 2), cy0 + 2]].map(([x, y]) => [m < 0 ? 300 - x : x, y]), 2);
  let o = '';
  for (const d of [hb, cuff(1), cuff(-1)]) o += pth(d, { fill: '#000', op: 0.05 }) + pth(d, { fill: c.pat('rib') }) + pth(d.split('Z')[0], { fill: 'none', stroke: '#000', so: 0.1, sw: 1 });
  return o;
}

function knit(c) {
  const s = c.s, k = s.relaxed ? 1.12 : 1;
  const half = [[24, 76], [68 * k, s.relaxed ? 96 : 88, 8], [68 * k, 150], [64 * k, 262, 4], [0, 262]];
  const sleeve = s.relaxed
    ? [[X(74), 94], [X(96), 112], [X(108), 270], [X(80), 274], [X(72), 156]]
    : [[X(66), 86], [X(84), 98], [X(94), 262], [X(70), 266], [X(64), 150]];
  const g = garment(c, half, sleeve, { sw: 90, gy: 270, inside: c.t.lo });
  let o = g.s + ribBands(c, half, sleeve, 246);
  o += pth('M126 76Q150 100 174 76', { fill: 'none', stroke: c.t.lo, sw: 8, so: 0.45 }) + pth('M126 76Q150 100 174 76', { fill: 'none', stroke: '#000', sw: 1, so: 0.12, tf: 'translate(0 4)' });
  return o;
}

function cardigan(c) {
  const s = c.s, t = c.t;
  const half = [[22, 74], [66, 86, 8], [66, 148], [64, 262, 4], [0, 262]];
  const sleeve = [[X(66), 84], [X(84), 96], [X(96), 262], [X(72), 266], [X(64), 148]];
  const g = garment(c, half, sleeve, { sw: 90, gy: 270 });
  let o = g.s + ribBands(c, half, sleeve, 246);
  o += pth('M128 74L150 160L172 74Z', { fill: '#2E2924' });
  o += pth('M128 74L146 160V262', { fill: 'none', stroke: t.lo, sw: 7, so: 0.55 }) + pth('M172 74L154 160V262', { fill: 'none', stroke: t.lo, sw: 7, so: 0.55 });
  o += seam(c, 'M150 160V262');
  for (const y of [170, 192, 214, 236]) o += el('circle', { cx: 150, cy: y, r: 3.6, fill: c.def('bt', (id) => radG(id, [[0, '#F4EEE4'], [1, '#B9AE9C']], 0.4, 0.35, 0.6)) });
  if (s.fourbar) {
    for (let i = 0; i < 4; i++) { const y = 128 + i * 9; o += pth(P`M${X(66) + (y - 148) * -0.01} ${y + 4}L${X(86 + (y - 96) * 0.07)} ${y}`, { fill: 'none', stroke: '#F3EFE8', sw: 4.2 }); }
  }
  return o;
}

function jacket(c) {
  const s = c.s, t = c.t;
  let o = '';
  if (s.tweed) {
    const half = [[20, 72], [64, 84, 8], [66, 144], [66, 254, 4], [0, 256]];
    const sleeve = [[X(64), 82], [X(80), 94], [X(88), 248], [X(66), 252], [X(62), 146]];
    const g = garment(c, half, sleeve, { pat: 'tweed', sw: 88, gy: 262 });
    o += g.s;
    const tr = '#23201E';
    o += pth('M130 72Q150 84 170 72', { fill: 'none', stroke: tr, sw: 5 }) + pth('M150 80V256', { fill: 'none', stroke: tr, sw: 4 });
    o += pth(P`M84 254H216`, { fill: 'none', stroke: tr, sw: 4 });
    for (const [x, y, w, h] of [[98, 118, 34, 26], [168, 118, 34, 26], [92, 182, 42, 40], [166, 182, 42, 40]]) {
      o += seam(c, rr(x, y, w, h, [0, 0, 4, 4])) + pth(P`M${x} ${y}H${x + w}`, { fill: 'none', stroke: tr, sw: 4 }) + disc(c, x + w / 2, y + 6, 3.4);
    }
    for (const y of [104, 150, 196, 236]) o += disc(c, 156, y, 4.4);
    o += pth('M216 242L238 240M84 242L62 240', { fill: 'none', stroke: tr, sw: 4 });
    return o;
  }
  if (s.bar) {
    const half = [[20, 72], [62, 84, 8], [60, 146], [44, 196, 10], [80, 254, 6], [0, 250]];
    const sleeve = [[X(62), 82], [X(78), 94], [X(86), 250], [X(64), 254], [X(58), 148]];
    const g = garment(c, half, sleeve, { sw: 86, gy: 262 });
    o += g.s;
    o += pth('M132 72L150 150L168 72Z', { fill: '#141210' });
    o += body(c, rpoly([[168, 72, 2], [186, 80], [180, 102], [152, 150]])) + body(c, rpoly([[132, 72, 2], [114, 80], [120, 102], [148, 150]]));
    o += seam(c, 'M150 150V250') + seam(c, 'M120 110C112 150 112 176 116 198M180 110C188 150 188 176 184 198') + seam(c, 'M108 198C130 204 170 204 192 198', { w: 1.4 });
    for (const y of [160, 172, 184, 196]) o += el('circle', { cx: 150, cy: y, r: 2.8, fill: '#000', op: 0.85 }) + el('circle', { cx: 149.4, cy: y - 0.6, r: 1, fill: '#fff', op: 0.25 });
    o += shine('M112 220C130 236 170 236 188 220', 6, 0.05);
    return o;
  }
  // tuxedo
  const half = [[20, 72], [74, 82, 3], [68, 144], [68, 268, 4], [0, 270]];
  const sleeve = [[X(74), 80], [X(88), 92], [X(94), 262], [X(72), 266], [X(66), 146]];
  const g = garment(c, half, sleeve, { sw: 92, gy: 276 });
  o += g.s;
  o += pth('M130 72L150 196L170 72Z', { fill: '#141210' });
  const satin = c.def('sat', (id) => linG(id, [[0, '#5A544D'], [0.35, '#1A1816'], [0.6, '#3A3530'], [1, '#0E0D0C']], 0, 0, 1, 1));
  o += softShadow(c, rpoly([[170, 72], [200, 80], [222, 92], [198, 112], [152, 198]]), 3, 0.4)
    + pth(rpoly([[170, 72], [200, 80], [222, 92], [198, 112], [152, 198]]), { fill: satin })
    + pth(rpoly([[130, 72], [100, 80], [78, 92], [102, 112], [148, 198]]), { fill: satin });
  o += el('circle', { cx: 150, cy: 210, r: 5, fill: satin }) + seam(c, 'M150 216V270');
  o += pth('M96 232H130M170 232H204M176 136L200 132', { fill: 'none', stroke: '#000', sw: 2.4, so: 0.7 }) + pth('M96 233.5H130M170 233.5H204', { fill: 'none', stroke: '#fff', sw: 0.8, so: 0.12 });
  return o;
}

function blouson(c) {
  const t = c.t;
  const half = [[24, 74], [72, 90, 10], [78, 140], [78, 238], [70, 256, 4], [0, 256]];
  const sleeve = [[X(72), 88], [X(92), 104], [X(106), 236], [X(98), 258], [X(78), 258], [X(72), 146]];
  const g = garment(c, half, sleeve, { sw: 96, gy: 264 });
  let o = g.s;
  o += pth(rr(80, 238, 140, 18, 4), { fill: '#000', op: 0.12 }) + pth(rr(80, 238, 140, 18, 4), { fill: c.pat('rib') });
  o += body(c, rr(122, 62, 56, 22, 6)) + pth(rr(122, 62, 56, 22, 6), { fill: c.pat('rib') });
  o += pth('M150 82V256', { fill: 'none', stroke: '#000', sw: 3 }) + metalShape(c, rr(146, 86, 8, 16, 2), 'ag');
  o += pth('M100 132L130 128', { fill: 'none', stroke: '#000', sw: 2.4 }) + metalShape(c, rr(104, 138, 18, 10, 2), 'ag');
  o += shine('M200 120C210 160 214 200 214 230', 5, 0.07) + shine('M90 110C84 150 84 190 86 226', 3, 0.06) + shine('M238 120C244 160 248 200 250 230', 3, 0.1);
  return o;
}

function shirt(c) {
  const t = c.t;
  let o = contact(c, 150, 282, 78, 6);
  const sleeve = [[X(62), 78], [X(76), 90], [X(88), 252], [X(64), 256], [X(60), 144]];
  const sl = rpoly(sleeve, 3), sl2 = rpoly(flipX(sleeve), 3);
  o += el('ellipse', { cx: 150, cy: 68, rx: 20, ry: 6, fill: t.lo });
  o += body(c, sl2, { pat: 'linen' }) + body(c, sl, { pat: 'linen' });
  const torso = 'M132 66L88 80L90 146L88 250Q96 274 150 280Q204 274 212 250L210 146L212 80L168 66Z';
  o += softShadow(c, torso, 0, 0.2, 3) + body(c, torso, { pat: 'linen' });
  o += body(c, 'M150 70L170 64L184 74L162 100Z') + body(c, 'M150 70L130 64L116 74L138 100Z');
  o += seam(c, 'M145 96V278M155 96V278');
  for (const y of [104, 134, 164, 194, 224, 254]) o += el('circle', { cx: 150, cy: y, r: 2.6, fill: '#FFFDF8' }) + el('circle', { cx: 150, cy: y, r: 2.6, fill: 'none', stroke: t.line, sw: 0.6, so: 0.6 });
  o += seam(c, rr(164, 116, 28, 32, [0, 0, 4, 4])) + seam(c, 'M70 236L92 232M230 236L208 232');
  return o;
}

function trousers(c) {
  let o = '';
  const bd = 'M88 58H212L224 140L258 296H176L150 146L124 296H42L76 140Z';
  o += softShadow(c, bd, 0, 0.2, 3) + body(c, bd);
  o += pth('M150 146L176 296H164ZM150 146L124 296H136Z', { fill: '#000', op: 0.12 });
  o += body(c, 'M88 58H212L213 76H87Z', { vol: false }) + pth('M88 76H212', { fill: 'none', stroke: '#000', so: 0.15, sw: 1.2 });
  for (const x of [104, 128, 172, 196]) o += pth(rr(x - 3, 56, 6, 22, 1.5), { fill: '#000', op: 0.08 });
  o += seam(c, 'M150 78V132Q150 142 140 144') + seam(c, 'M120 78L122 120M180 78L178 120') + seam(c, 'M92 80L104 114M208 80L196 114');
  o += shine('M114 120L90 294', 3, 0.16) + shine('M186 120L210 294', 3, 0.16) + pth('M116 120L92 294M184 120L208 294', { fill: 'none', stroke: '#000', so: 0.09, sw: 1.4 });
  return contact(c, 150, 298, 84, 7) + `<g transform="translate(150 0) scale(.8 1) translate(-150 0)">${o}</g>`;
}

// ---------------------------------------------------------------------------------------------
// SHOES (side view, toe left; pairs where a single profile would read too flat)
// ---------------------------------------------------------------------------------------------
function pair(c, one, sw = 110) {
  const shoe = one();
  return contact(c, 150, 294, sw * 1.12) + `<g transform="translate(150 296) scale(1.14) translate(-150 -296)"><g transform="translate(24 -30)">${shoe.s}${pth(shoe.sil, { fill: '#000', op: 0.2 })}</g>${shoe.s}</g>`;
}
const SOLE = { fill: '#3A2C22', hi: '#5E4838', lo: '#22180F' };

function flat(c) {
  const t = c.t, s = c.s;
  return pair(c, () => {
    const sil = 'M40 288C30 280 34 262 54 256C84 248 116 246 136 248C154 254 190 256 222 248C232 246 240 248 244 256C248 270 248 282 246 290H44Z';
    let o = pth('M38 290H246V294Q246 296 242 296H46Q38 296 38 290Z', { fill: '#C8A27A' });
    o += pth('M136 248C162 238 206 236 236 246C214 258 172 262 150 258Z', { fill: c.def('ln', (id) => linG(id, [[0, '#E9DED3'], [1, '#C9B8A8']])) });
    o += body(c, sil, { vv: true, vol: false });
    o += shine('M50 262C74 252 104 248 128 250', 3.4, 0.45) + shine('M150 262C180 264 210 258 236 250', 1.4, 0.3);
    if (s.bow) {
      o += body(c, 'M110 248C98 230 80 234 84 246C88 256 100 254 110 248Z', { vol: false }) + body(c, 'M110 248C118 230 138 234 136 246C134 256 120 254 110 248Z', { vol: false })
        + el('ellipse', { cx: 110, cy: 247, rx: 5, ry: 4.4, fill: t.lo }) + strap('M108 250L102 262M112 250L120 262', 5, t);
    }
    return { s: o, sil };
  });
}

function loafer(c) {
  const s = c.s, t = c.t;
  const lift = s.chunky ? 14 : 0;
  return pair(c, () => {
    const b = 290 - lift; // bottom of the upper
    const sil = P`M38 ${b}C26 ${b - 10} 32 ${b - 28} 56 ${b - 32}C82 ${b - 38} 106 ${b - 46} 128 ${b - 56}C136 ${b - 60} 144 ${b - 61} 150 ${b - 58}C170 ${b - 48} 198 ${b - 44} 222 ${b - 46}C232 ${b - 48} 240 ${b - 52} 244 ${b - 54}C248 ${b - 38} 248 ${b - 18} 246 ${b}Z`;
    let o = '';
    if (s.chunky) {
      const so = P`M34 ${b}H248V290Q248 296 242 296H44Q34 296 34 288Z`;
      o += pth(so, { fill: c.def('sl', (id) => linG(id, [[0, '#2A2724'], [1, '#0C0B0A']])) }) + pth('M48 296V290M66 296V290M84 296V290M102 296V290M120 296V290M196 296V290M214 296V290M232 296V290', { fill: 'none', stroke: '#000', sw: 3 });
    } else if (s.soft) {
      o += pth(P`M36 ${b}H248V293Q248 296 244 296H44Q36 296 36 290Z`, { fill: '#F2EEE6' }) + pth('M50 296V293M64 296V293M78 296V293M92 296V293M200 296V293M216 296V293M232 296V293', { fill: 'none', stroke: '#CFC8BC', sw: 2 });
    } else {
      o += pth(P`M36 ${b - 4}H248V296H44Q36 296 36 290Z`, { fill: '#3B2A1F' }) + pth(P`M204 ${b - 4}V296`, { fill: 'none', stroke: '#000', so: 0.4, sw: 1 });
    }
    o += pth(P`M146 ${b - 58}C176 ${b - 66} 222 ${b - 64} 244 ${b - 54}C210 ${b - 44} 172 ${b - 46} 146 ${b - 58}Z`, { fill: s.soft ? '#E8DFD0' : '#5A4334' });
    o += body(c, sil, { vv: true, vol: false });
    o += stitch(c, P`M52 ${b - 30}C80 ${b - 40} 110 ${b - 48} 128 ${b - 56}`, s.soft ? 0.5 : undefined);
    o += seam(c, P`M124 ${b - 54}C128 ${b - 40} 134 ${b - 30} 144 ${b - 24}`) + seam(c, P`M222 ${b - 46}C226 ${b - 34} 228 ${b - 18} 228 ${b}`);
    o += shine(P`M54 ${b - 30}C82 ${b - 40} 108 ${b - 48} 124 ${b - 54}`, 2.6, t.dark ? 0.3 : 0.25);
    if (s.horsebit) o += metalShape(c, P`M98 ${b - 41}L138 ${b - 55}L140 ${b - 50}L100 ${b - 36}Z`) + metalRing(c, 143, b - 48, 7.5, 3.2);
    if (s.soft) {
      o += pth(P`M148 ${b - 57}C170 ${b - 48} 198 ${b - 44} 242 ${b - 52}`, { fill: 'none', stroke: t.lo, sw: 2 }) + pth(P`M150 ${b - 56}L142 ${b - 42}M150 ${b - 56}L156 ${b - 42}`, { fill: 'none', stroke: t.lo, sw: 2 })
        + disc(c, 142, b - 43, 3.4, 'ag') + disc(c, 157, b - 43, 3.4, 'ag');
    }
    return { s: o, sil };
  });
}

function sneaker(c) {
  const s = c.s;
  let o = contact(c, 146, 294, 120);
  const white = (d) => pth(d, { fill: '#F4F1EA' }) + pth(d, { fill: c.vv }) + pth(d, { fill: c.v });
  o += white('M152 104L148 76Q170 66 192 76L186 100Z');
  const sil = 'M26 266C20 248 32 234 56 230C86 226 106 216 120 204L160 96C184 86 214 86 238 96C244 146 248 206 254 266Z';
  o += body(c, sil, { pat: s.pat, vv: true, vol2: true });
  o += white('M238 96C244 146 248 206 254 266H226C226 206 224 150 220 98Z');
  o += white('M26 266C20 248 32 234 56 230C66 242 72 254 76 266Z');
  o += pth('M164 100C186 92 212 92 232 100', { fill: 'none', stroke: '#F4F1EA', sw: 6 });
  let lace = '';
  for (let i = 0; i < 7; i++) { const x = 124 + 34 * i / 6, y = 202 - 98 * i / 6; lace += P`M${x - 7} ${y - 2.5}L${x + 13} ${y + 4.5}`; }
  o += pth(lace, { fill: 'none', stroke: '#000', sw: 4.6, so: 0.15, tf: 'translate(0 1.6)' }) + pth(lace, { fill: 'none', stroke: '#F7F4EE', sw: 4.4 });
  o += pth('M22 260H258V284Q258 296 246 296H36Q22 296 22 282Z', { fill: c.def('sl', (id) => linG(id, [[0, '#FBFAF7'], [1, '#D7D2C8']])) }) + pth('M22 272H258', { fill: 'none', stroke: '#C9C3B7', sw: 1 });
  return o;
}

function tabi(c) {
  let o = contact(c, 146, 294, 112);
  o += pth('M194 244H230L226 296H200Z', { fill: c.def('hl', (id) => linG(id, [[0, '#3A3631'], [0.5, '#1A1816'], [1, '#2A2622']], 0, 0, 1, 0)) });
  o += pth('M144 132C170 124 208 124 228 132C206 140 170 140 144 132Z', { fill: '#3A3430' });
  const sil = 'M36 290C22 288 18 264 32 256C42 250 56 252 64 258C74 250 92 244 112 240C128 236 136 226 140 214L144 132H228L232 238C232 242 230 244 226 244H194C180 262 162 284 146 290Z';
  o += body(c, sil, { vv: true, vol2: true });
  o += pth('M64 258C60 270 58 282 60 291', { fill: 'none', stroke: '#000', sw: 3.4, so: 0.9 }) + pth('M66.5 260C63 272 62 282 63 290', { fill: 'none', stroke: '#fff', sw: 0.9, so: 0.22 });
  o += pth('M32 290H146C172 286 186 264 196 244L200 248C190 272 174 296 146 296H40Q32 296 32 290Z', { fill: '#0F0E0D' });
  o += seam(c, 'M222 142L226 236', { da: '1.6 1.6' }) + shine('M150 146L144 212', 4, 0.12) + shine('M26 268C30 258 40 254 52 256', 2.2, 0.32) + shine('M74 254C88 248 104 246 116 242', 2.4, 0.22);
  return o;
}

function slingback(c) {
  const t = c.t, n = TONES.noir;
  return pair(c, () => {
    const sil = 'M40 292C28 286 30 268 50 262C80 254 110 250 132 248C138 262 142 278 146 292Z';
    let o = pth('M206 232H226L222 296H210Z', { fill: c.mat(n, 'gn') });
    o += pth('M40 292H136C168 286 196 258 210 234L214 238C202 266 176 296 140 296H48Q40 296 40 292Z', { fill: '#191715' });
    o += pth('M132 250C160 264 196 248 214 232L216 238C198 256 160 272 140 270Z', { fill: '#E6D9C4' });
    o += body(c, sil, { vv: true, vol: false });
    const cap = 'M40 292C28 286 30 268 50 262C62 259 74 256 86 254C80 266 80 280 86 292Z';
    o += body(c, cap, { fill: c.mat(n, 'gn'), vol: false }) + shine('M44 270C54 264 66 260 78 258', 2, 0.3);
    o += strap('M134 258C166 244 204 226 230 226C236 228 234 240 222 244', 5, t);
    o += shine('M96 258C110 254 122 252 130 252', 2, 0.3);
    return { s: o, sil: sil + cap };
  }, 108);
}

function sandal(c) {
  const t = c.t;
  let o = contact(c, 150, 290, 100, 8);
  const one = (dx, flip) => {
    const f = (x) => (flip ? 300 - x : x) + dx;
    const sole = P`M${f(150)} 60C${f(184)} 60 ${f(194)} 96 ${f(192)} 140C${f(190)} 180 ${f(178)} 206 ${f(178)} 236C${f(178)} 270 ${f(166)} 290 ${f(146)} 290C${f(124)} 290 ${f(114)} 270 ${f(116)} 236C${f(118)} 196 ${f(106)} 170 ${f(106)} 124C${f(106)} 86 ${f(120)} 60 ${f(150)} 60Z`;
    let s = pth(sole, { fill: '#6E4A2E', tf: 'translate(0 5)' });
    s += pth(sole, { fill: c.def('fb', (id) => linG(id, [[0, '#E8D5B6'], [1, '#CDB592']])) });
    s += pth(sole, { fill: c.v });
    const band = P`M${f(100)} 120C${f(100)} 104 ${f(196)} 104 ${f(198)} 120L${f(200)} 168C${f(198)} 182 ${f(102)} 182 ${f(102)} 168Z`;
    s += softShadow(c, band, 6, 0.35, 3) + body(c, band, { vv: true, vol2: true });
    s += pth(rr(Math.min(f(140), f(158)), 128, 18, 32, 8), { fill: c.def('fb2', (id) => linG(id, [[0, '#D8C3A1'], [1, '#BFA680']])) });
    return s;
  };
  o += one(-46, false) + one(46, true);
  return o;
}

// ---------------------------------------------------------------------------------------------
// JEWELLERY
// ---------------------------------------------------------------------------------------------
// Quatrefoil outline: four lobes (radius r) at distance d from the centre.
function quatrefoil(cx, cy, d, r) {
  const tt = (d + Math.sqrt(Math.max(2 * r * r - d * d, 0))) / 2, lg = tt <= d ? 1 : 0;
  const p = [[-tt, -tt], [tt, -tt], [tt, tt], [-tt, tt]];
  let s = P`M${cx + p[0][0]} ${cy + p[0][1]}`;
  for (let i = 1; i <= 4; i++) { const q = p[i % 4]; s += P`A${r} ${r} 0 ${lg} 1 ${cx + q[0]} ${cy + q[1]}`; }
  return s + 'Z';
}
function clover(c, cx, cy, sz, inner = 'nc') {
  const d = sz * 0.52, r = sz * 0.5;
  let o = pth(quatrefoil(cx, cy, d, r), { fill: c.metal('au') });
  o += pth(quatrefoil(cx, cy, d * 0.86, r * 0.86), { fill: 'none', stroke: '#8C6A31', sw: sz * 0.075, da: `0.1 ${r1(sz * 0.13)}`, so: 0.9 });
  o += pth(quatrefoil(cx, cy, d * 0.86, r * 0.86), { fill: 'none', stroke: '#F6E7BE', sw: sz * 0.04, da: `0.1 ${r1(sz * 0.13)}`, tf: P`translate(${-sz * 0.012} ${-sz * 0.012})` });
  o += pth(quatrefoil(cx, cy, d * 0.7, r * 0.7), { fill: c.metal(inner) });
  o += pth(quatrefoil(cx, cy, d * 0.7, r * 0.7), { fill: 'none', stroke: METAL_EDGE.au, sw: 0.8, so: 0.6 });
  return o;
}

function pendant(c) {
  let o = '';
  const ch = 'M84 40C92 118 120 156 150 166M216 40C208 118 180 156 150 166';
  o += pth(ch, { fill: 'none', stroke: '#9C7A3E', sw: 1.6, tf: 'translate(0 3)', so: 0.25 });
  o += pth(ch, { fill: 'none', stroke: '#B8964F', sw: 1.4 }) + pth(ch, { fill: 'none', stroke: '#E2C98C', sw: 3.2, da: '0.1 9' });
  let g = metalRing(c, 150, 170, 6, 2.6) + clover(c, 150, 230, 120, c.s.tone === 'or' ? 'au' : 'nc');
  o += `<g filter="${c.drop}">${g}</g>`;
  return o;
}

function cloverchain(c) {
  let o = '';
  const cx = 150, cy = 182, rx = 96, ry = 92;
  o += el('ellipse', { cx, cy, rx, ry, fill: 'none', stroke: '#B8964F', sw: 1.5 }) + el('ellipse', { cx, cy, rx, ry, fill: 'none', stroke: '#E2C98C', sw: 3, da: '0.1 8' });
  let g = '';
  for (let i = 0; i < 5; i++) { const a = (-90 + 72 * i + 36) * Math.PI / 180; g += clover(c, cx + rx * Math.cos(a), cy + ry * Math.sin(a), 46, 'au'); }
  g += metalRing(c, cx, cy - ry, 5, 2.4);
  o += `<g filter="${c.drop}">${g}</g>`;
  return o;
}

// A band seen in 3/4: face ellipse (cx, cy, rx, ry, band thickness th) swept by vector (vx, vy).
// deco(s) draws on the outer wall; it is covered automatically where the face hides it.
function band3d(c, o) {
  const { cx, cy, rx, ry, th, vx, vy, k = 'au' } = o;
  const th0 = Math.atan2(-ry * vx, rx * vy);
  const Pt = (a, s = 0) => [cx + rx * Math.cos(a) + s * vx, cy + ry * Math.sin(a) + s * vy];
  const mid = Pt(th0 + Math.PI / 2);
  const away = (mid[0] - cx) * vx + (mid[1] - cy) * vy < 0;
  const sw = away ? 1 : 0;
  const A = Pt(th0), B = Pt(th0 + Math.PI), Av = Pt(th0, 1), Bv = Pt(th0 + Math.PI, 1);
  const hull = P`M${A[0]} ${A[1]}A${rx} ${ry} 0 0 ${sw} ${B[0]} ${B[1]}L${Bv[0]} ${Bv[1]}A${rx} ${ry} 0 0 ${sw} ${Av[0]} ${Av[1]}Z`;
  const ell = (x, y, a, b) => P`M${x - a} ${y}A${a} ${b} 0 1 0 ${x + a} ${y}A${a} ${b} 0 1 0 ${x - a} ${y}Z`;
  const iRx = rx - th, iRy = ry - th * (ry / rx);
  const wallG = c.def('wl' + k, (id) => linG(id, k === 'ag'
    ? [[0, '#EEF0F1'], [0.45, '#B4B7BB'], [1, '#7D8187']] : k === 'ro'
      ? [[0, '#F2D2C0'], [0.45, '#C98E76'], [1, '#93584A']] : [[0, '#F2E1B2'], [0.45, '#C9A45F'], [1, '#8A6630']], 0, 0, o.gx ?? 0.3, 1));
  // Visible wall = the side facing v; theta runs t0 -> t1 (clockwise) across it.
  const t0 = away ? th0 + Math.PI : th0, t1 = t0 + Math.PI;
  const arc = (f, tr = 0) => { const p = Pt(t0 + tr, f), q = Pt(t1 - tr, f); return P`M${p[0]} ${p[1]}A${rx} ${ry} 0 0 1 ${q[0]} ${q[1]}`; };
  const band = (f0, f1, tr = 0) => { const p = Pt(t1 - tr, f1), q = Pt(t0 + tr, f1); return arc(f0, tr) + P`L${p[0]} ${p[1]}A${rx} ${ry} 0 0 0 ${q[0]} ${q[1]}Z`; };
  let s = pth(hull, { fill: wallG });
  if (o.deco) s += o.deco({ ell, Pt, hull, cx, cy, rx, ry, vx, vy, t0, t1, arc, band });
  s += pth(hull, { fill: 'none', stroke: METAL_EDGE[k], sw: 0.8, so: 0.5 });
  s += pth(ell(cx, cy, iRx, iRy), { fill: c.def('iw' + k, (id) => linG(id, k === 'ag' ? [[0, '#8A8E93'], [1, '#D9DBDD']] : k === 'ro' ? [[0, '#9A6250'], [1, '#E6BCA6']] : [[0, '#8C6A33'], [1, '#E3C98E']])) });
  s += pth(ell(cx + vx, cy + vy, iRx, iRy), { fill: c.bg, cp: c.clip('ci' + k + (c.n = (c.n || 0) + 1), ell(cx, cy, iRx, iRy)) });
  s += pth(ell(cx, cy, rx, ry) + ell(cx, cy, iRx, iRy), { fill: c.metal(k), fr: 'evenodd' });
  s += pth(ell(cx, cy, rx, ry), { fill: 'none', stroke: METAL_EDGE[k], sw: 0.8, so: 0.5 });
  s += pth(P`M${cx - rx * 0.72} ${cy - ry * 0.69}A${rx} ${ry} 0 0 1 ${cx + rx * 0.2} ${cy - ry * 0.98}`, { fill: 'none', stroke: '#fff', sw: th * 0.25, so: 0.55, lc: 'round' });
  return s;
}
// Rings stand upright, turned a little: the band's outer surface shows on the right.
const RING = { cx: 140, cy: 194, rx: 66, ry: 98, th: 11, vx: 30, vy: -12, k: 'au', gx: 1 };
const beads = (g, f, tr, w = 6.2, gap = 8.4) => pth(g.arc(f, tr), { fill: 'none', stroke: '#8C6A31', sw: w, da: `0.1 ${gap}` })
  + pth(g.arc(f, tr), { fill: 'none', stroke: '#F4E4B6', sw: w * 0.48, da: `0.1 ${gap}`, tf: 'translate(-.8 -1)' });

function ring(c) {
  const s = c.s;
  const R = { ...RING };
  if (s.beads) {
    R.vx = 26;
    R.deco = (g) => beads(g, 0.16, 0.12) + beads(g, 0.84, 0.12) + pth(g.band(0.32, 0.68), { fill: '#fff', op: 0.14 });
  } else if (s.tbar) {
    R.vx = 34;
    R.deco = (g) => pth(g.band(0.4, 0.6, 0.15), { fill: '#FFF6DC', op: 0.45 }) + pth(g.arc(0.6, 0.15), { fill: 'none', stroke: '#8C6A31', sw: 1, so: 0.35 });
  }
  return contact(c, 158, 294, 74, 7) + band3d(c, R);
}

function band(c) {
  const s = c.s;
  const R = { ...RING, vx: 42, vy: -14 };
  if (s.grooves) {
    R.deco = (g) => {
      let d = pth(g.band(0, 0.25), { fill: c.metal('au') }) + pth(g.arc(0.125), { fill: 'none', stroke: '#6B4F20', sw: 7, so: 0.35, da: '.6 1.6' });
      d += pth(g.band(0.25, 0.5), { fill: c.metal('ag') }) + pth(g.arc(0.375, 0.1), { fill: 'none', stroke: '#fff', sw: 3.6, da: '0.1 4.6' }) + pth(g.arc(0.375, 0.1), { fill: 'none', stroke: '#8E9196', sw: 3.6, so: 0.4, da: '0.1 4.6', dof: 2.3 });
      d += pth(g.band(0.5, 0.75), { fill: c.metal('ro') }) + pth(g.arc(0.625), { fill: 'none', stroke: '#8C5442', sw: 7.5, so: 0.3, da: '1 1.2' });
      d += pth(g.band(0.75, 1), { fill: '#5B3A25' }) + pth(g.arc(0.875), { fill: 'none', stroke: '#B98A5E', sw: 7, so: 0.6, da: '2 2' });
      return d;
    };
  } else if (s.spiral) {
    R.deco = (g) => pth(g.band(0, 0.2), { fill: '#FFF3D0', op: 0.5 }) + pth(g.band(0.8, 1), { fill: '#FFF3D0', op: 0.5 })
      + pth(g.band(0.26, 0.74), { fill: '#6B4F20', op: 0.18 }) + pth(g.arc(0.5, 0.2), { fill: 'none', stroke: '#6B4F20', sw: 2.2, so: 0.3, da: '6 3' })
      + pth(g.arc(0.2), { fill: 'none', stroke: '#6B4F20', sw: 1.4, so: 0.55 }) + pth(g.arc(0.8), { fill: 'none', stroke: '#6B4F20', sw: 1.4, so: 0.55 });
  }
  return contact(c, 162, 294, 78, 7) + band3d(c, R);
}

function bangle(c) {
  const s = c.s;
  let o = contact(c, 150, 298, 104, 8);
  const R = { cx: 146, cy: 214, rx: 96, ry: 74, th: 9, vx: 10, vy: -26, k: 'au' };
  if (s.screws) {
    R.deco = (g) => {
      let d = '';
      for (let i = 1; i < 7; i++) {
        const p = g.Pt(g.t0 + (g.t1 - g.t0) * i / 7, 0.5);
        d += disc(c, p[0], p[1], 4.4) + pth(P`M${p[0] - 2.8} ${p[1] + 1.4}L${p[0] + 2.8} ${p[1] - 1.4}`, { fill: 'none', stroke: '#6B4F20', sw: 1.3 });
      }
      return d;
    };
  }
  return o + band3d(c, R);
}

// Tube following an elliptical helix (bracelets wrapped around the wrist).
function helix(c, o) {
  const { cx, cy, rx, ry, drift, a0, a1, w } = o;
  const pt = (a) => [cx + rx * Math.cos(a * Math.PI / 180), cy + ry * Math.sin(a * Math.PI / 180) + drift * (a - a0) / 360];
  const segs = { back: [], front: [] };
  let a = a0;
  while (a < a1) {
    const nb = Math.min(a1, (Math.floor(a / 180) + 1) * 180);
    const p0 = pt(a), p1 = pt(nb);
    const front = (((Math.floor(a / 180) % 2) + 2) % 2) === 0;
    segs[front ? 'front' : 'back'].push(P`M${p0[0]} ${p0[1]}A${rx} ${ry} 0 0 1 ${p1[0]} ${p1[1]}`);
    a = nb;
  }
  const draw = (d, dark) => d && (pth(d, { fill: 'none', stroke: dark ? '#6E5224' : '#8C6A31', sw: w })
    + pth(d, { fill: 'none', stroke: dark ? c.metal('dk') : c.metal('au'), sw: w * 0.72 })
    + (o.pat ? pth(d, { fill: 'none', stroke: c.pat(o.pat), sw: w * 0.72 }) : '')
    + pth(d, { fill: 'none', stroke: '#FFF4D6', sw: w * 0.18, so: dark ? 0.25 : 0.75, tf: P`translate(0 ${-w * 0.2})` }));
  return { back: draw(segs.back.join(''), true), front: draw(segs.front.join(''), false), pt };
}

function nail(c) {
  let o = contact(c, 150, 292, 104, 8);
  const H = helix(c, { cx: 150, cy: 204, rx: 98, ry: 60, drift: 18, a0: 120, a1: 500, w: 13 });
  o += H.back + H.front;
  const h = H.pt(120), tp = H.pt(500);
  o += el('ellipse', { cx: h[0], cy: h[1], rx: 6, ry: 13, fill: c.metal('au'), tf: P`rotate(-30 ${h[0]} ${h[1]})` }) + el('ellipse', { cx: h[0], cy: h[1], rx: 6, ry: 13, fill: 'none', stroke: '#8C6A31', sw: 0.8, tf: P`rotate(-30 ${h[0]} ${h[1]})` });
  o += pth(P`M${tp[0]} ${tp[1] - 6}L${tp[0] - 18} ${tp[1] + 2}L${tp[0]} ${tp[1] + 6}Z`, { fill: c.metal('au') });
  return o;
}

function coil(c) {
  let o = contact(c, 150, 294, 92, 8);
  const H = helix(c, { cx: 150, cy: 130, rx: 84, ry: 26, drift: 46, a0: 160, a1: 1200, w: 24, pat: 'scale' });
  o += H.back + H.front;
  const h = H.pt(160), tp = H.pt(1200);
  o += pth(P`M${h[0]} ${h[1] - 12}C${h[0] - 22} ${h[1] - 12} ${h[0] - 26} ${h[1] + 12} ${h[0]} ${h[1] + 12}Z`, { fill: c.metal('au') });
  o += pth(P`M${tp[0]} ${tp[1] - 12}L${tp[0] - 26} ${tp[1] + 2}L${tp[0]} ${tp[1] + 12}Z`, { fill: c.metal('au') });
  return o;
}

function trinity(c) {
  let o = contact(c, 150, 296, 86, 8);
  const ring3 = (cx, cy, rx, ry, rot, k, da) => {
    const a = { cx, cy, rx, ry, tf: P`rotate(${rot} ${cx} ${cy})`, fill: 'none' };
    return el('ellipse', { ...a, stroke: METAL_EDGE[k], sw: 13, pl: 100, da })
      + el('ellipse', { ...a, stroke: c.metal(k), sw: 9.6, pl: 100, da })
      + el('ellipse', { ...a, stroke: '#fff', sw: 2, so: 0.5, pl: 100, da, tf: P`rotate(${rot} ${cx} ${cy}) translate(-1.5 -2)` });
  };
  o += ring3(124, 188, 58, 74, -24, 'au') + ring3(176, 188, 58, 74, 24, 'ag') + ring3(150, 238, 74, 34, 0, 'ro');
  o += ring3(124, 188, 58, 74, -24, 'au', '0 20 14 66') + ring3(176, 188, 58, 74, 24, 'ag', '0 70 14 16');
  return o;
}

function drop(c) {
  let o = '';
  const one = (cx, cy) => {
    let s = pth(P`M${cx} ${cy - 70}C${cx} ${cy - 92} ${cx + 22} ${cy - 96} ${cx + 26} ${cy - 80}`, { fill: 'none', stroke: '#B8964F', sw: 2.2 });
    s += disc(c, cx, cy - 66, 7);
    const dp = P`M${cx} ${cy - 54}C${cx + 12} ${cy - 34} ${cx + 38} ${cy - 6} ${cx + 38} ${cy + 22}A38 38 0 0 1 ${cx - 38} ${cy + 22}C${cx - 38} ${cy - 6} ${cx - 12} ${cy - 34} ${cx} ${cy - 54}Z`;
    const di = P`M${cx} ${cy - 38}C${cx + 9} ${cy - 22} ${cx + 28} ${cy - 2} ${cx + 28} ${cy + 20}A28 28 0 0 1 ${cx - 28} ${cy + 20}C${cx - 28} ${cy - 2} ${cx - 9} ${cy - 22} ${cx} ${cy - 38}Z`;
    s += pth(dp, { fill: c.metal('au') }) + pth(dp, { fill: 'none', stroke: '#8C6A31', sw: 0.8, so: 0.6 });
    s += pth(dp, { fill: 'none', stroke: '#8C6A31', sw: 5.6, da: '0.1 7', tf: P`translate(${cx} ${cy}) scale(.86) translate(${-cx} ${-cy})` });
    s += pth(dp, { fill: 'none', stroke: '#F6E7BE', sw: 2.6, da: '0.1 7', tf: P`translate(${cx - 0.8} ${cy - 0.8}) scale(.86) translate(${-cx} ${-cy})` });
    s += pth(di, { fill: c.def('dm', (id) => radG(id, [[0, '#FBF0CF'], [0.5, '#D8B670'], [1, '#9C7738']], 0.4, 0.32, 0.75)) });
    return s;
  };
  o += `<g filter="${c.drop}">${one(106, 196)}${one(196, 206)}</g>`;
  return o;
}

function links(c) {
  let o = '';
  const n = 17, cx = 150, cy = 172, rx = 92, ry = 108;
  let a = '';
  for (let i = 0; i < n; i++) {
    const ang = (-90 + (360 / n) * (i + 0.5)) * Math.PI / 180;
    const x = cx + rx * Math.cos(ang), y = cy + ry * Math.sin(ang);
    const tang = Math.atan2(ry * Math.cos(ang), -rx * Math.sin(ang)) * 180 / Math.PI;
    const size = 9 + 12 * (1 - Math.abs(Math.cos((ang + Math.PI / 2) / 2)));
    a += el('ellipse', { cx: x, cy: y, rx: size * 1.25, ry: size * 0.86, tf: P`rotate(${tang} ${x} ${y})` });
  }
  o += `<g filter="${c.drop}"><g fill="none" stroke="#8C6A31" stroke-width="7.6">${a}</g><g fill="none" stroke="${c.metal('au')}" stroke-width="5.2">${a}</g>`
    + `<g fill="none" stroke="#FFF4D6" stroke-width="1.3" stroke-opacity=".6" transform="translate(-1 -1.4)">${a}</g></g>`;
  return o;
}

function pearls(c) {
  let o = '';
  const pearl = (cx, cy, r) => el('circle', { cx, cy, r, fill: c.metal('nc') })
    + el('circle', { cx, cy, r, fill: c.def('pr', (id) => radG(id, [[0.7, '#C7B9AE', 0], [1, '#9F8E80', 0.45]])) })
    + el('ellipse', { cx: cx - r * 0.34, cy: cy - r * 0.38, rx: r * 0.22, ry: r * 0.14, fill: '#fff', op: 0.9, tf: P`rotate(-35 ${cx - r * 0.34} ${cy - r * 0.38})` });
  const one = (cx, cy) => contact(c, cx, cy + 48, 34, 6) + pth(P`M${cx} ${cy - 50}V${cy - 20}`, { fill: 'none', stroke: '#B8964F', sw: 2.4 })
    + pearl(cx, cy + 6, 42) + metalShape(c, P`M${cx - 12} ${cy - 34}Q${cx} ${cy - 42} ${cx + 12} ${cy - 34}L${cx + 9} ${cy - 30}H${cx - 9}Z`) + pearl(cx, cy - 62, 17);
  o += one(100, 226) + one(202, 240);
  return o;
}

// ---------------------------------------------------------------------------------------------
// WATCHES (upright, strap running top to bottom)
// ---------------------------------------------------------------------------------------------
const crystal = (c, d) => pth(d, { fill: c.def('cr', (id) => linG(id, [[0, '#fff', 0.35], [0.45, '#fff', 0], [0.55, '#fff', 0.08], [1, '#fff', 0]], 0, 0, 1, 1)) });
const hands = (c, cx, cy, l1, l2, col = '#2B4C8C') => pth(P`M${cx} ${cy}L${cx - l1 * 0.35} ${cy - l1}M${cx} ${cy}L${cx + l2} ${cy - l2 * 0.2}`, { fill: 'none', stroke: col, sw: 2.2 })
  + el('circle', { cx, cy, r: 2.4, fill: col });

function watchRect(c) {
  const n = TONES.noir;
  let o = contact(c, 150, 298, 46, 6);
  const st = c.mat(n, 'gs');
  o += pth('M122 120L126 36Q127 28 135 28H165Q173 28 174 36L178 120Z', { fill: st }) + pth('M122 120L126 36Q127 28 135 28H165Q173 28 174 36L178 120Z', { fill: c.v });
  o += pth('M122 250L126 286Q127 296 136 296H164Q173 296 174 286L178 250Z', { fill: st }) + pth('M122 250L126 286Q127 296 136 296H164Q173 296 174 286L178 250Z', { fill: c.v });
  o += stitch({ t: n }, 'M130 118L133 38H167L170 118M130 252L133 286H167L170 252', 0.22);
  o += pth(rr(118, 266, 64, 16, 5), { fill: 'none', stroke: '#8C8F94', sw: 4 }) + pth(rr(118, 266, 64, 16, 5), { fill: 'none', stroke: c.metal('ag'), sw: 2.6 });
  o += metalShape(c, rr(108, 110, 18, 150, 9), 'ag') + metalShape(c, rr(174, 110, 18, 150, 9), 'ag');
  o += metalShape(c, rr(120, 124, 60, 122, 4), 'ag');
  o += pth(rr(126, 130, 48, 110, 2), { fill: '#FBF8F2' });
  o += pth(rr(133, 137, 34, 96, 1.5), { fill: 'none', stroke: '#1A1A1A', sw: 0.7, so: 0.6 }) + pth(rr(136, 140, 28, 90, 1), { fill: 'none', stroke: '#1A1A1A', sw: 0.5, so: 0.5 });
  o += pth('M150 141V150M150 220V229M137 185H146M154 185H163M140 145L143 152M160 145L157 152M140 225L143 218M160 225L157 218M137 165L145 168M163 165L155 168M137 205L145 202M163 205L155 202', { fill: 'none', stroke: '#1A1A1A', sw: 1.6 });
  o += hands(c, 150, 185, 24, 18) + crystal(c, rr(126, 130, 48, 110, 2));
  o += metalShape(c, rr(192, 178, 8, 14, 3), 'ag') + el('circle', { cx: 201, cy: 185, r: 3.6, fill: '#3B5BA5' }) + el('circle', { cx: 200, cy: 184, r: 1.2, fill: '#fff', op: 0.6 });
  return o;
}

function bracelet(c, x0, x1, y0, y1, kind) {
  const w0 = x1 - x0, mid = (x0 + x1) / 2;
  const up = P`M${x0} ${y1}L${x0 + 4} ${y0}H${x1 - 4}L${x1} ${y1}Z`;
  let s = pth(up, { fill: c.metal('ag') }) + pth(up, { fill: c.v });
  const step = 14, lines = [];
  for (let y = y0 + 6; y < y1 - 2; y += step) lines.push(P`M${x0 + 3} ${y}H${x1 - 3}`);
  s += pth(lines.join(''), { fill: 'none', stroke: '#6E7277', sw: 1.4, so: 0.6 }) + pth(lines.join(''), { fill: 'none', stroke: '#fff', sw: 1, so: 0.6, tf: 'translate(0 1.4)' });
  if (kind === 'oyster' || kind === 'jubilee') {
    const a = mid - w0 * 0.17, b = mid + w0 * 0.17;
    s += pth(P`M${a} ${y0}V${y1}M${b} ${y0}V${y1}`, { fill: 'none', stroke: '#6E7277', sw: 1.2, so: 0.6 });
    if (kind === 'jubilee') {
      const cl = [];
      for (let y = y0 + 3; y < y1 - 2; y += 7) cl.push(rr(a + 2, y, b - a - 4, 5, 2));
      s += pth(cl.join(''), { fill: c.metal('au') });
    } else s += pth(P`M${a} ${y0}H${b}V${y1}H${a}Z`, { fill: '#fff', op: 0.22 });
  }
  if (kind === 'santos') {
    const sc = [];
    for (let y = y0 + 13; y < y1 - 4; y += step) sc.push(P`M${x0 + 8} ${y}h.1M${x1 - 8} ${y}h.1`);
    s += pth(sc.join(''), { fill: 'none', stroke: '#7D8187', sw: 3.6 });
  }
  return s;
}

function watchSquare(c) {
  let o = contact(c, 150, 298, 46, 6);
  o += bracelet(c, 120, 180, 28, 130, 'santos') + bracelet(c, 120, 180, 230, 296, 'santos');
  o += metalShape(c, rr(96, 130, 108, 108, 18), 'ag') + pth(rr(96, 130, 108, 108, 18), { fill: c.v });
  o += metalShape(c, rr(106, 140, 88, 88, 13), 'ag');
  o += pth(rr(118, 152, 64, 64, 8), { fill: '#F7F5F0' });
  for (const [x, y] of [[113, 147], [187, 147], [187, 221], [113, 221], [150, 144], [191, 184], [150, 224], [109, 184]]) {
    o += disc(c, x, y, 3.6, 'ag') + pth(P`M${x - 2} ${y + 1}L${x + 2} ${y - 1}`, { fill: 'none', stroke: '#6E7277', sw: 0.9 });
  }
  o += pth('M150 156V164M150 204V212M122 184H130M170 184H178M128 162L133 167M172 162L167 167M128 206L133 201M172 206L167 201', { fill: 'none', stroke: '#1A1A1A', sw: 1.6 });
  o += hands(c, 150, 184, 22, 18) + crystal(c, rr(118, 152, 64, 64, 8));
  o += pth('M204 170L214 174V194L204 198Z', { fill: c.metal('ag') }) + el('circle', { cx: 216, cy: 184, r: 4.6, fill: c.metal('ag') }) + el('circle', { cx: 217, cy: 184, r: 2.6, fill: '#3B5BA5' });
  return o;
}

function watchRound(c, diver) {
  const s = c.s;
  let o = contact(c, 150, 298, 46, 6);
  o += bracelet(c, 120, 180, 28, 140, diver ? 'oyster' : 'jubilee') + bracelet(c, 120, 180, 228, 296, diver ? 'oyster' : 'jubilee');
  o += metalShape(c, 'M114 150L120 126H180L186 150ZM114 218L120 242H180L186 218Z', 'ag');
  const cx = 150, cy = 184;
  o += disc(c, cx, cy, 58, 'ag') + el('circle', { cx, cy, r: 58, fill: c.v });
  if (diver) {
    o += metalShape(c, 'M204 166L214 170V198L204 202Z', 'ag') + metalShape(c, rr(212, 177, 9, 14, 2), 'ag');
    o += el('circle', { cx, cy, r: 55, fill: 'none', stroke: '#9EA2A7', sw: 4, da: '0.8 1.6' });
    o += el('circle', { cx, cy, r: 52, fill: '#17191C' }) + el('circle', { cx, cy, r: 46, fill: 'none', stroke: '#E9E6DF', sw: 4, pl: 120, da: '0.6 9.4', so: 0.85 });
    o += pth(P`M${cx - 5} ${cy - 50}H${cx + 5}L${cx} ${cy - 42}Z`, { fill: '#E9E6DF' });
    o += el('circle', { cx, cy, r: 40, fill: '#E9EBEE' }) + el('circle', { cx, cy, r: 38.5, fill: '#121315' });
    let idx = '';
    for (let i = 0; i < 12; i++) {
      const a = (i * 30 - 90) * Math.PI / 180, x = cx + 30 * Math.cos(a), y = cy + 30 * Math.sin(a);
      if (i === 0) idx += pth(P`M${cx - 5} ${cy - 35}H${cx + 5}L${cx} ${cy - 25}Z`, { fill: '#EFEBE0' });
      else if (i % 3 === 0 && i !== 3) idx += pth(P`M${x - (i % 6 ? 6 : 2)} ${y - (i % 6 ? 2 : 6)}h${i % 6 ? 12 : 4}v${i % 6 ? 4 : 12}h${i % 6 ? -12 : -4}Z`, { fill: '#EFEBE0' });
      else if (i !== 3) idx += el('circle', { cx: x, cy: y, r: 3.6, fill: '#EFEBE0' });
    }
    o += idx + hands(c, cx, cy, 24, 30, '#E8E4DA');
  } else {
    o += metalShape(c, rr(206, 177, 9, 14, 2), 'ag');
    o += el('circle', { cx, cy, r: 52, fill: s.fluted ? c.metal('au') : c.metal('ag') });
    if (s.fluted) o += el('circle', { cx, cy, r: 48, fill: 'none', stroke: '#7A5C28', sw: 9, so: 0.45, da: '1.6 2.2' });
    o += el('circle', { cx, cy, r: 43, fill: c.def('dl', (id) => radG(id, [[0, '#FAFAF8'], [0.7, '#E6E4DF'], [1, '#CFCCC5']], 0.45, 0.4, 0.7)) });
    o += el('circle', { cx, cy, r: 35, fill: 'none', stroke: c.metal('au'), sw: 7, pl: 120, da: '1.1 8.9' });
    o += hands(c, cx, cy, 22, 30, '#7D8187');
  }
  o += pth(rr(cx + 22, cy - 6, 14, 12, 2), { fill: '#fff' }) + pth(rr(cx + 20, cy - 8, 18, 16, 4), { fill: '#fff', op: 0.3 });
  o += crystal(c, P`M${cx - 38} ${cy}A38 38 0 1 1 ${cx + 38} ${cy}A38 38 0 1 1 ${cx - 38} ${cy}Z`);
  return o;
}

// ---------------------------------------------------------------------------------------------
// ACCESSORIES
// ---------------------------------------------------------------------------------------------
function scarf(c) {
  const navy = '#2E3B5C', rust = '#B4532F', gold = '#C9A453', teal = '#4F7D74', rosy = '#D9928A', cream = '#F7EFDF';
  const shape = 'M-84 -84H84V84H-84Z';
  const cp = c.clip('sc', shape);
  let g = pth(shape, { fill: cream });
  let pr = pth('M-84 -84H84V84H-84ZM-70 -70V70H70V-70Z', { fill: navy, fr: 'evenodd' });
  pr += pth('M-66 -66H66V66H-66Z', { fill: 'none', stroke: gold, sw: 1.6 }) + pth('M-77 -77H77V77H-77Z', { fill: 'none', stroke: gold, sw: 2, da: '0.1 5' });
  for (const [x, y, col] of [[-54, -54, rust], [54, -54, teal], [-54, 54, teal], [54, 54, rust]]) pr += el('circle', { cx: x, cy: y, r: 9, fill: col }) + el('circle', { cx: x, cy: y, r: 4, fill: gold });
  pr += el('circle', { r: 46, fill: 'none', stroke: rust, sw: 12, pl: 72, da: '0.6 0.4' });
  pr += el('circle', { r: 36, fill: gold, op: 0.85 }) + el('circle', { r: 28, fill: 'none', stroke: navy, sw: 2 });
  let pet = '';
  for (let i = 0; i < 8; i++) pet += el('ellipse', { cx: 0, cy: -16, rx: 6, ry: 13, tf: `rotate(${i * 45})` });
  pr += `<g fill="${rosy}">${pet}</g>` + el('circle', { r: 8, fill: teal }) + el('circle', { r: 3, fill: cream });
  g += `<g clip-path="${cp}">${pr}</g>`;
  g += pth(shape, { fill: c.def('sk', (id) => linG(id, [[0, '#fff', 0.3], [0.4, '#fff', 0], [0.7, '#000', 0.05], [1, '#000', 0.16]], 0, 0, 1, 1)) });
  return `<g filter="${c.drop}"><g transform="translate(150 180) rotate(45)">${g}</g></g>`;
}

function twilly(c) {
  // centre line p(t): a long diagonal S. The ribbon pinches at two twists and shows its
  // paler reverse between them; the ends are cut to points.
  const W = 26, T1 = 0.36, T2 = 0.6;
  const p = (t) => [46 + 208 * t, 98 + 176 * t + 42 * Math.sin(2 * Math.PI * t)];
  const dp = (t) => [208, 176 + 42 * 2 * Math.PI * Math.cos(2 * Math.PI * t)];
  const wf = (t) => (0.1 + 0.9 * Math.min(1, Math.abs(t - T1) / 0.09, Math.abs(t - T2) / 0.09)) * Math.min(1, t / 0.04, (1 - t) / 0.04);
  const edge = (t, side) => {
    const [x, y] = p(t), [dx, dy] = dp(t), l = Math.hypot(dx, dy), w = W * wf(t) / 2;
    return [x - dy / l * w * side, y + dx / l * w * side];
  };
  const cuts = [0, T1, T2, 1];
  const print = c.def('tw', (id) => `<pattern id="${id}" width="14" height="14" patternUnits="userSpaceOnUse" patternTransform="rotate(30)"><rect width="14" height="14" fill="#2E3B5C"/><path d="M0 7H14" stroke="#B4532F" stroke-width="3"/><circle cx="7" cy="3" r="1.6" fill="#E3C27A"/><circle cx="0" cy="11" r="1.3" fill="#F3E9D6"/><circle cx="14" cy="11" r="1.3" fill="#F3E9D6"/></pattern>`);
  let o = '';
  for (let k = 0; k < cuts.length - 1; k++) {
    const a = cuts[k], b = cuts[k + 1], L = [], R = [];
    const n = Math.max(6, Math.round((b - a) * 40));
    for (let i = 0; i <= n; i++) { const t = a + (b - a) * i / n; L.push(edge(t, 1)); R.push(edge(t, -1)); }
    const d = 'M' + [...L, ...R.reverse()].map(([x, y]) => `${r1(x)} ${r1(y)}`).join('L') + 'Z';
    const front = !(a >= T1 && b <= T2);
    o += pth(d, { fill: front ? print : '#E9DFCC' }) + pth(d, { fill: c.v });
  }
  return `<g filter="${c.drop}">${o}</g>`;
}

function longscarf(c) {
  const t = c.t;
  let g = '';
  const panel = (x, y, w, h, shade) => {
    const d = P`M${x} ${y + 14}Q${x} ${y} ${x + 14} ${y}H${x + w - 14}Q${x + w} ${y} ${x + w} ${y + 14}V${y + h}H${x}Z`;
    let s = body(c, d, { pat: 'check', vol: false }) + pth(d, { fill: c.def('fs', (id) => linG(id, [[0, '#fff', 0.18], [0.3, '#fff', 0], [0.7, '#000', 0], [1, '#000', 0.12]], 0, 0, 1, 0)) });
    if (shade) s += pth(d, { fill: '#000', op: shade });
    const fr = [];
    for (let fx = x + 2; fx < x + w - 1; fx += 4) fr.push(P`M${fx} ${y + h}v12`);
    s += pth(fr.join(''), { fill: 'none', stroke: t.lo, sw: 1.6 });
    return s;
  };
  g += panel(138, 46, 86, 222, 0.12) + panel(78, 34, 86, 248, 0) + pth('M84 44Q121 30 158 44', { fill: 'none', stroke: '#fff', sw: 3, so: 0.25 });
  return `<g filter="${c.drop}">${g}</g>`;
}

function card(c) {
  const s = c.s, t = c.t, tr = trimOf(c);
  let g = softShadow(c, rr(78, 118, 144, 40, 4), 1, 0.12) + pth(rr(78, 118, 144, 40, 4), { fill: '#FBFAF6' }) + pth(rr(78, 118, 144, 40, 4), { fill: c.vv });
  const bd = rr(44, 134, 212, 142, 12);
  g += body(c, bd, { pat: s.quilt ? 'quilt' : s.pat });
  if (s.pat) g += pth(bd, { fill: 'none', stroke: tr.fill, sw: 6 });
  const pocket = 'M44 166H128C134 180 166 180 172 166H256V264Q256 276 244 276H56Q44 276 44 264Z';
  g += softShadow(c, pocket, -2, 0.3) + body(c, pocket, { pat: s.quilt ? 'quilt' : s.pat, vol: false });
  if (s.pat) g += pth(pocket, { fill: 'none', stroke: tr.fill, sw: 6 });
  g += stitch(c, rr(52, 142, 196, 126, 8));
  g += pth(bd, { fill: c.v });
  if (s.quilt) g += metalShape(c, rr(140, 220, 20, 12, 3));
  return contact(c, 150, 278, 104, 7) + g;
}

function pen(c) {
  const blk = c.def('pk', (id) => linG(id, [[0, '#55504A'], [0.3, '#1C1A18'], [0.7, '#0D0C0B'], [1, '#2A2724']]));
  const ring = (x, w) => pth(rr(x, -13, w, 26, 0.6), { fill: c.def('pr', (id) => linG(id, [[0, '#F0E0B4'], [0.4, '#C8A35E'], [0.8, '#8E6B30'], [1, '#C9A866']])) });
  let p = pth('M-118 0C-108 -4 -96 -9 -84 -9V9C-96 9 -108 4 -118 0Z', { fill: c.def('nb', (id) => linG(id, [[0, '#F3E3B8'], [0.5, '#CFAA63'], [1, '#8E6B30']])) });
  p += pth('M-116 0H-96', { fill: 'none', stroke: '#6B4F20', sw: 0.9 }) + el('circle', { cx: -94, cy: 0, r: 1.6, fill: '#6B4F20' });
  p += pth(rr(-86, -11, 30, 22, 4), { fill: blk }) + ring(-58, 4) + pth('M-54 -13H56C76 -13 90 -7 92 0C90 7 76 13 56 13H-54Z', { fill: blk }) + ring(50, 3) + ring(56, 2);
  p += shine('M-50 -8H60', 2, 0.25);
  let q = pth('M-40 -15H40C58 -15 66 -8 68 0C66 8 58 15 40 15H-40Z', { fill: blk }) + ring(-40, 10) + ring(-26, 3) + ring(-20, 3);
  q += metalShape(c, 'M-12 -18H56Q62 -18 62 -14L56 -12H-12Z') + el('circle', { cx: 56, cy: -15, r: 3.6, fill: c.metal('au') });
  q += shine('M-8 -10H50', 2, 0.25);
  return `<g filter="${c.drop}"><g transform="translate(140 132) rotate(-28)">${q}</g><g transform="translate(160 214) rotate(-28)">${p}</g></g>`;
}

function sunglasses(c) {
  const t = c.t;
  let o = contact(c, 150, 252, 104, 7);
  o += pth('M40 176L248 218M260 176L52 218', { fill: 'none', stroke: '#0E0D0C', sw: 6 });
  const rim = (x) => rr(x, 140, 112, 90, [34, 30, 42, 40]);
  const lens = (x) => rr(x + 9, 149, 94, 72, [28, 24, 36, 34]);
  const fr = rim(36) + rim(152) + rr(140, 158, 20, 12, 5);
  o += pth(fr, { fill: c.g }) + pth(fr, { fill: c.vv });
  const lg = c.def('le', (id) => linG(id, [[0, '#4A3F36', 0.92], [0.6, '#2A221D', 0.94], [1, '#16110E', 0.96]]));
  o += pth(lens(36) + lens(152), { fill: lg });
  o += pth('M58 160L96 152M176 160L212 152', { fill: 'none', stroke: '#fff', sw: 5, so: 0.12 }) + pth('M60 204L70 214M176 204L186 214', { fill: 'none', stroke: '#fff', sw: 3, so: 0.08 });
  o += shine('M48 150C60 143 80 141 96 142M164 150C176 143 196 141 212 142', 2, 0.22);
  o += metalShape(c, rr(34, 152, 14, 6, 2)) + metalShape(c, rr(252, 152, 14, 6, 2));
  return o;
}

function fallback(c) {
  let o = contact(c, 150, 270, 36, 6);
  o += pth('M150 118L196 178L150 262L104 178Z', { fill: c.metal('au') }) + pth('M150 118L196 178H104Z', { fill: '#fff', op: 0.25 }) + pth('M150 178V262', { fill: 'none', stroke: '#8C6A31', sw: 0.8, so: 0.5 });
  return o;
}

const KINDS = {
  flap, bucket, crossbody, tote, boston, duffle, tophandle, saddle, baguette, hobo, crescent, oval, knot, puzzle, soft,
  coat, puffer, knit, cardigan, jacket, blouson, shirt, trousers,
  flat, loafer, sneaker, tabi, slingback, sandal,
  pendant, cloverchain, ring, bangle, nail, trinity, band, drop, links, coil, pearls,
  watchRect, watchSquare, watchRound: (c) => watchRound(c, false), watchDiver: (c) => watchRound(c, true),
  scarf, twilly, longscarf, card, pen, sunglasses,
};
export const ART_KINDS = Object.keys(KINDS);

export function artSVG(spec, uid) {
  const sp = spec && typeof spec === 'object' ? spec : {};
  const u = uid == null ? 'm' + (++SEQ).toString(36) : String(uid).replace(/[^\w-]/g, '');
  const bg = typeof sp.bg === 'string' && /^#[0-9a-f]{3,8}$/i.test(sp.bg) ? sp.bg : BG;
  let c = new Ctx(sp, u), out;
  c.bg = bg;
  try {
    out = (KINDS[sp.k] || fallback)(c);
  } catch (e) {
    c = new Ctx(sp, u); c.bg = bg; out = fallback(c);
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 360">${c.defs ? `<defs>${c.defs}</defs>` : ''}`
    + `<rect width="300" height="360" fill="${bg}"/><g fill="none" stroke-linecap="round" stroke-linejoin="round">${out}</g></svg>`;
}

const CACHE = new Map();
export function artURI(spec) {
  const key = JSON.stringify(spec || {});
  let v = CACHE.get(key);
  if (!v) { v = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(artSVG(spec, 'a')); CACHE.set(key, v); }
  return v;
}
