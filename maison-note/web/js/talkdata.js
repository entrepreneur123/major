// Community: boards, the questions we ask readers, and sample posts. Questions are written by the editors and carry
// no result of their own: without a server only the reader's own vote is known, and the screens say so.
import { DEMO } from './data.js';

export const BOARDS = [['pick', '고민'], ['review', '후기'], ['price', '가격·매장'], ['care', '관리'], ['free', '자유']];

/** p: two items to choose between; o: written options. */
export const TOPICS = [
  { id: 'q-birkin-kelly', board: 'pick', t: '버킨과 켈리, 하나만 고른다면?', p: ['hermes-birkin-25', 'hermes-kelly'] },
  { id: 'q-daily-watch', board: 'pick', t: '매일 찰 시계로는 어느 쪽?', p: ['rolex-datejust-36', 'cartier-tank-must'] },
  { id: 'q-first-bag', board: 'pick', t: '첫 명품 가방, 무엇부터 보세요?', o: ['크기', '가격', '로고', '오래 들 수 있는지'] },
  { id: 'q-ring', board: 'pick', t: '매일 낄 반지로는?', p: ['cartier-trinity-ring', 'tiffany-setting-ring'] },
  { id: 'q-logo', board: 'free', t: '로고, 보이는 쪽과 숨은 쪽 중에?', o: ['보이는 쪽', '숨은 쪽', '상관없어요'] },
  { id: 'q-diver', board: 'pick', t: '물에도 차고 들어갈 시계라면?', p: ['rolex-submariner', 'omega-seamaster-diver-chrono'] },
  { id: 'q-where', board: 'price', t: '매장과 공식 온라인, 어디가 편하세요?', o: ['매장', '공식 온라인', '둘 다 봐요'] },
  { id: 'q-scent', board: 'pick', t: '선물로 받는다면 어느 향수?', p: ['chanel-no5-edp', 'le-labo-santal-33'] },
  { id: 'q-gift', board: 'price', t: '부모님 선물 예산은 어느 정도로 잡으세요?', o: ['50만 원 아래', '50–100만 원', '100–300만 원', '300만 원 위'] },
  { id: 'q-chrono', board: 'pick', t: '크로노그래프 하나만 둔다면?', p: ['omega-speedmaster-professional', 'rolex-cosmograph-daytona'] },
  { id: 'q-size', board: 'free', t: '가장 자주 드는 가방 크기는?', o: ['미니', '스몰', '미디엄', '라지'] },
  { id: 'q-small-hermes', board: 'pick', t: '에르메스 크로스백이라면?', p: ['hermes-constance', 'hermes-evelyne-16'] },
  { id: 'q-keep', board: 'care', t: '안 드는 가방은 어떻게 두세요?', o: ['더스트백에', '선반에 세워서', '상자째', '걸어서'] },
  { id: 'q-pen', board: 'pick', t: '선물용 만년필이라면?', p: ['montblanc-meisterstuck-149', 'pelikan-souveran-m800'] },
  { id: 'q-chair', board: 'pick', t: '거실에 의자 하나를 들인다면?', p: ['fritz-hansen-egg-chair', 'vitra-eames-lounge-chair'] },
  { id: 'q-loafer', board: 'pick', t: '토즈 로퍼, 어느 쪽?', p: ['tods-gommino-w', 'tods-suede-tassel-loafer'] },
];

const day = 864e5;
/** Shows how posts look while there are none. Always marked 예시; gone once DEMO is off. */
export const SAMPLES = DEMO ? [
  { id: 's-1', board: 'pick', t: '면접용 가방을 하나만 고르고 있어요', x: 'A4가 들어가고 로고가 작은 가방을 찾아요. 검정과 갈색 사이에서 고민 중이에요.', p: 'burberry-haymarket-tote', ago: 1, replies: ['정장이 짙은 색이면 검정이 무난해요.'] },
  { id: 's-2', board: 'price', t: '매장 가기 전에 재고를 물어보세요?', x: '전화로 재고를 알려 주는 매장과 안 알려 주는 매장이 있다고 들었어요. 다들 어떻게 하세요?', p: '', ago: 2, replies: [] },
  { id: 's-3', board: 'care', t: '스웨이드 신발에 물이 묻었을 때', x: '문지르지 말고 말린 뒤에 솔로 결을 세우라고 하던데, 더 좋은 방법이 있을까요?', p: 'tods-suede-tassel-loafer', ago: 4, replies: [] },
  { id: 's-4', board: 'review', t: '손목이 얇은데 탱크가 잘 맞을까요', x: '작은 크기와 큰 크기를 모두 차 보고 정하려고 해요. 차 보신 분 이야기가 궁금해요.', p: 'cartier-tank-must', ago: 6, replies: [] },
].map((x) => ({ ...x, nick: '예시', sample: true, ts: Date.now() - x.ago * day, replies: x.replies.map((r, i) => ({ id: `${x.id}-${i}`, x: r, nick: '예시', sample: true, ts: Date.now() - x.ago * day + 36e5 * (i + 2) })) })) : [];
