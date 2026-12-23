# Chanel's Korean site (chanel.jsonl: product pages, chl.jsonl: list pages) -> tools/data/catalog/lx.products.jsonl, zzslx.patches.jsonl, .work/lux/cand_chanel.json
import json,re,collections,sys,glob,unicodedata
D='.work/lux/';OUT='tools/data/catalog/';AT='2026.12.23 확인'
CM=[('핑크 골드','rosegold'),('로즈 골드','rosegold'),('골드','gold'),('golden','gold'),('실버','silver'),('silver','silver'),('크리스탈','clear'),('투명','clear'),('펄리 화이트','white'),('pearly white','white'),('마더 오브 펄','white'),('에크루','white'),('ecru','white'),('화이트','white'),('white','white'),('아이보리','white'),('크림','white'),('네이비','navy'),('다크 블루','navy'),('dark blue','navy'),('라이트 블루','sky'),('스카이','sky'),('터콰이즈','sky'),('터키쉬','sky'),('블루','blue'),('blue','blue'),('버건디','burgundy'),('burgundy','burgundy'),('다크 레드','burgundy'),('레드','red'),('red','red'),('코랄','orange'),('오렌지','orange'),('orange','orange'),('푸시아','pink'),('핑크','pink'),('pink','pink'),('퍼플','purple'),('라일락','purple'),('모브','purple'),('purple','purple'),('카키','khaki'),('올리브','khaki'),('olive','khaki'),('그린','green'),('green','green'),('토터스','brown'),('tortoise','brown'),('브라운','brown'),('brown','brown'),('캐러멜','brown'),('카멜','beige'),('camel','beige'),('베이지','beige'),('beige','beige'),('누드','beige'),('옐로','yellow'),('yellow','yellow'),('그레이','grey'),('gray','grey'),('grey','grey'),('차콜','grey'),('블랙','black'),('black','black'),('멀티','multi'),('multi','multi')]
MM=[('그레인드','grained'),('grained','grained'),('시어링','shearlingm'),('shearling','shearlingm'),('스웨이드','suede'),('suede','suede'),('페이턴트','patent'),('patent','patent'),('카프스킨','calf'),('calfskin','calf'),('램스킨','lambskin'),('lambskin','lambskin'),('키드스킨','leather'),('고트스킨','leather'),('쉽스킨','leather'),('레더','leather'),('캔버스','jacquard'),('자카드','jacquard'),('나일론','nylon'),('나이론','nylon'),('라피아','raffia'),('밀짚','raffia'),('스트로','raffia'),('고무','rubber'),('러버','rubber'),('실리콘','rubber'),('메시','mesh'),('폴리','synthetic'),('믹스드 파이버','synthetic'),('시퀸','synthetic'),('캐시미어','cashmere'),('트위드','tweedm'),('울','wool'),('펠트','wool'),('알파카','alpaca'),('모헤어','alpaca'),('데님','denimm'),('코튼','cotton'),('리넨','cotton'),('실크','silk'),('새틴','silk'),('트윌','silk'),('벨벳','velvet'),('레이스','lace'),('튤','lace'),('비스코스','jersey'),('저지','jersey'),('다운','downm'),('옐로 골드','yg'),('옐로우 골드','yg'),('화이트 골드','wg'),('베이지 골드','gold'),('핑크 골드','rg'),('플래티넘','platinum'),('스틸','steel'),('티타늄','titanium'),('세라믹','ceramic'),('다이아몬드','diamond'),('마더 오브 펄','mop'),('오닉스','mop'),('진주','pearl'),('펄','pearl'),('사파이어','gem'),('루비','gem'),('에메랄드','gem'),('스톤','gem'),('크리스털','crystal'),('크리스탈','crystal'),('스트라스','crystal'),('레진','resin'),('아세테이트','resin'),('acetate','resin'),('에나멜','resin'),('플렉시','resin'),('포슬린','porcelain'),('글라스','glass'),('글래스','glass'),('우드','wood'),('메탈','metal'),('metal','metal')]
nz=lambda s:re.sub(r'\s+',' ',(s or '').replace('\n',' ')).strip(' ,').replace('골드메탈','골드 메탈').replace('실버메탈','실버 메탈').replace('나이론','나일론').replace('글라스 펄','글래스 펄')
def uq(l):return list(dict.fromkeys(l))
def cols(t):
    r=[]
    for z in re.split(r'[,&/]| 및 ',t.lower()):
        for k,v in CM:
            if k in z:r.append(v);break
    return uq(r)
def mats(t):
    r=[]
    for z in t.split(','):
        z=z.strip().lower();z2=re.sub('레드|골드 ?메탈','메탈',z) if '메탈' in z else z
        for k,v in MM:
            if k=='울' and not re.search(r'(^|\s)울(\s|$)',z2):continue
            if k=='펄' and '마더' in z2:continue
            if k in z2:r.append(v);z2=z2.replace(k,' ') if v in('grained','suede','patent','shearlingm') else '';
            if not z2.strip():break
    r=uq(r)
    if 'metal' in r and len(r)>1 and not any(x in r for x in('metal',)[:0]):r=[x for x in r if x!='metal']+['metal']
    return r[:5]
# kind: Chanel's own shelf, then the words of the address
def kind(sh,sl,nm):
    a=' > '.join(sh);w=set(sl.split('-'));has=lambda *k:any(x in sl for x in k)
    if has('charm') and not has('bracelet','necklace','earring'):return'acc','keyring'
    if '핸드백' in a or a.endswith('플랩 백'):
        if has('backpack'):return'bag','backpack'
        if has('bowling'):return'bag','boston'
        if has('bucket'):return'bag','bucket'
        if has('hobo','chanel-22'):return'bag','hobo'
        if has('camera'):return'bag','camera'
        if has('evening','minaudiere'):return'bag','evening'
        if has('clutch'):return'bag','clutch'
        if has('waist','belt-bag'):return'bag','beltbag'
        if has('shopping','tote','deauville'):return'bag','tote'
        if has('top-handle'):return'bag','tophandle'
        if has('vanity'):return'bag','mini'
        if has('travel','duffle'):return'bag','duffle'
        if has('messenger'):return'bag','messenger'
        if has('flap','11-12','2-55','boy-chanel','classic','chanel-19','gabrielle'):return'bag','chain'
        return'bag','shoulder'
    if '스몰 레더' in a:
        if has('notebook','agenda'):return'acc','agenda'
        if has('wallet-on-chain'):return'bag','woc'
        if has('vanity','clutch-with-chain','phone-holder','bag'):return'bag','woc'
        if has('card-holder'):return'acc','cardholder'
        if has('passport'):return'acc','travelacc'
        if has('key'):return'acc','keyring'
        if has('wallet','coin'):return'acc','wallet'
        if has('pouch','clutch','case','cosmetic'):return'acc','pouch'
        if has('phone','airpods','tablet'):return'acc','tech'
        return'acc','pouch'
    if '커스튬 주얼리' in a or '까멜리아' in a or re.search('이어링|네크리스|브로치|브레이슬릿|> 링$|Chain belts|chain-belt',a):
        if has('hair','headband'):return'acc','hair'
        if has('brooch','camellia'):return'jewelry','brooch'
        if has('earring'):return'jewelry','hoop' if has('hoop') else 'stud' if has('stud') else 'earring'
        if has('cuff'):return'jewelry','bangle' if not has('ear-cuff') else 'hoop'
        if has('long-necklace','sautoir'):return'jewelry','longneck'
        if has('necklace','choker','pendant'):return'jewelry','necklace'
        if has('bracelet'):return'jewelry','bracelet'
        if has('ring'):return'jewelry','ring'
        if has('belt'):return'acc','belt'
        if has('phone','mobile'):return'acc','tech'
        if has('charm'):return'acc','keyring'
        return None
    if '슈즈' in a:
        for k,v in(('moccasin','loafer'),('loafer','loafer'),('ballet-flat','flats'),('ballerina','flats'),('mary-jane','maryjane'),('slingback','slingback'),('espadrille','espadrille'),('sneaker','sneakers'),('mule','mule'),('sandal','sandals'),('dad','sandals'),('thong','slide'),('slide','slide'),('ankle-boot','ankle'),('short-boot','ankle'),('high-boot','boots'),('rain','rainboots'),('boot','ankle'),('lace-up','derby'),('derb','derby'),('oxford','derby'),('clog','clog'),('pump','pumps'),('wedge','wedge')):
            if has(k):return'shoes',v
        return None
    if '레디' in a:
        for k,v in(('jumpsuit','jumpsuit'),('swimsuit','swim'),('bikini','swim'),('swim','swim'),('trench','trench'),('cape','cape'),('poncho','cape'),('parka','parka'),('down','down'),('blouson','blouson'),('bomber','blouson'),('coat','coat'),('cardigan','cardigan'),('turtleneck','turtleneck'),('pullover','knit'),('sweater','knit'),('hoodie','hoodie'),('sweatshirt','sweat'),('t-shirt','tee'),('polo','polo'),('vest','vest'),('gilet','vest'),('jacket','blazer'),('skirt','skirt'),('shorts','shorts'),('jeans','denim'),('leggings','pants'),('pants','pants'),('trousers','pants'),('jogging','track'),('dress','onepiece'),('jogger','track'),('blouse','blouse'),('shirt','shirt'),('tank','top'),('camisole','top'),('bustier','top'),('top','top'),('bra','lounge'),('overalls','jumpsuit')):
            if has(k):
                if v=='blazer':
                    if has('tweed'):return'clothing','tweed'
                    if has('denim'):return'clothing','denimjk'
                    if has('calfskin','lambskin','leather'):return'clothing','leatherjk'
                if v=='coat' and has('shearling'):return'clothing','shearling'
                if v=='onepiece' and has('knit','cashmere'):return'clothing','knitdress'
                if v=='pants' and has('calfskin','lambskin'):return'clothing','leatherpt'
                return'clothing',v
        return None
    if '벨트' in a:return'acc','belt'
    if '스카프' in a:
        if has('twilly','bandeau','headscarf','slim'):return'acc','twilly'
        return'acc','muffler' if has('cashmere','wool','stole','alpaca') and not has('square') else 'scarf'
    if '헤드웨어' in a or '모자' in a:
        if has('beanie'):return'acc','beanie'
        if has('cap') and not has('cape'):return'acc','cap'
        if has('headband','hair','clip','barrette','scrunch','bow'):return'acc','hair'
        if has('hat','boater','fedora','bucket','beret'):return'acc','hat'
        return None
    if '글러브' in a or has('glove','mitten'):return'acc','gloves'
    if '타이즈' in a or has('tights','socks'):return'acc','socks'
    if has('hair','headband','barrette'):return'acc','hair'
    if has('umbrella'):return'acc','umbrella'
    if has('charm','key-ring','keyring'):return'acc','keyring'
    if has('sunglasses') or '선글라스' in a:return'acc','sunglasses'
    if has('eyeglasses','blue-light') or '프레임' in a:return'acc','glasses'
    if has('camellia','brooch'):return'jewelry','brooch'
    if has('scarf','stole','bandeau'):return'acc','scarf'
    if has('beanie'):return'acc','beanie'
    if has('hat'):return'acc','hat'
    return None
DRY='-n' in sys.argv
LIST={};
for l in open(D+'chl.jsonl'):
    x=json.loads(l)['e'];LIST.setdefault(x['productId'],x)
rows=[]
for l in open(D+'chanel.jsonl'):
    x=json.loads(l);p=next((y for y in x.get('ld',[]) if y.get('@type')=='Product'),None)
    if not p:continue
    q=x['u'].rstrip('/').split('/');sh=next(([z['item']['name'].strip() for z in y['itemListElement'][1:]] for y in x['ld'] if y.get('@type')=='BreadcrumbList'),[])
    of=p.get('offers') or {};of=of[0] if isinstance(of,list) else of
    try:pr=int(float(of.get('price') or 0)) if of.get('priceCurrency')=='KRW' else 0
    except ValueError:pr=0
    v=lambda k:(p.get(k) or {}).get('value') if isinstance(p.get(k),dict) else None
    im=[y.get('contentUrl') for y in (p.get('image') or []) if isinstance(y,dict) and y.get('contentUrl')]
    sea=re.search(r'(20\d\d(?:/\d\d)?[^,:]{0,24}?) (?:컬렉션 ?)?컬렉션의',p.get('description') or '')
    rows.append(dict(u=x['u'],div=q[4],code=q[-2],sl=q[-1],sh=sh,k=nz(p.get('name')),col=nz(p.get('color')),mat=nz(p.get('material')),p=pr,h=v('height'),w=v('width'),d=v('depth'),im=im,sea=sea[1].strip() if sea else '',dim=dict((a,b) for a,b in x.get('dim') or []),desc=p.get('description') or ''))
seen={r['code'] for r in rows}
for c,e in LIST.items():
    if c in seen or 'link' not in e:continue
    q=e['link'].rstrip('/').split('/')
    if len(q)<8:continue
    g=lambda k,L='currentLanguage':nz((e.get(k) or {}).get(L))
    im=[(y.get('desktopAsset') or {}).get('fileReference') for z in e.get('multiImage') or [] for y in (z if isinstance(z,list) else [z]) if isinstance(y,dict)];im=[z['baseUrl'].rstrip('/')+'///f_auto//'+z['src'] for z in im if z and z.get('src')]
    rows.append(dict(u=e['link'],div=q[4],code=c,sl=q[-1],sh=['패션' if q[4]=='fashion' else '아이웨어',{'HDB':'핸드백','SLG':'스몰 레더 굿즈','CJ':'커스튬 주얼리','SHO':'슈즈','RTW':'레디-투-웨어'}.get(e.get('productLine'),''),g('categoryLabel')],k=g('name'),col=g('colorLabel'),mat=g('fabricLabel'),p=0,h=None,w=None,d=None,im=im,sea=nz((e.get('collection') or {}).get('ko')),dim={},desc='',lst=1))
print(len(rows),'pages read',sum(1 for r in rows if r['p']),'with a price')
json.dump(rows,open(D+'chanel_rows.json','w'),ensure_ascii=False)

CUR=[json.loads(l) for l in open('.work/cur.jsonl')];ME={p['id'] for l in glob.glob(OUT+'lx.products.jsonl') for p in map(json.loads,open(l))}
CUR=[p for p in CUR if p['b']=='chanel' and p['id'] not in ME];BY={};MOD=collections.defaultdict(list)
for p in CUR:
    m=re.search(r'chanel\.(?:com|cn)/.*/p/([A-Z0-9]+)/',p.get('src') or '')
    if m:BY[m[1]]=p;MOD[m[1][:-6] if len(m[1])>13 else m[1]].append(p)
NM={}
for p in CUR: # an item that carries the model number in its name
    for m in re.findall(r'\b(A[SP]?\d{4,5}|J\d{5}|H\d{4,5}|G\d{5})\b',p['n']+' '+p['k']):NM.setdefault(m,p)
FIX=json.load(open(D+'chanel_fix.json')) if glob.glob(D+'chanel_fix.json') else {}
def sz(r):
    f=lambda x:('%.1f'%x).rstrip('0').rstrip('.')
    if r['w'] and r['h'] and r['d']:return f"가로 {f(r['w'])} x 높이 {f(r['h'])} x 폭 {f(r['d'])}cm"
    v=r['dim'].get('사이즈') or '';m=re.match(r'([\d.,x× ]+)\s*(cm|mm)',v)
    return (m[1].strip().replace('×','x').replace(',','.')+m[2]) if m else ''
def season(t):
    t=re.sub(r'^샤넬 | 컬렉션$| 쇼$','',t);t=re.sub(r'(가을)[ -]겨울',r'\1·겨울',t);t=re.sub(r'(봄)[ -]여름',r'\1·여름',t);return t.replace('프리-컬렉션','프리').strip()
ttl=lambda s:' '.join(w if w in('n5','cc') else w.capitalize() if w not in('and','with','of','in','on') else w for w in s.split('-'))
CL=lambda u:re.sub(r'\s+',' ',u)
G=collections.OrderedDict();no=collections.Counter()
for r in rows:
    if r['div']not in('fashion','eyewear','fine-jewelry','watches'):no['later '+r['div']]+=1;continue
    if r['div']=='fine-jewelry':
        w=r['sl'];z=('jewelry','ring') if re.search('ring',w) and 'earring' not in w else ('jewelry','hoop') if 'hoop' in w or 'cuff' in w and 'ear' in w else ('jewelry','stud') if 'stud' in w else ('jewelry','earring') if 'earring' in w else ('jewelry','necklace') if re.search('necklace|pendant',w) else ('jewelry','bangle') if 'cuff' in w else ('jewelry','bracelet') if 'bracelet' in w else ('jewelry','brooch') if 'brooch' in w else ('acc','cuff') if 'cufflink' in w else None
    elif r['div']=='watches':
        w=r['sl'];z=('watch','luxsport') if w.startswith('j12') else ('watch','shaped') if 'boy' in w else ('watch','dress') if 'monsieur' in w else ('watch','jewelwatch')
    else:z=kind(r['sh'],r['sl'],r['k'])
    if not z:no['kind']+=1;continue
    if not re.search('[가-힣]',r['k']):no['name not korean']+=1;continue
    mod=r['code'] if r['div'] in('fine-jewelry','watches') else (re.match(r'[A-Z]+\d{4,5}',r['code']) or [r['code'][:7]])[0]
    G.setdefault((r['div'],mod,r['mat'] or r['sl'],r['k']),[z,[]])[1].append(r)
O=[];PA=[];CAND={};KU=collections.Counter()
for (div,mod,mat,k),(z,l) in G.items():
    l.sort(key=lambda r:(not r['p'],bool(r.get('lst'))));a=l[0];P={r['p'] for r in l if r['p']}
    old=next((BY[r['code']] for r in l if r['code'] in BY),None)
    if old is None:
        q=MOD.get(l[0]['code'][:-6]) if len(l[0]['code'])>13 else None
        old=q[0] if q and len(q)==1 else None
        if old is None and (div!='fashion' or mod[0]=='A'):old=NM.get(mod)
    sp={}
    if a['mat'] and re.search('[가-힣]',a['mat']):sp['소재']=a['mat']
    s=next((sz(r) for r in l if sz(r)),'')
    if s:sp['크기']=s
    ses=[r['sea'] for r in l if re.search(r'20\d\d',r['sea'] or '')]
    if ses:sp['시즌']=season(ses[0])
    im=[];
    for j,r in enumerate(l):
        t=r['col'] if len(l)>1 and re.search('[가-힣]',r['col']) and len(r['col'])<=16 else ''
        for u in r['im'][:4 if j==0 else 1]:
            if u not in [x[0] for x in im]:im.append([u,t])
    pr=dict(p=min(P),pAt=AT,pSrc='브랜드 공식 한국 사이트 가격') if len(P)==1 else {}
    if len(P)>1:no['two prices']+=1
    if old is not None:
        x={}
        if pr:x.update(pr,fp=None,np=None)
        add={q:v for q,v in sp.items() if q not in (old.get('spec') or {})}
        if not old.get('fx') and len(old.get('spec') or {})+len(add)>5:add={}
        if add:x['spec']={**(old.get('spec') or {}),**add}
        cl=uq((old.get('cl') or [])+[c for r in l for c in cols(r['col'])])[:12]
        if cl!=(old.get('cl') or []):x['cl']=cl
        if x and old['id'] not in {y['id'] for y in PA}:PA.append({'id':old['id'],'patch':x})
        if not old.get('ph') and im:CAND[old['id']]={'im':im[:7],'new':1}
        continue
    en=next(((LIST.get(r['code'],{}).get('name') or {}).get('en') for r in l if (LIST.get(r['code'],{}).get('name') or {}).get('en')),None)
    me=next(((LIST.get(r['code'],{}).get('fabricLabel') or {}).get('en') for r in l if (LIST.get(r['code'],{}).get('fabricLabel') or {}).get('en')),None)
    n=(f"{nz(en)}, {nz(me)}" if en and me else ttl(a['sl']))[:78].rstrip(' ,&')+' '+mod
    m1=(a['mat'].split(',')[0].strip() if re.search('[가-힣]',a['mat']) else '')
    kk=k if not m1 or m1.split()[-1] in k or len(k+m1)>50 else f'{k}, {m1}'
    it=dict(id=re.sub('-+','-','chanel-'+a['sl'])[:46].strip('-')+'-'+mod.lower(),b='chanel',n=n,k=kk,c=z[0],s=z[1],g=['U'] if a['div']=='eyewear' else ['W'],fx=1,**(pr or dict(p=0,np=1)),cl=uq([c for r in l for c in cols(r['col'])])[:12],mt=mats(a['mat']),spec=sp,src=a['u'])
    it['_s']=sp.get('시즌','');it['_m']=mod;it['_im']=im[:7];O.append(it);KU[kk]+=1
# one name, several models: the collection tells them apart, then the model number
for step in('_s','_m'):
    KU=collections.Counter(x['k'] for x in O)
    for x in O:
        if KU[x['k']]>1 and x[step]:x['k']=f"{x['k']} ({x[step]})" if step=='_s' else re.sub(r'\)$','',x['k'])+(', ' if x['k'].endswith(')') else ' (')+x[step]+')'
ids=set();R2=[]
for x in O:
    im=x.pop('_im');x.pop('_s');x.pop('_m');x['k']=x['k'][:60]
    for q in('cl','mt','spec'):
        if not x[q]:x.pop(q)
    if x.get('np') and not x.get('spec'):no['nothing but a name']+=1;continue
    if x['id'] in ids:no['same id']+=1;continue
    ids.add(x['id']);R2.append(x)
    if im:CAND[x['id']]={'im':im,'new':1}
print(len(R2),'new items',sum(1 for x in R2 if not x.get('np')),'with price',len(PA),'old items patched',sum(1 for x in PA if 'p' in x['patch']),'get the Korean price',dict(no))
if not DRY:
    # cur.jsonl already carries what an earlier run changed: that stays, or it would be lost
    OP={}
    for l in (open(OUT+'zzslx.patches.jsonl') if glob.glob(OUT+'zzslx.patches.jsonl') else []):
        if l.strip():z=json.loads(l);OP[z['id']]=z['patch']
    NP={x['id']:x['patch'] for x in PA};PA=[{'id':i,'patch':{**OP.get(i,{}),**NP.get(i,{})}} for i in sorted(set(OP)|set(NP)) if i not in ids]
    print(len(PA),'patches in all')
    # two pieces under one name: what they are made of tells them apart, else the model number
    n_=lambda t:re.sub(r'[^a-z0-9가-힣]','',t.lower());DD={}
    for x in R2:DD.setdefault((x['s'],n_(x['k'])),[]).append(x)
    for l in DD.values():
        if len(l)<2:continue
        M=[[z.strip() for z in ((x.get('spec') or {}).get('소재') or '').split(',') if z.strip()] for x in l]
        for x,m in zip(l,M):
            own=[z for z in m if sum(z in o for o in M)==1 and z not in x['k']];w=own[0] if own else x['n'].split(' ')[-1]
            if w not in x['k']:x['k']=(x['k'][:-1]+f', {w})' if x['k'].endswith(')') else x['k']+f' ({w})')[:60]
    open(OUT+'lx.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in R2)+'\n');open(OUT+'zzslx.patches.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in PA)+'\n')
    json.dump(CAND,open(D+'cand_chanel.json','w'),ensure_ascii=False)
else:
    for x in R2[::int(sys.argv[-1])]:print(json.dumps(x,ensure_ascii=False)[:600])
    for x in PA[::7]:print('PATCH',json.dumps(x,ensure_ascii=False)[:300])
