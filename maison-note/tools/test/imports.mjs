// Links every module of the web app in Node, so a missing export or a syntax error fails here in a
// second instead of in a browser run. Usage: node tools/test/imports.mjs
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '../../web/js');
const files = [root, path.join(root, 'views'), path.join(root, 'lang')].flatMap((d) => fs.readdirSync(d).filter((f) => f.endsWith('.js')).map((f) => path.join(d, f)));
const exportsOf = (src) => new Set([...src.matchAll(/^export\s+(?:async\s+)?(?:const|let|function\*?|class)\s+([\w$]+)/gm)].map((m) => m[1]).concat([...src.matchAll(/^export\s*\{([^}]*)\}/gm)].flatMap((m) => m[1].split(',').map((x) => x.trim().split(/\s+as\s+/).pop()).filter(Boolean)), /^export default/m.test(src) ? ['default'] : []));
const X = new Map(files.map((f) => [f, exportsOf(fs.readFileSync(f, 'utf8'))]));
let bad = 0;
for (const f of files) {
  const src = fs.readFileSync(f, 'utf8');
  for (const m of src.matchAll(/^import\s+(?:([\w$]+)\s*,?\s*)?(?:\{([^}]*)\})?\s*from\s*'([^']+)'/gm)) {
    const to = path.resolve(path.dirname(f), m[3]);
    const has = X.get(to); const want = [...(m[1] ? ['default'] : []), ...(m[2] || '').split(',').map((x) => x.trim().split(/\s+as\s+/)[0]).filter(Boolean)];
    if (!has) { bad += 1; console.log(`FAIL ${path.relative(root, f)}: no file ${m[3]}`); continue; }
    for (const n of want) if (!has.has(n)) { bad += 1; console.log(`FAIL ${path.relative(root, f)}: ${m[3]} has no export ${n}`); }
    // Unused imports are dead weight and usually a leftover of a refactor.
    const rest = src.replace(m[0], '');
    for (const n of [...(m[1] ? [m[1]] : []), ...(m[2] || '').split(',').map((x) => x.trim().split(/\s+as\s+/).pop()).filter(Boolean)]) if (!new RegExp(`(?<![\\w$])(?<!(?<!\\.\\.)\\.)${n.replace(/\$/g, '\\$')}(?![\\w$])`).test(rest)) { bad += 1; console.log(`FAIL ${path.relative(root, f)}: unused import ${n}`); }
  }
}
// Safari before 16.4 cannot read a lookbehind: the module fails, and the website stays blank.
for (const f of files) if (/\(\?<[=!]/.test(fs.readFileSync(f, 'utf8'))) { bad += 1; console.log(`FAIL ${path.relative(root, f)}: a lookbehind, (?<= or (?<!`); }
// A name another module exports, called here without being imported (or declared here), only fails when that line runs.
const names = new Set([...X.values()].flatMap((x) => [...x]).filter((n) => n !== 'default'));
const DATA = new Set(['market.js', 'en.js', 'ja.js', 'zh.js', 'catalog.js', 'summary.js', 'details.js', 'editorial.js', 'media.js', 'official.js', 'worn.js', 'shops.js', 'voices.js']);
for (const f of files.filter((x) => !DATA.has(path.basename(x)) && !['lang', 'd'].includes(path.basename(path.dirname(x))))) {
  const src = fs.readFileSync(f, 'utf8').replace(/\/\*[\s\S]*?\*\/|(?<=^|[\s;{}])\/\/.*$/gm, '');
  for (const n of new Set([...src.matchAll(/(?<![\w$.'"`-])([A-Za-z_$][\w$]*)\s*\(/g)].map((m) => m[1]))) {
    if (!names.has(n) || new RegExp(`(?:import[^;]*[{,\\s]|const |let |function\\*? |class |[({,]\\s*)${n.replace(/\$/g, '\\$')}(?=\\s*[,}=(:)]|\\s+from)[^(]`).test(src) || new RegExp(`function\\*? ${n}\\(`).test(src)) continue;
    bad += 1; console.log(`FAIL ${path.relative(root, f)}: ${n}() is used but not imported`);
  }
}
console.log(bad ? `${bad} problem(s)` : `PASS ${files.length} modules, every import exists and is used`);
process.exit(bad ? 1 : 0);
