// What may not be posted (reviews, community). Checked on the device before saving; a server has to check again.
const BLOCK = [
  [/(https?:\/\/|www\.)\S+/i, '외부 링크는 등록할 수 없어요.'],
  [/\b[\w.+-]+@[\w-]+\.[\w.]+\b/, '이메일 주소는 등록할 수 없어요.'],
  [/(01[016789]|0\d{1,2})[-.\s]?\d{3,4}[-.\s]?\d{4}/, '전화번호는 등록할 수 없어요.'],
  [/[a-z0-9-]{3,}\.(com|net|org|kr|io|me|shop|store|site|xyz|link)(?![a-z])/i, '외부 링크는 등록할 수 없어요.'],
  [/(팝니다|직거래|택포|쿨거래|네고\s?(가능|불가)|카톡\s*(주세요|주셈|문의)|오픈\s?채팅)/, '사고파는 글은 등록할 수 없어요.'],
  [/(레플리카|짝퉁|미러급|정품급|SA급)/i, '가품 이야기는 등록할 수 없어요.'],
  [/(씨발|(^|\s)시발(?!점|역)|ㅅㅂ|병신|ㅂㅅ|개새끼|좆|지랄)/, '욕설은 등록할 수 없어요.'],
];
/** The reason a text is refused, or ''. */
export const blocked = (text) => BLOCK.find(([re]) => re.test(text))?.[1] || '';
/** The reason a nickname is refused, or ''. */
export const badNick = (v) => ([...v].length < 2 ? '닉네임을 2자 이상 적어 주세요.' : /^(예시|sample|\u30b5\u30f3\u30d7\u30eb|\u793a\u4f8b)/i.test(v) ? "'예시'로 시작하는 닉네임은 쓸 수 없어요."
  : /(운영자|운영진|관리자|편집부|메종\s*노트|maison\s*note|admin)/i.test(v) ? '운영자로 보이는 닉네임은 쓸 수 없어요.' : blocked(v));
