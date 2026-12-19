// Hand-built SVG icon set. All glyphs are white so they sit on any candy button;
// buttons add a colored drop-shadow outline via CSS.

const svg = (body, vb = '0 0 24 24', cls = 'ico') =>
  `<svg class="${cls}" viewBox="${vb}" aria-hidden="true" focusable="false">${body}</svg>`;

function gearPath(cx, cy, rOuter, rInner, teeth, hole) {
  const pts = [];
  const step = (Math.PI * 2) / teeth;
  for (let i = 0; i < teeth; i++) {
    const a = i * step;
    const w = step * 0.22;
    pts.push([a - step / 2 + w * 0.6, rInner], [a - w, rOuter], [a + w, rOuter], [a + step / 2 - w * 0.6, rInner]);
  }
  const d = pts.map(([a, r], i) => `${i ? 'L' : 'M'}${(cx + Math.sin(a) * r).toFixed(2)} ${(cy - Math.cos(a) * r).toFixed(2)}`).join('') + 'Z';
  const h = `M${cx + hole} ${cy}a${hole} ${hole} 0 1 0 ${-hole * 2} 0a${hole} ${hole} 0 1 0 ${hole * 2} 0Z`;
  return d + h;
}

const W = 'fill="#fff"';

export const ICONS = {
  home: svg(`<path ${W} d="M12 2.6a1.6 1.6 0 0 0-1.05.4L2.4 10.4a1.2 1.2 0 0 0 .78 2.1H5v7.6A1.9 1.9 0 0 0 6.9 22h3.3v-5.6a.9.9 0 0 1 .9-.9h1.8a.9.9 0 0 1 .9.9V22h3.3a1.9 1.9 0 0 0 1.9-1.9v-7.6h1.82a1.2 1.2 0 0 0 .78-2.1L13.05 3a1.6 1.6 0 0 0-1.05-.4Z"/>`),
  play: svg(`<path ${W} d="M8.2 4.1a1.6 1.6 0 0 0-2.4 1.4v13a1.6 1.6 0 0 0 2.4 1.4l11-6.5a1.6 1.6 0 0 0 0-2.8Z"/>`),
  pause: svg(`<rect ${W} x="5.5" y="4" width="4.6" height="16" rx="1.6"/><rect ${W} x="13.9" y="4" width="4.6" height="16" rx="1.6"/>`),
  restart: svg(`<path ${W} d="M12 3.2a8.8 8.8 0 0 0-7.3 3.9L3.3 5.8A.9.9 0 0 0 1.8 6.5V12a.9.9 0 0 0 .9.9h5.4a.9.9 0 0 0 .6-1.6L6.9 9.6A5.9 5.9 0 1 1 6.6 15a1.45 1.45 0 0 0-2.6 1.3A8.8 8.8 0 1 0 12 3.2Z"/>`),
  gear: svg(`<path ${W} fill-rule="evenodd" d="${gearPath(12, 12, 10.6, 7.6, 8, 3.3)}"/>`),
  soundOn: svg(`<path ${W} d="M3.5 9.2A1.2 1.2 0 0 1 4.7 8h2.6l4.3-3.7a1 1 0 0 1 1.65.76v13.88a1 1 0 0 1-1.65.76L7.3 16H4.7a1.2 1.2 0 0 1-1.2-1.2Z"/><path fill="none" stroke="#fff" stroke-width="2.3" stroke-linecap="round" d="M16.2 8.6a5 5 0 0 1 0 6.8M18.9 5.9a8.8 8.8 0 0 1 0 12.2"/>`),
  soundOff: svg(`<path ${W} d="M3.5 9.2A1.2 1.2 0 0 1 4.7 8h2.6l4.3-3.7a1 1 0 0 1 1.65.76v13.88a1 1 0 0 1-1.65.76L7.3 16H4.7a1.2 1.2 0 0 1-1.2-1.2Z"/><path fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" d="m16.3 9.3 5 5.4m0-5.4-5 5.4"/>`),
  leaf: svg(`<path ${W} d="M20.6 3.4C11 3.2 4.4 7.6 4.2 14.6c0 1.6.4 3 1.1 4.1L3.4 20.6l1.4 1.4 1.9-1.9c1.2.7 2.6 1.1 4.1 1.1 7-.2 11.3-6.9 9.8-17.8Z"/><path fill="none" stroke="rgba(0,0,0,.25)" stroke-width="1.8" stroke-linecap="round" d="M6.8 18.2C9.6 13.6 12.6 10.6 16.4 8"/>`),
  vibrate: svg(`<rect ${W} x="7" y="2.8" width="10" height="18.4" rx="2.4"/><rect fill="rgba(0,0,0,.25)" x="10" y="17.4" width="4" height="1.5" rx=".75"/><path fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" d="M3.6 8.5v7M20.4 8.5v7"/>`),
  bulb: svg(`<path fill="url(#gBulb)" stroke="#fff" stroke-width="1.6" d="M12 2.4a7 7 0 0 0-4.2 12.6c.7.55 1.1 1.3 1.1 2.1v.6h6.2v-.6c0-.8.4-1.55 1.1-2.1A7 7 0 0 0 12 2.4Z"/><rect ${W} x="8.9" y="18.6" width="6.2" height="1.8" rx=".9"/><rect ${W} x="9.8" y="21" width="4.4" height="1.6" rx=".8"/><path fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round" d="M9.2 8.4a3 3 0 0 1 2.4-2.2"/>`),
  eye: svg(`<path ${W} d="M12 5C6.7 5 3 9.2 1.7 11.1a1.6 1.6 0 0 0 0 1.8C3 14.8 6.7 19 12 19s9-4.2 10.3-6.1a1.6 1.6 0 0 0 0-1.8C21 9.2 17.3 5 12 5Z"/><circle cx="12" cy="12" r="4.3" fill="#2A5DA8"/><circle cx="12" cy="12" r="2.2" fill="#10264A"/><circle cx="13.4" cy="10.6" r="1.1" fill="#fff"/>`),
  camera: svg(`<path ${W} d="M8.6 4.3A1.6 1.6 0 0 1 10 3.5h4a1.6 1.6 0 0 1 1.4.8l.9 1.6h2.9A2.8 2.8 0 0 1 22 8.7v9.1a2.8 2.8 0 0 1-2.8 2.8H4.8A2.8 2.8 0 0 1 2 17.8V8.7a2.8 2.8 0 0 1 2.8-2.8h2.9Z"/><circle cx="12" cy="13.1" r="4.6" fill="rgba(0,0,0,.28)"/><circle cx="12" cy="13.1" r="3.2" fill="#fff"/><circle cx="18.3" cy="9" r="1.1" fill="rgba(0,0,0,.28)"/>`),
  // framed picture (Gallery)
  gallery: svg(`<rect ${W} x="2" y="2.6" width="20" height="18.8" rx="3.2"/><rect x="5" y="5.6" width="14" height="12.8" rx="1.4" fill="rgba(0,0,0,.22)"/><circle cx="9.4" cy="9.6" r="1.7" fill="#fff"/><path fill="#fff" d="m6.4 17 3.8-4.1 2.4 2.5 3-3.8 2.1 5.4Z"/>`),
  image: svg(`<rect ${W} x="2.4" y="4" width="19.2" height="16" rx="3"/><circle cx="8.2" cy="9.4" r="2" fill="rgba(0,0,0,.28)"/><path fill="rgba(0,0,0,.28)" d="m4.6 17.8 4.6-5 2.9 3 3.7-4.6 4.6 6.6Z"/>`),
  close: svg(`<path fill="none" stroke="#fff" stroke-width="4.2" stroke-linecap="round" d="m6.2 6.2 11.6 11.6m0-11.6L6.2 17.8"/>`),
  check: svg(`<path fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" d="m4.8 12.6 4.6 4.6 9.8-10"/>`),
  left: svg(`<path fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" d="M15 4.5 7.5 12l7.5 7.5"/>`),
  right: svg(`<path fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" d="M9 4.5 16.5 12 9 19.5"/>`),
  back: svg(`<path fill="none" stroke="#fff" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round" d="M10 5.5 3.6 12l6.4 6.5M4.5 12h15"/>`),
  plus: svg(`<path fill="none" stroke="#fff" stroke-width="4.2" stroke-linecap="round" d="M12 4.5v15M4.5 12h15"/>`),
  grid: svg(`<rect ${W} x="3" y="3" width="8.2" height="8.2" rx="2.2"/><rect ${W} x="12.8" y="3" width="8.2" height="8.2" rx="2.2"/><rect ${W} x="3" y="12.8" width="8.2" height="8.2" rx="2.2"/><rect ${W} x="12.8" y="12.8" width="8.2" height="8.2" rx="2.2"/>`),
  // tray with pieces dropping into it (Gather)
  gather: svg(`<g fill="#fff"><rect x="5.2" y="2.2" width="6" height="6" rx="1.4" transform="rotate(-14 8.2 5.2)"/><rect x="12.8" y="3.4" width="6" height="6" rx="1.4" transform="rotate(12 15.8 6.4)"/><path d="M2.5 12.2h19a1 1 0 0 1 1 1.2l-1.4 6.6a2.4 2.4 0 0 1-2.3 1.9H5.2a2.4 2.4 0 0 1-2.3-1.9l-1.4-6.6a1 1 0 0 1 1-1.2Zm5 3.3a1 1 0 0 0 0 2h9a1 1 0 0 0 0-2Z" fill-rule="evenodd"/></g>`),
  spread: svg(`<g fill="#fff"><rect x="2.6" y="3.2" width="7.4" height="7.4" rx="1.7" transform="rotate(-12 6.3 6.9)"/><rect x="13.8" y="2.6" width="7.4" height="7.4" rx="1.7" transform="rotate(10 17.5 6.3)"/><rect x="2.9" y="13.8" width="7.4" height="7.4" rx="1.7" transform="rotate(9 6.6 17.5)"/><rect x="13.9" y="13.6" width="7.4" height="7.4" rx="1.7" transform="rotate(-8 17.6 17.3)"/></g>`),
  edges: svg(`<path ${W} fill-rule="evenodd" d="M4.6 2.6h14.8a2 2 0 0 1 2 2v14.8a2 2 0 0 1-2 2H4.6a2 2 0 0 1-2-2V4.6a2 2 0 0 1 2-2Zm3.4 5.4v8h8V8Z"/>`),
  trash: svg(`<path ${W} d="M9 2.8h6l.7 1.7H20a1.2 1.2 0 0 1 0 2.4H4a1.2 1.2 0 0 1 0-2.4h4.3ZM5.4 8.4h13.2l-.9 11.4a2 2 0 0 1-2 1.8H8.3a2 2 0 0 1-2-1.8Z"/>`),
  info: svg(`<circle cx="12" cy="12" r="10" ${W}/><rect fill="#1E90EA" x="10.6" y="10.2" width="2.8" height="8" rx="1.3"/><circle fill="#1E90EA" cx="12" cy="6.9" r="1.7"/>`),
  shield: svg(`<path fill="#45B824" d="M12 2.2 4 5v6.2c0 5 3.4 9.1 8 10.6 4.6-1.5 8-5.6 8-10.6V5Z"/><path fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" d="m8.2 12.2 2.6 2.6 5-5.2"/>`),
  lock: svg(`<path fill="none" stroke="#fff" stroke-width="3.2" d="M7.6 10.5V8a4.4 4.4 0 0 1 8.8 0v2.5"/><rect x="4.6" y="10" width="14.8" height="11.4" rx="3" fill="url(#gStarGold)" stroke="#fff" stroke-width="1.6"/><circle cx="12" cy="14.9" r="1.7" fill="#9A5410"/><rect x="11.2" y="15.6" width="1.6" height="3.2" rx=".8" fill="#9A5410"/>`),
  puzzle: svg(`<path ${W} d="M4 8.2a1.2 1.2 0 0 1 1.2-1.2h3.3a2.5 2.5 0 1 1 4.9 0h3.4a1.2 1.2 0 0 1 1.2 1.2v3.4a2.5 2.5 0 1 1 0 4.9v3.3a1.2 1.2 0 0 1-1.2 1.2H5.2A1.2 1.2 0 0 1 4 19.8v-3.3a2.5 2.5 0 1 0 0-4.9Z"/>`),
  zoom: svg(`<circle cx="10.2" cy="10.2" r="6.4" fill="none" stroke="#fff" stroke-width="3.2"/><path fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" d="m15.2 15.2 5.4 5.4"/><path fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" d="M10.2 7.4v5.6M7.4 10.2H13"/>`),
  zoomOut: svg(`<circle cx="10.2" cy="10.2" r="6.4" fill="none" stroke="#fff" stroke-width="3.2"/><path fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round" d="m15.2 15.2 5.4 5.4"/><path fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" d="M7.4 10.2H13"/>`),
  calendar: svg(`<rect ${W} x="3" y="4.6" width="18" height="16.6" rx="3"/><rect fill="rgba(0,0,0,.25)" x="3" y="8.6" width="18" height="1.6"/><rect ${W} x="6.6" y="2.4" width="2.4" height="4.6" rx="1.2"/><rect ${W} x="15" y="2.4" width="2.4" height="4.6" rx="1.2"/><path fill="none" stroke="#E31B6D" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" d="m8.4 15.2 2.4 2.4 4.8-4.8"/>`),
  shop: svg(`<path ${W} d="M4.4 8.2h15.2l-1.1 11.6a2 2 0 0 1-2 1.8H7.5a2 2 0 0 1-2-1.8Z"/><path fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" d="M8.6 10V7a3.4 3.4 0 0 1 6.8 0v3"/>`),
  wand: svg(`<path fill="none" stroke="#fff" stroke-width="3.4" stroke-linecap="round" d="m4 20 10.5-10.5"/><path fill="#FFE14D" stroke="#fff" stroke-width="1.4" stroke-linejoin="round" d="m17 2.8 1.1 2.6 2.7.3-2 1.9.5 2.7-2.3-1.4-2.4 1.3.6-2.7-2-1.8 2.7-.4Z"/><circle cx="9" cy="5" r="1.2" fill="#fff"/><circle cx="20" cy="13.5" r="1.2" fill="#fff"/>`),
  gift: svg(`<rect ${W} x="3" y="8.4" width="18" height="4.6" rx="1.4"/><path ${W} d="M4.6 13.8h14.8v5.8a1.8 1.8 0 0 1-1.8 1.8H6.4a1.8 1.8 0 0 1-1.8-1.8Z"/><rect fill="#E31B6D" x="10.7" y="8.4" width="2.6" height="13"/><path fill="none" stroke="#fff" stroke-width="2.2" stroke-linejoin="round" d="M12 8.2C10.4 4.6 6.4 4.2 6.6 6.4 6.8 8.2 10 8.2 12 8.2c2-.0 5.2 0 5.4-1.8.2-2.2-3.8-1.8-5.4 1.8Z"/>`),
  trophy: svg(`<path ${W} d="M7 3h10v2h3a1 1 0 0 1 1 1c0 3.4-2.2 5.6-5.2 6A5.5 5.5 0 0 1 13 14.6V17h3a1.5 1.5 0 0 1 1.5 1.5V21h-11v-2.5A1.5 1.5 0 0 1 8 17h3v-2.4A5.5 5.5 0 0 1 8.2 12C5.2 11.6 3 9.4 3 6a1 1 0 0 1 1-1h3Zm0 4H5.1a4 4 0 0 0 2.2 3.1A7 7 0 0 1 7 8Zm10 0v1a7 7 0 0 1-.3 2.1A4 4 0 0 0 18.9 7Z"/>`),
};

// --- colored, non-icon graphics ---------------------------------------------

export function starSVG(filled = true, cls = '') {
  return `<svg class="${cls}" viewBox="0 0 48 48" aria-hidden="true"><path d="M24 3.2c1 0 1.9.6 2.3 1.5l5 10.2 11.2 1.6c2.1.3 2.9 2.8 1.4 4.3l-8.1 7.9 1.9 11.2c.4 2.1-1.8 3.6-3.7 2.6L24 37.2l-10 5.3c-1.9 1-4.1-.6-3.7-2.6l1.9-11.2-8.1-7.9c-1.5-1.5-.7-4 1.4-4.3l11.2-1.6 5-10.2c.4-.9 1.3-1.5 2.3-1.5Z" fill="url(#${filled ? 'gStarGold' : 'gStarGrey'})" stroke="${filled ? '#B45E00' : '#7D8796'}" stroke-width="2.6" stroke-linejoin="round"/><path d="M17.5 17.5c2.5-.6 4.4-2.4 5.3-4.8" fill="none" stroke="#fff" stroke-opacity="${filled ? '.85' : '.7'}" stroke-width="3" stroke-linecap="round"/></svg>`;
}

export function coinSVG(cls = '') {
  return `<svg class="${cls}" viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="25.5" r="20" fill="#C26A00"/><circle cx="24" cy="23" r="20" fill="url(#gCoin)" stroke="#A85600" stroke-width="2.4"/><circle cx="24" cy="23" r="13.6" fill="url(#gCoinInner)" stroke="#D98200" stroke-width="2"/><path d="M24 14.2l2.6 5.3 5.8.8-4.2 4.1 1 5.8-5.2-2.7-5.2 2.7 1-5.8-4.2-4.1 5.8-.8Z" fill="#FFF3B0" stroke="#D98200" stroke-width="1.6" stroke-linejoin="round"/><path d="M11.5 16.5a14 14 0 0 1 8-7" fill="none" stroke="#fff" stroke-opacity=".9" stroke-width="3" stroke-linecap="round"/></svg>`;
}

export function ribbonSVG(color = 'pink') {
  const c = {
    pink: ['#FF8DB0', '#F23C6C', '#B51E4A', '#8E1238'],
    blue: ['#7CD8FF', '#2196EE', '#1262B0', '#0C4888'],
    purple: ['#D7A2FF', '#8F4DE8', '#5A23A6', '#3F187C'],
    green: ['#A7EE62', '#47B825', '#24811A', '#17600C'],
    orange: ['#FFD266', '#FF901F', '#B85600', '#8E3E00'],
  }[color] || ['#FF8DB0', '#F23C6C', '#B51E4A', '#8E1238'];
  const id = 'rg' + Math.random().toString(36).slice(2, 8);
  return `<svg class="ribbon-bg" viewBox="0 0 240 52" preserveAspectRatio="none" aria-hidden="true">
    <defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${c[0]}"/><stop offset="1" stop-color="${c[1]}"/></linearGradient></defs>
    <path d="M2 14h30v30H2l9-15Z" fill="${c[2]}" stroke="${c[3]}" stroke-width="2.5" stroke-linejoin="round"/>
    <path d="M238 14h-30v30h30l-9-15Z" fill="${c[2]}" stroke="${c[3]}" stroke-width="2.5" stroke-linejoin="round"/>
    <path d="M22 38l12 8V36Z M218 38l-12 8V36Z" fill="${c[3]}"/>
    <path d="M22 6q98 -8 196 0v32q-98 -8 -196 0Z" fill="url(#${id})" stroke="${c[3]}" stroke-width="3" stroke-linejoin="round"/>
    <path d="M30 11q90 -6 180 0" fill="none" stroke="#fff" stroke-opacity=".55" stroke-width="3" stroke-linecap="round"/>
  </svg>`;
}

export function ribbon(text, color = 'pink', extraCls = '') {
  const edge = { pink: '#8E1238', blue: '#0C4888', purple: '#3F187C', green: '#17600C', orange: '#8E3E00' }[color] || '#8E1238';
  return `<div class="ribbon ${extraCls}">${ribbonSVG(color)}<span class="ribbon-text otext" style="--e:${edge}">${text}</span></div>`;
}

export function logoSVG() {
  // Bubbly two-line logo: per-letter candy colors, white inner stroke, navy outer stroke.
  const letters1 = [['J', '#FF5A7A'], ['i', '#FF9A1F'], ['g', '#FFD21F'], ['s', '#62CF2C'], ['a', '#2BB6F5'], ['w', '#9A5BF0']];
  const letters2 = [['J', '#FF9A1F'], ['o', '#FF5A7A'], ['y', '#2BB6F5'], ['!', '#62CF2C']];
  const t1 = letters1.map(([ch, col], i) => `<tspan fill="${col}" dy="${i % 2 ? -3 : 3}">${ch}</tspan>`).join('');
  const t2 = letters2.map(([ch, col], i) => `<tspan fill="${col}" dy="${i % 2 ? 3 : -3}">${ch}</tspan>`).join('');
  const plain1 = letters1.map(([ch], i) => `<tspan dy="${i % 2 ? -3 : 3}">${ch}</tspan>`).join('');
  const plain2 = letters2.map(([ch], i) => `<tspan dy="${i % 2 ? 3 : -3}">${ch}</tspan>`).join('');
  const font = `font-family="Lilita, sans-serif" text-anchor="middle"`;
  return `<svg class="logo" viewBox="0 0 360 210" role="img" aria-label="Jigsaw Joy!">
    <g ${font}>
      <text x="180" y="92" font-size="88" fill="#173A7A" stroke="#173A7A" stroke-width="22" stroke-linejoin="round" transform="rotate(-4 180 70)">${plain1}</text>
      <text x="180" y="92" font-size="88" fill="#fff" stroke="#fff" stroke-width="10" stroke-linejoin="round" transform="rotate(-4 180 70)">${plain1}</text>
      <text x="180" y="92" font-size="88" transform="rotate(-4 180 70)">${t1}</text>
      <text x="196" y="186" font-size="96" fill="#173A7A" stroke="#173A7A" stroke-width="22" stroke-linejoin="round" transform="rotate(-4 196 160)">${plain2}</text>
      <text x="196" y="186" font-size="96" fill="#fff" stroke="#fff" stroke-width="10" stroke-linejoin="round" transform="rotate(-4 196 160)">${plain2}</text>
      <text x="196" y="186" font-size="96" transform="rotate(-4 196 160)">${t2}</text>
    </g>
    <g transform="translate(36 128) rotate(-14)">
      <path d="M4 12a4 4 0 0 1 4-4h9a7 7 0 1 1 13.6 0H39a4 4 0 0 1 4 4v9a7 7 0 1 1 0 13.6V44a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V34.6a7 7 0 1 0 0-13.6Z" fill="#173A7A" stroke="#173A7A" stroke-width="10" stroke-linejoin="round"/>
      <path d="M4 12a4 4 0 0 1 4-4h9a7 7 0 1 1 13.6 0H39a4 4 0 0 1 4 4v9a7 7 0 1 1 0 13.6V44a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V34.6a7 7 0 1 0 0-13.6Z" fill="#FFD21F" stroke="#fff" stroke-width="4" stroke-linejoin="round"/>
      <path d="M10 15q4-3 8-2" fill="none" stroke="#fff" stroke-width="3.4" stroke-linecap="round"/>
    </g>
  </svg>`;
}

export function popWordSVG(text, size = 46) {
  const id = 'pw' + Math.random().toString(36).slice(2, 8);
  const w = Math.round(text.length * size * 0.62 + 40);
  const h = Math.round(size * 1.6);
  return `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" aria-hidden="true">
    <defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF7A0"/><stop offset=".5" stop-color="#FFD21F"/><stop offset="1" stop-color="#FF8A00"/></linearGradient></defs>
    <g font-family="Lilita, sans-serif" font-size="${size}" text-anchor="middle">
      <text x="${w / 2}" y="${h * 0.7}" fill="#6B1FA8" stroke="#6B1FA8" stroke-width="14" stroke-linejoin="round">${text}</text>
      <text x="${w / 2}" y="${h * 0.7}" fill="#fff" stroke="#fff" stroke-width="6" stroke-linejoin="round">${text}</text>
      <text x="${w / 2}" y="${h * 0.7}" fill="url(#${id})">${text}</text>
    </g></svg>`;
}

export function cameraHeroSVG() {
  return `<svg class="hero-ill" viewBox="0 0 132 112" aria-hidden="true">
    <g transform="rotate(-8 66 56)">
      <rect x="20" y="22" width="92" height="74" rx="10" fill="#fff" stroke="#173A7A" stroke-width="4"/>
      <rect x="28" y="30" width="76" height="52" rx="5" fill="#7FD3FF"/>
      <path d="M28 70l18-18 14 13 12-11 32 28v-2H28Z" fill="#62CF2C"/>
      <circle cx="88" cy="44" r="7" fill="#FFD21F"/>
      <path d="M44 30v52M60 30v52M76 30v52M92 30v52M28 47h76M28 64h76" stroke="#fff" stroke-width="2" stroke-dasharray="3 3" opacity=".9"/>
    </g>
    <g transform="translate(70 52) rotate(10)">
      <path d="M8 10a5 5 0 0 1 5-5h6l3-5h14l3 5h6a5 5 0 0 1 5 5v26a5 5 0 0 1-5 5H13a5 5 0 0 1-5-5Z" fill="#FF8C1A" stroke="#173A7A" stroke-width="4" stroke-linejoin="round"/>
      <circle cx="29" cy="23" r="10" fill="#173A7A"/><circle cx="29" cy="23" r="6" fill="#7FD3FF"/><circle cx="31" cy="21" r="2" fill="#fff"/>
    </g>
    <path d="M14 18l3 6 6 3-6 3-3 6-3-6-6-3 6-3Z" fill="#FFD21F" stroke="#B45E00" stroke-width="1.5"/>
    <path d="M118 8l2 4 4 2-4 2-2 4-2-4-4-2 4-2Z" fill="#fff"/>
  </svg>`;
}

/** Pink-purple gem, the premium currency. */
export function gemSVG(cls = '') {
  return `<svg class="${cls}" viewBox="0 0 48 48" aria-hidden="true"><path d="M14 9.5h20l9 11.2L24 43 5 20.7Z" fill="#7A1E8C" transform="translate(0 2.4)"/><path d="M14 9.5h20l9 11.2L24 43 5 20.7Z" fill="#E04FD0" stroke="#8B1F9E" stroke-width="2.4" stroke-linejoin="round"/><path d="M5 20.7h38L24 43Z" fill="#B42FC0"/><path d="M14 9.5 18.5 20.7 24 9.5l5.5 11.2L34 9.5" fill="none" stroke="#FFC2F5" stroke-width="1.6" stroke-linejoin="round"/><path d="M18.5 20.7 24 43l5.5-22.3" fill="none" stroke="#7A1E8C" stroke-opacity=".5" stroke-width="1.4"/><path d="M11 18.5l3.6-6" stroke="#fff" stroke-width="3" stroke-linecap="round"/></svg>`;
}
