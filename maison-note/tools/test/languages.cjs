// English, Japanese, Chinese: Korean left in menus and buttons, short phrases without a translation, overflow, errors.
// Usage: node tools/test/languages.cjs [url] [missing.json]; the list of untranslated phrases goes to the file.
const { chromium } = require('playwright');
const { still } = require('./net.cjs'); const fs = require('fs');
const BASE = process.argv[2] || 'http://127.0.0.1:8765/web/index.html';
const LOCALE = Object.fromEntries(Object.entries({ en: 'en-US', ja: 'ja-JP', zh: 'zh-CN' }).filter(([l]) => !process.argv[4] || process.argv[4] === l)); // a fourth argument picks one language
const LOOK = ['#/', '#/find', '#/find?c=bag&n=1', '#/info/dates', '#/info/care', '#/trend', '#/price', '#/themes', '#/cat', '#/brands', '#/b/chanel', '#/b/chanel/about', '#/shop?c=bag', '#/shop?c=watch&view=list', '#/p/hermes-kelly', '#/p/rolex-submariner', '#/talk', '#/talk/q-first-bag', '#/settings', '#/wish', '#/sale', '#/price?v=move', '#/price?v=world', '#/price?v=tax&k=bag&cur=EUR&n=3500', '#/p/chanel-classic-1112', '#/p/prada-cleo', '#/info/tax', '#/search', '#/g/mood/minimal', '#/type/tote', '#/index', '#/compare?ids=hermes-kelly,chanel-classic-1112', '#/info/price', '#/known', '#/terms'];
let fail = 0; const say = (ok, name, info = '') => { if (!ok) fail += 1; console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${info ? ` ${info}` : ''}`); };
(async () => {
  const browser = await chromium.launch(); const missing = {};
  await Promise.all(Object.keys(LOCALE).map(async (lang) => {
    const errors = []; const shapes = [];
    const ctx = await still(await browser.newContext({ viewport: { width: 390, height: 844 }, locale: LOCALE[lang] }));
    const open = async (h) => { const p = await ctx.newPage(); p.on('pageerror', (e) => errors.push(`${h} ${e.message}`)); p.on('console', (m) => m.type() === 'error' && errors.push(`${h} ${m.text()}`)); await p.goto(BASE + h); await p.waitForSelector('.view'); return p; };
    const page = await open('#/');
    const r = await page.evaluate(async () => {
      const at = (p) => new URL(p, location.href).href; const { jobs } = await (await import(at('../tools/test/jobs.mjs'))).default(at);
      const { translate } = await import(at('js/i18n.js')); const KO = /[ㄱ-ㅎㅏ-ㅣ가-힣]/; const left = {}; const ctl = {}; let n = 0; let shown = 0; let hidden = 0;
      const count = (o, k, h) => { (o[k] ||= [0, h])[0] += 1; };
      const pick = jobs.filter((j, i) => !/^\/(p|compare)\b/.test(j.h) || i % 9 === 0);
      for (const j of pick) {
        const out = await j.fn({ params: j.params, query: new URLSearchParams(j.qs), setQuery() {}, path: j.h }); const d = document.createElement('div'); d.innerHTML = out.html; translate(d); n += 1;
        const w = document.createTreeWalker(d, NodeFilter.SHOW_TEXT);
        while (w.nextNode()) {
          const t = w.currentNode.data.trim(); const el = w.currentNode.parentElement; if (!t || el.closest('[translate="no"], script, style')) continue;
          if (!KO.test(t)) { if (!el.closest('.ko-only')) shown += t.length; continue; }
          hidden += t.length; if (el.closest('.ko-only')) { if (t.length <= 60) count(left, t, j.h); } else count(ctl, t, j.h);
        }
        d.querySelectorAll('[aria-label],[placeholder],[alt]').forEach((e) => { if (!e.closest('.ko-only')) for (const a of ['aria-label', 'placeholder', 'alt']) { const v = e.getAttribute(a); if (v && KO.test(v) && !e.closest('[translate="no"]')) count(ctl, v, j.h); } });
        if (n % 40 === 0) await new Promise((x) => { setTimeout(x); });
      }
      return { n, shown, hidden, left, ctl };
    });
    await page.close(); missing[lang] = { left: r.left, ctl: r.ctl };
    const c = Object.entries(r.ctl).sort((a, b) => b[1][0] - a[1][0]); const l = Object.keys(r.left).length;
    say(!c.length, `${lang}: no Korean in what is on the screen (${r.n} screens)`, c.slice(0, 12).map(([k, v]) => `“${k.slice(0, 50)}” ×${v[0]} ${v[1]}`).join(' | '));
    console.log(`     ${lang}: ${Math.round((r.shown / (r.shown + r.hidden)) * 100)}% of the text is in the language, ${l} short phrases are not`);
    for (let i = 0; i < LOOK.length; i += 6) await Promise.all(LOOK.slice(i, i + 6).map(async (h) => {
      const p = await open(h); await p.waitForTimeout(500);
      for (const w of [360, 1440]) { await p.setViewportSize({ width: w, height: 844 }); await p.waitForTimeout(80); const o = await p.evaluate(() => { const bad = [...document.querySelectorAll('.tabbar a, .hnav a, .sitebar a, .sitebar button, .toolbar button, .pbar a, .pbar button, .topbar a, .topbar button, .btn')].filter((e) => { const b = e.getBoundingClientRect(); return b.width && getComputedStyle(e).visibility !== 'hidden' && (e.scrollWidth > e.clientWidth + 1 || b.height > 64); }).map((e) => e.textContent.trim().slice(0, 24)); return { x: document.documentElement.scrollWidth - innerWidth, bad }; }); if (o.x > 0 || o.bad.length) shapes.push(`${h}@${w} ${o.x > 0 ? `+${o.x}px ` : ''}${o.bad.join(',')}`); }
      await p.close();
    }));
    say(!shapes.length, `${lang}: nothing too wide on ${LOOK.length} screens at 360 and 1440 px`, shapes.slice(0, 10).join(' | '));
    say(!errors.length, `${lang}: no errors`, errors.slice(0, 5).join(' | '));
  }));
  if (process.argv[3]) fs.writeFileSync(process.argv[3], JSON.stringify(missing));
  process.exitCode = fail ? 1 : 0; await browser.close();
})();
