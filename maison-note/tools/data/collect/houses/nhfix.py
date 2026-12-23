# corrections by hand to the items of the new shops (names, kinds); runs after final2.py
import json,glob,re
O='tools/data/catalog/';L=[json.loads(l) for f in sorted(glob.glob(O+'nh*.products.jsonl')) for l in open(f) if l.strip()]
drop=0;R=[]
def has(x,b,r):return x['b']==b and re.search(r,x['n'],re.I)
FR=[('쿼츠 베르','그린 쿼츠'),('쿼츠 퓌메','스모키 쿼츠'),('쿼츠 로즈','로즈 쿼츠'),('쿼츠 시트론','레몬 쿼츠'),('쿼츠 라방드','라벤더 쿼츠'),('투르말린 로즈','핑크 투르말린'),('투르말린 블루 베르','블루 그린 투르말린')]
OLT={'Harry Potter - The Philosopher':'해리 포터와 마법사의 돌 북 클러치','For the Love of Champagne':'포 더 러브 오브 샴페인 북 클러치','Le Petit Prince - With His Rose':'어린 왕자와 장미 북 클러치','La Dolce Vita Book':'라 돌체 비타 북 클러치','Tote Small Coral Dolce Vita':'돌체 비타 코랄 스몰 토트백','Little Red Riding Hood':'빨간 모자 북 클러치','Pride and Prejudice':'오만과 편견 북 클러치','Alice in Wonderland - The White':'이상한 나라의 앨리스 흰 토끼 북 클러치','Alice in Wonderland Book':'이상한 나라의 앨리스 북 클러치','La Fille du Ciel':'라 피유 뒤 시엘 북 클러치','Tiger in a Tropical':'트로피컬 스톰 타이거 북 클러치','Snow White':'백설공주 북 클러치','The Scarlet Letter':'주홍 글씨 북 클러치','NYC - The City':'NYC 시티 오브 드림스 북 클러치','Après-Ski':'아프레 스키 백','Parisian Caviar':'파리지앵 캐비아 클러치','La Rose Book':'라 로즈 북 클러치','Omissive':'오미시브 오스 북 클러치'}
TAS=dict(l.rstrip('\n').split('=',1) for l in open('.work/nh/taschen.txt') if '=' in l)
for x in L:
    b,n,k=x['b'],x['n'],x['k'];c0=(x['c'],x['s'])
    def kind(c,s):x['c'],x['s']=c,s;x.pop('z',None)
    if b=='dedon':
        if re.search('REAV',n):k='REAV 파라솔 '+('스퀘어 M' if 'square' in n else '헥사곤 S');kind('home','furniture')
        if has(x,b,'Beach chair incl'):k='티보 비치 체어 (바퀴·쿠션 포함)'
        if x['s'] in('cushion','umbrella'):kind('home','furniture')
        k=k.replace('포함 세라믹 테이블탑','(세라믹 상판)').replace('포함 글라스 탑','(유리 상판)').replace('세라믹 테이블탑','세라믹 상판').replace('글라스 테이블탑','유리 상판').replace('HPL 테이블탑','HPL 상판').replace('카운터 하이','카운터 높이').replace('파라솔 홀 티보 다이닝 테이블','티보 다이닝 테이블 (파라솔 구멍)').replace(' 가구','').replace('액세서리 랜턴','랜턴').replace('미네랄 컴포지트','미네랄 복합 상판')
        for r,z in(('TIBBO coffee table L','티보 커피 테이블 L'),('TIBBO bench L','티보 벤치 L'),('lantern L','DALA 랜턴 L')):
            if re.search(r+r'\b',n):k=z
        if n=='TIBBO bench':k='티보 벤치'
        x['n']=n=n.replace('*','').replace('MYMI MYMI','MYMI').replace('incl.','incl.')
    if b=='taschen':
        t=next((v for q,v in sorted(TAS.items(),key=lambda z:-len(z[0])) if n.startswith(q)),None)
        if not t:drop+=1;continue
        k=t+(' 아트북' if len(t)<9 else '')
    if b=='blumarine':
        k=k.replace('피 코트','피코트').replace('터틀 넥','터틀넥')
        if re.search(r'(?i)\bskirt\b',n):kind('clothing','skirt')
    if b=='crivelli':
        k=k.replace('네크리스 레이어','레이어스 네크리스').replace('레이어 이어링','레이어스 이어링').replace('Plus1','플러스1').replace('라이크 블랙','라이크 맨 블랙');x['n']=n=n.replace('Collana Layers','Layers Necklace')
    if b=='ercuis':
        k=k.replace(' 테이블웨어','').replace('인스턴트 프레시유','앵스탕 프레시유').replace('뱅글 냅킨','종 냅킨').replace('레이들 펀치 볼','펀치볼 국자').replace('트레이 치즈','치즈 트레이').replace('3 라이츠','3구').replace('3 컵','3칸').replace('2 티어','2단')
        if 'Napkin ring' in n:kind('home','tableware')
        if 'Caviar set' in n:kind('home','tableware');k='에스카파드 트랑자 캐비아 세트'
        if 'Picture frame' in n:k=k.replace('픽처 프레임 아베세데르','픽처 프레임')
    if b=='hastens':
        if re.search('Pillow Case|Sheet',n):kind('home','bedding')
        k=k.replace('필로우 케이스 옥스포드','옥스포드 필로우 케이스')
    if b=='moooi':
        if re.search('Body Wash|Playing Cards|Perch Light Branch',n) and 'Perch' not in n:drop+=1;continue
        if 'Room Fragrance' in n:kind('beauty','homescent');k=re.sub(r'^룸 프래그런스 (.+)$',r'\1 룸 프래그런스',k)
        if 'Carpet' in n:kind('home','cushion')
        if 'Bed Scarf' in n:kind('home','blanket')
        k=k.replace(' 세트 타월',' 세트').replace('우산 스퀴드','엄브렐라 스퀴드').replace('램프 플로어','플로어 램프').replace('라이트 플로어','플로어 라이트').replace('킬링 피기 뱅크','더 킬링 오브 더 피기 뱅크')
    if b=='picchiotti':
        k=k.replace('러브 컬러','러브 오브 컬러').replace('Masterpicies ','');x['n']=n=n.replace('Masterpicies ','')
        k=k.replace('사파이어 이터니티 캐스케이드 사파이어','이터니티 캐스케이드 사파이어').replace('샹들리에 사파이어 캐스케이드 사파이어','샹들리에 캐스케이드 사파이어')
    if b=='barovier-toso':k=k.replace('월 벽등 램프','벽등').replace('퍼스트 데임','프리미에르 담')
    if b=='clive-christian':k=k.replace('x ','X ').replace('디퓨저 퍼퓸','디퓨저').replace('레드 티 베티버','L 레드 티 베티버');x['n']=n=n.replace('Diffuser Perfume','Diffuser')
    if b=='moser':
        if 'Discovery Set' in n:kind('home','glassware')
        k=k.replace('카라페 1000 ml 글라스','카라페 1000 ml')
    if b=='nikos-koulis':x['n']=n=re.sub(r'^(Oui|OUI) ','OUI ',n)
    if b=='rubinacci':
        if 'uspenders' in n:kind('acc','belt');k=k.replace(' 라운지웨어','')
        k=k.replace('프린스 웨일스','프린스 오브 웨일스').replace('데이 백','데이 투 데이 백')
        if n=='Bracelet':k='스털링 실버 브레이슬릿'
    if b=='tom-dixon':k=k.replace(' 시스템 램프',' 시스템').replace('촛대 퍼티 테이블웨어','촛대 퍼티').replace('라이트 라운지 코너','오른쪽 라운지 코너').replace('라이트 셰즈 롱','오른쪽 셰즈 롱')
    if b=='leo-pizzo':k=k.replace('비올라 펜시에로','비올라 델 펜시에로')
    if b=='georges-hobeika':
        k=k.replace('Crystallized','크리스탈')
        if n.endswith('Skirt'):kind('clothing','skirt')
        if n.endswith('Shirt'):kind('clothing','shirt');k=k.replace(' 드레스','')
        if n.endswith('Shawl'):drop+=1;continue # its picture shows the dress under it
        if n.endswith('Bodysuit'):kind('clothing','top')
    if b=='elizabeth-locke' and 'Earring Charms' in n:kind('jewelry','charm') # earring charms: hang on another earring, sold without it
    if b=='peserico' and n=='Wool and cashmere zip-up sweater':kind('clothing','cardigan')
    if b=='lorena-antoniazzi' and 'Polo Collar Blouse' in n:kind('clothing','blouse')
    if b=='ercuis' and 'Ladle' in n:kind('home','tableware')
    if b=='marla-aaron' and n in('Rolo Chain','MiniMega Curb Chain'):kind('jewelry','bracelet')
    if b=='elizabeth-locke':
        k=k.replace('18th 센추리 갬블링 카운터 펜던트','18세기 게임 칩 펜던트').replace('에인션트 로만 실버 코인 펜던트','고대 로마 은화 펜던트')
        m=re.match(r"(.+?) 'Horse with Sleeping Maiden'",n);cm={'Light Aqua':'라이트 아쿠아','Pink':'핑크','Crystal':'크리스탈'}
        if m:k=f'{cm.get(m[1],m[1])} 말과 잠든 소녀 인탈리오 펜던트'
        if 'Goddess with Chariot' in n:k='라이트 앰버 전차를 탄 여신 인탈리오 펜던트'
        if 'Goddess at Altar' in n:k=('라이트 아쿠아' if 'Aqua' in n else '크리스탈')+' 제단의 여신 인탈리오 펜던트'
    if b=='jacquie-aiche':k=re.sub(r' 드$| 드롭 스$|스터드 이$|스터드 이어$','',k);k=k if re.search('스터드|링|네크리스|초커|이어링',k) else k+' 스터드 이어링'
    if b=='lock-co':
        k=k.replace('캡 햇','캡').replace('킹 로즈','킹스 로즈').replace('레드 후드 햇','레드 후드').replace('록 & 코','락 앤 코');x['n']=n=re.sub(r'\b(Hood|Warmer) hat$',r'\1',re.sub(r' hat$',' Hat',n) if not re.search('Hood|Warmer',n) else n)
        if 'Neck Warmer' in n:kind('acc','muffler');k='화이트브리지 터콰이즈 넥 워머'
    if b=='lorena-antoniazzi':
        k=k.replace('크레페','크레이프').replace('피 코트','피코트').replace('쇼트 봄바드','쇼트 봄버 재킷')
        if 'Bombard' in n:kind('clothing','blouson')
        if 'Teddy' in n:kind('clothing','hoodie')
        if n=='Virgin Wool Cape':kind('clothing','cape');k='버진 울 케이프'
    if b=='lucifer-vir-honestus':
        k=k.replace('18 KT','18K').replace('백조','시뇨')
        if 'Medieval' in n:k='스털링 실버 메디벌 브레이슬릿 (로듐 도금)';x['n']=n='Sterling Silver Medieval Bracelet Plated With Rhodium'
        if 'Plated With Black Enamel' in n:k='실버 블랙 에나멜 시트린 링'
        if 'Vermeil Rose Gold' in n:k='로즈 골드 버메일 포이스 링 (런던 블루 토파즈)'
        if 'Organic Band' in n:kind('jewelry','band');k=k.replace(' 뱅글',' 링')
        if '18k Platinum' in n:k='플래티넘 블루 사파이어 테니스 링';x['n']=n='Blue cabochon sapphires Platinum Tennis Ring'
        if 'Akoya pearls pearls' in n:x['n']=n=n.replace('pearls pearls','pearls');
    if b=='maison-michel':
        if n.startswith(('Nouvel Bonnie','Martine','Clem beanie','Rais cap','Heidi')):drop+=1;continue # a lead, not a hat; shown twice; for children
        if n.startswith('Margaret'):kind('acc','hair');k='마가렛 헤어 타이'
        if n.startswith('Lana'):k='라나 햇'
        x['n']=n=re.sub(r' (hat|cap|beanie|headband|hair clip|beret hat)$',lambda m:' '+m[1].title().replace(' Hat','') if m[1]=='beret hat' else ' '+m[1].title(),n);k=k.replace('베레 햇','베레')
    if b=='marc-antoine-barrois':x['n']=n=re.sub(r'^N°\w+$',lambda m:'N°'+m[0][2:].upper(),n);k=re.sub(r'^N (\w+) 캔들',r'N°\1 캔들',k);k='마이 올팩티브 어드레스 캔들 3개 세트' if 'Addresses' in n else k
    if b=='marie-helene-de-taillac':
        m=re.match(r'(이어링|펜던트|링|브레이슬릿|네크리스|참|글러브) (.+)$',k)
        if m:k=re.sub(' '+m[1]+'$','',m[2])+' '+{'글러브':'장갑'}.get(m[1],m[1])
        for a,z in FR:k=k.replace(a,z)
        k=k.replace('가브리엘 D','가브리엘 데스트레').replace('엘리자베스 티','엘리자베스 T.').replace(' 교체용','')
        for r,z in(('Arc-en-Ciel','아르캉시엘 네크리스'),('Felix le Chat','펠릭스 르 샤 오닉스 펜던트'),('Coup de Foudre','쿠 드 푸드르 라피스 라줄리 펜던트'),('mélangeurs','MHT 쉬르레알리스트 유리 머들러 세트'),('Vide-poche Nuage','누아주 마블 트레이'),('Pochette Pamplemousse','팜플무스 실크 클러치 로열'),('Cardigan précieux','프레시유 x 필링스 카디건 로즈'),('Gants Précieux','프레시유 x 필링스 장갑 바이올렛'),('Charm Cœur','하트 참'),('Charm Étoile','스타 참'),('Bracelet Cœur','하트 로즈 쿼츠 브레이슬릿')):
            if r in n:k=z
        x['n']=n=re.sub(r' - rempl\w+$','',n)
        if 'mélangeurs' in n:kind('home','glassware')
    if b=='marla-aaron':
        if 'Kit' in n:drop+=1;continue
        if 'String Project' in n:kind('jewelry','bracelet');k=k.replace(' 라운지웨어','')
        k=re.sub(r'(?<![가-힣])록(?![가-힣])','락',k)
        if re.search(r'(?i)lock|pushmi',n) and not re.search(r'(?i)\bring\b|necklace|bracelet|chain',n):kind('jewelry','charm');k=k.replace(' 네크리스','')
        if re.search(r'(?i)chain$',n):kind('jewelry','bracelet' if 'bracelet' in x['src'] else 'necklace')
    if b=='mbr':
        if re.search(r'(?i)\bbox\b|^blue$',n):drop+=1;continue
        if re.match('(?i)the best',n):k='더 '+k
        if n=='The Cream':k='더 크림'
    if b=='olympia-le-tan':
        for r,z in OLT.items():
            if n.startswith(r):k=z
        if n in('Backgammon',):kind('home','cushion');k='백개먼 쿠션'
        if n=='Après-Ski':kind('bag','tophandle')
        if n=='Parisian Caviar':kind('bag','clutch')
        x['n']=n=n.replace('"','')
    if b=='orto-parisi' and 'Luxury Rag' in n:drop+=1;continue # a robe, not a scent
    if b=='perris-monte-carlo':
        k=k.replace('플라워 씨사이드','피오리 디 마레')
        for r,z in(("Bois d'Oud","부아 두드"),('Ambre Gris','앙브르 그리'),('Arancia di Sicilia','아란치아 디 시칠리아'),('Musk Extr','머스크 엑스트렘')):
            if n.startswith(r):k=z
    if b=='peserico':k=k.replace('천연 레더','레더')
    if b=='seaman-schepps':k=k.replace('립 커프','리가테 커프')
    # what the name states is in the facts too
    if x['c'] in('clothing','acc') and re.search(r'(?i)cashmere',n) and 'cashmere' not in x['mt']:
        x['mt']=(x['mt']+['cashmere'])[-5:];x['spec']['소재']=', '.join([q for q in [x['spec'].get('소재')] if q]+(['캐시미어'] if '캐시미어' not in x['spec'].get('소재','') else []))
    if 'Spiralina' in n:x['spec']={'소재':'18K 옐로 골드'};x['mt']=['yg'];x['cl']=['gold']
    x['k']=re.sub(r'\s+',' ',k).strip()
    if x['spec'].get('크기') in('스몰',):pass
    if b=='marc-antoine-barrois' and 'Addresses' in n:x['spec']={}
    R.append(x)
seen=set();U=[]
for x in R:
    q=(x['b'],x['k'])
    if q in seen:drop+=1;continue
    seen.add(q);U.append(x)
for f in glob.glob(O+'nh*.products.jsonl'):open(f,'w').close()
import collections
G=collections.defaultdict(list)
for x in U:G[x['c']].append(x)
for c,l in G.items():open(f'{O}nh{c}.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in l)+'\n')
print('kept',len(U),'left out',drop)
