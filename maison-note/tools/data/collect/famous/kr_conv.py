# pages of the houses' Korean sites (.work/lux/kr/*.jsonl) -> tools/data/catalog/ko.products.jsonl, zzsko.patches.jsonl, .work/lux/cand_kr.json
import json,re,glob,collections,sys,html
sys.path.insert(0,'.work/probe');import richmap;RICH=richmap.rich()
from urllib.parse import unquote as Q,quote
sys.path[:0]=['.work/lux','.work']
from ksub import ksub,CATOF
from lat import hangul,MISS as LMISS
src=open('.work/lux/chanel_conv.py').read();exec(src[:src.index("# kind: Chanel's own shelf")]) # cols, mats, nz, uq
OUT='tools/data/catalog/';AT='2026.12.23 확인'
CM[:0]=[('로즈 골드','rosegold'),('핑크 골드','rosegold'),('옐로우 골드','gold'),('옐로 골드','gold'),('화이트 골드','silver'),('플래티','silver'),('스털링 실버','silver'),('안개','grey'),('한밤중','navy'),('코냑','brown'),('탄 ','brown'),('초콜릿','brown'),('토프','brown'),('샌드','beige'),('샴페인','beige'),('세이지','green'),('민트','green'),('청록','blue'),('틸','blue'),('인디고','navy'),('씨 블루','blue'),('라벤더','purple'),('바이올렛','purple'),('체리','red'),('루비','red'),('와인','burgundy'),('보르도','burgundy'),('앤트러사이트','grey'),('슬레이트','grey'),('러스트','orange'),('테라코타','orange'),('머스터드','yellow'),('레몬','yellow'),('로즈','pink'),('핑크','pink'),('그라파이트','grey'),('흑색','black'),('백색','white'),('오프화이트','white'),('버터','yellow'),('카라멜','brown'),('토바코','brown'),('버진','')]
MM[:0]=[('나파','lambskin'),('파이톤','exotic'),('악어','exotic'),('앨리게이터','exotic'),('오스트리치','exotic'),('리자드','exotic'),('송아지','calf'),('소가죽','calf'),('양가죽','lambskin'),('면','cotton'),('린넨','cotton'),('포플린','cotton'),('폴리에스터','synthetic'),('폴리에스테르','synthetic'),('폴리아미드','nylon'),('레이온','jersey'),('쿠프로','jersey'),('버진 울','wool'),('메리노','wool'),('가죽','leather'),('스털링 실버','silver'),('실버 925','silver'),('핑크 골드','rg'),('로즈 골드','rg'),('레드 골드','rg'),('벌집','')]
_cols=cols
cols=lambda t:_cols(re.sub('블루종|블루머|그레이니|그레인|골드스미스|레드 골드 도금',' ',t or ''))
H1T={'burberry':lambda s:re.sub(r'\s*(가격 )?₩.*$','',s)}
def compact(x):return re.sub(r'(\s*·\s*)+',' · ',x)
AM=re.compile(r'(?:₩|KRW|원)\s*·?\s*(\d{1,3}(?:,\d{3})+)|(\d{1,3}(?:,\d{3})+)\s*원')
def price(t,h,ldp):
    """the list price: where the page shows a former price next to a reduced one, the former; checked against the page's own data"""
    i=t.find(h[:18]) if h else -1
    A=[]
    for m in re.finditer(re.escape(h[:18]),t) if h else []:
        A=[int((a or b).replace(',','')) for a,b in AM.findall(t[m.end():m.end()+260])]
        if A:break
    A=[a for a in A if a>=10000]
    if ldp and A:
        if not any(abs(a-ldp)<2 for a in A):return ldp if len(set(A))==1 and max(A)<ldp else 0
        return max(a for a in A if a<=ldp*4)
    return ldp or (max(A) if A and len(set(A))<=2 else 0)
nk=lambda t:re.sub(r'[^a-z0-9가-힣]','',t.lower())
CUR=[json.loads(l) for l in open('.work/cur_base.jsonl')];ME={json.loads(l)['id'] for f in glob.glob(OUT+'ko.products.jsonl')+glob.glob('.work/hold/ko_prev.jsonl') for l in open(f) if l.strip()}
CUR=[p for p in CUR if p['id'] not in ME]
tok=lambda k:tuple(sorted(set(re.findall(r'[가-힣A-Za-z0-9.]+',k.lower().replace('플래티늄','플래티넘').replace('옐로우','옐로').replace('핑크 골드','로즈 골드').replace('켄싱턴','켄징턴').replace('시얼링','시어링').replace('투르비옹','투르비용')))-{'링','시계','워치','백','의','에','앤'}))
_W={'and','with','in','the','a','of','for','s'};ent=lambda n:tuple(sorted(set(re.findall(r'[a-z0-9]+',n.lower()))-_W))
TK=collections.defaultdict(list);TE=collections.defaultdict(list)
for p in CUR:TK[p['b'],p['c'],tok(p['k'])].append(p);TE[p['b'],p['c'],ent(p['n'])].append(p)
HV=collections.defaultdict(set);G=collections.defaultdict(collections.Counter);IDS={p['id'] for p in CUR}
for p in CUR:HV[p['b']].add(nk(p['k']));G[p['b']+'/'+p['c']][''.join(p['g'])]+=1
DOM={k:[v.most_common(1)[0][0]] for k,v in G.items() if v and len(v.most_common(1)[0][0])==1 and v.most_common(1)[0][1]>=.85*sum(v.values())}
TYE=json.load(open('.work/lux/type_en.json'))
SMALL={'in','and','with','of','de','la','le','the','for','du','des','et','a','to','on','by','di','da'}
def title(sl):
    w=[x for x in sl.split('-') if x];return ' '.join(x if x in SMALL and i else x.upper() if re.fullmatch(r'(ep|gg|vlogo|xs|xl|bb|mm|pm)',x) else x[:1].upper()+x[1:] for i,x in enumerate(w))
def g_of(b,c,t):
    w=bool(re.search(r'여성|\bwomen|women\'?s|donna|우먼',t,re.I));m=bool(re.search(r'남성|(?<!wo)\bmen\b|(?<!wo)men\'?s|uomo|맨즈',t,re.I))
    if w and m:return['U']
    return['W'] if w else ['M'] if m else None
def size(t):
    m=re.search(r'(?:치수|크기|사이즈|규격|Dimensions?)[^\d·]{0,24}:?\s*(?:W ?)?(\d{1,3}(?:[.,]\d+)?)\s*(?:cm)?\s*[x×X*]\s*(?:H ?)?(\d{1,3}(?:[.,]\d+)?)\s*(?:cm)?(?:\s*[x×X*]\s*(?:D ?)?(\d{1,3}(?:[.,]\d+)?))?\s*cm',t)
    if m:return ' x '.join(z.replace(',','.') for z in m.groups() if z)+'cm'
    a={}
    for k,p in(('가로','가로|너비|폭\\(|길이'),('높이','높이|세로'),('폭','깊이|옆면|두께|밑폭')):
        m=re.search(r'(?:'+p+r')[^\d·]{0,10}(\d{1,3}(?:[.,]\d+)?)\s*cm',t)
        if m:a[k]=m[1].replace(',','.')
    if len(a)==3:return '가로 %s x 높이 %s x 폭 %scm'%(a['가로'],a['높이'],a['폭'])
    return ''
def comp(t):
    m=re.search(r'(?:겉감|혼용률|소재|구성|외부|주 소재|Primary Fabric|메인)\s*[:·]?\s*[:·]?\s*((?:[가-힣A-Za-z ]{1,16}\s?\d{1,3}\s?%|\d{1,3}\s?%\s?[가-힣A-Za-z ]{1,16})(?:\s*[,/]\s*(?:[가-힣A-Za-z ]{1,16}\s?\d{1,3}\s?%|\d{1,3}\s?%\s?[가-힣A-Za-z ]{1,16}))*)',t)
    if not m:return ''
    o=[];EN={'cotton':'코튼','wool':'울','silk':'실크','cashmere':'캐시미어','linen':'리넨','viscose':'비스코스','polyamide':'폴리아미드','polyester':'폴리에스터','nylon':'나일론','virgin wool':'버진 울','mohair':'모헤어','alpaca':'알파카','elastane':'엘라스탄','calfskin':'카프스킨','lambskin':'램스킨','leather':'가죽'}
    for a,p1,p2,b in re.findall(r'(?:([가-힣A-Za-z ]{1,16}?)\s?(\d{1,3})\s?%)|(?:(\d{1,3})\s?%\s?([가-힣A-Za-z ]{1,16}))',m[1]):
        n=(a or b).strip();p=p1 or p2;n=EN.get(re.sub(r'(?i) ?(woven|knit(ted)?|organic|recycled|fabric)$','',n).strip().lower(),n)
        if re.search('[가-힣]',n) and 0<int(p)<=100:o.append(f'{n} {p}%')
    q=sum(int(re.search(r'(\d+)%',x)[1]) for x in o)
    if q>101:return ''
    return ', '.join(o[:4] if q>=95 else [re.sub(r' \d+%$','',x) for x in o[:4]])
KW=[('The legend of the Chinese Zodiac','레전드 오브 더 차이니즈 조디악'),('year of the snake','뱀의 해'),('Eternal flow','이터널 플로우'),('Moonlight slivers','문라이트 슬리버스'),('Trofeo Selection','트로페오 셀렉션'),('Centoventimila','첸토벤티밀라'),('Medusa Biggie','메두사 비기'),('Bright Medusa','브라이트 메두사'),('Medusa','메두사'),('Greca','그레카'),('Tabi','타비'),('Replica','레플리카'),('Four Stitches','포 스티치'),('Chandelier','샹들리에'),('Fussbett','푸스베트'),('Marni','마르니'),('Daisy','데이지'),('Triple Stitch','트리플 스티치'),('Oasi Cashmere','오아시 캐시미어'),('Trofeo','트로페오'),('ETRO','에트로'),('PEGASO','페가소'),('PEAGSO','페가소'),('GLOBE','글로브'),('TROTTER','트로터'),('PAISLEY','페이즐리'),('BIRKENSTOCK BY','버켄스탁 바이'),('VELA','벨라'),('Tiffany Jardin','티파니 자르뎅'),('Tiffany True','티파니 트루'),('Apollo by Tiffany','아폴로 바이 티파니'),('Jean Schlumberger by Tiffany','쟌 슐럼버제 바이 티파니'),('Tiffany','티파니'),('Moncler Altive','몽클레르 알티브'),('Annual Calendar','애뉴얼 캘린더'),('Tribute to traditional symbols','전통 상징에 바치는 헌사'),('Tribute to great civilisations','위대한 문명에 바치는 헌사'),('Broken mirror','브로큰 미러')]
def clean(b,k):
    k=re.sub(r'\\?u([0-9a-f]{4})(?=[가-힣])',lambda m:chr(int(m[1],16)),k).replace(';',' ').replace('HyCeram','하이세람').replace('문 페이즈주얼리','문 페이즈 주얼리');k=', '.join(dict.fromkeys(k.split(', ')))
    for a_,z_ in KW:k=re.sub(r'(?<![A-Za-z])'+a_+r'(?![A-Za-z])',z_,k)
    k=re.sub('[\u200b\u200c\ufeff™®]','',html.unescape(k)).replace(' ',' ');k=k.replace('스웻','스웨트').replace('가죽 벨 ','가죽 벨트 ').replace('Heel-less','힐리스');k=re.sub(r'(\d ?ml)[A-Z][a-z]+$',r'\1',k).replace('울트라, 씬','울트라 씬');k=re.sub(r'\s*,\s*',', ',k).replace('아기 지갑','베이비 월릿');k=re.sub(r'\s+',' ',k).strip(' ,-·')
    if b not in('tiffany','audemars-piguet','vacheron-constantin','chaumet','iwc','montblanc','jaeger-lecoultre','piaget','chopard','panerai'):k=hangul(k,b).strip(' ,-·')
    for p in {'valentino':['발렌티노 가라바니 ','발렌티노 '],'burberry':['버버리 '],'tiffany':[],'versace':['Versace '],'dolce-gabbana':['돌체앤가바나 ']}.get(b,[]):
        if k.startswith(p) and len(k)>len(p)+4 and not re.match(r'(히어로|Her|브릿|가디스)',k[len(p):]):k=k[len(p):]
    return k
VIEW3={};MBP={}
for f_ in glob.glob('.work/lux/views3/*.jsonl'): # the whole gallery of a page, and Montblanc's price, read later than the page itself (views3.py)
    for l in open(f_):
        r_=json.loads(l)
        if r_['gal']:VIEW3[r_['u']]=r_['gal']
        for k_,v_ in (r_.get('info') or {}).items():
            if v_.get('price'):MBP[k_.upper()]=(int(float(v_['price'])),v_.get('col'),bool(v_.get('stock')))
ZUS={} # Zegna: the Korean pages leave the price out, the US pages of the same number have it; the article number in the picture's name must agree
try:
    zr_=lambda t:(re.search(r'/zegna/([A-Z0-9-]+?)-+[A-Z]\?',t) or ['',''])[1].strip('-');zn_=lambda u:(re.search(r'\.(\d{6,})/?$',u) or ['',''])[1]
    KR_={zn_(r_['u']):zr_(str((r_['ld'] or [{}])[0].get('image') or '')) for r_ in map(json.loads,open('.work/lux/kr/zegna.jsonl'))}
    for r_ in map(json.loads,open('.work/lux/zegna_us.jsonl')):
        n_=zn_(r_['u'])
        if r_['p'] and r_['cur']=='USD' and n_ in KR_ and r_['ref'] and KR_[n_]==r_['ref']:ZUS[n_]=r_['p']
except FileNotFoundError:pass
CHU={}
try:
    for l in open('.work/lux/chop_us.jsonl'):
        r_=json.loads(l)
        if r_.get('p') and r_['cur']=='USD':CHU[r_['ref'].upper()]=(r_['p'],r_['cur'])
except FileNotFoundError:pass
def imgs(b,x,p,code):
    G_=x.get('gal') or VIEW3.get(x['u'])
    if G_:return G_[:7]
    im=p.get('image') or [];im=im if isinstance(im,list) else [im];im=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in im];im=[i for i in im if isinstance(i,str) and i.startswith('http')]
    c=re.sub(r'[^a-z0-9]','',code.lower())[:9]
    more=[i for i in x['im'] if len(c)>5 and c in re.sub(r'[^a-z0-9]','',Q(i).lower().split('/')[-1])]
    if b in('panerai','vacheron-constantin','piaget','chopard','montblanc','audemars-piguet','chaumet') or not im:im=im+more
    og=html.unescape(x['og'].get('og:image') or '')
    if not im and og.startswith('http') and not re.search('(?i)logo|default|share|social',og):im=[og]
    o=[];s=set()
    for i in im:
        i=quote(re.split(r'["<>]|\s{2}',html.unescape(i))[0],safe="%:/?&=,;+@!$'()*~#._-");k=re.sub(r'\?.*$','',i)
        if k in s or re.search(r'(?i)\.svg|/logos?[/._-]|favicon|/icons?/|[-_]icon[-_.]|placeholder|noimage|Product-Variation|/Product-',i):continue
        s.add(k);o.append(i)
    return o[:7]
CODE={'tiffany':r'-(\d{8,})\.html','burberry':r'-p(\d{7,})$','valentino':r'-([A-Z0-9]{8,})_[A-Z0-9]+$','moncler':r'-([A-Z0-9]{12,})\.html','maison-margiela':r'-(S[A-Z0-9]{8,})\.html','jaeger-lecoultre':r'-(q[0-9a-z]{6,})$','iwc':r'(iw[a-z]*\d{5,})','piaget':r'-([gG]\d[0-9A-Za-z]{5,})$','chopard':r'/([0-9A-Za-z-]{6,})\.html$','montblanc':r'/(mb\d+)','audemars-piguet':r'/(\d{5}[A-Z]{2}[^/]*)$','vacheron-constantin':r'/([0-9a-z]+-[0-9a-z-]+)\.html$','panerai':r'(pam\d+)','etro':r'-([MWR][A-Z0-9]{9,})\.html$','dolce-gabbana':r'-([A-Z0-9]{10,})\.html$','zegna':r'\.([A-Z0-9-]{8,})/?$','versace':r'/([A-Z0-9_-]{10,})\.html$','jil-sander':r'/(J[A-Z0-9]{8,})\.html$','marni':r'-([A-Z0-9]{12,})\.html$'}
STYLE={'jil-sander':9,'marni':8,'maison-margiela':9,'etro':9,'dolce-gabbana':6,'moncler':11,'versace':14}
why=collections.Counter();O=[];CAND={};KN=collections.Counter()
for f in sorted(glob.glob('.work/lux/kr/*.jsonl')):
    b=f.split('/')[-1][:-6]
    if b in('thom-browne','chaumet') or b not in CODE:continue # English pages: another way
    for l in open(f):
        x=json.loads(l);p=(x['ld'] or [{}])[0];u=x['u'];uq_=Q(u);t=compact(x['x']);m=re.search(CODE[b],uq_);code=(m[1] if m else '').upper()
        def no(w):why[b+' '+w]+=1
        if not code:no('code');continue
        if (b=='burberry' and '아동' in x['bc'] or re.search(r'- 아동',str(p.get('name')))) or '키즈' in x['bc'] or 'MARNI KID' in x['bc']:no('for children');continue
        of=p.get('offers');of=of[0] if isinstance(of,list) and of else of if isinstance(of,dict) else {}
        v=p.get('hasVariant') or [];v=v if isinstance(v,list) else [v]
        if not of and v:z=v[0].get('offers') if isinstance(v[0],dict) else None;of=(z[0] if isinstance(z,list) and z else z) or {}
        try:lp=int(float(of.get('price') or of.get('lowPrice') or 0)) if (of.get('priceCurrency') or 'KRW')=='KRW' else 0
        except (ValueError,TypeError):lp=0
        if not lp and x['og'].get('og:price:currency')=='KRW':
            try:lp=int(float(re.sub(r'[^\d.]','',x['og'].get('og:price:amount') or '0')))
            except ValueError:pass
        h=x['h1'];ldn=p.get('name') if isinstance(p.get('name'),str) else '';mat=nz(re.sub(r'<[^>]+>|•',' ',p.get('material') if isinstance(p.get('material'),str) else ''));col=nz(p.get('color') if isinstance(p.get('color'),str) else '');desc=re.sub(r'<[^>]+>',' · ',html.unescape(str(p.get('description') or '')));bc=[z for z in x['bc'] if z not in(ldn,h)]
        sp={};extra='';w=desc+' · '+t
        if b=='burberry':
            if not ldn:no('a list, not an item');continue
            k=re.sub(r'\s*\(.*$','',re.sub(r'\s*\|.*$','',ldn));k=re.sub(r'\s*-\s*(여성|남성|유니섹스|아동).*$','',k)
        elif b=='tiffany':k=ldn or h
        elif b in('piaget',):
            i=t.find(h);q=t[i+len(h):i+len(h)+140].split(' · ');q=[z for z in q if z.strip()];sub_=q[0] if q else ''
            k=h+(', '+re.sub(r'\s*-\s*',', ',sub_.replace(' 링','').replace(' 시계','')) if sub_ and '₩' not in sub_ and len(sub_)<44 and re.search('골드|다이아|스틸|모델|플래|티타|세라',sub_) else '')
            mm=re.search(r'([^.·]*(?:골드|플래티넘|스틸|티타늄)[^.·]*)',desc);mat=', '.join(dict.fromkeys(re.findall(r'18K [가-힣]+ 골드|플래티넘|스틸|티타늄|다이아몬드|에메랄드|사파이어|루비|말라카이트|터콰이즈|카닐리언|커넬리언|오닉스|자개|라피스 라줄리',desc)))[:60]
        elif b=='chopard':
            i=t.rfind(h+' · ',0,900) if h else -1;q=[z for z in t[i+len(h)+3:i+len(h)+120].split(' · ') if z.strip()] if i>=0 else [];sub_=q[0] if q else ''
            last=x['bc'][-1] if x['bc'] else ''
            if ' - ' in last:sub_=last.split(' - ',1)[1]
            sub_=re.sub(r'윤리적 |에티컬 ','',sub_);sub_=re.sub(r',(?! )',', ',sub_);h2=h;q0=sub_.split(', ')
            if q0[0] in('이어링','네크리스','펜던트','링','브레이슬릿','뱅글','브로치'):h2=h+('' if q0[0] in h else ' '+q0[0]);sub_=', '.join(q0[1:])
            k=h2+(', '+sub_ if re.search('골드|스틸|mm|다이아|티타|가죽|실크',sub_) and len(sub_)<46 else '');mat=', '.join(z for z in re.split(r', ',sub_) if re.search('골드|스틸|티타|세라|플래티|다이아|루비|에메|사파|실크|가죽',z) and z!='오토매틱')
            mm=re.search(r'(\d{2}(?:[.,]\d)?) ?mm',sub_);extra=mm[1].replace(',','.') if mm else ''
        elif b=='panerai':
            k=h;mm=re.search(re.escape(h)+r' · (\d\d(?:[.,]\d+)?) ?mm · ,? ?·? ?([가-힣A-Za-z™ -]{2,24})',t);extra=mm[1].replace(',','.') if mm else '';mat=mm[2].strip() if mm else ''
            k=k.replace('Luminor','루미노르').replace('Radiomir','라디오미르').replace('Submersible','섭머저블').replace('Luminor Due','루미노르 두에')
            wr=re.search(r'\(~?(\d+)(?:\.0)? met',t)
            if wr:sp['방수']=wr[1]+'m'
        elif b=='montblanc':k=re.sub(r'^MB\d+-\s*','',html.unescape(x['og'].get('og:title') or ''))
        elif b=='audemars-piguet':
            i=t.find('참조 번호');q=[z for z in t[max(0,i-160):i].split(' · ') if z.strip()];k=(q[-3]+' '+q[-1]) if len(q)>2 and q[-3]!=q[-1] else (q[-1] if q else ldn);k=k.replace(' 바이 오데마 피게','')
            if re.search(r'유니크 피스|Unique Piece|경매|원 드롭',w):no('unique piece');continue
        elif b=='vacheron-constantin':
            mm=re.match(r'(.*?)\s*[0-9A-Z]{4,}/[0-9A-Z-]+\s*(?:([\d.x ]+)\s*mm)?\s*(.*)$',h);k=(mm[1] if mm else h)
            if mm:extra=(mm[2] or '').strip();mat=mm[3].strip()
            for a,z in(('Overseas','오버시즈'),('Historiques','히스토릭'),('Traditionnelle','트래디셔널'),('Fiftysix','피프티식스'),('Patrimony','패트리모니'),('Égérie','에제리'),("Métiers d'Art",'메티에 다르'),('Heures Créatives','외르 크레아티브'),('Heure Romantique','외르 로맨티크')):k=k.replace(a,z)
        else:k=h or ldn
        k=clean(b,re.sub(r'\((?=[A-Za-z][a-zé]+\))[^)]*\)','',k) if b=='chopard' else k).strip(' .')
        if '©' in k or len(k)<3:no('no name');continue
        if b in('jaeger-lecoultre','iwc','audemars-piguet','vacheron-constantin','panerai'):c='watch'
        else:c=None
        if not re.search('[가-힣]',k):no('name not korean');continue
        s=ksub(k,bc,c if c else ('watch' if b in('piaget','chopard') and re.search('/watch',uq_) else 'jewelry' if b in('piaget','chopard') and re.search('/(jewelry|bracelet|pendant|ring|earring|necklace|bangle|brooch)',uq_) else None))
        if b=='tiffany':
            z=re.search(r'/(jewelry|watches|accessories|fragrance|home-accessories|engagement|love-engagement)/',uq_)[1];s=ksub(k,bc,{'jewelry':'jewelry','engagement':'jewelry','love-engagement':'jewelry','watches':'watch','home-accessories':'any','accessories':'any','fragrance':'beauty'}.get(z,None))
        if b=='montblanc':s=None if re.search('리필|교체|컨버터|지우개|케이블|백지|개입|하드쉘|심,',k) else ksub(k,bc,'any')
        if s and re.search('광택용|교체용|체인 스트랩$|향수 케이스|백 핸들$',k):no('a part');continue
        if not s:no('kind');NS.append((b,k,bc)) if (NS:=globals().setdefault('NS',[])) is not None else 0;continue
        c=CATOF[s];pr=price(t,h,lp) or RICH.get(b,{}).get(richmap.nr(code),0)
        if not pr and b in('jil-sander','versace','maison-margiela','dolce-gabbana','moncler','marni','etro') and h: # the former price stands beside the reduced one, or in the page's own data
            al_={int(float(z)) for z in re.findall(r'"price": "?(\d+(?:\.\d+)?)"?',json.dumps(x['ld']))};nr_=[]
            for m_ in re.finditer(re.escape(h[:18]),t):
                nr_=[int((z or y).replace(',','')) for z,y in AM.findall(t[m_.end():m_.end()+260])][:2]
                if nr_:break
            if nr_ and lp and lp<=max(nr_)<=lp*4 and (max(nr_) in al_ or lp in nr_) and max(nr_)>lp:pr=max(nr_);why['price before a reduction']+=1
        if b in('maison-margiela','dolce-gabbana','jil-sander','moncler','versace') and pr%5000:pr=0;why['odd price']+=1
        if b=='valentino' and pr%10000:pr=0;why['valentino price of a reduction']+=1 # its list prices are round; the page shows only the reduced one
        # what it is made of
        if b=='jaeger-lecoultre':mat=', '.join(z for a_,z in(('stainless-steel','스틸'),('pink-gold','핑크 골드'),('white-gold','화이트 골드'),('yellow-gold','옐로 골드'),('titanium','티타늄'),('platinum','플래티넘'),('ceramic','세라믹'),('diamonds','다이아몬드')) if a_ in uq_)
        if b=='panerai' and int(re.sub(r'\D','',code) or 0)<600:no('old reference');continue
        cp=comp(w) if c in('clothing','acc','bag','shoes','home') else ''
        if b=='burberry' and mat: # its data field sometimes names the trim only; the first sentence says what the piece is made of
            F1={'cotton':'면|코튼|개버딘|포플린|저지|플란넬|데님|피케|캔버스','wool':'울|메리노|트위드|플란넬|램스울','cashmere':'캐시미어','silk':'실크','nylon':'나일론|폴리아미드','leather':'가죽|레더|스웨이드|스킨|시어링'};s1=desc.split('.')[0]
            f1={q for q,r in F1.items() if re.search('(?:'+r+')[가-힣 ]{0,8} 소재의',s1)};a1={q for q,r in F1.items() if re.search(r,mat)}
            if 'cashmere' in uq_ and '캐시미어' in s1 and '캐시미어' not in mat:mat='모달, 캐시미어' if '모달' in s1 else '캐시미어'
            elif f1 and a1 and not f1&a1 and '안감' not in s1:mat='';mm=re.search(r'((?:신축성 있는 |얇은 경량 )?(나일론|코튼|면|울|캐시미어|실크)) 소재의',s1);cp=mm[2] if mm else ''
        if b=='moncler' and mat:mm=re.search(r'외부:\s*([^;]+)',mat);cp=re.sub(r'\s*/\s*나일론','',mm[1].strip()).replace('폴리아미드','나일론') if mm else cp;mat=''
        if b=='moncler':
            z=re.search(r'Colour: ([^·]{2,20}) ·',t);col=z[1].strip() if z else col
        if cp and c in('clothing','acc','bag','shoes'): # the first composition on a page can be the lining's or the filling's: it has to agree with the name
            FM={'코튼|면(?= )|데님|포플린|개버딘':'코튼|면|데님|울','실크':'실크|견','울(?!트)|모헤어|플란넬':'울|모|캐시미어|알파카','캐시미어':'캐시미어|울','나일론':'나일론|폴리아','리넨|린넨':'리넨|린넨|마','(?<!인조 )(가죽|레더|나파|스웨이드|카프스킨|램스킨)':'가죽|스킨|레더|스웨이드|소|양|염소|하이드|카우','벨벳':''}
            nf=[v for q,v in FM.items() if re.search(q,re.sub('(트리밍|디테일|장식|패치|칼라|안감|트림).*$|^.*(트리밍|디테일|장식|패치|칼라|트림) ','',k)) and v]
            if nf and not any(re.search(v,cp) for v in nf):why['composition of another part']+=1;cp=''
        cp=re.sub('(^|, )암소(?= )',r'\1소가죽',cp)
        if cp:sp['소재']=re.sub(r'(?<=[가-힣])\s*(\d+)\s?%',r' \1%',cp)
        elif mat and len(mat)<=60 and re.search('[가-힣]',mat):sp['소재']=mat
        elif c in('bag','shoes','acc','clothing'):
            q=re.findall(r'(그레인 카프스킨|그레이니 카프스킨|브러시드 카프스킨|카프스킨|송아지 가죽|나파 가죽|나파 레더|램스킨|양가죽|스웨이드|페이턴트 가죽|페이턴트 레더|나일론|캔버스|데님|캐시미어|실크 트윌|실크|울|코튼|리넨|라피아|자카드|시어링|트위드|벨벳|새틴|가죽|레더)(?![가-힣]*(?:안감| 안감))',k)
            if q:sp['소재']=q[0]
        if re.search('인조 (가죽|레더)|비건 레더|에코 레더',k):sp['소재']='인조 가죽'
        if c=='watch' and '소재' in sp and extra:sp['케이스']=f"{sp.pop('소재')} {extra}mm"
        elif c=='watch' and extra:sp['케이스']=extra+'mm'
        if c=='watch':
            mm=(re.search(r'(\d{2}(?:[.,]\d{1,2})?)\s?mm',k) or re.search(r'(?:직경|지름|케이스)[^\d·]{0,14}(\d{2}(?:[.,]\d{1,2})?)\s?mm|(\d{2}(?:[.,]\d{1,2})?)\s?mm\s?(?:케이스|직경)',desc)) if '케이스' not in sp else None
            if mm and not 18<=float((mm[1] or mm[2]).replace(',','.'))<=60:mm=None
            if mm:sp['케이스']=(sp.pop('소재','')+' '+(mm[1] or mm[2]).replace(',','.')+'mm').strip()
            mm=re.search(r'(오토매틱|셀프 ?와인딩|핸드 ?와인딩|매뉴얼|수동|쿼츠)',k+' '+desc+' '+x['og'].get('og:title',''))
            if mm:sp['무브먼트']={'오':'자동','셀':'자동','핸':'수동','매':'수동','수':'수동','쿼':'쿼츠'}[mm[1][0]]
        if c in('bag','acc','home','clothing') and s not in('sunglasses','glasses') and c!='clothing':
            z=size(w)
            if z:sp['크기']=z
        if c=='shoes':
            mm=re.search(r'(?:굽|힐)[^\d·]{0,8}(\d{1,3}(?:[.,]\d)?)\s?(mm|cm)|(\d{2,3})\s?mm',w[:900]+' '+k)
            if mm:
                val=float((mm[1] or mm[3]).replace(',','.'))/(10 if (mm[2] or 'mm')=='mm' else 1)
                if .5<=val<=17 and re.search('굽|힐|펌프|샌들|뮬|슬링',w[:900]+k):sp['굽']=('%.1f'%val).rstrip('0').rstrip('.')+'cm'
        mm=re.search(r'(?:제조국|생산지|원산지)\s*:?\s*·?\s*(이탈리아|프랑스|스페인|포르투갈|영국|일본|루마니아|튀르키예|중국|스위스|독일)|(이탈리아|프랑스|스페인|포르투갈) ?(?:제조|생산|에서 제작)|Made in (Italy|France|Spain|Portugal|Japan)',w)
        if mm and len(sp)<5:sp['제조']=mm[1] or mm[2] or {'Italy':'이탈리아','France':'프랑스','Spain':'스페인','Portugal':'포르투갈','Japan':'일본'}[mm[3]]
        if c=='watch' and '사파이어' in sp.get('소재','') and '사파이어' not in k:sp['소재']=', '.join(z for z in sp['소재'].split(', ') if z!='사파이어')
        if c in('jewelry','watch') and '케이스' not in sp and not re.search('골드|플래티|스틸|실버|티타늄|세라믹|플래늄',sp.get('소재','')):
            z=re.search(r'(화이트|로즈|핑크|옐로우?|레드) 골드|플래티[늄넘]|스틸|티타늄|세라믹|스털링 실버',k)
            if z:sp['소재']=', '.join([z[0]]+[y for y in sp.get('소재','').split(', ') if y])
        if sp.get('소재'):
            sp['소재']=re.sub(r'(^|, )원모',r'\1울',sp['소재']).replace(', 기능성','').replace('기능성, ','');sp['소재']={'본':'본차이나','기능성':''}.get(sp['소재'],sp['소재'])
            if b=='tiffany' and re.search('실버 플레이트|실버 도금',k):sp['소재']='브라스, 실버 도금' if '브라스' in k else '실버 도금'
        if not sp.get('소재'):sp.pop('소재',None)
        mt=mats(sp.get('소재','')+(', '+sp['케이스'] if c=='watch' and '케이스' in sp else ''))
        if c=='jewelry' or b=='tiffany':
            if '다이아' in k and 'diamond' not in mt and c=='jewelry':mt=(mt+['diamond'])[:5]
            for a_,z_ in(('진주','pearl'),('사파이어|에메랄드|루비|토파즈|탄자나이트|말라카이트|터콰이즈|커넬리언|카닐리언|라피스|가넷|아쿠아마린|차보라이트|스피넬|페리도트|자수정','gem'),('오닉스|자개|마더 오브 펄','mop')):
                if re.search(a_,k+' '+sp.get('소재','')) and z_ not in mt and c=='jewelry':mt=(mt+[z_])[:5]
            if re.search('실버',k) and '소재' not in sp:sp['소재']='스털링 실버';mt=['silver']
        mt=[z for z in mt if z and not(z=='metal' and c in('jewelry','watch'))]
        if '캐시미어' in k and 'cashmere' not in mt and c in('clothing','acc') and '%' not in sp.get('소재',''):mt=uq(mt+['cashmere']);sp['소재']=', '.join(uq([y for y in sp.get('소재','').split(', ') if y]+['캐시미어']))
        if c=='beauty':mt=[];sp.pop('소재',None)
        if not col:
            if c=='jewelry':col=sp.get('소재','')
            elif b in('valentino','marni','etro','versace','moncler'):
                i=t.find(h);z=re.search(r'(?:₩|KRW) ?[\d,]+(?: ·[^·]{0,30}(?:₩|KRW)? ?[\d,]*)*? · (?:색상: · |Colour: |색 · )?([가-힣A-Za-z+/ -]{2,24}) · (?:사이즈|색상|Label|크기)',t[i:i+420]) if h else None
                col=z[1] if z else ''
        if b in('marni','zegna') and cols(k):col=k if b=='marni' else col or k
        cl=uq([z for z in cols(col or '') if z]) or uq([z for z in cols(k) if z and c in('clothing','bag','shoes','acc')])
        if c in('watch','beauty','home'):cl=[z for z in cl if c=='home'] if c!='watch' else ([z for z in cols(col) if z] if col else [])
        if c=='jewelry':cl=[{'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','silver':'silver','steel':'silver','gold':'gold'}[z] for z in mt if z in('yg','wg','rg','platinum','silver','steel','gold')];cl=uq(cl)
        g=['U'] if c in('home',) else g_of(b,c,' '.join(bc)+' '+(ldn if b=='burberry' else '')+' '+uq_.split('/')[-2 if uq_.endswith('/') else -1]+' '+'/'.join(uq_.split('/')[4:-1])+' '+x['og'].get('og:title','')+' '+(desc[:120] if c=='watch' else '')) or (['W'] if b=='jaeger-lecoultre' and '랑데부' in k else None) or DOM.get(b+'/'+c) or ['U']
        sl=uq_.rstrip('/').split('/')[-1];sl=re.sub(r'\.html$','',sl);en=''
        if b in('tiffany','burberry','valentino','moncler','iwc','jaeger-lecoultre','piaget','montblanc'):
            en=re.sub(r'(?i)-?'+re.escape(code if b!='valentino' else code)+r'.*$','',sl);en=re.sub(r'^product-','',en);en=re.sub(r'(?i)^(mb\d+|iw\w+)-','',sl) if b in('montblanc','iwc') else en;en=re.sub(r'-p$','',en);en=re.sub(r'^valentino-garavani-','',en) if b=='valentino' else en
        if b=='tiffany':
            QM=[('yellow-gold','옐로'),('rose-gold','로즈 골드'),('white-gold','화이트 골드'),('platinum','플래티'),('sterling-silver','실버')];own=[a for a,z in QM if z in k];ina=[a for a,z in QM if a in en]
            if len(own)==1 and len(ina)==1 and own!=ina:en=re.sub(r'-?(18k-)?'+ina[0],'',en).strip('-') # the address names the metal of another version
        if b=='tiffany':en=re.sub(r'^no-designer-','',re.sub(r'^picasso-','paloma-picasso-',re.sub(r'^ep-','elsa-peretti-',en)))
        n=(title(en)[:90-len(code)-1]+' '+code) if en and re.search('[a-z]{3}',en) else (TYE.get(s,'Item')+' '+code)
        n=re.sub(r'\s+',' ',n)[:90]
        O.append(dict(b=b,n=n,k=k,c=c,s=s,g=g,p=pr,cl=cl[:12],mt=mt,spec={q:z for q,z in sp.items() if z and len(z)<=80},src=u,code=code,st=code[:STYLE[b]] if b in STYLE else code,im=imgs(b,x,p,code if b not in('moncler','etro') else code[:9]),col=col,sale=1 if '할인' in t[:0] else 0))
for o in O: # Montblanc's price comes with its product data, Chopard's stands on the US page only
    if o['b']=='montblanc' and o['code'].upper() in MBP:
        o['p']=MBP[o['code'].upper()][0]
        if not o['cl'] and MBP[o['code'].upper()][1]:o['cl']=[z for z in cols(MBP[o['code'].upper()][1]) if z][:1]
    if o['b']=='zegna' and not o['p'] and o['code'] in ZUS:
        q_=ZUS[o['code']];o['p']=int(round(q_*1333.33/1000)*1000);o['fp']=[int(q_) if q_==int(q_) else q_,'USD'];o['ps']='브랜드 공식 온라인 스토어의 미국 가격'
    if o['b']=='chopard' and not o['p'] and o['code'].upper() in CHU:
        q_,c_=CHU[o['code'].upper()];o['p']=int(round(q_*{'USD':1333.33,'GBP':1703.58}[c_]/1000)*1000);o['fp']=[int(q_) if q_==int(q_) else q_,c_];o['ps']='브랜드 공식 온라인 스토어의 미국 가격'
import kr_en
import kr_more
import kr_open
for o in O:o['k']=re.sub(r' 드$',' 드레스',o['k'])
O+=kr_more.rows(comp,mats,cols,size,compact,uq);print(dict(kr_more.why),len(kr_more.NOK))
O+=kr_open.rows(comp,mats,cols,size,compact,uq);print(dict(kr_open.why),len(kr_open.NOK),kr_open.NOK[:20])
AST={'망트 라 졸리':'Mantes-la-Jolie','사오토메 인센스':'Saotome Incense','앙페라투아르':'Impératoire','오랑쥬 아메르':'Orange Amère','핸드 크림':'Hand Cream','바디 앤 핸드 솝':'Body & Hand Soap','바디 앤 핸드 크림':'Body & Hand Cream'}
for o in O: # what Frédéric Malle's Korean shop lists under its category 42 are the pieces of Astier de Villatte
    if o['b']=='golden-goose':o['n']=re.sub(r'^(Ski|Ankle) (?=GWF)','Sneakers ',o['n']);o['k']=re.sub('^앵클 시그니처(?=레오파드)','시그니처 ',o['k']);o['s']='sneakers' if o['n'].startswith('Sneakers GWF') else o['s']
    if o['b']=='frederic-malle' and '/category/42/' in o['src']:
        o['b'],o['ps']='astier-de-villatte','프레데릭 말 한국 온라인몰의 가격'
        if re.search('[가-힣]',o['n']):
            for a_,b_ in sorted(AST.items(),key=lambda x:-len(x[0])):o['n']=o['n'].replace(a_,b_)
        if 'Blanket in Love' in o['n']:o['k']='그레이스 코딩턴 머그 "블랭킷 인 러브"'
        if 'Year of the Snake' in o['n']:o['k']='뱀의 해 컵'
        o['k']=o['k'].replace("블랭킷 and Jimi's 브레이크",'블랭킷 & 지미의 브레이크').replace('라이트 프로파일','오른쪽 옆얼굴').replace('레프트 프로파일','왼쪽 옆얼굴').replace('세레나 Vu 컵 - 라이트','세레나 뷔 컵 오른쪽').replace('세레나 Vu 컵 - 레프트','세레나 뷔 컵 왼쪽').replace(' 화병 -',' 화병, ').replace('Instabreak','인스타브레이크')
O+=[o for o in list(kr_en.tb())+list(kr_en.chaumet()) if not isinstance(o,tuple)] # the two houses with English pages
# colours of one style are one item
GR=collections.OrderedDict()
for o in O:GR.setdefault((o['b'],o['st'],o['k'] if o['b'] not in('jil-sander','marni','maison-margiela') else ''),[]).append(o)
R=[];KU=collections.Counter();CNM={'한밤중':'미드나이트 블루','하늘색':'스카이 블루','자석':'마그넷','북극해':'아크틱','도자기':'포슬린','안개':'미스트','장미':'로즈','달걀 껍질':'에그셸','푸른 안개':'블루 포그','산호':'코랄','어두운 그늘 사진':'','중간 그늘 사진':'','차가운 그늘 사진':'','화산 유리':'옵시디언','여러 가지 빛깔의':'멀티컬러','모래':'샌드','노랑':'옐로','짙은 녹색':'다크 그린','짙은 회색':'다크 그레이','다크 푸른':'다크 블루','운석':'메테오라이트','자연':'내추럴','생강':'진저','희미한 라일락':'페일 라일락','코르도반 빨간색':'코르도반 레드','무연탄':'앤트러사이트','옅은 노란색':'라이트 옐로','흑백':'블랙/화이트','어두운 파란색':'다크 블루','용암석':'라바 스톤','검은':'블랙','검은색':'블랙','하얀':'화이트','흰색':'화이트','밤':'나이트 블루','회색':'그레이','빨간':'레드','빨간색':'레드','파란':'블루','파란색':'블루','갈색':'브라운','초록':'그린','초록색':'그린','노란':'옐로','노란색':'옐로'}
for o in O:o['col']=CNM.get(o['col'].strip(),o['col']);o['cl']=o['cl'] or (uq([z for z in cols(o['col']) if z]) if o['c'] in('clothing','bag','shoes','acc') else [])
for k_,l in GR.items():
    P={o['p'] for o in l if o['p']}
    if P and l[0]['p']!=min(P):l.sort(key=lambda o:o['p']!=min(P)) # price, page, facts and pictures all come from one version
    a=l[0]
    it=dict(id='',b=a['b'],n=a['n'],k=a['k'][:60],c=a['c'],s=a['s'],g=a['g'],fx=1)
    if P:
        it.update(p=min(P),pAt=AT,pSrc=a.get('ps') or '브랜드 공식 한국 사이트 가격')
        if a.get('fp'):it['fp']=a['fp']
    if a.get('av'):it['av']={'s':'out','at':'2026.12'}
    if P:pass
    else:it.update(p=0,np=max(o.get('np',1) or 1 for o in l))
    if a.get('end'):it.update(end=1,np=1,p=0)
    it.update(cl=uq([c for o in l for c in o['cl']])[:12],mt=a['mt'],spec=a['spec'],src=quote(a['src'],safe=":/?&=%,;+@!$()*~#-._"));it['_c']=a['code'];it['_st']=a['st'];it['_col']=a['col'] if a['b']!='marni' else '';it['_im']=[[u,''] for u in a['im']]+[[o['im'][0],o['col'][:16] if re.search('[가-힣]',o['col']) else ''] for o in l[1:] if o['im']]
    R.append(it)
# a piece we already have (same house, same name, same kind of thing) gets the Korean price, colours and pictures instead of a second entry
OFFN=json.load(open('.work/hold/official_prev.json'))
FASH={'burberry','valentino','moncler','jil-sander','versace','thom-browne','etro','maison-margiela','marni','dolce-gabbana','zegna','chloe','alaia','max-mara','acne-studios','stella-mccartney','golden-goose','baccarat','a-lange-soehne','roger-dubuis','loewe'};PT={};RM=[]
# the same number in the address of an entry we had: that is the same piece, whatever it is called
BYC=collections.defaultdict(dict);CODES={**kr_more.CODE,**kr_open.CODE};STYS={**kr_more.STY,**kr_open.STY};FASH|=set(kr_open.CODE)
for y in CUR:
    if y['b'] in CODES:
        m=re.search(CODES[y['b']].replace('$',r'(?:\?.*)?$'),Q(y.get('src') or ''))
        if m:c_=m[1].upper();BYC[y['b']].setdefault(STYS[y['b']](c_) if y['b'] in STYS else c_,y)
        m=re.search(r'(\d{3})[.-](\d{3})\b',y['n']+' '+y['k']) if y['b']=='a-lange-soehne' else re.search(r'(RDDB[A-Z0-9]+)',y['n'].upper()) if y['b']=='roger-dubuis' else None
        if m:BYC[y['b']].setdefault('-'.join(m.groups()),y)
def art(b,u): # the house's article number in an address
    r=CODES.get(b) or CODE.get(b);m=r and re.search(r.replace('$',r'(?:\?.*)?$'),Q(u or ''),re.I);return m[1].upper() if m else ''
def sty(b,c):return STYS[b](c) if b in STYS else c[:STYLE[b]] if b in STYLE else c
def other(y,x): # both carry a number and it is not the same model: another piece, whatever it is called
    c=art(y['b'],y.get('src'));return bool(c and x['_c'] and sty(y['b'],c)!=sty(x['b'],x['_c'].upper()))
NOTSAME=collections.Counter()
for x in R:
    if x['b']=='golden-goose' and re.match(r'G[WMU]F\d',str(x.get('_c') or '').upper()) and x['c']!='shoes':x['c'],x['s']='shoes','sneakers' # a sneaker with studs is no earring
    if x['b'] not in FASH or x['c'] in('beauty',):continue
    same=BYC[x['b']].get(x['_st']) if x['b'] in BYC else None
    q=([same] if same and (same['c']==x['c'] or {same['c'],x['c']}<={'bag','acc'}) else [])+TK.get((x['b'],x['c'],tok(x['k'])),[])+(TE.get((x['b'],x['c'],ent(x['n'].rsplit(' ',1)[0])),[]) if x['b'] in('burberry','valentino','moncler') else [])
    q=[y for y in q if y is same or y['s']==x['s'] or tok(y['k'])==tok(x['k'])]
    n_=len(q);q=[y for y in q if y is same or not other(y,x)];NOTSAME[x['b']]+=n_-len(q)
    if not q:continue
    y=q[0];won='한국' in (y.get('pSrc') or '') or '공식 홈페이지(' in (y.get('pSrc') or '');a,b_=y.get('p') or 0,x.get('p') or 0
    if y is not same and a and b_ and (abs(a-b_)>.12*a if won else not .5*b_<=a<=1.7*b_):continue # another piece under the same name
    z=PT.setdefault(y['id'],{});RM.append(x)
    if b_ and not won and 'p' not in z:z.update(p=b_,pAt=AT,pSrc=x['pSrc'],np=None,fp=x.get('fp'));z['src']=x['src']
    c_=uq((z.get('cl') or y.get('cl') or [])+x['cl'])[:12]
    if c_!=(y.get('cl') or []) and (y.get('fx') or len(c_)<=6):z['cl']=c_
    sp_=dict(y.get('spec') or {});new_={k:v for k,v in x['spec'].items() if k not in sp_ and k in('소재','크기','제조','굽') and not(k=='제조' and '생산' in sp_)}
    if new_ and len(sp_)+len(new_)<=(6 if y.get('fx') else 5) and 'spec' not in z:z['spec']={**sp_,**new_}
    if y['b']=='breguet':pass
    if y['b']=='a-lange-soehne' and x.get('end') and not y.get('end') and not y.get('p'):z.update(end=1)
    if x.get('np')==2 and not y.get('p') and y.get('np')!=2 and not x.get('end'):z['np']=2
    if x['_im'] and y['id'] not in CAND and (not y.get('ph') or len(OFFN.get(y['id'],[]))<min(3,len(x['_im']))):CAND[y['id']]={'im':x['_im'][:8],**({'new':0} if not y.get('ph') else {'old':1})}
R=[x for x in R if not any(x is r for r in RM)]
R=[x for x in R if not(x['b']=='loewe' and x.get('np'))] # neither price nor picture can be had from its site: a name alone helps nobody
PT={i:z for i,z in PT.items() if z}
try:OLD={json.loads(l)['id']:json.loads(l)['patch'] for l in open(OUT+'zzsko.patches.jsonl')} # what an earlier run found stays: the items now carry it already
except FileNotFoundError:OLD={}
PT={i:{**OLD.get(i,{}),**PT.get(i,{})} for i in {**OLD,**PT}};OWN_={y['id'] for y in CUR if not y.get('fx')}
ID0={y['id'] for y in CUR};PT={i:z for i,z in PT.items() if i in ID0}
for i,z in PT.items():
    if i in OWN_ and len(z.get('cl') or [])>6:z.pop('cl')
0;print(len(RM),'merged into',len(PT),'items we had')
# one name for several items of a house: metal, colour, size, then the model number tell them apart
print('same name, another number',dict(NOTSAME))
def dup():return collections.Counter((x['b'],nk(x['k'])) for x in R)
for step in(lambda x:x['spec'].get('소재','').split(',')[0] if x['c'] in('jewelry','watch') else '',lambda x:x['_col'] if x['c'] not in('jewelry','watch') and re.search('[가-힣]',x['_col']) and len(x['_col'])<14 else '',lambda x:x['spec'].get('케이스','') if x['c']=='watch' else x['spec'].get('크기','') if len(x['spec'].get('크기',''))<16 else '',lambda x:x['_c']):
    D=dup()
    for x in R:
        kk=nk(x['k'])
        if D[(x['b'],kk)]>1 or kk in HV[x['b']] or (x['b'],x['c'],tok(x['k'])) in TK:
            z=step(x)
            if z and re.search('골드|스틸|플래티',z) and re.sub(r'^18(K|캐럿) ','',z).replace('로즈','핑크') in x['k'].replace('로즈','핑크'):continue
            if z and z not in x['k'] and len(x['k'])+len(z)<=57:x['k']=f"{x['k']} ({z})" if ')' not in x['k'] else f"{x['k'][:-1]}, {z})"
D=dup()
for x in R:
    if D[x['b'],nk(x['k'])]>1 or nk(x['k']) in HV[x['b']]:kk_=re.sub(r' \([^()]*\)$','',x['k']);x['k']=(kk_ if len(kk_)<=56-len(x['_c']) else re.sub(r'[ ,][^ ,]*$','',kk_[:56-len(x['_c'])])).rstrip(' ,')+f" ({x['_c']})"
slug=lambda s:re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',s.lower())).strip('-')
import os;from cls import CAT as CATK
KKD=json.load(open('.work/lux/ko_kinds.json')) if os.path.exists('.work/lux/ko_kinds.json') else {}
F=[]
for x in R:
    im=x.pop('_im');x.pop('_st',None);x.pop('_c');x.pop('_col');i=slug(x['b']+'-'+x['n'])[:64].strip('-');z=2;j=i
    if x['c']=='beauty':x.pop('mt',None);x['cl']=[]
    for q in('cl','mt','spec'):
        if not x.get(q):x.pop(q,None)
    if x.get('np') and not x.get('spec') and not x.get('mt'):why[x['b']+' nothing but a name']+=1;continue
    while j in IDS:j=f'{i[:61].rstrip(chr(45))}-{z}';z+=1
    if x['s']=='shearling' and re.search('퍼퍼|푸퍼|패딩|다운 ',x['k']):x['s']='down'
    x['id']=j;IDS.add(j);F.append(x)
    if j in KKD and CATOF.get(KKD[j]) or j in KKD and KKD[j] in CATK:x['s']=KKD[j];x['c']=CATOF.get(KKD[j]) or CATK[KKD[j]]
    if im:CAND[j]={'im':im[:8],'new':1}
KEEP012={json.loads(l)['id'] for l in open('.work/hold/ko_012.jsonl')};NPC=collections.Counter();NPMAX={'qeelin':40,'glashuette-original':45,'zegna':60,'a-lange-soehne':90,'girard-perregaux':10} # a new item whose price nobody can see helps little: a few models of each house at most
for x in F: # the sex the name gives, and cashmere where the name says it
    if re.search(r"\bMen[’']?s\b",x['n']) and not re.search('(?i)women',x['n']):x['g']=['M']
    elif re.search(r"(?i)\bwomen[’']?s\b",x['n']) and not re.search(r"\bMen[’']?s\b",x['n']):x['g']=['W']
    if re.search('(?i)cashmere|cachemire',x['n']) and x['c'] in('clothing','acc') and x.get('mt') and 'cashmere' not in x['mt'] and not re.search('(?i)leather|suede|calf',x['n']):
        x['mt']=x['mt']+['cashmere'];q=x.get('spec',{}).get('소재','')
        if q and '%' not in q and '캐시미어' not in q:x['spec']['소재']=q+', 캐시미어'
G_=[];import kword;PET=kword.PET
for x in F:
    if PET.search(x['k']):why['for a dog']+=1;CAND.pop(x['id'],None);continue
    if x.get('np') and x['id'] not in KEEP012:
        NPC[x['b']]+=1
        if NPC[x['b']]>NPMAX.get(x['b'],0):why[x['b']+' new, no price']+=1;CAND.pop(x['id'],None);continue
    G_.append(x)
F=G_
print(len(F),'items',sum(1 for x in F if not x.get('np')),'with price',len(CAND),'with pictures',collections.Counter(x['b'] for x in F));print(dict(why))
json.dump(NS if 'NS' in globals() else [],open('.work/lux/kr_nokind.json','w'),ensure_ascii=False)
if '-n' not in sys.argv:
    import kword;print(kword.run(F,[(y['b'],y['k']) for y in CUR]),'names spelled in Korean');open(OUT+'zzsko.patches.jsonl','w').write(''.join(json.dumps({'id':i,'patch':{k:v for k,v in z.items()}},ensure_ascii=False)+'\n' for i,z in PT.items()));open(OUT+'ko.products.jsonl','w').write(('\n'.join(json.dumps(x,ensure_ascii=False) for x in F)+'\n').replace('‑','-').replace('♡','Love'));json.dump(CAND,open('.work/lux/cand_kr.json','w'),ensure_ascii=False)
else:
    import random;random.seed(int(sys.argv[-1]))
    for x in random.sample(F,min(60,len(F))):print(x['b'][:10],'|',x['k'],'|',x['n'][:60],'|',x['s'],x['g'][0],x['p'],x.get('cl'),x.get('mt'),x.get('spec'),len(CAND.get(x['id'],{'im':[]})['im']))
