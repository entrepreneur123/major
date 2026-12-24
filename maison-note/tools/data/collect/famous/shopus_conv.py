# the famous houses' own shops read in full (.work/lux/shopus/*.jsonl, won prices in .work/lux/shopus_kr/*.json) -> tools/data/catalog/so.products.jsonl, zzsso.patches.jsonl, .work/lux/cand_so.json
# the work itself is shopkr_conv.py; what differs is said here: which shops, their currency, how many of each. -n seed = only show a sample
import re,json,glob,os,sys,collections,statistics
s=open('.work/lux/shopkr_conv.py').read()
for a,b in(('.work/lux/shopkr/','.work/lux/shopus/'),('sk.products.jsonl','so.products.jsonl'),('sk_prev.jsonl','so_prev.jsonl'),('zzssk.patches.jsonl','zzsso.patches.jsonl'),('cand_sk.json','cand_so.json'),('pub_sk.json','pub_so.json'),('.work/lux/sk_kinds.json','.work/lux/so_kinds.json'),("AT='2026.12.23 확인'","AT='2026.12.24 확인'"),(".work/lux/sp/{b}@{h}.json",".work/lux/us/sp/{b}@{h}.json")):
    assert a in s,a;s=s.replace(a,b)
LEVEL=set();FX={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1500.0,'AED':363.06};NAT={'AED':'아랍에미리트','USD':'미국','EUR':'유럽','GBP':'영국','CHF':'스위스'}
NOTL={'bluemercury','kith'}
head,main_=s.split("KO={",1)
# the shops: the house each belongs to as our own entries say
import collections as C_
sys.path[:0]=['.work/lux','.work'];import mk
own=C_.defaultdict(C_.Counter);base=[json.loads(l) for l in open('.work/cur_base.jsonl')]
for p in base:
    m=re.match(r'https://([^/]+)/',p.get('src') or '')
    if m:own[m[1]][p['b']]+=1
BR={'www.gurhan.com':'gurhan','www.rojaparfums.com':'roja'};SH={};CUR_={};PG={};PGH=set()
names_={json.loads(l)['id'] for f in glob.glob('tools/data/catalog/*.brands.jsonl') for l in open(f) if l.strip()}
for f in sorted(glob.glob('.work/lux/shopus/*.jsonl')):
    h=os.path.basename(f)[:-6];b=own[h].most_common(1)[0][0] if own[h] else BR.get(h)
    if b not in names_ and b not in {p['b'] for p in base}:continue
    kr=f'.work/lux/shopus_kr/{h}.json';kr=json.load(open(kr)) if os.path.exists(kr) else {}
    SH[h]=b;CUR_[b]=('KRW',kr) if kr else (json.loads(open(f).readline()).get('cur') or 'USD',{})
# the currency is what the entries we already checked say, where the shop itself does not
for f in sorted(glob.glob('.work/lux/pgshop/*.jsonl')): # houses whose pages were read one by one (pages_shop.py)
    b=os.path.basename(f)[:-6];r0=json.loads(open(f).readline() or '{}')
    if b[:6] in('level+','bloom+'):b=b[6:];LEVEL.add(b)
    if b in('parmigiani','ulysse-nardin','h-moser','girard-perregaux','david-yurman'):continue # the watches are done by kr_open.py; David Yurman stands below the level of the app
    if r0:
        PG.setdefault(b,{}).update({x['handle']:x for x in map(json.loads,open(f))});SH[r0['h']]=b;PGH.add(r0['h']);CUR_[b]=(r0['cur'],{k_:[(x_['v'][0][1],x_['v'][0][2])] for k_,x_ in PG[b].items()} if r0['cur']=='KRW' else {})
G={'__name__':'shopus'}
exec(compile(head,'head','exec'),G)
SRCF=lambda h:f'.work/lux/pgshop/{h}.jsonl' if h[:6] in('level+','bloom+') else f'.work/lux/pgshop/{SH[h]}.jsonl' if h in PGH else f'.work/lux/shopus/{h}.jsonl'
_an=lambda t:re.sub('[^a-z0-9]','',(t or '').lower())
sys.path.insert(0,'.work/lux');import pages_shop_codes as PC
from urllib.parse import unquote as _Q
LV={b:[(k,_an(k)) for k in PG[b]] for b in LEVEL}
for p in G['CUR']: # the article number of the shop stands in the address or the name of the entry we have
    if p['b'] in LEVEL:
        s_=_an(_Q((p.get('src') or '').split('?')[0].rstrip('/').split('/')[-1]));q_=_an(p['n'])
        for k,a in LV[p['b']]:
            if len(a)>7 and (a in s_ or a in q_):G['BYH'][p['b']].setdefault(k,p);break
for p in G['CUR']: # what we have of these houses, found by the number in the address
    if p['b'] in PG and p['b'] not in LEVEL:
        m=re.search(PC.CODE[p['b']].replace('$',r'(?:\?.*)?$'),_Q((p.get('src') or '').rstrip('/')+('/' if p['b']=='parmigiani' else '')))
        k=m[1].lower() if m else ''
        if k in PG[p['b']]:G['BYH'][p['b']].setdefault(k,p)
        elif p['b'] in('h-moser','girard-perregaux','ulysse-nardin','dinh-van'):
            for k in PG[p['b']]:
                if len(_an(k))>5 and (_an(k) in _an(p.get('src')) or _an(k) in _an(p['n']+p['k'])):G['BYH'][p['b']].setdefault(k,p);break
# the same number at the end of the address, in another language or a later version: the piece we have
_tl=lambda b,h:(lambda m:re.sub(r'v\d+(?:-\d+)?$','',m[1]) if m and b=='diptyque' else m[1] if m and re.search(r'\d{3}',m[1]) else None)(re.search(r'-([a-z0-9_]{6,}(?:-\d)?)$' if b=='diptyque' else r'-([a-z0-9]{4,}(?:_[a-z0-9]+)+|[a-z]*\d[a-z0-9]{7,})$',h))
_T=C_.defaultdict(dict)
for p in G['CUR']:
    m=re.search(r'/products/([^/?#]+)',_Q(p.get('src') or ''))
    if m and _tl(p['b'],m[1].lower()):_T[p['b']].setdefault(_tl(p['b'],m[1].lower()),p)
_n=0
for h_,b_ in SH.items():
    if h_ in PGH or not _T.get(b_):continue
    for x_ in map(json.loads,open(f'.work/lux/shopus/{h_}.jsonl')):
        k_=x_['handle'].lower();t_=_tl(b_,k_)
        if t_ and t_ in _T[b_] and k_ not in G['BYH'][b_]:G['BYH'][b_][k_]=_T[b_][t_];_n+=1
print(_n,'found by the number at the end of the address')
G['SHOP']=SH
main_="KO={"+main_
main_=re.sub(r"^KO=\{.*$","KO=set();EUR=set()",main_,count=1,flags=re.M);main_=re.sub(r"^CAP=\{.*$","CAP=CAPS",main_,count=1,flags=re.M)
CAPS={'www.tomfordbeauty.com':60,'rene-caovilla':240,'gianvito-rossi':300,'aquazzura':360,'mikimoto':480,'canali':480,'churchs':140,'roja':110,'amouage':110,'testoni':50,'lanvin':400,'jimmy-choo':420,'manolo-blahnik':260,'missoni':300,'courreges':420,'david-yurman':320,'dinh-van':260,'jacob-co':60,'saint-louis':200,'kilian':120,'cle-de-peau':140,'graff':320,'parmigiani':90,'ulysse-nardin':220,'h-moser':100,'girard-perregaux':100,'elie-saab':200,'emilia-wickstead':80,'altuzarra':90,'jacques-marie-mage':80,'isaia':110,'amina-muaddi':90,'agnona':90,'malo':70,'metier':83,'serapian':80,'ermanno-scervino':100,'david-koma':80,'sergio-rossi':60,'marco-bicego':100,'vhernier':80,'mellerio':90,'jessica-mccormack':90,'pasquale-bruni':90,'stephen-webster':80,'colombo':90,'lardini':90,'andrea-wazen':40,'sophie-bille-brahe':80,'yoko-london':60,'huntsman':60,'assouline':60,'cutler-and-gross':90,'malone-souliers':70,'globe-trotter':80,'tom-ford':700,'akris':420,'kiton':380,'khaite':420,'schiaparelli':320,'oscar-de-la-renta':320,'gabriela-hearst':360,'erdem':320,'bally':380,'the-attico':260,'yohji-yamamoto':420,'sacai':280,'issey-miyake':420,'diptyque':200,'smythson':240,'st-dupont':280,'asprey':300,'garrard':220,'boodles':280,'lalique':280,'royal-copenhagen':200,'proenza-schouler':280,'mugler':200,'rabanne':200,'simone-rocha':220,'altuzarra':200,'yves-salomon':240,'moorer':200,'david-webb':200,'verdura':160,'poiray':200,'anita-ko':200,'linda-farrow':200,'oliver-peoples':200,'moschino':240,'jm-weston':200,'crockett-jones':200,'bell-ross':200,'gurhan':140,'jennifer-meyer':140,'suzanne-kalan':140,'jl-coquet':100,'lobjet':120,'wedgwood':140,'waterford':140,'nymphenburg':80,'augarten':100}
# one price for all: the won price of the Korean market when the shop has one, else its own currency
main_=main_.replace('''def price(b,x):
    """the list price in the shop's currency (before a reduction), 0 when only a reduced one is known"""
''','''def price(b,x):
    """the list price in the shop's currency (before a reduction), 0 when only a reduced one is known"""
    cu,kr=CURS[b];q=kr.get(x['handle'])
    if cu=='KRW':
        if not q:return 0
        P=[max(float(a or 0),float(c or 0)) for a,c in q if float(a or 0)>0];p=min(P) if P else 0
        return p if p>=10000 else 0
''',1)
assert 'CURS[b]' in main_
main_=main_.replace("cur='EUR' if b in EUR else 'KRW'","cur=CURS[b][0]")
main_=main_.replace("it.update(p=int(round(e['p']*1428.57/1000)*1000),pAt=AT,pSrc='브랜드 공식 온라인 스토어의 유럽 가격',fp=[int(e['p']) if e['p']==int(e['p']) else e['p'],'EUR'])","it.update(p=int(round(e['p']*FX[e['cur']]/1000)*1000),pAt=AT,pSrc=f\"브랜드 공식 온라인 스토어의 {NAT[e['cur']]} 가격\",fp=[int(e['p']) if e['p']==int(e['p']) else e['p'],e['cur']])")
assert "NAT[e['cur']]" in main_
main_=main_.replace("(e['p']*(1428.57 if cur=='EUR' else 1))","(e['p']*(FX.get(cur,1)))")
# prices of the entries we had, in the shop's own currency too
main_=main_.replace("            if cur=='KRW':z['src']=","            elif p and cur!='KRW' and (not y.get('p') or y.get('fp') and y['fp'][1]==cur and abs(y['fp'][0]-p)>.5 and .5*y['fp'][0]<=p<=2*y['fp'][0]):z=dict(p=int(round(p*FX[cur]/1000)*1000),pAt=AT,pSrc=f'브랜드 공식 온라인 스토어의 {NAT[cur]} 가격',np=None,fp=[int(p) if p==int(p) else p,cur])\n            if cur=='KRW' and z:z['src']=",1)
assert "elif p and cur!='KRW'" in main_
main_=main_.replace("lim=min(CAP.get(b,100),max(60,int(.62*len(E))))","lim=min(CAP.get(h,CAP.get(b,48)),max(40,int(.8*len(E))))",1)
main_=main_.replace("json.dump({'p':P,'cur':'KRW','h':h}","json.dump({'p':P,'cur':CURS[b][0],'h':h}",1)
for a_ in ("u.split('?')[0]+'?width={w}'",):assert main_.count(a_)==2,main_.count(a_);main_=main_.replace(a_,'IMW(u)')
IMW=lambda u:re.sub(r'width=\d+,height=\d+','width={w}',u) if 'levelshoes' in u else u.split('?')[0]+'?width={w}' if 'cdn.shopify' in u or '/cdn/shop' in u else u.replace('&amp;','&')
main_=main_.replace("it['src']=f\"https://{e['h']}/{r['pre']}products/{quote(r['h'])}\"","it['src']=quote(unquote(PG[e['b']][r['h']]['url']),safe=\":/?&=%,;+@!$()*~#-._\") if r['h'] in PG.get(e['b'],{}) else f\"https://{e['h']}/{r['pre']}products/{quote(r['h'])}\"",1);assert 'PG[e' in main_
main_=main_.replace("pSrc=f\"브랜드 공식 온라인 스토어의 {NAT[e['cur']]} 가격\"","pSrc=PSRC(e['b'],e['cur'],e['h'])").replace("pSrc=f'브랜드 공식 온라인 스토어의 {NAT[cur]} 가격'","pSrc=PSRC(b,cur,h)");assert main_.count('PSRC(')==2
PSRC=lambda b,c,h='':'정식 취급점 레벨슈즈(두바이)의 가격' if h[:6]=='level+' else '블루밍데일스 UAE의 가격' if h[:6]=='bloom+' else '브랜드 공식 온라인 스토어의 '+('한국 가격' if b=='missoni' else '스위스 가격 (부가세 제외)' if b=='h-moser' else NAT[c]+' 가격')
mk.DEF.update({'cle-de-peau':'skincare','kilian':'niche','saint-louis':'glassware'})
main_=main_.replace("new=[e for e in new if e['p'] and (e['spec'] or e['mt'] or e['cl'])]","new=[e for e in new if e['p']*FX.get(cur,1)<2e10 and e['p'] and (e['spec'] or e['mt'] or e['cl'] or e['c']=='beauty')]",1);assert "e['c']=='beauty')]" in main_
G.update(PG=PG,IMW=IMW,PSRC=PSRC)
main_=main_.replace("f=f'.work/lux/shopus/{h}.jsonl'","f=SRCF(h)");G['SRCF']=SRCF
G.update(CURS=CUR_,CAPS=CAPS,FX=FX,NAT=NAT)
main_=main_.replace("new.sort(key=lambda e:(not e['av'],","new=[e for e in new if not e.get('lat') or b in LATOK];new.sort(key=lambda e:(e.get('lat',False),not e['av'],",1);assert 'LATOK' in main_
G['LATOK']=LEVEL|set('canali churchs tom-ford rene-caovilla gianvito-rossi aquazzura mikimoto manolo-blahnik kilian cle-de-peau jimmy-choo lanvin courreges missoni david-yurman dinh-van graff saint-louis parmigiani ulysse-nardin h-moser girard-perregaux jacob-co khaite gabriela-hearst proenza-schouler akris schiaparelli erdem oscar-de-la-renta kiton bally yohji-yamamoto'.split())
main_=main_.replace("E=(korean if b in KO else english)(b,h,L)","E=PRE[h]",1);assert 'PRE[h]' in main_
CAPS.update({b:1200 for b in LEVEL});exec(compile(main_,'shopus','exec'),G)
from multiprocessing import Pool
TI={'gurhan':(r'(?i)^gurhan\s+(mens\s+)?',''),'moschino':(r'(?i)^moschino\s+',''),'lalique':(r'(?i)\s*\blalique\b\s*',' '),'marni':(r'(?i)^marni\s+','')}
EYE={'barton-perreira','leisure-society','jacques-marie-mage','linda-farrow','oliver-peoples','cutler-and-gross'};KEEP={'cle-de-peau':('beauty',),'kilian':('beauty','home'),'saint-louis':('home',),'graff':('jewelry','watch'),'dinh-van':('jewelry',),'david-yurman':('jewelry','watch','acc'),'jacob-co':('jewelry','watch'),'bell-ross':('watch',),'gurhan':('jewelry',),'david-webb':('jewelry',),'verdura':('jewelry',),'anita-ko':('jewelry',),'jennifer-meyer':('jewelry',),'suzanne-kalan':('jewelry',)}
LATIN=re.compile(r"[A-Za-zÀ-ÿ]{3,}")
lat=lambda k:any(not re.search(r'\d',w) and w not in('RTW','PVC','XXL','XXS','III','VII','MOP','GMT','TRO','USB','AND') for w in re.findall(r"[A-Za-zÀ-ÿ0-9'\-]{3,}",re.sub(r'\([^()]*\)$','',k)) if LATIN.search(w))
def one(h):
    b=G['SHOP'][h];f=SRCF(h);G['REP'].clear();G['why'].clear();L=[json.loads(l) for l in open(f)]
    for x in L:
        if b in TI:x['t']=re.sub(*TI[b],x['t']).strip() or x['t']
        x['t']=re.sub(r'(?i)^([A-Z])',lambda m:m[1].upper(),x['t'])
    if b in('roja','amouage','tom-ford','diptyque','creed','kilian'):
        for x in L:x['t']=re.sub(r'\b(Hand|Body|Night|Day|Eye|Shaving|Face) Cream\b',r'\1 Crème',x['t'])
    L=[x for x in L if not ((b,x.get('vendor')) in {('moschino','Love Moschino'),('wedgwood','ROYAL ALBERT'),('stefano-bemer','Vestrucci')} or b=='wedgwood' and re.search('(?i)^royal albert',x['t']))] # another house, or a line below the level
    if b=='roja':L=[x for x in L if not re.search('(?i)art of layering|decanter',x['t'])]
    if b=='bell-ross':L=[x for x in L if not re.search(r'(?i)bracelet|strap|buckle|boucle|leather$',x['t'])]
    E=G['english'](b,h,L);X={x['handle']:x for x in L};O=[]
    for e in E:
        x=X[e['st']] if e['st'] in X else {};q=(x.get('ty') or '')+' '+' '.join(x.get('tags') or [])+' '+e['n']
        if b in EYE:
            if e['s'] in('necklace','wallet','ring') :pass
            elif re.search(r'(?i)case|cloth|chain|cord|lens',e['n']):continue
            else:
                s_='sunglasses' if re.search(r'(?i)\bsun',q) else 'glasses' if re.search(r'(?i)optical|eyeglass|\brx\b|eyewear|frame',q) else e['s'] if e['s'] in('sunglasses','glasses') else None
                if not s_:continue
                if e['s'] not in('sunglasses','glasses'):e['k']=re.sub(r' (데스크 소품|오브제|티웨어|테이블웨어)$',' 선글라스' if s_=='sunglasses' else ' 안경',e['k'])
                e['s'],e['c']=s_,'acc'
        if b=='graff' and e['spec'].get('소재'):e['spec']['소재']=re.sub(r'\b\d+K ','',e['spec']['소재']) # '0.10 carat' is no fineness
        if b in KEEP and e['c'] not in KEEP[b]:continue
        if b in('waterford','wedgwood','royal-copenhagen','augarten','jl-coquet','nymphenburg','saint-louis','lalique','lobjet') and e['c']=='beauty' and not re.search(r'(?i)candle|diffuser|fragrance|perfume|parfum|soap|lotion|scent|incense|spray|eau de|wash|cream',e['n']):e['s'],e['c']='vase','home'
        if re.search(r'(?i)\bb[ée]b[ée]\b|\bbaby (shoe|bootie|bib|blanket|grow|cup|spoon)|\binfant|\btoddler',e['n']):continue
        if re.search(r'(?i)\btea set\b|teapot|tea cup|teacup',e['n']) and e['c'] in('bag','home','acc'):e['s'],e['c']='teaware','home'
        if x.get('kd'):e['s']=x['kd'];e['c']=mk.CAT[x['kd']]
        for a_,v_ in (x.get('sp') or {}).items():
            if a_=='소재' and e['c'] in('jewelry','watch'):
                e['spec']['소재']=', '.join([v_]+[z for z in e['spec'].get('소재','').split(', ') if z and '골드' not in z and z!=v_]);m_={'화이트 골드':'wg','옐로 골드':'yg','로즈 골드':'rg','플래티넘':'platinum','티타늄':'titanium'}[v_];e['mt']=[m_]+[z for z in e['mt'] if z not in('yg','wg','rg','platinum',m_)];e['cl']=[{'wg':'silver','yg':'gold','rg':'rosegold','platinum':'silver','titanium':'grey'}[m_]]
            else:e['spec'].setdefault(a_,v_)
        q_=re.search(r'(\d+(?:\.\d+)?)캐럿',e['spec'].get('보석','')) # a weight that is not in the text as it stands (832.50 ct read as .50) is left out
        if q_ and float(q_[1]) not in {float(z.replace(',','')) for z in re.findall(r'(?<![\d.,])(?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?|(?<![\d.,])\.\d+',re.sub('<[^>]+>',' ',(x.get('body') or ''))+' '+e['n'])}:e['spec'].pop('보석')
        e['n']=e['n'].replace('SacDeJour','Sac de Jour')
        if x.get('t0'):e['n']=x['t0'][:60] if len(x['t0'])<=60 else e['n'].replace('Crème','Cream')
        if e['c']=='beauty' and re.search(r'(?i)\brouge\b',e['n']):e['k']=re.sub('(?<![가-힣])레드(?![가-힣])','루쥬',e['k'],count=1)
        if b=='alexander-mcqueen' and 'Manta' in e['n']:e['k']=e['k'].replace('블랭킷','만타')
        if b=='roger-vivier':e['n']=e['n'].replace('VivInTheCity',"Viv' in the City")
        if b=='amouage':
            m_=re.search(r'(?i)\b(wo)?man\b',e['n']);e['k']=re.sub(r' \([A-Z-]+\)$','',e['k']);w_=(' 우먼' if m_ and m_[1] else ' 맨') if m_ else ''
            if w_ and not re.search('우먼|(?<![가-힣])맨(?![가-힣])',e['k']):e['k']=re.sub(r'^(\S+)',lambda q:q[1]+w_,e['k'],count=1) if e['c']=='beauty' else e['k']
            if e['k'].endswith(' 핸드'):e['k']+=' 크림'
        LF_={'Jacquemus':'자크뮈스','The Attico':'디 아티코','Dries Van Noten':'드리스 반 노튼','Magda Butrym':'마그다 부트림'}.get(x.get('vendor')) if b=='linda-farrow' else None # glasses made for another house
        if LF_ and LF_ not in e['k']:e['k']=LF_+' '+e['k'];e['n']=(x['vendor']+' '+e['n'])[:90] if x['vendor'] not in e['n'] else e['n']
        if b=='mikimoto':e['k']=re.sub('^모션 (.*?) 펄$',r'펄스 인 모션 \1',re.sub(r'^모션 (?!.* 펄$)','펄스 인 모션 ',e['k'])) if 'Pearls in Motion' in e['n'] else e['k']
        if b=='tom-ford' and re.search(r'(?i)\brobes?$',e['n']):e['k']=re.sub('드레스(?: 라운지웨어)?$','로브',e['k'])
        if re.search('(?i)grain de poudre',e['n']):e['k']=re.sub('그레인 (?:드 )?푸드르','그랭 드 푸드르',e['k'])
        if b=='loewe':e['k']=e['k'].replace('더블 선글라스','더블 L 선글라스').replace('월 선글라스','훨 선글라스')
        if b=='saint-laurent' and 'Cinq A Sept' in e['n']:e['n']=e['n'].replace('Le Cinq A Sept','Le 5 à 7').replace('Cinq A Sept','Le 5 à 7');e['k']=re.sub(r'^.*?(?=비 |베아 |호보|숄더|토트|스몰|라지|미니|수플|백|클러치|벨트|파우치|버킷)','르 5 아 7 ',e['k'],count=1).replace('르 5 아 7 비 ','르 5 아 7 베아 ')
        if 'trucker' in e['n'].lower() and re.search('(?i)jacket|giacca',e['n']) and e['s'] in('cap','hat'):e['s'],e['c']='blouson','clothing';e['k']=re.sub(' 캡$','',e['k'])
        if b=='asprey' and re.search(r'(?i)dress studs?\b',e['n']):e['s'],e['c']='cuff','acc'
        e['k']=re.sub(r' 데스크 소품$','' if b!='assouline' else ' 아트북',e['k'])
        if b=='smythson':e['k']=re.sub(r' 가구$','',e['k'])
        e['k']=re.sub(r'^\d+ ?/ ','',e['k'])
        e['k']=re.sub(r'(?<!\S)(\S{2,}) \1(?!\S)',r'\1',e['k'])
        e['k']=e['k'].replace('원 카인드','원 오브 어 카인드')
        e['k']=re.sub('원 피스','원피스',re.sub('원 숄더','원숄더',re.sub('컷 아웃','컷아웃',re.sub('커버 업','커버업',e['k']))))
        if re.search('(?i)cashmere|cachemire',e['n']) and e['c'] in('clothing','acc') and 'cashmere' not in (e.get('mt') or []) and not re.search('(?i)leather|suede|calf|daim',e['n']): # the name says cashmere
            e['mt']=(e.get('mt') or [])+['cashmere'];q_=e['spec'].get('소재','')
            if '%' not in q_ and '캐시미어' not in q_:e['spec']['소재']=(q_+', ' if q_ else '')+'캐시미어'
        w_=e['k'].split()
        if len(w_)>2 and w_[-1] in w_[:-1] and e['c']!='jewelry':e['k']=' '.join(w_[:-1]) # the last word again
        e['lat']=lat(e['k']);O.append(e)
    return h,O,list(G['REP']),dict(G['why'])
if __name__=='__main__':
    hs=sorted(G['SHOP'],key=lambda h:-os.path.getsize(SRCF(h)));PRE={};RP=[]
    with Pool(4) as p:
        for h,E,r,w in p.imap_unordered(one,hs):PRE[h]=E;RP+=r;G['why'].update(w)
    G['PRE']=PRE;G['SHOP']={h:b for h,b in G['SHOP'].items()};G['main']()
    for r in RP:print('REP',r)
