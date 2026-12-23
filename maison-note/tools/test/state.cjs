// Things that must survive: other tabs, going back, reloads, unfinished texts, the focus, other languages.
// Usage: node tools/test/state.cjs [url]
const { chromium } = require('playwright');
const { still } = require('./net.cjs');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
let pass = 0; let fail = 0; const errors = [];
const ok = (c, name, info = '') => { if (c) { pass += 1; console.log(`ok   ${name}`); } else { fail += 1; console.log(`FAIL ${name} ${info}`); } };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
(async () => {
  const browser = await chromium.launch();
  const context = async (opt = {}) => still(await browser.newContext({ viewport: { width: 390, height: 844 }, locale: 'ko-KR', ...opt }));
  const open = async (hash, ctx) => {
    const page = await ctx.newPage();
    page.on('pageerror', (e) => errors.push(`pageerror ${hash} ${e.message}`)); page.on('console', (m) => m.type() === 'error' && errors.push(`console ${hash} ${m.text()}`));
    page.setDefaultTimeout(8000); page.setDefaultNavigationTimeout(25000); await page.goto(BASE + hash); await page.waitForSelector('.view', { timeout: 25000 }); await sleep(450); return page;
  };
  const saved = (page) => page.evaluate(() => JSON.parse(localStorage.getItem('mn.v1') || '{}'));
  const go = async (page, hash) => { await page.evaluate((h) => { const a = document.createElement('a'); a.href = h; document.querySelector('.view').append(a); a.click(); }, hash); await sleep(350); };
  const blocks = [
    async () => { // two tabs
      const c = await context(); const a = await open('#/talk/q-first-bag', c); const b = await open('#/p/hermes-kelly', c);
      await a.click('[data-vote][data-i="1"]'); await sleep(150); await b.click('.pbar [data-wish]'); await sleep(150); await a.click('[data-vote][data-i="2"]'); await sleep(150);
      const s = await saved(a); ok(s.votes?.['q-first-bag'] === 2 && s.wish?.[0] === 'hermes-kelly', 'two tabs keep what the other one saved', JSON.stringify([s.votes, s.wish]));
      ok(/1/.test(await a.locator('[data-wishlink]:visible').first().innerText().catch(() => '')) || await a.locator('[data-wishlink]').first().evaluate((e) => /1/.test(e.textContent)), 'the other tab shows the new count');
    },
    async () => { // the same words in filters and in the search, in every language
      for (const [loc, q] of [['ja-JP', 'バッグ'], ['zh-CN', '包袋'], ['en-US', 'black bag']]) {
        const p = await open('#/', await context({ locale: loc }));
        const [n, m] = await p.evaluate(async (w) => { const E = await import(new URL('js/engine.js', location.href)); const D = await import(new URL('js/data.js', location.href)); await D.loadDetails(); return [E.search(w, 9999).products.length, E.filterProducts(E.filterFrom({ q: w })).length]; }, q);
        ok(n > 20 && m >= n * 0.9, `${loc}: the filter page finds what the search finds`, `${n} ${m}`);
      }
    },
    async () => { // phones without :has()
      const c = await context(); const p = await open('#/p/hermes-kelly', c);
      const css = await p.evaluate(() => [...document.styleSheets].flatMap((s) => [...s.cssRules]).filter((r) => /:has\(/.test(r.selectorText || '')).map((r) => r.selectorText));
      ok(css.length === 0, 'no bare :has() in the styles', css.join());
      await p.goto(`${BASE}#/talk?v=vote`); await sleep(400); await p.evaluate(() => window.scrollTo(0, 3000)); await sleep(500);
      const [f, t] = [await p.locator('.fab').boundingBox(), await p.locator('#totop').boundingBox()];
      ok(t.y + t.height <= f.y || t.x + t.width <= f.x, 'the way up does not cover the write button', JSON.stringify([f, t]));
    },
    async () => { // texts that change in place, in another language
      const p = await open('#/talk/q-first-bag', await context({ locale: 'en-US' }));
      await p.fill('#rp-x', '레플리카'); await p.click('.rpf .btn'); await sleep(200); ok(await p.locator('.rpf [data-err]').isVisible() && (await p.locator('.rpf [data-err]').innerText()).length > 5, 'a refusal is always visible');
      await p.fill('#rp-x', 'call 010-1234-5678'); await p.click('.rpf .btn'); await sleep(200); const t = await p.locator('.rpf [data-err]').innerText(); ok(t.length > 5 && !/[가-힣]/.test(t), 'the next one is in English', t);
      await go(p, '#/p/hermes-kelly'); const h = p.locator('.pbar [data-wish]'); const before = await h.getAttribute('aria-label'); await h.click(); await sleep(200); const after = await h.getAttribute('aria-label');
      ok(before !== after && !/[가-힣]/.test(before + after), 'the heart says what it does now', `${before} | ${after}`);
      const old = await p.evaluate(async () => { const D = await import(new URL('js/data.js', location.href)); const c = await import(new URL('js/comp.js', location.href)); return D.PRODUCTS.filter((x) => x.pAt && c.oldPrice?.(x)).slice(0, 5).map((x) => x.id); });
      for (const id of old.length ? old : ['rolex-submariner']) { await go(p, `#/p/${id}`); const s = await p.evaluate(() => [...document.querySelectorAll('.fold .rp')].map((f) => ({ k: Boolean(f.closest('.ko-only') || f.querySelector('.ko-only')), t: f.textContent })).find((f) => /90 days/.test(f.t))); ok(s && !s.k && !/[가-힣]/.test(s.t), `old price of ${id} is explained in English`, JSON.stringify(s)); }
    },
    async () => { // going back
      const p = await open('#/price', await context()); await p.click('[data-all]'); await sleep(200); const n = await p.locator('.pm').count();
      const row = p.locator('.pm').nth(n - 6); await row.scrollIntoViewIfNeeded(); await sleep(150); const y = await p.evaluate(() => scrollY); await row.click(); await sleep(450); await p.goBack(); await sleep(450);
      ok(await p.locator('.pm').count() === n && Math.abs(await p.evaluate(() => scrollY) - y) < 4, 'the full price map comes back where it was', `${n} ${await p.locator('.pm').count()} ${y} ${await p.evaluate(() => scrollY)}`);
      const q = await open('#/b/bottega-veneta', await context()); for (let i = 0; i < 8; i += 1) { await q.evaluate(() => window.scrollBy(0, 1000)); await sleep(80); }
      const at = await q.evaluate(() => { const c = [...document.querySelectorAll('.card')].find((e) => e.getBoundingClientRect().top > 60); return [c.querySelector('a[href]')?.getAttribute('href') || c.getAttribute('href'), Math.round(c.getBoundingClientRect().top), scrollY]; });
      await go(q, '#/p/hermes-kelly'); await q.goBack(); await sleep(500);
      const top = await q.evaluate((h) => { const c = [...document.querySelectorAll('.card')].find((e) => (e.querySelector('a[href]')?.getAttribute('href') || e.getAttribute('href')) === h); return c ? Math.round(c.getBoundingClientRect().top) : null; }, at[0]);
      ok(top !== null && Math.abs(top - at[1]) < 8, 'a brand page comes back at the same item', JSON.stringify([at, top]));
    },
    async () => { // the back button of the app
      const p = await open('#/', await context()); await go(p, '#/p/hermes-kelly'); await go(p, '#/p/hermes-birkin'); await go(p, '#/b/hermes'); await p.goBack(); await sleep(350); await p.goForward(); await sleep(350);
      await p.click('[data-act="back"]'); await sleep(350); ok(p.url().endsWith('#/p/hermes-birkin'), 'back after back and forward', p.url());
      await p.reload(); await p.waitForSelector('.view'); await sleep(400); await p.click('[data-act="back"]'); await sleep(350); ok(p.url().endsWith('#/p/hermes-kelly'), 'back after a reload', p.url());
      await p.click('[data-act="back"]'); await sleep(350); ok(p.url().endsWith('#/'), 'and home at the end', p.url());
      await p.goto(`${BASE}#/brands`); await sleep(400); await p.click('.tab[data-tab="talk"]'); await sleep(300); await p.goBack(); await sleep(350); ok(p.url().endsWith('#/brands'), 'in a browser a tab is a page to go back from', p.url());
      const [np] = await Promise.all([p.context().waitForEvent('page'), p.locator('.brow a[href^="#/b/"], a[href^="#/b/"]').first().click({ modifiers: ['Control'] })]); ok(p.url().endsWith('#/brands') && /#\/b\//.test(np.url() || (await np.waitForLoadState(), np.url())), 'Ctrl+click opens a new tab', `${p.url()} ${np.url()}`);
    },
    async () => { // unfinished texts
      const p = await open('#/p/hermes-kelly', await context()); await p.click('[data-ask]'); await sleep(400); await p.fill('#pw-t', '켈리 질문'); await p.keyboard.press('Escape'); await sleep(400);
      await go(p, '#/p/rolex-submariner'); await p.waitForFunction(() => /서브마리너/.test(document.title)); await p.click('[data-ask]'); await sleep(400); ok((await p.inputValue('#pw-t')) === '' && /서브마리너/.test(await p.locator('[data-pick]').innerText()), 'another item starts with an empty post'); await p.keyboard.press('Escape'); await sleep(400);
      await go(p, '#/p/hermes-kelly'); await p.click('[data-ask]'); await sleep(400); ok((await p.inputValue('#pw-t')) === '켈리 질문', 'the unfinished post about the first item is still there');
      await p.click('.sheet [data-board="free"], .sheet [data-board]'); await p.fill('#pw-x', '출근용으로 어떤 크기가 좋을까요'); await p.click('.sheet [data-save]'); await sleep(400); await p.fill('#tk-nick', '시험이'); await p.click('[data-ok]'); await sleep(700);
      await p.click('[data-edit]'); await sleep(400); await p.fill('#pw-x', '출근용으로 25와 28 중 무엇이 좋을까요'); await p.keyboard.press('Escape'); await sleep(400); await p.click('[data-edit]'); await sleep(400);
      ok(/25와 28/.test(await p.inputValue('#pw-x')), 'an unfinished change is kept after Esc'); await p.click('[data-cancel]'); await sleep(400); await p.click('[data-edit]'); await sleep(400); ok(/어떤 크기/.test(await p.inputValue('#pw-x')), '취소 gives the change up');
    },
    async () => { // nicknames in the review sheet
      const p = await open('#/p/hermes-kelly', await context()); await p.locator('[data-rv] [data-write], .rv [data-write], [data-write]').first().click(); await sleep(400);
      await p.click('[data-own="want"]'); await p.click('[data-r="4"]'); for (const k of ['d', 'u', 'v']) await p.click(`[data-c="${k}"][data-n="4"]`); await p.fill('#rv-text', '매장에서 봤는데 생각보다 가벼웠어요'); await p.fill('#rv-nick', '운영자'); await p.click('[data-submit]'); await sleep(150);
      ok(/운영자/.test(await p.locator('.sheet [data-err]').innerText()) && !(await saved(p)).nick, 'a staff nickname is refused in reviews too');
    },
    async () => { // the keyboard stays where it was
      for (const [h, sel] of [['#/talk', '[data-seg] [data-v="vote"]'], ['#/talk?v=post', '[data-b]:nth-child(2)'], ['#/price', '[data-c="watch"]'], ['#/price', '[data-s]:nth-child(2)'], ['#/b/hermes', '[data-bc]:nth-child(2)'], ['#/brands', '[data-bsort]:not(.on)'], ['#/index', '[data-ic]:nth-child(3)'], ['#/trend', '[data-tv]:nth-child(2)']]) {
        const p = await open(h, await context()); const el = p.locator(sel).first(); const mark = await el.evaluate((e) => { e.focus(); return e.textContent; }); await p.keyboard.press('Enter'); await sleep(250);
        const now = await p.evaluate(() => `${document.activeElement.tagName} ${document.activeElement.textContent.slice(0, 40)}`); ok(now === `BUTTON ${mark}`, `${h}: the focus stays on ${mark.trim()}`, now); await p.close();
      }
      const p = await open('#/talk', await context()); await p.click('[data-write]'); await sleep(400); await p.fill('#pw-p', '켈리'); await sleep(200); await p.locator('[data-found] [data-p]').first().focus(); await p.keyboard.press(' '); await sleep(150); ok(await p.locator('[data-unpick]').count() === 1, 'the space bar chooses an item');
    },
    async () => { // Korean particles and the day of the vote
      const p = await open('#/b/rolex/about', await context()); const t = await p.locator('.view').innerText(); ok(/시계를 가격순으로/.test(t), 'the right particle after 시계', t.match(/.{6}가격순으로/)?.[0]);
      const c = await context({ timezoneId: 'Asia/Seoul' }); const d = await c.newPage(); await d.clock.install({ time: new Date('2026-12-22T14:50:00Z') }); await d.goto(`${BASE}#/talk`); await d.waitForSelector('.tday', { timeout: 25000 }); const a = await d.locator('.tday h2').innerText();
      await d.clock.setFixedTime(new Date('2026-12-22T15:10:00Z')); await d.reload(); await d.waitForSelector('.tday', { timeout: 25000 }); const b = await d.locator('.tday h2').innerText(); ok(a !== b, 'the vote of the day changes at midnight', `${a} | ${b}`);
    },
  ];
  await Promise.all(blocks.map((b, i) => b().catch((e) => ok(false, `block ${i + 1} stopped`, String(e.message).split('\n').slice(0, 4).join(' ')))));
  console.log(`\n${pass} passed, ${fail} failed`); console.log(`ERRORS (${errors.length}):`, errors.slice(0, 8).join('\n'));
  process.exitCode = fail || errors.length ? 1 : 0; await browser.close();
})();
