// Thin-line icon set (24×24 viewBox; stroke width comes from CSS: .icon = 1.5). Original drawings; no third-party icon font.
const P = {
  tag: '<path d="M12.6 3.8H20v7.4l-8.9 8.9a1.4 1.4 0 0 1-2 0l-5.4-5.4a1.4 1.4 0 0 1 0-2z"/><circle cx="16.2" cy="7.6" r="1.3"/>',
  talk: '<path d="M4 5h16v11.5h-8.5L7.5 20v-3.5H4z"/><path d="M8 9.2h8M8 12.4h5"/>',
  home: '<path d="M4 10.8L12 4l8 6.8V20h-5.6v-5.6H9.6V20H4z"/>',
  shop: '<rect x="3.5" y="3.5" width="7" height="7"/><rect x="13.5" y="3.5" width="7" height="7"/><rect x="3.5" y="13.5" width="7" height="7"/><rect x="13.5" y="13.5" width="7" height="7"/>',
  brands: '<path d="M3 20.5h18"/><path d="M4.5 9.5h15"/><path d="M12 3.5l8 6H4z"/><path d="M7 9.5v11M12 9.5v11M17 9.5v11"/>',
  heart: '<path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7.1a4.3 4.3 0 0 1 7.5 2.7C19.5 15.4 12 20 12 20z"/>',
  user: '<circle cx="12" cy="8" r="3.8"/><path d="M4.5 20.5c.9-4 3.8-6 7.5-6s6.6 2 7.5 6"/>',
  search: '<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5l5 5"/>',
  filter: '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>',
  sort: '<path d="M8 4v16M8 4L5 7M8 4l3 3M16 20V4M16 20l-3-3M16 20l3-3"/>',
  back: '<path d="M15 4.5L7.5 12l7.5 7.5"/>',
  close: '<path d="M5.5 5.5l13 13M18.5 5.5l-13 13"/>',
  right: '<path d="M9 5l7 7-7 7"/>',
  down: '<path d="M5 9l7 7 7-7"/>',
  up: '<path d="M5 15l7-7 7 7"/>',
  star: '<path d="M12 3.6l2.5 5.3 5.8.7-4.3 4 1.1 5.8L12 16.6l-5.1 2.8 1.1-5.8-4.3-4 5.8-.7z"/>',
  like: '<path d="M7.5 10.5v9h-3v-9z"/><path d="M7.5 10.5l3.8-6.2c1.2-.4 2.4.5 2.2 1.8l-.6 3.4h5.2c1.2 0 2.1 1.1 1.8 2.3l-1.6 6.2c-.2.9-1 1.5-1.9 1.5H7.5"/>',
  flag: '<path d="M5.5 21V4"/><path d="M5.5 4.5h11l-2.2 4 2.2 4h-11"/>',
  trash: '<path d="M4.5 6.5h15M9.5 6.5V4h5v2.5M6.5 6.5l1 14h9l1-14"/><path d="M10.5 10.5v6M13.5 10.5v6"/>',
  edit: '<path d="M4 20l1-4.5L15.5 5a2.1 2.1 0 0 1 3 3L8 18.5z"/><path d="M14 6.5l3 3"/>',
  check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  info: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5.5M12 7.8v.4"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  minus: '<path d="M5 12h14"/>',
  diamond: '<path d="M12 3.5l8.5 8.5-8.5 8.5L3.5 12z"/>',
  globe: '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.6 2.4 3.8 5.2 3.8 8.5s-1.2 6.1-3.8 8.5c-2.6-2.4-3.8-5.2-3.8-8.5S9.4 5.9 12 3.5z"/>',
  clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
  index: '<path d="M4 20.5h16"/><path d="M6.5 20.5v-6M12 20.5V7M17.5 20.5v-9.5"/><path d="M12 3.5l1 1-1 1-1-1z"/>',
  bag: '<path d="M4.5 9h15l-1.3 11.5H5.8z"/><path d="M8.5 9V7.5a3.5 3.5 0 0 1 7 0V9"/>',
  hanger: '<path d="M12 8.5V7.4a1.9 1.9 0 1 1 1.9-1.9"/><path d="M12 8.5l8.6 6.1c.8.6.4 1.9-.6 1.9H4c-1 0-1.4-1.3-.6-1.9z"/>',
  shoe: '<path d="M3 17.5V12c0-1 .8-1.6 1.7-1.3l2.6.8c1.1.3 2.1-.4 2.5-1.4l.6-1.6 3.8 3.4 5.6 1.5c1.3.4 2.2 1.6 2.2 3v1.1z"/><path d="M3 17.5h19"/>',
  ring: '<circle cx="12" cy="14.5" r="6"/><path d="M9.6 8.7L8.3 6l2-2.5h3.4l2 2.5-1.3 2.7"/>',
  watch: '<rect x="7" y="7" width="10" height="10" rx="2"/><path d="M8.5 7l.7-3.5h5.6l.7 3.5M8.5 17l.7 3.5h5.6l.7-3.5"/><path d="M12 9.5V12l1.6 1"/>',
  scarf: '<path d="M5 4.5h14v6.5L12 19.5 5 11z"/><path d="M8.5 4.5V9.5L12 14l3.5-4.5V4.5"/>',
  perfume: '<rect x="6" y="9.5" width="12" height="11" rx="1.5"/><path d="M9.5 9.5V6.5h5v3M10.5 6.5V3.5h3v3"/><path d="M6 14h12"/>',
  cup: '<path d="M4.5 8h12v5.5a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5z"/><path d="M16.5 9.5h1.7a2.3 2.3 0 0 1 0 4.6h-1.9"/><path d="M4 21h13"/>',
  trend: '<path d="M3.5 17.5l5.5-6 4 3.5 7.5-8.5"/><path d="M15.5 6.5h5v5"/>',
  list: '<path d="M4 6.5h16M4 12h16M4 17.5h16"/>',
  grid: '<rect x="4" y="4" width="6.5" height="6.5"/><rect x="13.5" y="4" width="6.5" height="6.5"/><rect x="4" y="13.5" width="6.5" height="6.5"/><rect x="13.5" y="13.5" width="6.5" height="6.5"/>',
  share: '<path d="M12 15V3.8M8 7.4l4-3.8 4 3.8"/><path d="M7.5 10.5H5v10h14v-10h-2.5"/>',
  ext: '<path d="M13.5 4.5h6v6"/><path d="M19.5 4.5L11 13"/><path d="M17 14v5.5H4.5V7H10"/>',
  book: '<path d="M12 6.5c-2-1.6-4.6-2-8-2v14c3.4 0 6 .4 8 2 2-1.6 4.6-2 8-2v-14c-3.4 0-6 .4-8 2z"/><path d="M12 6.5v14"/>',
  sparkle: '<path d="M12 3.5v4M12 16.5v4M3.5 12h4M16.5 12h4"/><path d="M12 9.5l.8 1.7 1.7.8-1.7.8-.8 1.7-.8-1.7-1.7-.8 1.7-.8z"/>',
  reset: '<path d="M4.5 12a7.5 7.5 0 1 0 2.2-5.3"/><path d="M4.5 4.5v4h4"/>',
  layers: '<path d="M12 4l8.5 4.5L12 13 3.5 8.5z"/><path d="M3.5 12.5L12 17l8.5-4.5M3.5 16.5L12 21l8.5-4.5"/>',
  quote: '<path d="M10 7H6.5v5H10v4.5H5.5M19 7h-3.5v5H19v4.5h-4.5"/>',
  arrowUp: '<path d="M12 19V5M6.5 10.5L12 5l5.5 5.5"/>',
  arrowDown: '<path d="M12 5v14M6.5 13.5L12 19l5.5-5.5"/>',
};

/** Returns an inline SVG string. `cls` adds classes (e.g. 'f' to fill stars). */
export function icon(name, cls = '', label = '') {
  const body = P[name] || P.diamond;
  const aria = label ? `role="img" aria-label="${label}"` : 'aria-hidden="true"';
  return `<svg class="icon ${cls}" viewBox="0 0 24 24" ${aria} focusable="false">${body}</svg>`;
}

