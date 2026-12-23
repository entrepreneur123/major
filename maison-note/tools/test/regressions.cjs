// Regression checks for bugs found in review (2026-12-21): failed saves, stale rating line,
// dead-end filter reset, unknown saved ids, modal sheets, back stack, emoji counter, 44px targets,
// odd routes and Korean IME search. Usage: node tools/test/regressions.cjs [url]
const { chromium } = require('playwright');
const { still } = require('./net.cjs');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
let pass = 0; let fail = 0;
const ok = (c, m, extra = '') => { if (c) { pass++; console.log('PASS', m, extra); } else { fail++; console.log('FAIL', m, extra); } };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// Product ids come from the live catalogue, so the tests keep working as items are added or removed. pick(pref) returns pref when it
// is listed, otherwise the first listed item.
async function loadIds() {
  const url = require('url').pathToFileURL(require('path').resolve(__dirname, '../../web/js/data.js')).href;
  const d = await import(url); await d.loadDetails();
  const all = d.PRODUCTS.map((p) => p.id);
  const pick = (pref, not = []) => { const pool = all.filter((id) => !not.includes(id)); return pool.includes(pref) ? pref : pool[0]; };
  return { all, pick };
}

(async () => {
  const { pick } = await loadIds();
  const P1 = pick('chanel-classic-1112');
  const P2 = pick('hermes-picotin-18', [P1]);
  const P3 = pick('the-row-margaux-15', [P1, P2]);
  const browser = await chromium.launch();
  const errors = [];
  const newPage = async (init, arg) => {
    const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, hasTouch: true, locale: 'ko-KR' });
    await still(ctx);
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
    await page.fill('#rv-text', '테스트 후기입니다. 저장 실패 상황을 확인해요.');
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
    const shown = await page.locator('#reviews .rv').count(); // one review: no average is made of it
    ok(shown === 1 && await page.locator('#reviews .rv-score').count() === 0, 'one review shows itself, not an average', `${shown}`);
    // wish toggle with failing storage
    await page.evaluate(() => { Storage.prototype.setItem = function () { throw new Error('Quota'); }; });
    const before = await page.getAttribute('.pbar [data-wish]', 'aria-pressed');
    await page.click('.pbar [data-wish]'); await sleep(200);
    const after = await page.getAttribute('.pbar [data-wish]', 'aria-pressed');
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
    ok(+n.replace(/,/g, '') > 0, 'empty-state reset finds items', `${n} items, ${await page.evaluate(() => location.hash)}`);
    await page.context().close();
  });

  // 4. unknown saved ids are not counted
  blocks.push(async () => {
    const page = await newPage((id) => { if (!sessionStorage.getItem('seeded')) { sessionStorage.setItem('seeded', '1'); localStorage.setItem('mn.v1', JSON.stringify({ v: 1, wish: ['removed-item', id], brands: ['gone-brand', 'chanel'], at: { 'removed-item': { n: 1, c: 'KRW', d: '2026-01-01' }, [id]: 'x' }, seen: ['gone', id], comments: { gone: [{ id: 'u1', text: '없어진 상품 후기 테스트', r: 4, crit: { d: 4, u: 4, v: 4 }, own: 'own', ts: 1e20 }] } })); } }, P2);
    await page.goto(BASE + '#/wish'); await sleep(400);
    const n = (s) => page.evaluate((x) => document.querySelectorAll(x).length, s);
    const dot = await page.textContent('[data-wishlink] .dot'); const items = await n('.grid .card'); const tabs = await page.evaluate(() => [...document.querySelectorAll('[data-sv]')].map((e) => e.textContent).join(','));
    ok(dot === '1' && items === 1 && tabs === '상품1,브랜드1,최근 본', 'hearts of unknown items and brands are not counted', `${dot} ${items} ${tabs}`);
    await page.click('[data-sv="brand"]'); await sleep(150); const brands = await n('.lvb'); await page.click('[data-sv="seen"]'); await sleep(150); const seen = await n('.grid .card');
    await page.goto(BASE + '#/talk?v=mine'); await sleep(400); ok(brands === 1 && seen === 1 && await n('.myrv') === 0, 'nor are unknown brands, recent items and reviews shown', `${brands} ${seen}`);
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
    // stacked: confirm over nothing → fine; nickname sheet in the settings
    await go(page, '#/settings');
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
    const page = await newPage(); await page.addInitScript(() => { window.NativeBridge = { postMessage() {} }; }); // as in the Android shell
    await page.goto(BASE + '#/'); await sleep(400);
    for (const t of ['cat', 'brands', 'talk', 'wish', 'cat', 'brands', 'wish']) { await page.click(`.tab[data-tab="${t}"]`); await sleep(200); }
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
      const rs = await page.$$eval(sel, (els) => els.filter((e) => e.offsetParent).map((e) => { const r = e.getBoundingClientRect(); const c = getComputedStyle(e, '::after'); const more = (a, b) => (c.position === 'absolute' && c.content !== 'none' ? Math.max(0, -parseFloat(c[a]) || 0) + Math.max(0, -parseFloat(c[b]) || 0) : 0); // a small control may have a larger area to touch
        return [Math.round(r.width + more('left', 'right')), Math.round(r.height + more('top', 'bottom'))]; }));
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
    await measure('.gsw button', 'gender switch'); await measure('.ages button', 'age'); await measure('.chips .chip', 'mood and level'); await measure('.minis a', 'trend'); await measure('.sfield', 'search field'); await measure('.cats a', 'category'); await measure('.hues a', 'colour'); await measure('.morelist a', 'more list');
    ok(small.length === 0, 'controls are at least 44x44', [...new Set(small)].slice(0, 12).join(' | '));
    await page.context().close();
  });

  // 11. odd info routes and search composing
  blocks.push(async () => {
    const page = await newPage();
    for (const h of ['#/info/constructor', '#/info/__proto__', '#/info/toString']) { await page.goto(BASE + h); await page.waitForSelector('.empty', { timeout: 8000 }).catch(() => {}); }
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
      await (await import(new URL('js/data.js', location.href).href)).loadDetails();
      const e = await import(new URL('js/engine.js', location.href).href);
      const s = (q) => e.search(q);
      return {
        dead: ['파란 가방', '검정', '청바지', '운동화', '빨간 구두', '결혼식', '목도리', '자켓', '접시', '만년필', '검은색 구두', '베이지색 코트', '샤넬 5번', '오토바이'].filter((q) => !s(q).products.length),
        hub: s('트렌치').hubs.map((h) => h.href),
        black: s('블랙').products.length,
        first: [['와인', 'wine'], ['위스키', 'whisky'], ['카메라', 'cam'], ['술', '', 'drink'], ['자동차', '', 'car'], ['ring', '', 'jewelry'], ['코트', 'coat'], ['지갑', 'wallet']].filter(([q, sub, c]) => { const p = s(q).products[0]; return sub ? p?.s !== sub : p?.c !== c; }).map(([q]) => `${q}: ${s(q).products[0]?.id}`),
        cho: s('ㅅㄴ').hubs.length,
        typo: [['샤넬가방', '샤넬 가방'], ['까르티에', '까르띠에'], ['로렉스', '롤렉스'], ['루이뷔통', '루이 비통'], ['gucchi', '구찌'], ['몽클레르패딩', '몽클레르 패딩']].filter(([q, want]) => s(q).fix !== want || !s(q).products.length).map(([q]) => `${q} -> ${s(q).fix}`),
        junk: ['qwerty', '아무말', 'ㅁㄴㅇㄹㅁㄴ'].filter((q) => s(q).fix),
      };
    }));
    ok(r.dead.length === 0, 'everyday words find items', r.dead.join(', '));
    ok(r.hub.includes('#/type/trench'), 'search links to the matching guide', r.hub.join(' '));
    ok(r.first.length === 0, 'a word that names a type brings that type first', r.first.join(', '));
    ok(r.black > 60, 'long result lists are not cut at 60', String(r.black));
    ok(r.typo.length === 0, 'a brand spelled another way, or joined to the next word, is still found', r.typo.join(', '));
    ok(r.junk.length === 0, 'nonsense is not turned into a brand', r.junk.join(', '));
    ok(r.cho === 0, 'initial-consonant search shows no unrelated shortcuts');
    await page.context().close();
  });

  // 13. the long texts come in a second file: an early tap waits for them, a later one wins, a failure is said
  blocks.push(async () => {
    const page = await newPage();
    await page.route('**/js/details.js', async (r) => { await new Promise((x) => setTimeout(x, 900)); await r.continue(); });
    await page.goto(BASE); await page.waitForSelector('.hero');
    await page.evaluate((id) => { location.hash = `#/p/${id}`; }, P3);
    await page.waitForSelector('.pd', { timeout: 6000 }).catch(() => {});
    const first = await page.evaluate(() => ({ note: document.querySelector('.tip')?.textContent || '', bad: /undefined/.test(document.body.innerText) }));
    ok(first.note.length > 5 && !first.bad, 'an item opened before its texts have arrived shows them when they do', JSON.stringify(first));
    await page.context().close();
    const p2 = await newPage();
    await p2.route('**/js/details.js', async (r) => { await new Promise((x) => setTimeout(x, 900)); await r.continue(); });
    await p2.goto(BASE); await p2.waitForSelector('.hero');
    await p2.evaluate((id) => { location.hash = `#/p/${id}`; setTimeout(() => { location.hash = '#/brands'; }, 80); }, P3);
    await p2.waitForTimeout(2600);
    ok(await p2.evaluate(() => location.hash === '#/brands' && Boolean(document.querySelector('.blist'))), 'the last screen asked for is the one shown');
    await p2.context().close();
  });

  // 14. wish list: full means full, removing can be undone, and the focus stays in the list
  blocks.push(async () => {
    const ids = await (async () => { const d = await import(require('url').pathToFileURL(require('path').resolve(__dirname, '../../web/js/data.js')).href); return d.PRODUCTS.map((p) => p.id); })();
    const page = await newPage();
    await page.goto(BASE);
    await page.evaluate((list) => localStorage.setItem('mn.v1', JSON.stringify({ v: 1, wish: list })), ids.slice(0, 300));
    await page.goto('about:blank'); await page.goto(BASE + `#/p/${ids[310]}`);
    await page.waitForSelector('[data-wish]'); await page.click('.pbar [data-wish]');
    const full = await page.evaluate(() => ({ n: JSON.parse(localStorage.getItem('mn.v1')).wish.length, t: document.querySelector('.toast').textContent, on: document.querySelector('.pbar [data-wish]').classList.contains('on') }));
    ok(full.n === 300 && /300/.test(full.t) && !full.on, 'a full wish list says so and drops nothing', JSON.stringify(full));
    await page.evaluate(() => { location.hash = '#/wish'; });
    await page.waitForSelector('.grid [data-wish]');
    await page.focus('.grid [data-wish]'); await page.keyboard.press('Enter');
    await page.waitForSelector('.toast.on button');
    const gone = await page.evaluate(() => ({ n: JSON.parse(localStorage.getItem('mn.v1')).wish.length, f: document.activeElement !== document.body }));
    await page.click('.toast button');
    const back = await page.evaluate(() => JSON.parse(localStorage.getItem('mn.v1')).wish.length);
    ok(gone.n === 299 && back === 300, 'a removed item can be brought back', `${gone.n} ${back}`);
    ok(gone.f, 'the focus stays on the page after an item leaves the list');
    await page.context().close();
  });

  // 15. reviews: what is refused, what is not, and changing one that is saved
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE + `#/p/${P3}`); await page.waitForSelector('[data-write]');
    const write = async (text) => {
      await page.click('[data-write]'); await page.waitForSelector('.sheet [data-submit]');
      await page.click('[data-own="own"]'); await page.click('[data-r="4"]');
      for (const k of ['d', 'u', 'v']) await page.click(`[data-c="${k}"][data-n="4"]`);
      await page.fill('#rv-text', text); if (await page.$('#rv-nick')) await page.fill('#rv-nick', '테스트');
      await page.click('[data-submit]'); await page.waitForTimeout(350);
      const err = await page.evaluate(() => document.querySelector('[data-err]')?.textContent || '');
      if (err) { await page.click('[data-cancel]'); await page.waitForTimeout(400); }
      return err;
    };
    const bad = []; for (const t of ['정품 새상품 팝니다 200만원', '연락은 example.shop 으로 주세요', '이런 씨발 같은 가방이네요', '010-1234-5678 로 연락 주세요']) if (!await write(t)) bad.push(t);
    ok(bad.length === 0, 'links, phone numbers, sales posts and swear words are refused', bad.join(' / '));
    const good = await write('도시발전 전시 보러 갈 때 들었어요. 매장에서만 판매 중이에요.');
    ok(!good, 'an ordinary sentence is not refused', good);
    await page.click('[data-edit]'); await page.waitForSelector('#rv-text');
    await page.fill('#rv-text', '한 달 들어 보니 어깨끈이 편해요.'); await page.click('[data-submit]'); await page.waitForTimeout(400);
    const list = await page.evaluate(() => Object.values(JSON.parse(localStorage.getItem('mn.v1')).comments)[0].map((c) => c.text));
    ok(list.length === 1 && list[0].startsWith('한 달'), 'a saved review can be changed in place', JSON.stringify(list));
    await page.context().close();
  });

  // 16. nothing sticks out sideways, also with every row at the bottom of a guide opened
  blocks.push(async () => {
    const page = await newPage(); const wide = [];
    for (const h of ['#/g/material/lambskin', '#/g/age/30e', '#/type/trench', '#/b/jean-paul-gaultier/about', `#/p/${P3}`]) {
      await page.goto('about:blank'); await page.goto(BASE + h); await page.waitForSelector('details.fold');
      const w = await page.evaluate(() => { document.querySelectorAll('details.fold').forEach((d) => { d.open = true; }); return document.documentElement.scrollWidth - window.innerWidth; });
      if (w > 0) wide.push(`${h} +${w}`);
    }
    ok(wide.length === 0, 'opened rows stay inside the screen', wide.join(', '));
    await page.goto('about:blank'); await page.goto(BASE + '#/b/jean-paul-gaultier/about'); await page.waitForSelector('details.fold');
    const opened = await page.evaluate(() => new Promise((done) => { window.open = (u) => { done(u); return null; }; document.querySelectorAll('details.fold').forEach((d) => { d.open = true; }); const a = [...document.querySelectorAll('.facts a[data-ext]')].pop(); if (a) a.click(); setTimeout(() => done(''), 500); }));
    ok(/^https:\/\/.+\/$/.test(opened), 'an official address without a path opens', opened);
    await page.context().close();
  });

  // 17. a line about a model ("에그 체어") never carries another model's picture ("스완 체어")
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE);
    const r = await page.evaluate(async () => {
      const e = await import(new URL('js/engine.js', location.href).href);
      const id = (b, s, t) => e.sigItem(b, { s, t })?.id || null;
      return [
        [id('fritz-hansen', 'furniture', '에그 체어'), 'fritz-hansen-egg-chair'],
        [id('fritz-hansen', 'furniture', '없는 모델 체어'), null],
        [id('tods', 'loafer', '스웨이드 로퍼')?.startsWith('tods-'), true],
      ].filter(([got, want]) => got !== want).map((x) => x.join(' != '));
    });
    ok(r.length === 0, 'brand lines show the model they name, or no picture', r.join(', '));
    await page.context().close();
  });

  // 18. "크로스백으로", "샌들로", "코트로": the particle follows the last syllable
  blocks.push(async () => {
    const page = await newPage();
    const wrong = [];
    for (const [hash, want] of [['#/type/crossbody', '크로스백으로 유명한'], ['#/type/sandals', '샌들로 유명한'], ['#/type/coat', '코트로 유명한'], ['#/cat?v=bag', '가방으로 알려진']]) {
      await page.goto(`${BASE}${hash}`); await page.waitForSelector('.view h3, .view h2');
      await page.waitForFunction((w) => document.body.innerText.includes(w), want, { timeout: 4000 }).catch(() => wrong.push(want));
    }
    ok(!wrong.length, 'particle after a type or category name is right', wrong.join(', '));
    await page.context().close();
  });

  // 19. brand page: a tab chosen far down the page starts its list at the top, under the fixed bars; the address reopens it
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE + '#/b/prada'); await page.waitForSelector('.bgrp .card, .bgrp .xrow');
    await page.evaluate(() => window.scrollTo(0, 2600)); await page.waitForTimeout(250);
    await page.click('[data-bc="clothing"]'); await page.waitForTimeout(300);
    const at = await page.evaluate(() => ({ top: Math.round(document.querySelector('[data-res]').getBoundingClientRect().top), bar: Math.round(document.querySelector('[data-tabs]').getBoundingClientRect().bottom), on: document.querySelector('[data-bc].on').textContent }));
    ok(Math.abs(at.top - at.bar) <= 2 && at.on.startsWith('의류'), 'a brand tab chosen far down starts at its first item', JSON.stringify(at));
    await page.goto('about:blank'); await page.goto(BASE + '#/b/prada?c=clothing&s=nope'); await page.waitForSelector('.bgrp .card, .bgrp .xrow');
    const n = await page.evaluate(() => [document.querySelectorAll('.bgrp .card, .bgrp .xrow').length, Number(document.querySelector('[data-bc="clothing"] .n').textContent)]);
    ok(n[0] >= Math.min(24, n[1]) && n[0] <= n[1], 'an unknown garment type in the address shows the whole category', n.join('/'));
    await page.context().close();
  });

  // 20. every kind of text is set in the bundled typeface
  blocks.push(async () => {
    const page = await newPage();
    await page.goto(BASE); await page.waitForSelector('.hero');
    const r = await page.evaluate(async () => {
      await document.fonts.ready;
      const fam = (sel) => getComputedStyle(document.querySelector(sel)).fontFamily.split(',')[0].replace(/["']/g, '');
      const want = ['body', '.h2', '.hero b', '.sfield', '.minis b', '.chip', '.card'];
      const bad = want.filter((s) => fam(s) !== 'MN Sans').map((s) => `${s}: ${fam(s)}`);
      const failed = [...document.fonts].filter((f) => f.status === 'error').map((f) => f.family);
      return [...bad, ...failed];
    });
    ok(r.length === 0, 'every text uses the bundled typeface', r.join(', '));
    await page.context().close();
  });

  // `regressions.cjs <url> 1/2` runs every second block, so that two runs side by side cover all of them.
  const [part, parts] = (process.argv[3] || '1/1').split('/').map(Number);
  await Promise.all(blocks.filter((_, i) => i % parts === part - 1).map((b) => b().catch((e) => ok(false, 'a block stopped', String(e.message).split('\n').slice(0, 4).join(' ')))));
  console.log(`\n${pass} passed, ${fail} failed`);
  process.exitCode = fail || errors.length ? 1 : 0;
  console.log(`ERRORS (${errors.length}):`, errors.slice(0, 10).join('\n'));
  await browser.close();
})();
