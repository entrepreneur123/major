# cars and motorcycles: facts of Wikidata (CC0) and the figures of English Wikipedia's info boxes, freely licensed picture -> g2car.products.jsonl, g2car.brands.jsonl, .work/g2/car_pics.json
import json,re,collections,unicodedata,sys,os,glob;sys.path.insert(0,'.work')
import names
from urllib.parse import quote,unquote
W='.work/g2/';J=lambda f:json.load(open(W+f))
LIC=J('lic.json');WP=J('wp.json');C=J('cars1.json');F=J('wd_facts.json');OUT='tools/data/catalog/'
nrm=lambda x:re.sub(r'[^a-z0-9]+',' ',unicodedata.normalize('NFKD',x or '').encode('ascii','ignore').decode().lower()).strip()
slug=lambda x:re.sub(r'-+','-',nrm(x).replace(' ','-')).strip('-')
MK={ # maker in Wikidata: (brand id, how names begin, Korean beginnings)
'Mercedes-Benz':'mercedes-benz','BMW':'bmw','Ferrari':'ferrari','Alfa Romeo':'alfa-romeo','Porsche':'porsche','Cadillac':'cadillac','Volvo Cars':'volvo','Maserati':'maserati','Lamborghini':'lamborghini','Moto Guzzi':'moto-guzzi','Lancia':'lancia','Ducati':'ducati','Lexus':'lexus','Lotus Cars':'lotus','Audi':'audi','Triumph Motorcycles Ltd':'triumph-motorcycles','Jaguar Cars':'jaguar','Bentley':'bentley','Bugatti':'bugatti','BMW Motorrad':'bmw-motorrad','Bimota':'bimota','Rolls-Royce Motor Cars':'rolls-royce','Rolls-Royce Limited':'rolls-royce','Delage':'delage','Lincoln Motor Company':'lincoln','Packard':'packard','Acura':'acura','Alpina':'alpina-cars','TVR':'tvr','Infiniti':'infiniti','Delahaye':'delahaye','MV Agusta':'mv-agusta','Aston Martin':'aston-martin','Hongqi':'hongqi','Land Rover':'land-rover','Jaguar Land Rover':'land-rover','Norton Motorcycle Company':'norton','McLaren Automotive':'mclaren','Ruf Automobile':'ruf','Daimler Company':'daimler','Harley-Davidson':'harley-davidson','Lagonda':'lagonda','Morgan Motor Company':'morgan','Genesis Motor':'genesis','Alpine':'alpine','Talbot-Lago':'talbot-lago','Pininfarina':'pininfarina','De Tomaso':'de-tomaso','Hispano-Suiza':'hispano-suiza','Horch':'horch','Polestar':'polestar','Spyker Cars':'spyker','Maybach':'mercedes-maybach','Bizzarrini':'bizzarrini','Facel Vega':'facel-vega','Caterham Cars':'caterham','Wiesmann':'wiesmann','Duesenberg':'duesenberg','Isotta Fraschini':'isotta-fraschini','Pagani':'pagani','Koenigsegg':'koenigsegg','Rimac Automobili':'rimac'}
NEW={ # id: name, Korean, country, level, home page, one line
'alfa-romeo':('Alfa Romeo','알파 로메오','it','core','https://www.alfaromeo.com/','밀라노에서 시작한 스포츠 세단과 쿠페'),'moto-guzzi':('Moto Guzzi','모토 구찌','it','core','https://www.motoguzzi.com/','세로로 놓은 V트윈 엔진의 이탈리아 모터사이클'),'lancia':('Lancia','란치아','it','core','https://www.lancia.com/','랠리와 우아한 세단으로 알려진 토리노의 차'),'triumph-motorcycles':('Triumph','트라이엄프','uk','core','https://www.triumphmotorcycles.com/','영국을 대표하는 클래식 모터사이클'),'bmw-motorrad':('BMW Motorrad','BMW 모토라드','de','core','https://www.bmw-motorrad.com/','BMW가 만드는 모터사이클'),'bimota':('Bimota','비모타','it','high','https://www.bimota.it/','적은 수만 만드는 리미니의 모터사이클'),'delage':('Delage','들라주','fr','high','https://delage-automobiles.com/','경주차와 고급차로 이름난 프랑스 브랜드'),'lincoln':('Lincoln','링컨','us','core','https://www.lincoln.com/','포드의 고급차 브랜드'),'packard':('Packard','패커드','us','high',None,'20세기 전반 미국의 고급차'),'acura':('Acura','어큐라','us','access','https://www.acura.com/','혼다가 북미에서 시작한 고급차 브랜드'),'alpina-cars':('Alpina','알피나','de','high','https://www.alpina-automobiles.com/','BMW를 바탕으로 만든 고성능 차'),'tvr':('TVR','TVR','uk','core','https://tvr.co.uk/','가볍고 거친 영국 스포츠카'),'infiniti':('Infiniti','인피니티','jp','core','https://www.infiniti.com/','닛산의 고급차 브랜드'),'delahaye':('Delahaye','들라이예','fr','high',None,'1930년대 우아한 차체로 유명한 프랑스 차'),'mv-agusta':('MV Agusta','MV 아구스타','it','high','https://www.mvagusta.com/','경주에서 이름을 알린 이탈리아 모터사이클'),'hongqi':('Hongqi','훙치','cn','core',None,'의전차로 시작한 중국의 고급차'),'norton':('Norton','노턴','uk','core','https://nortonmotorcycles.com/','1898년에 시작한 영국 모터사이클'),'ruf':('RUF','루프','de','high','https://www.ruf-automobile.de/','포르쉐를 바탕으로 고성능 차를 만드는 곳'),'daimler':('Daimler','다임러','uk','high',None,'영국 왕실이 타던 고급차'),'lagonda':('Lagonda','라곤다','uk','high',None,'애스턴마틴과 한 식구가 된 영국 고급차'),'alpine':('Alpine','알핀','fr','core','https://www.alpinecars.com/','가벼운 차체의 프랑스 스포츠카'),'talbot-lago':('Talbot-Lago','탈보라고','fr','high',None,'물방울 모양 쿠페로 유명한 프랑스 차'),'de-tomaso':('De Tomaso','데 토마소','it','high','https://detomaso-automobili.com/','판테라로 알려진 모데나의 스포츠카'),'hispano-suiza':('Hispano-Suiza','이스파노 수이자','es','top','https://hispanosuizacars.com/','황새 장식으로 유명한 고급차'),'horch':('Horch','호르히','de','high',None,'아우디의 뿌리가 된 독일 고급차'),'polestar':('Polestar','폴스타','se','core','https://www.polestar.com/','볼보에서 갈라져 나온 전기차 브랜드'),'spyker':('Spyker','스파이커','nl','high',None,'비행기 디테일을 담은 네덜란드 스포츠카'),'bizzarrini':('Bizzarrini','비차리니','it','high','https://bizzarrini.com/','페라리 기술자였던 조토 비차리니가 만든 차'),'facel-vega':('Facel Vega','파셀 베가','fr','high',None,'1950년대 프랑스의 고급 그랜드 투어러'),'caterham':('Caterham','케이터햄','uk','core','https://caterhamcars.com/','로터스 세븐을 이어 만드는 경량 스포츠카'),'wiesmann':('Wiesmann','비스만','de','high','https://www.wiesmann.com/','손으로 만드는 독일 로드스터'),'duesenberg':('Duesenberg','듀센버그','us','top',None,'1920~30년대 미국 최고급 차'),'isotta-fraschini':('Isotta Fraschini','이소타 프라스키니','it','high','https://www.isottafraschini.com/','옛 이탈리아의 최고급 차')}
EXB={}
for f in glob.glob(OUT+'*.brands.jsonl'):
    if os.path.basename(f).startswith('g2car'):continue
    for l in open(f):
        if l.strip():b=json.loads(l);EXB.setdefault(b['id'],{}).update(b)
old=[json.loads(l) for f in glob.glob(OUT+'*.products.jsonl') if not os.path.basename(f).startswith('g2car') for l in open(f) if l.strip()]
have={(p['b'],nrm(p['n'])) for p in old};ids={p['id'] for p in old}
def box(b,*keys):
    for q in keys:
        for x,v in b.items():
            if x==q or x.endswith(q) and len(x)>len(q) and re.search(r'[a-z\])]$',x[:-len(q)]):return re.sub(r'\[[^\]]*\]','',v).strip()
    return ''
BODY=[('SUV',r'\bsuvs?\b|crossover|off-road','suv'),('쿠페',r'coup[eé]|berlinetta|fastback|gullwing','coupe'),('왜건',r'estate|wagon|touring|shooting[- ]brake|avant','sedan'),('타르가',r'targa','convertible'),('로드스터',r'roadster|speedster|barchetta|sp[iy]der|open two-seat|open top|tourer|phaeton','convertible'),('컨버터블',r'convertible|cabriolet|drop-?head|landaulet','convertible'),('리무진',r'limousine|pullman','sedan'),('세단',r'saloon|sedan|berlina','sedan'),('해치백',r'hatchback|liftback','sedan'),('픽업',r'pick-?up','suv')]
CFG=[('V16',r'\bV-?16'),('W16',r'\bW-?16'),('V12',r'\bV-?12'),('W12',r'\bW-?12'),('V10',r'\bV-?10'),('V8',r'\bV-?8'),('V6',r'\bV-?6'),('V4',r'\bV-?4'),('V5',r'\bV-?5'),('수평대향 12기통',r'(flat|boxer)[- ]?(12|twelve)\b|\bF12\b'),('수평대향 8기통',r'(flat|boxer)[- ]?(8|eight)\b'),('수평대향 6기통',r'(flat|boxer)[- ]?(6|six)\b|\bB6\b|\bH6\b'),('수평대향 4기통',r'(flat|boxer)[- ]?(4|four)\b|\bB4\b|\bH4\b'),('수평대향 2기통',r'(flat|boxer)[- ]?twin'),('직렬 8기통',r'\bI-?8\b|(straight|inline|in-line)[- ]?(8|eight)'),('직렬 6기통',r'\bI-?6\b|(straight|inline|in-line)[- ]?(6|six)'),('직렬 5기통',r'\bI-?5\b|(straight|inline|in-line)[- ]?(5|five)'),('직렬 4기통',r'\bI-?4\b|(straight|inline|in-line)[- ]?(4|four)'),('직렬 3기통',r'\bI-?3\b|(straight|inline|in-line)[- ]?(3|three)|triple'),('V형 2기통',r'V-?twin|L-?twin|90°[^;]{0,20}twin'),('병렬 2기통',r'parallel[- ]twin'),('단기통',r'single[- ]cylinder|\bsingle\b(?! ?-?turbo| overhead)')]
def engine(t):
    o=[]
    for s in re.split(r' ; ',t)[:14]:
        s=re.sub(r'\([^)]*(cu in|hp|kW|PS)[^)]*\)','',s)
        m=re.search(r'(?<![\d.])(\d{1,2}\.\d{1,2})\s?-?(?:L\b|l\b|litre|liter)',s);cc=re.search(r'(?<![\d.])(\d{1,2}[,.]?\d{3}|\d{2,3})(?:\.\d+)?\s?(?:cc|cm3|cm³)\b',s)
        d=(('6.75' if m[1]=='6.75' else '%.1f'%float(m[1])) if m else '6.75' if cc and re.sub('[,.]','',cc[1]) in('6749','6750','6752') else ('%.1f'%(int(re.sub('[,.]','',cc[1]))/1000) if cc and int(re.sub('[,.]','',cc[1]))>=950 else ''))
        c=next((k for k,r in CFG if re.search(r'(?i)'+r,s)),'')
        if not c:continue
        tb='쿼드 터보' if re.search(r'(?i)quad[- ]?turbo',s) else '트윈 터보' if re.search(r'(?i)(twin|bi|double)[- ]?turbo',s) else '터보' if re.search(r'(?i)turbo',s) else '슈퍼차저' if re.search(r'(?i)supercharge|kompressor',s) else ''
        x=' '.join(q for q in((d+'L' if d else (cc[1]+'cc' if cc else '')),c,tb) if q)
        if x not in o:o.append(x)
    if not o and re.search(r'(?i)electric motor|electric$',t):return '전기 모터'
    return ', '.join(o[:3])
def layout(t):
    e='미드십' if re.search(r'(?i)mid[- ]?engine|\bR?MR\b|midship|mid-mounted|RMR|MR layout|M4',t) else '리어 엔진' if re.search(r'(?i)rear[- ]engine|\bRR\b',t) else '프런트 엔진' if re.search(r'(?i)front[- ]?engine|\bFR\b|\bFF\b|\bFMR\b',t) else ''
    if re.search(r'(?i)front mid|\bFMR\b',t):e='프런트 엔진'
    d=[]
    if re.search(r'(?i)rear[- ]wheel|\bFR\b|\bRR\b|\bR?MR\b|\bFMR\b|RWD',t):d.append('후륜')
    if re.search(r'(?i)all[- ]wheel|four[- ]wheel|AWD|4WD|4x4|xDrive|quattro',t):d.append('사륜')
    if re.search(r'(?i)front[- ]wheel|\bFF\b|FWD',t):d.append('전륜')
    return ' · '.join(x for x in(e,'·'.join(d)+' 구동' if d else '') if x)
CTRY={'italy':'이탈리아','germany':'독일','west germany':'독일','east germany':'독일','united kingdom':'영국','england':'영국','france':'프랑스','united states':'미국','sweden':'스웨덴','japan':'일본','netherlands':'네덜란드','austria':'오스트리아','south korea':'한국','china':'중국','croatia':'크로아티아','spain':'스페인','belgium':'벨기에','finland':'핀란드','canada':'캐나다','mexico':'멕시코','hungary':'헝가리','slovakia':'슬로바키아','thailand':'태국','south africa':'남아프리카공화국','india':'인도','brazil':'브라질'}
mm=lambda t:(lambda v:v and int(re.sub('[,. ]','',v[1])))(re.search(r'(?<![\d.,])(\d{1,2}[,. ]?\d{3}(?!\d))(?:\.\d)?(?:[–-]\d{1,2}[,.]?\d{3})?\s?mm',t))
def licurl(n):
    m=re.fullmatch(r'CC (BY(?:-SA)?) (\d\.\d)(?: ([a-z]{2}))?',n)
    if m:return f"https://creativecommons.org/licenses/{m[1].lower()}/{m[2]}/"+(m[3]+'/' if m[3] else '')
    return 'https://creativecommons.org/publicdomain/zero/1.0/' if n.startswith('CC0') else ''
def kcar(n):
    # letters and figures of a type stay as they are ("E-Class (W210)" -> "E 클래스 W210"), words are read
    o=[]
    n=re.sub(r'\((\d{4})[–-](\d{4})\)',r'\1–\2',n);n=re.sub(r'(\w) and (\w)',r'\1 & \2',n)
    for w in re.sub(r'[()"]',' ',n).split():
        if w=='ALFA':o.append('알파');continue
        if re.fullmatch(r'[A-Z0-9+&][A-Z0-9/.+&–-]*[a-z]?|i[A-Z0-9]+|[a-z]?\d[\w./-]*|II|de|GTA?|Rt|hp|HP|PS',w) and w not in('A','I') or len(w)==1:o.append(w);continue
        m=re.fullmatch(r'([A-Za-z0-9]{1,4})-([A-Z]?[a-z]{3,}|\d+)',w)
        if m and w!='e-tron':
            o.append(m[1]);w=m[2]
            if w.isdigit():o[-1]+='-'+w;continue
        if w.lower() in('e-tron','tron'):o.append('e-트론');continue
        names.MISS.clear();a,_=names.tr(w);MISS.update(names.MISS);x=names.tidy(' '.join('&' if z=='@and' else z for z in a if z not in('@in','@with')));o.append(x or w)
    return re.sub(r'\s+',' ',' '.join(o)).strip()
FIXK={'Luce':'루체','Benz Velo':'벨로','Evija':'에바이야','8-cylinder line':'8기통 라인','B10 Bi-Turbo':'B10 바이 터보','Chrysler TC by Maserati':'크라이슬러 TC 바이 마세라티','GTV and Spider':'GTV & 스파이더','Cerbera Speed 12':'서베라 스피드 12'}
DROP={'Dino 166 F2','Bertone Genesis',"Elvis Presley's pink Cadillac",'P4/5 by Pininfarina','FXX-K','Sweptail','series','Tipo 26','AMG C-Class DTM (W203)'}
FIXK.update({'Chiron':'시론','Divo':'디보','Bolide':'볼리드','Regera':'레게라','Agera':'아제라','Gemera':'제메라','One-77':'원-77','Sesto Elemento':'세스토 엘레멘토','DBS Superleggera':'DBS 슈퍼레제라','Levante':'르반떼','Huracán':'우라칸','Range Rover Evoque':'레인지로버 이보크','G-Class':'G 클래스','S-Class':'S 클래스','7 Series':'7 시리즈','Fenomeno':'페노메노','Valkyrie':'발키리','Range Rover':'레인지로버','Range Rover Sport':'레인지로버 스포츠','Range Rover (L460)':'레인지로버 L460'})
YEAR={'Defender':(1983,2016),'Valhalla':(2025,0),'Valkyrie':(2022,2025),'Pan America':(2020,0)}
WELL={l.split('|')[0].replace('_',' ') for l in open(W+'carx.txt')}
why=collections.Counter();G=[];pics={};MISS=collections.Counter();seen={}
KOB={b:[v[1]] for b,v in NEW.items()};KOB.update({b:[re.sub(r'\(.*','',EXB[b]['k']).strip()] for b in EXB if b in set(MK.values())})
for b,x in {'aston-martin':['애스턴 마틴'],'bmw':['BMW'],'mercedes-benz':['메르세데스-벤츠','메르세데스 벤츠','벤츠'],'mercedes-maybach':['마이바흐'],'volvo':['볼보'],'bmw-motorrad':['BMW'],'triumph-motorcycles':['트라이엄프'],'alpina-cars':['알피나','BMW 알피나'],'alfa-romeo':['알파 로메오','알파로메오'],'lamborghini':['람보르기니'],'porsche':['포르쉐'],'ferrari':['페라리']}.items():KOB[b]=KOB.get(b,[])+x
for u,c in (C.items() if isinstance(C,dict) else enumerate(C)):
    q=u.split('/')[-1];b=MK.get(c['mk'])
    if not b:why['maker']+=1;continue
    f=F.get(q,{});w=(WP.get(u) or {});B={x:(' ; '.join(z for z in v.split(' ; ') if not re.search(r'(?i)\((the )?(concept|prototype)',z)) or v) for x,v in (w.get('b') or {}).items()};t=(w.get('t') or c['n']).replace('_',' ');well=t in WELL or c['n'] in WELL
    if re.search(r'(?i)\b(concept|prototype|family|series of|engine|platform|vehicles?|list of|racing team|Formula|F1|GT3|GTE|LMP|Le Mans|WRC|DTM|R-GT|Cup|presidential|limousines? of|police|ambulance|bus|truck|van|tank|tractor|scooter|gearbox)\b',t+' '+' '.join(c['cls']+f.get('sub',[])[:0])) or not B and not f.get('ko'):why['not one car / no facts']+=1;continue
    cl=box(B,'Class');cat=box(B,'Category')
    if re.search(r'(?i)formula|grand prix|racing|group [0-9a-c]|sports prototype|le mans|rally',cl+' '+cat+' '+' '.join(f.get('sub',[]))) and not re.search(r'(?i)sports car|grand tourer|homologation|road',cl):why['race']+=1;continue
    if not well and (re.search(r'(?i)concept|prototype|commercial vehicle|\bvans?\b|\btrucks?\b(?!.*suv)|\bbus',cl+' '+box(B,'Body style')+' '+box(B,'Production')+' '+' '.join(f.get('sub',[]))) or re.search(r'(?<![\d,])1 (unit|car|built|produced|made|example)',box(B,'Production')) or [float(x) for x in f.get('made',[])]==[1.0]):why['one-off, van']+=1;continue
    pr=re.sub(r'\([^)]*\bas (the )?[A-Z][^)]*\)','',box(B,'Production','Model years'));ys=[int(y) for y in re.findall(r'\b(1[89]\d\d|20[0-2]\d)\b',pr)] or [int(y) for y in c['a']+c['b'] if re.fullmatch(r'\d{4}',str(y))]
    if not ys:why['year']+=1;continue
    y0,y1=min(ys),max(ys);now=bool(re.search(r'(?i)present|current',pr)) or y1>=2025
    if re.search(r'(?:19|20)\d\d\s?[–-]\s*$',pr.strip()):now=True
    bk=json.dumps(B,sort_keys=True)
    if B and bk in seen:why['same page']+=1;continue
    seen[bk]=1
    if y0<1886 or y0>2026:why['year']+=1;continue
    n=t
    for p in sorted({c['mk'],EXB.get(b,{}).get('n',''),NEW.get(b,('',))[0],c['mk'].replace(' Cars','').replace(' Motor Company','').replace(' Limited','').replace(' Motor','').replace(' Motorcycles Ltd','').replace(' Motorcycle Company','').replace(' Automotive','').replace(' Automobile',''),'BMW','Rolls-Royce','Mercedes-Benz','Mercedes','Jaguar','Land Rover'} if b in('bmw-motorrad','rolls-royce','mercedes-benz','mercedes-maybach','land-rover','jaguar') else {c['mk'],EXB.get(b,{}).get('n',''),NEW.get(b,('',))[0],c['mk'].replace(' Cars','').replace(' Motor Company','').replace(' Motorcycles Ltd','').replace(' Motorcycle Company','').replace(' Automotive','').replace(' Automobile','').replace(' Motor','')},key=len,reverse=True):
        if p and n.lower().startswith(p.lower()+' '):n=n[len(p)+1:].strip();break
    n=n.strip()
    if n in DROP or n in('Toyota iQ','Renault 5 E-Tech','Nissan Armada') or b=='bmw' and n.startswith('Mini'):why['left out']+=1;continue
    if b=='bmw' and n.startswith('Rolls-Royce '):b='rolls-royce';n=n[12:]
    if b=='land-rover' and re.match(r'(X[EFJK]\b|[EFI]-(Pace|Type)|Jaguar)',n):b='jaguar'
    if b=='bmw' and re.search(r'(?i)motorcycle|motorbike',' '.join(c['cls']+f.get('sub',[]))+cl):b='bmw-motorrad'
    if not well and re.search(r'(?i)commence|planned|upcoming|scheduled|to begin|expected',pr):why['not yet']+=1;continue
    if n in YEAR:y0,y1=YEAR[n][0],YEAR[n][1] or 2026;now=not YEAR[n][1]
    if len(n)<1 or len(n)>60:why['name']+=1;continue
    if re.fullmatch(r'\((.*)\)',n):n=n[1:-1]
    n=re.sub(r' and (?=\d)',' & ',n)
    k=''
    if f.get('ko'):
        k=re.sub(r'\s*\((자동차|차량|모터사이클|오토바이|차)\)$','',f['ko'][0])
        for p in sorted(KOB.get(b,[]),key=len,reverse=True):
            if k.startswith(p+' '):k=k[len(p)+1:];break
    if not re.search('[가-힣]',k):
        k2=kcar(n);k=k2 if re.search('[가-힣]',k2) else ''
    k=FIXK.get(n,k).replace('컨티넨털','컨티넨탈');k=k.replace('-페이스',' 페이스');k=re.sub(r'^(드 토마소|이스파노-수이자|재규어) (?=\S)','',k)
    if not re.search('[가-힣]',k):k=''
    if not k:
        # only letters and numbers: the kind of car makes it Korean ("250 LM 쿠페")
        k='';
    if len(k)==1:short=k
    else:short=''
    bs=box(B,'Body style')
    kinds=[(a,s) for a,r,s in BODY if re.search(r'(?i)'+r,bs)]
    kinds.sort(key=lambda z:re.search(r'(?i)'+next(r for a,r,s in BODY if a==z[0]),bs).start())
    if not kinds and re.search(r'(?i)\bSUV\b|crossover|4\s?[x×]\s?4|off-?road',bs+' '+cl):kinds=[('SUV','suv')]
    if n in('M4','M2','M8','SC','Eldorado','Cayman'):kinds=[('쿠페','coupe')]
    if well and not kinds and re.search(r'(?i)executive|luxury car|sedan|saloon',cl):kinds=[('세단','sedan')]
    moto=bool(re.search(r'(?i)motorcycle|motorbike',' '.join(c['cls']+f.get('sub',[])))) or b in('moto-guzzi','triumph-motorcycles','bimota','mv-agusta','norton','bmw-motorrad','ducati','harley-davidson')
    eng=engine(box(B,'PowertrainEngine','Engine'));elec='전기' in eng or bool(re.search(r'(?i)electric motor|battery electric|\bBEV\b',box(B,'Electric motor')+cl+' '.join(f.get('sub',[])))) and not eng
    end=0 if now else y1
    if moto:s='moto'
    elif end and end<=1996:s='classic'
    elif elec:s='ev'
    elif re.search(r'(?i)hyper|\(S\)|sports car',cl) and b in('bugatti','pagani','koenigsegg','rimac') :s='hypercar'
    elif kinds:s=kinds[0][1]
    else:why['kind']+=1;continue
    if not k:
        if re.fullmatch(r'[A-Za-z0-9 ./+&\'’()-]+',n):k=f"{re.sub(r'[()]','',n).replace(' and ',' & ').replace(' SUV','')} {kinds[0][0] if kinds and not moto else '모터사이클' if moto else '클래식카' if s=='classic' else '모델'}"
        else:why['kname']+=1;continue
    if short:k=f"{short} {kinds[0][0] if kinds else '모델'}"
    sp={}
    if eng:sp['엔진']=eng
    ly=layout(box(B,'Layout'))
    if ly and not moto:sp['구동']=ly
    if kinds and not moto:sp['차체']=', '.join(dict.fromkeys(a for a,_ in kinds))[:40]
    num=re.findall(r'(\d{1,3}(?:,\d{3})+|\d{1,6})\s?(?:units? )?(?:produced|made|built|units|examples|cars)\b',pr)
    if len(num)==1:sp['생산 대수']=f"{int(num[0].replace(',','')):,}대"
    elif len(f.get('made',[]))==1 and float(f['made'][0])>=1:sp['생산 대수']=f"{int(float(f['made'][0])):,}대"
    if len(set(f.get('spd',[])))==1:
        v=round(float(f['spd'][0])*3.6)
        if 60<=v<=500:sp['최고 속도']=f'{v}km/h'
    PW=re.sub(r'(?<=\d)[,.](?=\d{3}\b)','',box(B,'Power output'));po=re.search(r'(?<!\d)(?:(\d{2,4})\s?[–-]\s?)?(\d{2,4})\s?PS\b',PW);kw=re.search(r'(\d{2,4})\s?kW',box(B,'Power output'))
    if po and len(re.findall(r'(?<!\d)(\d{2,4})\s?PS\b',PW))==1:sp['출력']=(f'{int(po[1]):,}–' if po[1] and int(po[1])<int(po[2]) else '')+f'{int(po[2]):,}PS'
    L_,W_,H_=(mm(box(B,x)) for x in('Length','Width','Height'))
    if L_ and W_ and H_ and 1500<L_<7500 and 800<W_<2500 and 700<H_<2800 and not moto:sp['크기']=f'길이 {L_:,} x 너비 {W_:,} x 높이 {H_:,}mm'
    d=re.sub(r'\([^)]*\)','',box(B,'Designer','Designers'));d=[x.strip() for x in re.split(r' ; |, | and ',d) if x.strip()]
    if d and len(', '.join(d[:2]))<=48 and all(re.fullmatch(r"[A-Za-zÀ-ž .'’-]{4,40}",x) for x in d[:2]):sp['디자이너']=', '.join(d[:2])
    a=box(B,'Assembly');a=[v for x,v in CTRY.items() if re.search(r'(?i)\b'+x+r'\b',a)]
    if a:sp['생산지']=', '.join(dict.fromkeys(a))[:40]
    if len(sp)<(1 if well else 2):why['few facts']+=1;continue
    L=LIC.get('File:'+c['img']) or LIC.get(c['img'])
    pic=None
    if L and L.get('ok') and L.get('width',0)>=960 and L.get('height',0)>=500 and re.search(r'(?i)\.(jpe?g|png|webp)$',c['img']) and .9<=L['width']/L['height']<=2.4 and not L.get('personality_rights_notice'):
        m=re.match(r'https://upload\.wikimedia\.org/wikipedia/commons/([0-9a-f]/[0-9a-f]{2})/(.+)$',L['original'])
        if m:pic=[f'https://upload.wikimedia.org/wikipedia/commons/thumb/{m[1]}/{m[2]}/{{w}}px-{m[2]}',re.sub(r'\s+',' ',L.get('author') or '').strip()[:120] or '저작자 표시 없음',L['license_used'],licurl(L['license_used']),L['page']]
    if (b,nrm(n)) in have or (b,nrm(n)) in seen:why['have']+=1;continue
    seen[b,nrm(n)]=1
    i=slug(f'{b}-{n}')[:58].strip('-')
    if i in ids:i=(i[:52]+f'-{y0}').strip('-')
    if i in ids:why['id']+=1;continue
    ids.add(i)
    kd='모터사이클' if moto else kinds[0][0] if kinds else '자동차'
    ro=lambda w:'예요' if w[-1]=='V' or (ord(w[-1])-44032)%28==0 else '이에요'
    note=(f'{y0}년에 나온 {kd}{ro(kd)}.' if y0==y1 or now else f'{y0}년부터 {y1}년까지 만든 {kd}{ro(kd)}.')
    if now:note=f'{y0}년에 나와 지금도 만드는 {kd}{ro(kd)}.'
    it=dict(id=i,b=b,n=n,k=k[:60],c='car',s=s,g=['U'],fx=1,p=0,np=1,spec=dict(list(sp.items())[:9]),src=(f"https://en.wikipedia.org/wiki/{quote(w['t'].replace(' ','_'),safe='()_,-.~:')}" if w.get('t') else f'https://www.wikidata.org/wiki/{q}'),note=note,y=y0)
    if end:it['end']=end
    if pic:pics[i]=pic
    G.append(it)
mk=collections.Counter(x['b'] for x in G)
G=[x for x in G if x['b'] in EXB or mk[x['b']]>=2]
open(OUT+'g2car.products.jsonl','w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in G)+'\n')
BR=[dict(id=b,n=v[0],k=v[1],co=v[2],y=None,tier=v[3],web=v[4],alias=[v[1],v[0].lower()],line=v[5],sig=[],src=[v[4] or f'https://en.wikipedia.org/wiki/{quote(v[0].replace(" ","_"))}'],fx=1) for b,v in NEW.items() if any(x['b']==b for x in G) and b not in EXB]
open(OUT+'g2car.brands.jsonl','w').write('\n'.join(json.dumps({k:v for k,v in x.items() if v is not None or k=='y'},ensure_ascii=False) for x in BR)+'\n')
R=json.load(open(OUT+'roster.json'));R['g2car']={'target':0,'brands':[f"{x['id']}|{x['n']}" for x in BR]};json.dump(R,open(OUT+'roster.json','w'),ensure_ascii=False,indent=1)
json.dump(pics,open(W+'car_pics.json','w'),ensure_ascii=False)
json.dump(MISS,open(W+'car_miss.json','w'),ensure_ascii=False)
print(len(G),'with picture',sum(1 for x in G if x['id'] in pics),why,collections.Counter(x['s'] for x in G),len(BR),'new makers; words missing',len(MISS))
