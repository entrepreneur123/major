// Dictionaries of the other languages. Source: tools/data/lang/<code>.tsv, one phrase a line: Korean <TAB> translation.
// ui.tsv holds the phrases of the program itself in all three languages. A word whose translation needs a second look goes to <code>.fix.tsv, which wins over <code>.tsv.
//   node tools/data/lang.cjs build          writes web/js/lang/<code>.js
//   node tools/data/lang.cjs add <dir>      takes numbered lists (ko.tsv: n, Korean, place; en.tsv: n, translation) into the sources; "-" = no translation
const fs = require('fs'); const path = require('path');
const DIR = path.join(__dirname, 'lang'); const OUT = path.join(__dirname, '../../web/js/lang'); const CODES = ['en', 'ja', 'zh'];
const rows = (f) => (fs.existsSync(f) ? fs.readFileSync(f, 'utf8').split('\n').filter(Boolean).map((l) => l.split('\t')) : []);
const [, , cmd, dir] = process.argv;
// <code>.words.tsv: what readers type (brand readings, everyday words) <TAB> the Korean word our search knows
const words = (c) => { const w = rows(path.join(DIR, `${c}.words.tsv`)); return w.length ? `export const words = ${JSON.stringify(Object.fromEntries(w))};\n` : ''; };
// ui.tsv: phrases of the program itself, Korean <TAB> en <TAB> ja <TAB> zh in one line. New phrases go here.
const ui = (c) => rows(path.join(DIR, 'ui.tsv')).map((r) => [r[0], r[CODES.indexOf(c) + 1]]);
const KO = /[ㄱ-ㅎㅏ-ㅣ가-힣]/; let bad = 0;
if (cmd === 'add') {
  const ko = new Map(rows(path.join(dir, 'ko.tsv')).map(([n, k]) => [n, k]));
  for (const c of CODES) {
    const m = new Map(rows(path.join(DIR, `${c}.tsv`))); let n = 0;
    for (const [i, t] of rows(path.join(dir, `${c}.tsv`))) { const k = ko.get(i); if (!k) { console.log(`${c}: no line ${i}`); bad += 1; } else if (t && t.trim() !== '-') { m.set(k, t.trim()); n += 1; } }
    fs.writeFileSync(path.join(DIR, `${c}.tsv`), `${[...m].sort((a, b) => (a[0] < b[0] ? -1 : 1)).map((x) => x.join('\t')).join('\n')}\n`);
    console.log(`${c}: ${n} taken, ${m.size} in all`);
  }
}
for (const c of CODES) {
  const l = [...rows(path.join(DIR, 'names.tsv')), ...rows(path.join(DIR, `${c}.tsv`)), ...ui(c)]; const o = {}; // names.tsv: item names we only have in Korean, in English for all
  for (const [k, t] of [...l, ...rows(path.join(DIR, `${c}.fix.tsv`))]) {
    if (!t || KO.test(t)) { console.log(`${c}: Korean or nothing in the translation of "${k}": ${t}`); bad += 1; continue; }
    if (/<|>/.test(t) || (c === 'en' && /[\u3000-\u9fff\uff00-\uffef]/.test(t))) { console.log(`${c}: wrong characters: ${t}`); bad += 1; continue; }
    o[k] = t;
  }
  fs.writeFileSync(path.join(OUT, `${c}.js`), `// Written by tools/data/lang.cjs from tools/data/lang/${c}.tsv\nexport default ${JSON.stringify(o)};\n${words(c)}`);
  console.log(`web/js/lang/${c}.js: ${Object.keys(o).length} phrases, ${Math.round(fs.statSync(path.join(OUT, `${c}.js`)).size / 1024)} KB`);
}
process.exitCode = bad ? 1 : 0;
