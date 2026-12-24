// The licensed edition (tools/public.mjs) in a browser: no screen asks a brand's or a shop's server for anything, no
// sample ads or sample posts, nothing broken by the missing pictures. Makes its own copy and serves it itself.
// Usage: node tools/test/public.cjs
'use strict';
const { chromium } = require('playwright'); const fs = require('fs'); const os = require('os'); const path = require('path'); const http = require('http'); const { execFileSync } = require('child_process');
const ROOT = path.resolve(__dirname, '../..'); const OUT = fs.mkdtempSync(path.join(os.tmpdir(), 'mn-public-'));
const TYPE = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.webp': 'image/webp', '.png': 'image/png', '.woff2': 'font/woff2', '.json': 'application/json' };
let bad = 0; const ok = (v, name, info = '') => { if (!v) bad += 1; console.log(`${v ? 'PASS' : 'FAIL'} ${name}${v || !info ? '' : ` ${String(info).slice(0, 500)}`}`); };
const SCREENS = ['#/', '#/new', '#/best', '#/looks', '#/trend', '#/price', '#/sale', '#/brands', '#/b/chanel', '#/b/max-mara', '#/b/ferrari', '#/b/hermes', '#/shop?c=bag', '#/shop?c=watch', '#/shop?c=car', '#/p/hermes-birkin-25', '#/p/kef-q1-meta',
  '#/p/chanel-classic-1112', '#/archive', '#/known', '#/talk', '#/wish', '#/compare?ids=hermes-kelly,chanel-255', '#/info/about', '#/info/ads', '#/info/links', '#/info/credits', '#/settings', '#/search?q=샤넬', '#/type/tophandle', '#/find'];
(async () => {
  let server; let browser;
  try {
    console.log(execFileSync('node', [path.join(ROOT, 'tools/public.mjs'), OUT], { encoding: 'utf8' }).trim());
    server = http.createServer((q, r) => { const f = path.join(OUT, 'web', path.normalize(decodeURIComponent(q.url.split('?')[0]))); fs.readFile(f, (e, b) => { r.writeHead(e ? 404 : 200, { 'content-type': TYPE[path.extname(f)] || 'application/octet-stream' }); r.end(e ? '' : b); }); });
    await new Promise((r) => { server.listen(0, '127.0.0.1', r); }); const base = `http://127.0.0.1:${server.address().port}/index.html`;
    const seen = (await import(path.join(ROOT, 'web/js/reduced.js'))).RED.at.slice().sort().pop();
    browser = await chromium.launch(); const out = new Map(); const errors = []; const missing = []; const blank = []; const words = [];
    const lane = async (list) => {
      const c = await browser.newContext({ locale: 'ko-KR', timezoneId: 'Asia/Seoul', viewport: { width: 390, height: 844 } });
      await c.route((u) => u.hostname !== '127.0.0.1', (r) => { const h = new URL(r.request().url()).hostname; out.set(h, (out.get(h) || 0) + 1); r.abort(); });
      await c.clock.setFixedTime(new Date(`${seen}T12:00:00+09:00`)); // sale prices leave the app a week after they were read
      const p = await c.newPage(); let at = ''; p.on('pageerror', (e) => errors.push(`${at} ${e.message}`)); p.on('console', (m) => { if (m.type() === 'error' && !/ERR_FAILED|Failed to load/.test(m.text())) errors.push(`${at} ${m.text()}`); });
      p.on('response', (r) => { if (r.status() === 404) missing.push(`${at} ${r.url()}`); });
      for (const h of list) {
        at = h; await p.goto('about:blank'); await p.goto(base + h); await p.waitForFunction(() => document.querySelector('.view')?.innerText.length > 40, null, { timeout: 15000 }).catch(() => blank.push(h));
        await p.waitForTimeout(500); await p.evaluate(async () => { for (let i = 0; i < 4; i += 1) { scrollBy(0, 900); await new Promise((r) => { setTimeout(r, 100); }); } });
        const t = await p.evaluate(() => document.body.innerText); if (/광고 예시|배너 예시|\b예시\b|undefined|NaN/.test(t)) words.push(`${h} ${t.match(/.{0,20}(광고 예시|배너 예시|예시|undefined|NaN).{0,20}/)?.[0]}`);
        if (h === '#/') ok(await p.locator('.hnav [data-tab="looks"]').count() === 0 && await p.locator('.hnav a').count() === 7, 'no tab for pictures of people wearing the items');
        if (h === '#/sale') ok(await p.locator('.xrow').count() >= 20 && await p.locator('.xrow .b').count() >= 20 && await p.locator('.xrow .offp').count() >= 20, 'the sale screen is a list of names and prices');
        if (h === '#/p/kef-q1-meta') ok(/1월 9일까지/.test(await p.locator('.pdp-price').innerText()), 'the last day of a sale the shop named', await p.locator('.pdp-price').innerText());
        if (h === '#/info/links') ok(/허락 없이 앱에 옮기지 않아요/.test(t) && !/바로 불러와/.test(t), 'the page about links does not speak of loading the brands’ pictures');
      }
      await c.close();
    };
    await Promise.all([0, 1, 2].map((k) => lane(SCREENS.filter((_, i) => i % 3 === k))));
    const foreign = [...out].filter(([h]) => h !== 'upload.wikimedia.org'); ok(!foreign.length, `${SCREENS.length} screens ask no server of a brand or a shop (Wikimedia ${out.get('upload.wikimedia.org') || 0} times)`, foreign);
    ok(!errors.length, 'no script errors', errors.slice(0, 5).join(' | ')); ok(!missing.length, 'no missing files', missing.slice(0, 5).join(' | ')); ok(!blank.length, 'no empty screens', blank); ok(!words.length, 'no samples and no broken words', words.join(' | '));
  } finally { await browser?.close(); server?.close(); fs.rmSync(OUT, { recursive: true, force: true }); }
  console.log(bad ? `${bad} problems` : 'all passed'); process.exitCode = bad ? 1 : 0;
})();
