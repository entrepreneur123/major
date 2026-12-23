# saved official pages (.work/raw2.json) -> facts-only candidates in the shape of keep.json (.work/keep3.json)
import json,re,sys,collections,html,warnings;warnings.filterwarnings('ignore');sys.path.insert(0,'.work')
from urllib.parse import unquote,urlparse
import mk;from mk import *
from cls import sub,subk,CAT,C as SUBS,KC
from listp import listprice
import importlib.util
src=open('.work/pick2.py').read().split("for b,L in B.items():")[0].replace("C=json.load(open('.work/cand1.json'))","C=[]");exec(src)
R=json.load(open('.work/raw2.json'))
KO=lambda s:bool(re.search('[가-힣]',s or ''))
NOT=re.compile(r'(?i)(special-project|miumiu-club|pradasphere|/world|church-?s-world|dealers|retailers|landing|/house/|breguet-house|campaign|/news|novelt|savoir|/page/|magnificent|bape-collab|/special/|kids|/키즈|유아|아동|girls|boys|baby|enfant|junior|teen|packaging|파우치 시계 및 스트랩|strap-|/straps?/|스트랩$|bracelet-ant|rubber$|gift-?card|gift-?set|reader|tapa|diary-insert|refill|리필|pin-?badge|service|sale-first|only-watch|unique-piece|only watch|past-collections)')
FIBK=[('버진 ?울','버진 울','wool'),('메리노 ?울|메리노','메리노 울','wool'),('캐시미어','캐시미어','cashmere'),('알파카','알파카','alpaca'),('모헤어','모헤어','alpaca'),('낙타털|카멜 ?헤어','카멜 헤어','wool'),('울|양모','울','wool'),('코튼|면','코튼','cotton'),('실크|견','실크','silk'),('리넨|린넨|아마|마','리넨','cotton'),('비스코스|레이온','비스코스',None),('리오셀|텐셀','리오셀',None),('폴리에스테르|폴리에스터','폴리에스터',None),('폴리아미드|폴리아마이드|나일론','폴리아미드','nylon'),('엘라스탄|엘라스테인|스판덱스|폴리우레탄','엘라스탄',None),('아크릴','아크릴',None),('큐프로|쿠프로|큐프라','쿠프로',None),('트리아세테이트','트리아세테이트',None),('아세테이트','아세테이트',None),('모달','모달',None),('램스킨|양가죽','램스킨','lambskin'),('카프스킨|카프 ?레더|송아지 ?가죽|소가죽','카프스킨','calf'),('고트스킨|염소 ?가죽','고트스킨','leather'),('스웨이드','스웨이드','suede'),('레더|가죽','가죽','leather')]
FK=[(re.compile('^\s*('+p+')'),k,m) for p,k,m in FIBK]
ids={m for _,_,m in MW}
MWK=[(re.compile(p),k,m) for p,k,m in [('(?:인조|비건|페이크|에코|합성) ?(?:레더|가죽|나파)','인조 가죽','synthetic'),('(?:인조|비건|페이크|에코) ?스웨이드','인조 스웨이드','synthetic'),('(?:인조|페이크|에코) ?(?:퍼|모피|시어링)','페이크 퍼','synthetic'),('18K 로즈 ?골드|18캐럿 (?:핑크|로즈) ?골드|로즈 ?골드|핑크 ?골드','18K 로즈 골드','rg'),('18K 화이트 ?골드|화이트 ?골드','18K 화이트 골드','wg'),('18K 옐로우? ?골드|옐로우? ?골드','18K 옐로 골드','yg'),('플래티[늄넘]','플래티넘','platinum'),('스털링 ?실버|925 ?실버','스털링 실버','silver'),('스테인리스 ?스틸|스틸','스테인리스 스틸','steel'),('티타늄','티타늄','titanium'),('세라믹','세라믹','ceramic'),('브론즈','브론즈','bronze'),('다이아몬드','다이아몬드','diamond'),('마더 ?오브 ?펄|자개','자개','mop'),('진주|펄(?=[ ,])','진주','pearl'),
 ('카프스킨|카프 ?레더|송아지 ?가죽|소가죽','카프스킨','calf'),('램스킨|양가죽','램스킨','lambskin'),('나파','나파 가죽','leather'),('스웨이드|누벅','스웨이드','suede'),('페이턴트','페이턴트 가죽','patent'),('크로커다일|앨리게이터|파이톤|타조|엘라페','이그조틱 가죽','exotic'),('시어링','시어링','shearlingm'),('그레인 ?레더|그레인 ?카프|그레인드','그레인드 가죽','grained'),('레더|가죽','가죽','leather'),
 ('캐시미어','캐시미어','cashmere'),('버진 ?울|메리노|(?<![가-힣])울(?![가-힣])|양모','울','wool'),('알파카','알파카','alpaca'),('실크|새틴 실크','실크','silk'),('데님','데님','denimm'),('트위드','트위드','tweedm'),('벨벳','벨벳','velvet'),('캔버스','캔버스','jacquard'),('자카드','자카드','jacquard'),('나일론|리나일론','나일론','nylon'),('리넨|린넨','리넨','cotton'),('코튼|(?<![가-힣])면(?![가-힣])|포플린|저지','코튼','cotton'),('라피아','라피아','raffia'),('레이스','레이스','lace'),('새틴','새틴','silk'),('고무|러버','고무','rubber'),('아세테이트','아세테이트','resin')]]
TAXM=set(json.loads(subprocess.check_output(['node','-e',"import('./web/js/tax.js').then(t=>process.stdout.write(JSON.stringify(t.TAX.material.map(x=>x.id))))"])))
MWK=[x for x in MWK if x[2] in TAXM or print('no id',x[2])]
def compk(t):
    o=[];last=0
    for m in re.finditer(r'(\d{1,3}(?:[.,]\d)?)\s?%\s*(?:재활용\s*)?([가-힣][가-힣 ]{0,14})|([가-힣][가-힣 ]{0,12}?)\s*[:(]?\s*(\d{1,3})\s?%',t):
        pc,w=(m[1],m[2]) if m[1] else (m[4],m[3])
        if o and m.start()-last>26:break
        ws=[w]+w.split()[-2:] if not m[1] else [w]
        for q in ws:
            hit=next(((k,i) for r,k,i in FK if r.match(q)),None)
            if hit:break
        if hit:o.append((float(pc.replace(',','.')),*hit));last=m.end()
        elif o:break
        if sum(x[0] for x in o)>=99.5:break
    s=sum(x[0] for x in o);return o if o and 97<=s<=101 else []
MADEK=[(w,w if w!='이태리' else '이탈리아') for w in('이탈리아','이태리','프랑스','일본','스페인','포르투갈','영국','스위스','독일','루마니아','헝가리','튀르키예','베트남','인도','중국','한국','대한민국','스코틀랜드','조지아','불가리아','튀니지','모로코')]
COLK=[('multi','멀티'),('rosegold','로즈 ?골드|핑크 ?골드'),('gold','골드|옐로 ?골드'),('silver','실버|화이트 ?골드|스틸|팔라듐'),('navy','네이비|잉크|미드나잇'),('black','블랙|검정|누아르'),('white','화이트|아이보리|크림|에크루|오프 ?화이트|밀크|초크'),('beige','베이지|카멜|샌드|탄(?![가-힣])|스톤|누드|오트밀|버터'),('brown','브라운|초콜릿|코냑|토프|카페|밤색|담배|에스프레소|모카'),('grey','그레이|차콜|회색|그라파이트|앤트러사이트'),('burgundy','버건디|와인|보르도'),('red','레드|체리|스칼렛'),('pink','핑크|로즈|푸시아|블러쉬'),('orange','오렌지|탠저린|테라코타'),('yellow','옐로우?|머스터드|레몬'),('green','그린|카키|올리브|세이지|민트|모스|에메랄드'),('blue','블루|스카이|데님|터콰이즈|청록'),('purple','퍼플|라일락|라벤더|바이올렛')]
TC=set(json.loads(subprocess.check_output(['node','-e',"import('./web/js/tax.js').then(t=>process.stdout.write(JSON.stringify(t.TAX.color.map(x=>x.id))))"])))
COLK=[(c,re.compile(p)) for c,p in COLK if c in TC or print('no colour',c)]
def colk(s):
    o=[]
    for c,r in COLK:
        if r.search(s):o.append(c);s=r.sub(' ',s)
    return o[:4]
def koSpec(x,c,s,T):
    sp={};mt=[];D=' . '.join(q for q in(x['desc'],x.get('ldd',''),x['txt']) if q)
    first=re.split(r'안감|라이닝|밑창|아웃솔',D)[0] if c in('clothing','bag') else D
    cp=compk(first) or compk(D)
    if cp and c in('clothing','acc','home'):
        sp['소재']=', '.join(f'{k} {num(str(p))}%' for p,k,i in cp[:4]);mt=[i for p,k,i in cp if i and p>=10]
    else:
        ok={'jewelry':'yg wg rg platinum silver titanium steel ceramic diamond mop pearl bronze'.split(),'watch':'yg wg rg platinum titanium steel ceramic bronze diamond'.split(),'beauty':[]}.get(c)
        def find(t):
            g=[];t=LOOK.sub(' ',t);t=re.sub(r'(레더|가죽|실크|코튼|메탈|스틸|골드|실버|고무|러버)\s?(안감|트리밍|솔|라이닝|스트랩|디테일|파이핑|톤|컬러|하드웨어|버클|버튼|장식|인레이|플라크|스타|패치|로고|밑창|체인|탭|피니시|핸들|프린트)',' ',t)
            for r,k,i in MWK:
                m=r.search(t)
                if m and (ok is None or i in ok) and not (ok is None and i in('yg','wg','rg','diamond','platinum','bronze')):g.append((m.start(),k,i));t=t[:m.start()]+' '*(m.end()-m.start())+t[m.end():]
            g.sort();sk={'calf','lambskin','grained','suede','patent','exotic','shearlingm'}
            return [(k,i) for _,k,i in g if not(i=='leather' and any(y[2] in sk for y in g))]
        got=find(T) or find(' '.join(re.split(r'(?<=[.!])\s',D)[:2])[:240]) if c!='beauty' else []
        if c in('jewelry','watch'):
            me=[q for q in got if q[1] in('yg','wg','rg','platinum','silver','titanium','steel','ceramic','bronze')]
            if len(me)>2 or (len(me)>1 and not find(T)):got=[q for q in got if q not in me]
        if s in('sunglasses','glasses'):got=[q for q in got if q[1] in('resin','titanium','steel')]
        if got:sp['소재']=', '.join(dict.fromkeys(k for k,i in got[:3]));mt=[i for k,i in got[:3]]
    if c in('bag','acc','home'):
        m=re.search(r'(\d{1,3}(?:[.,]\d)?)\s?(?:cm)?\s?\(?(?:L|W|가로|너비)[^\d]{0,24}(\d{1,3}(?:[.,]\d)?)\s?(?:cm)?\s?\(?(?:H|높이|세로)[^\d]{0,14}(\d{1,3}(?:[.,]\d)?)\s?(?:cm)?\s?\(?(?:W|D|폭|깊이)',D)
        m2=re.search(r'(?:가로|너비|폭)\s*:?\s*(\d{1,3}(?:[.,]\d)?)\s?cm[^\d]{0,12}(?:세로|높이)\s*:?\s*(\d{1,3}(?:[.,]\d)?)\s?cm[^\d]{0,12}(?:폭|깊이|옆면|너비)\s*:?\s*(\d{1,3}(?:[.,]\d)?)\s?cm',D)
        q=m or m2
        if q and all(1<=float(v.replace(',','.'))<=200 for v in q.groups()):sp['크기']='가로 %s x 높이 %s x 폭 %scm'%tuple(num(v) for v in q.groups())
        else:
            d=dims(D)
            if d:sp['크기']=d
    if c=='shoes':
        m=re.search(r'(?:힐|굽|플랫폼)[^\d.;]{0,14}(\d{1,3}(?:[.,]\d)?)\s?(mm|cm)|(\d{1,3}(?:[.,]\d)?)\s?(mm|cm)\s?(?:높이의 )?(?:힐|굽|스틸레토)',D+' '+T)
        if m:
            v=float((m[1] or m[3]).replace(',','.'))/(10 if (m[2] or m[4])=='mm' else 1)
            if .5<=v<=17:sp['굽']=num(str(v))+'cm'
    if c=='watch':
        m=re.search(r'(?:지름|직경|케이스|사이즈)[^\d]{0,30}(\d\d(?:[.,]\d)?)\s?(?:mm|밀리)',D) or re.search(r'(\d\d(?:[.,]\d)?)\s?(?:mm|밀리미터)',T+' '+D)
        if m and 18<=float(m[1].replace(',','.'))<=52:sp['케이스']=num(m[1])+'mm'
        m=re.search(r'오토매틱|셀프와인딩|자동|쿼츠|수동|핸드 ?와인|매뉴얼 와인딩',T+' '+D)
        if m:sp['무브먼트']={'오':'자동','셀':'자동','자':'자동','쿼':'쿼츠','수':'수동','핸':'수동','매':'수동'}[m[0][0]]
        m=re.search(r'방수[^\d]{0,24}(\d{2,4})\s?(?:m\b|미터)|(\d{2,4})\s?(?:m|미터)\s?방수',D)
        if m:sp['방수']=(m[1] or m[2])+'m'
    if c=='beauty':
        m=re.search(r'(?i)\b(\d{1,3})\s?(ml|g)\b',T+' '+x['u'].split('/')[-1]+' '+x['desc'])
        if m:sp['용량']=m[1]+m[2].lower()
    for key,l in [('핏',[('오버 ?사이즈|오버핏|루즈 ?핏','오버핏'),('릴랙스드? ?핏|릴렉스','릴랙스 핏'),('슬림 ?핏','슬림 핏'),('레귤러 ?핏|클래식 ?핏','레귤러 핏'),('박시','박시 핏')]),('여밈',[('더블 ?브레스티드','더블 브레스티드'),('싱글 ?브레스티드','싱글 브레스티드'),('지퍼 (여밈|클로저|잠금)|집업','지퍼'),('마그네틱|자석','자석'),('단추 여밈|버튼 (여밈|클로저)','단추')]),('넥라인',[('크루 ?넥|라운드 ?넥','크루넥'),('브이 ?넥|V ?넥','브이넥'),('터틀 ?넥','터틀넥'),('하이 ?넥|모크 ?넥','하이넥')]),('앞코',[('포인티드|뾰족한 (앞코|토)','포인티드'),('스퀘어 ?토','스퀘어'),('라운드 ?토|둥근 (앞코|토)','라운드'),('아몬드 ?토','아몬드')])]:
        if key in('핏','넥라인') and c!='clothing' or key=='앞코' and c!='shoes' or key=='여밈' and c not in('clothing','bag') or len(sp)>=5:continue
        if key=='넥라인' and s in('pants','denim','skirt','shorts','leatherpt','track','swim','lounge'):continue
        for r,ko in l:
            if key=='여밈' and (c=='clothing' and ko=='자석' or c=='bag' and ko.endswith('브레스티드')):continue
            if re.search(r,T+' . '+D[:900]):sp[key]=ko;break
    m=re.search(r'(?:제조국|원산지|Made in)\s*:?\s*([가-힣A-Za-z]+)',D)
    if m and len(sp)<5:
        q=next((k for w,k in MADEK if m[1].startswith(w)),'') or MADE.get(m[1].lower(),'')
        if q:sp['제조']=q
    return sp,list(dict.fromkeys(mt))[:5]
def slugname(u):
    p=unquote(urlparse(u).path).rstrip('/').split('/');p=[re.sub(r'\.html?$','',q) for q in p]
    c=[q for q in p if len(re.findall('[A-Za-z]{3,}',q))>=1 and not KO(q)]
    if not c:return ''
    q=max(c[-3:],key=lambda q:len(re.findall(r'[A-Za-z]{2,}',q))+ (0.5 if q==c[-1] else 0))
    q=re.sub(r'(?i)^(product|watch|p|pr)[-_.]','',q);q=re.sub(r'(?i)[-_]{1,3}(cod-)?[A-Z]*\d[\w.]*$','',q);q=re.sub(r'(?i)(-+|_)(?=[A-Z0-9]*\d{3})[A-Z0-9._]+$','',q);q=re.sub(r'(?i)-cod$|-p$|-(womens?|mens?|ladies)$','',q)
    return re.sub(r'\s+',' ',re.sub(r'[-_+]+',' ',q)).strip()
SMALLW={'in','and','with','of','de','la','le','the','for','du','des','et','a','to','on'}
def title(s):return ' '.join(w if (w.lower() in SMALLW and i) else (w[:1].upper()+w[1:] if w.islower() or w.isupper() and len(w)>4 and not re.search(r'\d',w) and not w[1:].islower() and s.isupper() else w) for i,w in enumerate(s.split()))
if __name__=='__main__':
    have_src={p['src'].split('?')[0].rstrip('/') for p in EX if p.get('src')};B=collections.defaultdict(list);why=collections.Counter();exs={}
    for x in R:
        b=x['b'];u=unquote(x['u'])
        if NOT.search(u):why['not']+=1;continue
        nm=x.get('name') or x['h1'] or x['og'] or x['title'];nm=re.split(r'\s[|–]\s|\s-\s(?=여성|남성|공식)',nm)[0].strip();nm=re.sub(r'\s*\((?:[^()]*(?:베이지|블랙|화이트|브라운|그린|레드|블루|핑크|그레이)[^()]*)\)','',nm);nm=nm.replace(' ; ',' ').strip(' ;-')
        nm=re.sub(r'(?i)^(Le Labo Fragrances|Furla|'+re.escape(b.replace('-',' '))+r')\s+','',nm)
        if b in('montblanc','jean-paul-gaultier','herend'):
            q=[z for z in re.sub(r'\s*[;>/]\s*',' > ',x.get('bc','')).split(' > ') if z.strip()];nm=re.sub(r'^MB\d+\s*-\s*','',q[-1]).strip() if q and b!='herend' else ''
            if b=='herend':nm=title(re.sub(r'(?i)^product ?|\s[0-9A-Z]{6,}.*$','',re.sub(r'[-/]+',' ',unquote(urlparse(x['u']).path).split('/product/')[-1])).strip()) if '/product/' in x['u'] else ''
            if not nm:why['noname '+b]+=1;continue
        if re.search(r'(?i)아동|\bkids\b|남아|여아|키즈',x.get('bc','')) or len(nm)<2:why['kids']+=1;continue
        path=urlparse(x['u']).path;U=unquote(path);ks=KO(nm)
        en=slugname(x['u']) or '';en2=slugname(x['en']) if x['en'] else ''
        if KO(en) or len(en2.split())>len(en.split()):en=en2
        en=re.sub(r'(?i)\bt shirts?\b','T-shirt',en);
        if re.search('[А-Яа-я]',nm):nm=title(en);ks=False
        if nrm(nm) in(nrm(b),'penhaligon s') or re.search(r'(?i)^(womens? top|1927)$',nm):nm=title(en) if len(en.split())>1 else ''
        nm=re.sub(r'(Miscellaneous|NEW)$','',nm).strip()
        if b=='patek-philippe' and re.match(r'^\d',nm):nm=title(re.sub('-',' ',path.split('/collection/')[-1].split('/')[0]))+' '+nm
        if b=='audemars-piguet':
            q=path.split('/watch-collection/')[-1].split('/')
            if len(q)<2:continue
            en=title(q[0].replace('-',' '))+' '+q[1].split('.')[0];col_=q[0]
        if b=='jaeger-lecoultre' and en:nm=title(en);ks=False
        if b=='chaumet' and len(nm.split())<=2 and len(en.split())>2:nm=nm.title()+' '+title(en)
        if re.search(r'(?i)sticker|\bseal\b|^duw \d+$|swatch book',nm):nm=''
        if b=='nomos' and re.search(r'(?i)\bduw\b|standard from',nm) or b=='qeelin' and re.search(r'\d ?인치',nm) or b=='audemars-piguet' and '/watch-collection/' not in path or b in('a-lange-soehne','roger-dubuis') and re.search(r'(?i)season|festive|자유로움|기념하다|이번 |원탁',nm):nm=''
        if not nm or re.search(r'(?i)atmos|co-creations|novelt|/family|watches-and-wonders',path) and b!='longines' or b in('parmigiani','tudor','bang-olufsen','richard-mille','missoni','fp-journe') or (b=='furla' and not x.get('p')):why['badname']+=1;continue
        text=nm+' '+en
        fam=bc[b]|({'clothing','shoes','bag','acc','jewelry'} if bc[b]&{'clothing','shoes','bag'} else set())|({'home','beauty','jewelry'} if bc[b]&{'home'} and not bc[b]&{'clothing','shoes'} else set())|({'jewelry','watch'} if bc[b]=={'jewelry'} else set())
        def subx(t):
            if not t:return None
            for q,r in SUBS:
                k=CAT.get({'cufff':'hoop','_perfume':'perfume','_watch':'dress','crossbody2':'tote'}.get(q,q))
                if k in fam and r.search(t):return q
        def subkx(t):
            for q,r in KC:
                k=CAT.get({'cufff':'hoop','_perfume':'perfume','_watch':'dress','crossbody2':'tote'}.get(q,q))
                if k in fam and r.search(t+' '):return q
        s=(None if ks else subx(nm)) or subx(en) or (subkx(nm) if ks else None)
        cat=x.get('cat','');bc_=re.sub(r'\s*[;>/]\s*',' > ',x.get('bc','')).strip(' >');cr=[q for q in bc_.split(' > ') if q and q!=nm];crumb=' '.join(cr[-2:])
        if not s:s=subx(cat) or subkx(cat) or subx(crumb) or subkx(crumb) or subx(re.sub(r'[-_/]',' ',U)) or subkx(re.sub(r'[-_/]',' ',U))
        if s and ks:
            s2=subkx(nm)
            if re.search(r'코트$',nm):s=s2='coat'
            if re.search(r'(링|반지)$',nm) and s in('hoop','earring','stud'):s=s2='ring'
            if re.search(r'(?i)lotion|moisturi|body|hand cream|gel\b|soap|deodorant|hair mist',en) and s in('_perfume','perfume'):s=s2='bodycare'
            if s2 and CAT.get(s2.replace('_watch','dress').replace('_perfume','perfume'))!=CAT.get(s.replace('crossbody2','crossbody').replace('cufff','hoop').replace('_watch','dress').replace('_perfume','perfume')):s=s2
        W={'a-lange-soehne','arnold-son','audemars-piguet','baume-mercier','breguet','breitling','czapek','fp-journe','grand-seiko','h-moser','iwc','jaeger-lecoultre','jaquet-droz','longines','mbandf','nomos','oris','panerai','parmigiani','patek-philippe','rado','roger-dubuis','rolex','tudor','ulysse-nardin','vacheron-constantin'}
        if b in W and not (s and re.search(r'(?i)(cuff ?link|\bpen\b|wallet|sweater|sunglass|\bring\b|bracelet(?! watch)|pouch|커프링|볼펜|롤러볼|지갑|스웨터|선글라스|반지|팔찌|목걸이|만년필|넥타이)',nm) and b in('chopard','oris','jaeger-lecoultre','iwc','breitling')):s='_watch'
        if s=='bucket' and re.search(r'(?i)ice|wine|champagne',text):s='tableware'
        if s=='basket' and bc[b]&{'home'} and not bc[b]&{'bag'}:s='tableware'
        if b in('herend','lladro') and (not s or CAT.get(s)!='home' and not re.search(r'(?i)necklace|ring|bracelet|earring|pendant|cufflink',nm)):s='vase'
        if re.search(r'(?i)watch roll|워치 롤',nm):s='travelacc'
        if b in('sulwhasoo','sk-ii','la-mer','sisley','dr-barbara-sturm') and not s and x.get('p') and not re.search(r'(?i)\bset\b|세트|calendar|house|kick-start',nm):s='skincare'
        if b in('frederic-malle','kilian','le-labo','nishane','penhaligons','jo-malone') and (not s or CAT.get(s)!='beauty'):s='niche'
        if b in('gentle-monster','mykita') and not s:s='glasses' if re.search(r'(?i)optical|clear|glasses-01',u) else 'sunglasses'
        if b in('penhaligons','le-labo','kilian','frederic-malle','nishane','jo-malone','acqua-di-parma','trudon') and s in(None,'_perfume'):s='niche'
        if s=='crossbody2':
            y=text+' '+crumb+' '+x['og']+' '+x['desc'];s='crossbody' if re.search(r'(?i)cross|크로스',y) else 'tote' if re.search('토트',y) else 'shoulder' if re.search(r'(?i)shoulder|숄더',y) else 'tophandle' if re.search(r'(?i)handle|핸들|핸드',y) else None
        s={'cufff':'hoop','_perfume':'perfume','_watch':'dress'}.get(s,s)
        if not s or s not in CAT:why['nosub '+b]+=1;exs.setdefault('nosub '+b,[]).append((nm[:40],crumb[:40],U[-40:]));continue
        c=CAT[s]
        if c=='watch' and 'watch' not in bc[b] or c=='clothing' and not bc[b]&{'clothing','shoes','bag'} or c not in bc[b] and b in W and c not in('acc','clothing','jewelry'):why['cat '+b]+=1;exs.setdefault('cat '+b,[]).append((nm[:40],s));continue
        L=x.get('p') or None;pr,sale=listprice(x)
        if L and not x.get('near') and c in('clothing','shoes','bag','acc') and b in('cp-company','roberto-cavalli','lanvin','canali'):pr=None
        t=nm
        w=re.search(r"(?i)(?<![a-z])(wom[ae]n['’]?s?|ladies|femme|donna|여성복?)(?![a-z])|/w/|/women",U+' '+nm+' '+x.get('cat','')+' '+x['og']+' '+' '.join(cr[:4]));m=re.search(r"(?i)(?<![a-z])(m[ae]n['’]?s?|homme|uomo|남성복?)(?![a-z])",U+' '+nm+' '+x.get('cat','')+' '+x['og']+' '+' '.join(cr[:4]))
        g=['U'] if c in('beauty','home') or s in('agenda','writing','umbrella','lighter','pet','keyring','tech','travelacc') else ['U'] if w and m or re.search(r'(?i)unisex|공용|유니섹스',U+nm+x['desc'][:200]) else ['W'] if w else ['M'] if m else None
        if not g:
            y=x['desc']+' '+x['txt'][:900];w=re.search(r"(?i)\bwom[ae]n|여성|여자|she\b",y);m=re.search(r"(?i)(?<!wo)\bm[ae]n'?s?\b|남성|\bhe\b",y);g=['W'] if w and not m else ['M'] if m and not w else None
        if not g:g=['W'] if s in('pumps','slingback','mule','flats','maryjane','onepiece','gown','skirt','blouse','earring','stud','necklace','kitten') or b in('van-cleef','boucheron','messika','dinh-van','mikimoto','qeelin','chaumet','buccellati','de-beers','harry-winston','roberto-coin','delvaux','strathberry','alaia','chloe','miu-miu','zimmermann','furla','tory-burch','michael-kors','roger-vivier') else ['W'] if b in('ganni','chanel') else ['M'] if b in('dunhill','brioni','canali','zegna','cp-company') else ['U'] if b in W or c in('jewelry','acc','watch') or b in('gentle-monster','andersson-bell','mcm','tumi','longchamp','loewe') else None
        if not g:why['gender '+b]+=1;exs.setdefault('gender '+b,[]).append((nm[:40],bc_[:50],U[-40:]));continue
        T=nm+' '+en
        e=dict(b=b,h=urlparse(x['u']).netloc,t=nm,s=s,c=c,g=g,body=' . '.join(q for q in(x.get('mat',''),x['desc'],x.get('ldd',''),x['txt'][:1200]) if q),ty='',tags=[],items=[{'title':nm+' '+en}],opt={})
        sp,mt=spec_of(e) if not KO(x['desc']+x.get('ldd','')+nm) else koSpec(x,c,s,T)
        if x.get('mat') and not KO(x['mat']):
            cp=comp(x['mat'])
            if cp and c in('clothing','acc'):sp['소재']=', '.join(f'{k} {num(str(p))}%' for p,k,i in cp[:4]);mt=[i for p,k,i in cp if i and p>=10]
        col=(colk(x.get('color','')) or colk(nm)) if KO(x.get('color','')+nm) else (colours(x.get('color','')) or colours(nm) or colours(en))
        if not col:col=colours(en) or colk(x['og'])
        if c=='jewelry' or c=='watch':col=[q for q in dict.fromkeys({'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','silver':'silver','steel':'silver'}.get(m) for m in mt) if q] or col[:2]
        if c=='beauty' or c=='home' and not x.get('color'):col=[]
        out=str(x.get('av','')).lower() in('outofstock','soldout','discontinued')
        B[b].append(dict(b=b,u=x['g'] if len(x['g'])<400 else x['u'],t=nm,ko=nm if ks else '',en=en,s=s,c=c,g=g,spec=sp,mt=mt,col=col[:6],p=pr if pr and not(x.get('cur')=='KRW' and pr<10000) else None,sale=sale,cur=x.get('cur'),out=out,img=x['img'],color=x.get('color','')[:60],sku=x.get('sku',''),body=e['body'][:1500]))
    K=[]
    for b,L in B.items():
        seen=set()
        for e in L:
            k=nrm(e['en'] if e['ko'] else e['t'])+'|'+re.sub(r'\s','',e['ko'])+e['s']
            if e['u'].split('?')[0].rstrip('/') in have_src or nrm(e['en'] or e['t']) in have[b] :why['have']+=1;continue
            if k in seen:why['dup']+=1;continue
            seen.add(k);K.append(e)
    json.dump(K,open('.work/keep3.json','w'),ensure_ascii=False)
    print(len(K),collections.Counter(e['c'] for e in K),'price',sum(1 for e in K if e['p']),'spec0',sum(1 for e in K if not e['spec']));print(why.most_common(70));json.dump(exs,open('.work/exs.json','w'),ensure_ascii=False)
