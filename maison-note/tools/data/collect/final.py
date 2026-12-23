# facts-only items -> catalogue source files, one a category, and the list of their pictures (.work/cand_fx.json)
from urllib.parse import quote
import json,re,collections,os,sys,subprocess,unicodedata;sys.path.insert(0,'.work')
from names import name,TYPE
from tmpl import tmpl
SMALLW={'in','and','with','of','de','la','le','the','for','du','des','et','a','to','on'}
def title(s):return ' '.join(w if (w.lower() in SMALLW and i) else (w[:1].upper()+w[1:] if w.islower() else w) for i,w in enumerate(s.split()))
nrm=lambda x:re.sub(r'[^a-z0-9]+',' ',unicodedata.normalize('NFKD',x or '').encode('ascii','ignore').decode().lower()).strip()
OUT='tools/data/catalog/'
J=lambda js:json.loads(subprocess.check_output(['node','--input-type=module','-e',js]))
EX=[p for p in J("import('/home/user/major/maison-note/web/js/data.js').then(async d=>{await d.loadDetails();process.stdout.write(JSON.stringify(d.PRODUCTS.map(({id,b,n,k,src,fx})=>({id,b,n,k,src,fx}))))})") if not p.get('fx')]
import glob
ALLID={json.loads(l)['id'] for f in glob.glob(OUT+'*.products.jsonl') if not os.path.basename(f).startswith('fx') for l in open(f) if l.strip()}
have={(p['b'],nrm(p['n'])) for p in EX}|{(p['b'],re.sub(r'\s','',p['k'])) for p in EX}
MAT=set(J("import('/home/user/major/maison-note/web/js/tax.js').then(t=>process.stdout.write(JSON.stringify(t.TAX.material.map(x=>x.id))))"))
WON={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1538.46,'CNY':199.96,'CAD':925.93,'JPY':8.25,'HKD':170.27,'KRW':1,'AUD':880.0}
WH={'USD':'미국','EUR':'유럽','GBP':'영국','JPY':'일본','CHF':'스위스','CNY':'중국','CAD':'캐나다','HKD':'홍콩','AUD':'호주'}
KEYS=['소재','크기','굽','용량','케이스','무브먼트','방수','보석','핏','여밈','넥라인','앞코','시즌','제조']
PT=[('stripe',r'stripe|pinstripe|스트라이프'),('check',r'\b(check|checked|plaid|tartan|houndstooth|gingham)\b|체크|타탄'),('floral',r'floral|flower print|플로럴'),('animal',r'leopard|zebra|dalmatian|animal|레오파드|지브라|동물'),('dot',r'polka|\bdots?\b|도트'),('quilt',r'quilt|matelass|퀼팅'),('woven',r'\bwoven\b|intrecciato|basket ?weave|위빙|우븐'),('emboss',r'croc|emboss|크로커|엠보'),('monogram',r'monogram|모노그램'),('embroidery',r'embroider|자수|beaded'),('studded',r'studded|스터드 장식')]
COL={'black':'블랙','white':'화이트','beige':'베이지','brown':'브라운','grey':'그레이','navy':'네이비','blue':'블루','sky':'스카이 블루','red':'레드','burgundy':'버건디','orange':'오렌지','yellow':'옐로','pink':'핑크','purple':'퍼플','green':'그린','khaki':'카키','gold':'골드','rosegold':'로즈 골드','silver':'실버','multi':'멀티컬러','clear':'투명'}
def slug(x):return re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',unicodedata.normalize('NFKD',x).encode('ascii','ignore').decode().lower())).strip('-')
def cleann(b,t):
    if b=='andersson-bell':t=re.sub(r'(?i)\s*\b[a-z]{3,5}\d{3,}\w{0,2}\s*(\(.*?\))?\s*$','',t)
    t=re.sub(r'\s+',' ',re.sub(r'[®™©“”"„∙♡\ufe0f\u4e00-\u9fff\u3040-\u30ff]',' ',t)).strip(' -–|·,')
    if b=='rado':t=re.sub(r'^(.*?\bR\d{6,}) ([\d.]+) ?mm.*$',r'\1 \2mm',t)
    t=re.sub(r'(?i)\s*-\s*nishane$','',t);t=re.sub(r"(?i)^(wo)?m[ae]n[’']?s\.? ",'',t)
    if t.isupper() or sum(c.isupper() for c in t)>.7*max(1,sum(c.isalpha() for c in t)) and len(t.split())>1:
        t=' '.join(w if re.search(r'\d',w) or re.fullmatch(r"[A-Z](\.[A-Z])+\.?|XL|XXL|XS|II|III|IV|VI|GMT|PM|MM|GG|FF|LV|BB|MA|DNA|USA|NY|UV|SPF|CC",w) else w.lower() if i and w.lower() in('in','and','with','of','de','la','le','the','for','du','des','et','a','to','on','en','à') else '-'.join(q[:1].upper()+q[1:].lower() for q in w.split('-')) for i,w in enumerate(t.split()))
    elif t.islower():t=title(t)
    return t[:90].strip()
A=json.load(open('.work/all.json'))+json.load(open('.work/slugs.json'));B={p['b'] for p in EX};G=collections.defaultdict(list);why=collections.Counter();pics={};seen={}
KN=collections.defaultdict(list)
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
    if not re.search('[가-힣]',k) or len(k)<2:why['name']+=1;continue
    if re.search(r'(?i)gift ?(card|wrap)|swatch|engrav|workshop|appointment|선물 포장|donation|subscription',n+k):why['nonitem']+=1;continue
    if b=='rado' and re.search(r'(?i)^stainless steel bracelet|브레이슬릿 R0',n+k):why['part']+=1;continue
    if c=='watch' and re.search(r'(?i)버클|buckle|스탬프|stamp|\bstrap\b|catalog|카탈로그',n+k) or re.search(r'(?i)sharpener|샤프너|펌프$|\bpump\b(?=.*foundation)|spoolie|스풀리|스탬프 세트',n+k) and c in('beauty','watch','home'):why['part']+=1;continue
    # price: what the shop shows visitors from Korea in won, else its own currency
    p={};cur=e['cur']
    if e['krp'] and e['krp']>=5000 and (not cur or not e['p'] or .5<=e['krp']/(e['p']*WON.get(cur,1))<=2.2):
        p=dict(p=int(round(e['krp'])),pAt='2026.12 확인',pSrc='브랜드 공식 온라인 스토어의 한국 가격')
    elif e['p'] and cur in WON and cur!='AUD':
        w=e['p']*WON[cur]
        if w>=5000 and w<5e9:
            if cur=='KRW':p=dict(p=int(round(w)),pAt='2026.12 확인',pSrc='브랜드 공식 한국 사이트 가격')
            else:p=dict(p=int(round(w/1000)*1000),pAt='2026.12 확인',pSrc=f'브랜드 공식 온라인 스토어의 {WH[cur]} 가격',fp=[round(e['p'],2) if round(e['p']%1,1)%1 else int(round(e['p'])),cur])
    if p and c=='beauty' and p['p']<20000 or p and c=='watch' and p['p']<150000:why['sample']+=1;continue
    if not p:p=dict(p=0,np=1)
    cl=[x for x in dict.fromkeys(e['cl'])][:12]
    if c in('beauty',):cl=[]
    if p.get('np') and not mt and not cl and not [k_ for k_ in sp if k_ not in('제조','시즌','용량')]:why['nothing']+=1;continue
    if c=='watch' and k in('클래식','헤리티지','스포츠','플래티넘','워치','블루','컬렉션'):why['generic']+=1;continue
    if (b,nrm(n)) in have or (b,re.sub(r'\s','',k)) in have:why['have']+=1;continue
    it=dict(b=b,n=n,k=k,c=c,s=s,g=e['g'],fx=1,**p,cl=cl,mt=mt,spec=sp,src=e['src'])
    if e.get('z') and c in('shoes','watch'):it['z']=e['z']
    if e['out']:it['av']={'s':'out','at':'2026.12'}
    if re.search(r'(?i)limited edition|리미티드 에디션|한정판',e['t']+e['ko']+e['en']):it['lim']='한정판'
    pt=next((q for q,r in PT if re.search(r'(?i)'+r,n+' '+k)),None)
    if pt and c in('clothing','bag','shoes','acc','home'):it['pt']=pt
    cn=[[re.sub(r'\s+',' ',a).strip()[:40],i] for a,i in e['cn'] if not re.search('[가-힣]',a) and re.search('[A-Za-z]{3}',a) and not re.search(r'\d{3,}|^(one size|default)',a,re.I)]
    if len(cn)>=1 and c not in('beauty',):it['cn']=cn[:12]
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
                for z,u in enumerate(l[:3 if a==0 else 1]):U.append([u.split('?')[0]+'?width={w}',(COL.get(ic[a],'') if len(im)>1 and z==0 and a<len(ic) and len(set(ic[:len(im)]))==len(im) else '')])
            U=U[:6]
        else:U=[[u if '{w}' in u else tmpl(u),''] for u in (im[0] if im else []) if u and len(u)<330][:3]
        U=[[quote(u,safe=":/?&=%,;+@!$'()*~#{}"),l] for u,l in U]
        if U:cand[i]={'im':U}
        rows.append(json.dumps({'id':i,**it},ensure_ascii=False));n+=1
    open(OUT+f'fx{c}.products.jsonl','w').write('\n'.join(rows)+'\n')
for g in('car','drink','taste'):
    o=json.load(open('.work/og4.json'))
    for l in open(OUT+f'{g}.products.jsonl'):
        p=json.loads(l);q=o.get(p['src'])
        if q and q[0]:cand[p['id']]={'im':[[tmpl(u),''] for u in q[0][:3]]}
# Louis Vuitton's own list of pictures also fits items that were here before: same item code, or the same model name
if os.path.exists('.work/lvno.json'):
    I=json.load(open('.work/lvimg.json'));code={l.split('/')[-1]:im for a,l,im in I};k_=lambda x:re.sub(r'[^a-z0-9]+','-',unicodedata.normalize('NFKD',x).encode('ascii','ignore').decode().lower()).strip('-')
    sl=sorted((l.split('/products/')[1].split('-nvprod')[0],im) for a,l,im in I);h=0
    for p in json.load(open('.work/lvno.json')):
        c=re.search(r'/([A-Z0-9]{6,8})(?:$|[?#])',p.get('src') or '');im=code.get(c[1]) if c else None
        if not im:
            q=k_(re.sub(r'(?i)\s*(,.*|monogram canvas|\(.*\))$','',p['n']));im=next((b for a,b in sl if a==q),None) or (next((b for a,b in sl if a.startswith(q+'-') and not re.search('charm|strap|organizer|insert|kids',a)),None) if len(q)>8 else None)
        if im:cand[p['id']]={'im':[[quote(im,safe=":/?&=%,;+@!$'()*~#{}"),'']]};h+=1
    print('LV items from before with a picture',h)
json.dump(cand,open('.work/cand_fx.json','w'),ensure_ascii=False)
print(n,{c:len(L) for c,L in G.items()},'pictures',len(cand),sum(len(v['im']) for v in cand.values()));print(why.most_common(30))
