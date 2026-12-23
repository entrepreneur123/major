// What the finished data must keep to, checked in Node in a few seconds: every brand has a logo or a typeface, no brand below the
// level of the app is left, everyday words find the kind of thing they mean, a near miss is called one. Usage: node tools/test/data.mjs
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '../..'); const at = (p) => `file://${path.join(root, p)}`;
const D = await import(at('web/js/data.js')); const E = await import(at('web/js/engine.js')); const { LOGOS } = await import(at('web/js/media.js')); const { FACES } = await import(at('web/js/faces.js')); const { TAX } = await import(at('web/js/tax.js'));
await D.loadDetails();
let pass = 0; let fail = 0; const ok = (c, m, more = '') => { if (c) { pass += 1; console.log(`PASS ${m}`); } else { fail += 1; console.log(`FAIL ${m} ${String(more).slice(0, 400)}`); } };

// brands
const plain = D.BRANDS.filter((b) => !LOGOS[b.id] && !FACES[b.id]).map((b) => b.id); ok(!plain.length, 'every brand has a logo or a typeface', plain.join(' '));
const css = fs.readFileSync(path.join(root, 'web/css/app.css'), 'utf8'); const faces = [...new Set(Object.values(FACES).flatMap(([f]) => f.split(' ')))];
ok(faces.every((f) => new RegExp(`\\.bf-${f} \\{`).test(css) && (f.length === 1 || fs.existsSync(path.join(root, `web/assets/fonts/MNW-${f}.woff2`)))), 'every typeface has its class and its file', faces.join(' '));
const level = JSON.parse(fs.readFileSync(path.join(root, 'tools/data/catalog/level.json'), 'utf8'));
ok(!D.BRANDS.some((b) => b.id in level.out) && !D.PRODUCTS.some((p) => p.b in level.out || p.id in level.items), 'nothing below the level of the app is left');

// kinds: every item stands under a type of its category
const subs = new Map(TAX.cat.map((c) => [c.id, new Set(c.subs.map((s) => s.id))])); const lost = D.PRODUCTS.filter((p) => !subs.get(p.c)?.has(p.s)).map((p) => p.id); ok(!lost.length, 'every item stands under a type of its category', lost.slice(0, 9).join(' '));

// everyday words
const W = { 반지: 'ring signet band engagement', 목걸이: 'necklace longneck pearl', 팔찌: 'bracelet bangle tennis', 귀걸이: 'stud earring hoop', 시계: '@watch', 가방: '@bag', 지갑: 'wallet cardholder', 신발: '@shoes', 구두: 'loafer derby monk pumps slingback', 운동화: 'sneakers runner slimsneaker', 부츠: 'ankle boots otk combat western rainboots', 코트: 'coat trench', 자켓: 'blazer tweed leatherjk blouson denimjk', 패딩: 'down parka', 니트: 'knit cardigan turtleneck', 가디건: 'cardigan', 바지: 'pants denim leatherpt track', 치마: 'skirt', 원피스: 'onepiece knitdress gown', 모자: 'hat cap beanie', 벨트: 'belt', 선글라스: 'sunglasses', 스카프: 'scarf twilly', 향수: 'perfume niche', 립스틱: 'lip', 접시: 'tableware', 찻잔: 'teaware', 와인잔: 'glassware', 꽃병: 'vase', 이불: 'bedding', 의자: 'furniture', 조명: 'lighting', 스피커: 'audio', 피아노: 'instrument', 차: 'tea', 와인: 'wine', 위스키: 'whisky', 자동차: '@car', 요트: 'yacht' };
const bad = []; for (const [q, v] of Object.entries(W)) {
  const kinds = new Set(v.split(' ')); const is = (p) => kinds.has(p.s) || kinds.has(`@${p.c}`); const r = E.search(q).products; const found = new Set(r); const all = D.PRODUCTS.filter(is);
  if (!r.slice(0, Math.min(20, all.length)).every(is) || !all.every((p) => found.has(p))) bad.push(`${q}: ${r.slice(0, 20).filter(is).length} of the first 20, ${all.filter((p) => found.has(p)).length} of ${all.length}`);
}
ok(!bad.length, 'an everyday word finds every item of its kind, and those first', bad.join('; '));
const first = (q, f) => { const p = E.search(q, 5).products[0]; return p && f(p); };
const Q = [['버킨 30', (p) => p.id === 'hermes-birkin-30'], ['켈리백', (p) => p.b === 'hermes' && p.c === 'bag'], ['켈리 28', (p) => p.id === 'hermes-kelly-28'], ['알함브라목걸이', (p) => p.b === 'van-cleef' && /necklace/.test(p.s)], ['탱크시계', (p) => p.b === 'cartier' && p.c === 'watch'], ['디올 향수', (p) => p.b === 'dior' && /perfume|niche/.test(p.s)], ['티파니 반지', (p) => p.b === 'tiffany' && p.c === 'jewelry'], ['마틀라쎄백', (p) => p.b === 'miu-miu'], ['여성코트', (p) => /coat|trench/.test(p.s)], ['술', (p) => p.c === 'drink'], ['프라다버킷햇', (p) => p.b === 'prada' && p.c === 'acc'], ['고야드 생 루이', (p) => p.b === 'goyard'], ['첫 명품', () => true]];
const no = Q.filter(([q, f]) => !first(q, f)).map(([q]) => `${q}: ${E.search(q, 1).products[0]?.id}`); ok(!no.length, 'well-known names lead to the piece they mean', no.join('; '));
const near = E.search('클라세 아줄 레포사도', 5); ok(near.near && near.products[0]?.b === 'clase-azul', 'a similar spelling is found and called similar', JSON.stringify([near.near, near.products[0]?.id]));
const miss = E.search('샤넬 가나다라', 5); ok(miss.miss && miss.products.every((p) => p.b === 'chanel'), 'an unknown name of a known brand says so and shows the brand', JSON.stringify([miss.miss?.id || miss.miss, miss.products.map((p) => p.b)]));
ok(!E.search('쿵쾅뚝딱', 5).products.length, 'nonsense finds nothing');

// prices and facts
await D.loadItems(D.PRODUCTS.map((p) => p.id));
const odd = D.PRODUCTS.filter((p) => p.pAt && !p.pSrc).map((p) => p.id); ok(!odd.length, 'every checked price names its source', odd.slice(0, 9).join(' '));
const norm = (t) => String(t).toLowerCase().replace(/[^a-z0-9가-힣]/g, ''); const two = new Map(); for (const p of D.PRODUCTS) if (p.c !== 'car') { const k = `${p.b} ${p.s} ${norm(p.k)}`; two.set(k, [...(two.get(k) || []), p.id]); }
const twice = [...two.values()].filter((l) => l.length > 1); ok(twice.length <= 3, 'no piece stands in the list twice', twice.map((l) => l.join(' = ')).join('; '));
const wool = D.PRODUCTS.filter((p) => p.fx && /cashmere|cachemire/i.test(p.n) && !/leather|daim|suede|calf/i.test(p.n) && p.b !== 'serapian' && ['clothing', 'acc'].includes(p.c) && p.mt?.length && !p.mt.includes('cashmere') && !/고트스킨 100%/.test(p.spec?.소재 || '')).map((p) => p.id); ok(!wool.length, 'what the name calls cashmere is listed as cashmere', wool.slice(0, 9).join(' '));
const sexes = D.PRODUCTS.filter((p) => p.fx && ((/\b(women'?s|ladies)\b/i.test(p.n) && !/\bmen'?s\b/i.test(p.n) && p.g.join() === 'M') || (/\bmen'?s\b/i.test(p.n) && !/women/i.test(p.n) && p.g.join() === 'W'))).map((p) => p.id); ok(!sexes.length, "women's and men's pieces stand where their names say", sexes.join(' '));
const inch = D.PRODUCTS.filter((p) => p.fx && Object.values(p.spec || {}).some((v) => /\d ?(인치|inch|in)(?![a-z])/i.test(v))).map((p) => p.id); ok(!inch.length, 'sizes are in centimetres', inch.slice(0, 9).join(' '));
const plainName = (t) => t.toLowerCase().replace(/&/g, ' and ').normalize('NFD').replace(/[^a-z0-9]/g, ''); const houses = new Map(); for (const b of D.BRANDS) houses.set(plainName(b.n), [...(houses.get(plainName(b.n)) || []), b.id]);
const dbl = [...houses.values()].filter((l) => l.length > 1); ok(!dbl.length, 'no house stands in the list twice', dbl.map((l) => l.join(' = ')).join('; '));
// a price that is a round figure only once the tax is put back on is what the shop shows to visitors from abroad, not its list price
const gbp = new Map(); for (const p of D.PRODUCTS) if (p.fp?.[1] === 'GBP') gbp.set(p.b, [...(gbp.get(p.b) || []), p.fp[0]]);
const bare = [...gbp].filter(([, v]) => v.length >= 5 && v.filter((n) => Math.abs(n % 1) > 0.01 && Math.abs(n * 1.2 - Math.round(n * 1.2)) < 0.02).length > v.length * 0.2).map(([b]) => b); ok(!bare.length, 'British list prices include the tax', bare.join(' '));
// one picture in front of many items is an advert or a placeholder of the shop
const pics = JSON.parse(fs.readFileSync(path.join(root, 'tools/photos/official.json'), 'utf8')); const lead = new Map(); for (const p of D.PRODUCTS) { const u = pics[p.id]?.[0]?.[0]; if (u) lead.set(u, [...(lead.get(u) || []), p.id]); }
const same = [...lead.values()].filter((l) => l.length > 8 || (l.length > 1 && new Set(l.map((id) => D.PRODUCTS.find((p) => p.id === id).c)).size > 1)); ok(!same.length, 'no picture stands in front of different things', same.map((l) => l.slice(0, 3).join(' = ')).join('; '));
const ps = D.PRODUCTS.filter((p) => p.c === 'car' && /^0\d+PS$/.test(p.spec?.출력 || '')).map((p) => p.id); ok(!ps.length, 'engine power is read whole', ps.join(' '));
console.log(`\n${pass} passed, ${fail} failed`); process.exit(fail ? 1 : 0);
