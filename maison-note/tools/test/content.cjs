// Renders EVERY product, brand, type, guide, trend, theme and list screen in one browser page and
// checks the HTML: no undefined/NaN, every in-app link leads to a real screen, every external link
// is https and says where it leads, every image file exists, grades and brand strengths are consistent. Usage: node tools/test/content.cjs [url]
const { chromium } = require('playwright');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
(async () => {
  const browser = await chromium.launch();
  const errors = []; const PARTS = 2; // the screens are shared out over two pages that run side by side
  const parts = await Promise.all(Array.from({ length: PARTS }, async (_, part) => {
  const page = await (await browser.newContext({ viewport: { width: 390, height: 844 } })).newPage();
  page.on('pageerror', (e) => errors.push(`pageerror ${e.message}`));
  await page.goto(BASE); await page.waitForSelector('.view');
  return page.evaluate(async ([part, PARTS]) => {
    const at = (p) => new URL(p, location.href).href;
    const load = async (p) => import(at(`js/${p}.js`));
    const [D, E, ED, S] = await Promise.all(['data', 'engine', 'editorial', 'store'].map(load));
    await D.loadDetails();
    const V = {};
    for (const n of ['home', 'category', 'type', 'guide', 'shop', 'product', 'brands', 'brand', 'theme', 'index', 'search', 'wish', 'my', 'info', 'known', 'compare']) V[n] = (await load(`views/${n}`)).default;
    const [K, SIM] = await Promise.all(['links', 'similar'].map(load)); const T = await load('views/trend'); const L = await load('views/lists');
    const ids = (a) => a.map((x) => x.id);
    const KIND = { age: 'age', mood: 'mood', occasion: 'occasion', pattern: 'pattern', material: 'material' };
    const jobs = [];
    const add = (h, fn, params = [], qs = '') => jobs.push({ h, fn, params, qs });
    add('/', V.home); add('/trend', T.trends); add('/themes', L.themes); add('/terms', L.terms); add('/brands', V.brands); add('/brands', V.brands, [], 'w=1'); add('/index', V.index); add('/wish', V.wish); add('/my', V.my); add('/search', V.search);
    for (const v of ['hot', 'news', 'korea', 'report']) add('/trend', T.trends, [], `v=${v}`);
    for (const v of [...ids(D.TAX.cat), 'age', 'mood', 'occasion', 'price', 'trend', 'theme', 'color', 'material', 'pattern', 'logo', 'decade', 'house']) add('/cat', V.category, [], `v=${v}`);
    for (const c of D.TAX.cat) { add('/shop', V.shop, [], `c=${c.id}`); for (const s of c.subs) add(`/type/${s.id}`, V.type, [s.id]); }
    for (const k of Object.keys(KIND)) for (const x of D.TAX[k]) add(`/g/${k}/${x.id}`, V.guide, [k, x.id]);
    for (const p of D.PRODUCTS) add(`/p/${p.id}`, V.product, [p.id]);
    for (const b of D.BRANDS) { add(`/b/${b.id}`, V.brand, [b.id]); add(`/b/${b.id}`, V.brand, [b.id], 't=items'); }
    add('/known', V.known); for (const c of D.TAX.cat) add('/known', V.known, [], `c=${c.id}`);
    add('/compare', V.compare); for (const p of D.PRODUCTS.filter((_, i) => i % 7 === 0)) add('/compare', V.compare, [], `ids=${[p, ...SIM.similar(p, 2)].map((x) => x.id).join(',')}`);
    for (const t of D.THEMES) add(`/t/${t.id}`, V.theme, [t.id]);
    for (const t of ED.TREND.trends) add(`/trend/${t.id}`, T.trend, [t.id]);
    for (const x of [...(ED.GUIDES.firsts || []), ...(ED.GUIDES.care || [])]) add(`/howto/${x.id}`, L.howto, [x.id]);
    for (const x of ['about', 'price', 'index', 'trend', 'guide', 'credits', 'licenses', 'grade', 'links', 'ads']) add(`/info/${x}`, V.info, [x]);
    const seenQ = new Map(); const known = new Set(jobs.map((j) => j.h)); known.add('/shop'); known.add('/cat');
    const bad = []; const imgs = new Set(); let slow = ['', 0]; let total = 0;
    const say = (h, m) => { if (bad.length < 400) bad.push(`#${h}: ${m}`); };
    // Links (checked once, in the first part): every source host is a known shop, a known reading page or the brand's own site; each row has its own address.
    if (part === 0) {
    for (const p of D.PRODUCTS) {
      const b = E.BRAND.get(p.b); const h = K.unknownHost(p, b); if (h) say(`/p/${p.id}`, `source host not named in links.js: ${h}`);
      const l = K.itemLinks(p, b); if (!l.length) say(`/p/${p.id}`, 'no outside link at all'); if (new Set(l.map((x) => x.url)).size !== l.length) say(`/p/${p.id}`, 'two link rows with one address');
    }
    // Grades: only priced items, and a dearer item of the same category never has a lower grade.
    for (const c of D.TAX.cat) {
      const a = D.PRODUCTS.filter((p) => p.c === c.id && !p.np).sort((x, y) => x.p - y.p); let last = 'g4';
      for (const p of a) { const g = E.gradeOf(p)?.id; if (!g || g > last) say(`/p/${p.id}`, `grade ${g} after ${last}`); else last = g; }
    }
    for (const p of D.PRODUCTS) if (p.np && E.gradeOf(p)) say(`/p/${p.id}`, 'grade without a price');
    for (const b of D.BRANDS) if (b.sig?.length && !E.STRONG.get(b.id)?.[0]) say(`/b/${b.id}`, 'known for something but no strongest field');
    }
    const mine = jobs.filter((_, i) => i % PARTS === part);
    for (const j of mine) {
      const t0 = performance.now(); let html = '';
      try { html = j.fn({ params: j.params, qs: j.qs, query: new URLSearchParams(j.qs), setQuery() {} }).html; } catch (e) { say(j.h, `throws ${e.message}`); continue; }
      const dt = performance.now() - t0; total += dt; if (dt > slow[1]) slow = [j.h, Math.round(dt)];
      const doc = new DOMParser().parseFromString(html, 'text/html'); const text = doc.body.textContent;
      for (const w of ['undefined', 'NaN', '[object', 'null']) if (text.includes(w)) say(j.h, `text has "${w}": …${text.slice(Math.max(0, text.indexOf(w) - 25), text.indexOf(w) + 25)}…`);
      if (/찾는 화면이 없어요/.test(text)) say(j.h, 'shows not-found');
      for (const a of doc.querySelectorAll('a')) {
        const href = a.getAttribute('href') || '';
        if (href.startsWith('#/')) {
          const [path, q] = href.slice(1).split('?');
          if (!known.has(path)) say(j.h, `dead link ${href}`);
          else if (path === '/shop' && q !== undefined) { if (!seenQ.has(q)) { const f = E.parseFilter(q); seenQ.set(q, !E.serializeFilter(f) ? 'none' : E.facets(f).total); } const n = seenQ.get(q); if (n === 'none') say(j.h, `filter link does nothing ${href}`); else if (!j.h.startsWith('/shop') && !n) say(j.h, `link to an empty list ${href}`); }
        } else if (!/^https:\/\/[^\s"<>]+$/.test(href)) say(j.h, `bad link "${href}"`);
        else if (!a.hasAttribute('data-ext')) say(j.h, `external link without data-ext ${href}`);
      }
      doc.querySelectorAll('img').forEach((i) => { imgs.add(i.getAttribute('src')); (i.getAttribute('srcset') || '').split(',').forEach((s) => s.trim() && imgs.add(s.trim().split(' ')[0])); if (!i.hasAttribute('alt')) say(j.h, `image without alt ${i.getAttribute('src')}`); });
    }
    const list = [...imgs]; let missing = 0;
    await Promise.all(Array.from({ length: 12 }, async () => { while (list.length) { const s = list.pop(); const x = await fetch(at(s), { method: 'HEAD' }); if (!x.ok) { missing++; say('img', `missing file ${s}`); } } }));
    return { screens: jobs.length, products: D.PRODUCTS.length, brands: D.BRANDS.length, images: imgs.size, missing, total, slow, bad };
  }, [part, PARTS]);
  }));
  const r = { ...parts[0], bad: parts.flatMap((x) => x.bad), images: Math.max(...parts.map((x) => x.images)), avg: (parts.reduce((n, x) => n + x.total, 0) / parts[0].screens).toFixed(2), slow: parts.map((x) => x.slow).sort((a, b) => b[1] - a[1])[0] };
  console.log(`${r.screens} screens rendered (${r.products} products, ${r.brands} brands), up to ${r.images} image files a part, average ${r.avg} ms, slowest ${r.slow.join(' ')} ms`);
  const seen = {}; for (const b of r.bad) { const k = b.replace(/^#\S+: /, '').slice(0, 40); (seen[k] ||= []).push(b); }
  for (const [, v] of Object.entries(seen)) console.log(`FAIL ×${v.length} ${v.slice(0, 2).join('  |  ')}`);
  errors.forEach((e) => console.log('FAIL', e));
  console.log(r.bad.length || errors.length ? `${r.bad.length + errors.length} problems` : 'PASS all screens clean');
  process.exitCode = r.bad.length || errors.length ? 1 : 0;
  await browser.close();
})();
