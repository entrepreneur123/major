# pages of the famous houses read by kr_big.py -> kb.products.jsonl (new), zzskb.patches.jsonl (facts, prices and pictures for the ones we had), .work/lux/cand_big.json
import json,re,glob,collections,sys,html,os
from urllib.parse import unquote as Q,quote
sys.path[:0]=['.work/lux','.work'];src=open('.work/lux/kr_conv.py').read();exec(src[:src.index("CODE={")]);import giv_ko as GIV # cols, mats, clean, comp, size, title, uq, nz …
OUTS={'kb','ko','lx','pk'};BIG=['van-cleef','cartier','rolex','tudor','brioni','prada','miu-miu','bottega-veneta','balenciaga','alexander-mcqueen','givenchy','breitling','hublot','breguet']
try:MINE={json.loads(l)['id'] for l in open(OUT+'kb.products.jsonl')}
except FileNotFoundError:MINE=set()
CUR=[json.loads(l) for l in open('.work/cur0.jsonl')];IDS={p['id'] for p in CUR};CUR=[p for p in CUR if p['b'] in BIG] # cur0: the catalogue as it stands without kb and zzkb
FX={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CAD':925.93};WH={'USD':'미국','EUR':'유럽','GBP':'영국','CAD':'캐나다'}
nr=lambda t:re.sub(r'[^A-Z0-9]','',(t or '').upper())
REF={'breitling':r'/([A-Z0-9]{8,})/$','hublot':r'/watches/[^/]+/([^/]+)$','breguet':r'/([^/]+)$','van-cleef':r'/(vc[a-z0-9]{6,10})---','cartier':r'-((?:CR)?[A-Z0-9]{6,12})\.html$','rolex':r'/(m\d[0-9a-z]+-\d{4})$','tudor':r'/(m\d[0-9a-z]+-\d{4})$','brioni':r'-([A-Z0-9]{10,})$','prada':r'/([A-Z0-9]{5,}_[A-Z0-9]+)_[A-Z0-9_]+$','miu-miu':r'/([A-Z0-9]{5,}_[A-Z0-9]+)_[A-Z0-9_]+$','bottega-veneta':r'-([A-Z0-9]{9,})\.html$','balenciaga':r'-([A-Z0-9]{9,})\.html$','alexander-mcqueen':r'-([A-Z0-9]{9,})\.html$','givenchy':r'/([A-Z0-9]{8,})-[A-Z0-9]+\.html$'}
STY={'bottega-veneta':lambda c:c[:-4],'balenciaga':lambda c:c[:-4],'alexander-mcqueen':lambda c:c[:-4],'brioni':lambda c:c[:-4] if len(c)>12 else c}
GOLD=lambda t:t.replace('마더오브펄','마더 오브 펄').replace('어벤츄린','어벤추린').replace('옐로우 골드','옐로 골드').replace('플래티늄','플래티넘').replace('핑크골드','핑크 골드')
heel=lambda u:(re.search(r'_F_([A-Z]*\d{2,4}[A-Z]?)$',Q(u or '')) or [0,''])[1] # the heel stands at the end of a Prada address
no=collections.Counter();O=[];BAD=[]
def near(x):return re.sub(r'(\s*·\s*)+',' · ',x['x'])
def after(t,k,n=60):
    m=re.search(re.escape(k)+r' · ([^·]{1,'+str(n)+r'}?) ·',t);return m[1].strip() if m else ''
def offers(p):
    of=p.get('offers') or {};of=of[0] if isinstance(of,list) and of else of if isinstance(of,dict) else {}
    if not of:
        v=p.get('hasVariant') or [];v=v if isinstance(v,list) else [v]
        for y in v:
            q=y.get('offers') if isinstance(y,dict) else None;q=q[0] if isinstance(q,list) and q else q
            if q:of=q;break
    try:a=float(str(of.get('price') or of.get('lowPrice') or 0))
    except ValueError:a=0
    return a,of.get('priceCurrency') or ''
def pics(p,x,rx=None,n=7):
    im=p.get('image') or [];im=im if isinstance(im,list) else [im];im=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in im];im=[i for i in im if isinstance(i,str) and i.startswith('http')]
    if rx:im+=[i for i in x['im'] if re.search(rx,Q(i))]
    if not im and x['og'].get('og:image','').startswith('http') and not re.search('(?i)logo',x['og']['og:image']):im=[html.unescape(x['og']['og:image'])]
    o=[];s=set()
    for i in im:
        i=quote(re.split(r'["<>]',html.unescape(i))[0].rstrip(','),safe="%:/?&=,;+@!$'()*~#._-");k=re.sub(r'\?.*$|/_jcr_content.*$','',i)
        if k in s or re.search(r'(?i)\.svg|icon|placeholder|logo',i):continue
        s.add(k);o.append(i)
    return o[:n]
VW={}
for f in glob.glob('.work/lux/views/*.jsonl'):
    for l in open(f):z=json.loads(l);VW[z['u']]=z['im']
def kpics(p,x,u):
    if VW.get(u):return VW[u][:8]
    'every view of this very reference (the letter at the end of the file name tells the view), in the middle size'
    c=(re.search(r'-?([A-Z0-9]{12,})\.html$',Q(u)) or [0,'~'])[1];o={}
    for i in x['im']:
        m=re.search(r'\.dam\.kering\.com/asset/[^/]+/(?:Medium|eCom|Original-Ecom)/'+c+r'_([A-Z]+\d?)\.jpg',i)
        if m and (m[1] not in o or '/Medium/' in i):o[m[1]]=re.sub('/(eCom|Original-Ecom)/','/Medium/',i)
    return (list(o.values()) or [re.sub('/(eCom|Original-Ecom|Large)/','/Medium/',i) for i in pics(p,x)])[:8]
def sane(sp):
    'a value that cannot be what its label says is left out'
    for k,v in list(sp.items()):
        v=str(v or '')
        if v.strip() in(k,'-','없음') or re.search('[ぁ-ヿ]',v) or re.search(r'[$₩€£]|https?:|다\.$|습니다|{|}',v) or v.count('(')!=v.count(')'):sp.pop(k);continue
        if k=='케이스':
            n=[float(z) for z in re.findall(r'\d+(?:\.\d+)?',v.split('두께')[0])];t=re.search(r'두께 ([\d.]+)mm',v)
            if not n or not all(8<=z<=70 for z in n):sp.pop(k);continue
            if t and (not 2<=float(t[1])<=26 or float(t[1])==n[0]):sp[k]=v.split(', 두께')[0]
        elif k=='파워 리저브':
            n=re.search(r'(\d+) ?(시간|일)',v)
            if not n or n[2]=='시간' and not 20<=int(n[1])<=1000 or n[2]=='일' and not 1<=int(n[1])<=60:sp.pop(k)
        elif k=='방수' and not re.fullmatch(r'[\d,]+m',v.strip()):sp.pop(k)
        elif k=='크기':
            n=[float(z) for z in re.findall(r'\d+(?:\.\d+)?',v)]
            if not n or max(n)>400 or min(n)<.3:sp.pop(k)
    return sp
def row(b,x,**k):
    if k.get('spec',{}).get('소재') and '%' in k['spec']['소재']:
        k['spec']['소재']=re.sub(r'(^|, )(견|모|면|마)(?= \d)',lambda m:m[1]+{'견':'실크','모':'울','면':'코튼','마':'리넨'}[m[2]],k['spec']['소재'])
        if not k.get('mt'):k['mt']=[z for z in mats(k['spec']['소재']) if z][:5]
    if '캐시미어' in k.get('k','') and k.get('c') in('clothing','acc','home') and 'cashmere' not in (k.get('mt') or []):k['mt']=((k.get('mt') or [])[:4]+['cashmere'])
    k.update(b=b,src=x['u']);k.setdefault('col','');k.setdefault('fp',None);k['spec']=sane({a:str(v)[:80].strip() for a,v in k['spec'].items() if v});O.append(k)
def money(b,p,t,d):
    a,c=offers(p)
    if c=='KRW' and a>=10000:return int(a),None
    m=re.search(r'(?:₩|KRW) ?(\d{1,3}(?:[.,]\d{3})+)|(\d{1,3}(?:,\d{3})+) ?(?:₩|원)',t[:1500])
    if m and not a:return int(re.sub(r'\D','',m[1] or m[2])),None
    if a and c in FX:return round(a*FX[c]/1000)*1000,[int(a) if a==int(a) else a,c]
    m=re.search(r'\$ ?(\d{1,3}(?:,\d{3})+|\d{3,})',t)
    if m and b=='tudor':v=int(m[1].replace(',',''));return round(v*FX['USD']/1000)*1000,[v,'USD']
    return 0,None
RX_EN={'datejust':'데이트저스트'}
def vca(x,p,t,code):
    n=nz(p.get('name') or '');h=x['h1'];met=h[len(n):].strip() if h.startswith(n) else after(t,n,60)
    if not n or not re.search('[가-힣]',n):no['vca name']+=1;return
    bc=[z for z in x['bc'] if '인게이지먼트' not in z or '솔리테어' in n]
    if '/fragrances/' in x['u']:
        sc='캔들' in met or '캔들' in t[:300];ml=re.search(r'(?:퍼퓸|뚜왈렛|트왈렛|리필)[^·]{0,12}?(\d{2,3}) ?ml',t);pr,fp=money('van-cleef',p,t,'')
        if re.search('세트|샘플',n+met) and not ml:no['vca scent set']+=1;return
        row('van-cleef',x,code=code,st=code,n=('Scented candle' if sc else 'Eau de parfum')+' '+code,k=n+(' 센티드 캔들' if sc and '캔들' not in n else ''),c='beauty',s='candle' if sc else 'perfume',g=['U'],p=pr,fp=fp,cl=[],mt=[],spec={'용량':ml[1]+'ml' if ml and not sc else '','제조':'프랑스' if '원산지 · 프랑스' in t else ''},im=pics(p,x),ask=False);return
    w='watch' if '워치' in n or re.search('시계|워치',' '.join(bc)) and not re.search('네크리스|브레이슬릿,|펜던트',n) else 'jewelry'
    s='jewelwatch' if w=='watch' else 'necklace' if re.match('(트레이스 )?체인,',n) or '펜던트' in n and '롱 ' not in n and '귀' not in n else ksub(n,bc,w);s='charm' if re.search('메달(리온)?$|참$',n.split(',')[0]) else 'band' if '웨딩' in n and s=='ring' else s
    if not s:no['vca kind']+=1;BAD.append(('vca',n));return
    if re.search('high-jewelry|하이 주얼리',x['u']+' '.join(bc)) and s in('ring','earring','necklace','bracelet','brooch'):pass
    d=p.get('description') or '';m2=GOLD(met) or GOLD(', '.join(dict.fromkeys(re.findall(r'(?:18K )?(?:화이트|옐로우?|로즈|핑크) 골드|플래티[늄넘]|\d*K?',d)[:1])))
    st=re.search(r' · 스톤 · (.*?) · (?:사이즈|클래스프|순중량|제조자|케이스|스트랩|무브먼트|다이얼)',t);sp={'소재':m2}
    if st:sp['스톤']=GOLD(re.sub(r': 스톤 (\d+)개',r' \1개',re.sub(r'( · |, )?(각|천연) ?스톤은.*$','',st[1]).replace(' · ',', ')))[:78].rstrip(', ')
    for k,z in(('브레이슬릿 사이즈','길이'),('네크리스 사이즈','길이'),('체인 길이','길이'),('모티브 사이즈','모티브'),('클립 사이즈','크기'),('케이스 직경','케이스')):
        m=re.search(re.escape(k)+r' ?: ?([\d.,x× ~-]+ ?(?:cm|mm|인치))',t)
        if m and z not in sp:sp[z]=m[1].replace(' cm','cm').replace(' mm','mm').strip()
    m=re.search(r' · 순중량 · ([\d.]+ ?g)',t)
    if m:sp['중량']=m[1]
    if '원산지 · 프랑스' in t:sp['제조']='프랑스'
    if w=='watch':
        for r,z in((r'케이스 (?:크기|직경): ?([\d.,x× ]+ ?mm)','케이스'),(r'방수: ?(\d+ ?m)','방수'),(r'파워 리저브: ?(?:약 )?(\d+ ?(?:시간|일))','파워 리저브'),(r'브레이슬릿 소재: ?([^·]+?)(?: ?버클| ?브레이슬릿 소재| ·)','스트랩')):
            v=re.search(r,t)
            if v:sp[z]=v[1].replace(' mm','mm').replace(' m','m').strip()[:50]
        v=re.search(r' · 무브먼트 · ([^·]+)',t);v=v[1] if v else '';sp['무브먼트']='쿼츠' if '쿼츠' in v else '자동' if re.search('셀프|오토매틱',v) else '수동' if re.search('매뉴얼|핸드|수동',v) else '';sp['제조']='스위스' if '원산지 · 스위스' in t else ''
    k=n+(' ('+re.sub('18K ','',re.split(', ',m2)[0])+')' if m2 and re.search('골드|플래티',m2) and re.sub('18K ','',re.split(', ',m2)[0]) not in GOLD(n) else '')
    mt=[z for z in mats(sp.get('소재','')) if z!='metal'];S=(sp.get('소재','')+sp.get('스톤',''))
    for a,z in(('다이아','diamond'),('사파이어|에메랄드|루비|말라카이트|터콰이즈|카닐리언|커닐리언|커넬리언|라피스|칼세도니|아게이트|타이거 아이|산호|스페사타이트|가넷|차보라이트|어벤추린|타이거|코랄|피터사이트','gem'),('마더 오브 펄|자개|오닉스','mop'),('진주','pearl')):
        if re.search(a,S) and z not in mt:mt.append(z)
    pr,fp=money('van-cleef',p,t,d);cl=uq([{'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver'}[z] for z in mt if z in('yg','wg','rg','platinum')])
    sl=x['u'].split('---')[-1][:-5];ask=not pr and re.search('가격 문의|문의하기 · 가격|요청 시',t[:1500])
    q=re.match(r'(.*?솔리테어(?: [가-힣]+)*?)\s+(?:다이아몬드 )?(\d+[.,]\d+) ?캐럿\s*([A-Z]{1,2}[A-Z]{2,3}\d?)?$',n) # one mounting, many stones: one item, the smallest stone for the price
    if q:
        cr=float(q[2].replace(',','.'));k=q[1]+k[len(n):];sp={'소재':sp.get('소재','').split(', ')[0],'기준 스톤':f"{(re.search('에메랄드|사파이어|루비',q[1]) or ['다이아몬드'])[0]} {cr:.2f}캐럿"+(f", {q[3][0]} 컬러, {q[3][1:]} 등급" if q[3] and re.fullmatch('[D-J](IF|VVS1|VVS2|VS1|VS2|FL)',q[3]) else ''),'제조':sp.get('제조','')}
        row('van-cleef',x,code=code,st=k,n=re.sub(r'(?i) ?(Diamond )?\d+ Cts?\b.*$','',title(re.sub(r'-\d+[-.]?\d*-carats?.*$|-\d-\d+.*$','',sl)))[:70]+' '+code,k=k,c='jewelry',s='engagement',g=['W'],p=pr,fp=fp,cl=cl,mt=list(dict.fromkeys(mt+(['gem'] if re.search('에메랄드|사파이어|루비',q[1]) else ['diamond'])))[:5],spec=sp,im=pics(p,x),ask=bool(ask),cr=cr);return
    row('van-cleef',x,code=code,st=code,n=title(sl)[:76]+' '+code,k=k,c='watch' if w=='watch' else 'acc' if s=='cuff' else 'jewelry',s=s,g=['M'] if re.search('맨즈|남성|Pierre Arpels|피에르 아펠|커프링크',n) or w=='watch' and re.search('남성용',t) else ['W'],p=pr,fp=fp,cl=cl,mt=mt[:5],spec=sp,im=pics(p,x),ask=bool(ask))
ENR={'day-date':'Day-Date','datejust':'Datejust','lady-datejust':'Lady-Datejust','oyster-perpetual':'Oyster Perpetual','cosmograph-daytona':'Cosmograph Daytona','submariner':'Submariner','sea-dweller':'Sea-Dweller','deepsea':'Deepsea','gmt-master-ii':'GMT-Master II','yacht-master':'Yacht-Master','yacht-master-ii':'Yacht-Master II','explorer':'Explorer','sky-dweller':'Sky-Dweller','air-king':'Air-King','1908':'Perpetual 1908','land-dweller':'Land-Dweller'}
RK={'cosmograph-daytona':'chrono','submariner':'diver','sea-dweller':'diver','deepsea':'diver','gmt-master-ii':'gmt','explorer':'field','air-king':'pilot','sky-dweller':'calendar','day-date':'calendar','1908':'dress','datejust':'dress','lady-datejust':'jewelwatch','oyster-perpetual':'dress','yacht-master':'luxsport','yacht-master-ii':'chrono','land-dweller':'luxsport'}
def rolex(x,p,t,code):
    fam=x['u'].split('/')[-2];m=re.match(r'(.*?)\s*오이스터?,|(.*?)\s*\d\dmm|(.*)',re.sub(r'\s*레퍼런스.*$','',x['h1']));nm=re.sub(r'^롤렉스 | 시계:.*$','',nz(p.get('name') or '')) or (m[1] or m[2] or '').strip()
    if not nm:no['rolex name']+=1;return
    i=t.find('모델 케이스');q=t[i:] if i>0 else t;v=lambda a,n=60:after(q,a,n);ds=v('직경',10) or v('크기',10);cm=v('소재',44);dl='';j=q.find(' · 다이얼 · 다이얼 · ')
    if j>0:dl=re.split(' · ',q[j+len(' · 다이얼 · 다이얼 · '):])[0].strip()
    j=q.find('브레슬릿 · 브레슬릿 · ');br=re.split(' · ',q[j+len('브레슬릿 · 브레슬릿 · '):])[0].strip() if j>0 else ''
    wr=re.search(r'수심 ([\d,]+)미터',q);sp={'레퍼런스':code.lower().replace('m','',1),'소재':cm,'케이스':ds,'다이얼':dl,'베젤':v('베젤',50),'브레이슬릿':br.replace('브레슬릿','브레이슬릿'),'무브먼트':('자동, 칼리버 '+v('칼리버',30).split(',')[0]) if v('칼리버',30) else '','방수':wr[1]+'m' if wr else '','파워 리저브':v('파워리저브',16)}
    pr,fp=money('rolex',p,t,'');mt=[];
    for a,z in(('옐로우 골드','yg'),('화이트 골드','wg'),('에버로즈','rg'),('플래티넘','platinum'),('스틸','steel'),('티타늄|RLX','titanium')):
        if re.search(a,cm):mt.append(z)
    if '다이아' in q[:1600]:mt.append('diamond')
    c=[z for z in cols(dl) if z][:1];ref=re.match(r'M(\d+[A-Z]*)',code)[1].lower()
    row('rolex',x,code=code,st=ref+'|'+(c[0] if c else dl[:8]),n=f"{ENR.get(fam,fam.title())} {ds.replace('mm','')+' ' if ds else ''}{code.lower()}",k=f"{nm} {ref}"+(f", {dl.split(',')[0]} 다이얼" if dl and len(dl.split(',')[0])<18 else ''),c='watch',s=RK.get(fam,'otherwatch'),g=['W'] if fam=='lady-datejust' or ds in('28mm','31mm') else ['U'] if ds in('34mm','36mm') else ['M'],p=pr,fp=fp,cl=c,mt=mt[:5],spec={a:b.replace('옐로우','옐로') for a,b in sp.items() if b},im=pics(p,x,n=3),ask=not pr)
TK=[('Black Bay Chrono','블랙 베이 크로노'),('Black Bay GMT','블랙 베이 GMT'),('Black Bay Pro','블랙 베이 프로'),('Black Bay Ceramic','블랙 베이 세라믹'),('Black Bay Bronze','블랙 베이 브론즈'),('Black Bay One','블랙 베이 원'),('Black Bay','블랙 베이'),('Pelagos Ultra','펠라고스 울트라'),('Pelagos FXD','펠라고스 FXD'),('Pelagos','펠라고스'),('Ranger','레인저'),('Royal','로열'),('Clair de Rose','클레어 드 로즈'),('1926','튜더 1926'),('Monarch','모나크'),('Northflag','노스플래그'),('Glamour','글래머'),('Style','스타일'),('Day','데이')]
def tudor(x,p,t,code):
    h=re.sub(r'^TUDOR ','',re.sub(r' 시계.*$','',nz(p.get('name') or '')));k=re.sub(r'^Tudor ','',h,flags=re.I)
    for a,z in TK:
        if a.lower() in k.lower():k=re.sub(a,z,k,flags=re.I);break
    else:no['tudor name '+h[:20]]+=1;return
    k=k.replace('Luna','루나');v=lambda a,n=70:after(t,a,n);cs=v('케이스 · 케이스',90) or v('케이스',90);ds=re.search(r'(\d\d(?:\.\d)?)mm',cs);th=re.search(r'케이스 두께: ([\d.]+)mm',t);wr=re.search(r'수심 ([\d,]+)미터',t);pw=re.search(r'약 (\d+)(시간|일)[^·]{0,12}파워',t);cal=re.search(r'칼리버 ([A-Z0-9-]+)',t)
    ct=' '.join([cs]+x['h1'].split());mt=[z for a,z in(('골드','yg'),('스틸','steel'),('티타늄','titanium'),('세라믹','ceramic'),('브론즈','bronze'),('실버','silver'),('카본','carbon')) if re.search(a,ct)]
    if '화이트 골드' in ct:mt=[z if z!='yg' else 'wg' for z in mt]
    dl=v('다이얼',50);br=(v('브레이슬릿 · 브레이슬릿',80) or v('스트랩 · 스트랩',80) or v('브레이슬릿',80) or v('스트랩',80));pr,fp=money('tudor',p,t,'')
    m0=', '.join(z for a,z in(('옐로우 골드|옐로 골드','옐로 골드'),('화이트 골드','화이트 골드'),('스테인리스 스틸|스틸','스테인리스 스틸'),('티타늄','티타늄'),('세라믹','세라믹'),('브론즈','브론즈'),('925 실버|실버','실버'),('카본','카본')) if re.search(a,cs)) or ''
    if 'yg' in mt and '골드' not in m0:m0=(m0+', ' if m0 else '')+'옐로 골드'
    sp={'레퍼런스':code.lower().replace('m','M',1),'소재':m0,'케이스':(ds[1]+'mm'+(f', 두께 {th[1]}mm' if th else '')) if ds else '','다이얼':dl,'베젤':v('베젤',60) if '$' not in v('베젤',60) else '','무브먼트':('자동, ' if '셀프' in t else '')+('칼리버 '+cal[1] if cal else ''),'방수':wr[1]+'m' if wr else '','파워 리저브':pw[1]+pw[2] if pw else '','브레이슬릿' if '브레이슬릿' in br else '스트랩':br if len(br)<60 else ''}
    c=[z for z in cols(dl.split(',')[0]) if z][:1];fam=x['u'].split('/')[-2];s='chrono' if 'chrono' in fam else 'gmt' if re.search('gmt|pro$',fam) else 'diver' if re.search('black-bay|pelagos',fam) else 'field' if 'ranger' in fam else 'jewelwatch' if 'clair' in fam else 'dress'
    row('tudor',x,code=code,st=code,n=h+' '+code.lower(),k=k+' '+code.lower(),c='watch',s=s,g=['W'] if 'clair' in fam or ds and float(ds[1])<34 else ['U'],p=pr,fp=fp,cl=c,mt=mt[:5],spec=sp,im=pics(p,x,n=3),ask=False)
FM={'코튼|면(?= )|데님|포플린|개버딘':'코튼|면|데님|울','실크':'실크|견','울(?!트)|모헤어|플란넬':'울|모|캐시미어|알파카','캐시미어':'캐시미어|울','나일론':'나일론|폴리아','리넨|린넨':'리넨|린넨|마','(?<!인조 )(가죽|레더|나파|스웨이드|카프스킨|램스킨|시어링)':'가죽|스킨|레더|스웨이드|소|양|염소|하이드|카우','벨벳|새틴|자카드':''}
def agree(k,cp):
    nf=[v for q,v in FM.items() if re.search(q,re.sub('(트리밍|디테일|장식|패치|칼라|안감|트림).*$|^.*(트리밍|디테일|장식|패치|칼라|트림) ','',k)) and v]
    return not nf or any(re.search(v,cp) for v in nf)
MAT_EN=[('Cotton','코튼'),('Wool','울'),('Virgin Wool','버진 울'),('Silk','실크'),('Cashmere','캐시미어'),('Linen','리넨'),('Polyamide','폴리아미드'),('Polyester','폴리에스터'),('Elastane','엘라스탄'),('ELASTAN','엘라스탄'),('Leather','가죽'),('Calf','송아지 가죽'),('Viscose','비스코스'),('Mohair','모헤어')]
def brioni(x,p,t,code):
    k=nz(p.get('name') or '');m=nz(p.get('material') or '')
    if not re.search('[가-힣]',k):no['brioni name']+=1;return
    m=re.sub(r'사용한 ','',m)
    for a,z in MAT_EN:m=re.sub(r'(?i)\b'+a+r'\b',z,m)
    m=', '.join(re.sub(r'\s*:\s*(\d+)\s*%',r' \1%',y).strip() for y in m.split(',') if re.search('[가-힣]',y))
    s=ksub(k,[],None) or ksub(k,[],'clothing');u_=x['u'].lower();s='lounge' if '복서 쇼츠' in k else 'tie' if re.search('넥타이|타이$',k) and s=='cuff' else 'overshirt' if 'shirt-jacket' in u_ else 'vest' if '웨이스트코트' in k else s
    if re.search('tie-case|tie-set',u_):no['brioni case']+=1;return
    if not s:no['brioni kind']+=1;BAD.append(('brioni',k));return
    pr,fp=money('brioni',p,'','');sl=x['u'].split('/')[-1][:-len(code)-1]
    row('brioni',x,code=code,st=k,n=title(sl)[:72]+' '+code,k=k,c=CATOF[s],s=s,g=['M'],p=pr,fp=fp,cl=uq([z for z in cols(p.get('color') or '') if z]),mt=[z for z in mats(m) if z][:5],spec={'소재':m[:78].replace('가죽 100%','가죽')},im=pics(p,x),col=p.get('color') or '',ask=False)
def prada(b,x,p,t,code):
    k=nz(p.get('name') or '');co=p.get('color') or ''
    if not co and p.get('hasVariant'):co=(p['hasVariant'] if isinstance(p['hasVariant'],list) else [p['hasVariant']])[0].get('color') or ''
    k=re.sub(r' - '+re.escape(co)+'$','',k) if co else re.sub(r' - [가-힣A-Za-z/ ]+$','',k)
    if not re.search('[가-힣]',k): # the American page of an item we have: only what it adds
        if not k or 'Official Website' in (x['og'].get('og:title') or '') and not x['h1']:no[b+' gone']+=1;return
        pr,fp=money(b,p,t,'');row(b,x,code=code,st=code+'|en',n='',k='',c='',s='',g=[],p=pr,fp=fp,cl=[],mt=[],spec={},im=[],col='',ask=False);return
    cat=p.get('category') or '';cat=' > '.join(cat) if isinstance(cat,list) else cat;bc=[z.strip() for z in cat.split('>') if z.strip()] or [z for z in x['bc'] if z!=k]
    s=ksub(k,bc)
    if re.search(r'EDP|EDT|오 드 (퍼퓸|뚜왈렛)|에센스( 리필)? \d+ ?ml',k):s='perfume'
    if not s:no[b+' kind']+=1;BAD.append((b,k));return
    if '헤어 미스트' in k:s='haircare'
    elif '크림 투 파우더' in k:s='eyecheek'
    c='beauty' if s=='haircare' else CATOF[s];dm=re.search(r'높이:? ?([\d.]+) ?cm · (?:폭|너비|길이):? ?([\d.]+) ?cm · (?:깊이|폭):? ?([\d.]+) ?cm',t);dm2=re.search(r'(?:폭|너비):? ?([\d.]+) ?cm',t);f=lambda z:re.sub(r'\.0$','',z);sp={}
    j=t.find('구성 및 관리방법');cp=''
    if j>0:
        m=re.match(r'구성 및 관리방법 · ((?:[^·]*\d+ ?% ?[가-힣A-Za-z ]+[^·]*?))(?: ·|$)',t[j:j+240])
        if m:
            su=0;q_=[]
            for a2,b2 in re.findall(r'(\d+) ?% ?([가-힣A-Za-z ]+?)(?= \d|,|$)',m[1]):
                b2=re.sub(r'^(재활용|재생) ','재생 ',b2.strip());b2=re.sub(r'(원모|버진 울)','울',b2);b2='코튼' if b2=='면' else b2;b2=re.sub(r' (합성 소재|레진|코팅|제외|안감|벨트|겉감).*$','',b2);q_.append((b2,int(a2)));su+=int(a2)
                if su>=100:break
            cp=', '.join(f'{a} {b_}%' for a,b_ in q_[:4]) if su==100 and all(len(a)<14 for a,_ in q_) else ''
    if cp and agree(k,cp):sp['소재']=cp
    else:
        m=re.findall(r'(재생 나일론|리나일론|나파 가죽|사피아노 가죽|브러시드 가죽|스웨이드|송아지 가죽|가죽|벨벳|나일론|캔버스|데님|캐시미어|실크 트윌|실크|울|코튼|리넨|라피아|시어링|새틴|메탈|스털링 실버)(?![가-힣])',k);sp['소재']=m[0] if m else ''
    if c in('bag','acc') and dm:sp['크기']=f'{f(dm[2])} x {f(dm[1])} x {f(dm[3])}cm'
    m=re.search(r'굽:? ?(?:높이:? ?)?([\d.]+) ?(cm|mm)|힐:? ?높이:? ?([\d.]+) ?(cm|mm)|([\d.]+) ?(cm|mm) (?:굽|힐)',t)
    if c=='shoes' and m:v=float(m[1] or m[3] or m[5])/(10 if (m[2] or m[4] or m[6])=='mm' else 1);sp['굽']=(f'{v:.1f}'.rstrip('0').rstrip('.')+'cm') if .5<=v<=17 else ''
    m=re.search(r'무게:? ?([\d.]+) ?g',t)
    if c=='bag' and m:sp['무게']=f(m[1])+'g'
    pr,fp=money(b,p,t,'');base=re.escape(code.split('_')[0]);im=pics(p,x,base,9)
    im=[re.sub(r'/_jcr_content.*$','',i) for i in im];im=[i for i in dict.fromkeys(im)]
    pre=re.search(r'_(F[0-9A-Z]{4})',x['u'].split('/')[-1]);same=VW.get(x['u']) or [i for i in im if not pre or pre[1] in i.replace('_','')] or im
    g=['W'] if '여성' in cat or b=='miu-miu' else ['M'] if '남성' in cat else ['U']
    row(b,x,code=code+(('_'+pre[1]) if pre else ''),st=code+k+(heel(x['u']) if c=='shoes' else ''),n=(TYE.get(s,'Item')+' '+code),k=k,c=c,s=s,g=['U'] if c in('home','beauty') else g,p=pr,fp=fp,cl=uq([z for z in cols(co.replace('/',' ')) if z]),mt=[z for z in mats(sp.get('소재','')) if z][:5],spec=sp,im=same[:7],col=co,ask=False)
def kering(b,x,p,t,code):
    k=nz(p.get('name') or '') or x['h1'];co=p.get('color') or ''
    if not re.search('[가-힣]',k):
        if b!='givenchy':no[b+' name']+=1;return
        pr,fp=money(b,p,t,'');e=GIV.ko(k)
        if not e:row(b,x,code=code,st=code,n='',k='',c='',s='',g=[],p=pr,fp=fp,cl=[],mt=[],spec={},im=pics(p,x),col='',ask=False);return
        c=CATOF.get(e[1]) or 'clothing';co=GIV.col(co);cp=GIV.comp_en(p.get('material'));u=x['u']
        sp={'소재':cp or '/'.join(e[2]),'제조':''};row(b,x,code=code,st=code,n=re.sub(r"(?i)t-shirt",'T-shirt',k)[:74]+' '+code,k=e[0],c=c,s=e[1],g=['M'] if 'Men' in x['bc'] else ['W'],p=pr,fp=fp,cl=uq([z for z in cols(co) if z]),mt=[z for z in mats(cp or ' '.join(e[2])) if z][:5],spec=sp,im=pics(p,x),col=co,ask=False);return
    og=[z.strip() for z in html.unescape(x['og'].get('og:title') or '').split(' | ')];d=nz(re.sub('<[^>]+>',' · ',html.unescape(p.get('description') or '')))
    if b=='bottega-veneta':k=nz(x['h1']) or k
    elif co and k.endswith(co):k=k[:-len(co)].strip(' -')
    sx=re.search(r' 에 대한 (여성|남성)|^(여성|남성) ',k);k=re.sub(r' 에 대한.*$','',k);k=re.sub(r'^(여성|남성|유니섹스) ','',k);k=re.sub(r'^발렌시아가 \| ','',k).replace(' | ',' ')
    k=re.sub(r' - .*$','',k);bc=[z for z in x['bc'] if z!=k];only=None;m0='';mk=re.sub('<[^>]+>',' ',p.get('material') or '') if isinstance(p.get('material'),str) else ''
    if b=='bottega-veneta' and len(og)>1:
        sh=og[1];bc=[sh];m0=og[0][len(k):] if og[0].startswith(k) else '';m0=m0[:-len(co)] if co and m0.endswith(co) else ''
        sx=re.match('(여성|남성)',sh) and [0,sh[:2],''];only='bag' if '가방' in sh or '여행' in sh else 'shoes' if '슈즈' in sh else 'jewelry' if re.search('주얼리|링$',sh) else None
    s=ksub(k,bc) if only!='bag' else BV(k)
    if b=='bottega-veneta' and only=='jewelry' and s in('keyring','hair',None):s='charm' if '참' in k else s
    if b=='alexander-mcqueen' and 'bags' in str(p.get('category')) and s in(None,'muffler','charm','keyring') and '참' not in k:s='mini' if re.search('미니|마이크로',k) else 'shoulder'
    if b=='balenciaga' and not s:s='tech' if '폰' in k else 'blouson' if '보머' in k else None
    if re.search('디스커버리 (박스|세트)|샘플 세트|기프트 세트|미니어처 세트',k):s='perfume'
    if '온 체인' in k:s='woc'
    if '폰 홀더' in k:s='tech'
    if b=='bottega-veneta' and k.endswith('트윌 바디'):s='top'
    if '클립' in k and (b=='balenciaga' or b=='bottega-veneta' and '인트레치아토' in k) and not re.search('이어링|머니|지갑|카드',k):s='hair'
    if '스노우 글로브' in k:s='vase'
    if b=='balenciaga' and re.search('[슈수]퍼비지.*슬링백',k):s='crossbody'
    if '퍼퓸 트래블 케이스' in k:s='travelacc'
    if re.search('헤어 (클립|빗)',k):s='hair'
    if re.search('슈 ?레이스|^히노키$',k):no[b+' odd']+=1;return
    k=re.sub(r'\b3xl\b','3XL',re.sub(r'\bBb\b','BB',re.sub(r'\bXxl\b','XXL',re.sub(r'\bXs\b','XS',re.sub(r'\bDiy\b','DIY',k)))))
    if re.search(r'EDP|EDT|오 드 (퍼퓸|뚜왈렛)|에센스( 리필)? \d+ ?ml',k):s='perfume'
    if not s:no[b+' kind']+=1;BAD.append((b,k));return
    if '헤어 미스트' in k:s='haircare'
    c='beauty' if s=='haircare' else CATOF[s];cp=comp(t) or '';cp=cp if agree(k,cp) else ''
    if b=='alexander-mcqueen':m0=first(mk)
    elif b=='bottega-veneta':m0=first(re.sub('송아지가죽','송아지 가죽',m0))
    elif b=='balenciaga':
        z=re.search(r'주소재: ([^·]+?) ·',t);m0=first(z[1]) if z else ''
        if not m0 or c in('bag','shoes') or c=='acc' and s in('wallet','cardholder','pouch','belt','keyring'):
            z=re.search(r'(아레나 램스킨|나파 램스킨|램스킨|아레나 카프스킨|카프스킨|카프 레더|송아지 가죽|스웨이드|시어링|코티드 캔버스|데님|새틴|메시|나일론|캔버스|니트|레더) (?:소재|및|레더로|가죽으로|으로|로|스트랩|갑피)',d[:400]);z2={'카프 레더':'송아지 가죽','레더':'가죽'}
            if z and agree(k,z[1]):m0=z2.get(z[1],z[1])
        elif c=='jewelry':
            z=re.search(r'(브라스|스털링 실버|메탈|스틸|알루미늄) 소재',d);m0=z[1] if z else m0
        cp=''
    sp={'소재':m0 or cp,'크기':size(t) if c in('bag','acc','home') else ''}
    m=re.search(r'(?:굽|힐)[^\d·]{0,10}(\d{1,3}(?:[.,]\d)?) ?(mm|cm)',t)
    if c=='shoes' and m:v=float(m[1].replace(',','.'))/(10 if m[2]=='mm' else 1);sp['굽']=(f'{v:.1f}'.rstrip('0').rstrip('.')+'cm') if .5<=v<=17 else ''
    m=re.search(r'(?:제조국|원산지|Made in|제작)\s*:?\s*·?\s*(이탈리아|Italy|포르투갈|스페인|프랑스|일본)|(이탈리아)(?: 제조|에서 제작| 제작)',t)
    if m:sp['제조']='이탈리아' if m[2] or m[1]=='Italy' else m[1]
    pr,fp=money(b,p,t,'');g=[{'여':'W','남':'M'}[(sx[1] or sx[2])[0]]] if sx else ['W'] if re.search('women',str(p.get('category'))) or re.search('여성',' '.join(bc)) else ['M'] if re.search(' men',str(p.get('category'))) or re.search('남성',' '.join(bc)) else None
    if c in('home','beauty'):g=['U']
    row(b,x,code=code,st=STY[b](code)+k,n=TYE.get(s,'Item')+' '+code,k=clean(b,k),c=c,s=s,g=g or DOM.get(b+'/'+c) or ['U'],p=pr,fp=fp,cl=uq([z for z in cols(co or k) if z]) if c!='beauty' else [],mt=[z for z in mats(sp.get('소재','') or k) if z][:5] if c!='beauty' else [],spec=sp if c!='beauty' else {'용량':(re.search(r'(\d+) ?ml',k+' '+d) or [0,''])[1] and re.search(r'(\d+) ?ml',k+' '+d)[1]+'ml'},im=kpics(p,x,x['u']),col=co,ask=False)
NF={'면':'코튼','모':'울','양모':'울','버진 울':'울','견':'실크','엘라스틴':'엘라스탄','엘라스테인':'엘라스탄','폴리 에스터':'폴리에스터','폴리에스테르':'폴리에스터','금속화 폴리에스테르':'금속화 폴리에스터','마':'리넨','송아지가죽':'송아지 가죽','에코브라스':'에코 브라스'}
def first(m):
    'the outside of the thing: "직물: 52% 모헤어 - 48% 울 - 안감: …" -> "모헤어 52%, 울 48%"'
    P=re.split(r' ?- +|, (?=[가-힣 0-9]{1,14}:)',re.sub(r'\s+',' ',m).strip());o=[]
    for i,z in enumerate(P):
        z=z.strip(' .,');q=re.match(r'(?:직물(?: 1)?|갑피|겉감|소재|외부)\s*:\s*(.*)$',z)
        if not i:z=q[1] if q else z
        if ':' in z or i and not re.match(r'\d+ ?%',z):break
        o.append(z)
    y=[w.strip() for z in o for w in z.split(',') if w.strip()];r=[]
    for w in y:
        q=re.match(r'(\d+) ?% ?(.+)$',w) or re.match(r'(.+?) (\d+) ?%$',w)
        if q:n,a=(q[2],q[1]) if q[1].isdigit() else (q[1],q[2]);r.append((NF.get(n.strip(),n.strip()),int(a)))
        elif re.fullmatch(r'[가-힣 ]{1,14}',w):r.append((NF.get(w,w),0))
        else:return ''
    if any(a for _,a in r) and (sum(a for _,a in r)!=100 or not all(a for _,a in r)):return ''
    return ', '.join(f'{n} {a}%' if a and not(len(r)==1 and re.search('가죽|스킨',n)) else n for n,a in r[:4])
def BV(k):
    'a Bottega Veneta bag often carries only its own name'
    k2=re.sub('파라슈트|베이비|바스켓 스니커즈','',k);s=ksub(k2,['가방'],'bag') or ksub(k2,[],'acc')
    if s in('keyring','pouch','travelacc','cardholder','wallet','woc','clutch','backpack','belt','tech'):return s
    return s if s and CATOF[s]=='bag' and s not in('basket',) else 'mini' if re.match('미니|캔디|나노|타이니',k) else 'shoulder'
def cartier(x,p,t,code):
    k=nz(p.get('name') or '') or x['h1'];k=re.sub(r'\s*-\s*까르띠에.*$','',k);k=re.sub(r'\((?:small|medium|large|nano|mini|micro|동물 및 식물|약속의 시간)\)','',k,flags=re.I);k=re.sub(r'\s+',' ',k).strip();u=Q(x['u'])
    if not re.search('[가-힣]',k):no['cartier name']+=1;return
    sh=u.split('/')[4];only={'주얼리':'jewelry','시계':'watch','향수':'beauty'}.get(sh);bc=[z for z in x['bc'] if z!=k];s=ksub(k,bc+u.split('/')[4:-1],only);s='band' if '웨딩' in k and s=='ring' else s
    if not s:no['cartier kind']+=1;BAD.append(('cartier',k));return
    c=CATOF[s];d0=nz(re.sub('<[^>]+>',' ',html.unescape(p.get('description') or '')));sp={};n0=nz(p.get('name') or '');i=t.find(' · 더 보기 · 간단히 보기');seg=[z for z in t[:i].split(' · ')[-7:] if '주문하시는 최종' not in z and not z.endswith('...') and re.search(r'\d|골드|스틸|가죽|플래티|실버',z)] if i>0 else []
    d=nz(seg[-1]) if seg and len(seg[-1])>24 else '';D=(d+' ' if d else '')+d0
    fine=lambda z:GOLD(re.sub(r'(?:\(?\d{3}/1000\)? ?)','',z)).strip()
    m=[fine(z) for z in re.findall(r'(?:18K |750/1000 |950/1000 )?(?:(?:옐로우?|핑크|로즈|화이트) 골드|플래티[늄넘])|스틸|티타늄|ADLC',d0 if c=='jewelry' and '골드' in d0 else (d.split('케이스')[0] if c=='watch' and '케이스' in d else D))]
    if c=='jewelry' and '18K' in d:m=['18K '+z if '골드' in z and '18K' not in z else z for z in m]
    if c in('jewelry','watch') and m:sp['소재']=', '.join(dict.fromkeys(m[:4]))[:78]
    ST=r'다이아몬드|에메랄드|사파이어(?! ?(?:크리스탈|글래스))|루비(?!스)|루벨라이트|오닉스|차보라이트|가닛|가넷|크리소프레이즈|커닐리언|카닐리언|말라카이트|자개|마더 ?오브 ?펄|라피스 라줄리|아쿠아마린|투르말린|토파즈|탄자나이트|오팔|산호|터콰이즈|스피넬(?! 카보숑)|진주'
    st=list(dict.fromkeys(re.findall(ST,D)));sl=[]
    for z in st:
        q=re.search(re.escape(z)+r' (\d{1,4})개',d);w=re.search(r'총 ([\d.]+) ?캐럿(?:의)?[^,.·]{0,24}?'+re.escape(z),d);sl.append(z+(f' {q[1]}개' if q else '')+(f' (총 {w[1]}캐럿)' if w else ''))
    if c=='jewelry' and sl:sp['스톤']=', '.join(sl)[:78]
    w=re.search(r'(?:폭|너비):? ?([\d.,]+) ?mm',d)
    if c=='jewelry' and w:sp['폭']=w[1].rstrip(',.').replace(',','.')+'mm'
    if c=='watch':
        z=re.search(r'(?:직경|사이즈|크기|케이스)(?:(?!두께)[^\d.]){0,14}([\d.,]+ ?mm ?[x×X] ?[\d.,]+ ?mm|[\d.,]+ ?[x×X] ?[\d.,]+ ?mm|[\d.,]+ ?mm)',d) or re.search(r'(?:워치|모델)(?:(?!두께)[^\d]){0,30}?([\d.,]+ ?mm ?[x×X] ?[\d.,]+ ?mm|[\d.,]+ ?[x×X] ?[\d.,]+ ?mm|\d\d(?:[.,]\d+)? ?mm)',d) or re.match(r'(\d\d(?:[.,]\d)? ?mm)',d0);th=re.search(r'두께:? ?([\d.,]+) ?mm',d)
        if z:sp['케이스']=re.sub(r' ?mm(?= ?[x×X])','',z[1]).replace(' mm','mm').replace(',','.')+(f", 두께 {th[1].rstrip(',.').replace(',','.')}mm" if th else '')
        auto='자동' if re.search('오토매틱|셀프 와인딩',d) else '쿼츠' if '쿼츠' in d else '수동' if re.search('매뉴얼|수동|핸드 와인딩',d) else '태양광' if '솔라' in d else '';z=re.search(r'(\d{3,4}(?:/\d)? ?M[CV])',d)
        sp['무브먼트']=', '.join(q for q in(auto,'칼리버 '+z[1] if z else '') if q)
        z=re.search(r'(\d+) ?bar',d)
        if z:sp['방수']=str(int(z[1])*10)+'m'
        z=re.search(r'([가-힣/ ]{2,20}다이얼)',d)
        if z:sp['다이얼']=re.sub(r' ?다이얼$','',z[1]).strip()
        z=re.search(r'(?:글래스|크리스탈|핸즈),? ([가-힣 ]{2,24}?(?:스트랩|브레이슬릿))',d)
        if z:sp['스트랩']=re.sub(r' ?(스트랩|브레이슬릿)$',lambda q:'' if q[1]=='스트랩' else ' 브레이슬릿',z[1]).strip()
        if sl and '다이아몬드' in sl[0]:sp['다이아몬드']=sl[0].replace('다이아몬드 ','').replace('다이아몬드','')
    if c in('bag','acc','home'):
        z=re.search(r'([\d.,]+) ?(?:cm|mm)? ?[x×X] ?([\d.,]+) ?(?:cm|mm)? ?[x×X] ?([\d.,]+) ?(cm|mm)',d);u_='';v=[]
        if z:v=[z[1],z[2],z[3]];u_=z[4]
        else:
            q={a:re.search(a+r':? ?([\d.,]+) ?(mm|cm)',d) for a in('길이','너비','폭','높이','깊이')};w=q['길이'] or q['너비'] or q['폭']
            if w and q['높이']:v=[w[1],q['높이'][1]]+([q['깊이'][1]] if q['깊이'] else []);u_=w[2]
        if v:v=[float(z.rstrip('.,').replace(',','.'))/(10 if u_=='mm' else 1) for z in v];sp['크기']=' x '.join(f'{z:.1f}'.rstrip('0').rstrip('.') for z in v)+'cm'
        z=re.findall(r'송아지 가죽|카프스킨|소가죽|나파 가죽|스웨이드|양가죽|램스킨|(?<!안감: )실크|캐시미어|(?<![가-힣])울(?= |,)|아세테이트|스털링 실버|티타늄|캔버스|포슬린|크리스털|메탈',re.sub(r'안감.*$','',D));sp['소재']=', '.join(dict.fromkeys(z[:2])) if z else ''
    if c=='beauty':
        z=re.search(r'(\d+) ?ml',k+' '+D)
        if z:sp['용량']=z[1]+'ml'
    mt=[z for z in mats(sp.get('소재','')) if z!='metal'];S=sp.get('스톤','')+(' 다이아' if c=='watch' and '다이아몬드' in D else '')
    for a,z in(('다이아','diamond'),('에메|사파|루비|루벨|차보|가닛|가넷|크리소|커닐|카닐|말라|라피스|아쿠아|투르|토파|탄자|오팔|산호|터콰|스피넬','gem'),('자개|마더|오닉스','mop'),('진주','pearl')):
        if re.search(a,S) and z not in mt:mt.append(z)
    pr,fp=money('cartier',p,t,'');cl=uq([{'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','steel':'silver'}[z] for z in mt if z in('yg','wg','rg','platinum','steel')]) if c in('jewelry',) else uq([z for z in cols(k) if z]) or uq([z for z in cols(' '.join(re.findall(r'([가-힣]+(?: [가-힣]+)?) (?:컬러|색상|카프스킨|송아지 가죽|그레인 송아지 가죽|아세테이트|래커)',D)[:2])) if z])[:3]
    k2=k+(' ('+re.sub('18K ','',sp['소재'].split(', ')[0])+')' if c=='jewelry' and sp.get('소재') and not re.search('골드|플래티',k) else '')
    ask=not pr and bool(re.search('가격 문의|요청 시 가격|가격은 문의',t[:2500]))
    row('cartier',x,code=code,st=code,n='',k=k2,c=c,s=s,g=['U'] if s in('band','homescent') or c=='home' or c=='jewelry' and re.match('LOVE|러브|저스트 앵 끌루|트리니티|산토스|클래쉬',k) else ['M'] if re.search('남성|커프링크',u) else ['W'] if c=='jewelry' or re.search('여성',u) else ['U'],p=pr,fp=fp,cl=cl,mt=[] if c=='beauty' else mt[:5],spec=sp,im=pics(p,x),ask=ask)
BK=[('chronomat','chrono'),('chrono','chrono'),('navitimer','pilot'),('avenger','pilot'),('superocean','diver'),('premier','dress'),('top-time','chrono'),('classic-avi','pilot'),('professional','pilot'),('endurance','otherwatch')]
def swiss(b,x,p,t,code):
    'Breitling, Hublot, Breguet: the table of the page'
    ld=nz(p.get('name') or '');h=x['h1'];v=lambda a,n=60:after(t,a,n);fam=x['u'].split('/')
    if b=='breitling':
        nm=ld
        if not re.search('[가-힣]',ld): # named in English on the Korean page too: the family in Korean, the edition as it is written
            if re.search('Haaland|Bartali|Beckham|Six Nations',ld):no['breitling person']+=1;return
            nm=re.sub(r'(?i)navitimer','내비타이머',ld)
            for a_,z_ in(('Superocean Heritage','슈퍼오션 헤리티지'),('Super Chronomat','슈퍼 크로노맷'),('Chronomat','크로노맷'),('Superocean','슈퍼오션'),('Top Time','탑 타임'),('Lady Premier','레이디 프리미에르'),('Premier','프리미에르'),('Aerospace','에어로스페이스'),('AVI Ref.','클래식 AVI Ref.'),('Avenger','어벤저'),('Endurance Pro','엔듀런스 프로'),('Chronograph','크로노그래프'),('CHRONOGRAPH','크로노그래프'),('Automatic','오토매틱'),('Re-Edition','리에디션'),('Edition','에디션'),('Tribute to ','트리뷰트 투 '),('Year of the Dragon','용의 해')):nm=nm.replace(a_,z_)
        m0=v('케이스 재질',40);ds=re.search(r' · 지름 · ([\d.]+) mm',t);th=re.search(r' · 두께 · ([\d.]+) mm',t);cal=re.sub(r'^브라이틀링 ','',re.sub(r' \(.*$','',v('칼리버',40)));mv=v('메커니컬',4) or (re.search(r'무브먼트 · ((?:셀프|핸드|오토매틱|슈퍼쿼츠|쿼츠)[^·]{0,30})',t) or [0,''])[1];dl=(re.search(r'다이얼[^·]{0,8} · ([가-힣A-Za-z /]{2,20}) ·',t) or [0,''])[1];dl='' if re.search('케이스|스트랩|무브|크리스탈|버클',dl) else dl;st=' '.join(z for z in(v('스트랩 색상',20),v('스트랩 재질',24)) if z);wr=v('방수',12);bz='';fn=v('크로노그래프',20);n=title(re.sub(r'-?my\d\d$|-?\d*my\d\d','',fam[-3]))+' '+code;n=re.sub(r'\bGmt\b','GMT',re.sub(r'\bNfl\b','NFL',n));n=(ld.replace('™','')[:70]+' '+code) if not re.search('[가-힣]',ld) else n
    elif b=='hublot':
        if re.search('djokovic|mbappe|usain|samuel-ross',x['u']):no['hublot person']+=1;return
        i=t.find('기술 사양');q=t[i:] if i>0 else t;w=lambda a,n=70:after(q,a,n);nm=('스피릿 오브 빅뱅' if 'spirit-of-big-bang' in x['u'] else '스퀘어 뱅' if '/square-bang' in x['u'] else nz(p.get('category') or '').replace('탁월한 타임피스','마스터피스'))+' '+h;m0=w('케이스 · 시계 번호',4) or (re.search(r' · 직경 · [\d.]+ mm · 케이스 · ([^·]{3,60}) ·',q) or [0,''])[1];ds=re.search(r' · 직경 · ([\d.]+) mm',q);th=re.search(r' · 두께 · ([\d.]+) mm',q);mv=(re.search(r' · 무브먼트 · 무브먼트 · ([^·]{4,60}) ·',q) or [0,''])[1];cal=(re.search(r'(HUB\s?[\d.]+|MHUB\S+)',mv) or [0,''])[1];dl=w('다이얼',50);st=(re.search(r'클래스프 · 스트랩 · ([^·]{3,60}) ·',q) or [0,''])[1];wr=w('방수',20);bz=w('베젤',60);n=(ld or title(fam[-1]))+' '+(p.get('mpn') or '');code=nz(p.get('mpn') or code)
        if 'King Gold' in ld and 'Titanium' not in ld:nm=nm.replace('티타늄','킹 골드') # the Korean title of one page names another metal
    else:
        nm='';m0=nz(p.get('material') or '');i=t.find(nz(p.get('mpn') or '~~'));q=t;ds=re.search(r'(?:직경|지름|케이스)[^·]{0,30}?([\d.]+) ?mm',q);th=re.search(r'두께[^·]{0,12}?([\d.]+) ?mm',q);cal=(re.search(r'(?:칼리버|칼리브르|캘리버)[^·\d]{0,12}(\d{3}[A-Z0-9./ ]{0,10})',q) or [0,''])[1].strip();mv='셀프' if re.search('셀프 와인딩|오토매틱',q[:4000]) else '핸드' if re.search('핸드 와인딩|수동',q[:4000]) else '';dl='';st='';wr=(re.search(r'(\d+) ?(?:bar|기압)',q) or [0,''])[1];wr=wr and wr+'기압';bz='';n=h+' '+nz(p.get('mpn') or code);code=nz(p.get('mpn') or code);nm={'클래식':'클래식'}.get('') or ''
        K=[('Classique','클래식'),('Tradition','트래디션'),('Marine','마린'),('Reine de Naples','렌 드 네이플'),('Type XX','타입 XX'),('Type 20','타입 20'),('Type XXI','타입 XXI'),('Heritage','헤리티지'),('Expérimentale','엑스페리멘탈')]
        nm=next((h.replace(a,z,1) for a,z in K if h.startswith(a)),'')
        for a,z in(('Seconde Rétrograde','세컨드 레트로그레이드'),('Hora Mundi','호라 문디'),('Chronographe','크로노그래프'),('Chronograph','크로노그래프'),('Tourbillon','투르비용'),('Alarme Musicale','알람 뮤지컬'),('Moonphase','문페이즈'),('Phase de Lune','문페이즈'),('Dame','담므'),('Souscription','서브스크립션'),('Equation Marchante','에콰시옹 마샹'),('La Musicale','라 뮤지컬'),('Calendrier','캘린더'),('Squelette','스켈레톤'),('Quantième Rétrograde','퀀티엠 레트로그레이드'),('Haute Joaillerie','오뜨 조알러리'),('Poseidonia','포세이도니아'),('Double','더블'),("Quai de l'Horloge",'케 드 로를로주'),('Grande Sonnerie','그랑 소네리'),('Sonnerie','소네리'),("Métiers d'Art",'메티에 다르'),('Messidor','메시도르'),('Chronométrie','크로노메트리'),('Sidéral','시데랄'),('Régulateur à Pivot Magnétique','레귤레이터 마그네틱 피벗'),('Jour/Nuit','주르 뉘'),('Répétition Minutes','미닛 리피터'),('Quantième Perpétuel','퍼페추얼 캘린더'),('Extra-Plat','엑스트라 플랫')):nm=re.sub(a,z,nm,flags=re.I)
        if re.search('[a-z]{4}',nm):no['breguet name '+h[:40]]+=1;return
    nm=nz(nm)
    if not re.search('[가-힣]',nm):no[b+' name']+=1;return
    if not ds and not m0:no[b+' no table']+=1;return
    mt=[z for a,z in(('옐로우? 골드','yg'),('화이트 골드','wg'),('로즈 골드|핑크 골드|레드 골드|킹 골드|에버로즈','rg'),('플래티[늄넘]','platinum'),('스틸','steel'),('티타늄|브라이트라이트','titanium'),('세라믹','ceramic'),('카본','carbon'),('사파이어(?! 크리)','crystal'),('브론즈','bronze')) if re.search(a,m0)]
    if '다이아' in (bz+dl+m0+h+ld):mt.append('diamond')
    W=re.search(r'([\d,]+) ?(m|미터|기압|bar)',wr or '');wt=(W[1]+'m' if W and W[2] in('m','미터') else str(int(W[1].replace(',',''))*10)+'m' if W else '')
    pw=re.search(r'파워 리저브 · (?:약 )?(\d+) ?(시간|일)',t);auto='자동' if re.search('셀프|오토|자동',mv) else '수동' if re.search('핸드|수동|매뉴얼',mv) else '쿼츠' if '쿼츠' in mv else ''
    sp={'레퍼런스':code,'소재':GOLD(m0)[:60],'케이스':(ds[1]+'mm'+(f', 두께 {th[1]}mm' if th else '')) if ds else '','다이얼':dl,'베젤':bz,'무브먼트':', '.join(z for z in(auto,'칼리버 '+cal if cal else '') if z),'방수':wt,'파워 리저브':pw[1]+pw[2] if pw else '','스트랩':st if len(st)<60 else ''}
    s='tourbillon' if re.search('투르비용|뚜르비용|tourbillon',nm+n,re.I) else 'calendar' if re.search('퍼페추얼|문페이즈|캘린더',nm) else 'gmt' if re.search('GMT|호라 문디|월드|유니티',nm) else 'chrono' if re.search('크로노(?!맷|메트)|타입|chrono(?!mat|m)|유니코|unico',nm+n,re.I) else next((k for a,k in BK if a in x['u']),None) or ('luxsport' if b=='hublot' else 'dress')
    if '스켈레톤' in nm and s in('luxsport','dress'):s='skeleton'
    pr,fp=money(b,p,t if b!='breguet' else '','');c=[z for z in cols(dl or p.get('color') or '') if z][:1];g=['W'] if ds and 18<=float(ds[1])<=34 or 'Naples' in n or 'Dame' in n else ['U']
    if 'Naples' in n:s='jewelwatch'
    row(b,x,code=code,st=code,n=n[:90],k=nm[:44]+(' '+ds[1]+'mm' if ds and float(ds[1])>=18 and ds[1].split('.')[0] not in nm else ''),c='watch',s=s,g=g,p=pr,fp=fp,cl=c,mt=mt[:5],spec=sp,im=pics(p,x,n=4),ask=False)
for b in BIG:
    f=f'.work/lux/kr/{b}.jsonl'
    if not os.path.exists(f):continue
    for l in open(f):
        x=json.loads(l);p=(x['ld'] or [{}])[0];m=re.search(REF[b],Q(x['u']));t=near(x)
        if not m:no[b+' code']+=1;continue
        code=m[1].upper()
        try:{'van-cleef':vca,'rolex':rolex,'tudor':tudor,'brioni':brioni,'cartier':cartier,**{q:(lambda *a,q=q:swiss(q,*a)) for q in('breitling','hublot','breguet')}}.get(b,lambda *a:(prada if b in('prada','miu-miu') else kering)(b,*a))(x,p,t,code)
        except Exception as e:no[b+' error '+type(e).__name__+' '+str(e)[:40]]+=1
# colours of one style are one item
GR=collections.OrderedDict()
for o in O:GR.setdefault((o['b'],o['st']),[]).append(o)
BYREF=collections.defaultdict(list)
FIXREF={'rolex-submariner-date':'M126610LN-0001','rolex-submariner':'M124060-0001','rolex-gmt-master-ii':'M126710GRNR-0003','rolex-cosmograph-daytona':'M126500LN-0001','rolex-explorer':'M124270-0001','rolex-deepsea':'M136660-0005','rolex-datejust-36':'M126234-0015','rolex-datejust-41':'M126334-0002','rolex-oyster-perpetual-36':'M126000-0005','rolex-sea-dweller':'M126600-0002','rolex-explorer-ii':'M226570-0001','rolex-yacht-master-40':'M126622-0002','rolex-air-king':'M126900-0001','rolex-land-dweller-40':'M127334-0001','rolex-perpetual-1908':'M52508-0006','rolex-day-date-40':'M228238-0003','rolex-yacht-master-2':'M126680-0001','rolex-submariner-date-rolesor':'M126613LB-0002','rolex-daytona-yellow-gold':'M126508-0001'} # ours without a reference, by the model and price they name
for q in CUR:BYREF[q['b']].append((nr(q['n'])+' '+nr(Q(q.get('src') or '').split('/')[-1])+' '+nr((q.get('spec') or {}).get('레퍼런스'))+' '+nr(q.get('pSrc'))+' '+nr(FIXREF.get(q['id'])),q))
PT={};N=[];CAND={};DN={};SAMEL=[];KX=[]
AT='2026.12.23 확인';KRS='브랜드 공식 한국 사이트 가격';OFF=json.load(open('tools/photos/official.json'))
def key(b,o):
    c=nr(o['code'])
    if b=='cartier':return c[2:] if c.startswith('CR') and len(c)>8 else c
    if b in('rolex',):return re.match(r'M(\d{5,6}[A-Z]*)',c)[1] if re.match(r'M(\d{5,6}[A-Z]*)',c) else c
    if b in('prada','miu-miu'):return nr(o['code'].split('_')[0]+(o['code'].split('_')[1] if '_' in o['code'] else ''))
    if b in STY:return nr(STY[b](o['code']))
    return c
# an item we had without a reference: the same name (the metal in brackets aside) and the same metal or the very same price
last=lambda u:Q(re.sub(r'[?#].*$','',u or '')).rstrip('/').split('/')[-1].lower();nk2=lambda t:re.sub(r'[^a-z0-9가-힣]','',re.sub(r'\s*\([^()]*\)$','',t).lower().replace('옐로우','옐로'))
BYN=collections.defaultdict(list);BYL=collections.defaultdict(list);TAKEN=set()
for q in CUR:BYN[q['b'],nk2(q['k'])].append(q);BYL[q['b'],last(q.get('src'))].append(q)
def metal(t):return {z for z,r in(('옐로','옐로'),('핑크','핑크|로즈|에버로즈'),('화이트','화이트'),('플래티넘','플래티')) if re.search(r,t or '')} if re.search('골드|플래티',t or '') else set()
def same(b,a,pr):
    if b=='hublot':return [q for q in BYL[b,last(a['src'])] if q['id'] not in TAKEN][:1]
    o=[]
    for q in BYN[b,nk2(a['k'])]:
        if q['id'] in TAKEN:continue
        r_=re.search(REF[b].replace('$',r'(?:\?.*)?$'),Q(q.get('src') or '')) if b in REF else None
        if r_ and key(b,{'code':r_[1]})!=key(b,a):no['same name, another number '+b]+=1;continue
        m1=metal(a['spec'].get('소재'));m2=metal((q.get('spec') or {}).get('소재') or q['k']);eq=bool(pr and q.get('p') and abs(q['p']-pr['p'])/q['p']<.004)
        if pr and q.get('p') and not .65<pr['p']/q['p']<1.6:continue
        if (m1 and m2 and m1<=m2 or not m1 and not m2 or eq and not m2) and (eq or m1 and m1==m2 or a['c'] not in('jewelry','watch')):o.append(q)
    return o[:1]
BYP=collections.defaultdict(list);bare=lambda u:re.sub(r'\?.*$','',u);BASE_IDS={q['id'] for q in CUR}
for q in CUR:
    if OFF.get(q['id']):BYP[q['b'],bare(OFF[q['id']][0][0])].append(q)
def prio(x):
    'the ones with our reference first, then the same name at the same price, then the rest'
    (b,st),l=x;ks={key(b,o) for o in l}
    if any(any(k and k in t for k in ks) for t,_ in BYREF[b]):return 0
    ps=[o['p'] for o in l if o['p'] and not o['fp']]
    return 1 if ps and any(q.get('p') and abs(q['p']-min(ps))/q['p']<.004 for q in BYN[b,nk2(l[0]['k'])]) else 2
for (b,st),l in sorted(GR.items(),key=prio):
    if l[0].get('cr'):
        l.sort(key=lambda o:(o['p'] or 9e12,o['cr']));cc=sorted({o['cr'] for o in l})
        if len(cc)>1:l[0]['spec']['고를 수 있는 크기']=f'{cc[0]:.2f}~{cc[-1]:.2f}캐럿'
        l[:]=[l[0]]+[o for o in l[1:] if 0]
    a=l[0];ks={key(b,o) for o in l};full={nr(o['code']) for o in l};hit=[q for t,q in BYREF[b] if any(k and k in t for k in (full if b=='rolex' else ks)) and not(b in('prada','miu-miu') and a['c']=='shoes' and heel(q.get('src')) and heel(q.get('src'))!=heel(a['src']))]
    if b=='rolex' and not hit:hit=[q for t,q in BYREF[b] if any(re.search(r'(?<!\d)M?'+k+r'(?!\d)',t) for k in ks) and not re.search(r'M\d{6}[A-Z]*\d{4}',t)][:1]
    P=[o for o in l if o['p'] and not o['fp']] or [o for o in l if o['p']];pr=min(P,key=lambda o:o['p']) if P else None
    if pr and pr is not a: # name, facts, price, picture and page all from one variant
        if not pr['k'] and a['k']:pr=dict(pr,**{q:a[q] for q in('k','n','c','s','g','cl','mt','spec','col')}) if not a['p'] else pr
        else:l.remove(pr);l.insert(0,pr);a=pr
    cl=uq([c for o in l for c in o['cl']])[:12];im=[[u,''] for u in a['im']]+[[o['im'][0],o['col'][:16] if re.search('[가-힣]',o['col'] or '') else ''] for o in l[1:] if o['im']]
    if hit and a['k']:
        for q in hit:
            if q['c']!=a['c']:KX.append((b,q['k'],q['c'],q['s'],q.get('p'),a['k'],a['c'],a['s'],pr and pr['p'],(q.get('src') or '')[-60:]))
        hit=[q for q in hit if q['c']==a['c'] or {q['c'],a['c']}=={'acc','bag'}] # an old address that now leads to another thing
    if not hit and a['k']:
        hit=same(b,a,pr);no['same by name '+b]+=len(hit);SAMEL.extend((b,q['k'],(q.get('spec') or {}).get('소재'),q.get('p'),q.get('fp'),a['k'],a['spec'].get('소재'),pr and pr['p'],a['src'][-40:]) for q in hit)
    if not hit and a['k'] and a['im']: # the same first picture
        hit=[q for o in l[:1] for i in o['im'][:1] for q in BYP[b,bare(i)] if len(BYP[b,bare(i)])==1 and q['id'] not in TAKEN];no['same by picture '+b]+=len(hit);SAMEL.extend((b,q['k'],(q.get('spec') or {}).get('소재'),q.get('p'),q.get('fp'),a['k'],a['spec'].get('소재'),pr and pr['p'],'PIC') for q in hit)
    if hit:
        a0_,pr0_,cov=a,pr,set()
        for q in hit:
            a,pr,im_=a0_,pr0_,im
            if b=='rolex': # one number is one dial: the facts and the price of that very number
                r_=re.search(r'(M\d{5,6}[A-Z]*\d{4})',nr(Q(q.get('src') or '').split('/')[-1]) or '') or re.search(r'(M\d{5,6}[A-Z]*\d{4})',nr(FIXREF.get(q['id'])))
                v_=[o for o in l if r_ and nr(o['code'])==r_[1]]
                if r_ and not v_:no['rolex number not read']+=1;continue
                if v_:a=v_[0];pr=a if a['p'] else None;cov.add(nr(a['code']));im_=[[u,''] for u in a['im']]
            TAKEN.add(q['id']);sc=0 if pr and q.get('p') and abs(q['p']-pr['p'])<=1 else 1 if pr else 2
            if DN.get(q['id'],9)<=sc:continue
            DN[q['id']]=sc
            z=PT.setdefault(q['id'],{});won='한국' in (q.get('pSrc') or '') or '공식 홈페이지(' in (q.get('pSrc') or '')
            if pr and (not q.get('p') or not pr['fp'] and (not won or abs(q['p']-pr['p'])>1 or z.get('p') not in(None,pr['p']))):z.update(p=pr['p'],pAt=AT,pSrc=KRS if not pr['fp'] else f"브랜드 공식 온라인 스토어의 {WH[pr['fp'][1]]} 가격",np=None,fp=pr['fp']);no['priced '+b]+=1
            elif not pr and a['ask'] and not q.get('p'):z.update(np=2)
            os_=dict(q.get('spec') or {});ns={k:v for k,v in a['spec'].items() if v}
            if q.get('fx') and ns:
                sp={**{k:v for k,v in os_.items() if k not in ns},**ns};z['spec']=dict(list({**ns,**{k:v for k,v in sp.items() if k not in ns}}.items())[:9]);
                if a['mt']:z['mt']=a['mt'] if '캐시미어' not in q['k'] or 'cashmere' in a['mt'] else a['mt'][:4]+['cashmere']
            if cl and not q.get('cl'):z['cl']=cl
            if not a['k'] and z.get('src') and z.get('p') and not(pr and pr['p']==z['p']):continue
            z['src']=quote((pr or a)['src'],safe=":/?&=%,;+@!$()*~#-._")
            if q['id'] in FIXREF:
                e=next((o for o in l if nr(o['code'])==nr(FIXREF[q['id']])),None)
                if e:im_=[[u,''] for u in e['im']];z.update(p=e['p'],pAt=AT,pSrc=KRS,np=None,fp=None) if e['p'] else 0;z['src']=quote(e['src'],safe=':/?&=%,;+@!$()*~#-._')
            if im_ and q['id'] not in CAND:CAND[q['id']]={'im':im_[:8],**({'old':1} if q['id'] in OFF else {'new':1})}
        a,pr=a0_,pr0_;no['had '+b]+=1
        if not cov or nr(a['code']) in cov or b!='rolex':continue
        no['another dial '+b]+=1
    if not a['k']:no['no name '+b]+=1;continue
    it=dict(id='',b=b,n=a['n'],k=re.sub(r'\s+',' ',GOLD(a['k']).replace('웻 ','웨트 '))[:60].strip(),c=a['c'],s=a['s'],g=a['g'],fx=1)
    if pr:
        it.update(p=pr['p'],pAt=AT,pSrc=KRS if not pr['fp'] else f"브랜드 공식 온라인 스토어의 {WH[pr['fp'][1]]} 가격")
        if pr['fp']:it['fp']=pr['fp']
    else:it.update(p=0,np=2 if a['ask'] else 1)
    it.update(cl=cl if a['c']!='beauty' else [],mt=a['mt'],spec=a['spec'],src=quote((pr or a)['src'],safe=":/?&=%,;+@!$()*~#-._"));it['_c']=a['code'];it['_im']=im;it['_col']=a['col'] or '';N.append(it)
ENK={'ring':'Ring','band':'Wedding band','engagement':'Solitaire ring','earring':'Earrings','hoop':'Hoop earrings','stud':'Stud earrings','necklace':'Necklace','longneck':'Long necklace','bracelet':'Bracelet','bangle':'Bangle','brooch':'Brooch','charm':'Charm'}
nk=lambda t:re.sub(r'[^a-z0-9가-힣]','',t.lower());H=collections.Counter((q['b'],nk(q['k'])) for q in CUR)
for step in(lambda x:(x['spec'].get('소재') or '').split(',')[0],lambda x:x['_col'] if re.search('[가-힣]',x['_col']) and len(x['_col'])<14 else '',lambda x:re.sub(r' \d+개.*$','',(x['spec'].get('스톤') or '').split(',')[0])[:20] if x['c']=='jewelry' else '',lambda x:(x['spec'].get('스톤') or '').split(',')[0][:20] if x['c']=='jewelry' else x['spec'].get('크기','')[:18] or x['spec'].get('케이스','').split(', 두께')[0][:12],lambda x:x['_c']):
    D=collections.Counter((x['b'],nk(x['k'])) for x in N);V=collections.defaultdict(set)
    for x in N:V[x['b'],nk(x['k'])].add(step(x) or '')
    for x in N:
        if D[x['b'],nk(x['k'])]>1 and len(V[x['b'],nk(x['k'])])>1 or H[x['b'],nk(x['k'])]:
            z=step(x);z=re.sub(r'^18K | \d+%$','',z or '')
            if z and nk(z) not in nk(x['k']) and len(x['k'])+len(z)<=56:x['k']=f"{x['k'][:-1]}, {z})" if x['k'].endswith(')') else f"{x['k']} ({z})"
D=collections.Counter((x['b'],nk(x['k'])) for x in N)
for x in N:
    if D[x['b'],nk(x['k'])]>1 or H[x['b'],nk(x['k'])]:x['k']=re.sub(r' \([^()]*\)$','',x['k'])[:56-len(x['_c'])].rstrip(' ,')+f" ({x['_c']})"
# told apart by the number alone, at one price and with the same facts: colours or sizes of one thing (not watches and glasses: there the number is the model)
MG=collections.OrderedDict();N2=[]
for x in N:
    q=x['k'].endswith(x['_c']+')') and x['c']!='watch' and x['s'] not in('sunglasses','glasses')
    if not q:N2.append(x);continue
    k_=(x['b'],x['s'],x['k'][:-len(x['_c'])-1].rstrip(' ,('),x['p'],json.dumps(x.get('spec'),ensure_ascii=False,sort_keys=True));y=MG.get(k_)
    if y is None:MG[k_]=x;N2.append(x);x['_b']=k_[2]+(')' if k_[2].count('(')>k_[2].count(')') else '');continue
    no['one thing under two numbers '+x['b']]+=1;y['_m']=1;y['cl']=uq((y.get('cl') or [])+(x.get('cl') or []))[:12];y['_im']=y['_im']+[i for i in x['_im'][:1] if i[0] not in {j[0] for j in y['_im']}]
D=collections.Counter((x['b'],nk(x.get('_b') if x.get('_m') else x['k'])) for x in N2)
for x in N2:
    if x.get('_m') and D[x['b'],nk(x['_b'])]==1 and not H[x['b'],nk(x['_b'])]:x['k']=x['_b']
    x.pop('_m',0);x.pop('_b',0)
N=N2
slug=lambda s:re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',s.lower())).strip('-');F=[]
import kword
N=[x for x in N if not kword.PET.search(x['k'])]
def beauty(R):
    """Prada and Miu Miu beauty: the kind by what the name says, one entry for all sizes of a scent (the price is that of the smallest)"""
    G={};O=[]
    for x in R:
        if x['b'] not in('prada','miu-miu') or x['c']!='beauty':O.append(x);continue
        k=x['k'];x['s']=next((s for r,s in(('향초|캔들','candle'),('헤어','haircare'),('핸드|바디','bodycare'),('어그멘티드 스킨|아이 크림|세럼|더 크림|토너|클렌|에센스 로션','skincare'),('프라이머|컨실러|파운데이션|쿠션|세팅 파우더','base'),('립|글로시 리퀴드 밤','lip'),('섀도|마스카라|펜슬|블러셔|치크|파우더 컬러|하이라이터','eyecheek')) if re.search(r,k)),'perfume')
        q_=re.search(r'([0-9A-Z]{5,}_[0-9A-Z]{3,})',x.get('n') or '')
        if q_:x['n']={'base':'Face makeup','skincare':'Skincare','lip':'Lip','eyecheek':'Eye and cheek','candle':'Candle','haircare':'Hair care','bodycare':'Hand and body care'}.get(x['s'],'House fragrance')+' '+q_[1]
        if '리필' in k:continue
        m=re.search(r'(?i)\s*(\d+(?:\.\d+)?) ?ml\b',k)
        if not m:O.append(x);continue
        z=float(m[1]);x['k']=re.sub(r'\s+',' ',k.replace(m[0],' ')).strip();key=(x['b'],x['_c'])
        if key in G:G[key].append((z,x))
        else:G[key]=[(z,x)]
    for key,l in G.items():
        l.sort(key=lambda t:t[0]);z,x=l[0];x['spec']=dict(x.get('spec') or {});x['spec']['용량']=' / '.join(f'{a:g}' for a,_ in l)+'ml';O.append(x)
    return O
N=beauty(N)
for x in N:
    im=x.pop('_im');c=x.pop('_c');x.pop('_col')
    if not x['n']:x['n']=ENK.get(x['s'],TYE.get(x['s'],'Item'))+' '+c
    i=slug(x['b']+'-'+x['n'])[:64].strip('-');j=i;z=2
    for q in('cl','mt','spec'):
        if not x.get(q):x.pop(q,None)
    if x.get('np') and not x.get('spec') and not x.get('mt'):no['nothing but a name']+=1;continue
    while j in IDS:j=f'{i[:61].rstrip("-")}-{z}';z+=1
    x['id']=j;IDS.add(j);x['n']=re.sub(r'\s+',' ',x['n'])[:90];F.append(x)
    if im:CAND[j]={'im':im[:8],'new':1}
PT={i:z for i,z in PT.items() if z}
open('.work/lux/big_bad.txt','w').write('\n'.join(f'{a}\t{b_}' for a,b_ in BAD));open('.work/lux/big_kx.txt','w').write('\n'.join(map(str,KX)));open('.work/lux/big_same.txt','w').write('\n'.join(map(str,SAMEL)));print(len(F),'new',sum(1 for x in F if x.get('p')),'priced;',len(PT),'patched;',len(CAND),'with pictures;',dict(collections.Counter(x['b'] for x in F)));print(dict(no))
if '-n' in sys.argv:
    import random;random.seed(int(sys.argv[-1]));B=sys.argv[2] if len(sys.argv)>3 else None
    for x in random.sample([x for x in F if not B or x['b']==B],min(26,sum(1 for x in F if not B or x['b']==B))):print(x['b'][:8],'|',x['k'],'|',x['n'][:46],'|',x['s'],x['g'][0],x.get('fp') or x['p'],x.get('cl'),x.get('mt'),x.get('spec'),len(CAND.get(x['id'],{'im':[]})['im']))
else:
    import kword;print(kword.run(F,[(y['b'],y['k']) for y in map(json.loads,open('.work/cur0.jsonl'))]),'names spelled in Korean');open(OUT+'kb.products.jsonl','w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in F));open(OUT+'zzskb.patches.jsonl','w').write(''.join(json.dumps(dict(id=i,patch=z),ensure_ascii=False)+'\n' for i,z in PT.items()));json.dump(CAND,open('.work/lux/cand_big.json','w'),ensure_ascii=False)
