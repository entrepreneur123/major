// Regression checks for bugs found in review (2026-12-21): failed saves, stale rating line,
// dead-end filter reset, unknown saved ids, modal sheets, back stack, emoji counter, 44px targets,
// odd routes and Korean IME search. Usage: node tools/test/regressions.cjs [url]
const { chromium } = require('playwright');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
let pass = 0; let fail = 0;
const ok = (c, m, extra = '') => { if (c) { pass++; console.log('PASS', m, extra); } else { fail++; console.log('FAIL', m, extra); } };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Product ids come from the live catalogue, so the tests keep working as items are added or removed. pick(pref, needReviews) returns pref when it
// is listed, otherwise the first listed item (with sample reviews if asked).
async function loadIds() {
  const url = require('url').pathToFileURL(require('path').resolve(__dirname, '../../web/js/data.js')).href;
  const d = await import(url);
  const all = d.PRODUCTS.map((p) => p.id);
  const withRv = all.filter((id) => (d.SEED_COMMENTS[id] || []).length >= 2);
  const pick = (pref, needReviews = false, not = []) => {
    const pool = (needReviews ? withRv : all).filter((id) => !not.includes(id));
    return pool.includes(pref) ? pref : pool[0];
  };
  return { all, pick };
}

(async () => {
  const { pick } = await loadIds();
  const P1 = pick('chanel-classic-1112', true);
  const P2 = pick('hermes-picotin-18', false, [P1]);
  const P3 = pick('the-row-margaux-15', false, [P1, P2]);
  const browser = await chromium.launch();
  const errors = [];
  const newPage = async (init, arg) => {
    const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, hasTouch: true });
    if (init) await ctx.addInitScript(init, arg);
    const page = await ctx.newPage();
    page.on('pageerror', (e) => errors.push('pageerror: ' + e.message));
    page.on('console', (m) => { if (m.type() === 'error') errors.push('console: ' + m.text()); });
    return page;
  };
  const go = async (page, hash) => { await page.evaluate((h) => { location.hash = h; }, hash); await sleep(250); };

  const blocks = []; // independent checks, each in its own browser context, run in parallel
  // 1. failed saves keep nothing
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(`${BASE}#/p/${P3}`); await sleep(400);
    await page.evaluate(() => { window.__realSet = Storage.prototype.setItem; Storage.prototype.setItem = function () { throw new Error('QuotaExceededError'); }; });
    await page.click('[data-write]'); await sleep(450);
    await page.click('[data-own="own"]'); await page.click('[data-r="5"]');
    for (const k of ['d', 'u', 'v']) await page.click(`[data-c="${k}"][data-n="4"]`);
    await page.fill('#rv-text', '테스트 품평입니다. 저장 실패 상황을 확인해요.');
    await page.fill('#rv-nick', '테스터');
    for (let i = 0; i < 3; i++) { await page.click('[data-submit]'); await sleep(120); }
    const err = await page.textContent('.sheet [data-err]');
    ok(/저장하지 못했어요/.test(err), 'failed submit shows an error', JSON.stringify(err));
    const mine = await page.evaluate(() => document.querySelectorAll('.badge-s:not(.sample)').length);
    const sheetOpen = await page.evaluate(() => !!document.querySelector('.sheet.on'));
    ok(sheetOpen, 'sheet stays open after failed submit');
    // recover storage, submit once
    await page.evaluate(() => { Storage.prototype.setItem = window.__realSet; });
    await page.click('[data-submit]'); await sleep(500);
    const stored = await page.evaluate((id) => { const s = JSON.parse(localStorage.getItem('mn.v1')); return { n: (s.comments[id] || []).length, nick: s.nick }; }, P3);
    ok(stored.n === 1 && stored.nick === '테스터', 'after recovery exactly one review and the nickname stored', JSON.stringify(stored));
    // 2. the summary counts the review just written
    const said = await page.textContent('#reviews .rv-score .cnt'); const shown = await page.locator('#reviews .rv').count();
    ok(said === `품평 ${shown}개`, 'the rating summary matches the reviews shown', `${said} / ${shown}`);
    // wish toggle with failing storage
    await page.evaluate(() => { Storage.prototype.setItem = function () { throw new Error('Quota'); }; });
    const before = await page.getAttribute('.topbar [data-wish]', 'aria-pressed');
    await page.click('.topbar [data-wish]'); await sleep(200);
    const after = await page.getAttribute('.topbar [data-wish]', 'aria-pressed');
    const toast = await page.textContent('.toast');
    ok(before === after && /저장하지 못했어요/.test(toast), 'wish tap with failing storage changes nothing and says so', `${before}->${after} ${toast}`);
    await page.evaluate(() => { Storage.prototype.setItem = window.__realSet; });
    await page.context().close();
  });

  // 3. empty-state reset always leads somewhere; sub-category chips show counts
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE + '#/shop?c=beauty&mt=diamond'); await sleep(400);
    const zero = await page.textContent('.result-meta b');
    ok(zero === '0', 'an impossible combination gives 0', zero);
    await page.goto(BASE + '#/shop?g=M&c=bag'); await sleep(300);
    const dead = await page.evaluate(() => [...document.querySelectorAll('.chips [data-s]')].filter((b) => b.dataset.s && b.dataset.n === '0').length);
    ok(dead === 0, 'no sub-category chip leads to an empty list');
    await page.goto(BASE + '#/shop?c=beauty&mt=diamond'); await sleep(300);
    await page.click('.empty [data-reset]'); await sleep(300);
    const n = await page.textContent('.result-meta b');
    ok(+n > 0, 'empty-state reset finds items', `${n} items, ${await page.evaluate(() => location.hash)}`);
    await page.context().close();
  });

  // 4. unknown saved ids are not counted
  blocks.push(async () => {
    const page = await newPage((id) => { if (!sessionStorage.getItem('seeded')) { sessionStorage.setItem('seeded', '1'); localStorage.setItem('mn.v1', JSON.stringify({ v: 1, wish: ['removed-item', id], seen: ['gone', id], comments: { gone: [{ id: 'u1', text: '없어진 상품 품평 테스트', r: 4, crit: { d: 4, u: 4, v: 4 }, own: 'own', ts: 1e20 }] } })); } }, P2);
    await page.goto(BASE + '#/my'); await sleep(400);
    const dot = await page.textContent('[data-wishlink] .dot');
    ok(dot === '1', 'wish badge ignores unknown ids', dot);
    const stats = await page.evaluate(() => [document.querySelector('.lines a[href="#/wish"] span').textContent, document.querySelectorAll('.myrv').length, document.querySelectorAll('.rail .card').length]);
    ok(stats.join(',') === '1,0,1', 'wish count, my reviews and recent items ignore unknown ids', stats.join(','));
    await page.context().close();
  });

  // 5. sheets are modal for keyboard; Escape closes
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE + '#/shop'); await sleep(400);
    await page.click('.toolbar [data-open="filter"]'); await sleep(450);
    const inert = await page.evaluate(() => document.querySelector('.app').inert);
    ok(inert === true, 'app is inert while a sheet is open');
    let outside = 0;
    for (let i = 0; i < 80; i++) { await page.keyboard.press('Tab'); if (await page.evaluate(() => document.activeElement !== document.body && !document.activeElement.closest('.sheet'))) outside++; }
    ok(outside === 0, 'Tab never leaves the sheet', `outside=${outside}`);
    await page.keyboard.press('Escape'); await sleep(500);
    const after = await page.evaluate(() => ({ open: !!document.querySelector('.sheet'), inert: document.querySelector('.app').inert, locked: document.documentElement.classList.contains('locked') }));
    ok(!after.open && !after.inert && !after.locked, 'Escape closes, app interactive again', JSON.stringify(after));
    // stacked: confirm over nothing → fine; nickname sheet on my
    await go(page, '#/my');
    await page.click('[data-nick]'); await sleep(450);
    await page.click('.sheet [data-cancel]'); await sleep(500);
    ok(await page.evaluate(() => !document.querySelector('.app').inert), 'app interactive after cancel');
    await page.context().close();
  });

  // 6/7. back stack: deep link + in-app back, and tab switches
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(`${BASE}#/p/${P2}`); await sleep(400);
    await page.click('.topbar [data-act="back"]'); await sleep(300);
    const hash = await page.evaluate(() => location.hash);
    const r1 = await page.evaluate(() => window.__onAndroidBack());
    const r2 = await page.evaluate(() => window.__onAndroidBack());
    ok(hash === '#/' && r1 === true && r2 === false, 'deep link → back → home → back twice exits', `${hash} ${r1} ${r2}`);
    await page.context().close();
  });
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE + '#/'); await sleep(400);
    for (const t of ['cat', 'brands', 'trend', 'my', 'cat', 'brands', 'my']) { await page.click(`.tab[data-tab="${t}"]`); await sleep(200); }
    let presses = 0; let r = true;
    while (r && presses < 20) { r = await page.evaluate(() => window.__onAndroidBack()); presses++; await sleep(200); }
    ok(presses <= 3, '7 tab switches: back exits within 3 presses', `presses=${presses}`);
    // push navigation still walks back
    await page.goto(BASE + '#/'); await sleep(300);
    await page.click('.tab[data-tab="cat"]'); await sleep(250);
    await page.click('.call'); await sleep(300);
    await page.click('.card a, a.card'); await sleep(300);
    const onP = await page.evaluate(() => location.hash.startsWith('#/p/'));
    const rb = await page.evaluate(() => window.__onAndroidBack()); await sleep(300);
    const back = await page.evaluate(() => location.hash);
    ok(onP && rb && back.startsWith('#/shop'), 'product → back returns to the list', back);
    await page.context().close();
  });

  // 9. counter vs maxlength with emoji
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(`${BASE}#/p/${P2}`); await sleep(400);
    await page.click('[data-write]'); await sleep(450);
    await page.fill('#rv-text', '😀'.repeat(260));
    const c = await page.textContent('[data-count]');
    const len = await page.evaluate(() => document.querySelector('#rv-text').value.length);
    ok(c === `${len} / 500`, 'counter equals the textarea length unit', `${c} len=${len}`);
    await page.context().close();
  });

  // 10. tap targets
  blocks.push(async () => {
    const page = await newPage();
    const small = [];
    const measure = async (sel, label) => {
      const rs = await page.$$eval(sel, (els) => els.filter((e) => e.offsetParent).map((e) => { const r = e.getBoundingClientRect(); return [Math.round(r.width), Math.round(r.height)]; }));
      for (const [w, h] of rs) if (w < 44 || h < 44) small.push(`${label} ${w}x${h}`);
      return rs.length;
    };
    await page.goto(BASE + '#/shop?c=bag'); await sleep(400);
    await measure('.subtabs button', 'category word'); await measure('.chips .chip', 'type word'); await measure('.toolbar button', 'toolbar'); await measure('.card .wish', 'heart'); await measure('.tl', 'top word'); await measure('.tab', 'tab');
    await page.goto(`${BASE}#/p/${P1}`); await sleep(400);
    await measure('.fold summary', 'closed row'); await measure('.pacts a', 'button'); await measure('.more', 'more'); await measure('.rv-sort button', 'rv-sort'); await measure('.rv .acts button', 'rv-act');
    await page.goto(BASE + '#/brands'); await sleep(400);
    await measure('.sortline button', 'sortline');
    await page.goto(BASE + '#/cat'); await sleep(300);
    await measure('.cside button', 'cat side'); await measure('.crow', 'cat row');
    await page.goto(BASE + '#/'); await sleep(300);
    await measure('.gsw button', 'gender switch'); await measure('.ages button', 'age'); await measure('.words a', 'category word'); await measure('.ks a', 'house row'); await measure('.vcols a', 'mood'); await measure('.lines a', 'trend'); await measure('.morelist a', 'more list');
    ok(small.length === 0, 'controls are at least 44x44', [...new Set(small)].slice(0, 12).join(' | '));
    await page.context().close();
  });

  // 11. odd info routes and search composing
  blocks.push(async () => {
    const page = await newPage();
    for (const h of ['#/info/constructor', '#/info/__proto__', '#/info/toString']) { await page.goto(BASE + h); await sleep(250); }
    ok(await page.evaluate(() => !!document.querySelector('.empty')), 'odd info routes show the empty state');
    await page.goto(BASE + '#/search'); await sleep(400);
    await page.fill('[data-in]', '샤ㄴ'); await sleep(350);
    const txt = await page.textContent('#view');
    ok(!/결과가 없어요/.test(txt) && /샤넬|CHANEL/i.test(txt), 'composing "샤ㄴ" shows Chanel, not "no results"');
    await page.context().close();
  });

  // 12. search: everyday words, guide shortcuts, and no silent cut-off of long result lists
  blocks.push(async () => {
    const page = await newPage();
    const r = await page.goto(BASE + '#/search').then(() => page.evaluate(async () => {
      const e = await import(new URL('js/engine.js', location.href).href);
      const s = (q) => e.search(q);
      return {
        dead: ['파란 가방', '검정', '청바지', '운동화', '빨간 구두', '결혼식', '목도리', '자켓', '접시', '만년필'].filter((q) => !s(q).products.length),
        hub: s('트렌치').hubs.map((h) => h.href),
        black: s('블랙').products.length,
        cho: s('ㅅㄴ').hubs.length,
      };
    }));
    ok(r.dead.length === 0, 'everyday words find items', r.dead.join(', '));
    ok(r.hub.includes('#/type/trench'), 'search links to the matching guide', r.hub.join(' '));
    ok(r.black > 60, 'long result lists are not cut at 60', String(r.black));
    ok(r.cho === 0, 'initial-consonant search shows no unrelated shortcuts');
    await page.context().close();
  });

  await Promise.all(blocks.map((b) => b()));
  console.log(`\n${pass} passed, ${fail} failed`);
  process.exitCode = fail || errors.length ? 1 : 0;
  console.log(`ERRORS (${errors.length}):`, errors.slice(0, 10).join('\n'));
  await browser.close();
})();
