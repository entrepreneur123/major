# kinds, wearers, limits and hand/helper corrections of the big houses' items; runs after final2.py
import json,glob,re,collections,os
O='tools/data/catalog/';L=[json.loads(l) for f in sorted(glob.glob(O+'oy*.products.jsonl')) for l in open(f) if l.strip()]
REF=json.load(open('.work/oy/ref.json'));A=[json.loads(l) for l in open('.work/cur.jsonl')]
A=[x for x in A if not x['id'] in {y['id'] for y in L}]
SUB={'pet':'acc'};
for m in re.finditer(r"id: ?'(\w+)'",''):pass
CATS=json.load(open('.work/oy/cats.json')) # kind -> category
# which kind this house's other watches of the same line have
FAM=collections.defaultdict(collections.Counter)
w1=lambda n:re.findall(r'[a-z0-9]+',re.sub(r'(?i)^(grand seiko|piaget)\s+(?=\w)','',n.lower()))
for x in A:
    if x['c']=='watch' and x['s'] not in('otherwatch','chrono','tourbillon','calendar','gmt','complication','skeleton'):
        w=w1(x['n'])
        for i in(1,2,3):
            if len(w)>=i:FAM[(x['b'],' '.join(w[:i]))][x['s']]+=1
HAND=[('bell-ross',r'v[123]-94|-94|chrono|126','chrono'),('bell-ross',r'gmt','gmt'),('bell-ross',r'br.?0[135]|br 12','pilot'),('arnold-son',r'tourbillon','tourbillon'),('arnold-son',r'globetrotter','gmt'),('arnold-son',r'luna magna|perpetual moon','calendar'),('arnold-son',r'longitude','otherwatch'),('arnold-son',r'.','dress'),('fp-journe',r'elegante|élégante','shaped'),('fp-journe',r'tourbillon','tourbillon'),('fp-journe',r'centigraphe|chronographe|monopoussoir','chrono'),('fp-journe',r'astronomic|r[ée]p[ée]tition|sonnerie|minute repeater|resonance|résonance','complication'),('fp-journe',r'lune|quanti|calendrier','calendar'),('fp-journe',r'vagabondage','shaped'),('fp-journe',r'utc','gmt'),('fp-journe',r'.','dress'),('laurent-ferrier',r'traveller','gmt'),('laurent-ferrier',r'tourbillon','tourbillon'),('laurent-ferrier',r'annual|moon','calendar'),('laurent-ferrier',r'square','shaped'),('laurent-ferrier',r'sport','luxsport'),('laurent-ferrier',r'.','dress'),('nomos',r'tetra','shaped'),('nomos',r'ahoi','diver'),('nomos',r'worldtimer|z[uü]rich world','gmt'),('nomos',r'.','dress'),('h-moser',r'tourbillon','tourbillon'),('h-moser',r'perpetual|calendar|moon','calendar'),('h-moser',r'chronograph|flyback','chrono'),('h-moser',r'skeleton','skeleton'),('h-moser',r'repeater','complication'),('h-moser',r'streamliner','luxsport'),('h-moser',r'pioneer|heritage|endeavour','dress'),('schwarz-etienne',r'tourbillon','tourbillon'),('schwarz-etienne',r'gmt','gmt'),('schwarz-etienne',r'geometry','jewelwatch'),('schwarz-etienne',r'.','dress'),('ulysse-nardin',r'tourbillon','tourbillon'),('ulysse-nardin',r'repeater|hourstriker|genghis|sonata|voyeur','complication'),('ulysse-nardin',r'skeleton|sparkling','skeleton'),('ulysse-nardin',r'chronograph|chrono','chrono'),('ulysse-nardin',r'dual time|gmt','gmt'),('ulysse-nardin',r'moon|perpetual','calendar'),('ulysse-nardin',r'diver|shark','diver'),('ulysse-nardin',r'marine|torpilleur|classico|grand bleu','dress'),('ulysse-nardin',r'lady|jade','jewelwatch'),('urwerk',r'.','otherwatch'),('jaeger-lecoultre',r'rendez-vous','jewelwatch'),('jaeger-lecoultre',r'calibre 101','jewelwatch'),('jaeger-lecoultre',r'reverso','shaped'),('jaeger-lecoultre',r'polaris','diver'),('jaeger-lecoultre',r'gyrotourbillon|spherotourbillon|heliotourbillon','tourbillon'),('jaeger-lecoultre',r'duometre|duomètre|geophysic|master','dress'),('piaget',r'limelight|precious|high jewel|cuff|sixtie|secret','jewelwatch'),('piaget',r'altiplano|traditional|black tie|emperador','dress'),('piaget',r'polo','luxsport'),('chopard',r'alpine eagle','luxsport'),('chopard',r"happy (diamond|heart|sport)|imperiale|heure du diamant|ice cube|happy ocean",'jewelwatch'),('chopard',r'l\.u\.c','dress'),('chopard',r'mille miglia|zagato','chrono'),('a-lange-soehne',r'odysseus','luxsport'),('a-lange-soehne',r'zeitwerk|1815|lange 1|lange 31|saxonia|langematik|richard lange|cabaret|arkade|anniversary','dress'),('a-lange-soehne',r'datograph|double split|triple split','chrono'),('patek-philippe',r'nautilus|cubitus','luxsport'),('patek-philippe',r'aquanaut','luxsport'),('patek-philippe',r'calatrava|golden ellipse','dress'),('patek-philippe',r'gondolo','shaped'),('patek-philippe',r'twenty','jewelwatch'),('patek-philippe',r'grand complications','complication'),('patek-philippe',r'rare handcrafts','otherwatch'),('parmigiani',r'quantieme perpetuel|annual calendar','calendar'),('parmigiani',r'rattrapante','complication'),('parmigiani',r'tonda pf','luxsport'),('parmigiani',r'toric','dress'),('breitling',r'avenger|aviator|navitimer|classic avi|emergency|professional|exospace|aerospace|cosmonaute','pilot'),('breitling',r'chronomat','luxsport'),('breitling',r'superocean','diver'),('breitling',r'premier|transocean','dress'),('breitling',r'endurance|top time|chronoliner','chrono'),('roger-dubuis',r'velvet','jewelwatch'),('roger-dubuis',r'spider|blacklight|broceliande|monobalancier','skeleton'),('grand-seiko',r'elegance|heritage|evolution|masterpiece|grand seiko|re-?creation','dress'),('grand-seiko',r'sport','otherwatch'),('chaumet',r'.','jewelwatch'),('buccellati',r'.','jewelwatch'),('dinh-van',r'.','shaped'),('chanel',r'j12','luxsport'),('chanel',r'premi[eè]re|boy|code coco|camel|mademoiselle','jewelwatch'),('chanel',r'monsieur','dress')]
BODYK=[('gmt',r'\bgmt\b|world time|time zones?|dual[- ]time|second time ?zone|geographic'),('chrono',r'\bchronograph\b(?!.{0,20}(certified|inspired))'),('diver',r"diver.?s? watch|air diving|diver.?s 200|professional dive")]
CLOSE={}
for f in sorted(glob.glob('.work/oy/names/out*.tsv')):
    for l in open(f):
        q=l.rstrip('\n').split('\t')
        if len(q)>=2:CLOSE[q[0]]=q
KEY={}
if os.path.exists('.work/oy/names/key.json'):KEY={v:k for k,v in json.load(open('.work/oy/names/key.json')).items()} # src -> number
GB=collections.defaultdict(collections.Counter)
for x in A:GB[(x['b'],x['s'])][x['g'][0]]+=1;GB[(x['b'],x['c'])][x['g'][0]]+=1
st=collections.Counter();R=[];CH={}
PT={l.split('=')[0]:l.rstrip('\n').split('=')[1] for l in open('.work/oy/names/patek.txt') if '=' in l};PE=json.load(open('.work/oy/names/patek_en.json'));DROP={l.strip() for l in open('.work/oy/names/drop.txt')}
def kind(x,s):x['s']=s;x['c']=CATS[s]
FIXT={l.split('|')[0]:l.rstrip('\n').split('|') for l in open('.work/oy/names/fix.txt') if '|' in l}
PGS={}
def csize(x,wf):
    """the case size where the house's own table did not give it: both sides of a shaped case, else a width that stands on its own in the page (7.36 mm thick is not 36 mm wide)"""
    q=wf.setdefault('sp',{}) if wf else {}
    if q.get('케이스') or not wf:return
    b=x['b']
    if b not in PGS:PGS[b]={u.replace('http://','https://'):v['tx'] for u,v in (json.load(open(f'.work/oy/pg/{b}.json')) if os.path.exists(f'.work/oy/pg/{b}.json') else {}).items()}
    T=re.sub(r'\s+',' ',PGS[b].get(x['src'],''));old=x['spec'].pop('케이스','');x.pop('z',None)
    m=re.search(r'(?:Dimensions?:? (?:\. )?|edges \(|dimension (?:\. )?|case[^.]{0,60} |(?:^|[.|] ))(?<![\d.])([1-6]\d(?:\.\d+)?) x ([1-6]\d(?:\.\d+)?) ?mm',T if b!='patek-philippe' else re.sub(r'(?i)movement \. .{0,400}','',T))
    if m and float(m[1])<=60 and float(m[2])<=60:q['케이스']=f'{m[1]} x {m[2]}mm'
    elif old and b!='fp-journe' and re.search(r'(?<![\d.,])'+re.escape(old[:-2])+r' ?mm',T.replace(',','.')):q['케이스']=old
TI={(p.get('url') or '').replace('http://','https://'):p['title'] for f in glob.glob('.work/oy/sp/*.json') for p in json.load(open(f))['p']}
for x in L: # a name cut in the middle ("Air Cabin Green &") gets its whole official form back
    if re.search(r'(?i)(\s(?:&|with|and|in|x|of)|/|,)$',x['n'].strip()):x['n']=TI.get(x['src'],x['n'])[:90].strip()
for x in L:
    r=REF.get(x['src'],{});n=x['n'];lo=n.lower()
    if n in DROP:st['have already']+=1;continue
    if x['b']=='patek-philippe' and r.get('ref') in PT:
        a=PT[r['ref']].split('|');x['n']=n=f"Rare Handcrafts {r['ref']} {PE.get(r['ref'],'')}".strip();x['k']='레어 핸드크래프트 '+('돔 테이블 클록 ' if len(a)>1 else '')+a[0]+' '+r['ref']
    wf=r.get('wf') or {}
    if x['c']=='watch':csize(x,wf)
    if x['c']=='watch' and wf.get('sp'):
        q=wf['sp'];x['spec']={**{k:q.get(k) or (x['spec'].get(k) if k not in('소재','방수','무브먼트') else None) for k in('소재','케이스','무브먼트','방수','파워 리저브')},**{k:v for k,v in x['spec'].items() if k not in('소재','케이스','무브먼트','방수','파워 리저브')}};x['spec']={k:v for k,v in x['spec'].items() if v}
        if wf.get('mt'):x['mt']=list(dict.fromkeys(wf['mt']+(['diamond'] if '다이아몬드' in x['spec'].get('소재','') else [])))[:5];x['cl']=list(dict.fromkeys({'yg':'gold','gold':'gold','wg':'silver','platinum':'silver','steel':'silver','titanium':'grey','rg':'rosegold','ceramic':'black','carbon':'black','bronze':'brown'}[m] for m in wf['mt'] if m in('yg','gold','wg','platinum','steel','titanium','rg','bronze')))
        if 'everso' in n and re.fullmatch(r'[\d.]+mm',x['spec'].get('케이스','')):x['spec'].pop('케이스')
        m=re.match(r'([\d.]+)mm',x['spec'].get('케이스',''))
        if m:v=float(m[1]);x['z']='w1' if v<30 else 'w2' if v<36 else 'w3' if v<40 else 'w4' if v<43 else 'w5'
        else:x.pop('z',None)
    if '크기' in x['spec']:x['spec']['크기']=re.sub(r' x 0(?= x|cm)','',x['spec']['크기'])
    if x['b'] in('montblanc','st-dupont') and x['c'] in('acc','bag') and x['s'] not in('tie','cuff'):x['g']=['U']
    if x['b']=='chanel' and x['c']=='watch':x['g']=['M'] if 'onsieur' in n else ['W']
    if x['b']=='chanel' and x['c']=='clothing':
        q=n.split(', ',1);se=x['spec'].get('시즌','');y=se[2:4];MA=[('suede lambskin','스웨이드 램스킨'),('cotton tweed','코튼 트위드'),('wool tweed','울 트위드'),('silk tweed','실크 트위드'),('wool crepe','울 크레이프'),('silk crepe','실크 크레이프'),('linen gauze','리넨 거즈'),('mixed fibers','혼방'),('cashmere','캐시미어'),('mohair','모헤어'),('lambskin','램스킨'),('calfskin','카프스킨'),('denim','데님'),('tweed','트위드'),('silk','실크'),('wool','울'),('linen','리넨'),('cotton','코튼'),('satin','새틴'),('velvet','벨벳'),('lace','레이스'),('jersey','저지'),('black','블랙'),('white','화이트')];NO={'midi skirt':'미디 스커트','long skirt':'롱 스커트','skirt':'스커트','dress':'드레스','long dress':'롱 드레스','midi dress':'미디 드레스','coat':'코트','trench coat':'트렌치코트','jacket':'재킷','blouse':'블라우스','blouson':'블루종','cardigan':'카디건','top':'톱','swimsuit top':'수영복 톱','pants':'팬츠','long-sleeved shirt':'롱 슬리브 셔츠','long-sleeved tunic':'롱 슬리브 튜닉','pullover':'풀오버','shirt':'셔츠','jumpsuit':'점프수트','shorts':'쇼츠'}
        if q[0].lower() in NO:
            t=(q[1] if len(q)>1 else '').lower();ms=[]
            for a,z in MA:
                if a in t:ms.append((t.index(a),z));t=t.replace(a,' '*len(a))
            ms=[z for _,z in sorted(ms)][:3];fix=' '.join([' '.join(ms) if len(ms)<3 else ' & '.join([', '.join(ms[:-1]),ms[-1]]),NO[q[0].lower()]]).strip();CH[x['src']]=fix+(' ('+('2026/27 크루즈' if '리조트' in se else '20'+y+' '+se.split()[-1].replace('·','-'))+')' if se else '')
    if x['b']=='bang-olufsen' and (x.get('cn') or [['']])[0][0]=='Natural':x['cl']=['silver']
    if x['c']=='watch':
        x['k']=re.sub(r'(^|\s)U C\b',r'\1L.U.C',x['k']).replace('원 L.U.C 올','L.U.C 올인원').replace('40Mm','40mm');x['n']=n=re.sub(r'(\d\d)Mm\b',r'\1mm',n)
        if x['s'] in('otherwatch','dress'):
            s=next((k for k,p in BODYK if x['b'] in('grand-seiko','jaeger-lecoultre','piaget','roger-dubuis') and re.search('(?i)'+p,r.get('body','')[:900])),None)
            if s=='diver' and x['b']!='grand-seiko':s=None
            if s=='gmt' and x['b'] in('piaget','roger-dubuis'):s=None
            if not s:
                w=w1(n)
                for i in(3,2,1):
                    c=FAM.get((x['b'],' '.join(w[:i])))
                    if c and c.most_common(1)[0][1]>=2 and c.most_common(1)[0][1]>=.6*sum(c.values()):s=c.most_common(1)[0][0];break
            if not s or s=='otherwatch':s=next((k for b,p,k in HAND if b==x['b'] and re.search(p,lo)),s)
            if s:kind(x,s)
            if x['b']=='grand-seiko' and re.search(r'\b(SBG[JMEN]|SLGN)\d',n):kind(x,'gmt')
            if x['b']=='grand-seiko' and re.search(r'\b(SBGC|SLGC|SBGB)\d',n):kind(x,'chrono')
        if x['s'] in('dress','otherwatch','luxsport') and re.search(r'(?i)quantieme|quantième|moon|perpetual calendar|annual calendar',n):kind(x,'calendar')
        rf=r.get('ref') or ''
        x['k']=re.sub(r'\s+',' ',x['k'].replace('랑데 부','랑데부').replace('트웬티 4','트웬티~4').replace('P 51','P-51'));x['n']=n=n.replace('& DAY','& Day')
        if re.fullmatch(r'\d{4}/\w+-\d+',rf):x['k']=re.sub(r'\s+',' ',x['k'].replace(rf.replace('/',' '),''))
        t=r.get('ti','')+' ';mm=re.search(r'([\d.]+)mm',x['spec'].get('케이스',''));mm=float(mm[1]) if mm else 0
        if 'everso' in n:mm={0:0}.get(mm,41 if mm>=25 else 30 if mm<=21.5 else 36)
        x['g']=['W'] if re.search(r"(?i)\b(women|lad(y|ies)|her)\b",t+r.get('g','')+' '+n) else ['M'] if re.search(r"(?i)\b(men|gents?)\b",t+r.get('g','')) else ['U'] if re.search('(?i)unisex',r.get('g','')) else ['W'] if x['s']=='jewelwatch' or 0<mm<=34.5 else ['M'] if mm>=(38 if x['b'] in('grand-seiko','a-lange-soehne') else 40) else ['U']
    elif not r.get('g'):
        c=GB.get((x['b'],x['s'])) or GB.get((x['b'],x['c']))
        if x['c'] in('home','beauty'):x['g']=['U'] if x['c']=='home' or not c else x['g']
        elif c:x['g']=[c.most_common(1)[0][0]]
        if x['b']=='tom-ford' and x['s'] in('glasses','sunglasses'):x['g']=['U']
        if x['b']=='pomellato' or x['b'] in('messika','buccellati','chaumet','mikimoto','qeelin','de-beers') and x['c']=='jewelry' and x['s']!='cuff':x['g']=['W']
        if x['s']=='cuff':x['g']=['M']
        if x['b'] in('dinh-van',) and x['c']=='jewelry':x['g']=['W'] if x['s'] in('earring','hoop','stud','necklace','longneck','pearl') else ['U']
    if x['b']=='issey-miyake' and x['s'] in('sunglasses','glasses') or x['s']=='audio':x['spec'].pop('소재',None);x['mt']=[]
    if x['b']=='bell-ross':x['n']=n=re.sub(r'\bBr([sx])?\b',lambda m:'BR'+('-'+m[1].upper() if m[1] else ''),re.sub(r'\bBrs\b','BR-S',n));
    if x['c']=='jewelry' and x['spec'].get('소재'): # the metal a name gives is the metal: a sister piece in the text is another one
        T_=n.lower();has={k for k,p_ in(('플래티넘','platinum'),('화이트 골드','white gold'),('옐로 골드','yellow gold'),('로즈 골드','rose gold|pink gold|red gold'),('티타늄','titanium'),('스털링 실버','silver'),('블랙 골드','black gold')) if re.search(p_,T_)}
        if has:
            ML=('플래티넘','골드','티타늄','스털링 실버');v=[m_ for m_ in x['spec']['소재'].split(', ') if not any(z in m_ for z in ML) or any(h in m_ for h in has) and '도금' not in m_ or '도금' in m_ or (m_.endswith(' 골드') and m_.replace('18K ','')=='골드' and any('골드' in h for h in has))]
            if v and len(v)<len(x['spec']['소재'].split(', ')):
                x['spec']['소재']=', '.join(v);ID_={'플래티넘':'platinum','화이트 골드':'wg','옐로 골드':'yg','로즈 골드':'rg','티타늄':'titanium','스털링 실버':'silver'};bad={i for k,i in ID_.items() if k not in has and not any(k in m_ for m_ in v)}|({'gold'} if not any(m_.replace('18K ','') in('골드','블랙 골드') for m_ in v) else set());x['mt']=[i for i in x['mt'] if i not in bad]
    if x['b']=='pelikan':x['spec'].pop('소재',None);x['mt']=[]
    if x['b'] in('saint-louis','christofle','lladro') and '유리' in x['spec'].get('소재','') and re.search(r'(?i)crystal',x['n']+' '+TI.get(x['src'],'')+(x['b']=='saint-louis')*' crystal'):x['spec']['소재']='크리스털';x['mt']=['crystal']
    if x['b']=='roberto-cavalli' and x['spec'].get('소재')=='캔버스':x['spec'].pop('소재');x['mt']=[]
    if x['b']=='issey-miyake' and x['spec'].get('소재') and os.path.exists('.work/oy/pg/issey-miyake.json'): # only what the page's Japanese text says it is made of; "linen like" is not linen
        if 'IS' not in PGS:PGS['IS']={u:str((v['ld'] or [{}])[0].get('description')) for u,v in (json.load(open('.work/oy/pg/issey-miyake.json')) if os.path.exists('.work/oy/pg/issey-miyake.json') else {}).items()}
        D=PGS['IS'].get(x['src'],'');ok=[k for k,p in(('코튼','コットン|綿'),('울','ウール'),('나일론','ナイロン'),('리넨','リネン|麻'),('실크','シルク|絹'),('캐시미어','カシミヤ'),('폴리에스터','ポリエステル'),('알파카·모헤어','モヘア|モヘヤ')) if re.search('(?:'+p+r')(?!の?(?:よう|ライク|調|風))',D)]
        v=[k for k in x['spec']['소재'].split(', ') if k in ok]
        if v:x['spec']['소재']=', '.join(v)
        else:x['spec'].pop('소재')
        x['mt']=[{'코튼':'cotton','울':'wool','나일론':'nylon','리넨':'linen','실크':'silk','캐시미어':'cashmere','폴리에스터':'nylon','알파카·모헤어':'wool'}[k] for k in v if k!='폴리에스터']
    if x['c']=='watch':x['k']=re.sub(r'(프릭|스켈레톤) x\b',r'\1 X',x['k'])
    ds=re.sub(r'\s+',' ',(r.get('ds') or '')).strip()
    if ds and 3<len(ds)<48 and x['c']=='home' and re.fullmatch(r"[A-Za-zÀ-ž .&'/,-]+",ds):x['spec']['디자이너']=ds
    if r.get('exv') and x.get('pSrc'):x['pSrc']=x['pSrc'].rstrip()+' (부가세 제외)'
    if r.get('disc'):x['end']=1;x.pop('av',None);x.update(p=0,np=1);[x.pop(k,None) for k in('pAt','pSrc','fp')];st['ended']+=1
    if r.get('lim'):x['lim']='한정판' if r['lim']=='Limited' else f"{r['lim']}개";st['lim']+=1
    if re.search(r'(?i)tiara|head ornament',n):kind(x,'highjewel');x['k']=x['k'].replace(' 네크리스','');st['tiara']+=1
    q=CLOSE.get(str(KEY.get(x['src'],'')))
    if q:
        st['names']+=1
        if q[1]=='DROP':st['dropped']+=1;continue
        if re.search('[가-힣]',q[1]):x['k']=q[1].strip()[:60]
        if len(q)>2 and q[2] in CATS and q[2]!=x['s'] and x['c']!='watch':
            if CATS[q[2]]!=x['c']:x.pop('z',None)
            kind(x,q[2]);st['kind']+=1
        if len(q)>3 and q[3] in('W','M','U') and x['c'] not in('home','watch'):x['g']=[q[3]]
    fx=FIXT.get(str(KEY.get(x['src'],'')))
    if fx:
        if fx[1]=='DROP':continue
        if fx[1]:x['k']=fx[1]
        if fx[2]:kind(x,fx[2])
        if fx[3]:x['n']=n=fx[3]
        if x['s'] in('earring','brooch','hair'):x['g']=['W']
    if 'Fortune Croissant Qixi' in n:kind(x,'shoulder');x['n']=n='Fortune Croissant Bag Qixi, Infinite Love Charm, Coated Cotton';x['k']='포춘 크루아상 백 코티드 코튼 (치시 참)'
    if x['src'] in CH:x['k']=CH[x['src']]

    if 'Bucket Hat' in n:kind(x,'hat')
    if 'Air Cabin' in n:kind(x,'travel')
    if 'Tiebar' in n:kind(x,'cuff')
    if 'Shirt Jacket' in n and x['b']=='issey-miyake':kind(x,'overshirt')
    if n=='Royal 1L Sky':kind(x,'lighting');x['k']='로열 1L 스카이 크리스털 조명'
    if x['b']=='meissen' and x['s']=='glassware':kind(x,'teaware')
    if re.search(r'(?i)vide-poche',n):kind(x,'tray')
    if 'for tea strainer' in n:kind(x,'tableware')
    if x['s']=='book' and re.search(r'(?i)\bframe\b',n):kind(x,'vase') # 'frame': an object, like the older ones
    if x['s']=='umbrella' and x['b'] in('gubi','fritz-hansen','knoll'):kind(x,'furniture')
    R.append(x)
# two items of a house may not carry one Korean name: the reference tells them apart
U=collections.defaultdict(list)
for x in R:U[(x['b'],x['k'])].append(x)
old={(x['b'],x['k'].replace(' ','')) for x in A};oldn={(x['b'],re.sub(r'[^a-z0-9]','',x['n'].lower())) for x in A};O2=[]
CO={'black':'블랙','white':'화이트','beige':'베이지','brown':'브라운','grey':'그레이','navy':'네이비','blue':'블루','sky':'스카이 블루','red':'레드','burgundy':'버건디','orange':'오렌지','yellow':'옐로','pink':'핑크','purple':'퍼플','green':'그린','khaki':'카키','gold':'골드','rosegold':'로즈 골드','silver':'실버','multi':'멀티컬러','clear':'투명'}
for (b,k),l in U.items():
    seen=set()
    for i,x in enumerate(l):
        if (b,re.sub(r'[^a-z0-9]','',x['n'].lower())) in oldn:st['same as old']+=1;continue
        if len(l)>1 or (b,k.replace(' ','')) in old:
            c=[CO[q] for q in x['cl'][:1] if q in CO and CO[q] not in k] if x['c'] not in('jewelry','watch') else []
            m=[re.sub(r' ?[\d.]+%','',x['spec'].get('소재','')).split(', ')[0]] if x['spec'].get('소재') else []
            rf=REF.get(x['src'],{}).get('ref') or '';cand=[f'{k} ({z})' for z in c+m if z and z not in k]+([f'{k} {rf}'] if rf and len(rf)<=20 else [])+[k]
            z=next((z for z in cand if len(z)<=60 and z not in seen and (b,z.replace(' ','')) not in old),None)
            if not z:st['one name twice']+=1;continue
            seen.add(z);x['k']=z
        O2.append(x)
G=collections.defaultdict(list)
for x in O2:G[x['c']].append(x)
for f in glob.glob(O+'oy*.products.jsonl'):os.remove(f)
for c,l in G.items():open(O+f'oy{c}.products.jsonl','w').write('\n'.join(__import__('unicodedata').normalize('NFC',json.dumps(x,ensure_ascii=False)) for x in l)+'\n')
print(len(O2),dict(st),{c:len(l) for c,l in G.items()});print(collections.Counter(x['s'] for x in O2 if x['c']=='watch'))
