// Smoke test for the MAISON NOTE web app: every route, key interactions, console/page errors.
const { chromium } = require('playwright');
const { still } = require('./net.cjs');
const fs = require('fs');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
const OUT = process.argv[3] || require('path').join(require('os').tmpdir(), 'maison-note-shots');
fs.mkdirSync(OUT, { recursive: true });

// Product ids come from the live catalogue, so the tests keep working as items are added or removed. pick(pref) returns pref when it
// is listed, otherwise the first listed item.
async function loadIds() {
  const url = require('url').pathToFileURL(require('path').resolve(__dirname, '../../web/js/data.js')).href;
  const d = await import(url); await d.loadDetails();
  const all = d.PRODUCTS.map((p) => p.id);
  const pick = (pref, not = []) => { const pool = all.filter((id) => !not.includes(id)); return pool.includes(pref) ? pref : pool[0]; };
  const e = await import(url.replace(/data\.js$/, 'engine.js'));
  const deadSuggest = d.SEARCH_SUGGEST.filter((q) => { const r = e.search(q); return !r.products.length && !r.brands.length; });
  return { all, pick, nBrands: d.BRANDS.length, nJewelry: d.PRODUCTS.filter((p) => p.c === 'jewelry').length, deadSuggest };
}

(async () => {
  const { pick, nBrands, nJewelry, deadSuggest } = await loadIds();
  const P1 = pick('chanel-classic-1112');
  const P2 = pick('hermes-picotin-18', [P1]);
  const P3 = pick('the-row-margaux-15', [P1, P2]);
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, locale: 'ko-KR', hasTouch: true, isMobile: true });
  await still(ctx);
  const page = await ctx.newPage();
  page.setDefaultTimeout(5000); // a missing element should fail fast
  const errors = [];
  page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') errors.push(`[console.${m.type()}] ${m.text()}`); });
  page.on('pageerror', (e) => errors.push(`[pageerror] ${e.message}`));
  page.on('requestfailed', (r) => errors.push(`[requestfailed] ${r.url()} ${r.failure()?.errorText}`));
  page.on('response', (r) => { if (r.status() >= 400) errors.push(`[http ${r.status()}] ${r.url()}`); });

  const results = [];
  const check = (name, cond, extra = '') => { results.push(`${cond ? 'PASS' : 'FAIL'} ${name}${extra ? ` — ${extra}` : ''}`); };
  check('every search suggestion finds something', !deadSuggest.length, deadSuggest.join(', '));
  const shot = async (name, full = false) => page.screenshot({ path: `${OUT}/${name}.png`, fullPage: full });
  const go = async (hash) => { await page.evaluate((h) => { location.hash = h; }, hash); await page.waitForTimeout(250); };
  const text = (sel) => page.locator(sel).first().innerText();

  const wishDot = async () => { const h = await page.evaluate(() => location.hash); await go('#/wish'); const t = await text('[data-sv=""] .n').catch(() => ''); await go(h); return t; };

  await page.goto(BASE);
  await page.waitForSelector('.view');
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(400);
  check('home renders', await page.locator('.hero').count() === 1 && await page.locator('.hero .pl').first().isVisible());
  check('home: ages, moods, categories, brands', await page.evaluate(() => document.querySelectorAll('[data-age]').length === 7 && document.querySelectorAll('.chips.wrap a[href^="#/g/mood/"]').length >= 6 && document.querySelectorAll('.cats a').length >= 7 && document.querySelectorAll('[data-hlp] .wall a, [data-hlp] a').length === 12));
  { const b4 = await page.locator('[data-hlp]').innerHTML(); await page.click('[data-hl="high"]'); check('home: brands by level', b4 !== await page.locator('[data-hlp]').innerHTML() && await page.locator('[data-hlp] .wall a').count() === 12); }
  { const b4 = await page.locator('[data-agepane]').innerHTML(); await page.click('[data-age="50"]'); check('home age tab changes the rail', b4 !== await page.locator('[data-agepane]').innerHTML()); }
  check('fonts loaded', await page.evaluate(() => [...document.fonts].filter((f) => f.status === 'loaded').map((f) => `${f.family} ${f.weight}`).join(', ')).then((s) => (results.push(`INFO fonts: ${s}`), ['MN Sans 400', 'MN Sans 500', 'MN Sans 600'].every((n) => s.includes(n)))));
  await shot('01_home');
  await shot('01_home_full', true);

  // shop + filter
  await go('#/shop?c=bag');
  check('shop bag grid', await page.locator('.grid .card').count() > 0, `${await page.locator('.grid .card').count()} cards`);
  await shot('02_shop');
  await page.click('.toolbar [data-open="filter"]');
  await page.waitForTimeout(400);
  await page.click('.sheet [data-dimtab="lv"]');
  check('filter sheet open', await page.locator('.sheet.on').count() === 1);
  const lvPick = await page.getAttribute('.sheet .fopt[data-k="lv"]:not([disabled])', 'data-v');
  await page.click(`.sheet .fopt[data-k="lv"][data-v="${lvPick}"]`);
  await page.waitForTimeout(100);
  const applyText = await text('.sheet [data-apply]');
  check('filter apply label shows count', /개 상품 보기/.test(applyText), applyText);
  await shot('03_filter');
  await page.click('.sheet [data-apply]');
  await page.waitForTimeout(500);
  check(`url has lv=${lvPick}`, (await page.evaluate(() => location.hash)).includes(`lv=${lvPick}`), await page.evaluate(() => location.hash));
  check('active chip shown', await page.locator('.chip.x').count() >= 1);
  await page.click('[data-open="sort"]');
  await page.waitForTimeout(350);
  await page.click('.sheet [data-sort="priceAsc"]');
  await page.waitForTimeout(450);
  // cards show the price of today (the sale price when there is one) or only a band, so compare the prices behind them
  const prices = await page.evaluate(async () => { const { PROD, costs } = await import(new URL('js/engine.js', location.href).href); return [...document.querySelectorAll('.grid .card > a')].map((a) => costs(PROD.get(a.getAttribute('href').slice(4)))); });
  check('sorted by price asc', prices.length > 5 && prices.every((v, i) => !i || prices[i - 1] <= v), prices.slice(0, 6).join(','));
  await go('#/shop');
  const n0 = await page.locator('.card').count();
  await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight)); await page.waitForTimeout(250);
  check('long list loads more on scroll', n0 === 24 && await page.locator('.card').count() > n0, `${n0} -> ${await page.locator('.card').count()}`);
  await page.click('[data-vm]'); await page.waitForTimeout(150);
  check('list view', await page.locator('.lrow').count() === 24);
  await page.click('[data-vm]');
  await go('#/cat?v=mood');
  check('category browser: moods', await page.locator('.crow').count() >= 6, `${await page.locator('.crow').count()}`);
  await page.click('.cside [data-v="shoes"]'); await page.waitForTimeout(100);
  check('category browser switches', (await page.evaluate(() => location.hash)) === '#/cat?v=shoes' && await page.locator('.ctiles a').count() > 5);
  await go('#/trend');
  check('trend cards with sources', await page.locator('.tcard').count() >= 10, `${await page.locator('.tcard').count()}`);
  if (await page.locator('.tcard').count()) await page.click('.tcard');
  await page.waitForTimeout(250);
  check('trend page cites sources', await page.locator('.srcs a[data-ext]').count() >= 1 && !(await page.locator('.srcs').isVisible()), await text('.ghead .h1').catch(() => 'no trend page'));
  const estPid = await page.evaluate(async () => { const { PRODUCTS } = await import(new URL('js/data.js', location.href).href); return PRODUCTS.find((p) => !p.pAt && p.gp).id; });
  await go(`#/p/${estPid}`);
  check('an unchecked price is called unchecked, with a wide range in small print', /^가격 미확인\s*(참고 범위 약 \S+–\S+ 원|이 브랜드 .+ 정가 \S+–\S+ 원)$/.test((await text('.pdp-price')).trim()) && !/₩/.test(await text('.pdp-price')), await text('.pdp-price'));

  // product page
  await go(`#/p/${P1}`);
  await page.waitForTimeout(200);
  check('pdp title', (await text('.pdp-head h1')).length > 0, await text('.pdp-head h1'));
  check('pdp editor note', (await text('.editor p')).length > 20 && (await text('.editor b')).length > 5);
  check('pdp: details start closed', await page.locator('.fold[open]').count() === 0 && await page.locator('.fold').count() >= 4 && !(await page.locator('.fact').first().isVisible()), `${await page.locator('.fold').count()} rows`);
  const facts = page.locator('.fold', { has: page.locator('.fact') }).first().locator('summary'); await facts.click(); check('pdp: a closed row opens', await page.locator('.fact').first().isVisible()); await facts.click();
  check('pdp facts rows', await page.locator('.fact').count() >= 10, `${await page.locator('.fact').count()}`);
  check('pdp: basic facts in view, no sample reviews', await page.locator('.keys > div').count() >= 4 && await page.locator('.rv').count() === 0);
  await shot('04_pdp');
  await shot('04_pdp_full', true);
  // wish from topbar
  await page.click('.pbar [data-wish]');
  await page.waitForTimeout(150);
  check('wish toggled on', await page.locator('.pbar [data-wish].on').count() === 1);
  check('number of hearts = 1', await wishDot() === '1');
  // write review: validation then success
  await page.click('[data-reviews] .sec-head [data-write]');
  await page.waitForTimeout(400);
  await page.click('.sheet [data-submit]');
  check('review validation: ownership first', (await text('.sheet [data-err]')).includes('갖고 있는지'), await text('.sheet [data-err]'));
  await page.click('.sheet [data-own="want"]');
  await page.click('.sheet [data-submit]');
  check('review validation: rating', (await text('.sheet [data-err]')).includes('총점'), await text('.sheet [data-err]'));
  await page.click('.sheet [data-r="4"]');
  for (const k of ['d', 'u', 'v']) await page.click(`.sheet [data-c="${k}"][data-n="4"]`);
  await page.fill('#rv-text', '연락은 010-1234-5678 로 주세요 정말 좋아요');
  await page.click('.sheet [data-submit]');
  check('phone number blocked', (await text('.sheet [data-err]')).includes('전화번호'), await text('.sheet [data-err]'));
  await page.fill('#rv-text', '매장에서 직접 들어 봤는데 생각보다 가볍고 체인 길이가 좋았어요.');
  await page.fill('#rv-nick', '테스터');
  await shot('05_write');
  await page.click('.sheet [data-submit]');
  await page.waitForTimeout(500);
  check('review added', await page.locator('.rv').count() === 1);
  check('my review pinned first', (await text('.rv .nick')) === '테스터');
  await page.click('.rv [data-like]');
  await page.waitForTimeout(100);
  check('like toggled', await page.locator('.rv [data-like].on').count() === 1);
  await shot('06_reviews', false);

  // back: android hook
  const before = await page.evaluate(() => location.hash);
  await page.evaluate(() => window.__onAndroidBack());
  await page.waitForTimeout(300);
  check('android back navigates', (await page.evaluate(() => location.hash)) !== before, await page.evaluate(() => location.hash));

  // brands
  await go('#/brands');
  check(`brands list ${nBrands}`, await page.locator('.brow').count() === nBrands, `${await page.locator('.brow').count()}`);
  check('brands by level', (await page.locator('.lvh b').allTextContents()).join() === '하이엔드,하이 럭셔리,럭셔리,프리미엄');
  check('what a brand is known for stands beside it', (await page.locator('.brow[href="#/b/chanel"]').evaluate((e) => [e.querySelector('.ko').textContent, e.querySelector('.r').textContent].join())) === '샤넬,가방');
  await page.click('[data-bdim="co"]'); await page.waitForTimeout(350);
  await page.click('.sheet [data-pick="it"]'); await page.waitForTimeout(400);
  check('italy filter', (await page.evaluate(() => location.hash)).includes('co=it') && await page.locator('.brow').count() < nBrands);
  await page.fill('[data-bq]', '구찌'); await page.waitForTimeout(250);
  check('brand search', await page.locator('.brow').count() === 1);
  await page.click('[data-bsort="ko"]');
  await shot('07_brands');
  await go('#/b/hermes');
  check('brand page: level and short description', (await page.locator('.lvl .on').textContent()) === '하이엔드' && (await page.locator('.bhead .ln').textContent()).length > 5);
  check('brand page opens on the items, by category', await page.locator('.bgrp').count() > 3 && await page.locator('.bgrp .card, .bgrp .xrow').count() > 20, (await page.locator('.bgrp h2').allTextContents()).join(' '));
  await page.click('[data-bc="clothing"]'); await page.waitForTimeout(250);
  check('brand category tab', (await page.evaluate(() => location.hash)) === '#/b/hermes?c=clothing' && await page.locator('.bgrp .card, .bgrp .xrow').count() > 0);
  await page.click('.bsub [data-bs]:nth-child(2)'); await page.waitForTimeout(250);
  check('brand garment type', /&s=/.test(await page.evaluate(() => location.hash)) && await page.locator('.bgrp .card, .bgrp .xrow').count() > 0);
  await page.click('[data-bc=""]'); await page.waitForTimeout(250);
  await shot('08_brand');
  await page.click('.bm-l a'); await page.waitForTimeout(350);
  check('brand story on its own screen', (await page.evaluate(() => location.hash)) === '#/b/hermes/about' && await page.locator('.fame > a').count() > 0 && await page.locator('details.fold').count() > 0);
  await shot('08_brand_story');
  await go('#/t/quiet');
  check('theme items', await page.locator('.grid .card').count() > 0, await text('.ghead .h1'));
  await shot('09_theme');
  await go('#/index');
  check('index 20 rows', await page.locator('.irow').count() === 20);
  if (nJewelry) {
    await page.click('[data-ic="jewelry"]');
    await page.waitForTimeout(150);
    check('index jewelry rows', await page.locator('.irow').count() > 0, `${await page.locator('.irow').count()} of ${nJewelry}`);
  } else check('index hides the empty jewelry tab', await page.locator('[data-ic="jewelry"]').count() === 0);
  await shot('10_index');
  await go('#/wish');
  check('wish has 1', await page.locator('.grid .card').count() === 1);
  await shot('11_wish');
  await go('#/settings');
  check('settings show the nickname', (await text('[data-nick] span')) === '테스터');
  await shot('12_settings');
  await go('#/talk?v=mine');
  check('my review listed', await page.locator('.myrv').count() === 1);
  await go('#/search');
  await page.fill('[data-in]', '샤넬');
  await page.waitForTimeout(400);
  check('search 샤넬 brand', await page.locator('.brow').count() >= 1);
  await page.fill('[data-in]', 'ㄹㅇㅂㅌ');
  await page.waitForTimeout(400);
  // brand names are logos now: read the logo's alt text (or the text fallback)
  const brandNames = await page.$$eval('.brow .nm', (els) => els.map((e) => (e.querySelector('img.bm')?.alt || e.querySelector('.bm-t')?.textContent || '')));
  check('search chosung', brandNames.join(',').toLowerCase().includes('louis vuitton'));
  await page.fill('[data-in]', '');
  await page.waitForTimeout(300);
  await shot('13_search');
  await go('#/info/licenses');
  await page.click('.lic summary');
  await page.waitForTimeout(500);
  check('license text loaded', (await text('.lic pre')).includes('SIL OPEN FONT LICENSE'), (await text('.lic pre')).slice(0, 40));
  await go('#/nope');
  check('notfound', (await text('.empty')).includes('찾는 화면이 없어요'));
  await go('#/p/does-not-exist');
  check('product notfound', (await text('.empty')).includes('찾는 화면이 없어요'));
  // layout overflow check on every main route
  for (const h of ['#/', '#/shop', '#/cat', '#/cat?v=age', '#/trend', '#/trend?v=hot', '#/type/coat', '#/g/age/30e', '#/g/mood/quiet', '#/themes', '#/terms', '#/brands?w=1', `#/p/${P2}`, `#/p/${estPid}`, '#/brands', '#/b/chanel', '#/t/first', '#/index', '#/wish', '#/settings', '#/sale', '#/price?v=move', '#/price?v=world', '#/price?v=tax&n=3500', '#/search', '#/info/about']) {
    await go(h);
    // a phone widens its layout viewport to fit what sticks out, so compare with the real screen width
    const ov = await page.evaluate(() => Math.max(document.documentElement.scrollWidth, window.innerWidth) - 390);
    check(`no horizontal overflow ${h}`, ov <= 0, `${ov}px`);
  }
  // reload persistence
  await page.reload();
  await page.waitForSelector('.view');
  check('persisted wish after reload', await wishDot() === '1');

  console.log(results.join('\n'));
  console.log(`\nERRORS (${errors.length}):\n${errors.join('\n')}`);
  process.exitCode = results.some((r) => r.startsWith('FAIL')) || errors.length ? 1 : 0;
  await browser.close();
})().catch((e) => { console.error('SCRIPT ERROR', e); process.exit(1); });
