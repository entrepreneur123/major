# facts-only items -> catalogue source files, one a category, and the list of their pictures (.work/cand_fx2.json)
from urllib.parse import quote
import json,re,collections,os,sys,subprocess,unicodedata;sys.path.insert(0,'.work')
from names import name,TYPE
from tmpl import tmpl
SMALLW={'in','and','with','of','de','la','le','the','for','du','des','et','a','to','on'}
def title(s):return ' '.join(w if (w.lower() in SMALLW and i) else (w[:1].upper()+w[1:] if w.islower() else w) for i,w in enumerate(s.split()))
nrm=lambda x:re.sub(r'[^a-z0-9]+',' ',unicodedata.normalize('NFKD',x or '').encode('ascii','ignore').decode().lower()).strip()
OUT='tools/data/catalog/'
J=lambda js:json.loads(subprocess.check_output(['node','--input-type=module','-e',js]))
EX=[]
import glob
OLD=[f for f in glob.glob(OUT+'*.products.jsonl') if not os.path.basename(f).startswith('g2')];OLDP=[json.loads(l) for f in OLD for l in open(f) if l.strip()]
ALLID={p['id'] for p in OLDP}
have={(p['b'],nrm(p['n'])) for p in OLDP}|{(p['b'],re.sub(r'\s','',p['k'])) for p in OLDP}
META={l.split('|')[0]:l.rstrip('\n').split('|') for f in sorted(glob.glob('.work/g2/meta*.txt')) for l in open(f) if l.strip()}
MAT=set(J("import('/home/user/major/maison-note/web/js/tax.js').then(t=>process.stdout.write(JSON.stringify(t.TAX.material.map(x=>x.id))))"))
WON={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1538.46,'CNY':199.96,'CAD':925.93,'JPY':8.25,'HKD':170.27,'KRW':1,'AUD':1431.26/1.6458,'DKK':1431.26/7.4757,'INR':1431.26/99.1975,'ZAR':1431.26/19.0987,'SEK':1431.26/11.2555,'NZD':1431.26/1.9870}
WH={'USD':'미국','EUR':'유럽','GBP':'영국','JPY':'일본','CHF':'스위스','CNY':'중국','CAD':'캐나다','HKD':'홍콩','AUD':'호주','DKK':'덴마크','INR':'인도','ZAR':'남아프리카공화국','SEK':'스웨덴','NZD':'뉴질랜드'}
KEYS=['소재','크기','굽','용량','케이스','무브먼트','방수','보석','핏','여밈','넥라인','앞코','시즌','제조']
PT=[('stripe',r'stripe|pinstripe|스트라이프'),('check',r'\b(check|checked|plaid|tartan|houndstooth|gingham)\b|체크|타탄'),('floral',r'floral|flower print|플로럴'),('animal',r'leopard|zebra|dalmatian|animal|레오파드|지브라|동물'),('dot',r'polka|\bdots?\b|도트'),('quilt',r'quilt|matelass|퀼팅'),('woven',r'\bwoven\b|intrecciato|basket ?weave|위빙|우븐'),('emboss',r'croc|emboss|크로커|엠보'),('monogram',r'monogram|모노그램'),('embroidery',r'embroider|자수|beaded'),('studded',r'studded|스터드 장식')]
COL={'black':'블랙','white':'화이트','beige':'베이지','brown':'브라운','grey':'그레이','navy':'네이비','blue':'블루','sky':'스카이 블루','red':'레드','burgundy':'버건디','orange':'오렌지','yellow':'옐로','pink':'핑크','purple':'퍼플','green':'그린','khaki':'카키','gold':'골드','rosegold':'로즈 골드','silver':'실버','multi':'멀티컬러','clear':'투명'}
def slug(x):return re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',unicodedata.normalize('NFKD',x).encode('ascii','ignore').decode().lower())).strip('-')
def clean_(x):
    x=x.replace('\u2010','-').replace('\u2212','-').replace('\u207a','+').replace('\u2300','Ø').replace('【','').replace('】',' ').replace('\u200b','')
    return re.sub(r'\s+',' ',re.sub('[Ⓡⓡ✦™®©\ufe0e\ufe0f\u0400-\u04ff\u3000-\u303f\u4e00-\u9fff\uff00-\uffef]',' ',x)).strip()
def cleann(b,t):
    t=clean_(t)
    if b=='andersson-bell':t=re.sub(r'(?i)\s*\b[a-z]{3,5}\d{3,}\w{0,2}\s*(\(.*?\))?\s*$','',t)
    t=re.sub(r'\s+',' ',re.sub(r'[®™©“”"„∙♡\ufe0f\u4e00-\u9fff\u3040-\u30ff]',' ',t)).strip(' -–|·,')
    if b=='rado':t=re.sub(r'^(.*?\bR\d{6,}) ([\d.]+) ?mm.*$',r'\1 \2mm',t)
    t=re.sub(r'(?i)\s*-\s*nishane$','',t);t=re.sub(r"(?i)^(wo)?m[ae]n[’']?s\.? ",'',t)
    if t.isupper() or sum(c.isupper() for c in t)>.7*max(1,sum(c.isalpha() for c in t)) and len(t.split())>1:
        t=' '.join(w if re.search(r'\d',w) or re.fullmatch(r"[A-Z](\.[A-Z])+\.?|XL|XXL|XS|II|III|IV|VI|GMT|PM|MM|GG|FF|LV|BB|MA|DNA|USA|NY|UV|SPF|CC",w) else w.lower() if i and w.lower() in('in','and','with','of','de','la','le','the','for','du','des','et','a','to','on','en','à') else '-'.join(q[:1].upper()+q[1:].lower() for q in w.split('-')) for i,w in enumerate(t.split()))
    elif t.islower():t=title(t)
    return t[:90].strip()
A=json.load(open('.work/all2.json'));B={p['b'] for p in OLDP}|set(META);G=collections.defaultdict(list);why=collections.Counter();pics={};seen={}
KN=collections.defaultdict(list)
PLAIN=set('coach theory frame mother joseph palace celine reed brooks reserve aurora fortis orient trilobe fashion couture atelier eclipse zenith corum oasis bridge clyde egg posse kith cross barker holden grenfell sleeper visionary signature champion martin taylor gibson trek morgan lotus genesis alpine jaguar triumph riva wally patron salon opus chloe hermes margot marine cavalier bulova prestige lincoln audi gucci diana maria stella kenzo marni pucci apparatus bamford ghost mulberry chartreuse casablanca bombardier camilla garrick brompton global libertine alessi'.split())|{'single stone'}
OTHER={};FOR=[]
for f in glob.glob(OUT+'*.brands.jsonl'):
    for l in open(f):
        if l.strip():
            q=json.loads(l);m=nrm(q.get('n',''))
            if (len(m)>=6 or ' ' in m and len(m)>=6) and m not in PLAIN and len(m)>5:OTHER[m]=q['id']
ORX=re.compile(r'\b('+'|'.join(sorted(map(re.escape,OTHER),key=len,reverse=True))+r')\b')
def foreign(b,t):
    x=nrm(t);m=ORX.search(x)
    if not m:return False
    o=OTHER[m[1]]
    if o==b or b.split('-')[0]==o.split('-')[0] or m[1] in nrm(META[b][1] if b in META else b):return False
    return not re.search(r'(?i)\b(x|for|by|with|feat|collab\w*)\b|×',t)
MINP={'bag':50000,'acc':15000,'clothing':30000,'jewelry':30000,'shoes':40000,'home':15000,'beauty':15000,'food':8000}
for e in A:
    b,c,s=e['b'],e['c'],e['s']
    if '∙' in e['ko'] and e['en']:e['t'],e['ko']=title(e['en']),''
    if b not in B:why['brand '+b]+=1;continue
    mt=[m for m in dict.fromkeys(e['mt']) if m in MAT][:5];sp={}
    for k in KEYS:
        v=e['spec'].get(k)
        if v:sp[k]=re.sub(r'\s+',' ',v).strip()
    lac=e['t']+' '+e['en']+' '+e['ko']
    if 'lace' in mt and re.search(r'(?i)lace[- ]?up|레이스업|laces?\b(?! dress| top| skirt| blouse| bra)',lac) and not re.search(r'(?i)\blace (dress|top|skirt|blouse|bra|trim)',lac):
        mt=[m for m in mt if m!='lace'];q=[x for x in sp.get('소재','').split(', ') if x and x!='레이스'];sp['소재']=', '.join(q)
        if not q:sp.pop('소재')
    if s=='slingback' and re.search(r'(?i)sling ?-?bag|\bsling\b(?! ?-?back)|bag-sling',e['t']+' '+e['en']+' '+e['src']) and not re.search(r'(?i)sling-?backs?\b',e['t']+e['en']):s,c='crossbody','bag'
    if s=='cap' and re.search(r'(?i)jacket',e['t']) and not re.search(r'(?i)\bcap\b|\bhat\b',e['t']):s,c='denimjk','clothing'
    if c=='watch': # what the name itself says; else no kind is claimed
        x=(e['t']+' '+e['en']+' '+e['ko']).lower()
        s=next((q for q,r in [('tourbillon',r'tourbillon|투르비[용옹]'),('complication',r'repeater|grande? complication|리피터|sonnerie|universal|유니버설'),('skeleton',r'skelet|openwork|스켈레톤|오픈워크|open heart'),('chrono',r'chrono(?!m)|크로노그래프|모노푸셔'),('gmt',r'\bgmt\b|world ?time|dual time|월드 ?타임|unitime|traveltime'),('calendar',r'calendar|moon|캘린더|문페이즈|\bdate\b.*\bday\b'),('diver',r'diver|dive\b|submersible|섭머저블|다이버|captain cook|슈퍼오션|superocean|hydroconquest|aquaracer|aquis'),('pilot',r'pilot|파일럿|navitimer|내비타이머|\bavi\b|aviat|br 0[135]|br-0[135]|flieger'),('field',r'explorer|field|ranger|expedition|필드'),('jewelwatch',r'jewel(?!ler)|하이 주얼리|high jewel|serpenti|세르펜티|alhambra|알함브라|perlée|페를리|bracelet watch'),('luxsport',r'royal oak|로열 오크|nautilus|overseas|오버시즈|laureato|streamliner|스트림라이너|riviera|리비에라|alpine eagle|알파인 이글|cubitus|polo|폴로'),('shaped',r'reverso|리베르소|square|스퀘어|tank|탱크|santos|산토스|rectang|tonneau|hampton|햄프턴|avenue|panth[eè]re|baignoire|premi[eè]re|프리미에르|carr[ée]|limelight gala'),('dress',r'dress|extra[- ]?thin|ultra[- ]?thin|slim|altiplano|알티플라노|patrimony|패트리모니|calatrava|classima|saxonia|삭소니아|traditionnelle|트래디셔널|master control|1908|classique|클래식 ')] if re.search(r,x)),'otherwatch')
    if c=='clothing':mt=[m for m in mt if m!='resin']
    if c=='shoes' and 'lace' in mt and not re.search(r'(?i)\blace\b(?! ?-?up)',lac):
        mt=[m for m in mt if m!='lace'];q=[x for x in sp.get('소재','').split(', ') if x and x!='레이스'];sp['소재']=', '.join(q)
        if not q:sp.pop('소재')
    if sp.get('핏')=='오버핏' and s in('skirt','pants','denim','shorts','lounge','swim','leatherpt') and not re.search(r'(?i)over-?sized',lac):sp.pop('핏')
    if b=='globe-trotter' and c in('bag','acc') and re.search('case|trunk|suitcase|carry|trolley|air cabin|check',e['t'].lower()) and not re.search('leather|canvas',e['t'].lower()):sp['소재']='벌커나이즈드 파이버보드';mt=[]
    if s in('glasses','sunglasses'):mt=[m for m in mt if m not in('yg','wg','rg','silver')]
    if s in('niche','perfume','candle','homescent','skincare') and '소재' in sp:sp.pop('소재');mt=[]
    n=cleann(b,e['t'] if not e['ko'] else (title(e['en']) if e['en'] else e['t']))
    if e['ko'] and re.search('[가-힣]',n):n=cleann(b,re.sub(r'[가-힣]+',' ',n))
    if s in('sunglasses','glasses') and re.fullmatch(r'[A-Z]{0,2}\d[\w-]*',n):n=f"{n} {'Sunglasses' if s=='sunglasses' else 'Glasses'}"
    if b=='rolex':
        q=re.search(r'(m\d{5,}-\d{4})',e['src']+e['ko'],re.I);e['ko']=re.sub(r'\s*-\s*M?\d[\d-]*$','',e['ko'].replace('롤렉스 ','').replace(' 시계:',''),flags=re.I);n=f'1908 {q[1].lower()}' if q else n
    if len(re.sub(r'[^A-Za-z]','',n))<3 and b!='rolex' or e['ko'] and b!='rolex' and len(n.split())<2 and re.fullmatch(r'(?i)(item|product|watches|bags?|shoes|earrings|t-?shirts?|serum|top time|\w{10,}|[A-Z0-9 ]+)',n):
        code=re.search(r'([A-Z0-9]{6,})(?:\.html)?/?$',e['src'].split('?')[0]);base={'niche':'Fragrance','perfume':'Fragrance','skincare':'Skincare','sunglasses':'Sunglasses','glasses':'Glasses'}.get(s)
        n=(n if len(re.sub(r'[^A-Za-z]','',n))>=3 and n.lower() not in('item','product') else (base or s.title()))+(' '+code[1] if code else '')
    if b=='longines' and re.search(r'\b1[89]\d\d\b',e['t']+e['en']+e['ko']):why['old piece']+=1;continue
    k=name(cleann(b,e['t']) if b in('rado','nishane') else e['t'],b,s,e['ko'])
    if c in('watch','beauty'):k=k.replace('펌프스','펌프')
    if re.fullmatch(r'([A-Z0-9]{8,}) ?\1?',n):n=s.title()+' '+n.split()[0]
    if len(k.split())==1 and TYPE.get(s) and re.search(TYPE[s][0],k) and len(k)<=6: # a bare "coat": say what it is made of, or its colour
        q=re.sub(r' ?[\d.]+%','',sp.get('소재','')).split(', ')[0] or (COL.get(e['cl'][0],'') if e['cl'] else '')
        if q and q not in k:k=f'{q} {k}'
    if b=='audemars-piguet':k=name(e['en'].rsplit(' ',1)[0],b,'')+' '+k.strip();n=e['en']
    if s in('lip',) :k=k.replace('레드','루즈')
    k=re.sub(r'\s+',' ',re.sub(r'[∙♡\ufe0f\u4e00-\u9fff\u3040-\u30ff]',' ',k)).strip()
    k=clean_(k)
    if not re.search('[가-힣]',k) or len(k)<2:why['name']+=1;continue
    if re.search(r'(?i)gift ?(card|wrap)|swatch|engrav|greeting card|presentation box|gift box$|spa headband|sharpener|gift bag|ribbon$|workshop|appointment|선물 포장|donation|subscription',n+k):why['nonitem']+=1;continue
    if b=='rado' and re.search(r'(?i)^stainless steel bracelet|브레이슬릿 R0',n+k):why['part']+=1;continue
    if c=='watch' and re.search(r'(?i)버클|buckle|스탬프|stamp|\bstrap\b|스트랩$|catalog|카탈로그',n+' '+k) or re.search(r'(?i)sharpener|샤프너|펌프$|\bpump\b(?=.*foundation)|spoolie|스풀리|스탬프 세트',n+k) and c in('beauty','watch','home'):why['part']+=1;continue
    if b!='assouline' and foreign(b,e['t']):why['other brand']+=1;FOR.append((b,e['t'][:60]));continue
    # price: what the shop shows visitors from Korea in won, else its own currency
    p={};cur=e['cur']
    if e['krp'] and e['krp']>=5000 and (not cur or not e['p'] or .5<=e['krp']/(e['p']*WON.get(cur,1))<=2.2):
        p=dict(p=int(round(e['krp'])),pAt='2026.12 확인',pSrc='브랜드 공식 온라인 스토어의 한국 가격')
    elif e['p'] and cur in WON:
        w=e['p']*WON[cur]
        if w>=5000 and w<5e9:
            if cur=='KRW':p=dict(p=int(round(w)),pAt='2026.12 확인',pSrc='브랜드 공식 한국 사이트 가격')
            else:p=dict(p=int(round(w/1000)*1000),pAt='2026.12 확인',pSrc=f'브랜드 공식 온라인 스토어의 {WH[cur]} 가격',fp=[round(e['p'],2) if round(e['p']%1,1)%1 else int(round(e['p'])),cur])
    if p and c=='beauty' and p['p']<20000 or p and c=='watch' and p['p']<150000:why['sample']+=1;continue
    if p and p['p']<MINP.get(c,0):why['cheap']+=1;continue
    if not p:p=dict(p=0,np=1)
    cl=[x for x in dict.fromkeys(e['cl'])][:12]
    if c in('beauty','food'):cl=[]
    if c=='food':mt=[];sp={q:v for q,v in sp.items() if q in('용량','제조')};e['cn']=[]
    if p.get('np') and not mt and not cl and not [k_ for k_ in sp if k_ not in('제조','시즌','용량')]:why['nothing']+=1;continue
    if c=='watch' and k in('클래식','헤리티지','스포츠','플래티넘','워치','블루','컬렉션'):why['generic']+=1;continue
    if (b,nrm(n)) in have or (b,re.sub(r'\s','',k)) in have:why['have']+=1;continue
    it=dict(b=b,n=n,k=k,c=c,s=s,g=e['g'],fx=1,**p,cl=cl,mt=mt,spec=sp,src=quote(e['src'],safe=":/?&=%,;+@!$'()*~#-._"))
    if e.get('z') and c in('shoes','watch'):it['z']=e['z']
    if e['out']:it['av']={'s':'out','at':'2026.12'}
    if re.search(r'(?i)limited edition|리미티드 에디션|한정판',e['t']+e['ko']+e['en']):it['lim']='한정판'
    pt=next((q for q,r in PT if re.search(r'(?i)'+r,n+' '+k)),None)
    if pt and c in('clothing','bag','shoes','acc','home'):it['pt']=pt
    cn=[[clean_(a)[:40].strip(),i] for a,i in e['cn'] if not re.search('[가-힣]',a) and re.search('[A-Za-z]{3}',a) and not re.search(r'\d{3,}|^(one size|default)',a,re.I)]
    if len(cn)>=1 and c not in('beauty',):it['cn']=cn[:12]
    if c in('clothing','shoes','jewelry','acc') and e.get('sz'):
        z=[[re.sub(r'\s+',' ',a).strip(),i] for a,i in e['sz']];z=[x for x in z if 1<=len(x[0])<=12 and not re.search(r'(?i)default|title|made to|custom|\bcm\b.*x',x[0])]
        if 2<=len(z)<=24 and len(z)==len(e['sz']) and len({a for a,i in z})==len(z) and not any('!' in a for a,i in z):it['st']=[a if i else '!'+a for a,i in z]
    it['_img']=e['img'];it['_h']=e['shop'];it['_ic']=e.get('icol') or [];KN[(b,k)].append(it)
# two items of one brand with one Korean name: the stated material or colour tells them apart, else only the first stays
for (b,k),L in KN.items():
    if len(L)>1:
        used=set();keep=[]
        for it in L:
            for q in ([re.sub(r' ?[\d.]+%','',it['spec'].get('소재','')).split(', ')[0]]+[it['spec'].get('케이스','')]+[COL.get(x,'') for x in it['cl'][:1]]+[it['spec'].get('용량','').split(',')[0]]):
                if q and q not in used and q not in k:it['k']=f'{k} ({q})'[:60];used.add(q);keep.append(it);break
            else:
                if '' not in used:used.add('');keep.append(it)
                else:why['same name']+=1
        L[:]=keep
    for it in L:G[it['c']].append(it)
n=0;cand={}
for c,L in G.items():
    rows=[]
    for it in L:
        i0=slug(it['b']+'-'+re.sub('(?i)^'+re.escape(it['b'].replace('-',' '))+' ','',it['n']))[:58].strip('-');i=i0;q=2
        while i in ALLID:i=f'{i0}-{q}';q+=1
        ALLID.add(i);im=it.pop('_img');sh=it.pop('_h');ic=it.pop('_ic');U=[]
        if sh:
            for a,l in enumerate(im):
                for z,u in enumerate(l[:6 if a==0 else 1]):U.append([u.split('?')[0]+'?width={w}' if 'cdn.shopify.com' in u or '/cdn/shop/' in u else u,(COL.get(ic[a],'') if len(im)>1 and z==0 and a<len(ic) and len(set(ic[:len(im)]))==len(im) else '')])
            U=U[:9]
        else:U=[[u if '{w}' in u else tmpl(u),''] for u in (im[0] if im else []) if u and len(u)<330][:3]
        U=[[quote(u,safe=":/?&=%,;+@!$'()*~#{}"),l] for u,l in U]
        if U:cand[i]={'im':U}
        rows.append(json.dumps({'id':i,**it},ensure_ascii=False));n+=1
    open(OUT+f'g2{c}.products.jsonl','w').write('\n'.join(rows)+'\n')
# the records of the new makers: what they are, in one line of ours; nothing we did not check
import collections as C_
HOST={}
for f in glob.glob('.work/g2/sp/*@*.json'):
    if '/kr_' in f:continue
    b,h=os.path.basename(f)[:-5].split('@');J_=json.load(open(f))
    if J_['p']:HOST[b]=J_['h'] if 'myshopify' not in J_['h'] else h
    else:HOST.setdefault(b,h)
nb=C_.Counter(it['b'] for L in G.values() for it in L);oldb={p['b'] for p in OLDP}
L=[];YOK=json.load(open('.work/g2/year_ok.json'))
for b,m in META.items():
    if b in oldb or nb[b]<3:
        continue
    L.append({'id':b,'n':m[1],'k':m[2],'co':m[3],'y':YOK.get(b),'tier':m[4],'web':f'https://{HOST[b]}/','alias':list(dict.fromkeys([m[2],m[1].lower()])),'line':m[6],'sig':[],'src':[f'https://{HOST[b]}/'],'fx':1})
few={b for b in nb if b not in oldb and nb[b]<3}
open(OUT+'g2.brands.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in L)+'\n')
R=json.load(open(OUT+'roster.json'));R['g2']={'target':0,'brands':[f"{x['id']}|{x['n']}" for x in L]};json.dump(R,open(OUT+'roster.json','w'),ensure_ascii=False,indent=1)
if few:
    for f in glob.glob(OUT+'g2*.products.jsonl'):
        l=[x for x in open(f) if json.loads(x)['b'] not in few];open(f,'w').write(''.join(l))
print('new brands',len(L),'left out',few)
# the items that were here before: all pictures of their first colour, so that worn ones can be found among them
oc=0;ix={};sx={};PA=[]
for e in json.load(open('.work/cand1.json')):
    for i in e['items']:ix[(e['b'],i['handle'])]=i['img'];sx[(e['b'],i['handle'])]=(i.get('sz') or [],i['av'])
for f in glob.glob(OUT+'fx*.products.jsonl'):
    for l in open(f):
        p=json.loads(l);ky=(p['b'],p['src'].split('?')[0].rstrip('/').split('/')[-1]);im=ix.get(ky)
        if ky in sx and p['c'] in('clothing','shoes','jewelry','acc'):
            z=[[re.sub(r'\s+',' ',a).strip(),i] for a,i in sx[ky][0]]
            if 2<=len(z)<=24 and all(1<=len(a)<=12 and '!' not in a and not re.search(r'(?i)default|title|made to|custom|\bcm\b.*x',a) for a,i in z) and len({a for a,i in z})==len(z):PA.append({'id':p['id'],'patch':{'st':[a if i else '!'+a for a,i in z],**({'av':None} if sx[ky][1] and p.get('av') else {'av':{'s':'out','at':'2026.12'}} if not sx[ky][1] else {})}})
        if im and len(im)>1:cand[p['id']]={'im':[[quote(u.split('?')[0]+'?width={w}',safe=":/?&=%,;+@!$'()*~#{}"),''] for u in im[:6]],'old':1};oc+=1
open(OUT+'g2st.patches.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in PA)+'\n');print('old items with more pictures',oc,'with sizes',len(PA))
json.dump(cand,open('.work/cand_fx2.json','w'),ensure_ascii=False)
print(sum(len(v['im']) for v in cand.values()),'pictures to look at');print(n,{c:len(L) for c,L in G.items()},'pictures',len(cand),sum(len(v['im']) for v in cand.values()));print(why.most_common(30));json.dump(FOR,open('.work/foreign.json','w'),ensure_ascii=False)
