// Community, price map, item bar, home tabs, website layout. Usage: node tools/test/features.cjs [url]
const { chromium } = require('playwright');
const { still } = require('./net.cjs');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
let pass = 0; let fail = 0; const errors = [];
const ok = (c, name, info = '') => { if (c) { pass += 1; console.log(`ok   ${name}`); } else { fail += 1; console.log(`FAIL ${name} ${info}`); } };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
(async () => {
  const browser = await chromium.launch();
  const open = async (hash, size = { width: 390, height: 844 }, opt = {}) => {
    const page = await (await still(await browser.newContext({ viewport: size, locale: 'ko-KR', hasTouch: size.width < 900, ...opt }))).newPage();
    page.on('pageerror', (e) => errors.push(`pageerror ${hash} ${e.message}`)); page.on('console', (m) => m.type() === 'error' && errors.push(`console ${hash} ${m.text()}`));
    page.setDefaultTimeout(15000); page.setDefaultNavigationTimeout(25000); await page.goto(BASE + hash); await page.waitForSelector('.view'); await sleep(350); return page;
  };
  const saved = (page) => page.evaluate(() => JSON.parse(localStorage.getItem('mn.v1') || '{}'));
  const blocks = [
    async () => { // people wearing the items; sizes, where to buy, price range, sources at the bottom
      const p = await open('#/looks'); await p.waitForSelector('.lookg .card'); const n = await p.locator('.lookg .card').count(); ok(n >= 20, 'the page of looks shows pictures', String(n));
      await p.click('.tchips [data-k="bag"]'); await sleep(300); await p.click('.tchips [data-g="W"]'); await sleep(300); ok(/k=bag/.test(p.url()) && /g=W/.test(p.url()), 'looks: kind and gender stand in the address', p.url());
      ok(await p.evaluate(async () => { const { PROD } = await import(new URL('js/engine.js', location.href)); return [...document.querySelectorAll('.lookg .card > a')].every((a) => PROD.get(a.getAttribute('href').slice(4)).c === 'bag'); }), 'looks: only bags after choosing bags');
      await p.locator('.lookg .card > a').first().click(); await p.waitForSelector('.pdp'); ok(await p.locator('.buy .shl a[data-ext]').count() >= 2, 'the item says where to buy it');
      const pick = await p.evaluate(async () => { const D = await import(new URL('js/data.js', location.href)); const B = await import(new URL('js/buy.js', location.href)); await D.loadItems(D.PRODUCTS.slice(4000, 9000).map((x) => x.id));
        return { st: D.PRODUCTS.find((x) => x.st?.some((y) => y[0] === '!') && x.st.some((y) => y[0] !== '!')).id, np: D.PRODUCTS.find((x) => x.np && !x.end && B.priceSpan(x)).id }; });
      await p.goto(`${BASE}#/p/${pick.st}`); await p.waitForSelector('.szs'); ok(await p.locator('.szs .no s').count() >= 1 && /재고 있음/.test(await p.locator('.pdp-head').innerText()), 'sizes: those sold out are struck through', pick.st);
      await p.goto(`${BASE}#/p/${pick.np}`); await p.waitForFunction(() => /이 브랜드/.test(document.querySelector('.pdp-price')?.innerText || ''), null, { timeout: 6000 }).catch(() => {}); ok(/이 브랜드 .+ 정가 .+–.+원/.test(await p.locator('.pdp-price').innerText()), 'without a checked price: the range of the same kind from this brand', pick.np);
      await p.goto(`${BASE}#/trend?v=hot`); await sleep(400); ok(await p.locator('.srcs').count() === 1 && !(await p.locator('.srcs').isVisible()), 'sources stand in a closed row'); await p.click('.fold summary'); ok(await p.locator('.srcs a').first().isVisible(), 'and open with a tap');
    },
    async () => { // votes
      const p = await open('#/talk/q-first-bag');
      await p.click('[data-vote][data-i="1"]'); ok((await saved(p)).votes['q-first-bag'] === 1, 'a vote is stored');
      ok(await p.locator('[data-vote].on').count() === 1 && await p.locator('.on > .mine').isVisible(), 'the chosen answer is marked');
      await p.click('[data-vote][data-i="2"]'); ok((await saved(p)).votes['q-first-bag'] === 2, 'the vote can be changed');
      await p.click('[data-vote][data-i="2"]'); ok((await saved(p)).votes['q-first-bag'] === undefined, 'a second tap takes the vote back');
      ok(!/\d+\s*(명|표|%)/.test(await p.locator('[data-th]').innerText()), 'no made-up vote counts');
    },
    async () => { // write, edit, delete a post; filters
      const p = await open('#/talk'); await p.click('[data-write]'); await sleep(400);
      await p.click('[data-save]'); ok(/제목/.test(await p.locator('.sheet [data-err]').last().innerText()), 'a post needs a title');
      await p.fill('#pw-t', '첫 가방 <b>질문</b>'); await p.fill('#pw-x', '연락은 010-1234-5678 로 주세요');
      await p.click('[data-save]'); ok(/전화번호/.test(await p.locator('.sheet [data-err]').last().innerText()), 'a phone number is refused');
      await p.fill('#pw-x', '정품 싸게 팝니다 연락 주세요'); await p.click('[data-save]'); ok((await p.locator('.sheet [data-err]').last().innerText()).length > 3, 'an offer to sell is refused');
      await p.fill('#pw-x', '켈리와 버킨 중에 무엇이 편한지 궁금해요.');
      await p.fill('#pw-p', '켈리'); await sleep(200); await p.locator('[data-found] [data-p]').first().click(); ok(await p.locator('[data-unpick]').count() === 1, 'an item can be attached');
      await p.click('[data-save]'); await sleep(400); await p.fill('#tk-nick', '운영자'); await p.click('[data-ok]'); await sleep(100);
      ok(/운영자/.test(await p.locator('.sheet [data-err]').last().innerText()), 'a nickname that looks like the staff is refused');
      await p.fill('#tk-nick', '예시맨'); await p.click('[data-ok]'); ok(/예시/.test(await p.locator('.sheet [data-err]').last().innerText()), 'a nickname that looks like a sample is refused'); await p.fill('#tk-nick', '하늘'); await p.click('[data-ok]');
      await sleep(700); const url = p.url(); ok(/#\/talk\/[a-z0-9-]+$/.test(url), 'the new post opens', url);
      ok((await p.locator('.th1 h2').innerText()) === '첫 가방 <b>질문</b>' && await p.locator('.th1 h2 b').count() === 0, 'markup in a post stays text');
      await p.fill('#rp-x', '저도 궁금해요'); await p.click('.rpf .btn'); await sleep(200); ok(await p.locator('.rp1').count() === 1, 'a reply appears');
      await p.click('[data-edit]'); await sleep(400); await p.fill('#pw-t', '첫 가방 질문'); await p.click('.sheet [data-save]'); await sleep(500); ok((await p.locator('.th1 h2').innerText()) === '첫 가방 질문', 'the post can be changed');
      await p.goto(`${BASE}#/talk?v=mine`); await sleep(400); ok((await p.locator('.view').innerText()).includes('첫 가방 질문'), 'my own posts have a list');
      await p.goto(url); await sleep(400); await p.click('[data-del]'); await sleep(350); await p.locator('.sheet .btn').last().click(); await sleep(500);
      ok((await saved(p)).posts.length === 0 && !Object.keys((await saved(p)).replies || {}).length, 'deleting takes the post and its replies'); ok(/talk\?v=post/.test(p.url()), 'and leads back to the list');
    },
    async () => { // failing storage
      const p = await open('#/talk/q-first-bag'); await p.evaluate(() => { Storage.prototype.setItem = () => { throw new Error('Quota'); }; });
      await p.click('[data-vote][data-i="1"]'); await sleep(150); ok(/저장하지 못했어요/.test(await p.locator('.toast').innerText()) && await p.locator('[data-vote].on').count() === 0, 'a vote that cannot be stored says so');
    },
    async () => { // item bar
      const p = await open('#/p/hermes-kelly'); const bar = await p.locator('.pbar').boundingBox(); ok(Math.abs(bar.y + bar.height - 844) < 2, 'the item bar sits at the bottom', JSON.stringify(bar));
      ok(!(await p.locator('.tabbar').isVisible()), 'it takes the place of the tab bar');
      await p.click('.pbar [data-wish]'); ok((await saved(p)).wish.length === 1, 'the heart of the bar saves the item');
      await p.click('[data-talk] [data-ask]'); await sleep(400); ok(await p.locator('[data-unpick]').count() === 1, 'a post started on an item page carries the item'); await p.click('[data-cancel]'); await sleep(350);
      await p.evaluate(() => window.scrollTo(0, document.body.scrollHeight)); await sleep(200); const f = await p.locator('.foot').boundingBox(); ok(f.y + f.height <= bar.y + 1, 'the last line is not under the bar', `${f.y + f.height} ${bar.y}`);
    },
    async () => { // a list price that changed after the heart was given; item with a late record; tax sum; sales sheet
      const seed = { v: 1, wish: ['bv-andiamo', 'hermes-kelly', 'cartier-trinity-ring'], at: { 'bv-andiamo': { n: 5000000, c: 'KRW', d: '2026-01-02' } } };
      const c = await still(await browser.newContext({ viewport: { width: 390, height: 844 }, locale: 'ko-KR', hasTouch: true })); await c.addInitScript((x) => { if (!localStorage.getItem('mn.v1')) localStorage.setItem('mn.v1', x); }, JSON.stringify(seed));
      const p = await c.newPage(); p.setDefaultTimeout(15000); p.on('pageerror', (e) => errors.push(`pageerror hearts ${e.message}`)); await p.goto(`${BASE}#/`);
      await p.waitForSelector('.tab.news[data-tab="wish"]').catch(() => {}); ok(await p.locator('.tab.news[data-tab="wish"]').count() === 1, 'a dot tells that a list price has changed');
      await p.waitForFunction(() => JSON.parse(localStorage.getItem('mn.v1')).at?.['cartier-trinity-ring']).catch(() => {}); const at = (await saved(p)).at; ok(at['cartier-trinity-ring']?.n > 0 && at['bv-andiamo'].n === 5000000, 'hearts from before get the price of today, others keep theirs', JSON.stringify(at));
      await p.click('.tab[data-tab="wish"]'); await sleep(400); const t = await p.locator('[data-res]').innerText(); ok(/바뀐 상품이 1개/.test(t) && /₩5,000,000에서 올랐어요/.test(t) && await p.locator('.tab.news').count() === 0, 'the list says from what price; the dot goes', t.slice(0, 200));
      await p.click('.tab[data-tab="home"]'); await sleep(400); ok(await p.locator('.tab.news').count() === 0, 'and does not come back for the same price');
      await p.goto(`${BASE}#/p/louis-vuitton-capucines-mm`); await p.waitForSelector('.pbox'); await p.locator('.pbox summary').first().click(); ok(await p.locator('.pbox .hs').first().locator('a').count() === 3 && await p.locator('.pbox .hs').first().locator('div').count() === 1, 'an item that arrives late has its price history, with the price of now on top');
      await p.goto(`${BASE}#/price?v=tax&k=bag&cur=EUR`); await p.fill('#tx-n', '5200'); await sleep(200); const o = await p.locator('[data-out]').innerText(); ok(/관세 8%/.test(o) && /개별소비세/.test(o) && /n=5200/.test(p.url()), 'taxes are worked out while typing', o.slice(0, 200));
      await p.goto(`${BASE}#/price?v=tax&k=%3Cimg%3E&cur=XXX&n=1e999%22%3E%3Cimg%20src=x%3E`); await sleep(400); ok(await p.locator('[data-res] img').count() === 0 && !/NaN|Infinity/.test(await p.locator('[data-res]').innerText()), 'a broken address does no harm');
      await c.close();
    },
    async () => { // found by a second pair of eyes: prices that agree with each other, places kept, focus kept
      const p = await open('#/p/hermes-royal-loafer'); const text = () => p.locator('.pdp').evaluate((e) => e.textContent); const all = () => p.locator('.view').evaluate((e) => e.textContent);
      ok(/언론이 보도한 한국 정가 ₩1,960,000/.test(await text()) && !/국내외 정가를 모두 찾지 못해/.test(await all()), 'no confirmed price: the head names the one the press reported');
      await p.goto(`${BASE}#/p/hermes-birkin-30`); await sleep(500); ok(/언론이 보도한 한국 정가 ₩20,110,000/.test(await text()) && !/한국 정가를 찾지 못해/.test(await all()), 'the same beside a price from abroad');
      const ids = await p.evaluate(async () => { const { PRODUCTS } = await import(new URL('js/data.js', location.href)); const l = PRODUCTS.slice(0, 90).map((x) => x.id); localStorage.setItem('mn.v1', JSON.stringify({ v: 1, wish: l, nick: '' })); return l; });
      await p.goto(BASE.replace(/$/, '?r=1#/wish')); await p.waitForSelector('.grid .card'); await sleep(400);
      for (let i = 0; i < 12 && await p.locator('.grid .card').count() < 90; i += 1) { await p.evaluate(() => window.scrollTo(0, document.body.scrollHeight)); await sleep(150); }
      const h = p.locator(`[data-wish="${ids[70]}"]`); await h.scrollIntoViewIfNeeded(); await sleep(200); const y = await p.evaluate(() => window.scrollY); await h.click(); await sleep(300);
      ok(Math.abs(await p.evaluate(() => window.scrollY) - y) < 3 && await p.locator('.grid .card').count() === 89, 'taking back a heart leaves the reader at the same place', String(await p.evaluate(() => window.scrollY) - y));
      await p.locator('.toast button').click(); await sleep(300); ok((await saved(p)).wish.indexOf(ids[70]) === 70, 'an undone heart goes back to its place');
      await p.goto(`${BASE}#/b/hermes`); await p.click('[data-sales]'); await sleep(450); ok(await p.locator('.sheet a[href="#/b/hermes"]').count() === 0 && await p.locator('.sheet a[data-ext]').count() > 0, 'a house without a season sale says who reported it');
      await p.goto(`${BASE}#/settings`); await p.click('[data-nick]'); await sleep(450); await p.fill('#nk', '메종독자'); await p.click('.sheet [data-save]'); await sleep(600); ok(await p.evaluate(() => document.activeElement?.hasAttribute('data-nick') && /메종독자/.test(document.activeElement.textContent)), 'the focus stays on the nickname after saving');
      await p.evaluate(() => localStorage.setItem('mn.v1', JSON.stringify({ v: 1, posts: [{ id: 'x"><img src=x class=evil>', t: '제목', x: '본문', board: 'free', p: '', nick: 'a', ts: 1 }] }))); await p.goto(BASE.replace(/$/, '?r=2#/talk?v=mine')); await p.waitForSelector('.pws a', { timeout: 8000 }).catch(() => {}); await sleep(300); ok(await p.locator('img.evil').count() === 0 && await p.locator('.pws a').count() === 1, 'a stored id cannot bring in markup');
      await p.evaluate(() => localStorage.setItem('mn.v1', JSON.stringify({ v: 1, brands: ['chanel'] }))); await p.goto(BASE.replace(/$/, '?r=3#/wish?v=brand')); await p.waitForFunction(() => /상품 \d,\d{3}개/.test(document.querySelector('.lvb')?.textContent), null, { timeout: 8000 }).catch(() => {}); ok(/상품 \d,\d{3}개/.test(await p.locator('.lvb').first().innerText()), 'a count over a thousand has its comma', await p.locator('.lvb').first().innerText());
      await p.context().close();
    },
    async () => { // items on sale, on the day they were read; and a week later, when nothing may be left
      const RED = (await import(require('path').join(__dirname, '../../web/js/reduced.js'))).RED; const seen = RED.at.slice().sort().pop();
      const later = (d) => new Date(Date.parse(`${seen}T12:00:00+09:00`) + d * 864e5); const at = async (d, hash) => { const c = await still(await browser.newContext({ viewport: { width: 390, height: 844 }, locale: 'ko-KR', timezoneId: 'Asia/Seoul', hasTouch: true })); const q = await c.newPage(); q.on('pageerror', (e) => errors.push(`pageerror ${hash} ${e.message}`)); await q.clock.setFixedTime(later(d)); await q.goto(BASE + hash); await q.waitForSelector('.view'); await sleep(1500); return q; };
      const p = await at(0, '#/sale'); const cards = await p.locator('.grid .card').count(); ok(cards >= 20 && await p.locator('.grid .card .offp').count() === cards && await p.locator('.grid .card s').count() === cards, 'every card of the sale screen has the reduction and the old price', String(cards));
      ok(!/20(1\d|2[0-5])/.test(await p.locator('.result-meta').innerText()) && !/쇼핑몰|편집숍/.test(await p.locator('.view').innerText()), 'no old year and no list of shops on it');
      await p.locator('.result-meta .tx').click(); await sleep(450); ok(await p.locator('.sheet .notes li').count() >= 4, 'how the sale prices were read'); await p.goBack(); await sleep(400);
      const id = Object.entries(RED.rows).find(([, r]) => r[2] && !r[3])[0]; const [was, now] = RED.rows[id]; const won = (n) => `₩${n.toLocaleString('ko-KR')}`;
      await p.goto(`${BASE}#/p/${id}`); await p.waitForSelector('.pdp-price.sale'); const t = await p.locator('.pdp-price').innerText(); ok(t.includes(won(was)) && t.includes(won(now)) && t.includes(`${seen.replace(/-/g, '.')} 확인`), 'the page of an item shows both prices and the day', t); ok(/세일가로 \d+개 남음/.test(await p.locator('.pdp').innerText()), 'and the sizes left');
      await p.goto(`${BASE}#/`); await p.waitForSelector('[data-front="s"] .card'); ok(await p.locator('[data-front="s"] .card .offp').count() > 5, 'the first page has a row of items on sale'); await p.context().close();
      const o = await at(8, '#/sale'); ok(await o.locator('.grid .card').count() === 0 && /최근 7일 안에 확인한 세일 상품이 없어요/.test(await o.locator('.view').innerText()), 'eight days later the old prices are gone'); await o.goto(`${BASE}#/p/${id}`); await o.waitForSelector('.pdp-price'); await sleep(600); ok(await o.locator('.pdp-price s').count() === 0, 'and the item shows its list price only'); await o.goto(`${BASE}#/`); await sleep(1200); ok(await o.locator('[data-front="s"]').count() === 0, 'and the row on the first page is not there'); await o.context().close();
    },
    async () => { // home tabs and price map
      const p = await open('#/'); ok((await p.locator('.hnav a').allInnerTexts()).join() === '추천,신상,BEST,착장,트렌드,가격,세일,아카이브', 'eight home tabs');
      for (const [t, h] of [['trend', '#/trend'], ['price', '#/price'], ['sale', '#/sale'], ['home', '#/']]) { await p.click(`.hnav [data-tab="${t}"]`); await p.waitForSelector(`.hnav [data-tab="${t}"].on`, { timeout: 8000 }).catch(() => {}); ok(p.url().endsWith(h) && await p.locator(`.hnav [data-tab="${t}"].on`).count() === 1 && await p.locator('.tab[data-tab="home"].on').count() === 1, `tab ${t}`); }
      await p.goto(`${BASE}#/price`); await sleep(400);
      const r = await p.evaluate(async () => { const E = await import(new URL('js/engine.js', location.href)); const m = E.priceMap('c', 'bag'); const x = m.find((y) => y.b.id === 'hermes'); const l = E.itemsOf('hermes').filter((q) => q.c === 'bag' && !q.np).map((q) => q.p); return { a: [x.lo, x.hi], b: [Math.min(...l), Math.max(...l)], n: m.length }; });
      ok(String(r.a) === String(r.b), 'the lowest and highest price are those of the catalogue', JSON.stringify(r));
      await p.click('[data-all]'); ok(await p.locator('.pm').count() === r.n, 'all brands can be shown'); await p.click('[data-c="watch"]'); await sleep(200); ok(/c=watch/.test(p.url()), 'the category is kept in the address');
    },
    async () => { // availability, archive, notes for enthusiasts
      const p = await open('#/archive'); const n = async () => +(await p.locator('.era h2 span').allInnerTexts()).reduce((a, x) => a + +x, 0);
      const all = await n(); await p.click('[data-k="lim"]'); await sleep(200); const lim = await n(); await p.click('[data-k="end"]'); await sleep(200); const end = await n();
      ok(all > 100 && lim > 20 && end > 60 && all <= lim + end, 'the archive shows limited and ended items', [all, lim, end].join());
      await p.click('[data-c="watch"]'); await sleep(200); const hrefs = await p.locator('.era .card a, .era a.card').evaluateAll((l) => l.map((e) => e.getAttribute('href')));
      ok(hrefs.length > 5, 'the archive can be narrowed to watches', hrefs.length);
      const d = await p.evaluate(async () => { const E = await import(new URL('js/engine.js', location.href)); const D = await import(new URL('js/data.js', location.href)); await D.loadDetails(); const { DEEP } = await import(new URL('js/deep.js', location.href)); const { TAX } = await import(new URL('js/tax.js', location.href));
        const P = D.PRODUCTS; const ids = new Set(P.map((x) => x.id)); const by = (k, v) => P.filter((x) => x[k] === v).length; const subs = TAX.cat.flatMap((c) => c.subs.map((x) => x.id));
        return { bad: P.filter((x) => x.end && !x.np && !x.pAt).length, dead: DEEP.flatMap((t) => t.ids || []).filter((x) => !ids.has(x)), nosrc: DEEP.filter((t) => !t.src.length).length, thin: subs.filter((x) => by('s', x) < 5), rec: E.search('투르비용', 12).products.map((x) => x.s), dis: E.search('단종', 12).products.filter((x) => !x.end).length }; });
      ok(!d.bad && !d.dead.length && !d.nosrc, 'ended items have no guessed price, notes have sources and live links', JSON.stringify(d)); ok(!d.thin.length, 'every sub-category has five items or more', d.thin.join()); ok(d.rec.filter((x) => x === 'tourbillon').length > 4 && !d.dis, 'tourbillon and 단종 are found by search', JSON.stringify(d.rec));
      await p.goto(`${BASE}#/p/rolex-milgauss`); await p.waitForSelector('.avl'); ok(/단종/.test(await p.locator('.avl').innerText()) && !/추정/.test((await p.locator('.pdp-r').innerText()).slice(0, 400)), 'a discontinued watch says so and shows no estimate');
      await p.goto(`${BASE}#/p/hermes-kelly`); await sleep(400); ok(await p.locator('.avl').count() === 0 && /확인하지 못했어요/.test(await p.locator('.fold').last().textContent()), 'an unchecked item says so in the last closed row only');
      await p.goto(`${BASE}#/deep`); await sleep(400); const t = await p.locator('a[href^="#/deep/"]').count(); await p.locator('a[href^="#/deep/"]').first().click(); await sleep(400); ok(t > 15 && /출처/.test(await p.locator('.view').innerText()), 'notes for enthusiasts open and name their sources', t);
    },
    async () => { // website
      const p = await open('#/', { width: 1440, height: 900 });
      ok(await p.locator('.sitebar').isVisible() && !(await p.locator('.tabbar').isVisible()) && !(await p.locator('.hnav').isVisible()), 'wide: top menu instead of tab bars');
      for (const [t, h] of [['트렌드', '#/trend'], ['가격', '#/price'], ['카테고리', '#/cat'], ['브랜드', '#/brands'], ['커뮤니티', '#/talk']]) { await p.click(`.sb-n >> text="${t}"`); await p.waitForFunction((x) => document.querySelector('.sb-n .on')?.textContent.trim() === x, t, { timeout: 8000 }).catch(() => {}); ok(p.url().includes(h) && (await p.locator('.sb-n .on').allInnerTexts()).join() === t, `wide menu ${t}`, `${p.url()} ${(await p.locator('.sb-n .on').allInnerTexts()).join()}`); }
      await p.goto(`${BASE}#/shop?c=bag`); await sleep(400); const x = await p.locator('.grid > .card').evaluateAll((l) => new Set(l.slice(0, 8).map((e) => Math.round(e.getBoundingClientRect().x))).size); ok(x === 4, 'wide: four items in a row', x);
      await p.goto(`${BASE}#/p/hermes-kelly`); await sleep(400); const [l, q] = [await p.locator('.pdp-l').boundingBox(), await p.locator('.pdp-r').boundingBox()]; ok(q.x > l.x + l.width - 1 && Math.abs(q.y - l.y) < 4, 'wide: picture and facts side by side');
      await p.evaluate(async () => { const a = await import(new URL('js/ads.js', location.href).href); a.ADS.push({ id: 't', slots: ['side'], t: '광고 제목', cta: '보기', href: '#/' }); a.mountSideAds(); }); // no campaign runs yet: a made-up one takes the side columns
      for (const w of [960, 1024, 1280, 1366, 1600, 1920]) { await p.setViewportSize({ width: w, height: 900 }); await sleep(120); const o = await p.evaluate(() => { const a = document.querySelector('.app').getBoundingClientRect(); const s = [...document.querySelectorAll('.ad-side')].filter((e) => getComputedStyle(e).display !== 'none').map((e) => e.getBoundingClientRect()); return { over: document.documentElement.scrollWidth - innerWidth, hit: s.some((r) => r.left < a.right - 1 && r.right > a.left + 1), out: s.some((r) => r.right > innerWidth || r.left < 0), n: s.length }; }); ok(o.over <= 0 && !o.hit && !o.out, `wide ${w}: nothing overlaps (${o.n} banner)`, JSON.stringify(o)); }
    },
    async () => { // before buying: when prices change, how old the information is, how big a bag is, terms of the houses, a few questions
      const p = await open('#/price?v=move'); const rows = await p.locator('.cal.mv').count(); await p.click('[data-whole]'); await sleep(250); const whole = await p.locator('.cal.mv').count(); ok(rows === 12 && whole > 25, 'price changes: twelve houses, and all on demand', `${rows} ${whole}`);
      await p.locator('.cal.mv[data-moves="chanel"]').click(); await p.waitForSelector('.sheet .hs a'); const t = await p.locator('.sheet').innerText(); ok(/2024년부터 \d+번 보도됐고/.test(t) && await p.locator('.sheet .hs a[href^="https://"]').count() === await p.locator('.sheet .hs a').count(), 'price changes: a house opens its days, each with its article', t.slice(0, 120));
      await p.goto(`${BASE}#/info/dates`); await sleep(400); const d = await p.locator('.view').innerText(); ok(/상품 정가[\s\S]*정가 변동[\s\S]*환율[\s\S]*보증, 수선, 교환/.test(d) && (d.match(/20\d\d(\.\d\d\.\d\d|년 \d+월)/g) || []).length >= 7 && /저절로 바뀌지/.test(d), 'the page of dates says how old each kind of information is, and that it does not renew itself', d.slice(0, 200));
      await p.goto(`${BASE}#/p/chanel-classic-1112`); await p.waitForSelector('.pdp'); await p.waitForSelector('summary:has-text("크기 비교")'); await p.locator('summary', { hasText: '크기 비교' }).click(); ok(await p.locator('.szf i').count() === 3 && await p.locator('.txo dd').count() === 6, 'a bag stands beside a phone and a sheet of A4, with what goes in');
      const shape = await p.evaluate(async () => { const { SIZES } = await import(new URL('js/data.js', location.href)); const [w, h] = SIZES['chanel-classic-1112'].split(' ').map(Number); const b = document.querySelector('.szf .me').getBoundingClientRect(); const a = document.querySelectorAll('.szf i')[2].getBoundingClientRect(); return [b.width / b.height / (w / h), b.width / a.width / (w / 21)]; }); ok(shape.every((x) => Math.abs(x - 1) < 0.06), 'the bag is drawn to scale', shape.join());
      await p.locator('summary', { hasText: '보증과 수선' }).click(); ok(await p.locator('a.org[href^="https://"]:visible').count() >= 2, 'each term of the house links to its page');
      await p.goto(`${BASE}#/info/care`); await sleep(400); const n = await p.locator('.folds details').count(); await p.locator('summary', { hasText: '까르띠에' }).click(); ok(n === 28 && await p.locator('details[open] a.org').count() > 4 && /시계 보증 최대 8년/.test(await p.locator('details[open] summary').innerText()), 'terms of 28 houses, one closed row each; a term for watches only says so', String(n)); ok(/뷰티 온라인 반품 7일/.test(await p.locator('summary', { hasText: '디올' }).innerText()), 'a term for beauty only is not shown as the rule of the house');
      // the questions: the answers stand in the address, a step back drops the later ones, the result fits all of them
      await p.goto(`${BASE}#/cat?v=shoes`); await p.locator('.call.sub').click(); await p.waitForSelector('.fdone'); ok(/#\/find\?c=shoes&n=1$/.test(p.url()) && /신발/.test(await p.locator('.fdone').innerText()), 'questions: a category leads to them with itself answered', p.url());
      await p.goto(`${BASE}#/find?c=bag&g=W&pr=b1,b2,b3&o=office&n=4`); await p.waitForSelector('.fdone'); await sleep(400); ok(await p.locator('.fask').count() === 0 || await p.locator('.fask [data-pick]:not([data-pick="-1"])').count() > 0, 'questions: none is asked that has no answer to pick');
      await p.goto(`${BASE}#/find`); await p.waitForSelector('.fask'); const pick = async (x) => { await p.locator('.fask .chip', { hasText: x }).first().click(); await sleep(250); };
      await pick('가방'); await pick('여성'); await pick('300만원까지'); await pick('상관없어요'); await pick('A4 서류'); await pick('상관없어요'); await p.waitForSelector('.finder .grid .card');
      const fit = await p.evaluate(async () => { const { PROD } = await import(new URL('js/engine.js', location.href)); const { sizeOf } = await import(new URL('js/bagsize.js', location.href)); const l = [...document.querySelectorAll('.finder .card > a')].map((a) => PROD.get(a.getAttribute('href').slice(4))); return { n: l.length, ok: l.every((x) => { const s = sizeOf(x.id); return x.c === 'bag' && x.p <= 3e6 && Math.max(s.w, s.h) >= 30.7 && Math.min(s.w, s.h) >= 22; }), houses: new Set(l.map((x) => x.b)).size }; });
      ok(fit.n >= 3 && fit.ok && fit.houses === fit.n, 'questions: every bag shown fits the answers, each of another house', JSON.stringify(fit));
      const url = p.url(); await p.reload(); await p.waitForSelector('.finder .grid .card'); ok(p.url() === url, 'questions: the result can be reloaded and shared', p.url());
      await p.locator('[data-back="2"]').click(); await sleep(250); ok(/예산/.test(await p.locator('.fask h2').innerText()) && !/z=/.test(p.url()) && await p.locator('.fdone button').count() === 2, 'questions: going back drops the later answers', p.url());
    },
    async () => { // languages and search words
      const p = await open('#/settings', { width: 390, height: 844 }, { locale: 'en-US' });
      await sleep(500); const bar = await p.locator('.tabbar').innerText(); ok(await p.evaluate(() => document.documentElement.lang) === 'en' && !/[가-힣]/.test(bar) && /brand/i.test(bar), 'the language of the device is used', bar);
      await p.locator('[data-lang]:visible').first().click(); await sleep(350); await Promise.all([p.waitForNavigation(), p.locator('.langs button', { hasText: '日本語' }).click()]); await p.waitForSelector('.view'); await sleep(300);
      ok(await p.evaluate(() => document.documentElement.lang) === 'ja' && (await saved(p)).lang === 'ja' && /#\/settings$/.test(p.url()), 'another language can be chosen and is kept', p.url());
      const find = (page, qs) => page.evaluate(async (l) => { const E = await import(new URL('js/engine.js', location.href)); const D = await import(new URL('js/data.js', location.href)); await D.loadDetails(); return l.map((q) => E.search(q, 12).products.map((x) => `${x.b} ${x.c} ${x.s}`)); }, qs);
      const [ja, sh] = await find(p, ['黒 バッグ', 'シャネル']); ok(ja.length > 5 && ja.every((x) => x.split(' ')[1] === 'bag') && sh.every((x) => x.startsWith('chanel ')), 'Japanese words find items', JSON.stringify([ja, sh]));
      const k = await open('#/search'); const [ring, half, cr] = await find(k, ['반지', '반지갑', '샤넬 가방']);
      ok(ring.length > 5 && ring.every((x) => x.split(' ')[1] === 'jewelry'), 'a search for rings brings no half wallets', ring.join()); ok(half.every((x) => /(wallet|cardholder)$/.test(x)), 'half wallets are found', half.join()); ok(cr.length && cr.every((x) => x.startsWith('chanel bag')), '샤넬 가방 brings Chanel bags', cr.join());
      const c = await open('#/talk', { width: 390, height: 844 }, { locale: 'zh-CN' }); await c.click('[data-write]'); await sleep(350); await c.fill('#pw-t', '测试标题'); await c.fill('#pw-x', '这是一个测试内容，请忽略。'); await c.click('.sheet [data-save]'); await sleep(400); await c.fill('#tk-nick', '示例用户'); await c.click('[data-ok]'); ok((await c.locator('.sheet [data-err]').last().innerText()).length > 4, 'a sample-like nickname is refused in Chinese too');
      await c.fill('#tk-nick', '小白'); await c.click('[data-ok]'); await sleep(700); ok((await c.locator('.th1 h2').innerText()) === '测试标题', 'a post in Chinese is kept as written');
    },
  ];
  await Promise.all(blocks.map((b, i) => b().catch((e) => ok(false, `block ${i + 1} stopped`, String(e.message).split('\n').slice(0, 4).join(' ')))));
  console.log(`\n${pass} passed, ${fail} failed`); console.log(`ERRORS (${errors.length}):`, errors.slice(0, 8).join('\n'));
  process.exitCode = fail || errors.length ? 1 : 0; await browser.close();
})();
