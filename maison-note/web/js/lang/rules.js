// How a Korean phrase with numbers or names in it reads in the other languages. Each rule: [pattern, { en, ja, zh }]; {1} is the first
// captured part, itself translated. A function gets (parts, helpers). The first rule that fits wins; whole phrases stand in the dictionaries.
const N = '[\\d,]+'; const W = '[\\d,.]+';
const GRADE = '입문급|중급|상급|최상급';
const r = (s) => new RegExp(`^${s}$`);
const all3 = (f) => ({ en: f, ja: f, zh: f });
const cm = (g) => `${g.filter(Boolean).join(' x ')} cm`;

export const RULES = [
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
  // counts and ranks
  [r(`모든 브랜드의 (.+?) (${N})개 중 (${N})번째로 높은 가격`), { en: '#{3} by price of {2} {1} items across all brands', ja: '全ブランドの{1}{2}点中、価格が{3}番目', zh: '所有品牌{1}{2}件中价格第{3}高' }],
  [r(`(.+?) (${N})개 중 (${N})번째`), { en: '{1}: #{3} of {2}', ja: '{1}{2}点中{3}番目', zh: '{1}{2}件中第{3}' }],
  [r(`(${N})개 중 (${N})번째`), { en: '#{2} of {1}', ja: '{1}点中{2}番目', zh: '{1}件中第{2}' }],
  [r(`(${GRADE}), 같은 카테고리에서 가격이 아래에서 (\\d+)% 지점`), { en: '{1}, {2}% up from the lowest price in its category', ja: '{1}、同じカテゴリーの価格で下から{2}%', zh: '{1}，在同类价格中自下而上{2}%处' }],
  [r(`(${GRADE}) 추정`), { en: '{1}, estimated', ja: '{1}（推定）', zh: '{1}（估计）' }],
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
  [r(`품평 (${N})개?`), { en: 'Reviews {1}', ja: 'レビュー{1}', zh: '点评{1}' }],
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
  [r(`(.+) (${W})%`), { en: '{2}% {1}', ja: '{1}{2}%', zh: '{1}{2}%' }],
  [r(`(.+) (${W}) ?(mm|cm)`), { en: '{1} {2} {3}', ja: '{1} {2}{3}', zh: '{1} {2}{3}' }],
  [r(`(\\d+)K (.+)`), { en: '{1}K {2}', ja: '{1}K {2}', zh: '{1}K {2}' }],
  [r(`([\\w./–-]+(?: ?(?:mm|cm|ml|L|g|kg))?)\\((.+)\\)`), { en: '{1} ({2})', ja: '{1}（{2}）', zh: '{1}（{2}）' }],
  // messages with a number, a date or the reader's own words in them
  [r(`위시리스트에는 (${N})개까지 담을 수 있어요\\. 몇 개를 뺀 뒤 담아 주세요\\.`), { en: 'You can save up to {1} items. Remove a few first.', ja: 'お気に入りは{1}点までです。いくつか外してから追加してください。', zh: '最多可收藏{1}件，请先移除几件。' }],
  [r(`품평은 (${N})자 이상 적어 주세요\\.`), { en: 'Please write at least {1} characters.', ja: 'レビューは{1}文字以上で書いてください。', zh: '点评请至少写{1}个字。' }],
  [r(`글은 (${N})개까지 저장할 수 있어요\\.`), { en: 'You can keep up to {1} posts.', ja: '投稿は{1}件まで保存できます。', zh: '最多可保存{1}篇帖子。' }],
  [r('닉네임 (.+)'), { en: (g) => `Nickname ${g[0]}`, ja: (g) => `ニックネーム ${g[0]}`, zh: (g) => `昵称 ${g[0]}` }],
  [r('‘(.+)’에 맞는 결과가 없어요\\.'), { en: (g) => `Nothing found for ‘${g[0]}’.`, ja: (g) => `「${g[0]}」に合う結果がありません。`, zh: (g) => `没有找到“${g[0]}”的结果。` }],
  [r('검색어 (.+) 지우기'), { en: (g) => `Clear the search ${g[0]}`, ja: (g) => `検索語 ${g[0]} を消す`, zh: (g) => `清除搜索词 ${g[0]}` }],
  [r('(.+) 조건 지우기'), { en: 'Clear {1}', ja: '{1}の条件を外す', zh: '清除条件{1}' }],
  [r('(.+)에 확인한 소속이에요\\.'), { en: 'Ownership as checked in {1}.', ja: '{1}に確認した所属です。', zh: '归属于{1}确认。' }],
  [r('마지막으로 확인한 날은 (.+)이에요\\.'), { en: 'Last checked: {1}.', ja: '最終確認日は{1}です。', zh: '最后确认日期：{1}。' }],
  [r('(\\d{4})년 (\\d+)월'), { en: '{1}.{2}', ja: '{1}年{2}月', zh: '{1}年{2}月' }],
  [r('(\\d+)월 (\\d+)주차\\. 판매량이 아니라 메종 노트가 고른 순서예요\\.'), { en: 'Week {2} of month {1}. Our own order, not sales figures.', ja: '{1}月第{2}週。販売数ではなく、メゾンノートが選んだ順番です。', zh: '{1}月第{2}周。并非销量排名，而是本站编选的顺序。' }],
  [r(`메종 노트는 명품을 처음 알아보는 사람을 위한 큐레이션 앱이에요\\. 브랜드 (${N})개와 상품 (${N})개를 .+`), { en: 'MAISON NOTE is a guide for people who are getting to know luxury goods. It sorts {1} brands and {2} items by type, age, mood, occasion, price range and trend so that they are easy to compare.', ja: 'MAISON NOTEは、ラグジュアリーを初めて知る人のためのガイドです。{1}ブランド、{2}点の商品を、種類、年代、ムード、シーン、価格帯、トレンドで分け、比べやすくまとめています。', zh: 'MAISON NOTE是面向奢侈品初学者的指南。将{1}个品牌、{2}件商品按种类、年龄、风格、场合、价格区间和趋势分类，便于比较。' }],
  [r('(.+)\\. 메종 노트에 실린 모든 브랜드의 (.+)[을를] 가격순으로 세웠을 때 (.+) 브랜드 (\\d+)개가 놓이는 자리예요\\.'), { en: '{1}. Where it stands when the {2} of all brands here are lined up by price.', ja: '{1}。掲載する全ブランドの{2}を価格順に並べたときの位置です。', zh: '{1}。将本站所有品牌的{2}按价格排列后所处的位置。' }],
  [r('(?:언론|잡지) 보도\\(([^,]+), (\\d{4})년 (\\d+)월.*\\) 기준.*이에요\\. 명품 정가는 .+'), { en: 'From a press report ({1}, {2}.{3}). List prices change often, so please confirm in the shop before you buy.', ja: '報道（{1}、{2}年{3}月）による価格です。定価はよく変わるため、購入前に店舗でご確認ください。', zh: '价格来自媒体报道（{1}，{2}年{3}月）。官方定价经常调整，购买前请向门店确认。' }],
  [r('(.+?)(?: 한국)? 공식 ?(?:홈페이지|사이트|온라인|몰|부티크)[^(]*\\(.*?(\\d{4})년 (\\d+)월(?: \\d+일)? (?:확인|검색 결과).*\\).* 기준.*이에요\\. 명품 정가는 .+'), { en: 'From the official {1} site, checked {2}.{3}. List prices change often, so please confirm in the shop before you buy.', ja: '{1}公式サイトの価格です（{2}年{3}月確認）。定価はよく変わるため、購入前に店舗でご確認ください。', zh: '价格来自{1}官网（{2}年{3}月确认）。官方定价经常调整，购买前请向门店确认。' }],
  [r('([^(]+)(?:\\([^)]*\\) 정상가)?\\(.*?(\\d{4})년 (\\d+)월(?: \\d+일)? (?:확인|검색 결과).*\\).* 기준.*이에요\\. 명품 정가는 .+'), { en: 'From the shop {1}, checked {2}.{3}. List prices change often, so please confirm in the shop before you buy.', ja: '販売店{1}の価格です（{2}年{3}月確認）。定価はよく変わるため、購入前に店舗でご確認ください。', zh: '价格来自销售商{1}（{2}年{3}月确认）。官方定价经常调整，购买前请向门店确认。' }],
  [r('(.+?)(?: 한국)? 공식 ?(?:홈페이지|사이트|온라인|몰|부티크).* 기준.*이에요\\. 명품 정가는 .+'), { en: 'From the official {1} site. List prices change often, so please confirm in the shop before you buy.', ja: '{1}公式サイトの価格です。定価はよく変わるため、購入前に店舗でご確認ください。', zh: '价格来自{1}官网。官方定价经常调整，购买前请向门店确认。' }],
  // photos, saving, links
  [r('(.+) 위시리스트에 담기'), { en: 'Save {1}', ja: '{1}をお気に入りに追加', zh: '收藏{1}' }],
  [r('(.+) 위시리스트에서 빼기'), { en: 'Remove {1} from saved', ja: '{1}をお気に入りから外す', zh: '取消收藏{1}' }],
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
  [r('(.+) 빼기'), { en: 'Remove {1}', ja: '{1}を外す', zh: '移除{1}' }],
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
  [r('선정 기준: (.+)\\. 메종 노트 자체 기준이에요\\.'), { en: 'Selected by: {1}. Our own criteria.', ja: '選定基準：{1}。メゾンノート独自の基準です。', zh: '选择标准：{1}。为本站自有标准。' }],
  [r('메종 노트는 (.+?)의 공식 앱이 아니고, 제휴나 후원 관계가 없어요\\. .+'), { en: 'MAISON NOTE is not an official app of {1} and has no partnership or sponsorship with it. The name and logo belong to their owner and are used only to tell brands apart.', ja: 'MAISON NOTEは{1}の公式アプリではなく、提携や後援の関係もありません。名称とロゴの権利は権利者に帰属し、ブランドを区別するためだけに使用しています。', zh: 'MAISON NOTE并非{1}的官方应用，也没有合作或赞助关系。名称和标志归权利人所有，仅用于区分品牌。' }],
  [r(`선은 가장 낮은 값부터 가장 높은 값까지, 점은 가운데 값이에요\\. 메종 노트에 실린 상품 (${N})개 기준이고 (${N})개는 정가를 확인했어요\\. 나머지는 추정 가격이에요\\.`), { en: 'The line runs from the lowest to the highest price, the dot is the middle one. Based on {1} items listed here; {2} have a confirmed list price, the rest are estimates.', ja: '線は最安値から最高値まで、点は中央値です。掲載商品{1}点のうち{2}点は定価を確認済みで、残りは推定価格です。', zh: '线条表示最低价到最高价，圆点为中间值。依据本站收录的{1}件商品，其中{2}件已确认官方定价，其余为估计价。' }],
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
      if (parts.every((x) => x !== null)) out = to.replace(/\{(\d)\}/g, (_, k) => parts[k - 1]);
    }
    if (out === null && !ruled) { if (sentence(s)) miss?.(s); out = pieces(s); }
    memo.set(s, out);
    return out;
  }
  return find;
}
