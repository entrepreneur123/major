# product lists of the houses' own shops for Korea (.work/lux/shopkr/*.jsonl) -> tools/data/catalog/sk.products.jsonl, zzssk.patches.jsonl, .work/lux/cand_sk.json
# run from the project folder; -n seed = only show a sample
import json,re,glob,collections,sys,html,os,random
sys.path[:0]=['.work/lux','.work'];import warnings;warnings.filterwarnings('ignore')
from urllib.parse import quote,unquote
K={};s_=open('.work/lux/kr_conv.py').read();exec(compile(s_[:s_.index("CODE={")],'kr_conv','exec'),K)
import mk
P2={};s_=open('.work/pick2.py').read();A_=sys.argv;sys.argv=A_[:1];exec(compile(s_[:s_.index('C=json.load(open(')]+s_[s_.index('def spec_of(e)'):s_.index('def brand(x)')],'pick2','exec'),P2);sys.argv=A_
from names import name as kname
import names
from ksub import ksub,CATOF
from cls import CAT
OUT='tools/data/catalog/';AT='2026.12.23 확인';SRC='브랜드 공식 온라인 스토어의 한국 가격';DRY='-n' in sys.argv
uq=lambda l:list(dict.fromkeys(l));nk=K['nk'];mats=K['mats'];cols=K['cols']
why=collections.Counter()
# ---- what we have (without what an earlier run of this file made)
ME=set()
for f in(OUT+'sk.products.jsonl','.work/hold/sk_prev.jsonl'):
    if os.path.exists(f):ME|={json.loads(l)['id'] for l in open(f) if l.strip()}
CUR=[p for p in map(json.loads,open('.work/cur_base.jsonl')) if p['id'] not in ME];IDS={p['id'] for p in CUR}|{json.loads(l)['id'] for f_ in glob.glob(OUT+'*.products.jsonl') if not f_.endswith('/sk.products.jsonl') for l in open(f_) if l.strip()}
BYH=collections.defaultdict(dict);NM=collections.defaultdict(set);BYN=collections.defaultdict(lambda:collections.defaultdict(list));DOMG=collections.defaultdict(collections.Counter)
hd=lambda u:unquote(u.split('?')[0].rstrip('/').split('/')[-1]).lower()
for p in CUR:
    if '/products/' in (p.get('src') or ''):BYH[p['b']][hd(p['src'])]=p
    NM[p['b']].add(nk(p['k']));BYN[p['b']][mk.nrm(p['n'])].append(p);DOMG[p['b']+'/'+p['c']][''.join(p['g'])]+=1
def dom(b,c):
    v=DOMG.get(b+'/'+c)
    if v:
        g,n=v.most_common(1)[0]
        if len(g)==1 and n>=.85*sum(v.values()) and n>=5:return[g]
SHOP={'www.therow.com':'the-row','balmain.com':'balmain','www.thombrowne.com':'thom-browne','www.patou.com':'patou','pomellato.com':'pomellato','intl.repossi.com':'repossi','www.lemaire.fr':'lemaire','www.barrie.com':'barrie','faurelepage.com':'faure-le-page',
 'jwanderson.com':'jw-anderson','amiri.com':'amiri','www.driesvannoten.com':'dries-van-noten','www.giuseppezanotti.com':'giuseppe-zanotti','www.victoriabeckham.com':'victoria-beckham','johnstonsofelgin.com':'johnstons-of-elgin','www.fornasetti.com':'fornasetti','www.xerjoff.com':'xerjoff','www.rickowens.eu':'rick-owens','www.audepart.com':'au-depart','marlaaaron.com':'marla-aaron','www.matsuda.com':'matsuda','valextra.com':'valextra','sease.it':'sease','www.moynat.com':'moynat','anndemeulemeester.com':'ann-demeulemeester','ormondejayne.com':'ormonde-jayne','dita.com':'dita','paristexasbrand.com':'paris-texas','rapportlondon.com':'rapport'}
KO={'the-row','balmain','thom-browne','patou','pomellato','repossi','lemaire','barrie','faure-le-page'};EUR={'lemaire','barrie','faure-le-page'}
CAP={'the-row':700,'balmain':420,'thom-browne':620,'patou':420,'pomellato':260,'repossi':140,'lemaire':300,'barrie':220,'faure-le-page':110,'jw-anderson':260,'amiri':200,'dries-van-noten':320,'giuseppe-zanotti':170,'victoria-beckham':170,'johnstons-of-elgin':170,'fornasetti':240,'xerjoff':110,'rick-owens':320,'valextra':260,'sease':120,'ann-demeulemeester':200,'marla-aaron':150,'dita':110,'paris-texas':110}
SEA={'SS':'봄·여름','FW':'가을·겨울','AW':'가을·겨울','RS':'리조트','PF':'프리폴','PS':'프리스프링'}
def season(b,tags):
    for t in tags:
        m=re.match(r'SEASON_(SPRING|SUMMER|FALL|WINTER|RESORT) (20\d\d)$',t)
        if b=='the-row' and m:return f"{m[2]}년 "+{'SPRING':'봄','SUMMER':'여름','FALL':'가을','WINTER':'겨울','RESORT':'리조트'}[m[1]],int(m[2])
        m=re.match(r'Season: ?(SS|FW|PF|RS)(\d\d)$',t)
        if b=='thom-browne' and m:return f'20{m[2]}년 {SEA[m[1]]}',2000+int(m[2])
        m=re.match(r'season_([PEAH])(\d\d)$',t)
        if b=='patou' and m:return f"20{m[2]}년 "+{'P':'봄','E':'여름','A':'가을','H':'겨울'}[m[1]],2000+int(m[2])
        m=re.match(r'Collection\|(\d\d)([SW])$',t)
        if b=='lemaire' and m:return f"20{m[1]}년 "+{'S':'봄·여름','W':'가을·겨울'}[m[2]],2000+int(m[1])
        m=re.match(r'(SS|FW)(2\d)$',t)
        if b=='balmain' and m:return f'20{m[2]}년 {SEA[m[1]]}',2000+int(m[2])
        m=re.match(r'(Fall-Winter|Spring-Summer)-(20\d\d)$',t) or (re.match(r'(AW|SS)(2\d)$',t) if b=='barrie' else None)
        if b=='barrie' and m:return f"{m[2] if len(m[2])==4 else '20'+m[2]}년 {'가을·겨울' if m[1][0] in 'FA' else '봄·여름'}",int(m[2][-2:])+2000
        m=re.match(r'(SS|AW|RS|PF)(2\d)$',t)
        if b=='jw-anderson' and m:return f'20{m[2]}년 {SEA[m[1]]}',2000+int(m[2])
        m=re.match(r'DVN(AW|SS)(2\d)(WOMEN|MEN)?$',t)
        if b=='dries-van-noten' and m:return f'20{m[2]}년 {SEA[m[1]]}',2000+int(m[2])
    return '',0
def price(b,x):
    """the list price in the shop's currency (before a reduction), 0 when only a reduced one is known"""
    V=[v for v in x['v'] if float(v[1] or 0)>0]
    if not V:return 0
    P=[max(float(v[1]),float(v[2] or 0)) for v in V];p=min(P)
    if b=='thom-browne' and ('MARKDOWN' in x['tags'] or p%10000):return 0
    if b=='patou' and (p%1000 or 'last-chance' in x['tags'] and not any(float(v[2] or 0)>float(v[1]) for v in V)):return 0
    if b in('balmain','the-row','repossi','pomellato','dries-van-noten','giuseppe-zanotti','rick-owens','valextra','jw-anderson') and p%100:return 0
    return p
# ---- one shape for every row
VOC=set('버진 메리노 울 캐시미어 실크 견 코튼 면 리넨 린넨 모헤어 알파카 비쿠냐 비스코스 나일론 폴리아미드 폴리에스터 폴리에스테르 큐프로 트리아세테이트 아세테이트 라피아 대나무 데님 캔버스 새틴 크레이프 캐디 개버딘 가바딘 플란넬 코듀로이 트윌 자카드 저지 트위드 벨벳 시어링 오간자 튤 레이스 태피터 타프타 포플린 피케 플리스 펠트 부클레 브로케이드 시폰 니트 테리 멜톤 스웨이드 나파 가죽 레더 송아지 카프스킨 램스킨 양가죽 염소가죽 소가죽 고트스킨 페이턴트 그레인 그레인드 엘크 디어스킨 사슴가죽 악어 앨리게이터 크로커다일 파이톤 리자드 오스트리치 홀스 헤어 러버 고무 오가닉 재활용 리사이클 혼방 블렌드 스트레치 스털링 실버 골드 브라스'.split());CON={'및','&','와','과','+'}
def fab(t):
    """what stands right before the word 'made of' in the first sentences: only words that name a fibre, a cloth or a leather"""
    for m in re.finditer(r'([가-힣A-Za-z&+\-, ]{1,60}?)\s?소재',t[:420]):
        o=[];w=[z for z in re.split(r'\s+',m[1].replace(',',' , ')) if z]
        while w:
            z=w[-1];y=re.sub(r'(와|과)$','',z) if z not in VOC else z
            if z in VOC or y in VOC or z in CON or z==',' :
                w.pop();o.insert(0,',' if z in CON or z==',' else y);
                if y!=z:o.insert(1,',')
            else:break
        o=' '.join(o).replace(' ,',',').strip(' ,');o=re.sub(r'(, ?)+',', ',o)
        if re.match(r'\s?(느낌|효과|스타일|프린트|패턴)',t[m.end():m.end()+6]):continue
        if o and not re.fullmatch('(혼방|블렌드|스트레치|오가닉|니트|리사이클|재활용|헤어|송아지|그레인|그레인드)',o) and not re.search('안감|라이닝|트리밍',t[m.end():m.end()+6]):return re.sub(r'송아지 가죽|카프스킨 가죽','카프스킨',re.sub(r'린넨','리넨',o))
    return ''
def pct(t):
    """'면 100%' / '주 소재 : 98 % 면, 2 % élasthanne' -> parts of the piece itself, not of its lining"""
    for seg in re.split(r'\|',t):
        seg=seg.strip()
        if re.match(r'(안감|콤보|라이닝|충전재|칼라|커프|트림|배색|포켓|밑창|아웃솔|인솔|굽|모델)',seg):continue
        seg=re.sub(r'^(주(요)? ?소재|겉감|소재|구성|본체)\s*:\s*','',seg);o=[]
        for a,p1,p2,b_ in re.findall(r'(?:([가-힣A-Za-zÀ-ÿ][가-힣A-Za-zÀ-ÿ ]{0,18}?)\s?(\d{1,3}(?:\.\d)?)\s?%)|(?:(\d{1,3}(?:\.\d)?)\s?%\s?([가-힣A-Za-zÀ-ÿ][가-힣A-Za-zÀ-ÿ ]{0,18}))',seg):
            w=(a or b_).strip();p=p1 or p2;w={'élasthanne':'엘라스탄','elasthanne':'엘라스탄','엘라스테인':'엘라스탄','엘라스틴':'엘라스탄','polyamide':'폴리아미드','린넨':'리넨','면':'코튼','견':'실크','모':'울','양모':'울','순모':'버진 울','폴리에스테르':'폴리에스터','소가죽':'카프스킨','송아지 가죽':'카프스킨','풀 그레인 송아지 가죽':'카프스킨','풀 그레인 가죽':'가죽','송아지 풀그레인 가죽':'카프스킨','풀그레인 송아지 가죽':'카프스킨','송아지가죽':'카프스킨','염소 가죽':'고트스킨','폴리아크릴':'아크릴','양가죽':'램스킨'}.get(w,w)
            if re.search('[가-힣]',w) and not re.search('모델|신장|동물|안감|제작|할인',w):o.append((w,float(p)))
        q=sum(p for _,p in o)
        if o and 97<=q<=101:return ', '.join('%s %s%%'%(w,('%.1f'%p).rstrip('0').rstrip('.')) for w,p in o[:4])
    return ''
MADE='이탈리아|프랑스|스페인|포르투갈|영국|일본|루마니아|튀르키예|터키|중국|스위스|독일|불가리아|미국|인도|스코틀랜드|헝가리|튀니지|페루|대한민국|벨기에'
def made(t):
    m=re.search(r'('+MADE+r') ?(?:에서)? ?(?:제조|생산|제작|만든|만들)',t) or re.search(r'제조국 ?:? ?('+MADE+')',t);return {'터키':'튀르키예','대한민국':'한국'}.get(m[1],m[1]) if m else ''
CLEN={'black':'black','white':'white','ivory':'white','cream':'white','ecru':'white','milk':'white','chalk':'white','beige':'beige','camel':'beige','sand':'beige','tan':'beige','nude':'beige','stone':'beige','taupe':'brown','brown':'brown','chocolate':'brown','cognac':'brown','coffee':'brown','espresso':'brown','grey':'grey','gray':'grey','charcoal':'grey','slate':'grey','dove':'grey','navy':'navy','midnight':'navy','indigo':'navy','blue':'blue','denim':'blue','sky':'sky','red':'red','burgundy':'burgundy','bordeaux':'burgundy','wine':'burgundy','pink':'pink','rose':'pink','purple':'purple','lilac':'purple','green':'green','sage':'green','khaki':'khaki','olive':'khaki','yellow':'yellow','butter':'yellow','orange':'orange','rust':'orange','gold':'gold','silver':'silver','multi':'multi','multicolor':'multi','print':'multi'}
KC=[('버터','yellow'),('검정','black'),('검은','black'),('흰색','white'),('하얀','white'),('빨간','red'),('파란','blue'),('초록','green'),('녹색','green'),('노란','yellow'),('분홍','pink'),('회색','grey'),('갈색','brown'),('보라','purple'),('주황','orange'),('남색','navy'),('금색','gold'),('은색','silver'),('본 ','white'),('아이보리','white'),('오트','beige'),('크림','white'),('토프','brown'),('커피','brown'),('초콜릿','brown'),('에스프레소','brown'),('차콜','grey'),('마호가니','burgundy'),('보르도','burgundy'),('데님','blue'),('인디고','navy'),('탄','brown'),('마블','grey'),('애쉬','grey'),('RWB','multi'),('트리컬러','multi'),('프린트','multi')]
def colour(t):
    t=(t or '').strip()
    if not t:return []
    if re.search('[가-힣]',t):
        a=re.split(r'\s*/\s*',t)[0]
        for k_,v in KC:
            if a.startswith(k_.strip()) or a==k_:return[v]
        q=cols(a)
        if q:return q[:1]
        return [v for k_,v in KC if k_ in a][:1]
    w=re.findall(r'[a-z]+',re.split(r'\s*/\s*',t.lower())[0]);return [CLEN[z] for z in w[::-1] if z in CLEN][:1]
def body(x):return re.sub(r'\s+',' ',re.sub(r'(\s*\|\s*)+','|',html.unescape(re.sub(r'<[^>]+>','|',x['body'] or '')))).strip(' |')
def opt(x,p):return next((v for n,v in x['opt'] if re.search(p,n)),[])
SZ=re.compile('(?i)size|사이즈|크기|taille')
def sizes(x):
    n=next((i for i,(a,_) in enumerate(x['opt']) if SZ.search(a)),None)
    if n is None:return []
    if len(x['v'])>=24:return [] # only the first 24 versions were kept: what is not among them is unknown, not sold out
    vals=[str(v).strip() for v in x['opt'][n][1]];d=collections.OrderedDict((v,False) for v in vals);seen_=set()
    for v in x['v']:
        q=[z for z in vals if v[0]==z or (' / '+z+' / ') in (' / '+v[0]+' / ')]
        if q:d[max(q,key=len)]|=bool(v[4]);seen_.add(max(q,key=len))
    o=[(a,b_) for a,b_ in d.items() if a in seen_] # a size this version is not made in
    if len(o)<2 or len(o)>24 or any(re.search(r'(?i)one ?size|o/s|uni|원사이즈|default',a) or len(a)>9 for a,_ in o):return []
    return [a if z else '!'+a for a,z in o]
TY=lambda x:x['ty'] or ''
SH={'the-row':{'PANTS':'팬츠','SWEATERS':'니트웨어','TOPS':'의류','FLATS':'슈즈','JACKETS':'의류','OUTERWEAR':'코트','ACCESSORIES':'액세서리','TSHIRTS':'의류','DRESSES':'드레스','TOP HANDLE BAGS':'가방','SHOULDER BAGS':'가방','DENIM':'의류','BOOTS':'부츠','SMALL BAGS':'가방','SANDALS':'샌들','PUMPS':'슈즈','TOTES':'가방','SMALL LEATHER GOODS':'지갑','SNEAKERS':'스니커즈','SKIRTS':'스커트','CROSSBODY BAGS':'가방','UNDERPINNINGS':'의류','SWEATSHIRTS':'의류','ACCESSORIES-APAC':'액세서리','BELTS':'벨트'}}
FAL={'the-row':{'PANTS':'pants','SWEATERS':'knit','TOPS':'top','FLATS':'flats','JACKETS':'blazer','OUTERWEAR':'coat','TSHIRTS':'tee','DRESSES':'onepiece','TOP HANDLE BAGS':'tophandle','SHOULDER BAGS':'shoulder','DENIM':'denim','BOOTS':'boots','SMALL BAGS':'mini','SANDALS':'sandals','PUMPS':'pumps','TOTES':'tote','SNEAKERS':'sneakers','SKIRTS':'skirt','CROSSBODY BAGS':'crossbody','SWEATSHIRTS':'sweat','BELTS':'belt'},
 'patou':{'Dress':'onepiece','Knitwear':'knit','Skirt':'skirt','Jacket':'blazer','Trousers':'pants','Blouse':'blouse','Top':'top','Coat':'coat','Short':'shorts','Jumpsuit':'jumpsuit','Swimwear':'swim'},
 'balmain':{'Short dresses':'onepiece','Coats':'coat','Jackets':'blazer','Shoulder bags':'shoulder','High heels':'pumps','High boots':'boots','Handbags':'tophandle','Long dresses':'onepiece','Tops':'top','Pants':'pants','Earrings':'earring','Rings':'ring','Boots':'boots','Belts':'belt','Shirts':'shirt','Jumpers':'knit','Sneakers':'sneakers','Clutches':'clutch','Blazers':'blazer','Midi skirts':'skirt','Short skirts':'skirt','Cardigans':'cardigan','Jeans':'denim','Mini bags':'mini','Necklaces':'necklace','Flats':'flats','Wallet':'wallet','Sandals':'sandals','T-shirts':'tee','Bracelets':'bracelet','Scarves':'scarf','Hats':'hat','Bombers':'blouson','Sweatshirts':'sweat','Polos':'polo','Tote bags':'tote','Shorts':'shorts','Long skirts':'skirt','Ballet shoes':'flats','Swimwear':'swim','Hoodie':'hoodie','Mules':'mule','Caps':'cap','Loafers':'loafer','Trench coat':'trench','Tie':'tie','Puffy jacket':'down','Leather jackets':'leatherjk','Denim jackets':'denimjk'},
 'pomellato':{'Rings':'ring','Bracelets':'bracelet','Necklaces':'necklace','Earrings':'earring'},'repossi':{'Rings':'ring','Bracelets':'bracelet','Necklaces':'necklace','Earrings':'earring'},
 'lemaire':{'Top':'top','Pants':'pants','Coat':'coat','Dress':'onepiece','Skirt':'skirt','Shirt':'shirt','Jacket':'blazer','Knitwear':'knit'}}
LN={} # Latin words in Korean titles -> how Korean shops say them
if os.path.exists('.work/lux/sk_words.tsv'):
    for l in open('.work/lux/sk_words.tsv'):
        q=l.rstrip('\n').split('\t')
        if len(q)==2:LN[q[0].lower()]=q[1]
MISS=collections.Counter()
def hangul(t,b):
    t=t.replace('œ','oe').replace('Œ','OE').replace('’',"'")
    def r(m):
        w=m[0];l=w.lower().strip("'’-")
        if l in LN:return LN[l]
        if re.fullmatch(r'[A-Z]{1,3}|[A-Z]\d+|\d+[A-Z]*|XXS|XS|XL|XXL|PB|TB|RWB|JP|MM|PM',w):return w
        k=names.word(w)
        if k and k!='-' and re.search('[가-힣]',k):return k
        if k=='-':return ''
        MISS[b+' '+w]+=1;return w
    return re.sub(r'\s+',' ',re.sub(r"[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'’\-]*",r,t)).strip()
def ktitle(b,t):
    t=re.sub(r'[®™©“”"„«»‘’`\u200b]','',html.unescape(t)).replace('\xa0',' ')
    t=re.sub(r'^(남성용|여성용|남성|여성)\s+|\s*\((남성|여성|유니섹스)용?\)$','',t.strip());t=t.replace('린넨','리넨').replace('스웻','스웨트').replace('악세서리','액세서리').replace('자켓','재킷').replace('가디건','카디건').replace('컨퓨처','컨퓨처')
    if b=='pomellato':
        for a,z in(('반지','링'),('목걸이','네크리스'),('귀걸이','이어링'),('귀고리','이어링'),('팔찌','브레이슬릿'),('네크리스','네크리스'),('이어링','이어링'),('브레이슬릿','브레이슬릿'),('링','링'),('펜던트','펜던트'),('뱅글','뱅글')):
            m=re.match(a+r'\s+(.+)$',t)
            if m:t=m[1]+' '+z;break
    if b=='lemaire':t=t.replace('톱','탑')
    t=re.sub(r'\s+',' ',hangul(t,b)).strip(' -,·');return re.sub(r'(?<!\S)(\S{2,}) \1(?!\S)',r'\1',t)
SMALL={'in','and','with','of','de','la','le','the','for','du','des','et','a','to','on','by'}
def ehandle(b,h,colr=''):
    w=[z for z in h.split('-') if z]
    if b=='the-row':
        w=[z for z in w if z not in('ans','1','2','3','4','new')]
        while len(w)>2 and (w[-1] in CLEN or w[-1] in('dark','light','off','bone','oat','bark','coffee','marble','melange','heather','mahogany','ash','truffle','cuir','pld','shg','ivory','antique','military','medium','natural','tobacco','eggshell','straw','linen')):w.pop()
    if b=='patou':
        c=[z for z in colr.lower().replace('/',' ').split() if z]
        while len(w)>2 and (w[-1] in c or w[-1] in CLEN):w.pop()
    if b=='thom-browne':
        i=next((i for i,z in enumerate(w) if re.fullmatch(r'[mfuk][a-z]{2}\d{3}[a-z]',z)),None);w=w[:i] if i else w
    if b=='balmain':
        w=[z for z in w if not re.fullmatch(r'[a-z0-9]*\d[a-z0-9]*[a-z][a-z0-9]{8,}|[a-z]{2}\d[a-z0-9]{9,}',z)]
        while len(w)>2 and w[-1] in CLEN:w.pop()
    if b=='lemaire':
        i=next((i for i,z in enumerate(w) if z in('women','men','woman','man') or re.fullmatch(r'[a-z]{2}\d{3,}',z)),None);w=w[:i] if i and i>1 else w
    if b=='barrie':w=[z for z in w if not re.fullmatch(r'c\d{6,}',z)]
    while len(w)>2 and b in('barrie','lemaire') and w[-1] in CLEN:w.pop()
    return ' '.join(z if z in SMALL and i else z.upper() if re.fullmatch('tb|rwb|pb|xl|b|mm|pm',z) else z[:1].upper()+z[1:] for i,z in enumerate(w))[:78]
def korean(b,h,L):
    G=collections.OrderedDict()
    for x in L:
        t=x['t'].strip();T=x['tags'];bd=body(x);ty=TY(x)
        def no(w):why[b+' '+w]+=1
        if not re.search('[가-힣]',t):no('title not korean');continue
        if ty in('Product Look','Look') or re.search(r'(?i)키즈|아동|베이비 ?(그로우|수트)|gift ?card|기프트 ?카드|샘플|personali|수선|교체|메달$|향수 샘플|쇼핑백|포장',t+' '+x['handle']) or 'Gender: KIDS' in T or 'trigger_gift_product' in T or 'ExceptionNoel' in ty:no('not an item');continue
        if not x['im']:no('no picture');continue
        p=price(b,x);sea,yr=season(b,T);avail=any(v[4] for v in x['v']);co=opt(x,r'(?i)colou?r|컬러|색')
        if b=='the-row':st=next((z[6:] for z in T if z.startswith('Style_')),'');col=co[0] if co else ''
        elif b=='thom-browne':m=re.search(r'-([mfuk][a-z]{2}\d{3}[a-z])-',x['handle']+'-');st=m[1].upper() if m else '';col=co[0] if co else ''
        elif b=='patou':q=opt(x,'(?i)style|스타일');st=(q[0][3:8] if q else '');col=next((z[7:] for z in T if z.startswith('colour_')),'')
        elif b=='balmain':m=re.search(r'([A-Z]{2}\d[A-Z0-9]{9})',x['v'][0][3] or '');st=m[1] if m else '';col=co[0] if co else ''
        elif b in('pomellato',):m=re.match(r'(P[A-Z0-9]{6}-[A-Z0-9]{5}-[A-Z0-9]{5})',x['v'][0][3] or '');st=m[1] if m else '';col=''
        elif b=='repossi':st=(x['v'][0][3] or '').split('-')[0];col=next((z[6:] for z in T if z.startswith('color|')),'')
        elif b=='lemaire':m=re.match(r'([A-Z]{2}\d{3,4}) ?([A-Z]{2}\d+)?_?([A-Z]{2}\d{3})?',x['v'][0][3] or '');st=m[1] if m else '';mm=re.search(r'-[a-z]{2}\d{3}-([a-z-]+?)-(?:l[a-z]\d+)',x['handle']);col=mm[1].replace('-',' ') if mm else ''
        elif b=='barrie':m=re.search(r'(C\d{6})',x['v'][0][3] or '');st=m[1] if m else '';col=co[0] if co else ''
        else:st=x['handle'];col=co[0] if co else ''
        if not st:no('no style number');continue
        k=ktitle(b,t)
        if b=='barrie':k=re.sub(r'\s*(Barrie|배리)\s*\+.*$','',k)
        if len(k)<3 or not re.search('[가-힣]',k):no('name');continue
        g=G.setdefault((st,nk(k)),dict(b=b,h=h,k=k,st=st,ty=ty,tags=T,bd=bd,rows=[]))
        g['rows'].append(dict(h=x['handle'],pre=x['pre'],p=p,sea=sea,yr=yr,av=avail,col=col,im=x['im'],sz=sizes(x),pub=x['pub'][:10],bd=bd,colsn=[str(z) for z in co] if b=='faure-le-page' else []))
    O=[]
    for g in G.values():
        by=collections.OrderedDict()
        R=g['rows'];P=[r['p'] for r in R if r['p']];base=collections.Counter(P).most_common(1)[0][0] if P else 0
        for r in R:by.setdefault(r['p'] or base,[]).append(r)
        for p,l in by.items():
            l.sort(key=lambda r:(r['p']!=p,not r['av'],-r['yr'],-len(r['im'])));O.append(dict(g,rows=l,p=p))
    E=[]
    for o in O:
        T=o['tags'];ty=o['ty'];k=o['k'];bd=o['bd'];r0=o['rows'][0];bc=[]
        if b=='the-row':bc=[SH[b].get(ty,'의류')]
        elif b in('pomellato','repossi'):bc=['주얼리']
        elif b=='thom-browne':
            q=' '.join(T);bc=['슈즈' if 'FOOTWEAR' in q or re.search(r'Class: [MWUK]F',q) else '가방' if re.search(r'Group: \wLB',q) else '선글라스' if 'SUNGLASS' in q else '지갑' if re.search(r'Group: \wLS',q) else '향수' if 'PERFUME' in q else '액세서리' if re.search('SOFT ACC|HOSIERY|OBJECTS',q) else '의류']
        elif b=='patou':bc=[{'Bag':'가방','Jewellery':'주얼리','Accessories':'액세서리','Footwear':'슈즈'}.get(ty,'의류')]
        elif b=='balmain':q=' '.join(T).lower()+' '+ty.lower();bc=['가방' if re.search(r'bag|clutch',q) else '슈즈' if re.search(r'shoe|sneaker|boot|sandal|pump|heel|flats|loafer|mule',q) else '주얼리' if re.search('jewel|earring|necklace|bracelet|rings|brooch',q) else '액세서리' if re.search('accessor|belt|scarv|hat|cap|wallet|eyewear',q) else '의류']
        elif b=='faure-le-page':bc=['가방' if re.search(r'(?i)bag|가방|토트',ty) else '액세서리']
        elif b=='lemaire':q=' '.join(T).lower();bc=['주얼리' if 'tagsc|jewel' in q or ty=='Jewellery' else '가방' if ty in('Bag','Bags') or 'tagsc|bags' in q else '슈즈' if ty=='Shoes' else '지갑' if 'Leathergoods' in ty else '액세서리' if ty in('Textile Accessory','Belt','Other') else '의류'] if ty else ['가방' if 'bag' in q else '슈즈' if 'shoes' in q else '액세서리' if re.search(r'tagsc\|(accessor|belts|jewel|scarves|hats)',q) else '의류']
        s=ksub(k,bc)
        if b in FAL and (not s or b=='the-row' and ty in('SMALL BAGS',) and s=='pouch' and '파우치' not in k):s=FAL[b].get(ty,s)
        if b=='lemaire' and ty=='Parfums':s='niche'
        if not s:s=next((v for a_,v in(('스펜서|스팬서','blazer'),('타월|타올','bedding'),('커머번드','belt'),('파레오','scarf'),('참 ?백|백 ?참','keyring')) if re.search(a_,k)),None)
        if b=='thom-browne' and (not s or s=='otherwatch'):
            q=next((z_.split('-',1)[1] for z_ in T if z_.startswith('Class: ') and '-' in z_),'')
            s=next((v for a_,v in(('SNEAKER','sneakers'),('FLAT','derby'),('HEEL','pumps'),('BOOT','ankle'),('OVERCOAT','coat'),('OUTERWEAR','coat'),('CARDIGAN','cardigan'),('PULLOVER','knit'),('SPORT COAT','blazer'),('DOWNFILL','down'),('TOP/T','tee'),('SWEATS','sweat'),('POLO','polo'),('TROUSER','shorts' if re.search('쇼츠|숏$|쇼트$',k) else 'pants'),('SKIRT','skirt'),('DRESS','onepiece'),('SHIRT','shirt'),('WALLET','wallet'),('TOTE','tote'),('CROSSBODY','shoulder'),('TOP HANDLE','tophandle'),('HOSIERY','socks'),('SUNGLASS','sunglasses'),('OPTICAL','glasses'),('JACKET','blazer')) if a_ in q),None)
        if '퀴버' in k and '백' not in k:s='shoulder'
        if '안경 홀더' in k:s='travelacc'
        if 'PERSONALIZED' in o['st']:s=None
        if s in('mini','shoulder') and bc==['의류']:s=None
        if not s:why[b+' kind']+=1;NOK.append((b,k,ty,bc));continue
        c=CATOF.get(s) or CAT[s];q=' '.join(T)
        if b=='the-row':g=[z for z,w in(('W',"DIV_WOMEN'S"),('M',"DIV_MEN'S")) if w in q];g=['U'] if len(g)!=1 else g
        elif b=='thom-browne':g=['W'] if 'Gender: WOMENS' in q else ['M'] if 'Gender: MENS' in q else ['U']
        elif b=='patou':g=['W']
        elif b=='balmain':w_=bool(re.search(r'(?i)women',q));m_=bool(re.search(r'(?i)(?<!wo)men',q));g=['U'] if w_ and m_ else ['W'] if w_ else ['M'] if m_ else (['W'] if re.match('[A-Z]N|[A-Z]F',o['st'][:2]) else dom(b,c) or ['U'])
        elif b=='lemaire':w_=bool(re.search(r'(?i)tagrayon\|w',q));m_=bool(re.search(r'(?i)tagrayon\|m',q));g=['U'] if w_==m_ else ['W'] if w_ else ['M']
        elif b=='barrie':w_=bool(re.search('Ladies|Femme',q));m_=bool(re.search(r"Men Collection|\bMens\b",q));g=['U'] if w_==m_ else ['W'] if w_ else ['M']
        else:g=dom(b,c) or (['W'] if b in('pomellato','repossi') else ['U'])
        sp={};z=pct(bd) if c in('clothing','acc','shoes','bag') else ''
        if z and '캐시미어' in k and '캐시미어' not in z:why[b+' the shop contradicts itself']+=1;continue
        if not z:z=fab(bd) or ''
        if b=='barrie':z=', '.join(['캐시미어' if re.search('캐시미어|cashmere',k+bd+r0['h']) else '']+[n for n in('실크','코튼','울','데님') if re.search(n+r'(?![가-힣]*트)|'+('면(?= )' if n=='코튼' else n+'(?= )'),k)]).strip(', ')
        if b in('pomellato','repossi'):
            w=k+' '+bd+' '+r0['h'].replace('-',' ');z=', '.join(uq([n for n,p_ in(('화이트 골드','화이트 골드|white gold'),('로즈 골드','로즈 골드|핑크 골드|rose gold|pink gold'),('옐로 골드','옐로우? 골드|yellow gold'),('블랙 골드','블랙 골드|black gold'),('플래티넘','플래티[늄넘]|platinum'),('스털링 실버','실버|silver')) if re.search(p_,w)]))
            if z.count(',') and not re.search('투톤|앤|및|와|과|&',k):z=next((n for n in z.split(', ') if n.replace('옐로 ','옐로') in k.replace('옐로우 ','옐로').replace('옐로 ','옐로')),'') or ''
            st_=[n for n,p_ in(('다이아몬드','다이아몬드|diamond'),('에메랄드','에메랄드'),('사파이어','사파이어'),('루비','루비'),('말라카이트','말라카이트'),('오닉스','오닉스'),('자개','자개|마더 오브 펄'),('토파즈','토파즈'),('터콰이즈','터콰이즈'),('가넷','가넷'),('자수정','자수정|아메시스트'),('쿼츠','쿼츠'),('탄자나이트','탄자나이트')) if re.search(p_,k+' '+(r0['h'].replace('-',' ') if b=='repossi' else '')+' '+(bd.split('.')[0] if b=='repossi' else re.sub(r'(다양한|무궁무진)[^.]*\.','',bd)[:400] if b=='pomellato' else ''))]
            z=', '.join([q_ for q_ in [z]+st_[:2] if q_])
        if not z and c in('bag','shoes','acc','clothing'):z=fab(k+' 소재') or ''.join(re.findall(r'(버진 울|캐시미어|코튼|실크|리넨|울|나파 가죽|카프스킨|램스킨|스웨이드|시어링|데님|캔버스|가죽|나일론|벨벳|새틴|트위드|저지)(?= )',k)[:1])
        if s in('sunglasses','glasses') and not re.search('아세테이트|티타늄|메탈|스틸',z):z=next((n for n in('아세테이트','티타늄') if n in bd),'')
        if c=='beauty':z=''
        if z:sp['소재']=z[:70]
        if c in('bag','acc','home') or s in('pouch',):
            m=re.search(r'(\d{1,3}(?:[.,]\d+)?)\s?(?:cm)?\s?[x×*]\s?(\d{1,3}(?:[.,]\d+)?)\s?(?:cm)?(?:\s?[x×*]\s?(\d{1,3}(?:[.,]\d+)?))?\s?cm',bd);q_=K['size'](bd.replace('|',' · '))
            if m:sp['크기']=' x '.join(y.replace(',','.') for y in m.groups() if y)+'cm'
            elif q_:sp['크기']=q_
        if s=='belt':
            m=re.search(r'(?:폭|너비)\s?:?\s?(?:약 )?(\d(?:[.,]\d)?)\s?cm',bd)
            if m:sp['폭']=m[1].replace(',','.')+'cm'
        if c=='shoes':
            m=re.search(r'(?:힐|굽)(?: 높이)?\s?:?\s?(?:약 )?(\d{1,3}(?:[.,]\d)?)\s?(cm|mm)|(\d{1,3}(?:[.,]\d)?)\s?(cm|mm)(?: 높이의)?[ 가-힣]{0,10}(?:힐|굽)',bd+' '+k)
            if m:
                v=float((m[1] or m[3]).replace(',','.'))/(10 if (m[2] or m[4])=='mm' else 1)
                if .5<=v<=17:sp['굽']=('%.1f'%v).rstrip('0').rstrip('.')+'cm'
        if r0['sea'] and c not in('jewelry','beauty','home'):sp['시즌']=r0['sea']
        md=made(bd) or ({'ITALY':'이탈리아','JAPAN':'일본','JP':'일본','IT':'이탈리아','FRANCE':'프랑스','PORTUGAL':'포르투갈','SPAIN':'스페인','US':'미국','USA':'미국','ROMANIA':'루마니아'}.get(next((z_[9:] for z_ in T if z_.startswith('Country: ')),'').strip(),'') if b=='thom-browne' else '')
        if md:sp['제조']=md
        if b in('balmain','pomellato','repossi') and c!='clothing':sp['레퍼런스']=o['st']
        cl=uq([z_ for r in o['rows'] for z_ in (colour(r['col']) or [])]+[z_ for y in r0['colsn'] for z_ in colour(y)])
        mt=[z_ for z_ in mats(sp.get('소재','')) if z_ and not(z_=='metal' and c=='jewelry')]
        if 'silk' in mt and not re.search('실크|견',sp.get('소재','')):mt.remove('silk')
        if 'lace' in mt and c=='shoes':mt.remove('lace')
        if '블랙 골드' in sp.get('소재',''):mt=uq(['gold']+[z_ for z_ in mt if z_!='gold'])
        if c=='jewelry':cl=['black'] if '블랙 골드' in sp.get('소재','') else uq([{'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','silver':'silver','gold':'gold'}[z_] for z_ in mt if z_ in('yg','wg','rg','platinum','silver','gold')]) or cl
        if c=='beauty':cl,mt=[],[]
        n=ehandle(b,r0['h'],r0['col']) if not re.search('[가-힣]',r0['h']) else {'ring':'Ring','bracelet':'Bracelet','necklace':'Necklace','earring':'Earring'}.get(s,s.title())
        if b in('thom-browne','balmain','pomellato','patou','repossi'):n=(n[:88-len(o['st'])]+' '+o['st']).strip()
        E.append(dict(b=b,h=h,k=k,n=n,c=c,s=s,g=g,p=o['p'],spec=sp,mt=mt,cl=cl[:12],rows=o['rows'],st=o['st'],yr=max(r['yr'] for r in o['rows']),av=any(r['av'] for r in o['rows'])))
    return E
NOK=[];REP=[]
COLK={'black':'블랙','white':'화이트','beige':'베이지','brown':'브라운','grey':'그레이','navy':'네이비','blue':'블루','sky':'스카이 블루','red':'레드','burgundy':'버건디','orange':'오렌지','yellow':'옐로','pink':'핑크','purple':'퍼플','green':'그린','khaki':'카키','gold':'골드','rosegold':'로즈 골드','silver':'실버','multi':'멀티컬러','clear':'투명'}
import final_part as FP
def english(b,h,L):
    os.makedirs('.work/lux/sp',exist_ok=True);P=[];X={}
    for x in L:
        t=x['t']
        if re.match(r'(?i)cl[_ ]',t):why[b+' archive entry']+=1;continue
        if b=='rick-owens' and re.search(r'(?i)\bkids?\b',x['body'] or ''):why[b+' kids']+=1;continue
        if x['ty'] in('Look','Product Look') or re.search(r'(?i)\b(kids?|sample|gift card|made to order fee|antique|one of a kind|shirt cuffs|porn|sex|faggots?|penis|nipples?|tits|hardcore|dildi|naked|nude sweat\w*|nude sculpture|anonymous nude)\b',t+' '+x['ty']):why[b+' not an item']+=1;continue
        p=price(b,x)
        if not p:why[b+' price']+=1;continue
        X[x['handle']]=x;n=len(x['opt'])
        def var(v):
            q=v[0].split(' / ');q=q if len(q)==n else ([v[0]]+['']*(n-1))
            return dict(title=v[0],price=v[1],compare_at_price=v[2],available=v[4],sku=v[3],**{f'option{i+1}':z for i,z in enumerate(q)})
        P.append(dict(id=x['handle'],handle=x['handle'],title=t,product_type=x['ty'].split(' > ')[-1] if '>' in x['ty'] else x['ty'],tags=x['tags'] if isinstance(x['tags'],list) else [],body_html=x['body'] or '',vendor='',options=[dict(name=a,values=v) for a,v in x['opt']],variants=[var(v) for v in x['v']],images=[{'src':i} for i in x['im']]))
    f=f'.work/lux/sp/{b}@{h}.json';json.dump({'p':P,'cur':'KRW','h':h},open(f,'w'));mk.bc[b]=set(CAT.values())|{'food'}
    g0=collections.Counter(''.join(p['g']) for p in CUR if p['b']==b).most_common(1);mk.GEND[b]={x['handle']:({'U':'WM'}.get(g0[0][0],g0[0][0]) if g0 else 'WM') for x in L};D,_=mk.one(f);E=[];REP.append(_)
    for e in D:
        if e['b']=='rick-owens':e['t']=re.sub(r'(?i)\brobe\b','Bathrobe',re.sub(r'(?i)\bpull\b','Pullover',e['t']))
    for e in D:
        by=collections.OrderedDict()
        for i in e['items']:i['pr']=price(b,X[i['handle']]);by.setdefault(i['pr'],[]).append(i)
        for pr,I in by.items():
            x0=X[I[0]['handle']];e2=dict(e,items=I,tags=x0['tags'],body=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',(x0['body'] or '').replace('</li>','. </li>').replace('<br',' . <br')))),opt={a.lower():v for a,v in x0['opt']})
            if e2['c']=='food' or b=='ann-demeulemeester' and e2['c']=='home':continue
            sp,mt=P2['spec_of'](e2);sea,yr=season(b,x0['tags'])
            if sea and e2['c'] in('clothing','bag','shoes','acc'):sp['시즌']=sea
            e2['spec'],e2['mt']=sp,mt;FP.exact(e2);sp,mt=e2['spec'],e2['mt']
            cl=uq([z for i in I for z in i['col']]);c,s=e2['c'],e2['s']
            if c in('jewelry','watch'):cl=[z for z in uq({'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','silver':'silver','steel':'silver'}.get(m) for m in mt) if z] or cl
            if 'lace' in mt and c=='shoes':mt=[z for z in mt if z!='lace'];sp['소재']=', '.join(z for z in sp.get('소재','').split(', ') if z!='레이스')
            if c=='beauty':cl,mt=[],[]
            n=FP.cleann(b,e2['t']);k=kname(e2['t'],b,s,'')
            k=re.sub(r"[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'\-]*",lambda m:LN.get(m[0].lower(),m[0]),k)
            k=re.sub(r'\s+',' ',re.sub(r'[∙♡\ufe0f\u4e00-\u9fff\u3040-\u30ff]',' ',k)).strip()
            if not re.search('[가-힣]',k) or len(k)<2:why[b+' name']+=1;continue
            if len(k.split())==1 and len(k)<=6 and names.TYPE.get(s) and re.search(names.TYPE[s][0],k):
                q=re.sub(r' ?[\d.]+%','',sp.get('소재','')).split(', ')[0] or (COLK.get(cl[0],'') if cl else '')
                if q and q not in k:k=f'{q} {k}'
            E.append(dict(b=b,h=h,k=k,n=n,c=c,s=s,g=e2['g'],p=pr,spec=sp,mt=mt[:5],cl=cl[:12],st=I[0]['handle'],yr=yr,av=any(i['av'] for i in I),z=e2.get('z') if c in('shoes','watch') else None,
              sku=X[I[0]['handle']]['v'][0][3] or '',rows=[dict(h=i['handle'],pre=X[i['handle']]['pre'],p=i['pr'],av=i['av'],col=COLK.get(i['col'][0],'') if i['col'] else '',im=X[i['handle']]['im'],sz=sizes(X[i['handle']]),yr=season(b,X[i['handle']]['tags'])[1],pub=X[i['handle']]['pub'][:10],sea='') for i in I]))
    return E
SKK=json.load(open('.work/lux/sk_kinds.json')) if os.path.exists('.work/lux/sk_kinds.json') else {}
OFF=json.load(open('.work/hold/official_prev.json'))
def main():
    PT={};F=[];CAND={};rep=[];PUB={}
    for h,b in SHOP.items():
        f=f'.work/lux/shopkr/{h}.jsonl'
        if not os.path.exists(f):continue
        L=[json.loads(l) for l in open(f)];E=(korean if b in KO else english)(b,h,L);cur='EUR' if b in EUR else 'KRW';new=[];pt=0
        # the old entries of this house: found again by the address of the page
        CD=lambda h_:(re.search(r'(p[a-z]{2}\d{4}-[a-z0-9]{5}-[a-z0-9]{5})',h_.lower()) or [0,''])[1] if b=='pomellato' else ''
        for h_,y in list(BYH[b].items()):
            if CD(h_):BYH[b].setdefault(CD(h_),y)
        for x in L:
            if CD(x['handle']) in BYH[b]:BYH[b][x['handle'].lower()]=BYH[b][CD(x['handle'])]
        for x in L:
            y=BYH[b].get(x['handle'].lower())
            if not y or y['id'] in PT:continue
            p=price(b,x);z={}
            if p and cur=='KRW' and (y.get('fp') or not y.get('p') or abs(p-y['p'])>1) and not (y.get('p') and not .4*y['p']<=p<=2.6*y['p']):z=dict(p=int(p),pAt=AT,pSrc=SRC,np=None,fp=None)
            elif p and cur=='KRW' and y.get('p') and not .4*y['p']<=p<=2.6*y['p']:why[b+' price far from the old one']+=1
            if cur=='KRW':z['src']=f"https://{h}/{x['pre']}products/{quote(x['handle'])}"
            if len(OFF.get(y['id'],[]))<=3 and len(x['im'])>len(OFF.get(y['id'],[])) and y['id'] not in CAND:CAND[y['id']]={'im':[[u.split('?')[0]+'?width={w}',''] for u in x['im'][:7]],'old':1}
            q=sizes(x)
            if q and not all(a[0]=='!' for a in q):z['st']=q
            if z:PT[y['id']]=z;pt+=1
        taken={hd_ for hd_ in BYH[b]}
        for e in E:
            if any(r['h'].lower() in taken for r in e['rows']):
                # other colours of a thing we have
                y=next(BYH[b][r['h'].lower()] for r in e['rows'] if r['h'].lower() in taken);c_=uq((y.get('cl') or [])+e['cl'])[:12]
                if y.get('fx') and c_!=(y.get('cl') or []) and y['c']==e['c']!='jewelry':PT.setdefault(y['id'],{})['cl']=c_
                sp=dict(y.get('spec') or {});add={a:v for a,v in e['spec'].items() if a in('소재','제조','크기','굽','시즌') and a not in sp}
                if add and len(sp)+len(add)<=(6 if y.get('fx') else 5):PT.setdefault(y['id'],{})['spec']={**sp,**add}
                why['had']+=1;continue
            if BYN[b].get(mk.nrm(e['n'])) and b not in KO or nk(e['k']) in NM[b] and b in KO and any(nk(p['k'])==nk(e['k']) and p['c']==e['c'] and p.get('p') and e['p'] and .7<=(e['p']*(1428.57 if cur=='EUR' else 1))/p['p']<=1.4 for p in CUR if p['b']==b):why['same name as one we had']+=1;continue
            new.append(e)
        # what can be bought now and the newest first; no more than its share
        lim=min(CAP.get(b,100),max(60,int(.62*len(E))));Q=collections.defaultdict(list)
        new=[e for e in new if e['p'] and (e['spec'] or e['mt'] or e['cl'])]
        new.sort(key=lambda e:(not e['av'],-e['yr'],-min(3,len(e['rows'][0]['im'])),-len(e['rows'])))
        for e in new:
            if not(b=='fornasetti' and len(Q[e['s']])>=60 or b=='xerjoff' and '샘플' in e['k']):Q[e['s']].append(e)
        got=[]
        while len(got)<lim and any(Q.values()):
            for s in sorted(Q,key=lambda s:-len(Q[s])):
                for _ in range(max(1,round(len(Q[s])/12))):
                    if Q[s] and len(got)<lim:got.append(Q[s].pop(0))
        rep.append((b,len(L),'styles',len(E),'new',len(new),'taken',len(got),'patched',pt));F+=[dict(e,cur=cur) for e in got]
    # one name for several: what it is made of, its colour, its number tell them apart
    def cnt():return collections.Counter((e['b'],nk(e['k'])) for e in F)
    for step in(lambda e:re.sub(r' ?[\d.]+%','',e['spec'].get('소재','')).split(', ')[0],lambda e:e['spec'].get('크기','') if len(e['spec'].get('크기',''))<18 else '',lambda e:COLK.get(e['cl'][0],'') if len(e['cl'])==1 and e['c'] not in('jewelry','watch') else '',lambda e:e['spec'].get('시즌',''),lambda e:'' if e['b']=='faure-le-page' else e['st'].upper() if len(e['st'])<=16 else (re.sub(r'[-_ /]?(O/S|\d{2}|XXS|XS|S|M|L|XL)$','',e.get('sku') or '')[:18])):
        GR=collections.defaultdict(list)
        for e in F:GR[e['b'],nk(e['k'])].append(e)
        for q,l in GR.items():
            old=q[1] in NM[q[0]]
            if len(l)<2 and not old:continue
            zs=[step(e) for e in l]
            if len(set(zs))<2 and not (old and zs[0]):continue
            for e,z in zip(l,zs):
                if z and z not in e['k'] and len(e['k'])+len(z)<=57:e['k']=f"{e['k']} ({z})" if ')' not in e['k'] else f"{e['k'][:-1]}, {z})"
    seen=set();R=[]
    for e in F:
        q=(e['b'],nk(e['k']))
        if q in seen or q[1] in NM[e['b']]:why['name twice']+=1;continue
        seen.add(q);n=e['n'];i=FP.slug(e['b']+'-'+re.sub('(?i)^'+re.escape(e['b'].replace('-',' '))+' ','',n))[:62].strip('-');j=i;z=2
        while j in IDS:j=f'{i[:59].rstrip("-")}-{z}';z+=1
        IDS.add(j);r=e['rows'][0]
        if j in SKK:
            e['s']=SKK[j];e['c']=CATOF.get(e['s']) or CAT.get(e['s']) or e['c']
            if e['c'] in('home',):e['g']=['U']
            e['k']=e['k'].replace('휴미더 버 월넛 여행 소품','휴미더 (버 월넛)')
        it=dict(id=j,b=e['b'],n=n[:90],k=e['k'][:60],c=e['c'],s=e['s'],g=e['g'],fx=1)
        if e['cur']=='KRW':it.update(p=int(e['p']),pAt=AT,pSrc=SRC)
        else:it.update(p=int(round(e['p']*1428.57/1000)*1000),pAt=AT,pSrc='브랜드 공식 온라인 스토어의 유럽 가격',fp=[int(e['p']) if e['p']==int(e['p']) else e['p'],'EUR'])
        for q in('cl','mt'):
            if e[q]:it[q]=e[q]
        sp={a:v for a,v in e['spec'].items() if v and len(v)<=80}
        if sp:it['spec']=sp
        if e.get('z'):it['z']=e['z']
        if not e['av']:it['av']={'s':'out','at':'2026.12'}
        elif r['sz'] and not all(a[0]=='!' for a in r['sz']):it['st']=r['sz']
        pt=next((q for q,rr in FP.PT if re.search(r'(?i)'+rr,n+' '+it['k'])),None)
        if pt and it['c'] in('clothing','bag','shoes','acc','home'):it['pt']=pt
        it['src']=f"https://{e['h']}/{r['pre']}products/{quote(r['h'])}"
        sz_=lambda u:u.split('?')[0]+'?width={w}'
        im=[[sz_(u),''] for u in r['im'][:5]]
        for o in e['rows'][1:6]:
            if o['im']:im.append([sz_(o['im'][0]),o['col'][:16] if re.search('[가-힣]',o['col'] or '') else ''])
        CAND[j]={'im':im[:9],'new':1};R.append(it)
        if '2027' in e['spec'].get('시즌','') and e['av'] and r.get('pub','')>='2026-10-01':PUB[j]=[r['pub'],r['pub']] # of the coming season, put in the shop on this day
    PT={i:z for i,z in PT.items() if z}
    for r in rep:print(*r)
    print(len(R),'new',collections.Counter(x['c'] for x in R),len(PT),'patches',sum('p' in z for z in PT.values()),'prices');print(why.most_common(60));print('no kind',len(NOK),NOK[:25]);print('words',len(MISS),'')
    if '-w' in sys.argv:
        W=collections.defaultdict(list)
        for x in R:
            if 1:
                for w in re.findall(r"[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'’\-]*",x['k']):W[w].append((x['b'],x['k']))
        for w,l in sorted(W.items()):print('W',w,'|',len(l),*l[0])
    if DRY:
        random.seed(int(sys.argv[-1]));bs=[a for a in sys.argv[1:] if a in SHOP.values()]
        for x in random.sample([y for y in R if not bs or y['b'] in bs],60):print(x['b'][:12],'|',x['k'],'|',x['n'][:56],'|',x['s'],x['g'][0],x['p'],x.get('cl'),x.get('mt'),x.get('spec'),x.get('pt',''),'out' if x.get('av') else '',len(CAND[x['id']]['im']))
    else:
        open(OUT+'sk.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in R)+'\n')
        open(OUT+'zzssk.patches.jsonl','w').write(''.join(json.dumps({'id':i,'patch':z},ensure_ascii=False)+'\n' for i,z in PT.items()));json.dump(CAND,open('.work/lux/cand_sk.json','w'),ensure_ascii=False);json.dump(PUB,open('.work/lux/pub_sk.json','w'));print(len(PUB),'of the coming season')
if __name__=='__main__':main()
