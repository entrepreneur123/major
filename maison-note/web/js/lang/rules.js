// How a Korean phrase with numbers or names in it reads in the other languages. Each rule: [pattern, { en, ja, zh }]; {1} is the first
// captured part, itself translated. A function gets (parts, helpers). The first rule that fits wins; whole phrases stand in the dictionaries.
const N = '[\\d,]+'; const W = '[\\d,.]+';
const GRADE = '입문급|중급|상급|최상급';
const r = (s) => new RegExp(`^${s}$`);
const all3 = (f) => ({ en: f, ja: f, zh: f });
const CUR = { 달러: '$', 유로: '€', 파운드: '£', 캐나다달러: 'C$', 호주달러: 'A$', 디르함: 'AED ', 위안: 'CN¥', 엔: 'JP¥', 프랑: 'CHF ', 홍콩달러: 'HK$' };
const cm = (g) => `${g.filter(Boolean).join(' x ')} cm`;

export const RULES = [
  // first of all: a name may itself begin like one of the rules below (18K …)
  [r('(.+) 위시리스트에 담기'), { en: 'Save {1}', ja: '{1}をお気に入りに追加', zh: '收藏{1}' }],
  [r('(.+) 위시리스트에서 빼기'), { en: 'Remove {1} from saved', ja: '{1}をお気に入りから外す', zh: '取消收藏{1}' }],
  [r('(.+) 빼기'), { en: 'Remove {1}', ja: '{1}を外す', zh: '移除{1}' }],
  // money
  [r(`(${W}[만억])–(${W}[만억])(?: ?원)?`), all3((g, h) => h.range(g[0], g[1]))],
  [r(`(${W})–(${W})(만|억) ?원(대?)`), all3((g, h) => h.range(g[0], g[1], g[2]))],
  [r(`(${W})(만|억) ?원?`), all3((g, h) => h.krw(g[0] + g[1]))],
  [r(`(${W})(만|억)원 이하`), { en: (g, h) => `Up to ${h.krw(g[0] + g[1])}`, ja: (g, h) => `${h.krw(g[0] + g[1])}以下`, zh: (g, h) => `${h.krw(g[0] + g[1])}以下` }],
  [r(`(${W})(만|억)원 이상`), { en: (g, h) => `${h.krw(g[0] + g[1])} and up`, ja: (g, h) => `${h.krw(g[0] + g[1])}以上`, zh: (g, h) => `${h.krw(g[0] + g[1])}以上` }],
  [r(`(.+) 약 (${W}[만억]?)–(${W}[만억]) ?원`), { en: (g, h, f) => f(g[0]) && `${f(g[0])} about ${h.range(g[1], g[2])}`, ja: (g, h, f) => f(g[0]) && `${f(g[0])} 約${h.range(g[1], g[2])}`, zh: (g, h, f) => f(g[0]) && `${f(g[0])} 约${h.range(g[1], g[2])}` }],
  [r(`정가, (\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 확인`), { en: 'List price, checked {1}', ja: '定価、{1}確認', zh: '官方定价，{1}确认' }],
  [r(`정가, (\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 보도`), { en: 'List price, press report {1}', ja: '定価、{1}報道', zh: '官方定价，{1}报道' }],
  [r(`(\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 확인`), { en: 'checked {1}', ja: '{1}確認', zh: '{1}确认' }],
  [r(`(\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 보도`), { en: 'reported {1}', ja: '{1}報道', zh: '{1}报道' }],
  [r(`(${W})(달러|유로|파운드|캐나다달러|호주달러|디르함|위안|엔|프랑|홍콩달러)`), all3((g) => CUR[g[1]] + g[0])],
  [r(`약 (${W}만원)`), { en: (g, h, f) => `about ${f(g[0])}`, ja: (g, h, f) => `約${f(g[0])}`, zh: (g, h, f) => `约${f(g[0])}` }],
  [r(`(약 ${W}만원)(?: · (해외 정가))(?: · (.+))?`), all3((g, h, f) => g.filter(Boolean).map((x) => f(x) || x).join(' · '))],
  [r('(정가|해외 정가) · (.+)'), all3((g, h, f) => `${f(g[0])} · ${f(g[1]) || g[1]}`)],
  [r('(\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 기준'), { en: 'as of {1}', ja: '{1}時点', zh: '截至{1}' }],
  [r('(.+)의 공식 앱이 아니고 제휴 관계도 없어요\\.'), { en: 'Not an official app of {1}, and no partnership.', ja: '{1}の公式アプリではなく、提携もありません。', zh: '并非{1}官方应用，亦无合作关系。' }],
  // reviews
  [r(`(.+) 구매자 (${N})명`), { en: '{2} buyers at {1}', ja: '{1}の購入者{2}人', zh: '{1}买家{2}人' }],
  [r('(.+) 후기 요약'), { en: 'Summary of reviews: {1}', ja: '{1}のレビューの要約', zh: '评价摘要：{1}' }],
  // availability
  [r('공식 사이트에 있음 · (\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 확인'), { en: 'On the official site, checked {1}', ja: '公式サイトに掲載、{1}確認', zh: '官网在列，{1}确认' }],
  [r('공식 사이트 품절 · (\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 확인'), { en: 'Sold out on the official site, checked {1}', ja: '公式サイトで品切れ、{1}確認', zh: '官网售罄，{1}确认' }],
  [r('(단종|판매 종료) · ([\\d–~]+)'), { en: '{1} · {2}', ja: '{1} · {2}', zh: '{1} · {2}' }],
  [r('한정판 (.+)'), { en: 'Limited edition, {1}', ja: '限定版 {1}', zh: '限量版 {1}' }],
  [r(`색마다 (${N})개`), { en: '{1} per colour', ja: '色ごとに{1}点', zh: '每色{1}件' }],
  [r(`(${N})켤레`), { en: '{1} pairs', ja: '{1}足', zh: '{1}双' }],
  [r(`(${N})자루`), { en: '{1} pens', ja: '{1}本', zh: '{1}支' }],
  [r('(\\d{4}(?:–\\d{4})?) · (.+)'), { en: '{1} · {2}', ja: '{1} · {2}', zh: '{1} · {2}' }],
  // facts of the items that carry facts only
  [r('(\\d{4})년 (봄·여름|가을·겨울|프리폴|리조트|프리스프링)'), {
    en: (g) => `${{ '봄·여름': 'Spring–Summer', '가을·겨울': 'Autumn–Winter', 프리폴: 'Pre-Fall', 리조트: 'Resort', 프리스프링: 'Pre-Spring' }[g[1]]} ${g[0]}`,
    ja: (g) => `${g[0]}年${{ '봄·여름': '春夏', '가을·겨울': '秋冬', 프리폴: 'プレフォール', 리조트: 'リゾート', 프리스프링: 'プレスプリング' }[g[1]]}`,
    zh: (g) => `${g[0]}年${{ '봄·여름': '春夏', '가을·겨울': '秋冬', 프리폴: '早秋', 리조트: '度假系列', 프리스프링: '早春' }[g[1]]}` }],
  [r(`총 (${W})캐럿`), { en: '{1} ct in total', ja: '計{1}カラット', zh: '共{1}克拉' }],
  [r(`(${W})캐럿`), { en: '{1} ct', ja: '{1}カラット', zh: '{1}克拉' }],
  [r(`(${W})초 미만`), { en: 'under {1} s', ja: '{1}秒未満', zh: '不到{1}秒' }],
  [r(`(${W})초`), { en: '{1} s', ja: '{1}秒', zh: '{1}秒' }],
  [r(`(?:시스템 |합산 )(${W}) ?(?:마력|cv|hp|PS)`), { en: '{1} hp combined', ja: '合計{1}馬力', zh: '综合{1}马力' }],
  [r(`(${W})마력`), { en: '{1} hp', ja: '{1}馬力', zh: '{1}马力' }],
  [r(`(${W})km \\(EU WLTP 복합\\)`), { en: '{1} km (EU WLTP)', ja: '{1}km（EU WLTP）', zh: '{1}公里（EU WLTP）' }],
  [r(`(?:전기 )?(${W})km \\(국내 인증\\)`), { en: '{1} km (certified in Korea)', ja: '{1}km（韓国認証）', zh: '{1}公里（韩国认证）' }],
  [r(`(${W})마일 \\(미국 추정치\\)`), { en: '{1} miles (US estimate)', ja: '{1}マイル（米国推定値）', zh: '{1}英里（美国估计值）' }],
  [r(`(?:최대 )?(${W})해리(?: \\(.+\\))?`), { en: 'up to {1} nautical miles', ja: '最大{1}海里', zh: '最多{1}海里' }],
  [r(`(${W})km/h 초과`), { en: 'over {1} km/h', ja: '{1}km/h超', zh: '超过{1}km/h' }],
  [r(`(${N})대`), { en: '{1}', ja: '{1}台', zh: '{1}台' }],
  [r(`최대 (${N})명`), { en: 'up to {1}', ja: '最大{1}人', zh: '最多{1}人' }],
  [r(`(${N})인승`), { en: '{1} seats', ja: '{1}人乗り', zh: '{1}座' }],
  [r(`리터당 (${W})g`), { en: '{1} g per litre', ja: '1リットルあたり{1}g', zh: '每升{1}克' }],
  [r(`(${W})g 기준 가격`), { en: 'price for {1} g', ja: '{1}gの価格', zh: '{1}克的价格' }],
  [r(`(${W})g (틴|상자|봉지)`), { en: (g) => `${g[0]} g ${{ 틴: 'tin', 상자: 'box', 봉지: 'bag' }[g[1]]}`, ja: (g) => `${g[0]}g ${{ 틴: '缶', 상자: '箱', 봉지: '袋' }[g[1]]}`, zh: (g) => `${g[0]}克${{ 틴: '罐装', 상자: '盒装', 봉지: '袋装' }[g[1]]}` }],
  [r(`렌즈 (${W})mm, 브리지 (${W})mm(?:, 다리 (${W})mm)?`), { en: (g) => `lens ${g[0]} mm, bridge ${g[1]} mm${g[2] ? `, temples ${g[2]} mm` : ''}`, ja: (g) => `レンズ${g[0]}mm、ブリッジ${g[1]}mm${g[2] ? `、テンプル${g[2]}mm` : ''}`, zh: (g) => `镜片${g[0]}mm，鼻梁${g[1]}mm${g[2] ? `，镜腿${g[2]}mm` : ''}` }],
  [r('(.+대(?: 초반| 후반| 이상)?)–(.+대(?: 초반| 후반| 이상)?)'), { en: '{1} – {2}', ja: '{1}〜{2}', zh: '{1}至{2}' }],
  [r(`(${N})개에는 메종 노트의 설명과 무드, 상황을 함께 적었고, 나머지 (${N})개는 브랜드가 밝힌 이름, 소재, 크기, 가격 같은 사실만 적었어요\\.`), { en: '{1} have our own notes, moods and occasions; the other {2} carry only what the maker states: name, material, size, price.', ja: '{1}点にはMAISON NOTEの説明とムード、シーンを添え、残りの{2}点はブランドが公表した名前、素材、サイズ、価格などの事実だけを書いています。', zh: '{1}件附有MAISON NOTE的介绍、风格和场合，其余{2}件只列品牌公布的名称、材质、尺寸、价格等事实。' }],
  // counts and ranks
  [r(`색상 (${N})가지`), { en: '{1} colours', ja: '{1}色', zh: '{1}种颜色' }],
  [r(`(${N})가지`), { en: '{1}', ja: '{1}色', zh: '{1}种' }],
  [r(`(${N})개 전체보기`), { en: 'See all {1}', ja: 'すべて見る（{1}）', zh: '查看全部{1}个' }],
  [r(`해외 정가 (${W}(?:달러|유로|파운드|캐나다달러|호주달러|디르함|위안|엔|프랑|홍콩달러))`), { en: (g, h, f) => `list price abroad ${f(g[0])}`, ja: (g, h, f) => `海外定価 ${f(g[0])}`, zh: (g, h, f) => `海外定价 ${f(g[0])}` }],
  [r('사진 (\\d+)'), { en: 'Photo {1}', ja: '写真{1}', zh: '照片{1}' }],
  [r('(.+) 전체보기'), { en: 'See all: {1}', ja: '{1}をすべて見る', zh: '查看全部{1}' }],
  [r(`모든 브랜드의 (.+?) (${N})개 중 (${N})번째로 높은 가격`), { en: '#{3} by price of {2} {1} items across all brands', ja: '全ブランドの{1}{2}点中、価格が{3}番目', zh: '所有品牌{1}{2}件中价格第{3}高' }],
  [r(`(.+?) (${N})개 중 (${N})번째`), { en: '{1}: #{3} of {2}', ja: '{1}{2}点中{3}番目', zh: '{1}{2}件中第{3}' }],
  [r(`(${N})개 중 (${N})번째`), { en: '#{2} of {1}', ja: '{1}点中{2}番目', zh: '{1}件中第{2}' }],
  [r(`(${GRADE}), 같은 카테고리에서 가격이 아래에서 (\\d+)% 지점`), { en: '{1}, {2}% up from the lowest price in its category', ja: '{1}、同じカテゴリーの価格で下から{2}%', zh: '{1}，在同类价格中自下而上{2}%处' }],
  [r(`위에서 (${W})–(${W})%`), { en: 'Top {1}–{2}%', ja: '上位{1}–{2}%', zh: '前{1}–{2}%' }],
  [r(`위에서 (${W})%`), { en: 'Top {1}%', ja: '上位{1}%', zh: '前{1}%' }],
  [r(`(${N})개 브랜드 모두 보기`), { en: 'See all {1} brands', ja: '{1}ブランドをすべて見る', zh: '查看全部{1}个品牌' }],
  [r(`(${N})개 모두 보기`), { en: 'See all {1}', ja: '{1}点をすべて見る', zh: '查看全部{1}件' }],
  [r(`상품 (${N})개 보기`), { en: 'Show {1} items', ja: '{1}点を見る', zh: '查看{1}件商品' }],
  [r(`상품 (${N})개`), { en: '{1} items', ja: '{1}点', zh: '{1}件商品' }],
  [r(`(${N})개 전체`), { en: 'All {1}', ja: '全{1}件', zh: '全部{1}个' }],
  [r(`(${N})개 항목이 달라요`), { en: '{1} rows differ', ja: '{1}項目が違います', zh: '{1}项不同' }],
  [r(`(.+) (${W})점`), { en: '{1} {2}', ja: '{1} {2}点', zh: '{1} {2}分' }],
  [r(`(${W})점`), { en: '{1}', ja: '{1}点', zh: '{1}分' }],
  [r(`공감 (${N})`), { en: 'Helpful {1}', ja: '共感{1}', zh: '有用{1}' }],
  [r(`(${N})개`), { en: '{1}', ja: '{1}点', zh: '{1}件' }],
  [r(`댓글 (${N})`), { en: 'Replies {1}', ja: 'コメント{1}', zh: '评论{1}' }],
  [r(`후기 (${N})개?`), { en: 'Reviews {1}', ja: 'レビュー{1}', zh: '点评{1}' }],
  [r(`별점 (${W})점 \\(5점 만점\\)`), { en: '{1} out of 5', ja: '5点満点中{1}点', zh: '{1}分（满分5分）' }],
  [r(`별점 (${W})점`), { en: '{1} stars', ja: '星{1}', zh: '{1}星' }],
  [r(`상품 사진 (\\d+)장`), { en: '{1} product photos', ja: '商品写真{1}枚', zh: '{1}张商品照片' }],
  [r(`위시 (${N})`), { en: 'Saved {1}', ja: 'お気に入り{1}', zh: '收藏{1}' }],
  // years
  [r('(\\d{4})년 설립'), { en: 'Founded {1}', ja: '{1}年創業', zh: '创立于{1}年' }],
  [r('(\\d{4})년'), { en: '{1}', ja: '{1}年', zh: '{1}年' }],
  [r('(\\d{4})년대'), { en: '{1}s', ja: '{1}年代', zh: '{1}年代' }],
  [r('(\\d{4})년대 모델'), { en: '{1}s model', ja: '{1}年代のモデル', zh: '{1}年代款' }],
  [r('(\\d{4})[–-](\\d{2,4})년대'), { en: '{1}–{2}s', ja: '{1}–{2}年代', zh: '{1}–{2}年代' }],
  [r('(\\d{4})년 (\\d+)월 (?:선임|임명|취임|합류|부임)(?: 발표)? ?·?'), { en: 'since {1}.{2} ·', ja: '{1}年{2}月就任 ·', zh: '{1}年{2}月上任 ·' }],
  [r('(\\d{4})년 (?:선임|임명|취임)(?: 발표)? ?·?'), { en: 'since {1} ·', ja: '{1}年就任 ·', zh: '{1}年上任 ·' }],
  [r('(\\d+)월 (\\d+)주차'), { en: (g) => `${['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][g[0]]}, week ${g[1]}`, ja: '{1}月第{2}週', zh: '{1}月第{2}周' }],
  // sizes
  [r(`(?:약 )?(?:가로|너비|폭) ?(${W})(?: ?cm)? ?[x×,] ?(?:세로|높이|깊이) ?(${W})(?: ?cm)?(?: ?[x×,] ?(?:폭|깊이|두께|높이) ?(${W}))? ?cm`), all3(cm)],
  [r(`(?:약 )?높이 ?(${W})(?: ?cm)? ?[x×,] ?(?:지름|폭|너비) ?(${W}) ?cm`), all3(cm)],
  [r(`지름 (${W}) ?(cm|mm)`), { en: '{1} {2} across', ja: '直径{1}{2}', zh: '直径{1}{2}' }],
  [r(`높이 (${W}) ?(cm|mm)`), { en: '{1} {2} high', ja: '高さ{1}{2}', zh: '高{1}{2}' }],
  [r(`두께 (${W}) ?(cm|mm)`), { en: '{1} {2} thick', ja: '厚さ{1}{2}', zh: '厚{1}{2}' }],
  [r(`폭 (${W}) ?(cm|mm)`), { en: '{1} {2} wide', ja: '幅{1}{2}', zh: '宽{1}{2}' }],
  [r(`길이 (${W}) ?(cm|mm)`), { en: '{1} {2} long', ja: '長さ{1}{2}', zh: '长{1}{2}' }],
  [r(`드롭 (${W}(?:[–~-]${W})?) ?cm`), { en: '{1} cm drop', ja: 'ドロップ{1}cm', zh: '肩带垂长{1}cm' }],
  [r(`굽(?: 높이)? (?:약 )?(${W}) ?(cm|mm)`), { en: '{1} {2} heel', ja: 'ヒール{1}{2}', zh: '跟高{1}{2}' }],
  [r(`(${W})시간 파워리저브`), { en: '{1} h power reserve', ja: 'パワーリザーブ{1}時間', zh: '动储{1}小时' }],
  [r(`파워리저브 (?:약 )?(${W})시간`), { en: '{1} h power reserve', ja: 'パワーリザーブ{1}時間', zh: '动储{1}小时' }],
  [r(`(${W})시간`), { en: '{1} h', ja: '{1}時間', zh: '{1}小时' }],
  [r(`칼리버 ([\\w. /-]+)`), { en: 'calibre {1}', ja: 'キャリバー{1}', zh: '机芯{1}' }],
  [r(`(${W})m 방수`), { en: 'water-resistant to {1} m', ja: '{1}m防水', zh: '{1}米防水' }],
  [r('약 (.+)'), { en: 'about {1}', ja: '約{1}', zh: '约{1}' }],
  [r(`([^,·/%]+)(?<!상위) (${W})%`), { en: '{2}% {1}', ja: '{1}{2}%', zh: '{1}{2}%' }],
  [r(`(.+) (${W}) ?(mm|cm)`), { en: '{1} {2} {3}', ja: '{1} {2}{3}', zh: '{1} {2}{3}' }],
  [r(`(\\d+)K (.+)`), { en: '{1}K {2}', ja: '{1}K {2}', zh: '{1}K {2}' }],
  [r(`([\\w./–-]+(?: ?(?:mm|cm|ml|L|g|kg))?)\\((.+)\\)`), { en: '{1} ({2})', ja: '{1}（{2}）', zh: '{1}（{2}）' }],
  // messages with a number, a date or the reader's own words in them
  [r(`위시리스트에는 (${N})개까지 담을 수 있어요\\. 몇 개를 뺀 뒤 담아 주세요\\.`), { en: 'You can save up to {1} items. Remove a few first.', ja: 'お気に入りは{1}点までです。いくつか外してから追加してください。', zh: '最多可收藏{1}件，请先移除几件。' }],
  [r(`후기는 (${N})자 이상 적어 주세요\\.`), { en: 'Please write at least {1} characters.', ja: 'レビューは{1}文字以上で書いてください。', zh: '点评请至少写{1}个字。' }],
  [r(`글은 (${N})개까지 저장할 수 있어요\\.`), { en: 'You can keep up to {1} posts.', ja: '投稿は{1}件まで保存できます。', zh: '最多可保存{1}篇帖子。' }],
  [r('닉네임 (.+)'), { en: (g) => `Nickname ${g[0]}`, ja: (g) => `ニックネーム ${g[0]}`, zh: (g) => `昵称 ${g[0]}` }],
  [r('‘(.+)’에 맞는 결과가 없어요\\.'), { en: (g) => `Nothing found for ‘${g[0]}’.`, ja: (g) => `「${g[0]}」に合う結果がありません。`, zh: (g) => `没有找到“${g[0]}”的结果。` }],
  [r('검색어 (.+) 지우기'), { en: (g) => `Clear the search ${g[0]}`, ja: (g) => `検索語 ${g[0]} を消す`, zh: (g) => `清除搜索词 ${g[0]}` }],
  [r('(.+) 조건 지우기'), { en: 'Clear {1}', ja: '{1}の条件を外す', zh: '清除条件{1}' }],
  [r('(.+)에 확인한 소속이에요\\.'), { en: 'Ownership as checked in {1}.', ja: '{1}に確認した所属です。', zh: '归属于{1}确认。' }],
  [r('마지막으로 확인한 날은 (.+)이에요\\.'), { en: 'Last checked: {1}.', ja: '最終確認日は{1}です。', zh: '最后确认日期：{1}。' }],
  [r('(\\d{4})년 (\\d+)월'), { en: '{1}.{2}', ja: '{1}年{2}月', zh: '{1}年{2}月' }],
  [r('(\\d+)월 (\\d+)주차\\. 판매량이 아니라 메종 노트가 고른 순서예요\\.'), { en: 'Week {2} of month {1}. Our own order, not sales figures.', ja: '{1}月第{2}週。販売数ではなく、MAISON NOTEが選んだ順番です。', zh: '{1}月第{2}周。并非销量排名，而是本站编选的顺序。' }],
  [r(`메종 노트는 명품을 처음 알아보는 사람을 위한 큐레이션 앱이에요\\. 브랜드 (${N})개와 상품 (${N})개를 .+`), { en: 'MAISON NOTE is a guide for people who are getting to know luxury goods. It sorts {1} brands and {2} items by type, age, mood, occasion, price range and trend so that they are easy to compare.', ja: 'MAISON NOTEは、ラグジュアリーを初めて知る人のためのガイドです。{1}ブランド、{2}点の商品を、種類、年代、ムード、シーン、価格帯、トレンドで分け、比べやすくまとめています。', zh: 'MAISON NOTE是面向奢侈品初学者的指南。将{1}个品牌、{2}件商品按种类、年龄、风格、场合、价格区间和趋势分类，便于比较。' }],
  [r('(.+)\\. 메종 노트에 실린 모든 브랜드의 (.+)[을를] 가격순으로 세웠을 때 (.+) 브랜드 (\\d+)개가 놓이는 자리예요\\.'), { en: '{1}. Where it stands when the {2} of all brands here are lined up by price.', ja: '{1}。掲載する全ブランドの{2}を価格順に並べたときの位置です。', zh: '{1}。将本站所有品牌的{2}按价格排列后所处的位置。' }],
  [r('버전 ([\\w.-]+) \\(프로토타입\\)'), { en: 'Version {1} (prototype)', ja: 'バージョン{1}（プロトタイプ）', zh: '版本{1}（原型）' }],
  [r('(.+) 공식 사이트가 공유용으로 내놓은 이미지를 그 사이트에서 바로 불러와 보여 줘요\\. .+'), { en: 'The image that the official {1} site offers for sharing, loaded straight from that site. The rights belong to {1}; MAISON NOTE does not copy or store it.', ja: '{1}公式サイトが共有用に公開している画像を、そのサイトから直接読み込んで表示しています。写真の権利は{1}にあり、MAISON NOTEは複製も保存もしません。', zh: '图片为{1}官网用于分享的图片，直接从该网站加载显示。图片权利归{1}所有，MAISON NOTE不复制也不保存。' }],
  // the price note, one sentence at a time
  [r('(\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 확인했어요\\.'), { en: 'Checked {1}.', ja: '{1}に確認しました。', zh: '{1}确认。' }],
  [r('(\\d{4}\\.\\d{2}(?:\\.\\d{2})?) 보도했어요\\.'), { en: 'Reported {1}.', ja: '{1}の報道です。', zh: '{1}报道。' }],
  [r('브랜드 공식 온라인 스토어의 (.+) 가격이에요\\.'), { en: 'Price in the brand’s own online shop ({1}).', ja: 'ブランド公式オンラインストア（{1}）の価格です。', zh: '品牌官方网店（{1}）的价格。' }],
  [r('브랜드 공식 한국 사이트의 검색 결과에 나온 가격.*이에요\\.'), { en: 'Price of the brand’s own Korean site, as shown in search results.', ja: 'ブランド韓国公式サイトの価格（検索結果の表示）です。', zh: '品牌韩国官网价格（搜索结果显示）。' }],
  [r('브랜드 공식 한국 사이트 가격.*이에요\\.'), { en: 'Price on the brand’s own Korean site.', ja: 'ブランド韓国公式サイトの価格です。', zh: '品牌韩国官网价格。' }],
  [r('(?:언론|잡지) 보도\\(([^,]+), (\\d{4})년 (\\d+)월.*(?:이에요|예요)\\.'), { en: 'From a press report ({1}, {2}.{3}).', ja: '報道（{1}、{2}年{3}月）による価格です。', zh: '价格来自媒体报道（{1}，{2}年{3}月）。' }],
  [r('(.+?)(?: 한국)? 공식 ?(?:홈페이지|사이트|온라인|몰|부티크)[^(]*\\(.*?(\\d{4})년 (\\d+)월.*(?:이에요|예요)\\.'), { en: 'From the official {1} site, checked {2}.{3}.', ja: '{1}公式サイトの価格です（{2}年{3}月確認）。', zh: '价格来自{1}官网（{2}年{3}月确认）。' }],
  [r('([^(]+)\\(.*?(\\d{4})년 (\\d+)월.*(?:이에요|예요)\\.'), { en: 'From the shop {1}, checked {2}.{3}.', ja: '販売店{1}の価格です（{2}年{3}月確認）。', zh: '价格来自销售商{1}（{2}年{3}月确认）。' }],
  [r('(.+?)(?: 한국)? 공식 ?(?:홈페이지|사이트|온라인|몰|부티크).*(?:이에요|예요)\\.'), { en: 'From the official {1} site.', ja: '{1}公式サイトの価格です。', zh: '价格来自{1}官网。' }],
  [r('(.+[^ ]) \\(([^()]+)\\)'), { en: '{1} ({2})', ja: '{1}（{2}）', zh: '{1}（{2}）' }],
  // sentences with a value in them
  [r('구글에서 (.+) 안만 검색해요'), { en: 'Searches only {1} on Google', ja: 'Googleで{1}の中だけを検索します', zh: '在Google中仅搜索{1}' }],
  [r('판매처 페이지 · (.+)'), { en: 'Shop page · {1}', ja: '販売店のページ · {1}', zh: '销售页面 · {1}' }],
  [r('(.+) 공식 사이트에서 사진, 색상, 재고 보기'), { en: 'Photos, colours and stock on the {1} site', ja: '{1}公式サイトで写真、色、在庫を見る', zh: '在{1}官网查看照片、颜色和库存' }],
  [r(`예시 후기 (${N})개 포함 · 직접 쓴 후기는 이 기기에만 저장돼요`), { en: 'Includes {1} samples · reviews you write stay on this device', ja: 'サンプルレビュー{1}件を含む · 自分で書いたレビューはこの端末にだけ保存されます', zh: '含{1}条示例点评 · 您写的点评只保存在本设备上' }],
  [r('\\). 같은 등급 안에서는 상품이 많은 순서예요\\. 소속은 (.+)에 확인했어요\\.'), { en: '). Within a level, brands with more items come first. Ownership was checked in {1}.', ja: ')。同じ等級の中では商品数の多い順です。所属は{1}に確認しました。', zh: ')。同级别内按商品数量排序。归属于{1}确认。' }],
  [r('브랜드 등급 (.+), 같은 등급 브랜드 보기'), { en: 'Brand level: {1}. See brands of this level', ja: 'ブランド等級{1}、同じ等級のブランドを見る', zh: '品牌级别{1}，查看同级别品牌' }],
  [r('(?:(.+) )?가격대 상위 (\\d+)%'), { en: '{1} prices: top {2}%', ja: '{1}価格帯 上位{2}%', zh: '{1}价格位于前{2}%' }],
  [r('(?:(.+) )?가격대 (중간|낮은 편)'), { en: '{1} prices: {2}', ja: '{1}価格帯 {2}', zh: '{1}价格{2}' }],
  [r(`(.+), 같은 카테고리에서 가격이 아래에서 (\\d+)% 지점`), { en: '{1}, at {2}% from the lowest price in its category', ja: '{1}、同じカテゴリーの価格で下から{2}%の位置', zh: '{1}，在同类商品价格中位于从低到高{2}%处' }],
  [r(`(${N})개 중 (${N})번째`), { en: 'no. {2} of {1}', ja: '{1}点中{2}番目', zh: '{1}件中第{2}' }],
  [r(`(.+) (${N})개 중 (${N})번째`), { en: '{1}: no. {3} of {2}', ja: '{1}{2}点中{3}番目', zh: '{1}{2}件中第{3}' }],
  [r(`(.+) (${N})개 중 (${N})번째로 높은 가격`), { en: '{1}: {3} of {2} by price, highest first', ja: '{1}{2}点中{3}番目に高い価格', zh: '{1}{2}件中价格第{3}高' }],
  [r('(.+?)(?:으로|로) 알려진 브랜드'), { en: 'Brands known for {1}', ja: '{1}で知られるブランド', zh: '以{1}闻名的品牌' }],
  [r('(.+)도 잘하는 브랜드'), { en: 'Also known for {1}', ja: '{1}も得意なブランド', zh: '同样擅长{1}的品牌' }],
  [r(`(.+)\\. 메종 노트에 실린 모든 브랜드의 (.+)을 가격순으로 세웠을 때 (.+) (${N})개가 놓이는 자리예요\\.`), { en: '{1}. This is where the {4} items ({3}) stand when all {2} in MAISON NOTE are lined up by price.', ja: '{1}。MAISON NOTEに載るすべての{2}を価格順に並べたときの、{3}{4}点の位置です。', zh: '{1}。将MAISON NOTE收录的所有{2}按价格排列时，{3}{4}件所处的位置。' }],
  [r('다른 (.+)'), { en: 'Other {1}', ja: 'ほかの{1}', zh: '其他{1}' }],
  [r('아직 (.+) 상품이 없어요\\.'), { en: 'No {1} items yet.', ja: '{1}の商品はまだありません。', zh: '暂无{1}商品。' }],
  [r(`(${N})개 브랜드 모두 보기`), { en: 'See all {1} brands', ja: '{1}ブランドをすべて見る', zh: '查看全部{1}个品牌' }],
  [r(`담은 (${N})개 중 정가를 확인한 (${N})개의 합계예요\\.`), { en: 'Total of the {2} items with a confirmed price, out of {1} saved.', ja: 'お気に入り{1}点のうち、定価を確認できた{2}点の合計です。', zh: '已收藏{1}件中，已确认定价的{2}件合计。' }],
  [r('(.+)에 확인한 기사와 리포트로 정리했어요\\. 판매량 순위가 아니고, 모든 항목에 출처가 있어요\\.'), { en: 'Based on articles and reports read on {1}. This is no sales ranking, and every entry names its source.', ja: '{1}に確認した記事とレポートをもとにまとめました。販売ランキングではなく、すべての項目に出典があります。', zh: '根据{1}核实的报道和报告整理。并非销量排名，每条均注明来源。' }],
  [r('링크, 연락처, 사고파는 글과 욕설은 걸러요\\. (.+)'), { en: 'Links, contact details, buying or selling and insults are not allowed. {1}', ja: 'リンク、連絡先、売買の投稿、暴言は投稿できません。{1}', zh: '禁止发布链接、联系方式、买卖信息和辱骂内容。{1}' }],
  [r('상품 정보는 (.+)에 위 페이지에서 확인했어요\\. (.+)'), { en: 'Item details were checked on the page above in {1}. {2}', ja: '商品情報は{1}に上のページで確認しました。{2}', zh: '商品信息于{1}在上述页面核实。{2}' }],
  [r('(.+) 전체 가격과 견준 메종 노트의 구분이에요\\.'), { en: 'Our own grouping, compared with all prices in {1}.', ja: '{1}全体の価格と比べたMAISON NOTE独自の区分です。', zh: 'MAISON NOTE根据{1}整体价格所作的划分。' }],
  [r('닉네임 (바꾸기|정하기)'), { en: 'Choose a nickname', ja: 'ニックネームを決める', zh: '设置昵称' }],
  [r(`브랜드 로고 \\((${N})개?\\)`), { en: 'Brand logos ({1})', ja: 'ブランドロゴ（{1}）', zh: '品牌标志（{1}）' }],
  [r('(.+) 소개'), { en: 'About {1}', ja: '{1}の紹介', zh: '{1}介绍' }],
  [r('(.+) 삭제'), { en: 'Delete {1}', ja: '{1}を削除', zh: '删除{1}' }],
  // photos, saving, links
  [r('(.+), 사진 준비 중'), { en: '{1}, photo to come', ja: '{1}、写真準備中', zh: '{1}，照片准备中' }],
  [r('(.+) 사진 (\\d+)/(\\d+)'), { en: '{1}, photo {2} of {3}', ja: '{1}の写真{2}/{3}', zh: '{1}照片{2}/{3}' }],
  [r('(.+) 사진 (\\d+)/(\\d+), (.+)'), { en: '{1}, photo {2} of {3}, {4}', ja: '{1}の写真{2}/{3}、{4}', zh: '{1}照片{2}/{3}，{4}' }],
  [r('(.+) 사진'), { en: 'Photo of {1}', ja: '{1}の写真', zh: '{1}的照片' }],
  [r('사진 (\\d+)'), { en: 'Photo {1}', ja: '写真{1}', zh: '照片{1}' }],
  [r('사진 ([^가-힣]+) ·'), { en: 'Photo {1} ·', ja: '写真 {1} ·', zh: '照片 {1} ·' }],
  [r('(.+) 공식 홈페이지'), { en: '{1} official site', ja: '{1} 公式サイト', zh: '{1}官网' }],
  [r('(.+)에서 보기'), { en: 'View at {1}', ja: '{1}で見る', zh: '在{1}查看' }],
  [r('(.+) 브랜드 보기'), { en: '{1}, brand page', ja: '{1}のブランドページ', zh: '{1}品牌页' }],
  [r('(.+) 상품 보기'), { en: '{1} items', ja: '{1}の商品を見る', zh: '查看{1}商品' }],
  [r('(.+?)(?:으로|로) 유명한 브랜드'), { en: 'Brands known for {1}', ja: '{1}で有名なブランド', zh: '以{1}闻名的品牌' }],
  [r('(.+) 고를 때 볼 것'), { en: 'What to look for: {1}', ja: '{1}を選ぶときのポイント', zh: '{1}选购要点' }],
  [r('(.+) (입은|든|신은|찬|착용) 모습'), { en: '{1}, worn', ja: '{1}の着用写真', zh: '{1}上身效果' }],
  [r('(.+) 자료'), { en: '{1} article', ja: '{1}の資料', zh: '{1}资料' }],
  [r('(.+) 가격대'), { en: '{1}: price range', ja: '{1}の価格帯', zh: '{1}价格区间' }],
  [r('(.+) 가이드'), { en: 'Guide: {1}', ja: '{1}ガイド', zh: '{1}指南' }],
  [r('리스트 인덱스 (\\d{4})년 (\\d)분기 인기 (브랜드|제품)'), { en: 'Lyst Index {1} Q{2}: {3}', ja: 'Lyst Index {1}年第{2}四半期 人気{3}', zh: 'Lyst Index {1}年第{2}季度热门{3}' }],
  [r('리스트 인덱스 (\\d{4})년 (\\d)분기 (\\d+)위'), { en: 'Lyst Index {1} Q{2}, no. {3}', ja: 'Lyst Index {1}年第{2}四半期 {3}位', zh: 'Lyst Index {1}年第{2}季度第{3}名' }],
  [r('(.+) 종류별로 보기'), { en: '{1} by type', ja: '{1}を種類で見る', zh: '按类型看{1}' }],
  [r('(.+) 더 알아보기'), { en: 'More about {1}', ja: '{1}をもっと知る', zh: '了解更多：{1}' }],
  [r('(.+) 보기'), { en: 'View {1}', ja: '{1}を見る', zh: '查看{1}' }],
  [r('(.+) 안에서'), { en: 'Within {1}', ja: '{1}の中で', zh: '在{1}中' }],
  [r('(.+) 전체'), { en: 'All {1}', ja: '{1}すべて', zh: '全部{1}' }],
  [r('이번 주 테마, (.+)'), { en: 'Theme of the week, {1}', ja: '今週のテーマ、{1}', zh: '本周主题，{1}' }],
  [r('예시 · (.+)'), { en: 'Sample', ja: '例', zh: '示例' }],
  [r('선정 기준: (.+)\\. 메종 노트 자체 기준이에요\\.'), { en: 'Selected by: {1}. Our own criteria.', ja: '選定基準：{1}。MAISON NOTE独自の基準です。', zh: '选择标准：{1}。为本站自有标准。' }],
  [r('메종 노트는 (.+?)의 공식 앱이 아니고, 제휴나 후원 관계가 없어요\\. .+'), { en: 'MAISON NOTE is not an official app of {1} and has no partnership or sponsorship with it. The name and logo belong to their owner and are used only to tell brands apart.', ja: 'MAISON NOTEは{1}の公式アプリではなく、提携や後援の関係もありません。名称とロゴの権利は権利者に帰属し、ブランドを区別するためだけに使用しています。', zh: 'MAISON NOTE并非{1}的官方应用，也没有合作或赞助关系。名称和标志归权利人所有，仅用于区分品牌。' }],
];

/** Looks phrases up: dictionary, then the rules, then piece by piece. Returns null when any part is unknown; miss(part) hears of it. */
export function finder(dict, lang, helpers, miss) {
  const memo = new Map(); const KO = /[ㄱ-ㅎㅏ-ㅣ가-힣]/;
  const sentence = (s) => /[요다음][.?!]?$/.test(s) && s.length > 14 || /[.?!] /.test(s);
  function pieces(s) {
    if (sentence(s)) return null;
    for (const sep of [' · ', ', ', ' / ', '·']) {
      if (!s.includes(sep)) continue;
      const out = s.split(sep).map((x) => (x.trim() ? find(x.trim()) : x));
      return out.every((x) => x !== null) ? out.join(sep === '·' && lang === 'en' ? ' & ' : sep === ', ' && lang !== 'en' ? '、' : sep) : null;
    }
    miss?.(s);
    return null;
  }
  function find(s) {
    if (!KO.test(s)) return s;
    if (memo.has(s)) return memo.get(s);
    memo.set(s, null);
    let out = dict.get(s) ?? null; let ruled = false;
    for (let i = 0; out === null && !ruled && i < RULES.length; i += 1) {
      const m = s.match(RULES[i][0]); if (!m) continue;
      ruled = true; const to = RULES[i][1][lang]; const g = m.slice(1).map((x) => x ?? '');
      if (typeof to === 'function') { out = to(g, helpers, find) || null; continue; }
      const parts = g.map(find);
      if (parts.every((x) => x !== null)) out = to.replace(/\{(\d)\}/g, (_, k) => parts[k - 1]).trim();
    }
    if (out === null && !ruled) { if (sentence(s)) miss?.(s); out = pieces(s); }
    memo.set(s, out);
    return out;
  }
  return find;
}
