# Latin words left in the Korean names of ko/kb: the usual Korean spelling; Rolex and Tudor numbers in capitals as the houses write them
import re
W=dict(z.split('|') for z in '''ROUCHE|루슈;Rouche|루슈;MURANO|무라노;GLASS|글라스;Armani|아르마니;Archivio|아르키비오;Love|러브;True|트루;Schlumberger|쉴럼버제;Days|데이즈;Marina|마리나;Due|두에;Luna|루나;Acciaio|아치아이오;Firenze|피렌체;Giorni|조르니;Navy|네이비;SEALs|씰;Seals|씰;Automatic|오토매틱;Automa|오토매틱;Logo|로고;Militare|밀리타레;Rossa|로사;Experience|익스피리언스;Ultra|울트라;Deep|딥;Sealand|시랜드;Purdey|퍼디;TuttoOro|투토오로;Chrono|크로노;Cosmopolite|코스모폴리트;Edition|에디션;Happy|해피;Diamonds|다이아몬드;Sport|스포츠;Octagonal|옥타고날;Round|라운드;Cross|크로스;Vienna|비엔나;Green|그린;Red|레드;Blue|블루;White|화이트;Black|블랙;Celadon|셀라돈;Checkerboard|체커보드;Triangles|트라이앵글;Stripes|스트라이프;Plinth|플린스;New York|뉴욕;Zefiro|제피로;Plume|플룸;Meribel|메리벨;Iride|이리데;Via Veneto|비아 베네토;Sea Island|시아일랜드;Essential|에센셜;Jardigan|자디건;Journey|저니;Barberini|바르베리니;Trama|트라마;Ventiquattro|벤티콰트로;Locke|로크;Unico|유니코;Titanium|티타늄;Water|워터;Sapphire|사파이어;King Gold|킹 골드;Wfp|WFP;Turbillon|투르비용;Tourbillon|투르비용;GMT|GMT;Equation of Time|이퀘이션 오브 타임;Power Reserve|파워 리저브;Limited|리미티드;Pilot|파일럿;Chime|차임;insole|인솔;Apple|애플;AirPods|에어팟;iPad|아이패드;Upton|업튼;crater|크레이터;rhombus|마름모;cushioned|쿠션;delavé|들라베;lacci|라치;burl|벌;padding|패딩;Soft|소프트;Veggies|베지;Balloon|벌룬;Wulu|우루;Norrøna|노뢰나;Aiiro|아이이로;Panthère|팬더;Prada Made in India|프라다 메이드 인 인디아;Inspired|인스파이어드;Kolhapuri|콜하푸리;Chappals|차팔;Oakley|오클리;Gymnasium|짐나지움;MacQueen|맥퀸;d'Élite|델리트;New Balance|뉴발란스;Miu Miu|미우미우;Base|베이스;Titanio|티타니오;Makers|메이커스;Bay|베이;Fifth|피프스;Avenue|애비뉴;MagSafe|맥세이프;iPhone|아이폰;Carbotech|카보테크;Officine|오피치네;Perpetual|퍼페추얼;Calendar|캘린더;Flyback|플라이백;Ceramica|세라미카;Union|유니언;Square|스퀘어;HardWear|하드웨어;ARMATAE|아르마타에;FLORES|플로레스;Corso Como|코르소 코모;Denim|데님;Collection|컬렉션;Ceramic|세라믹;Soldier|솔저;All|올;Petrol|페트롤;Regatta|레가타;Transat|트랜샛;Classique|클라시크;Dieci|디에치;Rosso|로소;Destro|데스트로;Cuff|커프;Deco|데코;RAMAGE|라마주;Galleria|갈레리아;warp|워프;micromodal|마이크로모달;hidden|히든;Soho Line|소호 라인;Tongue|텅;haired|헤어;brimmed|브림;Vagabond|배거본드;Elba|엘바;Performa|퍼포마;Virgilio|비르질리오;Escorial|에스코리알;Brunico|브루니코;Banana|바나나;Lipstick|립스틱;Florid|플로리드;Riviere|리비에르;Camo|카모;Carbon|카본;Beige|베이지;Steel|스틸;Pavé|파베;Bi-Axis|바이액시스;Frame|프레임;Neo|네오;Houndstooth|하운즈투스;Classic|클래식;Miglia|밀리아;Mille|밀레;MILLE|밀레;MIGLIA|밀리아;RACING|레이싱;COLOURS|컬러스;California|캘리포니아;Officer|오피서;Vendôme|방돔;One|원;Quattro|콰트로;Spirit|스피릿;Marble-effect|마블 이펙트;Nozea|노제아;Vorluna|보를루나;Pro|프로;Max용|맥스용;Bone|본;Day|데이;Night|나이트;Silver|실버;Pink|핑크;Brown|브라운;Grey|그레이'''.split(';'))
K=re.compile(r"(?<![A-Za-z가-힣'’.&-])("+'|'.join(sorted(map(re.escape,W),key=len,reverse=True))+r")(?![A-Za-z'’-])")
PET=re.compile(r'(?i)\b(?:tits|hardcore)\b|반려견|반려동물|강아지|(?<![가-힣])도그 (?!참|태그|휘슬|소호|셰이프|모티프|프린트|자수|펜던트|브로치|키)|(?<![가-힣])펫 (?!키체인|참)') # clothes and leads for a dog
def fix(k,b):
    if b in('rolex','tudor'):return re.sub(r'\b(?=[a-z0-9]*\d{4})(m?\d{3,}[a-z0-9]*)',lambda m:m[1].upper(),k)
    if b in('chopard',):k=re.sub(r"L['’][Hh]eure [Dd]u Diamant(?: \(디아망트\))?",'뢰르 뒤 디아망',k)
    if b=='panerai':k=k.replace(' for Purdey',' 포 퍼디')
    k=k.replace('엑스트라 라지(extra-large)','엑스트라 라지')
    k=k.replace('laboratory-grown','랩그로운')
    k=re.sub(r'(?<=[가-힣]) and (?=[가-힣])',' & ',k)
    if b=='moncler':k=re.sub(r'([A-Za-z]{4,})(?=[가-힣]{2})',r'\1 ',k)
    i=k.find(' (');h,t=(k,'') if i<0 else (k[:i],k[i:])
    h=re.sub(r' {2,}',' ',K.sub(lambda m:W[m[1]],h))
    m=re.match(r'^(.+?) (?:with|in) (.+)$',h)
    if m and re.search('[가-힣]',m[1]) and re.search('[가-힣]',m[2]) and not re.search('[A-Za-z]{3,}',re.sub(r'\b(?:with|in|and)\b','',m[2])):h=(re.sub(r' (?:and|with|in) ',' & ',m[2])+' '+m[1])
    return h+t
nk=lambda t:re.sub(r'[^a-z0-9가-힣]','',t.lower())
def run(L,had=()):
    """every name of the list; where two items of a house would then be called the same, the model number is added"""
    import collections
    n=0;C=collections.Counter((x['b'],nk(x['k'])) for x in L);C.update((b,nk(k)) for b,k in had)
    for x in L:
        z=fix(x['k'],x['b'])
        if z==x['k']:continue
        if C[x['b'],nk(z)]:
            c=x['n'].split()[-1];z=f"{re.sub(r' [(][^()]*[)]$','',z)} ({c})" if re.search(r'\d{3}',c) and c not in z else x['k']
            if z==x['k'] or C[x['b'],nk(z)]:continue
        if len(z)<=60:C[x['b'],nk(z)]+=1;x['k']=z;n+=1
    return n
