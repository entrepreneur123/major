// Measures SANITISED logo SVGs in Chromium (Playwright).
// Usage: node measure.cjs out.json a.svg [b.svg ...]
// For each file: ink bounding box in user units (from rendered alpha, at ~3000 px on the long side,
// limited to the current viewBox) and a bounding box per drawable shape in document order
// (shapes inside defs/clipPath/mask are skipped), for splitting emblem from wordmark.
const fs = require('fs');
const { chromium } = require('playwright');

(async () => {
  const [out, ...files] = process.argv.slice(2);
  const browser = await chromium.launch();
  const page = await browser.newPage();
  await page.setContent('<!doctype html><html><body style="margin:0;background:#fff"><div id="host"></div></body></html>');
  const res = {};
  for (const f of files) {
    const svg = fs.readFileSync(f, 'utf8');
    res[f] = await page.evaluate(async (svg) => {
      const host = document.getElementById('host');
      host.innerHTML = svg;
      const root = host.querySelector('svg');
      const vb = (root.getAttribute('viewBox') || '').trim().split(/[\s,]+/).map(Number);
      if (vb.length !== 4 || vb.some(isNaN)) return { error: 'no viewBox' };
      const [vx, vy, vw, vh] = vb;
      const S = 3000, sc = S / Math.max(vw, vh);
      const W = Math.max(1, Math.round(vw * sc)), H = Math.max(1, Math.round(vh * sc));
      // per-shape boxes (inline DOM, root sized to W x H so the mapping is linear)
      root.setAttribute('width', W); root.setAttribute('height', H);
      root.setAttribute('preserveAspectRatio', 'none');
      const r0 = root.getBoundingClientRect();
      const shapes = [];
      const sel = 'path,rect,circle,ellipse,line,polyline,polygon,use';
      let i = 0;
      for (const el of root.querySelectorAll(sel)) {
        if (el.closest('defs,clipPath,mask')) continue;
        const b = el.getBoundingClientRect();
        shapes.push({ i: i++, tag: el.tagName, fill: getComputedStyle(el).fill,
          x: vx + (b.left - r0.left) * vw / W, y: vy + (b.top - r0.top) * vh / H,
          w: b.width * vw / W, h: b.height * vh / H });
      }
      // ink box from a rasterised copy of the same markup
      const url = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(new XMLSerializer().serializeToString(root));
      const img = new Image();
      await new Promise((ok, bad) => { img.onload = ok; img.onerror = () => bad(new Error('img load')); img.src = url; });
      const c = document.createElement('canvas'); c.width = W; c.height = H;
      const g = c.getContext('2d'); g.drawImage(img, 0, 0, W, H);
      const d = g.getImageData(0, 0, W, H).data;
      let x0 = W, y0 = H, x1 = -1, y1 = -1, n = 0;
      for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
        if (d[(y * W + x) * 4 + 3] > 12) { n++; if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
      }
      host.innerHTML = '';
      if (x1 < 0) return { error: 'no ink', vb, shapes };
      return { vb, px: [W, H], inkPx: [x0, y0, x1 + 1, y1 + 1],
        ink: [vx + x0 * vw / W, vy + y0 * vh / H, (x1 + 1 - x0) * vw / W, (y1 + 1 - y0) * vh / H], inkPixels: n, shapes };
    }, svg);
  }
  await browser.close();
  fs.writeFileSync(out, JSON.stringify(res, null, 1));
  console.log('measured', files.length);
})();
