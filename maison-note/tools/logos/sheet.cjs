// Contact sheet for logo files (SVG or PNG): each logo at 24 px and 14 px height on white,
// labelled with its id. Files are shown through <img> (static image mode: no scripts run).
// Usage: node sheet.cjs out.png file1 [file2 ...]   (label = file name without extension)
//        node sheet.cjs out.png --big file1 ...      (adds a 64 px column for close inspection)
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

(async () => {
  let [out, ...files] = process.argv.slice(2);
  const big = files[0] === '--big';
  if (big) files = files.slice(1);
  const rows = files.map((f) => {
    const ext = path.extname(f).toLowerCase();
    const mime = ext === '.svg' ? 'image/svg+xml' : 'image/png';
    const src = `data:${mime};base64,${fs.readFileSync(f).toString('base64')}`;
    const id = path.basename(f, ext);
    return `<tr><td class="id">${id}${ext === '.png' ? ' <i>png</i>' : ''}</td>` +
      (big ? `<td><img style="height:64px" src="${src}"></td>` : '') +
      `<td><img style="height:24px" src="${src}"></td><td><img style="height:14px" src="${src}"></td></tr>`;
  }).join('');
  const html = `<!doctype html><html><head><style>
    body{margin:16px;background:#fff;font:12px/1.2 -apple-system,Segoe UI,Roboto,sans-serif;color:#555}
    table{border-collapse:collapse} td{padding:7px 18px 7px 0;border-bottom:1px solid #eee;vertical-align:middle}
    td.id{width:170px;font-family:monospace;font-size:12px} img{display:block;outline:1px dashed #f3c6c6}
    i{color:#b07a00;font-style:normal}
  </style></head><body><table>${rows}</table></body></html>`;
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: big ? 1100 : 760, height: 400 }, deviceScaleFactor: 2 });
  await page.setContent(html);
  await page.waitForFunction(() => [...document.images].every((i) => i.complete));
  await page.screenshot({ path: out, fullPage: true });
  await browser.close();
  console.log('sheet', out, files.length);
})();
