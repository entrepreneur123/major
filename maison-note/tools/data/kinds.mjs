// Does the kind of an item agree with the noun its name ends with? "Replica slip-on" is a shoe, whatever syllable of it looks like
// "lip". Used by catalog.cjs on every build: an item whose names both speak of another kind is an error.
// Each rule: the words (English and other European names | Korean names) and the kinds they allow, the likeliest first.
const L = (s) => s.split(' ');
const SNEAK = L('sneakers runner slimsneaker'); const BAGS = L('shoulder tophandle tote crossbody mini chain hobo bucket clutch evening boston basket camera saddle messenger baguette woc backpack beltbag briefcase duffle travel');
const ANY = (c) => ({ cat: c });
export const RULES = [
  // shoes
  ['espadrilles?', '에스파드리유|에스파드류', L('espadrille wedge sandals')],
  ['slip[- ]?ons?', '슬립 ?온', L('sneakers loafer mule espadrille slimsneaker driving flats slide')],
  ['sneakers?|trainers?|low[- ]tops?|high[- ]tops?|baskets', '스니커즈|스니커|운동화|하이 ?탑|로우 ?탑', SNEAK],
  ['slingbacks?|slings?', '슬링백|슬링', L('slingback pumps kitten flats sandals loafer mule')],
  ['mary[- ]janes?', '메리 ?제인', L('maryjane flats pumps slimsneaker kitten')],
  ['loafers?|mocassins?|moccasins?|driving shoes?|drivers?|gommino', '로퍼|모카신|드라이빙 ?슈즈|고미노', L('loafer driving boat mule flats')],
  ['ballerinas?|ballet flats?|flats|ballerine', '발레리나|발레 ?플랫|플랫 ?슈즈|플랫츠?$', L('flats slimsneaker maryjane slingback mule sandals')],
  ['pumps?|d.orsay|stilettos?|escarpins?|decollet[eé]s?', '펌프스?|하이힐', L('pumps kitten slingback wedge maryjane')],
  ['clogs?|zoccoli', '클로그', L('clog mule slide')],
  ['mules?|sabots?', '뮬', L('mule slide kitten clog sandals wedge loafer')],
  ['slides?|flip[- ]?flops?|thongs?(?= sandal|$)|pool ?slides?', '슬라이드|플립플롭|쪼리', L('slide sandals mule')],
  ['sandals?|sandali|sandales?', '샌들', L('sandals slide wedge espadrille kitten mule pumps')],
  ['slippers?', '슬리퍼', L('slide loafer mule lounge flats sandals')],
  ['boots?|booties?|bottes?|bottines?|stivali|stivaletti|chelsea', '부츠|부티|첼시', L('ankle boots otk combat western rainboots')],
  ['derby|derbies|oxfords?|brogues?|lace[- ]?ups?|monk ?straps?|double monk', '더비|옥스퍼드|옥스포드|브로그|레이스업|몽크', L('derby monk loafer ankle')],
  ['shoes?|chaussures|scarpe', '슈즈|구두', ANY('shoes')],
  // bags and small leather goods
  ['wallets? on (a )?chain|wallets? with (chain|strap|shoulder strap)|chain wallets?|phone (bags?|holders?|pouch(es)?)|strap wallets?', '월릿 온 체인|체인 (월릿|지갑)|(월릿|지갑) (온|위드) 체인|폰 ?백', L('woc wallet crossbody chain tech mini')],
  ['back ?packs?', '백팩|배낭', L('backpack')],
  ['belt bags?|bum ?bags?|waist bags?|fanny packs?', '벨트 ?백|힙색|범백', L('beltbag')],
  ['brief ?cases?|document (cases?|holders?|bags?)|portfolios?|attach[eé]s?|folios?|laptop (bags?|cases?)', '브리프 ?케이스|도큐먼트|포트폴리오|아타셰|서류', L('briefcase pouch clutch tech agenda travelacc')],
  ['suitcases?|trolleys?|luggage|carry[- ]?ons?|cabin|check[- ]?in|trunk', '캐리어|수트케이스|트롤리|러기지|캐빈|트렁크', L('travel duffle briefcase crossbody mini travelacc')],
  ['duff(le|el)s?|weekenders?|holdalls?|gym bags?|keepall|sports? bags?|overnighters?|travel bags?', '더플|위켄더|홀드올|보스턴|키폴|여행 가방', L('duffle boston travel')],
  ['bucket bags?|bucket', '버킷 ?백|버킷$', L('bucket')], ['hobos?', '호보', L('hobo shoulder')],
  ['clutch(es)?|minaudi[eè]res?|pochettes?', '클러치|미노디에르|포쉐트', L('clutch evening pouch mini crossbody shoulder chain woc baguette')],
  ['camera bags?', '카메라 ?백', L('camera crossbody shoulder')], ['messenger( bags?)?', '메신저', L('messenger crossbody')],
  ['totes?|shoppers?|shopping bags?|cabas', '토트|쇼퍼|쇼핑 ?백|카바', L('tote tophandle basket shoulder crossbody mini hobo evening boston')],
  ['(toiletry|wash|cosmetics?|make-?up|vanity|beauty) (bags?|cases?|pouch(es)?)|dopp kits?', '세면|워시 ?백|화장품|코스메틱|토일레트리', L('pouch travelacc clutch tophandle crossbody mini')],
  ['(cross ?body|shoulder|hand|saddle|mini|baguette|flap) ?bags?|bags?|top[- ]handles?|slingbags?|borsa|sac|handbags?|purses?', '(크로스|숄더|탑 ?핸들|핸드|새들|바게트|플랩|미니|바디) ?백|탑 ?핸들|톱 ?핸들백?|백', { list: BAGS.concat('pouch') }],
  ['card ?(holders?|cases?)|porte-cartes?|business card', '카드 ?(지갑|홀더|케이스)|명함', L('cardholder wallet woc game')],
  ['coin (purses?|cases?|pouch(es)?)|(money )?clips?(?= wallet)|bill ?folds?|bi-?folds?|wallets?|portefeuilles?|continental|long zip', '지갑|월릿|월렛|머니 ?클립', L('wallet cardholder woc pouch travelacc')],
  ['key ?(rings?|chains?|cases?|fobs?|holders?|pouch(es)?)|bag charms?|(leather|bag|puppy|key) charms?', '키 ?(링|체인|케이스|홀더|파우치)|백 ?참|키참', L('keyring charm wallet pouch')],
  ['pouch(es)?|pouchettes?', '파우치', L('pouch clutch travelacc tech crossbody mini shoulder evening woc wallet')],
  ['luggage tags?|passport (holders?|covers?|cases?)|watch (rolls?|cases?|box(es)?|winders?)|jewel(le)?ry (cases?|box(es)?|rolls?)|eye ?masks?', '러기지 태그|여권|패스포트|워치 (롤|케이스|박스|와인더)|주얼리 (케이스|박스|롤)|아이 ?마스크', L('travelacc tech tray vase book pouch skincare')],
  // accessories
  ['sun ?glass(es)?|aviators?', '선글라스|에비에이터', L('sunglasses glasses')], ['eye ?glass(es)?|optical (frames?|glasses)|spectacles|glasses frames?', '안경|옵티컬 (프레임|글라스)', L('glasses sunglasses travelacc')],
  ['bandanas?|twill(y|ies)|neckerchiefs?|bandeaus?(?! top)', '반다나|트윌리|네커치프', L('twilly scarf hair top swim')],
  ['shawls?|stoles?|mufflers?|wraps?', '숄|스톨|머플러', L('muffler scarf cape')], ['scar(f|ves)|carr[eé]|[eé]charpe|sciarpa', '스카프|까레', L('scarf muffler twilly')],
  ['belts?|ceintures?|cintura', '벨트', L('belt')], ['bow ?ties?|neck ?ties?|ties?|cravates?|cravatta|ascot', '보타이|넥타이|타이|크라바트', L('tie')],
  ['cuff ?links?|tie (bars?|clips?|pins?)|dress studs?|boutons de manchettes', '커프 ?링크스?|커프스|타이 ?(바|클립|핀)', L('cuff')],
  ['beanies?|berets?|bonnets?', '비니|베레|보닛', L('beanie hat')], ['baseball caps?|caps?|casquettes?', '볼캡|캡|모자', L('cap hat beanie')], ['(bucket )?hats?|fedoras?|visors?|chapeaux?|panama hats?|cloche(?! hanger)', '햇|모자|페도라|바이저|클로슈', L('hat cap beanie')],
  ['gloves?|mittens?|gants|guanti', '장갑|글러브|미튼', L('gloves')], ['socks?|tights|stockings?|hosiery|calze|knee[- ]highs', '양말|삭스|타이츠|스타킹', L('socks lounge')],
  ['head ?bands?|hair ?(clips?|bands?|pins?|combs?|bows?|ties?)|scrunchies?|barrettes?|claw clips?|tiaras?', '헤어 ?(밴드|클립|핀|콤|보|타이)|머리 ?(핀|띠|끈)|스크런치|바레트|티아라', L('hair highjewel')],
  ['umbrellas?|parapluie|ombrello', '우산|양산', L('umbrella')], ['(phone|airpods?|iphone|ipad|laptop|tech) ?(cases?|covers?|sleeves?)', '(폰|에어팟|아이폰|아이패드|노트북|테크) ?(케이스|커버|슬리브)', L('tech pouch')],
  ['(fountain|ballpoint|rollerball|roller ball) ?pens?|fountain|rollerball|ballpoint|pencils?|mechanical pencil|sketch pens?', '만년필|볼펜|롤러볼|연필|샤프|펜', L('writing book')],
  ['lighters?|briquet', '라이터', L('lighter')], ['note ?books?|diar(y|ies)|agendas?|journals?|planners?|notepads?', '노트북|노트(?! )|다이어리|저널|플래너', L('agenda book')],
  ['dog (coats?|leash(es)?|collars?|harness(es)?|beds?)|pet carriers?|cat (collars?|beds?)', '반려|강아지|도그|펫', L('pet')],
  // clothing
  ['trench ?coats?|trench', '트렌치', L('trench coat blouson')], ['(puffer|down|padded|quilted) (jackets?|coats?|vests?|parkas?)|puffers?|doudoune', '다운 ?(재킷|코트|베스트|파카)|패딩|푸퍼|퍼퍼', L('down vest parka coat ski blouson')],
  ['parkas?|windbreakers?|anoraks?|rain ?coats?|raincoats?', '파카|윈드 ?브레이커|아노락|레인 ?코트|바람막이', L('parka down trench coat ski blouson pet')],
  ['over ?coats?|top ?coats?|pea ?coats?|duffle coats?|coats?|manteau|cappotto', '코트', L('coat trench down parka shearling cape leatherjk vest pet')],
  ['ponchos?|capes?|capelets?', '판초|케이프', L('cape coat muffler top knit')],
  ['bombers?|blousons?|varsity jackets?|track jackets?|harrington', '봄버|블루종|바시티|트랙 ?재킷', L('blouson leatherjk down track hoodie denimjk shearling')],
  ['(denim|jean|trucker) jackets?', '데님 ?(재킷|자켓)|청재킷', L('denimjk blouson blazer overshirt')], ['blazers?|sport ?coats?|suit jackets?|tuxedo jackets?|dinner jackets?', '블레이저|턱시도 (스타일 )?재킷|수트 ?재킷', L('blazer tweed suit leatherjk')],
  ['(over|over-)?shirt jackets?|over ?shirts?|shackets?', '오버 ?셔츠|셔츠 ?재킷|셔켓', L('overshirt shirt blouson')],
  ['jackets?|veste|giacca|jacke', '재킷|자켓', { list: L('blazer blouson leatherjk tweed denimjk down shearling parka ski overshirt cardigan coat knit lounge vest track cape') }],
  ['waist ?coats?|gilets?|vests?', '베스트|질레|조끼', L('vest down knit top shearling leatherjk')],
  ['cardigans?', '가디건|카디건', L('cardigan knit')], ['turtle ?necks?|roll ?necks?|mock ?necks?|funnel ?necks?', '터틀 ?넥|롤 ?넥|모크 ?넥|하이 ?넥', L('turtleneck knit top tee sweat')],
  ['hoodies?|hooded sweatshirts?|zip[- ]ups?', '후디|후드 ?티|집업', L('hoodie sweat knit blouson track cardigan')], ['sweat ?shirts?', '스웻 ?셔츠|스웨트 ?셔츠|맨투맨', L('sweat hoodie')],
  ['polos?( shirts?)?', '폴로', L('polo knit tee shirt')], ['t-?shirts?|tees?', '티셔츠', L('tee top')],
  ['sweaters?|pullovers?|jumpers?|crew ?necks?|v-?necks?|knit(wear)? tops?|maglia', '스웨터|풀오버|크루 ?넥|니트|브이 ?넥', L('knit turtleneck cardigan sweat top vest tee polo pet')],
  ['shirt ?dress(es)?|(midi|mini|maxi|knit|slip|wrap)[- ]dress(es)?|dress(es)?|abito|robe(?= )|sundress(es)?|kaftans?|caftans?', '드레스|원피스|카프탄', L('onepiece knitdress gown swim lounge')],
  ['gowns?', '가운', L('gown onepiece lounge')], ['jump ?suits?|rompers?|playsuits?|catsuits?|overalls?|dungarees?', '점프 ?(수트|슈트)|롬퍼|캣수트|오버올', L('jumpsuit swim')],
  ['swim ?(suits?|wear|shorts?|trunks?)|bikinis?|one[- ]pieces?(?! dress)|board ?shorts|maillots?|bathing suits?|rash ?guards?', '수영|스윔|비키니|보드 ?쇼츠', L('swim')],
  ['py?jamas?|pajamas?|(bath|dressing) ?robes?|night(gown|dress|shirt)s?|bras?|bralettes?|briefs?|boxers?|lingerie|slips?|thongs?|underwear|camisoles?|loungewear|chemises?', '파자마|로브|잠옷|나이트 ?(가운|셔츠|드레스)|브라|브리프|복서 ?(쇼츠|브리프)?$|란제리|언더웨어|캐미솔|슬립$|라운지 ?웨어', L('lounge top bedding swim onepiece shirt track')],
  ['blouses?', '블라우스', L('blouse shirt top')], ['shirts?|chemise|camicia', '셔츠', L('shirt blouse overshirt lounge polo tee')],
  ['body ?suits?|tank( tops?)?|crop tops?|corsets?|bustiers?|halter( tops?)?|tops?|tunics?', '바디 ?수트|탱크|크롭 ?탑|코르셋|뷔스티에|홀터|탑|튜닉|톱', L('top knit tee blouse lounge swim shirt sweat polo')],
  ['skirts?|jupe|gonna', '스커트|치마', L('skirt')], ['jeans?|denim (pants|trousers)', '진|데님 ?(팬츠|바지)|청바지', L('denim')],
  ['shorts?|bermudas?', '쇼츠|버뮤다|반바지', L('shorts swim lounge track denim')], ['joggers?|track ?pants|sweat ?pants|track ?suits?', '조거|트랙 ?(팬츠|수트)|스웻 ?팬츠|스웨트 ?팬츠', L('track lounge pants suit')],
  ['leggings?', '레깅스', L('track lounge pants ski')], ['trousers?|pants?|chinos?|slacks|culottes?|pantalon[ei]?', '팬츠|트라우저|바지|슬랙스|큐롯|치노', L('pants denim leatherpt track suit lounge ski jumpsuit')],
  ['tuxedos?|(three|two|2|3)[- ]piece suits?|suits?|costume', '수트|슈트|턱시도|정장', L('suit blazer jumpsuit swim track')],
  // jewelry and watches
  ['(engagement|solitaire) rings?|solitaires?', '약혼|인게이지먼트|솔리테어|솔리테르', L('engagement ring necklace stud band')], ['(wedding|eternity) (bands?|rings?)|bands?(?= ring|$)', '웨딩 ?(밴드|링)|이터니티|밴드$', L('band engagement ring hair')],
  ['signet( rings?)?|pinky rings?', '시그닛', L('signet ring')], ['rings?|bague|anello', '반지|링', L('ring band signet engagement highjewel hair')],
  ['tennis (bracelets?|necklaces?)|rivi[eè]re', '테니스|리비에르', L('tennis bracelet necklace')],
  ['ear ?(rings?|clips?|cuffs?|studs?|drops?|jackets?|climbers?)|orecchin[oi]|hoops?|studs?|boucles? d.?oreilles?|huggies?|creoles?', '귀걸이|이어 ?(링|커프|클립|스터드)|후프|스터드|허기', L('earring stud hoop pearl highjewel')],
  ['pendants?|necklaces?|chokers?|collier|lariats?|sautoirs?|collana|medallions?|lockets?', '펜던트|목걸이|네크리스|초커|라리에트|소투아르|메달리온|로켓', L('necklace longneck pearl tennis charm highjewel lighting')],
  ['bracelets?|anklets?|bracciale', '팔찌|브레이슬릿|브레이슬렛|앵클릿', L('bracelet bangle tennis pearl highjewel charm')], ['bangles?|cuffs?|torque', '뱅글|커프', L('bangle bracelet hoop ring highjewel cuff')],
  ['brooch(es)?|lapel pins?|clip brooch', '브로치|라펠 ?핀', L('brooch cuff highjewel')], ['charms?', '참', L('charm keyring necklace bracelet')],
  ['watch(es)?|chronograph|tourbillon|chronometer|perpetual calendar|minute repeater|montre|orologio', '워치|시계|크로노그래프|투르비용|퍼페추얼 ?캘린더|미닛 ?리피터', ANY('watch')],
  // table and house
  ['(ceiling|table|floor|wall|pendant|desk|portable) (lamps?|lights?)|lamps?|chandeliers?|sconces?|lanterns?', '램프|조명|샹들리에|랜턴', L('lighting homescent candle')],
  ['(lounge|arm|dining|office|side|rocking) ?chairs?|chairs?|sofas?|stools?|ottomans?|bench(es)?|(coffee|side|dining|console) tables?|sideboards?|bookcases?|armchairs?|fauteuil', '체어|의자|소파|스툴|오토만|벤치|(커피|사이드|다이닝|콘솔) ?테이블|사이드보드|책장|암체어', L('furniture game kids')],
  ['plates?|bowls?|platters?|saucers?|dish(es)?|assiettes?|saladiers?|bol|soup tureens?|teller|sauce boats?', '접시|플레이트|볼|플래터|소서|디시', L('tableware teaware tray vase glassware kids')],
  ['(tea|coffee|espresso) ?(cups?|pots?)|cups?|mugs?|tea ?pots?|tasses?|sugar bowls?|creamers?|sucriers?|kettles?', '찻잔|머그|티팟|커피 ?팟|컵|주전자|슈가 ?볼', L('teaware tableware glassware kitchen kids')],
  ['vases?|figurines?|sculptures?', '화병|베이스|피규린|조각|오브제', L('vase lighting')], ['trays?|ashtrays?|vide[- ]poches?|valets?', '트레이|재떨이|비드 ?포슈', L('tray tableware game')],
  ['blankets?|throws?|plaids?', '블랭킷|담요|스로우|플레드', L('blanket kids pet cushion')], ['cushions?|pillows?(?! ?case)', '쿠션|베개|필로우', L('cushion bedding base')],
  ['towels?|sheets?|pillow ?cases?|duvets?|bath mats?|bed ?linen', '타월|수건|시트|이불|베개 ?커버|침구|배스 ?매트', L('bedding pet')],
  ['(playing cards?)|cards(?= case)|backgammon|chess|dominoes?|dice|humidors?|poker', '플레잉 ?카드|백개먼|체스|도미노|주사위|휴미더|포커', L('game tray')],
  ['candle ?(holders?|sticks?)|photophores?|bougeoirs?|candelabr(a|um)|hurricanes?', '캔들 ?(홀더|스틱)|촛대|포토 홀더', L('tableware vase lighting tray candle')],
  ['brush(es)?|combs?|sponges?|tweezers?|curlers?', '브러시|빗|스펀지|트위저', L('tool haircare hair grooming')],
  // beauty
  ['eau de (parfum|toilette|cologne)|extrait( de parfum)?|parfum|perfume( oil)?|cologne|colonia', '오 드 (퍼퓸|뚜왈렛|코롱|빠르펭|파르팡|파르펭)|엑스트레|향수|퍼퓸|빠르펭|코롱', L('perfume niche discovery bodycare haircare candle homescent bath')],
  ['candles?|bougies?|candela', '캔들|향초', L('candle discovery homescent')], ['diffusers?|room sprays?|incense|home fragrance|potpourri|pot pourri', '디퓨저|룸 ?스프레이|인센스|포푸리', L('homescent candle discovery')],
  ['lip ?(sticks?|balms?|gloss(es)?|oils?|liners?|pencils?|colou?rs?|tints?|stains?|creams?|care|treatment|lacquers?|cr[eè]me)|lips|rouge [aà] l[eè]vres', '립 ?(스틱|밤|글로스|오일|라이너|펜슬|컬러|틴트|크림|케어|래커|세럼)|립$', L('lip skincare discovery')],
  ['mascaras?|eye ?shadows?|eye ?liners?|blush(es|er)?|bronzers?|highlighters?|brow (gel|pencil)s?|eye (palette|quad|colou?r)s?', '마스카라|아이 ?섀도우?|아이 ?라이너|블러쉬|블러셔|브론저|하이라이터|브로우', L('eyecheek base tool lip')],
  ['foundations?|concealers?|primers?|(setting|loose|pressed|face) powders?|cushion (compact|foundation)s?|tinted moisturi[sz]ers?', '파운데이션|컨실러|프라이머|파우더|팩트', L('base bodycare eyecheek skincare')],
  ['nail (polish|lacquer|colou?r|varnish|enamel)s?|le vernis', '네일', L('nail')], ['sun ?(screens?|blocks?)|spf ?\\d+', '선 ?(크림|스크린|스틱|블록)|자외선', L('sun base skincare lip')],
  ['serums?|moisturi[sz]ers?|cleansers?|toners?|essences?|face (creams?|masks?|oils?)|eye (creams?|serums?)|night creams?|day creams?|emulsions?|exfoliators?|scrubs?', '세럼|앰플|에센스|클렌저|클렌징|토너|에멀전|아이 ?크림|나이트 ?크림|데이 ?크림|수분|스크럽', L('skincare bodycare sun base haircare grooming bath')],
  ['shampoos?|conditioners?|hair (mask|oil|mist|serum|spray|cream|perfume)s?', '샴푸|컨디셔너|헤어 ?(마스크|오일|미스트|세럼|스프레이|크림)', L('haircare bath')],
  ['body (lotion|cream|oil|butter|milk|mist)s?|hand (creams?|balms?|lotions?)', '보디|바디 ?(로션|크림|오일|버터|밀크|미스트)|핸드 ?(크림|밤|로션)', L('bodycare discovery')],
  ['soaps?|(shower|bath) (gel|oil|salt|cream|foam)s?|(body|hand) wash|savon|sapone', '비누|솝|샤워 ?(젤|오일|크림)|배스|바디 ?워시|핸드 ?워시', L('bath bodycare haircare')],
  ['shav(e|ing) .*|after ?shaves?|beard .*|razors?', '쉐이빙|셰이빙|애프터 ?쉐이브|면도|비어드', L('grooming bath bodycare')],
];
const EN = RULES.map(([en, , ok]) => [new RegExp(`(?:^|[^a-zà-ÿ])(?:${en})(?![a-zà-ÿ])`, 'gi'), ok]);
// Short Korean nouns are also the end of other words (스프링, 튤립, 필립): they count only as a word of their own.
const ALONE = /^(링|립|탑|톱|진|숄|캡|햇|참|펜|백|뮬|솝|펫|톱|커프|스터드|타이|폴로|수트|슈트|가운|판초|로브|슬링|브라|배스|워치|재킷|코트|셔츠|벨트|모자|바지|후프|밴드|스웨터|니트|도그|안경|에센스)(\$)?$/;
const koRule = (ko) => { // splits at the bars outside brackets
  const parts = []; let d = 0; let t = '';
  for (const c of ko) { if (c === '(') d += 1; if (c === ')') d -= 1; if (c === '|' && !d) { parts.push(t); t = ''; } else t += c; }
  return [...parts, t].map((x) => (ALONE.test(x) ? `(?<![가-힣])${x}` : x)).join('|');
};
const KO = RULES.map(([, ko, ok]) => [new RegExp(`(?:${koRule(ko)})(?![가-힣])`, 'g'), ok]);
/** The part of a name before "with", "in", a comma … : what follows only describes the thing. */
const core = (n) => {
  const s = n.replace(/\([^)]*\)/g, ' ');
  if (/eau de|extrait de|wallet on|with (chain|strap)|boutons de|rouge à|d.oreille/i.test(s)) return s;
  return s.split(/\s+(?:with|in|for|by|from|featuring|w\/|avec|en|con|di|da|à|de|du|d['’])\s*|\s*[,|/•–:]\s*|\s-\s/i)[0].trim() || s;
};
const last = (rx, s) => { let m; let e = null; rx.lastIndex = 0; while ((m = rx.exec(s))) { e = { end: m.index + m[0].length, len: m[0].length }; if (!m[0].length) rx.lastIndex += 1; } return e; };
function read(list, s) { // the noun that ends last; of two that end together the longer
  let best = null;
  for (const [rx, ok] of list) { const e = last(rx, s); if (e && (!best || e.end > best.end || (e.end === best.end && e.len > best.len))) best = { ...e, ok }; }
  return best;
}
const allows = (r, p) => (r.ok.cat ? p.c === r.ok.cat : (r.ok.list || r.ok).includes(p.s));
/** null when all is well, or what the names say instead. */
export function kindProblem(p) {
  if (['car', 'food', 'drink', 'watch'].includes(p.c)) return null; // models go by their own names: Tank, Top Time, Bathyscaphe
  const en = read(EN, core(p.n)); const ko = read(KO, String(p.k).replace(/\([^)]*\)/g, ' ').split(/,| - /)[0].trim());
  if (!en && !ko) return null;
  if ((en && allows(en, p)) || (ko && allows(ko, p))) return null;
  const r = (ko && en && ko.ok === en.ok) || !en ? ko : en;
  return { sure: Boolean(en && ko && (en.ok === ko.ok)), want: r.ok.cat || (r.ok.list || r.ok)[0], en: Boolean(en), ko: Boolean(ko) };
}
/** For names without such a word: what the words of the item's address say ("wood-and-carbon-fiber-ski"). */
export function addressProblem(p) {
  if (['car', 'food', 'drink', 'watch'].includes(p.c) || hasNoun(p)) return null;
  let u = String(p.src || '').split(/[?#]/)[0].replace(/\/$/, ''); try { u = decodeURIComponent(u); } catch { /* as it is */ }
  const slug = u.split('/').pop().replace(/\.html?$/, '').replace(/[-_+]/g, ' ');
  const r = read(EN, slug) || read(KO, slug);
  return !r || allows(r, p) ? null : { want: r.ok.cat || (r.ok.list || r.ok)[0], slug };
}
/** Is there any word in the names that tells the kind? */
export const hasNoun = (p) => Boolean(read(EN, core(p.n)) || read(KO, String(p.k)));
/**
 * A maker of lamps has no necklaces: the "pendant" is a lamp. Of a house whose items are nearly all things for the home, scents,
 * food or cars, those that stand under clothing, shoes, jewelry or watches: [[item, what the house makes]].
 */
export function strangers(products) {
  const by = new Map(); for (const p of products) { if (!by.has(p.b)) by.set(p.b, []); by.get(p.b).push(p); }
  const out = [];
  for (const l of by.values()) {
    const n = (cs) => l.filter((p) => cs.includes(p.c)).length;
    const main = [['home'], ['beauty'], ['food', 'drink'], ['car']].find((cs) => l.length >= 8 && n(cs) / l.length >= 0.7);
    if (main) for (const p of l) if (['clothing', 'shoes', 'jewelry', 'watch'].includes(p.c)) out.push([p, main[0]]);
  }
  return out;
}
