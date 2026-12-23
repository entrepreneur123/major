// One rule for the age range of every item, so that no two items are treated differently: the price sets where the range
// starts, the style moves an end of it. It is MAISON NOTE's suggestion, not a limit and not the brand's word.
export const AGES = ['20e', '20l', '30e', '30l', '40', '50', '60'];
/** Things worn or carried. A plate, a car or a bottle has no age range. */
export const AGED = new Set(['bag', 'clothing', 'shoes', 'jewelry', 'watch', 'acc', 'beauty']);
const FROM = [[500000, 0], [2000000, 1], [5000000, 2], [15000000, 3], [Infinity, 4]]; // up to this price: index of the first age
const YOUNG = new Set(['street', 'y2k']); const LONG = new Set(['classic', 'oldmoney', 'quiet']);
/** The rule in words (information screen, item page). */
export const AGE_HOW = [
  ['시작 나이', '값으로 정해요. 50만원 이하는 20대 초반, 200만원 이하는 20대 후반, 500만원 이하는 30대 초반, 1,500만원 이하는 30대 후반, 그보다 비싸면 40대부터예요. 정가를 확인하지 못한 상품은 참고 범위의 가운데 값을 써요.'],
  ['끝 나이', '기본은 50대까지예요. 클래식, 올드머니, 콰이어트 럭셔리는 60대 이상까지, 스트릿이나 Y2K 무드는 30대 후반까지예요.'],
  ['적지 않는 경우', '가격을 전혀 모르는 상품, 그리고 식기, 가구, 자동차, 술처럼 나이와 상관없는 물건에는 적지 않아요.'],
];
const SETS = new Map(); // one shared list for each range
export function ageOf(p) {
  const price = p.np ? p.gp : p.p;
  if (!(price > 0) || !AGED.has(p.c)) return SETS.get('') || (SETS.set('', Object.freeze([])), SETS.get(''));
  const from = FROM.find(([max]) => price <= max)[1];
  const to = p.m.some((x) => YOUNG.has(x)) ? Math.max(3, from + 1) : p.m.some((x) => LONG.has(x)) ? 6 : 5;
  const k = `${from}${to}`;
  if (!SETS.has(k)) SETS.set(k, Object.freeze(AGES.slice(from, to + 1)));
  return SETS.get(k);
}
/** "30대 초반–50대": first and last of the range. label: id -> word. */
export const ageRange = (a, label) => (a.length > 1 ? `${label(a[0])}–${label(a[a.length - 1])}` : a.length ? label(a[0]) : '');
