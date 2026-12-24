# the kind of an item from its Korean name (the word it ends with counts most), then from the shelf it stands on
import re
R=[('acc',[('keyring','키 ?링|키 ?체인|백 ?참|참 키|열쇠고리|키 ?홀더|키 ?케이스|키 ?포브|참 장식|참$'),('tech','휴대폰|스마트폰|폰 ?케이스|아이폰|에어팟|이어폰|태블릿|노트북 (케이스|슬리브)|스마트 워치|에어 ?팟|Air ?Pods|iPhone|아이패드'),('cardholder','카드 ?(홀더|케이스|지갑|월릿|슬리브)|카드지갑|명함'),('wallet','지갑|월릿|월렛|코인 (케이스|퍼스|파우치)|머니 ?클립|머니클립|장지갑|반지갑'),('travelacc','여권|파스포트|패스포트|러기지 태그|안경 (?:케이스|홀더)|세면|워시 ?백|주얼리 ?(박스|케이스|롤)|시계 케이스'),('sunglasses','선글라스|고글$'),('glasses','안경|옵티컬|글라시스'),('writing','만년필|볼펜|수성펜|롤러 ?볼|롤러 펜|펜$|파인라이너|샤프|연필|펜슬$|잉크'),('agenda','노트(북)?( #?\\d+| A\\d)?$|노트,|다이어리|수첩|아젠다|저널|메모'),('lighter','라이터'),('umbrella','우산|파라솔|엄브렐라'),('tie','넥타이|보 ?타이|(실크|울|코튼|자카드|패턴|스트라이프|프린트|니트|캐시미어|레지멘탈|셀비지)?.*\\b타이$'),('cuff','커프스|커프링크|타이 (바|핀|클립)|커프 ?링크스?'),('belt','벨트|커머밴드|서스펜더'),('gloves','장갑|글러브|미튼'),('socks','양말|삭스|타이츠|타이즈|스타킹|레그웨어'),('hair','클로 클립|(?<!카프 )(?<!카프)(?<!모)헤어(?! ?카프)|헤드밴드|머리|스크런치|바레트'),('beanie','비니|니트 (모자|햇|캡)|바라클라바|베레'),('cap','볼캡|야구 ?모자|베이스볼|(?<![가-힣])캡$|트러커'),('hat','버킷 ?햇|버킷햇|모자|햇$|페도라|보닛|바이저'),('twilly','트윌리|반다나|방도|헤어 스카프|네커치프'),('muffler','넥 ?워머|디키$|머플러|숄(?!더)|스톨|(캐시미어|울|모헤어|알파카|니트).*스카프|넥워머|스누드'),('scarf','스카프|까레|푸울라|풀라|포켓 스퀘어|손수건'),('pet','반려|펫|도그|강아지')]),
('bag',[('backpack','백팩|배낭'),('beltbag','벨트 ?백|범백|웨이스트 백|힙색'),('briefcase','포트폴리오|브리프 ?케이스|서류 ?가방|도큐먼트|브리프백'),('duffle','더플|위켄더|보스턴 ?더플|홀드올|짐 ?백|여행 ?가방|트래블 ?백|위크엔드'),('travel','캐리어|(?<!페)트롤리|수트케이스|(?<!저지 )(?<!코튼 )트렁크$|러기지$'),('messenger','메신저'),('bucket','버킷|버켓'),('camera','카메라 ?백'),('saddle','새들 ?백'),('basket','바스켓|라피아 .*백|스트로 .*백'),('woc','체인 (월릿|지갑|파우치)|월[릿렛] 온|지갑 온'),('evening','이브닝|미노디에르'),('clutch','클러치'),('pouch!','파우치|포치|뷰티 케이스'),('hobo','호보'),('baguette','바게트'),('boston','보스턴|볼링'),('tophandle','탑 ?핸들|핸드백|핸들백|사첼'),('tote','토트|쇼퍼|쇼핑백|카바(?!레)'),('crossbody','크로스 ?바디|크로스 ?백'),('shoulder','숄더 ?백|(슬링|체인) 포셰트'),('mini','미니 ?백|마이크로|나노'),('shoulder~','(?<!슬링)백$|(?<!슬링)백 |가방')]),
('shoes',[('rainboots','레인 ?부츠|스노우? ?부츠'),('western','웨스턴 부츠|카우보이'),('combat','컴뱃|워커|바이커 부츠|레이스업 부츠'),('ankle','앵클( ?부츠)?|첼시( ?부츠)?|부티'),('otk','오버 ?더 ?니|사이하이'),('boots','부츠'),('espadrille','에스파드리유'),('clog','클로그|사보'),('slide','슬라이드|슬리퍼$|풀 ?샌들|플립플롭|쪼리|(?<!무)통'),('sandals','샌들'),('slingback','슬링백'),('mule','뮬'),('maryjane','메리 ?제인'),('flats','발레리나|발레 ?(슈즈|플랫|플랏)|플랫( 슈즈)?$|플랏'),('driving','드라이빙|모카신|드라이버'),('boat','보트 슈즈|데크'),('loafer','로퍼'),('monk','몽크'),('derby','더비|옥스포드|옥스퍼드|브로그|레이스업( 슈즈)?$'),('sneakers','스니커즈|(?<!스)트레이너$|로우 ?탑|하이 ?탑|러너'),('pumps','펌프스|데콜테|하이힐'),('kitten','키튼 ?힐')]),
('clothing',[('swim','수영복|수영 팬츠|스윔수트|스윔슈트|스윔|비키니|트렁크 수영'),('gown','(새틴|실크|튤|시폰|자카드|크레이프|이브닝|쿠튀르|캐디|조젯|시퀸|크리스탈|크리스털|저지|드레이프|롱|레이스|벨벳|비스코스|홀터|컷아웃|코르셋|튜브|스트랩리스|페더|비즈|새시|플로럴|프린트|오프숄더|원숄더|메시|울).{0,12}가운$'),('lounge','트렁크 \\d팩|트렁크$|팬티|티팬티|파자마|(?<!리)브라(?!운|스|이|질)|브리프|란제리|복서|언더웨어|가운$|(?<!글)로브$|바디수트|보디수트|라운지웨어'),('jumpsuit','점프 ?수트|오버올|커버올'),('suit','(?<!스윔)(?<!점프)(?<!보디)(?<!바디)수트$|(?<!파라)슈트$|턱시도$|셋업|정장'),('trench','트렌치'),('cape','케이프|판초'),('parka','파카|윈드 ?브레이커|아노락|우비|바람막이'),('down','(?<!버튼 )(?<!버튼)다운|패딩(?!턴)|푸퍼|퍼퍼|구스'),('shearling','시어링|무스탕|양털 (코트|재킷)|퍼 코트'),('denimjk','데님 .*(재킷|자켓|블루종)|진 재킷'),('leatherjk','(가죽|레더|램스킨|스웨이드|나파|카프스킨).*(재킷|자켓|블루종|봄버)|바이커 재킷'),('blouson','(나일론|후드|테크니컬|경량) (재킷|자켓)$|나일론 후드 재킷|블루종|봄버|보머|바시티|테디 재킷'),('overshirt','셔츠 ?재킷|셔켓|섀킷|오버 ?셔츠'),('tweed','트위드 .*(재킷|자켓)'),('coat~','코트'),('vest','웨이스트 ?코트|베스트|질레|조끼'),('blazer~','블레이저|[자]디건$|Jardigan|재킷|자켓'),('cardigan','가디건|카디건'),('turtleneck','터틀 ?넥|터틀넥|롤 ?넥|목폴라|모크넥'),('polo','폴로|피케|카라 티'),('hoodie','후디|후드 스웨트셔츠|후드 스웻|후드 ?(집업|티|스웨트|풀오버)|후드$|집업$|지퍼 업$'),('sweat','스웨트 ?셔츠|스웻|맨투맨|스웨트셔츠'),('knit','스웨터|니트( 탑| 톱)?$|풀오버|크루넥|브이넥|점퍼'),('tee','티 ?셔츠|티$|티셔츠'),('blouse','블라우스'),('knitdress','니트 .*(드레스|원피스)'),('gown','이브닝 ?드레스|가운|롱 .*드레스$(?<=이브닝)'),('onepiece','드레스|원피스'),('skirt','스커트|치마|킬트'),('shorts','쇼츠|반바지|버뮤다'),('leatherpt','(가죽|레더|램스킨|나파|스웨이드).*(팬츠|바지|레깅스)'),('denim','데님 (팬츠|바지)|데님$|청바지|진$|진스|(데님|워시).*(팬츠|바지|진)'),('track','트랙|조거|조깅|스웨트 ?팬츠'),('ski','스키'),('pants~','팬츠|바지|트라우저|슬랙스|레깅스|(?<!푸)치노'),('shirt~','셔츠'),('top','탑$|톱$|탱크|뷔스티에|캐미솔|크롭$|탑 |톱 ')]),
('jewelry',[('cuff','커프 ?링크|커프스|타이 (바|핀|클립|링)'),('hoop','후프( 이어링)?'),('stud','스터드( 이어링)?|이어스터드'),('earring','이어 ?커프|이어 ?클립|이어링|귀걸이|귀고리|이어클립'),('engagement','약혼|인게이지먼트|솔리테어'),('band','웨딩|밴드 링|결혼|가드링|이터니티|커플링'),('bangle','뱅글|커프$|커프,|커프 |힌지드'),('tennis','테니스'),('bracelet','브레이슬릿|브레이슬렛|팔찌'),('longneck','롱 네크리스|쏘뜨와|소투아르|롱 목걸이'),('necklace','네크리스|목걸이|펜던트|초커|체인$|라리에트'),('signet','시그닛'),('ring','(?<!스털)(?<!시어)(?<!실)(?<!테일러)(?<![가-힣]드)링(?![가-힣])|반지(?!갑)'),('brooch','브로치|핀$|(?<!이어 )(?<!이어)클립$'),('charm','참$|참 |태그|(?<![가-힣])키$|(?<![가-힣])키,')]),
('watch',[('tourbillon','뚜르비옹|투르비용|투르비옹|뚜르비용'),('complication','미닛 리피터|그랑 컴플|스플릿|라트라팡테'),('calendar','퍼페추얼|퍼페츄얼|애뉴얼|문페이즈|캘린더|문$|문 |데이 ?데이트'),('skeleton','스켈레톤|오픈워크'),('chrono','크로노그래프'),('gmt','GMT|월드 ?타임|듀얼 타임|세계 시간'),('diver','다이버|섭머저블|서브머저블|아쿠아타이머|씨마스터'),('pilot','파일럿'),('otherwatch~','워치|시계|지오스피어|보헴 데이|오토매틱 데이트')]),
('beauty',[('perfume','EDP|EDT|퍼퓸|오드|오 드|향수|뚜왈렛|트왈렛|빠르펭|코롱'),('candle','캔들|향초'),('homescent','디퓨저|룸 스프레이|홈 프래그런스'),('lip','립스틱|(?<!클)립 |립밤|루즈|립 ?글로스'),('nail','네일'),('bodycare','바디|핸드 크림|샤워'),('eyecheek','아이 ?(섀도|펜슬|라이너|브로|크림)|마스카라|블러셔'),('base','파운데이션|쿠션 파운')]),
('home',[('tableware','스트레이너|필러$|접시|플레이트|볼$|보울|플래터|디쉬|커트러리 세트|냅킨|티어 스탠드'),('teaware','(커피|카푸치노|에스프레소|티|머그)잔|머그|찻잔|컵|티 ?팟|커피|소서'),('glassware','글라스|글래스|텀블러|플루트|디캔터|저그|카라프|샴페인 (잔|쿨러)'),('cutlery','포크|나이프|스푼|커트러리'),('tray','코스터|트레이|재떨이|애쉬트레이'),('vase','베이스|화병|꽃병|오브제|조각|피규어|스노우 ?(볼|글로브)|촛대|캔들 ?홀더|액자|프레임|시계$|박스$|오너먼트'),('cushion','쿠션|러그|카펫'),('blanket','플레이드|플래드$|플레드|블랭킷|담요|스로우?|쓰로우'),('bedding','타월|필로우 ?케이스|린넨 세트|배스로브|침구|이불|베개|시트|바스로브'),('game','게임|체스|카드 세트|주사위|볼링|퍼즐|공$|라켓|도미노'),('kids','베이비|딸랑이|유아|키즈'),('book','북$|책|데스크|페이퍼웨이트|북마크|편지')])]
CATOF={s.rstrip('!~'):c for c,l in R for s,_ in l};CATOF['pouch']='acc';CATOF['cuff']='acc';CATOF['haircare']='beauty'
RX=[(c,[(s,re.compile(p)) for s,p in l]) for c,l in R]
SHELF=[('bag','가방|백(?!\\S)|핸드백|토트|숄더|Bags?|여행'),('shoes','슈즈|신발|스니커즈|샌들|부츠|로퍼|Shoes'),('jewelry','주얼리|쥬얼리|네크리스|브레이슬릿|이어링|(?<!테일러)(?<!스털)(?<!시어)링$|반지|팔찌|목걸이|귀걸이'),('watch','시계|워치'),('clothing','의류|레디|기성복|아우터|니트웨어|셔츠|팬츠|드레스|스커트|재킷|코트|데님|수영복|Clothing'),('beauty','향수|뷰티|프래그런스|퍼퓸'),('home','홈|리빙|테이블|테이블웨어|home'),('acc','액세서리|소가죽|스몰 레더|지갑|벨트|스카프|선글라스|모자|가죽 (소품|제품)|타이|양말|필기구|참')]
def shelf(bc):
    for x in reversed(bc or []):
        for c,p in SHELF:
            if re.search(p,x):return c
def ksub(name,bc=(),only=None):
    if only=='any':bc=[]
    n=re.split(r'\s*[,(]\s*| - ',name)[0].strip();n=name if only=='watch' or shelf(bc)=='watch' and only is None else n;n=re.sub(r'\s*\([^()]*\)','',name).strip() if re.fullmatch('((나파|송아지|양|크로코) ?)?(가죽|울|실크|코튼|캐시미어|스웨이드|시어링|데님|메탈|리넨|린넨|모헤어|나일론|캔버스|새틴|벨벳|레이스|에나멜|크리스털|레진|니트|포플린|저지| )+',n) else n;c0=(shelf(bc) if only is None else only) if only!='any' else None
    for s,p in(('keyring',r'키 ?링(?!크)|키 ?체인|백 ?참'),('sunglasses','선글라스|고글$'),('glasses',r'안경(테)?$|옵티컬$'),('hair','헤어 ?밴드|헤드밴드')):
        if re.search(p,n):return s
    if c0=='watch' and re.search('시계$|워치$',n.strip()) and not re.search('크로노|투르|뚜르|스켈레톤|캘린더|GMT',n):return 'otherwatch'
    if c0=='beauty' and re.search('샴푸|컨디셔너',n):return 'haircare'
    if c0=='beauty' and re.search('파우더',n):return 'base'
    if c0 is None or c0 in('bag','acc','clothing','home'):
        for s,p in(('blazer','스포츠 ?코트$'),('briefcase','(아타셰|브리프) ?케이스$|폴리오$'),('coat','카디건 코트$'),('jumpsuit','플레이수트$'),('swim','보드 쇼츠$'),('denim','(?<![가-힣])진( ?[–-] ?\\w+)?$'),('bucket','버킷 ?백$'),('overshirt','셔츠 ?재킷$'),('cape','(?<!에스)케이프$'),('down','(다운|패딩(?!턴)|푸퍼) ?재킷$'),('keyring','(백|파우치|크로스바디|키|가방) ?참$'),('necklace','(네크리스|초커)$'),('slide','타월 슬리퍼$'),('slingback','슬링백$'),('otherwatch','(?<![벽상])시계$'),('candle','(?<!티라이트 )캔들( ?\\d+ ?GR?)?$'),('haircare','샴푸|컨디셔너')):
            if re.search(p,n.strip()):return s
    if re.search('(저지|코튼|모달|리브드).*(트렁크|팬티|브라렛?|브리프)$',n):return 'lounge'
    order=[c for c,_ in RX]
    def look(c,t):
        l=dict(RX)[c];best=None;rest=None
        for s,r in l:
            m=None
            for m in r.finditer(t):pass
            if not m:continue
            if s[-1]=='~':rest=(m.end(),s) if rest is None or m.end()>rest[0] else rest
            elif best is None or m.end()>best[0]+1:best=(m.end(),s)
        # a plain word (bag, jacket, trousers) says the kind only when nothing nearer to it does; "shirt dress" ends as a dress
        if best and rest and c=='clothing' and rest[0]>best[0]+6:return rest
        if best and c=='clothing' and best[1] in('leatherjk','tweed','blazer','blouson','parka','vest','cape') and re.search('(?<!버튼 )(?<!버튼)다운|패딩(?!턴)|푸퍼|퍼퍼',t):return(best[0],'down')
        if not best and rest and c=='clothing' and re.search('(?<!버튼 )(?<!버튼)다운|패딩(?!턴)|푸퍼|퍼퍼',t):return(rest[0],'down')
        return best or rest
    if c0:
        for t in(n,name):
            b=look(c0,t)
            if b and b[1][-1]!='~':return b[1].rstrip('!~')
            for c in order: # the shelf is a mixed one: the last word of the name decides
                q=look(c,n) if c!=c0 else None
                if q and (q[1][-1]!='~' or c=='clothing') and q[0]>=len(re.sub(r'\s*[\d.]+ ?(mm|cm)?$','',n))-1:return q[1].rstrip('!~')
            if b:return b[1].rstrip('!~')
        if c0 in('bag','acc'):
            b=look('acc' if c0=='bag' else 'bag',n)
            if b:return b[1].rstrip('!~')
        for x in reversed(bc or []):
            b=look(c0,x)
            if b:return b[1].rstrip('!~')
        return None if c0 not in('watch',) else 'otherwatch'
    c=[(look(c,n),c) for c in order];c=[x for x in c if x[0]]
    if not c:return ksub(name.replace(',',' ').replace('(',' '),(),only) if n!=name and re.search('[,(]',name) else None
    return max(c,key=lambda x:x[0][0])[0][1].rstrip('!~')
if __name__=='__main__':
    for t,b in(('체크 트리밍 코튼 지퍼 후디',['여성','의류','후디 ∙ 스웨트셔츠']),('저지 바이커 쇼츠',['패션','여성','의류','팬츠 & 쇼츠','저지 바이커 쇼츠']),('티파니 노트 더블 로우 힌지드 뱅글, 옐로우 골드',['주얼리','브레이슬릿']),('포슬린 프린트 실크 스카프',['여성복','액세서리','스카프']),('Caradoc 버킷 백',[]),('메탈릭 브이로고 디테일 데님 팬츠',['남성','의류','데님웨어']),('리베르소 원 모노페이스',['시계']),('블랙 Eluvi 선글라스',['여성','액세서리','선글라스']),('포제션 링',['주얼리']),('더블 울 코트',['여성','코트와 재킷']),('자수 스웨이드 클로그 보스턴',['여성','슈즈','샌들']),('Tiriol 데님 다운 셔츠 재킷',['남성','아우터웨어','셔츠 재킷'])):print(t,'->',ksub(t,b))
