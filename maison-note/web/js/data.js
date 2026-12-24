// App data: the catalogue (generated from tools/data/catalog/), the taxonomy, themes and sample reviews.
import { TAX } from './tax.js';
import { RAW_BRANDS, RAW_ROWS } from './catalog.js';
import { unpack, PER } from './rows.js';
import { SUMMARY } from './summary.js';
import { ageOf } from './age.js';
import { PHOTOS } from './media.js';
import { OFF } from './official.js';

export { TAX };
export const PRICE_NOTE = '확인한 정가에는 날짜와 출처를 적고, 확인하지 못한 가격은 미확인이라고 적어요.';
/** Shows the ad spaces and sample reviews that explain the prototype. Must be false in a store release (build_android.sh checks). */
export const DEMO = true;
/**
 * Shows, for items without a licensed photo, the picture the brand's own page offers to link previews: loaded from the
 * brand's site, never copied, and leading there. Whether a store release may use it is the owner's decision
 * (docs/legal_notes.md); build_android.sh stops a release while it is on.
 */
export const OFFICIAL = true;
/** When sources, groups and prices were last gone through for this version. */
export const CHECKED = '2026년 12월';
export const INDEX_NOTE = '판매량이 아니라 메종 노트가 고른 순서예요.';
/** How the weekly order is made (index screen and info page). */
export const INDEX_HOW = [
  ['에디터 점수', '설명을 쓴 상품마다 메종 노트가 점수를 하나 매겨요. 측정한 값이 아니라 의견이에요. 사실만 적은 상품은 점수가 없어서 그 뒤에 놓여요.'],
  ['주간 순환', '점수가 비슷한 상품이 번갈아 보이도록 매주 월요일에 작은 값을 더해 순서를 바꿔요. 인기가 오르내린 결과가 아니에요.'],
  ['내 반응', '이 기기에서 찜하거나 후기를 쓴 상품은 조금 올라가요.'],
  ['쓰지 않는 것', '브랜드나 매장의 판매 데이터는 쓰지 않아요. 광고나 제휴로 순서가 바뀌지 않아요.'],
];

export const SORTS = [
  { id: 'editor', label: '에디터 추천순' },
  { id: 'index', label: '위클리 인덱스순' },
  { id: 'priceAsc', label: '낮은 가격순' },
  { id: 'priceDesc', label: '높은 가격순' },
  { id: 'off', label: '할인율 높은순' },
  { id: 'year', label: '등장 연도순' },
  { id: 'name', label: '브랜드 이름순' },
];

const SUBCAT = new Map(TAX.cat.flatMap((c) => c.subs.map((x) => [x.id, c.id])));
/**
 * Every item. Two kinds: those with our own notes, and those with facts only (fx: 1), which have no mood, occasion,
 * level, logo, season, note or tip. The age range follows one rule for all of them (age.js).
 */
const BRAND_IDS = RAW_BRANDS.map((b) => b.id); const catOf = (x) => SUBCAT.get(x);
/**
 * All items. At the start only those the first screen needs (our own notes, the faces of the categories); the many
 * thousands known by facts only join right after it (loadDetails). What is worked out from all items is worked out
 * again then: such code registers itself with onGrow.
 */
export const PRODUCTS = unpack(RAW_ROWS, BRAND_IDS, catOf); RAW_ROWS.rows.length = 0;
const growers = [];
/** f(new items) runs when the rest of the items has arrived. */
export const onGrow = (f) => { growers.push(f); };
const agesOfBrands = () => { // a brand's ages: the same rule for the middle price of what it makes
  const by = new Map();
  for (const p of PRODUCTS) if (p.a.length) { if (!by.has(p.b)) by.set(p.b, []); by.get(p.b).push(p.p || p.gp); }
  for (const b of RAW_BRANDS) { b.m ||= []; const l = (by.get(b.id) || []).sort((x, y) => x - y); b.a = l.length ? ageOf({ c: 'bag', p: l[l.length >> 1], m: b.m }) : []; }
};
for (const p of PRODUCTS) p.a = ageOf(p);
agesOfBrands();
/**
 * Read right after the first screen: all other items, the long texts of those with our own notes, the reviews, and the
 * first picture of every item. Every screen but the home screen needs them; the router calls this first (app.js).
 * What only an item's own page shows (facts and further pictures) is read when the item is opened: loadItems.
 */
/** What published reviews and real buyers say, by item id (voices.js). Filled together with the details. */
export let VOICES = {};
/** Shops and department stores that list a brand: { brand id: [[shop, address]] } (shops.js). Filled together with the details. */
export let SHOPS_OF = {};
/** Outer size of a bag, by item id: "width height depth" in cm (sizes.js). Filled together with the details. */
export let SIZES = {};
/** An item without a picture -> [the same model that has one, what differs] (sib.js). Filled together with the details. */
export let SIB = {};
/** Further preview pictures (angles, colours) by item id; filled by loadItems. */
export const OFF_MORE = {};
/** Author, licence, its address and the page of a freely licensed picture that is shown from Wikimedia Commons; filled by loadItems. */
export const FREE = {};
const fill = (p, [note, tip, spec, h, rest, ps, kw, al, cn, st], W) => {
  p.ed.note = note; p.ed.tip = tip; p.ed.kw = kw || []; p.spec = spec;
  if (rest) p.src = W.h[h] + rest;
  if (ps) p.pSrc = W.ps[ps];
  if (al) p.al = al;
  if (cn) p.cn = cn;
  if (st) p.st = st;
};
let details = null; const nOwn = PRODUCTS.length;
export let detailsReady = false;
/** Lets a tap or a drawing in between two pieces of work. */
const breathe = () => new Promise((r) => { setTimeout(r, 0); });
const readAll = async () => {
  const files = Array.from({ length: SUMMARY.parts }, (_, k) => Promise.all([import(`./d/m${k}.js`), import(`./d/o${k}.js`)]));
  const [{ RAW_DETAILS, WORDS }, v, sh, sb, sz] = await Promise.all([import('./details.js'), import('./voices.js'), import('./shops.js'), import('./sib.js'), import('./sizes.js')]);
  const late = [];
  for (const f of files) {
    const [{ M }, { O }] = await f;
    for (let i = 0; i < M.rows.length; i += 2000) {
      unpack({ dict: M.dict, rows: M.rows.slice(i, i + 2000) }, BRAND_IDS, catOf).forEach((p, j) => { p.a = ageOf(p); if (O[i + j]) OFF[p.id] = O[i + j]; late.push(p); });
      await breathe();
    }
    M.rows.length = 0; O.length = 0; // read: no second copy in memory
  }
  for (const p of late) PRODUCTS.push(p);
  VOICES = v.VOICES; SHOPS_OF = sh.SHOPS; SIB = sb.SIB; SIZES = sz.SIZES;
  RAW_DETAILS.forEach((r, i) => fill(PRODUCTS[i], r, WORDS));
  agesOfBrands();
  for (const f of growers) { await f(late); await breathe(); }
  detailsReady = true;
};
export const loadDetails = () => { details ||= readAll().catch((e) => { details = null; throw e; }); return details; };
// ---- one file of facts and one of pictures for every PER items, in the order of PRODUCTS
const parts = new Map(); // number -> promise, then true
let place = new Map(); // id -> number of its file
const partOf = (id) => { if (place.size !== PRODUCTS.length) place = new Map(PRODUCTS.map((p, i) => [p.id, Math.floor(i / PER)])); return place.get(id) ?? -1; };
/** Are the facts of these items here? (An unknown id needs none.) */
export const itemsReady = (ids) => ids.every((id) => { const n = partOf(id); return n < 0 || parts.get(n) === true; });
/** Reads the facts and all pictures of these items. */
export const loadItems = (ids) => Promise.all([...new Set(ids.map(partOf))].filter((n) => n >= 0 && parts.get(n) !== true).map((n) => {
  if (!parts.has(n)) {
    parts.set(n, Promise.all([import(`./d/f${n}.js`), import(`./d/p${n}.js`)]).then(([{ F, W }, { MORE, CR }]) => {
      F.forEach((r, i) => { const at = n * PER + i; if (at >= nOwn) fill(PRODUCTS[at], r, W); });
      Object.assign(OFF_MORE, MORE); Object.assign(FREE, CR); parts.set(n, true);
    }).catch((e) => { parts.delete(n); throw e; }));
  }
  return parts.get(n);
}));
export const BRANDS = RAW_BRANDS;
/** Has a licensed photo of ours (media.js). */
export const ownPhoto = (p) => p.id in PHOTOS;
/** Has any picture to show: a licensed photo or the preview of the brand's page. */
export const hasPhoto = (p) => (p.fx && (p.ph === 2 || (OFFICIAL && p.ph === 1))) || ownPhoto(p) || (OFFICIAL && p.id in OFF);
/** Has a picture to show, be it that of the same model in another material, colour or size. */
export const showsPhoto = (p) => hasPhoto(p) || p.id in SIB;
// Categories with at least one item (all of them once the catalogue is complete).
export const LISTED_CATS = TAX.cat.filter((c) => SUMMARY.cats.includes(c.id));

// ------------------------------------------------------------------------------------------
// Themes: named filters. `grp` groups them on the theme list; the rule is shown on each theme page.
// ------------------------------------------------------------------------------------------
export const THEMES = [
  { id: 'first', grp: '처음이라면', ko: '첫 명품', desc: '300만원 이하, 입문 레벨 상품만 골랐어요.', f: { lv: ['entry'], pr: ['b1', 'b2', 'b3', 'b4', 'b5'] } },
  { id: 'first-bag', grp: '처음이라면', ko: '첫 가방', desc: '처음 사기에 부담이 덜한 가방이에요.', f: { c: ['bag'], lv: ['entry'] } },
  { id: 'first-watch', grp: '처음이라면', ko: '첫 기계식 시계', desc: '1,000만원 아래에서 시작하는 시계예요.', f: { c: ['watch'], pr: ['b3', 'b4', 'b5', 'b6', 'b7'] } },
  { id: 'first-jewelry', grp: '처음이라면', ko: '첫 주얼리', desc: '300만원 이하 반지, 목걸이, 팔찌, 귀걸이예요.', f: { c: ['jewelry'], pr: ['b1', 'b2', 'b3', 'b4', 'b5'] } },
  { id: 'under50', grp: '처음이라면', ko: '50만원으로 시작하기', desc: '향수, 립, 소품처럼 50만원 이하로 고를 수 있는 것들이에요.', f: { pr: ['b1', 'b2'] } },
  { id: 'small-leather', grp: '처음이라면', ko: '가죽 소품부터', desc: '지갑, 카드지갑, 키링처럼 매일 쓰는 소품이에요.', f: { s: ['wallet', 'cardholder', 'pouch', 'keyring', 'tech'] } },
  { id: 'quiet', grp: '스타일', ko: '콰이어트 럭셔리', desc: '로고가 거의 보이지 않는 상품이에요.', f: { lg: ['none'], m: ['quiet'] } },
  { id: 'logo', grp: '스타일', ko: '로고 플레이', desc: '로고와 패턴이 한눈에 보이는 상품이에요.', f: { lg: ['bold'] } },
  { id: 'oldmoney', grp: '스타일', ko: '올드머니 옷장', desc: '니트, 블레이저, 로퍼처럼 오래 입는 옷과 신발이에요.', f: { m: ['oldmoney'], c: ['clothing', 'shoes', 'acc'] } },
  { id: 'ballet', grp: '스타일', ko: '발레코어', desc: '발레 플랫과 리본, 가벼운 니트 무드예요.', f: { m: ['ballet', 'romantic'], c: ['shoes', 'clothing', 'acc'] } },
  { id: 'gorp', grp: '스타일', ko: '고프코어 아우터', desc: '기능성 소재와 등산복 디테일의 옷이에요.', f: { m: ['gorp', 'sporty'], c: ['clothing', 'shoes'] } },
  { id: 'avant', grp: '스타일', ko: '아방가르드 디자이너', desc: '형태와 재단이 독특한 옷과 신발이에요.', f: { m: ['avant', 'dark'] } },
  { id: 'vintage', grp: '스타일', ko: '빈티지 무드', desc: '옛 디자인을 다시 꺼낸 상품이에요.', f: { m: ['vintage'] } },
  { id: 'preppy', grp: '스타일', ko: '프레피', desc: '카디건, 로퍼, 체크처럼 학교 교복에서 온 스타일이에요.', f: { m: ['preppy'] } },
  { id: 'guest', grp: '상황', ko: '하객룩', desc: '결혼식처럼 차려입는 자리에 맞춰 골랐어요.', f: { o: ['formal'], c: ['bag', 'clothing', 'shoes'] } },
  { id: 'wedding', grp: '상황', ko: '예물 고르기', desc: '예물로 살펴볼 만한 반지, 시계, 주얼리예요.', f: { o: ['wedding'] } },
  { id: 'office', grp: '상황', ko: '출근 가방', desc: '노트북이나 서류까지 고려한 출근용 가방이에요.', f: { o: ['office', 'meeting'], c: ['bag'] } },
  { id: 'suitup', grp: '상황', ko: '비즈니스 정장', desc: '수트, 셔츠, 더비 슈즈, 넥타이를 모았어요.', f: { s: ['suit', 'blazer', 'shirt', 'derby', 'monk', 'tie', 'cuff'], g: ['M'] } },
  { id: 'party', grp: '상황', ko: '연말 모임', desc: '클러치, 이브닝백, 반짝이는 주얼리와 구두예요.', f: { o: ['party'] } },
  { id: 'voyage', grp: '상황', ko: '여행 동반', desc: '여행 갈 때 챙기기 좋은 가방과 소품이에요.', f: { o: ['travel'] } },
  { id: 'resort', grp: '상황', ko: '휴양지 짐 싸기', desc: '라피아 백, 샌들, 수영복, 선글라스를 모았어요.', f: { o: ['resort'] } },
  { id: 'gift', grp: '선물', ko: '선물하기 좋은', desc: '100만원 이하라 선물로 고르기 좋아요.', f: { o: ['gift'], pr: ['b1', 'b2', 'b3'] } },
  { id: 'gift-parents', grp: '선물', ko: '부모님 선물', desc: '부모님 세대가 쓰기 편한 상품을 골랐어요.', f: { o: ['parents'] } },
  { id: 'gift-him', grp: '선물', ko: '남성 선물 100만원 이하', desc: '지갑, 넥타이, 향수처럼 고르기 쉬운 남성 선물이에요.', f: { g: ['M'], pr: ['b1', 'b2', 'b3'] } },
  { id: 'selfgift', grp: '선물', ko: '나에게 주는 선물', desc: '승진이나 생일처럼 기념할 일에 살펴볼 상품이에요.', f: { o: ['selfgift'] } },
  { id: 'layer', grp: '품목', ko: '레이어드 주얼리', desc: '여러 개 겹쳐 하기 좋은 주얼리예요.', f: { c: ['jewelry'], o: ['layer'] } },
  { id: 'winter', grp: '품목', ko: '겨울 아우터', desc: '코트, 패딩, 시어링을 모았어요.', f: { s: ['coat', 'down', 'shearling', 'parka', 'cape'] } },
  { id: 'trench', grp: '품목', ko: '트렌치와 가벼운 재킷', desc: '간절기에 입는 트렌치코트와 재킷이에요.', f: { s: ['trench', 'blazer', 'blouson', 'denimjk', 'leatherjk', 'tweed'] } },
  { id: 'cashmere', grp: '품목', ko: '캐시미어', desc: '캐시미어로 만든 니트, 코트, 머플러예요.', f: { mt: ['cashmere', 'vicuna'] } },
  { id: 'weave', grp: '품목', ko: '엮은 가죽과 라피아', desc: '가죽 끈이나 라피아를 엮어 만든 상품이에요.', f: { pt: ['woven'] } },
  { id: 'flats', grp: '품목', ko: '굽 낮은 신발', desc: '로퍼, 발레 플랫, 메리제인을 모았어요.', f: { s: ['loafer', 'flats', 'maryjane', 'driving', 'derby'] } },
  { id: 'diver', grp: '품목', ko: '다이버·GMT 시계', desc: '물놀이와 여행에 맞춘 스포츠 시계예요.', f: { s: ['diver', 'gmt'] } },
  { id: 'smallwatch', grp: '품목', ko: '작은 시계', desc: '케이스 35mm 이하 시계만 모았어요.', f: { c: ['watch'], z: ['w1', 'w2'] } },
  { id: 'scent', grp: '품목', ko: '향으로 고르기', desc: '하우스 향수와 니치 향수, 캔들이에요.', f: { s: ['perfume', 'niche', 'candle', 'homescent'] } },
  { id: 'table', grp: '품목', ko: '식탁 위의 명품', desc: '도자기, 크리스털, 은식기를 모았어요.', f: { s: ['tableware', 'glassware', 'cutlery'] } },
  { id: 'newgen', grp: '브랜드', ko: '뉴 제너레이션', desc: '2000년 이후 설립된 브랜드의 상품이에요.', f: { er: ['new'] } },
  { id: 'korea', grp: '브랜드', ko: '한국 디자이너', desc: '한국에서 시작한 브랜드의 상품이에요.', f: { co: ['kr'] } },
  { id: 'japan', grp: '브랜드', ko: '일본 디자이너', desc: '일본에서 시작한 브랜드의 옷과 소품이에요.', f: { co: ['jp'], c: ['clothing', 'shoes', 'bag', 'acc'] } },
  { id: 'fifties', grp: '브랜드', ko: '반세기 넘은 디자인', desc: '1970년 이전에 처음 나온 모델이에요.', f: { de: ['d0', 'd1'] } },
];

// Every entry must return results (the smoke test checks this).
export const SEARCH_SUGGEST = ['첫 명품', '로고리스', '하객룩', '트렌치코트', '캐시미어', '다이버 워치', '발레 플랫', '20대 후반', '부모님 선물', '콰이어트 럭셔리', '니치 향수', '스니커즈'];
