# sub-category from the shop's own words: title first, then type, then tags. Unsure -> None (left out).
import re
R=[ # (sub, pattern) first match wins
('pet',r'\b(dog|pet|cat) (collar|leash|bed|bowl|coat|harness|carrier)|\bleash\b'),
('twilly',r'\b(twilly|bandeau|bandana|neckerchief|foulard bandana)\b'),
('muffler',r'\b(muffler|shawl|stole|wrap scarf|cashmere scarf|wool scarf|knit(ted)? scarf|écharpe|sciarpa in (cashmere|lana)|blanket scarf|snood)\b'),
('scarf',r'\b(scarf|scarves|carré|foulard)\b'),
('gloves',r'\b(gloves?|mittens?|gants)\b'),('socks',r'\b(socks?|tights|stockings?|leggings socks|hosiery)\b'),
('beanie',r'\b(beanie|knit(ted)? hat|wool hat|balaclava|beret)\b'),('cap',r'\b(baseball cap|cap|trucker)\b(?!-?toe| sleeve)'),('hat',r'\b(hat|bucket hat|fedora|visor|cappello)\b'),
('hair',r'\b(hair ?(clip|band|tie|pin|slide)|headband|scrunchie|barrette|claw clip)\b'),
('glasses',r'\b(optical|eyeglasses|opticals|eyewear frame|glasses frame|reading glasses)\b'),('sunglasses',r'\b(sunglasses|sunglass|sun glasses|lunettes de soleil|occhiali da sole)\b'),
('tie',r'\b(bow ?tie|necktie|silk tie|tie|cravatt?[ea])\b(?!-| ?dye| front| neck| waist)'),('cuff',r'\b(cufflinks?|cuff links|tie (bar|clip|pin)|shirt studs?|gemelli)\b'),
('umbrella',r'\b(umbrella|parasol)\b'),('lighter',r'\b(lighter|cigar (cutter|case|ashtray))\b'),
('writing',r'\b((fountain|ballpoint|rollerball|ball) ?pen|rollerball|ballpoint|mechanical pencil|pencil(?! (skirt|dress|case|midi|mini))|stylo)\b'),
('pouch',r'\bpencil case\b'),('agenda',r'\b(notebook|diary|agenda|journal|planner|notepad)\b'),
('tech',r'\b(phone (case|holder|pouch)|airpods?|iphone|laptop (case|sleeve)|tech case|ipad|tablet case|headphone case)\b'),
('travelacc',r'\b(passport|luggage tag|travel wallet|eye mask|washbag|wash bag|toiletry|dopp|vanity case|jewell?ery (case|box|roll)|watch (roll|case|box|winder))\b'),
('cardholder',r'\b(card ?(holder|case|wallet)|cardholder|porte-cartes|card sleeve)\b'),('wallet',r'\b(wallet|billfold|purse organi[sz]er|coin (purse|case|pouch)|portefeuille|portafoglio|continental)\b'),
('keyring',r'\b(key ?(ring|chain|holder|fob|case)|bag charm|charm bag|keychain|porte-clés)\b'),
('belt',r'\b(belt|ceinture|cintura)\b(?! ?bag|ed)'),
('briefcase',r'\b(briefcase|document (case|holder)|portfolio|attaché|laptop bag)\b'),
('backpack',r'\b(backpack|rucksack|zaino)\b'),('beltbag',r'\b(belt ?bag|bum ?bag|fanny pack|waist bag)\b'),
('travel',r'\b(suitcase|carry-?on|check-?in|trolley|trunk|luggage)\b(?!.*\b(short|swim))'),('duffle',r'\b(duffl?e|weekend(er)?|holdall|gym bag|travel bag|keepall)\b(?! coat)'),
('messenger',r'\b(messenger)\b'),('bucket',r'\b(bucket)\b'),('saddle',r'\bsaddle bag\b'),('camera',r'\bcamera (bag|case)\b'),
('basket',r'\b(basket|raffia (bag|tote)|straw (bag|tote))\b'),('evening',r'\b(minaudi[eè]re|evening (bag|clutch))\b'),
('clutch',r'\b(clutch|pochette)\b'),('pouch',r'\b(pouch|zip case|trousse|cosmetic case|make-?up bag)\b'),
('hobo',r'\b(hobo)\b'),('baguette',r'\b(baguette)\b(?!.*(ring|diamond|earring|necklace|bracelet|cut))'),
('tophandle',r'\b(top[ -]?handle|handbag|hand bag|bowling)\b'),('tote',r'\b(tote|shopper|shopping bag|cabas)\b'),
('crossbody',r'\b(cross[ -]?body)\b'),('chain',r'\bchain (shoulder )?bag\b'),('shoulder',r'\b(shoulder bag|sac épaule)\b'),('mini',r'\b(mini|micro|nano)\b.*\bbag\b'),
# shoes
('rainboots',r'\b(rain ?boots?|snow boots?|wellington|welly|wellies|après-?ski|moon boots?)\b'),('otk',r'\b(over[- ]the[- ]knee|thigh[- ]high|cuissard)'),
('western',r'\b(cowboy|western) boots?\b'),('combat',r'\b(combat|biker|hiking|lace-?up|work) boots?\b'),
('ankle',r'\b(ankle boots?|chelsea|booties?|chukka|desert boots?|jodhpur|bottines?)\b'),('boots',r'\b(boots?|bottes|stivali)\b(?!cut|-cut| cut)'),
('driving',r'\b(driving|driver|moccasins?|mocassins?)\b'),('boat',r'\b(boat shoes?|deck shoes?)\b'),('loafer',r'\b(loafers?|penny)\b'),
('monk',r'\bmonk ?(strap)?s?\b'),('derby',r'\b(derby|derbies|oxfords?|brogues?|richelieus?|lace-?ups?)\b(?! shirt)'),
('espadrille',r'\bespadrill?es?\b'),('clog',r'\b(clogs?|sabots?)\b'),('maryjane',r'\bmary[ -]?janes?\b'),('slingback',r'\bsling-?backs?\b'),
('mule',r'\bmules?\b'),('flats',r'\b(ballerinas?|ballet (flats?|shoes?|pumps?|slippers?)|flats)\b'),('runner',r'\b(runners?|running shoes?|trainers? runner)\b(?! rug)'),
('sneakers',r'\b(sneakers?|trainers?|high-?tops?|low-?tops?|tennis shoes?)\b'),('slide',r'\b(slides?|flip[- ]?flops?|thongs? sandals?|slippers?)\b(?!.*(hair|necklace|bracelet))'),
('wedge',r'\bwedges?\b'),('sandals',r'\b(sandals?|sandali)\b'),('pumps',r'\b(pumps?|stilettos?|décolleté|court shoes?)\b(?! dispenser)'),
# watches, jewellery
('_watch',r'\b(watch|chronograph|tourbillon|automatic \d|montre)\b(?! (roll|case|box|cap|strap|winder))'),
('engagement',r'\b(engagement|solitaire) ring|\bsolitaire\b.*\bring\b'),('signet',r'\bsignet\b'),('band',r'\b(wedding (band|ring)|band ring|eternity (band|ring)|alliance)\b'),
('tennis',r'\btennis (bracelet|necklace)\b|\brivi[eè]re\b(?!.*ear)'),('cufff',r'\bear ?cuffs?\b'),('hoop',r'\b(hoops?|huggies?|creoles?)\b'),
('stud',r'\b(studs?|puces?)\b(?!.*(belt|bag|shoe|boot|jacket|sandal|loafer))(?=.*(ear|gold|silver|diamond|pearl))|\bstud earrings?\b'),('earring',r'\b(earrings?|ear ?drops?|orecchin[oi]|boucles? d.oreilles?|ear climbers?)\b'),
('brooch',r'\b(brooch|lapel pin|spilla|broche)\b'),('longneck',r'\b(sautoir|long necklace|lariat|opera necklace)\b'),('necklace',r'\b(necklaces?|pendants?|choker|collana|collier|chain necklace|locket)\b'),
('bangle',r'\b(bangles?|cuff)\b(?!.*(shirt|sleeve|trouser|pant|knit|sweater|link|jean))'),('bracelet',r'\b(bracelets?|bracciale|anklet)\b'),('charm',r'\bcharms?\b'),('ring',r'\b(rings?|anello|bague)\b'),
# beauty
('candle',r'\b(candles?|bougie|candela)\b(?! ?(holder|stick|snuffer|lid|trimmer|wick))'),('homescent',r'\b(diffuser|room spray|home (spray|fragrance)|reed|scented (oval|sachet)|car (diffuser|fragrance)|incense|potpourri|pot-?pourri)\b'),
('discovery',r'\b(discovery (set|kit|box)|sample set|gift set|travel set|set of \d+ (eaux|travel))\b'),
('bath',r'\b(soap|savon|bath (oil|salt|foam|bomb|gel)|shower (gel|cream|oil)|body wash|hand wash)\b'),('sun',r'\b(sunscreen|spf ?\d+|sun (cream|care|oil))\b'),
('haircare',r'\b(shampoo|conditioner|hair (mask|oil|mist|perfume|cream|serum))\b'),('bodycare',r'\b(body (cream|lotion|oil|milk|scrub|balm|butter)|hand (cream|balm|lotion)|deodorant)\b'),
('lip',r'\b(lipstick|lip (balm|gloss|oil|tint|liner|colou?r)|rouge à lèvres)\b'),('nail',r'\b(nail (polish|lacquer|colou?r))\b'),('tool',r'\b(makeup brush|brush(es)?|sponge|puff|gua sha|applicator)\b(?!.*(cotton|suede|wool|leather|twill))'),
('eyecheek',r'\b(mascara|eye ?(shadow|liner|pencil)|eyebrow|brow (gel|pencil|sculpting)|blush|bronzer|highlighter|palette)\b'),('base',r'\b(foundation|concealer|primer|setting (powder|spray)|face powder|tinted moisturi[sz]er|finishing powder)\b'),
('_perfume',r'\b(eau de (parfum|toilette|cologne)|extrait|parfum|perfume|cologne|edp|edt|fragrance)\b(?! (card|funnel|case|holder))'),
('skincare',r'\b(serum|moisturi[sz]er|face (cream|oil|mask)|cleanser|cleansing|toner|essence|eye (cream|serum|patches)|night cream|day cream|the (rich )?cream|ampoules?|exfoliat\w+|peel|emulsion|caviar)\b(?!.*(dish|spoon|set of|bowl|server))'),
# home
('teaware',r'\b(tea ?(cup|pot|set)|teacups?|coffee (cup|set|pot)|mugs?|espresso cup|creamer|sugar (bowl|box))\b'),('glassware',r'\b(tumblers?|wine glass(es)?|goblets?|champagne (flute|coupe|glass)|flutes?|decanter|carafe|highball|whisky glass|shot glass|glass(es)? set|water glass|coupe)\b(?!.*(neck|dress))'),
('cutlery',r'\b(cutlery|flatware|forks?|spoons?|knife|knives|chopsticks|ladle|servers?)\b'),('tableware',r'\b(plates?|bowls?|platter|dinnerware|dish|saucer|serving|napkins?|placemats?|tablecloth|coasters?|jug|pitcher|candle ?(stick|holder)s?|salt)\b(?!.*(gold[- ]plate|plated|plate bag|buckle))'),
('vase',r'\b(vases?|sculptures?|figurines?|statuette|paperweight|ornament|objet)\b'),('tray',r'\b(trays?|ashtrays?|vide[- ]poche|trinket)\b'),('cushion',r'\b(cushions?|pillows?|rugs?|carpet)\b(?! (ring|cut))'),('blanket',r'\b(blankets?|throws?|plaid throw)\b'),
('bedding',r'\b(towels?|bathrobe|robe|duvet|bed ?linen|sheets?|bath mat)\b(?! ?bag)'),('lighting',r'\b(lamps?|chandelier|sconce|lantern|ceiling light|wall light|pendant light)\b'),('furniture',r'\b(chairs?|armchair|sofa|tables?|stool|bench|desk|shelf|cabinet|ottoman|footrest)\b'),
('game',r'\b(chess|backgammon|playing cards|poker|domino(es)?|dice|puzzle|mahjong|card game)\b'),('book',r'\b(book|bookends?|bookmark|magnif\w+|letter opener|pen (holder|pot)|frame)\b'),('kids',r'\b(baby (gift|blanket|rattle|cup)|rattle|teddy)\b'),
# clothing
('swim',r'\b(swim(wear|suit|shorts?|trunks?)?|bikini|one-?piece swimsuit|boardshorts?|bandeau top|maillot)\b'),('lounge',r'\b(pyjamas?|pajamas?|lingerie|bras?|bralette|briefs?|boxers?|underwear|loungewear|nightgown|kimono robe|bodysuit|dressing gown)\b'),
('jumpsuit',r'\b(jumpsuits?|playsuit|overalls?|catsuit|dungarees)\b'),('gown',r'\b(gowns?|ball gown)\b'),('knitdress',r'\b(knit(ted)?|cashmere|ribbed|crochet) .*\bdress(es)?\b'),('onepiece',r'\b(dress(es)?|robe longue|shirtdress|sundress)\b(?! (shirt|shoes?|watch|pants?|trousers?|boots?))'),
('suit',r'\b(suits?|tuxedo|two-?piece suit)\b(?! ?(jacket|trouser|pant|vest|case))'),
('ski',r'\bski\b'),('down',r'\b(down|puffer|padded|quilted) .*\b(jacket|coat|vest|parka|gilet)\b|\b(puffer|down jacket|doudoune)\b'),('parka',r'\b(parkas?|windbreakers?|anorak|cagoule|rain ?coat|rain jacket|shell jacket|mackintosh)\b'),
('trench',r'\btrench\b'),('shearling',r'\b(shearling|fur|mouton)\b.*\b(coat|jacket|vest|gilet)\b|\b(coat|jacket) in shearling'),('cape',r'\b(capes?|ponchos?|capelet)\b(?! sleeve)'),
('tweed',r'\b(tweed|bouclé|boucle)\b.*\b(jacket|blazer)\b'),('denimjk',r'\bdenim\b.*\b(jacket|blouson|coat)\b|\btrucker jacket\b'),('leatherjk',r'\b(leather|suede|lambskin|nappa|biker|calfskin|moto)\b.*\b(jacket|blazer|blouson|coat|bomber)\b'),
('blouson',r'\b(bomber|blouson|varsity|harrington|flight jacket|track jacket|coach jacket)\b'),('overshirt',r'\b(overshirts?|shirt jackets?|shacket|chore (jacket|coat))\b'),
('coat',r'\b(coats?|overcoat|topcoat|manteau|cappotto|peacoat|caban)\b'),('blazer',r'\b(blazers?|jackets?|giacca|veste)\b'),('vest',r'\b(vests?|gilets?|waistcoats?)\b'),
('hoodie',r'\b(hoodies?|zip-?up|hooded sweatshirt)\b'),('sweat',r'\b(sweatshirts?|crewneck sweat|sweat top)\b'),('track',r'\b(track ?(pants?|suit|bottoms)|joggers?|sweat ?pants?|jogging)\b'),
('cardigan',r'\bcardigans?\b'),('turtleneck',r'\b(turtle ?-?neck|roll ?-?neck|mock ?-?neck|polo-?neck)s?\b'),('polo',r'\bpolos?\b'),
('knit',r'\b(sweaters?|jumpers?|pullovers?|knit(wear|ted)?|crew ?neck|v-?neck knit|maglia|pull)\b(?!.*(pants?|trousers?|skirt|shorts|top\b|tank|dress))'),
('denim',r'\b(jeans?|denim (pants?|trousers?))\b'),('leatherpt',r'\b(leather|suede|lambskin|nappa) .*\b(pants?|trousers?|leggings)\b'),('shorts',r'\b(shorts?|bermudas?)\b(?! ?-?sleeve)'),('skirt',r'\b(skirts?|jupe|gonna|kilt)\b'),
('pants',r'\b(pants?|trousers?|chinos?|leggings|culottes|pantal\w+|slacks)\b'),('tee',r'\b(t-?shirts?|tees?)\b'),('blouse',r'\bblouses?\b'),('shirt',r'\b(shirts?|camicia|chemise)\b'),('top',r'\b(tops?|tank|camisole|cami|bustier|corset|tunic|crop top|halter)\b'),
('onepiece',r'\b(abito|robe|vestito)\b'),('scarf',r'\b(foulard|bandeau|pashmina)\b'),('muffler',r'\b(stola|sciarpa|étole)\b'),('jumpsuit',r'\b(combinaison|tuta)\b'),('skirt',r'\b(gonna|jupe)\b'),('pants',r'\b(pantalon[ei]?|pantalon)\b'),('blazer',r'\b(giacca|veste|blazer)\b'),('coat',r'\b(cappotto|manteau)\b'),('knit',r'\b(maglia|maglione|pull|chandail)\b'),('shirt',r'\b(camicia|chemise)\b'),('flats',r'\b(ballerines?|ballerine)\b'),('necklace',r'\b(ciondolo|collana|collier|pendentif)\b'),('ring',r'\b(anell[oi]|bague)\b'),('earring',r'\b(orecchin[oi]|boucles?)\b'),('bracelet',r'\b(bracciale|bracelet)\b'),('sunglasses',r'^sun(glass)?$'),('glasses',r'^optical$'),('book',r'^books?$'),
('crossbody2',r'\b(bags?|handbags?|borsa|sac)\b'),
]
C=[(s,re.compile(p,re.I)) for s,p in R]
CAT={}
for c,l in {'bag':'tophandle tote boston basket clutch evening shoulder chain woc hobo baguette crossbody camera saddle bucket mini messenger backpack beltbag briefcase duffle travel','clothing':'coat trench cape blazer tweed leatherjk blouson denimjk overshirt down shearling parka vest ski knit turtleneck cardigan shirt blouse tee polo sweat hoodie top pants denim skirt shorts leatherpt track onepiece knitdress gown suit jumpsuit swim lounge','shoes':'loafer flats maryjane derby monk driving boat pumps slingback mule kitten wedge sneakers runner slimsneaker slide sandals espadrille clog ankle boots otk combat western rainboots','jewelry':'ring signet band engagement necklace longneck pearl stud earring hoop bracelet bangle tennis brooch charm highjewel','watch':'dress shaped jewelwatch diver chrono pilot gmt field luxsport calendar tourbillon skeleton complication','acc':'scarf twilly muffler belt hat cap beanie gloves socks hair sunglasses glasses tie cuff wallet cardholder pouch keyring tech travelacc writing agenda lighter umbrella pet','beauty':'perfume niche candle homescent discovery lip base eyecheek nail tool skincare sun bodycare bath haircare grooming','home':'tableware teaware glassware cutlery blanket cushion vase tray bedding furniture lighting audio game book kids'}.items():
    for s in l.split():CAT[s]=c
def sub(text):
    for s,r in C:
        if r.search(text):return s
    return None

# Korean words of the brands' Korean sites
KR=[('twilly','트윌리|반다나|방도|네커치프'),('muffler','머플러|숄|스톨|판초 숄'),('scarf','스카프|까레|카레 '),('gloves','장갑|글러브'),('socks','양말|삭스|타이츠'),('beanie','비니|베레|니트 햇'),('cap','볼캡|베이스볼 캡|캡( |$|-)'),('hat','버킷 ?햇|모자|햇( |$|-)|페도라'),('hair','헤어 ?(밴드|클립|핀|슈슈)|헤드 ?밴드|스크런치|바레트'),('sunglasses','선글라스'),('glasses','안경|옵티컬|아이웨어 프레임'),('tie','넥타이|(^| |-)타이( |$|-)|보타이'),('cuff','커프 ?링크|커프스 ?단추|타이 ?핀|타이 ?바'),('umbrella','우산|엄브렐라'),('lighter','라이터'),('writing','만년필|볼펜|롤러볼|펜슬|수성펜|펜( |$|-)'),('agenda','노트북 커버|노트( |$|-)|다이어리|아젠다'),('tech','폰 ?(케이스|파우치|홀더)|아이폰|에어팟|태블릿 케이스|노트북 (케이스|파우치)'),('travelacc','여권|패스포트|러기지 ?택|네임 ?택|워시 ?백|토일레트리|베니티|워치 케이스|주얼리 케이스'),('cardholder','카드 ?(지갑|홀더|케이스)|명함'),('wallet','지갑|월릿|월렛|코인 ?(퍼스|케이스)|동전'),('keyring','키 ?(링|홀더|체인|케이스)|백 ?참|열쇠'),('beltbag','벨트 ?백|범백'),('belt','벨트( |$|-)'),('briefcase','브리프 ?케이스|서류'),('backpack','백팩|배낭'),('travel','캐리어|트렁크|체크인|캐빈|슈트케이스|수트케이스|러기지'),('duffle','더플|위켄더|키폴|트래블 백|여행 ?가방|보스턴'),('messenger','메신저'),('bucket','버킷'),('camera','카메라 ?백'),('basket','바스켓|라피아'),('clutch','클러치|포쉐트'),('pouch','파우치'),('hobo','호보'),('baguette','바게트'),('tote','토트|쇼퍼|쇼핑 ?백|카바스'),('tophandle','탑 ?핸들|톱 ?핸들|핸드백'),('crossbody','크로스 ?(바디|백|보디)'),('chain','체인 ?백|체인 숄더'),('shoulder','숄더 ?백'),
('rainboots','레인 ?부츠|스노우? ?부츠'),('combat','컴뱃|바이커 부츠|하이킹'),('ankle','앵클|첼시|부티'),('boots','부츠'),('driving','드라이빙|모카신|드라이버'),('loafer','로퍼|모카신'),('derby','더비|옥스포드|옥스퍼드|레이스업 슈즈'),('espadrille','에스파드리유'),('clog','클로그|사보'),('maryjane','메리 ?제인'),('slingback','슬링백'),('mule','뮬'),('flats','발레|플랫 ?슈즈|발레리나|플랫( |$|-)'),('sneakers','스니커즈|트레이너|운동화'),('slide','슬라이드|슬리퍼|플립플롭|쪼리'),('sandals','샌들'),('pumps','펌프스|하이힐|힐( |$|-)'),
('_watch','시계|워치( |$|-)|크로노그래프'),('band','웨딩 ?(밴드|링)|커플링'),('tennis','테니스 (팔찌|브레이슬릿|네크리스)'),('hoop','후프|이어 ?커프'),('stud','스터드'),('earring','귀걸이|이어링|귀고리'),('brooch','브로치'),('necklace','목걸이|네크리스|펜던트|초커'),('bangle','뱅글|커프( |$|-)'),('bracelet','팔찌|브레이슬릿'),('charm','참( |$|-)'),('ring','반지|(^| |-)링( |$|-)'),
('candle','캔들|향초'),('homescent','디퓨저|룸 ?스프레이|인센스'),('bath','솝|비누|배스|샤워|바디 ?워시'),('bodycare','핸드 ?크림|바디 ?(크림|로션|오일)|핸드 ?밤|보디'),('haircare','샴푸|컨디셔너|헤어 ?(오일|마스크|미스트|세럼)'),('lip','립|루즈'),('nail','네일'),('base','파운데이션|쿠션|컨실러|프라이머|파우더'),('eyecheek','아이섀도|마스카라|블러쉬|블러셔|아이라이너|브로우'),('_perfume','퍼퓸|오 ?드|향수|뚜왈렛|코롱'),('skincare','세럼|크림|에센스|토너|클렌|앰플|마스크|로션|에멀전|오일'),
('blanket','블랭킷|담요|스로우'),('cushion','쿠션|베개|필로우|러그'),('bedding','타월|수건|로브'),('tableware','접시|플레이트|볼( |$|-)'),('teaware','머그|찻잔|티컵|컵( |$|-)'),('tray','트레이|재떨이'),
('swim','수영|스윔|비키니'),('lounge','파자마|브라|언더웨어|브리프|복서|라운지'),('jumpsuit','점프 ?수트|점프 ?슈트'),('gown','가운|이브닝 드레스'),('onepiece','드레스|원피스'),('suit','(수트|슈트|턱시도)( |$|-)(?!재킷|자켓|팬츠|바지)'),('down','다운|패딩|푸퍼|퀼팅 (재킷|코트|자켓|베스트)'),('parka','파카|윈드브레이커|바람막이|레인코트|아노락'),('trench','트렌치'),('shearling','시어링|무스탕|퍼 (코트|재킷)'),('cape','케이프|판초'),('tweed','트위드 (재킷|자켓)'),('denimjk','데님 (재킷|자켓|블루종|셔츠 재킷)|트러커'),('leatherjk','(레더|가죽|스웨이드|램스킨|나파|바이커).*(재킷|자켓|블루종|봄버)'),('blouson','블루종|봄버|바시티'),('overshirt','오버 ?셔츠|셔츠 ?재킷'),('coat','코트'),('blazer','블레이저|재킷|자켓'),('vest','베스트|조끼|질레'),('hoodie','후디|후드|집업'),('sweat','스웨트 ?셔츠|맨투맨'),('track','트랙 ?팬츠|조거|스웨트 ?팬츠'),('cardigan','가디건|카디건'),('turtleneck','터틀 ?넥|롤넥|폴라'),('polo','폴로'),('knit','니트|스웨터|풀오버'),('denim','진( |$|-)|데님 팬츠|청바지'),('shorts','쇼츠|반바지|버뮤다'),('skirt','스커트|치마'),('pants','팬츠|바지|트라우저|레깅스|슬랙스'),('tee','티셔츠'),('blouse','블라우스'),('shirt','셔츠'),('top','탑( |$|-)|톱( |$|-)|탱크|캐미솔|뷔스티에'),('crossbody2','백( |$|-)|가방')]
KC=[(s,re.compile(p)) for s,p in KR]
def subk(t):
    t=t+' '
    for s,r in KC:
        if r.search(t):return s
    return None
