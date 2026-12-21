// Renders the legacy launcher PNGs (API 24-25, which have no adaptive icons) from the same
// 108x108 artwork as the adaptive icon. Usage:
//   node tools/make_icons.cjs <foreground.svg> [background colour]
// Writes android/app/src/main/res/mipmap-<density>/ic_launcher.png and ic_launcher_round.png.
// Needs Playwright (preinstalled in the build container; CommonJS require).
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const [, , svgPath, bg = '#FFFFFF'] = process.argv;
if (!svgPath) { console.error('usage: node tools/make_icons.cjs <foreground.svg> [bg]'); process.exit(2); }
const svg = fs.readFileSync(svgPath, 'utf8');
const RES = path.join(__dirname, '..', 'android', 'app', 'src', 'main', 'res');
const SIZES = { mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 };

// Legacy icons show the full 108dp canvas scaled to fit, with the 18dp margins cropped like the
// launcher masks do: crop to the central 72x72 so the mark has the same size as the adaptive icon.
const html = (size, round) => `<!doctype html><html><body style="margin:0;background:transparent">
<div style="width:${size}px;height:${size}px;overflow:hidden;border-radius:${round ? '50%' : `${Math.round(size * 0.18)}px`};background:${bg};position:relative">
<div style="position:absolute;left:${-size * 0.25}px;top:${-size * 0.25}px;width:${size * 1.5}px;height:${size * 1.5}px">${svg.replace('<svg', '<svg width="100%" height="100%"')}</div>
</div></body></html>`;

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  for (const [d, size] of Object.entries(SIZES)) {
    const dir = path.join(RES, `mipmap-${d}`);
    fs.mkdirSync(dir, { recursive: true });
    for (const round of [false, true]) {
      await page.setViewportSize({ width: size, height: size });
      await page.setContent(html(size, round));
      await page.screenshot({ path: path.join(dir, round ? 'ic_launcher_round.png' : 'ic_launcher.png'), omitBackground: true, clip: { x: 0, y: 0, width: size, height: size } });
    }
  }
  await browser.close();
  console.log('wrote legacy launcher PNGs to', RES);
})().catch((e) => { console.error(e); process.exit(1); });
