// The app in other languages. The screens are written in Korean; for another language every piece of text is looked up
// as it enters the page, before it is painted: first in the dictionary (lang/<code>.js), then by the rules below for
// text with numbers or names in it. Longer editorial text without a translation is hidden (class ko-only) and can be
// shown in Korean on request. What people write (translate="no") is never touched.
import { BRANDS, PRODUCTS, TAX, onGrow } from './data.js';
import * as store from './store.js';
import { setQueryMap } from './engine.js';
import { finder } from './lang/rules.js';

export const NAMES = { ko: '한국어', en: 'English', ja: '日本語', zh: '简体中文' };
const device = () => { const l = (navigator.language || 'ko').toLowerCase(); return l.startsWith('ko') ? 'ko' : l.startsWith('ja') ? 'ja' : l.startsWith('zh') ? 'zh' : 'en'; };
export const LANG = store.lang() || device();
document.documentElement.lang = LANG === 'zh' ? 'zh-Hans' : LANG;

const KO = /[ㄱ-ㅎㅏ-ㅣ가-힣]/;
let dict = null; // Korean -> translation, for the chosen language

/** 3400000 -> "₩3.4M" in English, "₩340万" in Japanese and Chinese. */
export function krw(n) {
  if (LANG === 'en') return n >= 1e9 ? `₩${+(n / 1e9).toFixed(1)}B` : n >= 1e6 ? `₩${+(n / 1e6).toFixed(n < 1e8 ? 1 : 0)}M` : `₩${Math.round(n / 1e3)}K`;
  return n >= 1e8 ? `₩${+(n / 1e8).toFixed(1)}${LANG === 'ja' ? '億' : '亿'}` : `₩${Math.round(n / 1e4).toLocaleString('en-US')}万`;
}
/** "2,800만", "2.1억", "50" (with unit "만") -> a number of won. */
const won = (s, unit = '') => { const m = String(s).match(/^([\d,.]+)\s*(억|만)?$/); const u = m[2] || unit; return Number(m[1].replace(/,/g, '')) * (u === '억' ? 1e8 : u === '만' ? 1e4 : 1); };
const helpers = { krw: (s) => krw(won(s)), man: (s) => krw(won(s, '만')), range: (a, b, unit) => `${krw(won(a, unit))}–${krw(won(b, unit)).slice(1)}` };

let find = (s) => s;
/** Text in the chosen language, or the Korean text itself when there is no translation. */
export function inLang(s) {
  if (!dict || !KO.test(s)) return s;
  const m = String(s).match(/^(\s*)([\s\S]*?)(\s*)$/);
  const out = find(m[2].replace(/\s+/g, ' '));
  return out === null ? s : m[1] + out + m[3];
}

const ATTRS = ['aria-label', 'placeholder', 'alt', 'title'];
const BLOCK = 'p, li, dt, dd, h2, h3, small, .fact, .keys > div, .fa, .ty, .sub, .meta, .src, summary, .aside, .hx, figcaption, .vn, em, a';
const own = (el) => el.closest?.('[translate="no"], textarea, script, style');
const CONTROL = 'button, label, .tabbar, .sitebar, .hnav, .seg, .subtabs, .toolbar, .topbar, .pbar, .sheet, .toast, [role="alert"]'; // rather in Korean than gone
function text(n) {
  const s = n.data;
  if (!KO.test(s) || !n.parentElement || own(n.parentElement)) return;
  const out = inLang(s);
  if (out !== s) {
    n.data = out;
    const box = n.parentElement.closest('[style*="--n"]'); // a title set to a length: letters of the new language are narrower or fewer
    const hid = n.parentElement.closest('.ko-only'); if (hid && !KO.test(hid.textContent)) hid.classList.remove('ko-only'); // an element that is used again
    if (box) box.style.setProperty('--n', Math.max(3, [...box.textContent.trim()].reduce((w, c) => w + (c.charCodeAt(0) < 0x3000 ? 0.62 : 1), 0)).toFixed(1));
    return;
  }
  if (n.parentElement.closest(CONTROL)) return; // never hide what one presses
  const el = n.parentElement.closest(BLOCK) || n.parentElement;
  const pair = el.matches('dt, dd') ? el.parentElement : el;
  (pair.matches('dl') ? el : pair).classList.add('ko-only');
}
function attrs(el) {
  if (own(el) && !el.hasAttribute('placeholder')) return;
  for (const a of ATTRS) { const v = el.getAttribute(a); if (v && KO.test(v)) { const t = inLang(v); if (t !== v) el.setAttribute(a, t); } }
}
/** Hides headings and rows whose whole content is waiting for a translation. */
function tidy(root) {
  root.querySelectorAll?.('.fold, .section, .editor, .ticks, .keys, .facts, .steps, .terms, .qa, .explain').forEach((box) => {
    const body = box.matches('.fold') ? box.querySelector('.fold-b') : box;
    const seen = [...(body?.querySelectorAll('*') || [])].some((e) => !e.closest('.ko-only') && !e.closest('.sec-head') && !e.matches('summary, summary *') && (e.matches('img, svg.big, input, textarea, button, .pl') || [...e.childNodes].some((n) => n.nodeType === 3 && n.data.trim())));
    if (body && !seen) box.classList.add('ko-only');
  });
  root.querySelectorAll?.('.keys').forEach((box) => { // two cells a line: no half line at the end
    const on = [...box.children].filter((c) => !c.classList.contains('ko-only')); if (on.length > 1 && on.length % 2) on.pop().classList.add('ko-only');
  });
}
export function translate(root) {
  if (!dict) return;
  if (root.nodeType === 3) { text(root); return; }
  if (root.nodeType !== 1) return;
  const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT); const list = [];
  while (w.nextNode()) list.push(w.currentNode);
  list.forEach(text);
  attrs(root); root.querySelectorAll(ATTRS.map((a) => `[${a}]`).join(',')).forEach(attrs);
  tidy(root);
}

/** Tells the reader that some texts of this screen exist in Korean only, and shows them on request. */
export function noteKorean(view) {
  if (!dict || !view.querySelector('.ko-only')) return;
  const b = document.createElement('button');
  b.className = 'ko-note'; const say = () => { b.textContent = (document.documentElement.classList.contains('show-ko') ? { en: 'Hide the texts in Korean', ja: '韓国語の文章を隠す', zh: '隐藏韩语内容' } : { en: 'More text on this page in Korean', ja: 'このページの韓国語の文章を見る', zh: '查看本页的韩语内容' })[LANG]; };
  say(); b.addEventListener('click', () => { document.documentElement.classList.toggle('show-ko'); say(); });
  view.querySelector('.foot')?.before(b);
}

/** Words of the chosen language that mean one of our Korean labels, so that a search in that language finds items. */
const back = new Map();
/** A label and the ways one types it: "watches" -> watches, watch; "Tops & T-shirts" -> tops, top, t-shirts, t-shirt. */
const forms = (t) => [t, ...(LANG === 'en' ? t.split(/ & |, | \/ /) : t.split(/[・、／/·]/))].flatMap((w) => (LANG === 'en' ? [w, w.replace(/(ch|sh|ss|x)es$/, '$1'), w.replace(/([^s])s$/, '$1')] : [w])).filter((w) => w.length > 1 || LANG !== 'en');
const toKorean = (q) => {
  const s = q.trim().toLowerCase();
  if (back.has(s)) return back.get(s);
  const known = LANG === 'en' ? [] : [...back.keys()].filter((k) => s.includes(k)).sort((a, b) => b.length - a.length); // no spaces between words: "香奈儿包"
  return s.split(/[\s\u3000]+/).map((x) => back.get(x) || back.get(x.replace(/s$/, '')) || known.reduce((t, k) => t.split(k).join(` ${back.get(k)} `), x)).join(' ').trim();
};

/** Loads the dictionary and starts watching the page. Resolves at once for Korean. */
export async function start() {
  if (LANG === 'ko') return;
  const m = await import(`./lang/${LANG}.js`);
  dict = new Map(Object.entries(m.default));
  const names = new Map(BRANDS.map((b) => [b.id, b.n]));
  for (const b of BRANDS) { dict.set(b.k, b.n); dict.set(`${b.k} ${b.n}`, b.n); }
  const addItems = (list) => { // items and brands go by their own names
    for (const p of list) if (!dict.has(p.k)) dict.set(p.k, dict.get(p.n) || p.n);
    for (const p of list) dict.set(`${names.get(p.b)} ${p.k}`, `${names.get(p.b)} ${dict.get(p.k)}`);
  };
  addItems(PRODUCTS); find = finder(dict, LANG, helpers);
  onGrow(async (list) => { // in pieces: a tap or a drawing gets in between
    for (let i = 0; i < list.length; i += 8000) { addItems(list.slice(i, i + 8000)); await new Promise((r) => { setTimeout(r, 0); }); }
    find = finder(dict, LANG, helpers);
  }); // a name looked for before its item arrived was kept as unknown
  const labels = Object.values(TAX).filter(Array.isArray).flatMap((l) => [...l, ...l.flatMap((c) => c.subs || [])]).map((x) => [x.label, (x.label && dict.get(x.label) || '').toLowerCase()]).filter((x) => x[1]);
  for (const whole of [true, false]) for (const [ko, t] of labels) for (const w of whole ? [t, ...(LANG === 'en' && !/[ ,/]/.test(t) ? forms(t) : [])] : forms(t)) if (!back.has(w)) back.set(w, ko); // "wine" is wine before it is a part of "Wine & spirits"
  for (const [k, v] of Object.entries(m.words || {})) back.set(k, v);
  setQueryMap(toKorean);
  const seen = new MutationObserver((l) => {
    for (const r of l) {
      if (r.type === 'attributes') attrs(r.target);
      else if (r.type === 'characterData') text(r.target);
      else r.addedNodes.forEach(translate);
    }
    seen.takeRecords(); // our own changes
  });
  seen.observe(document.body, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ATTRS });
  translate(document.body);
}
