const { chromium } = require('playwright');
const fs = require('fs'); const path = require('path');
(async () => {
  const [,, outDir, ...jobs] = process.argv;  // jobs: svgPath:size:outName
  const b = await chromium.launch(); const p = await b.newPage();
  for (const j of jobs) {
    const [svgPath, size, name] = j.split(':');
    const svg = fs.readFileSync(svgPath, 'utf8').replace(/<svg /, `<svg width="${size}" height="${size}" `);
    await p.setViewportSize({ width: +size, height: +size });
    await p.setContent(`<html><body style="margin:0;background:transparent">${svg}</body></html>`);
    await p.locator('svg').first().screenshot({ path: path.join(outDir, name), omitBackground: true });
  }
  await b.close();
})();
