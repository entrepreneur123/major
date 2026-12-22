// App data: the catalogue (generated from tools/data/catalog/), the taxonomy, themes and sample reviews.
import { TAX } from './tax.js';
import { RAW_BRANDS, RAW_PRODUCTS } from './catalog.js';
import { PHOTOS } from './media.js';

export { TAX };
export const PRICE_NOTE = '확인한 정가에는 날짜와 출처를 적고, 확인하지 못한 가격은 숫자 대신 추정 가격대로만 보여줘요.';
/** Shows the ad spaces and sample reviews that explain the prototype. Must be false in a store release (build_android.sh checks). */
export const DEMO = true;
/** When sources, groups and prices were last gone through for this version. */
export const CHECKED = '2026년 12월';
export const INDEX_NOTE = '판매량이 아니라 메종 노트가 고른 순서예요.';
/** How the weekly order is made (index screen and info page). */
export const INDEX_HOW = [
  ['에디터 점수', '상품마다 메종 노트가 점수를 하나 매겨요. 측정한 값이 아니라 의견이에요.'],
  ['주간 순환', '점수가 비슷한 상품이 번갈아 보이도록 매주 월요일에 작은 값을 더해 순서를 바꿔요. 인기가 오르내린 결과가 아니에요.'],
  ['내 반응', '이 기기에서 위시에 담거나 품평을 쓴 상품은 조금 올라가요.'],
  ['쓰지 않는 것', '브랜드나 매장의 판매 데이터는 쓰지 않아요. 광고나 제휴로 순서가 바뀌지 않아요.'],
];

export const SORTS = [
  { id: 'editor', label: '에디터 추천순' },
  { id: 'index', label: '위클리 인덱스순' },
  { id: 'priceAsc', label: '낮은 가격순' },
  { id: 'priceDesc', label: '높은 가격순' },
  { id: 'year', label: '등장 연도순' },
  { id: 'name', label: '브랜드 이름순' },
];

export const PRODUCTS = RAW_PRODUCTS;
/**
 * The long texts of the items (spec, note, tip, sources) are in a second file, so the first screen does not
 * wait for them. Every screen but the home screen needs them; the router calls this first (app.js).
 */
let details = null;
export let detailsReady = false;
export const loadDetails = () => {
  details ||= import('./details.js').then(({ RAW_DETAILS }) => {
    RAW_DETAILS.forEach(([note, tip, spec, src, pSrc], i) => {
      const p = PRODUCTS[i];
      p.ed.note = note; p.ed.tip = tip; p.spec = spec;
      if (src) p.src = src;
      if (pSrc) p.pSrc = pSrc;
    });
    detailsReady = true;
  }).catch((e) => { details = null; throw e; });
  return details;
};
export const BRANDS = RAW_BRANDS;
export const hasPhoto = (p) => p.id in PHOTOS;
// Categories with at least one item (all of them once the catalogue is complete).
export const LISTED_CATS = TAX.cat.filter((c) => PRODUCTS.some((p) => p.c === c.id));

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

// ------------------------------------------------------------------------------------------
// Example comments so reviewers can see the comment UI populated. They are shown with an
// "예시" badge and must be removed before launch (fabricated reviews are not allowed).
// ------------------------------------------------------------------------------------------
export const SEED_COMMENTS = {
  'chanel-classic-1112': [
    { id: 's1', nick: '예시 · 라운지', own: 'own', r: 5, crit: { d: 5, u: 4, v: 5 }, text: '체인이 무거울까 봐 걱정했는데 막상 메 보니 괜찮았어요. 다만 램스킨이라 처음 몇 달은 긁힐까 봐 조심조심 들고 다녔네요.', ts: 1765000000000 },
    { id: 's2', nick: '예시 · 아틀리에', own: 'want', r: 4, crit: { d: 5, u: 3, v: 4 }, text: '캐주얼에 들기엔 너무 차려입은 느낌일까 봐 고민 중이에요. 데님이랑 매치한 사진 있으면 보고 싶어요.', ts: 1765500000000 },
  ],
  'cartier-love-bracelet': [
    { id: 's3', nick: '예시 · 메종', own: 'own', r: 5, crit: { d: 5, u: 5, v: 5 }, text: '매일 차고 있어서 이제는 빼는 걸 잊어요. 스크래치는 꽤 생기는데 그냥 그러려니 하게 되더라고요.', ts: 1765100000000 },
  ],
  'vca-vintage-alhambra-pendant': [
    { id: 's4', nick: '예시 · 살롱', own: 'own', r: 5, crit: { d: 5, u: 5, v: 4 }, text: '짧은 체인 하나 더해서 겹쳐 했더니 훨씬 자주 하게 됐어요. 단독으로만 할 땐 좀 심심했거든요.', ts: 1765200000000 },
    { id: 's5', nick: '예시 · 갤러리', own: 'want', r: 4, crit: { d: 5, u: 4, v: 4 }, text: '자개랑 오닉스 중에 고민 중이에요. 피부가 밝은 편이면 어떤 게 더 나을까요?', ts: 1765600000000 },
  ],
  'maxmara-101801': [
    { id: 's6', nick: '예시 · 클래식', own: 'own', r: 5, crit: { d: 5, u: 5, v: 5 }, text: '몇 해째 겨울마다 입고 있어요. 어깨가 넉넉해서 안에 두꺼운 니트 입어도 괜찮고요. 밝은 색이라 목 부분에 파운데이션 묻는 건 신경 쓰여요.', ts: 1765300000000 },
  ],
  'the-row-margaux-15': [
    { id: 's7', nick: '예시 · 미니멀', own: 'want', r: 4, crit: { d: 5, u: 4, v: 4 }, text: '로고 없는 게 마음에 들어서 오래 들 것 같아요. 실제로 들어 보신 분, 무게는 어떤가요?', ts: 1765400000000 },
  ],
  'miumiu-satin-ballerinas': [
    { id: 's8', nick: '예시 · 발레', own: 'own', r: 4, crit: { d: 5, u: 3, v: 3 }, text: '예쁜데 새틴이라 비 오는 날은 못 신어요. 흰 양말이랑 신을 때가 제일 귀여워요.', ts: 1765700000000 },
  ],
  'rolex-submariner-date': [
    { id: 's9', nick: '예시 · 다이버', own: 'own', r: 5, crit: { d: 5, u: 5, v: 4 }, text: '평일엔 수트, 주말엔 티셔츠에 그대로 차요. 생각보다 두께감이 있어서 소매가 딱 맞는 셔츠에는 걸리는 편이에요.', ts: 1766000000000 },
    { id: 's10', nick: '예시 · 워치', own: 'want', r: 4, crit: { d: 5, u: 4, v: 3 }, text: '날짜 창 있는 모델과 없는 모델 사이에서 고민 중이에요. 차고 계신 분들, 날짜를 실제로 자주 보시나요?', ts: 1766100000000 },
  ],
  'dior-saddle': [
    { id: 's11', nick: '예시 · 데일리', own: 'own', r: 4, crit: { d: 5, u: 3, v: 4 }, text: '모양이 예뻐서 들 때마다 기분은 좋은데 입구가 좁아요. 카드지갑이랑 립 정도만 넣고 다녀요.', ts: 1766200000000 },
    { id: 's12', nick: '예시 · 스트릿', own: 'want', r: 4, crit: { d: 4, u: 3, v: 3 }, text: '오블리크 패턴이 너무 눈에 띌까 봐 고민돼요. 무늬 없는 옷에만 맞추면 괜찮을까요?', ts: 1766300000000 },
  ],
  'cartier-tank-must': [
    { id: 's13', nick: '예시 · 오피스', own: 'own', r: 5, crit: { d: 5, u: 4, v: 4 }, text: '시계를 잘 안 차던 사람인데 얇고 가벼워서 매일 차게 됐어요. 가죽 스트랩이라 여름엔 땀이 조금 신경 쓰여요.', ts: 1766400000000 },
  ],
  'hermes-kelly': [
    { id: 's14', nick: '예시 · 살롱', own: 'want', r: 5, crit: { d: 5, u: 3, v: 3 }, text: '매장에서 처음 들어 봤는데 생각보다 단단하고 묵직했어요. 오래 들고 걸으면 손목이 좀 피곤할 것 같아요.', ts: 1766500000000 },
  ],
  'montblanc-meisterstuck-149': [
    { id: 's15', nick: '예시 · 서재', own: 'own', r: 4, crit: { d: 5, u: 4, v: 3 }, text: '선물 받아서 중요한 서명할 때만 꺼내요. 크고 묵직해서 손이 작은 편이면 한 사이즈 작은 모델이 더 맞을 수도 있어요.', ts: 1766600000000 },
  ],
  'omega-speedmaster-professional': [
    { id: 's16', nick: '예시 · 크로노', own: 'own', r: 5, crit: { d: 5, u: 4, v: 4 }, text: '태엽을 손으로 감는 게 처음엔 번거로웠는데 지금은 아침마다 감는 게 습관이 됐어요.', ts: 1766700000000 },
  ],
  'hermes-silk-tie': [
    { id: 's17', nick: '예시 · 수트', own: 'own', r: 4, crit: { d: 4, u: 5, v: 4 }, text: '출근할 때 제일 자주 매는 타이예요. 실크가 도톰해서 매듭이 예쁘게 잡혀요.', ts: 1766800000000 },
  ],
};
