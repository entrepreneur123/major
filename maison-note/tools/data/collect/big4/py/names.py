# Korean names word by word from .work/dic/out*.tsv; the order of words follows Korean shops ("cardigan in wool" -> 울 카디건)
import json,re,collections,os,random,sys,unicodedata
D={}
for i in range(1,30):
    f=f'.work/dic/out{i}.tsv'
    if os.path.exists(f):
        for l in open(f):
            q=l.rstrip('\n').split('\t')
            if len(q)>=2:D[q[0]]=q[1].strip()
FIX={'offshore':'오프쇼어','etablisseurs':'에타블리쇠르','remaster01':'리마스터01','huggie':'허기','spinel':'스피넬','inital':'이니셜','initial':'이니셜','eclipse':'이클립스','spread':'스프레드','hamsa':'함사','rutilated':'루틸','mellerio':'멜레리오','zero1':'제로원','evina':'에비나','petro':'페트로','19twenty':'19트웬티','torino21':'토리노21','underd0g':'언더독','spinels':'스피넬','jumper':'스웨터','jumpers':'스웨터','notebook':'노트','eel':'장어','what':'왓','not':'낫','w':'W','i':'I','pcs':'피스','placed':'플레이스드','semelle':'솔','gomme':'고무','handbag':'핸드백','crossbody':'크로스바디','cross body':'크로스바디','cross-body':'크로스바디','man':'맨','ct':'캐럿','cts':'캐럿','vs':'VS','t-shirt':'티셔츠','v-neck':'브이넥','t-bar':'티바','a-line':'A라인','crew-neck':'크루넥','round-neck':'라운드넥','cat-eye':'캣아이','d-frame':'D프레임','high-top':'하이탑','low-top':'로우탑','slip-on':'슬립온','lace-up':'레이스업','lace-ups':'레이스업 슈즈','zip-up':'집업','ear-cuff':'이어 커프','pull-on':'풀온','x-ray':'엑스레이','ma-1':'MA-1','pour':'푸르','feat':'@with','w/':'@with','x':'x','×':'x','cm':'cm','mm':'mm','ml':'ml','re-edition':'리에디션','bi-stretch':'바이 스트레치','ready-to-wear':'레디 투 웨어','eau de parfum':'오 드 퍼퓸','eau de toilette':'오 드 투알레트','eau de cologne':'오 드 코롱','extrait de parfum':'엑스트레 드 퍼퓸','sterling silver':'스털링 실버','mother of pearl':'마더 오브 펄','mother-of-pearl':'마더 오브 펄','pop over':'팝오버','over the knee':'오버니','bow tie':'보 타이','two tone':'투톤','set of 2':'2개 세트','set of two':'2개 세트','set of 4':'4개 세트','set of 6':'6개 세트','set of 3':'3개 세트','make up':'메이크업','high neck':'하이넥','roll neck':'롤넥','mock neck':'모크넥','turtle neck':'터틀넥','crew neck':'크루넥','v neck':'브이넥','t shirt':'티셔츠','t shirts':'티셔츠','on chain':'온 체인','le labo':'르 라보'}
BRK={}
import glob as _g
for f in _g.glob('.work/oy/meta*.txt'):
    for l in open(f):
        q=l.rstrip('\n').split('|')
        if len(q)==7 and len(q[1])>=4 and q[1].lower() not in FIX and q[1].lower() not in('mother','theory','rag & bone','frame','vince','joseph','tory','coach','eres','bode','khaite','nomos','apparis','the row','reed','zeus','dodo','asprey'):BRK[q[1].lower()]=q[2]
FIX.update({k:v for k,v in BRK.items() if ' ' in k or '-' in k});FIX.update({k:v for k,v in BRK.items() if k not in D and ' ' not in k})
FIX.update({'cuir de chèvre':'고트스킨','cuir de veau':'카프스킨','cuir de vachette':'카프스킨','cuir d’agneau':'램스킨',"cuir d'agneau":'램스킨','porte-cartes':'카드 홀더','porte cartes':'카드 홀더','porte-monnaie':'동전 지갑','porte monnaie':'동전 지갑','porte-clés':'키링','porte clés':'키링','eau de cologne':'오 드 코롱'});FIX.update({'full zip':'풀 집업','full-zip':'풀 집업','half zip':'하프 집업','half-zip':'하프 집업','quarter zip':'쿼터 집업','quarter-zip':'쿼터 집업','zip up':'집업','zip-up':'집업','zip':'지퍼','kid leather':'키드 레더'});FIX.update({'leather cord':'레더 코드','silk cord':'실크 코드','cord necklace':'코드 네크리스','cord bracelet':'코드 브레이슬릿','maglia':'니트','lana':'울','panna':'크림','sale':'-','donna’s':'-'});FIX.update({'women':'-','woman':'-','men':'-','man':'-','donna':'-','uomo':'-','femme':'-','homme':'-','unisex':'-','outlet':'-'})
for _l in open('.work/oy/dic.txt'):
    if '=' in _l:
        _a,_b=_l.rstrip('\n').split('=',1);FIX[_a.lower()]=_b
PH=sorted([k for k in FIX if ' ' in k or '-' in k or '/' in k],key=len,reverse=True);PR=re.compile(r"(?i)(?<![A-Za-zÀ-ÿ])("+'|'.join(re.escape(k)+('s?' if k[-1].isalpha() and k!='t shirts' else '') for k in PH)+r")(?![A-Za-zÀ-ÿ])")
TK=re.compile(r"[A-Za-z]*\d+[A-Za-z][\w./-]*|[A-Za-z]+\d+[\w./-]*|[A-Za-zÀ-ÿœŒ]+(?:['’][A-Za-zÀ-ÿ]+)?|\d+(?:[.,/]\d+)*(?:mm|cm|ml|K|k|ct)?|[가-힣]+(?:[가-힣\d ]*[가-힣])?|[^\w\s]")
FRN=set('veste robe jupe pantalon chemise manteau pull sac bague collier bracelet boucles abito giacca borsa gonna camicia cappotto cintura anello collana orecchini escarpins bottes bottines sandales mocassins derby derbies ceinture écharpe foulard chapeau casquette chaussures portefeuille porte trousse cabas pochette blouson gilet cardigan hoodie top débardeur short jean sweat polo parka doudoune'.split())
FRB={'apc','jm-weston','schiaparelli','jean-paul-gaultier','mellerio','moynat','lemaire','patou','charvet'}
FRW=re.compile(r"(?i)(?<![a-z])(en|à|de|des|du|avec|aux?|et|le|la|les)(?![a-z])|[éèêàç]")
TYPE={ # sub: (what already names the kind, what to add)
 'sunglasses':('선글라스','선글라스'),'glasses':('안경|글라스|옵티컬','안경'),'ring':('링|반지','링'),'band':('링|밴드|반지','링'),'engagement':('링|반지|솔리테어','링'),'signet':('링|반지|시그닛','시그닛 링'),'necklace':('네크리스|목걸이|펜던트|초커|체인|로켓','네크리스'),'longneck':('네크리스|목걸이|소투아르|라리아트','롱 네크리스'),'earring':('이어링|귀걸이|이어','이어링'),'stud':('스터드|이어링|귀걸이','스터드 이어링'),'hoop':('후프|이어링|허기|이어|귀걸이|크레올','후프 이어링'),'bracelet':('브레이슬릿|팔찌|앵클릿|체인','브레이슬릿'),'bangle':('뱅글|커프|브레이슬릿|팔찌','뱅글'),'tennis':('테니스|브레이슬릿|네크리스|리비에르','테니스 브레이슬릿'),'charm':('참|펜던트','참'),'brooch':('브로치|핀','브로치'),'pearl':('진주|펄','펄 주얼리'),
 'otherwatch':('.','워치'),'dress':('.','워치'),'perfume':('.',''),'niche':('.',''),'candle':('캔들|향초','캔들'),'homescent':('디퓨저|스프레이|인센스|포푸리|향','룸 프래그런스'),'skincare':('.',''),
 'wallet':('월릿|지갑|퍼스|홀더|케이스|컨티넨탈|파우치','월릿'),'cardholder':('카드|홀더|지갑|월릿|케이스','카드 홀더'),'keyring':('키|참|홀더','키링'),'belt':('벨트|버클','벨트'),'scarf':('스카프|까레|카레|스톨|숄|풀라드|방도|스퀘어','스카프'),'muffler':('머플러|스카프|스톨|숄|랩|판초|스누드','머플러'),'twilly':('트윌리|반다나|방도|스카프|네커치프|스퀘어','스카프'),'cap':('캡|햇|모자','캡'),'hat':('햇|모자|페도라|바이저|베레','햇'),'beanie':('비니|햇|모자|베레|발라클라바','비니'),'gloves':('장갑|글러브|미튼','장갑'),'socks':('삭스|양말|타이츠|스타킹','삭스'),'tie':('타이|크라바트','타이'),'cuff':('커프|바|스터드|클립','커프링크스'),'pouch':('파우치|케이스|백|트루스|클러치|포셰트','파우치'),
 'loafer':('로퍼|모카신|슬리퍼','로퍼'),'sneakers':('스니커즈|트레이너|하이탑|로우탑|러너','스니커즈'),'runner':('러너|스니커즈|트레이너|러닝','스니커즈'),'boots':('부츠','부츠'),'ankle':('부츠|부티|첼시|처커','앵클 부츠'),'otk':('부츠|퀴사르드','오버니 부츠'),'western':('부츠|웨스턴','웨스턴 부츠'),'combat':('부츠','부츠'),'rainboots':('부츠','부츠'),'sandals':('샌들|슬라이드|뮬|통','샌들'),'slide':('슬라이드|슬리퍼|플립플롭|샌들|뮬','슬라이드'),'pumps':('펌프|스틸레토|데콜테|힐|슬링백','펌프스'),'mule':('뮬|슬라이드|클로그|샌들','뮬'),'flats':('발레|플랫|슬리퍼|펌프','발레 플랫'),'slingback':('슬링백|펌프','슬링백'),'wedge':('웨지|플랫폼|펌프|샌들|뮬','웨지'),'derby':('더비|옥스퍼드|옥스포드|브로그|레이스업|리슐리외|슈즈','더비 슈즈'),'monk':('몽크','몽크 스트랩'),'driving':('드라이|모카신|로퍼','드라이빙 슈즈'),'boat':('보트|데크','보트 슈즈'),'espadrille':('에스파드리유','에스파드리유'),'clog':('클로그|사보|뮬','클로그'),'maryjane':('메리|메리제인|발레','메리제인'),
 'tee':('티셔츠|티|탑|셔츠','티셔츠'),'shirt':('셔츠|슈미즈|블라우스|탑|오버셔츠','셔츠'),'blouse':('블라우스|탑|셔츠','블라우스'),'pants':('팬츠|트라우저|바지|치노|레깅스|퀼로트|진|슬랙스|쇼츠','팬츠'),'denim':('진|데님|팬츠','진'),'shorts':('쇼츠|버뮤다|쇼트|트렁크','쇼츠'),'skirt':('스커트|킬트|치마','스커트'),'onepiece':('드레스|원피스|가운|튜닉','드레스'),'knitdress':('드레스|원피스','니트 드레스'),'gown':('가운|드레스','가운'),'knit':('스웨터|니트|풀오버|점퍼|크루넥|저지|탑|브이넥|카디건|폴로|베스트','스웨터'),'cardigan':('카디건','카디건'),'turtleneck':('넥','터틀넥'),'polo':('폴로','폴로 셔츠'),'hoodie':('후디|후드|집업|스웨트','후디'),'sweat':('스웨트|맨투맨|크루넥|후디','스웨트셔츠'),'top':('탑|톱|뷔스티에|캐미|캐미솔|코르셋|튜닉|탱크|홀터|브라|바디|티셔츠','탑'),'coat':('코트|케이반|카반|오버코트|피코트','코트'),'trench':('트렌치','트렌치코트'),'blazer':('재킷|블레이저|코트|베스트','재킷'),'tweed':('재킷|블레이저','트위드 재킷'),'leatherjk':('재킷|블루종|블레이저|봄버|코트|셔츠','레더 재킷'),'blouson':('블루종|봄버|재킷|바시티','블루종'),'denimjk':('재킷|블루종|셔츠|코트','데님 재킷'),'overshirt':('셔츠|재킷|셔킷','오버셔츠'),'down':('다운|패딩|푸퍼|재킷|코트|베스트|파카|퀼팅|두둔','다운 재킷'),'parka':('파카|윈드브레이커|아노락|재킷|레인코트|코트|매킨토시','파카'),'shearling':('시어링|퍼|무통','시어링 재킷'),'vest':('베스트|질레|조끼|웨이스트코트','베스트'),'cape':('케이프|판초','케이프'),'suit':('수트|턱시도','수트'),'track':('트랙|조거|스웨트|조깅|팬츠','트랙 팬츠'),'leatherpt':('팬츠|레깅스|쇼츠','레더 팬츠'),'jumpsuit':('점프수트|플레이수트|오버올|캣수트|콤비네이션','점프수트'),'swim':('스윔|수영|비키니|보드쇼츠|트렁크|원피스|마이요','스윔웨어'),'lounge':('파자마|브라|브리프|복서|로브|바디수트|언더|라운지|가운|슬립|팬티|란제리|탑|팬츠|셔츠','라운지웨어'),'ski':('스키','스키 웨어'),
 'tophandle':('백|토트|월릿','백'),'tote':('백|토트|쇼퍼|카바','토트백'),'shoulder':('백','백'),'crossbody':('백|크로스바디|메신저','크로스바디백'),'mini':('백|파우치','백'),'bucket':('백|버킷','버킷백'),'hobo':('호보|백','호보백'),'clutch':('클러치|백|포셰트|파우치','클러치'),'evening':('백|클러치|미노디에르|이브닝','이브닝 백'),'backpack':('백팩|배낭|럭색','백팩'),'beltbag':('벨트백|벨트 백|힙|범백|백','벨트백'),'briefcase':('브리프|서류|포트폴리오|백|케이스','브리프케이스'),'duffle':('더플|위켄드|홀드올|백|키폴','더플백'),'travel':('캐리어|트렁크|러기지|케이스|캐빈|체크인|수트케이스|트롤리','캐리어'),'messenger':('메신저|백','메신저백'),'basket':('바스켓|백|토트','바스켓백'),'baguette':('바게트|백','백'),'chain':('백','체인백'),'camera':('카메라|백','카메라백'),'saddle':('새들|백','새들백'),'woc':('체인|백','월릿 온 체인'),
 'teaware':('컵|티|커피|머그|팟|포트|크리머|슈가|소서|잔','티웨어'),'glassware':('글라스|텀블러|플루트|디캔터|카라프|고블렛|잔|하이볼|쿠프|피처|저그','글라스'),'tableware':('플레이트|볼|접시|디시|냅킨|매트|코스터|저그|피처|홀더|소서|보울|서빙|솔트|버킷|박스|플래터|클로스|바스켓','테이블웨어'),'cutlery':('나이프|포크|스푼|커트러리|서버|플랫웨어|젓가락|레이들','커트러리'),'vase':('베이스|화병|조각|스컬프처|피겨린|오너먼트|페이퍼웨이트|볼|오브제|스태추','오브제'),'tray':('트레이|애시트레이|재떨이|디시','트레이'),'cushion':('쿠션|필로|러그|베개|카펫','쿠션'),'blanket':('블랭킷|스로|담요','블랭킷'),'bedding':('타월|로브|시트|듀베|매트|침구|리넨|배스','타월'),'lighting':('램프|샹들리에|스콘스|랜턴|라이트|조명','램프'),'furniture':('체어|의자|소파|테이블|스툴|벤치|데스크|선반|캐비닛|오토만|풋레스트|박스|캐치올|트레이','가구'),'game':('게임|체스|백개먼|카드|포커|도미노|다이스|퍼즐|마작|루도','게임'),'book':('북|책|오프너|프레임|홀더|돋보기|마크|엔드','데스크 소품'),'kids':('베이비|키즈|래틀|테디','베이비 선물'),
 'writing':('펜|볼펜|만년필|연필|롤러볼|펜슬','펜'),'agenda':('노트|다이어리|아젠다|저널|플래너|북|패드','노트'),'umbrella':('우산|엄브렐라|파라솔','우산'),'lighter':('라이터|시가|커터|재떨이|애시트레이','라이터'),'hair':('헤어|헤드밴드|바레트|스크런치|클립|클로|밴드','헤어 액세서리'),'tech':('케이스|폰|에어팟|홀더|슬리브|랩톱|태블릿|아이패드|커버','케이스'),'travelacc':('패스포트|여권|택|케이스|롤|박스|마스크|파우치|커버|워시백|와인더','여행 소품'),'pet':('펫|도그|독|캣|칼라|리드|하네스','펫 용품')}
def word(w):
    l=w.lower().replace('’',"'")
    if l in FIX:return FIX[l]
    if re.fullmatch(r'[\d.,/]+(mm|cm|ml|k|kt|ct|g|oz)?',l):return l.replace('kt','K').replace('k','K').replace('ct','캐럿')
    if re.search(r'\d',l):return w
    if l in D:return D[l]
    n=''.join(c for c in unicodedata.normalize('NFKD',l) if not unicodedata.combining(c))
    if n in D:return D[n]
    if "'" in l:
        a,b=l.split("'",1)
        if a in('l','d','s') and b in D:return D[b]
        if a in D:return D[a]
    if l.endswith('s') and l[:-1] in D:return D[l[:-1]]
    return None
MISS=collections.Counter()
def tr(t,brand='',s='',keepcase=False):
    if brand=='andersson-bell':t=re.sub(r'(?i)\s*\b[a-z]{3,5}\d{3,}\w{0,2}\s*(\(.*?\))?\s*$','',t)
    t=re.sub(r"(?i)\b(wo)?m[ae]n['’]?s\b|\bunisexe?\b|\bfor (her|him|women|men)\b|\bladies\b",' ',t);t=re.sub(r'[®™©“”"„«»]',' ',t);t=re.sub(r'\s*[|:–—]\s*',' ',t);t=re.sub(r'\((.*?)\)',r' \1 ',t);t=re.sub(r'(?<=[a-z])-(?=[A-Z])|(?<=\w) - (?=\w)|_',' ',t)
    fr=(brand in FRB or bool(re.search(r"[éèêç]| en | à | avec | et ",t.lower()))) and bool(FRW.search(t))
    up=sum(c.isupper() for c in t)>.7*max(1,sum(c.isalpha() for c in t)) and len(re.findall('[A-Za-z]{2,}',t))>=1 and len(t)>4
    t=re.sub(r'\b(?=\w*\d)(?=\w*[A-Z])[A-Z0-9]{9,}\b',' ',t)
    out=[];pos=0;parts=[]
    for m in PR.finditer(t):
        parts.append((0,t[pos:m.start()]));k=m[1].lower();k=k if k in FIX else k.rstrip('s');parts.append((1,FIX.get(k,FIX.get(k+'s',k))));pos=m.end()
    parts.append((0,t[pos:]))
    for f,x in parts:
        if f:out.append(x);continue
        for w in TK.findall(x):
            if re.fullmatch('[가-힣][가-힣\d ]*',w):out.append(w);continue
            if re.fullmatch(r"[^\w\s]",w):
                if w in'&+':out.append('@and')
                elif w=='/':out.append('/')
                continue
            k=word(w)
            if k is None and up and re.fullmatch(r'[A-Z]{3,}',w):MISS[w]+=1;k='';out.append(w);continue
            if k is None:
                if re.fullmatch(r'[A-Z]{1,4}|[A-Z]*\d\w*',w):k=w
                else:MISS[w]+=1;k=w
            if k!='-':out.append(k)
    return out,fr
def order(ws,fr):
    seg=[('h',[])]
    for w in ws:
        if w in('@in','@with'):seg.append((w,[]))
        else:seg[-1][1].append('&' if w=='@and' else w)
    seg=[(k,re.sub(r'^(& ?|/ ?)+|( ?&| ?/)+$','',' '.join(v)).strip()) for k,v in seg]
    seg=[x for x in seg if x[1]] or seg
    h=seg[0][1]
    if fr:
        q=h.split()
        TN=('재킷','드레스','스커트','팬츠','셔츠','코트','스웨터','백','링','네크리스','브레이슬릿','이어링','펌프스','부츠','샌들','로퍼','벨트','스카프','햇','캡','월릿','파우치','블루종','베스트','카디건','후디','탑','쇼츠','진','티셔츠','폴로','파카','뷔스티에','블라우스','점프수트','블레이저','스웨트셔츠','로브','스니커즈','더비','가운','튜닉','풀오버','스윔수트')
        if len(q)>1 and q[0] in TN:h=' '.join(q[1:]+q[:1])
    ins=[v for k,v in seg[1:] if k=='@in'];wi=[v for k,v in seg[1:] if k=='@with']
    return h,ins,wi
def tidy(x):
    x=x.replace('플래티늄','플래티넘')
    x=re.sub(r'\s+',' ',x).strip(' &/-,.');q=[]
    for w in x.split():
        if not q or q[-1]!=w or w=='&':q.append(w)
    return ' '.join(q)
def name(t,brand,s,ko=''):
    if ko and re.search('[가-힣]',ko):
        k=re.sub(r'\([^)]*[A-Za-z]{3}[^)]*\)',' ',ko) if brand=='louis-vuitton' else ko;k=re.sub(r'\.\s+[가-힣].*$','',k);k=re.sub(r'[®™©“”"„«»‭‬]','',k);k=re.sub(r'\s*[|]\s*.*$','',k)
        k=re.sub(r"[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'’&.-]*",lambda m:m[0] if re.fullmatch(r'[A-Z]{1,3}|[A-Z]&[A-Z]|x',m[0]) else m[0].upper() if m[0].lower() in('ff','gg','lv','bb','pm','mm','gm','ck','ysl') else ' '.join(w.replace('@and','&').replace('@with','').replace('@in','') if w!='-' else '' for w in tr(m[0])[0]),k)
        k=tidy(k)
    else:
        ws,fr=tr(t,brand,s);h,ins,wi=order(ws,fr);k=tidy(' '.join(wi+ins+[h]))
        if len(k)>44 and wi:k=tidy(' '.join(ins+[h]))
        if len(k)>44 and len(ins)>1:k=tidy(' '.join(ins[:1]+[h]))
    ty=TYPE.get(s)
    if brand=='louis-vuitton':k=tidy(re.sub(r'\s(파인 주얼리|목걸이 & 펜던트|키 홀더 & 백 ?참|스포츠 & 게임|아트 오브 다이닝)$','',k))
    if ty and ty[1] and not re.search(ty[0],k.replace(' ','')) and not re.search(ty[0],k):k=k+' '+ty[1]
    return k[:60].strip()
if __name__=='__main__':
    A=json.load(open('.work/all2.json'));random.seed(int(sys.argv[1]) if len(sys.argv)>1 else 1)
    for e in A:e['k']=name(e['t'],e['b'],e['s'],e['ko'])
    print(len(D),'missing',sum(MISS.values()),len(MISS),MISS.most_common(40))
    for e in random.sample(A,int(sys.argv[2]) if len(sys.argv)>2 else 90):print(e['b'],'|',(e['ko'] or e['t'])[:70],'|',e['s'],'=>',e['k'])
