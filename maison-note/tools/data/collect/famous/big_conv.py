# pages of the famous houses read by kr_big.py -> kb.products.jsonl (new), zzkb.patches.jsonl (facts, prices and pictures for the ones we had), .work/lux/cand_big.json
import json,re,glob,collections,sys,html,os
from urllib.parse import unquote as Q,quote
sys.path[:0]=['.work/lux','.work'];src=open('.work/lux/kr_conv.py').read();exec(src[:src.index("CODE={")]) # cols, mats, clean, comp, size, title, uq, nz …
OUTS={'kb','ko','lx','pk'};BIG=['van-cleef','cartier','rolex','tudor','brioni','prada','miu-miu','bottega-veneta','balenciaga','alexander-mcqueen','givenchy']
try:MINE={json.loads(l)['id'] for l in open(OUT+'kb.products.jsonl')}
except FileNotFoundError:MINE=set()
CUR=[json.loads(l) for l in open('.work/cur.jsonl')];CUR=[p for p in CUR if p['id'] not in MINE and p['b'] in BIG];IDS={json.loads(l)['id'] for l in open('.work/cur.jsonl')}-MINE
FX={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CAD':925.93};WH={'USD':'미국','EUR':'유럽','GBP':'영국','CAD':'캐나다'}
nr=lambda t:re.sub(r'[^A-Z0-9]','',(t or '').upper())
REF={'van-cleef':r'/(vc[a-z0-9]{6,10})---','cartier':r'-((?:CR)?[A-Z0-9]{6,12})\.html$','rolex':r'/(m\d[0-9a-z]+-\d{4})$','tudor':r'/(m\d[0-9a-z]+-\d{4})$','brioni':r'-([A-Z0-9]{10,})$','prada':r'/([A-Z0-9]{5,}_[A-Z0-9]+)_[A-Z0-9_]+$','miu-miu':r'/([A-Z0-9]{5,}_[A-Z0-9]+)_[A-Z0-9_]+$','bottega-veneta':r'-([A-Z0-9]{9,})\.html$','balenciaga':r'-([A-Z0-9]{9,})\.html$','alexander-mcqueen':r'-([A-Z0-9]{9,})\.html$','givenchy':r'/([A-Z0-9]{8,})-[A-Z0-9]+\.html$'}
STY={'bottega-veneta':lambda c:c[:-4],'balenciaga':lambda c:c[:-4],'alexander-mcqueen':lambda c:c[:-4],'brioni':lambda c:c[:-4] if len(c)>12 else c}
GOLD=lambda t:t.replace('옐로우 골드','옐로 골드').replace('플래티늄','플래티넘').replace('핑크골드','핑크 골드')
no=collections.Counter();O=[]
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
def row(b,x,**k):
    k.update(b=b,src=x['u']);k.setdefault('col','');k.setdefault('fp',None);k['spec']={a:str(v)[:80] for a,v in k['spec'].items() if v};O.append(k)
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
    bc=x['bc'];w='watch' if re.search('시계|워치',n+' '.join(bc)) and not re.search('네크리스|브레이슬릿,|펜던트',n) else 'jewelry'
    s=ksub(n,bc,w)
    if not s:no['vca kind']+=1;return
    if re.search('high-jewelry|하이 주얼리',x['u']+' '.join(bc)) and s in('ring','earring','necklace','bracelet','brooch'):pass
    d=p.get('description') or '';m2=GOLD(met) or GOLD(', '.join(dict.fromkeys(re.findall(r'(?:18K )?(?:화이트|옐로우?|로즈|핑크) 골드|플래티[늄넘]|\d*K?',d)[:1])))
    st=re.search(r' · 스톤 · (.*?) · (?:사이즈|클래스프|순중량|제조자|케이스|스트랩|무브먼트|다이얼)',t);sp={'소재':m2}
    if st:sp['스톤']=re.sub(r': 스톤 (\d+)개, ',r' \1개, ',re.sub(r'( · |, )?(각|천연) ?스톤은.*$','',st[1]).replace(' · ',', '))[:78].rstrip(', ')
    for k,z in(('브레이슬릿 사이즈','길이'),('네크리스 사이즈','길이'),('체인 길이','길이'),('모티브 사이즈','모티브'),('클립 사이즈','크기'),('케이스 직경','케이스')):
        m=re.search(re.escape(k)+r' ?: ?([\d.,x× ~-]+ ?(?:cm|mm|인치))',t)
        if m and z not in sp:sp[z]=m[1].replace(' cm','cm').replace(' mm','mm').strip()
    m=re.search(r' · 순중량 · ([\d.]+ ?g)',t)
    if m:sp['중량']=m[1]
    if '원산지 · 프랑스' in t:sp['제조']='프랑스'
    if w=='watch':
        for k,z in(('직경','케이스'),('무브먼트','무브먼트')):
            v=after(t,k,40)
            if v and re.search(r'\d|와인딩|쿼츠|오토',v):sp[z]=v.replace(' mm','mm')
    k=n+(' ('+re.sub('18K ','',re.split(', ',m2)[0])+')' if m2 and re.search('골드|플래티',m2) and re.sub('18K ','',re.split(', ',m2)[0]) not in GOLD(n) else '')
    mt=[z for z in mats(sp.get('소재','')) if z!='metal'];S=(sp.get('소재','')+sp.get('스톤',''))
    for a,z in(('다이아','diamond'),('사파이어|에메랄드|루비|말라카이트|터콰이즈|카닐리언|커닐리언|커넬리언|라피스|칼세도니|아게이트|타이거 아이|산호|스페사타이트|가넷|차보라이트','gem'),('마더 오브 펄|자개|오닉스','mop'),('진주','pearl')):
        if re.search(a,S) and z not in mt:mt.append(z)
    pr,fp=money('van-cleef',p,t,d);cl=uq([{'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver'}[z] for z in mt if z in('yg','wg','rg','platinum')])
    sl=x['u'].split('---')[-1][:-5];ask=not pr and re.search('가격 문의|문의하기 · 가격|요청 시',t[:1500])
    row('van-cleef',x,code=code,st=code,n=title(sl)[:76]+' '+code,k=k,c='watch' if w=='watch' else 'jewelry',s=s,g=['M'] if re.search('맨즈|남성|Pierre Arpels|피에르 아펠|커프링크',n) else ['W'],p=pr,fp=fp,cl=cl,mt=mt[:5],spec=sp,im=pics(p,x),ask=bool(ask))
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
TK=[('Black Bay Chrono','블랙 베이 크로노'),('Black Bay GMT','블랙 베이 GMT'),('Black Bay Pro','블랙 베이 프로'),('Black Bay Ceramic','블랙 베이 세라믹'),('Black Bay Bronze','블랙 베이 브론즈'),('Black Bay One','블랙 베이 원'),('Black Bay','블랙 베이'),('Pelagos Ultra','펠라고스 울트라'),('Pelagos FXD','펠라고스 FXD'),('Pelagos','펠라고스'),('Ranger','레인저'),('Royal','로열'),('Clair de Rose','클레어 드 로즈'),('1926','1926'),('Monarch','모나크'),('Northflag','노스플래그'),('Glamour','글래머'),('Style','스타일'),('Day','데이')]
def tudor(x,p,t,code):
    h=re.sub(r'^TUDOR ','',re.sub(r' 시계.*$','',nz(p.get('name') or '')));k=re.sub(r'^Tudor ','',h,flags=re.I)
    for a,z in TK:
        if a.lower() in k.lower():k=re.sub(a,z,k,flags=re.I);break
    else:no['tudor name '+h[:20]]+=1;return
    v=lambda a,n=70:after(t,a,n);cs=v('케이스 · 케이스',90) or v('케이스',90);ds=re.search(r'(\d\d(?:\.\d)?)mm',cs);th=re.search(r'케이스 두께: ([\d.]+)mm',t);wr=re.search(r'수심 ([\d,]+)미터',t);pw=re.search(r'약 (\d+)(시간|일)[^·]{0,12}파워',t);cal=re.search(r'칼리버 ([A-Z0-9-]+)',t)
    ct=' '.join([cs]+x['h1'].split());mt=[z for a,z in(('골드','yg'),('스틸','steel'),('티타늄','titanium'),('세라믹','ceramic'),('브론즈','bronze'),('실버','silver'),('카본','carbon')) if re.search(a,ct)]
    if '화이트 골드' in ct:mt=[z if z!='yg' else 'wg' for z in mt]
    dl=v('다이얼',50);br=(v('브레이슬릿 · 브레이슬릿',80) or v('스트랩 · 스트랩',80) or v('브레이슬릿',80) or v('스트랩',80));pr,fp=money('tudor',p,t,'')
    m0=', '.join(z for a,z in(('옐로우 골드|옐로 골드','옐로 골드'),('화이트 골드','화이트 골드'),('스테인리스 스틸|스틸','스테인리스 스틸'),('티타늄','티타늄'),('세라믹','세라믹'),('브론즈','브론즈'),('925 실버|실버','실버'),('카본','카본')) if re.search(a,cs)) or ''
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
    s=ksub(k,[],None) or ksub(k,[],'clothing')
    if not s:no['brioni kind']+=1;return
    pr,fp=money('brioni',p,'','');sl=x['u'].split('/')[-1][:-len(code)-1]
    row('brioni',x,code=code,st=k,n=title(sl)[:72]+' '+code,k=k,c=CATOF[s],s=s,g=['M'],p=pr,fp=fp,cl=uq([z for z in cols(p.get('color') or '') if z]),mt=[z for z in mats(m) if z][:5],spec={'소재':m[:78].replace('가죽 100%','가죽')},im=pics(p,x),col=p.get('color') or '',ask=False)
def prada(b,x,p,t,code):
    k=nz(p.get('name') or '');co=p.get('color') or ''
    if not co and p.get('hasVariant'):co=(p['hasVariant'] if isinstance(p['hasVariant'],list) else [p['hasVariant']])[0].get('color') or ''
    k=re.sub(r' - '+re.escape(co)+'$','',k) if co else re.sub(r' - [가-힣A-Za-z/ ]+$','',k)
    if not re.search('[가-힣]',k):no[b+' name']+=1;return
    cat=p.get('category') or '';cat=' > '.join(cat) if isinstance(cat,list) else cat;bc=[z.strip() for z in cat.split('>') if z.strip()] or [z for z in x['bc'] if z!=k]
    s=ksub(k,bc)
    if not s:no[b+' kind']+=1;return
    c=CATOF[s];dm=re.search(r'높이:? ?([\d.]+) ?cm · (?:폭|너비|길이):? ?([\d.]+) ?cm · (?:깊이|폭):? ?([\d.]+) ?cm',t);dm2=re.search(r'(?:폭|너비):? ?([\d.]+) ?cm',t);f=lambda z:re.sub(r'\.0$','',z);sp={}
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
    pre=re.search(r'_(F[0-9A-Z]{4})',x['u'].split('/')[-1]);same=[i for i in im if not pre or pre[1] in i.replace('_','')] or im
    g=['W'] if '여성' in cat or b=='miu-miu' else ['M'] if '남성' in cat else ['U']
    row(b,x,code=code+(('_'+pre[1]) if pre else ''),st=code+k,n=(TYE.get(s,'Item')+' '+code),k=k,c=c,s=s,g=['U'] if c in('home','beauty') else g,p=pr,fp=fp,cl=uq([z for z in cols(co.replace('/',' ')) if z]),mt=[z for z in mats(sp.get('소재','')) if z][:5],spec=sp,im=same[:7],col=co,ask=False)
def kering(b,x,p,t,code):
    k=nz(p.get('name') or '') or x['h1'];co=p.get('color') or ''
    if not re.search('[가-힣]',k):no[b+' name']+=1;return
    if co and k.endswith(co):k=k[:-len(co)].strip(' -')
    k=re.sub(r' - .*$','',k);bc=[z for z in x['bc'] if z!=k];s=ksub(k,bc)
    if not s:no[b+' kind']+=1;return
    c=CATOF[s];m0=nz(re.sub('<[^>]+>',' ',p.get('material') or '')) if isinstance(p.get('material'),str) else '';cp=comp(t) or '';cp=cp if agree(k,cp) else ''
    sp={'소재':cp or (m0 if re.search('[가-힣]',m0) and len(m0)<60 else ''),'크기':size(t) if c in('bag','acc','home') else ''}
    m=re.search(r'(?:굽|힐)[^\d·]{0,10}(\d{1,3}(?:[.,]\d)?) ?(mm|cm)',t)
    if c=='shoes' and m:v=float(m[1].replace(',','.'))/(10 if m[2]=='mm' else 1);sp['굽']=(f'{v:.1f}'.rstrip('0').rstrip('.')+'cm') if .5<=v<=17 else ''
    m=re.search(r'(?:제조국|원산지|Made in|제작)\s*:?\s*·?\s*(이탈리아|Italy)|(이탈리아)(?: 제조|에서 제작| 제작)',t)
    if m:sp['제조']='이탈리아'
    pr,fp=money(b,p,t,'');u=Q(x['u']);g=['W'] if re.search('여성',' '.join(bc)+t[:200]) else ['M'] if re.search('남성',' '.join(bc)+t[:200]) else None
    row(b,x,code=code,st=STY[b](code)+k if b in STY else code,n=TYE.get(s,'Item')+' '+code,k=clean(b,k),c=c,s=s,g=g or DOM.get(b+'/'+c) or ['U'],p=pr,fp=fp,cl=uq([z for z in cols(co or k) if z]),mt=[z for z in mats(sp.get('소재','') or k) if z][:5],spec=sp,im=pics(p,x),col=co,ask=False)
def cartier(x,p,t,code):
    k=nz(p.get('name') or '') or x['h1'];k=re.sub(r'\s*-\s*까르띠에.*$','',k);u=Q(x['u'])
    if not re.search('[가-힣]',k):no['cartier name']+=1;return
    sh=u.split('/')[4];only={'주얼리':'jewelry','시계':'watch','향수':'beauty'}.get(sh);bc=[z for z in x['bc'] if z!=k];s=ksub(k,bc+u.split('/')[4:-1],only)
    if not s:no['cartier kind']+=1;return
    c=CATOF[s];d=nz(re.sub('<[^>]+>',' ',html.unescape(p.get('description') or '')));sp={}
    m=re.findall(r'(?:18K )?(?:옐로우?|핑크|로즈|화이트) 골드(?:\(750/1000\))?|플래티[늄넘]|스틸|티타늄|ADLC',d);
    if c in('jewelry','watch') and m:sp['소재']=GOLD(re.sub(r'\(750/1000\)','',', '.join(dict.fromkeys(m[:2]))))
    st=re.findall(r'다이아몬드|에메랄드|사파이어(?! 크리스탈)|루비|오닉스|차보라이트|가닛|가넷|크리소프레이즈|커닐리언|카닐리언|말라카이트|자개|마더 ?오브 ?펄|라피스 라줄리|아쿠아마린|스피넬(?! 카보숑)|진주',d)
    if c=='jewelry' and st:sp['스톤']=', '.join(dict.fromkeys(st))[:60]
    ct=re.search(r'총 ([\d.]+) ?캐럿',d)
    if ct and '스톤' in sp:sp['스톤']+=f' (총 {ct[1]}캐럿)'
    w=re.search(r'폭:? ?([\d.,]+) ?mm',d)
    if c=='jewelry' and w:sp['폭']=w[1].replace(',','.')+'mm'
    if c=='watch':
        z=re.search(r'(?:직경|사이즈|크기|케이스)[^\d]{0,14}([\d.,]+ ?mm ?[x×X] ?[\d.,]+ ?mm|[\d.,]+ ?[x×X] ?[\d.,]+ ?mm|[\d.,]+ ?mm)',d);th=re.search(r'두께:? ?([\d.,]+) ?mm',d)
        if z:sp['케이스']=re.sub(r' ?mm(?= ?[x×X])','',z[1]).replace(' mm','mm').replace(',','.')+(f", 두께 {th[1].replace(',','.')}mm" if th else '')
        z=re.search(r'(오토매틱|쿼츠|매뉴팩처|메커니컬|기계식)[^.,]{0,40}?무브먼트[^.,]{0,24}?((?:칼리버 )?[\d]{3,4} ?M[CV]|)',d)
        if z:sp['무브먼트']={'오':'자동','쿼':'쿼츠','매':'','메':'기계식','기':'기계식'}[z[1][0]]+(', '+z[2] if z[2] else '')
        if '오토매틱' in d:sp['무브먼트']=re.sub('^(기계식|)','자동',sp.get('무브먼트','')) if '자동' not in sp.get('무브먼트','') else sp['무브먼트']
        z=re.search(r'(\d+) ?bar',d)
        if z:sp['방수']=str(int(z[1])*10)+'m'
        z=re.search(r'(?:스트랩|브레이슬릿)[:은]? ?([^.]{4,40})',d)
    if c in('bag','acc'):
        z=re.search(r'([\d.,]+) ?(?:cm)? ?[x×X] ?([\d.,]+) ?(?:cm)? ?[x×X] ?([\d.,]+) ?cm',d)
        if z:sp['크기']=' x '.join(a.replace(',','.') for a in z.groups())+'cm'
        z=re.findall(r'송아지 가죽|카프스킨|소가죽|나파 가죽|스웨이드|양가죽|램스킨|실크|캐시미어|울|아세테이트|스털링 실버|캔버스',d);sp['소재']=', '.join(dict.fromkeys(z[:2])) if z else ''
    if c=='beauty':
        z=re.search(r'(\d+) ?ml',k+' '+d)
        if z:sp['용량']=z[1]+'ml'
    mt=[z for z in mats(sp.get('소재','')) if z!='metal'];S=sp.get('스톤','')+(' 다이아' if c=='watch' and '다이아몬드' in d else '')
    for a,z in(('다이아','diamond'),('에메|사파|루비|차보|가닛|가넷|크리소|커닐|카닐|말라|라피스|아쿠아|스피넬','gem'),('자개|마더|오닉스','mop'),('진주','pearl')):
        if re.search(a,S) and z not in mt:mt.append(z)
    pr,fp=money('cartier',p,t,'');cl=uq([{'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','steel':'silver'}[z] for z in mt if z in('yg','wg','rg','platinum','steel')]) if c in('jewelry',) else uq([z for z in cols(k) if z])
    k2=k+(' ('+re.sub('18K ','',sp['소재'].split(', ')[0])+')' if c=='jewelry' and sp.get('소재') and not re.search('골드|플래티',k) else '')
    ask=not pr and bool(re.search('가격 문의|요청 시 가격|가격은 문의',t[:2500]))
    row('cartier',x,code=code,st=code,n='',k=k2,c=c,s=s,g=['U'] if s in('band','homescent') or c=='home' else ['M'] if re.search('남성|커프링크',u) else ['W'] if c=='jewelry' or re.search('여성',u) else ['U'],p=pr,fp=fp,cl=cl,mt=[] if c=='beauty' else mt[:5],spec=sp,im=pics(p,x),ask=ask)
for b in BIG:
    f=f'.work/lux/kr/{b}.jsonl'
    if not os.path.exists(f):continue
    for l in open(f):
        x=json.loads(l);p=(x['ld'] or [{}])[0];m=re.search(REF[b],Q(x['u']));t=near(x)
        if not m:no[b+' code']+=1;continue
        code=m[1].upper()
        try:{'van-cleef':vca,'rolex':rolex,'tudor':tudor,'brioni':brioni,'cartier':cartier}.get(b,lambda *a:(prada if b in('prada','miu-miu') else kering)(b,*a))(x,p,t,code)
        except Exception as e:no[b+' error '+type(e).__name__+' '+str(e)[:40]]+=1
# colours of one style are one item
GR=collections.OrderedDict()
for o in O:GR.setdefault((o['b'],o['st']),[]).append(o)
BYREF=collections.defaultdict(list)
for q in CUR:BYREF[q['b']].append((nr(q['n'])+' '+nr(Q(q.get('src') or '').split('/')[-1])+' '+nr((q.get('spec') or {}).get('레퍼런스')),q))
PT={};N=[];CAND={}
try:
    for l in open(OUT+'zzkb.patches.jsonl'):z=json.loads(l);PT[z['id']]=z['patch']
except FileNotFoundError:pass
AT='2026.12.23 확인';KRS='브랜드 공식 한국 사이트 가격';OFF=json.load(open('tools/photos/official.json'))
def key(b,o):
    c=nr(o['code'])
    if b=='cartier':return c[2:] if c.startswith('CR') and len(c)>8 else c
    if b in('rolex',):return re.match(r'M(\d{5,6}[A-Z]*)',c)[1] if re.match(r'M(\d{5,6}[A-Z]*)',c) else c
    if b in('prada','miu-miu'):return nr(o['code'].split('_')[0]+(o['code'].split('_')[1] if '_' in o['code'] else ''))
    if b in STY:return nr(STY[b](o['code']))
    return c
for (b,st),l in GR.items():
    a=l[0];ks={key(b,o) for o in l};full={nr(o['code']) for o in l};hit=[q for t,q in BYREF[b] if any(k and k in t for k in (full if b=='rolex' else ks))]
    if b=='rolex' and not hit:hit=[q for t,q in BYREF[b] if any(re.search(r'(?<!\d)M?'+k+r'(?!\d)',t) for k in ks) and not re.search(r'M\d{6}[A-Z]*\d{4}',t)][:1]
    P=[o for o in l if o['p'] and not o['fp']] or [o for o in l if o['p']];pr=min(P,key=lambda o:o['p']) if P else None
    cl=uq([c for o in l for c in o['cl']])[:12];im=[[u,''] for u in a['im']]+[[o['im'][0],o['col'][:16] if re.search('[가-힣]',o['col'] or '') else ''] for o in l[1:] if o['im']]
    if hit:
        for q in hit:
            z=PT.setdefault(q['id'],{});won='한국' in (q.get('pSrc') or '') or '공식 홈페이지(' in (q.get('pSrc') or '')
            if pr and (not q.get('p') or not pr['fp'] and (not won or abs(q['p']-pr['p'])>1)):z.update(p=pr['p'],pAt=AT,pSrc=KRS if not pr['fp'] else f"브랜드 공식 온라인 스토어의 {WH[pr['fp'][1]]} 가격",np=None,fp=pr['fp']);no['priced '+b]+=1
            elif not pr and a['ask'] and not q.get('p'):z.update(np=2)
            os_=dict(q.get('spec') or {});ns={k:v for k,v in a['spec'].items() if v}
            if q.get('fx'):
                sp={**{k:v for k,v in os_.items() if k not in ns},**ns};z['spec']=dict(list({**ns,**{k:v for k,v in sp.items() if k not in ns}}.items())[:9]);
                if a['mt']:z['mt']=a['mt']
            if cl and not q.get('cl'):z['cl']=cl
            z['src']=quote(a['src'],safe=":/?&=%,;+@!$()*~#-._")
            if im and q['id'] not in CAND:CAND[q['id']]={'im':im[:8],**({'old':1} if q['id'] in OFF else {'new':1})}
        no['had '+b]+=1;continue
    it=dict(id='',b=b,n=a['n'],k=GOLD(a['k'])[:60].strip(),c=a['c'],s=a['s'],g=a['g'],fx=1)
    if pr:
        it.update(p=pr['p'],pAt=AT,pSrc=KRS if not pr['fp'] else f"브랜드 공식 온라인 스토어의 {WH[pr['fp'][1]]} 가격")
        if pr['fp']:it['fp']=pr['fp']
    else:it.update(p=0,np=2 if a['ask'] else 1)
    it.update(cl=cl if a['c']!='beauty' else [],mt=a['mt'],spec=a['spec'],src=quote(a['src'],safe=":/?&=%,;+@!$()*~#-._"));it['_c']=a['code'];it['_im']=im;it['_col']=a['col'] or '';N.append(it)
ENK={'ring':'Ring','band':'Wedding band','engagement':'Solitaire ring','earring':'Earrings','hoop':'Hoop earrings','stud':'Stud earrings','necklace':'Necklace','longneck':'Long necklace','bracelet':'Bracelet','bangle':'Bangle','brooch':'Brooch','charm':'Charm'}
nk=lambda t:re.sub(r'[^a-z0-9가-힣]','',t.lower());H=collections.Counter((q['b'],nk(q['k'])) for q in CUR)
for step in(lambda x:(x['spec'].get('소재') or '').split(',')[0],lambda x:x['_col'] if re.search('[가-힣]',x['_col']) and len(x['_col'])<14 else '',lambda x:(x['spec'].get('스톤') or '').split(',')[0][:20] if x['c']=='jewelry' else x['spec'].get('크기','')[:18] or x['spec'].get('케이스','')[:12],lambda x:x['_c']):
    D=collections.Counter((x['b'],nk(x['k'])) for x in N)
    for x in N:
        if D[x['b'],nk(x['k'])]>1 or H[x['b'],nk(x['k'])]:
            z=step(x);z=re.sub('^18K ','',z or '')
            if z and nk(z) not in nk(x['k']) and len(x['k'])+len(z)<=56:x['k']=f"{x['k'][:-1]}, {z})" if x['k'].endswith(')') else f"{x['k']} ({z})"
D=collections.Counter((x['b'],nk(x['k'])) for x in N)
for x in N:
    if D[x['b'],nk(x['k'])]>1 or H[x['b'],nk(x['k'])]:x['k']=re.sub(r' \([^()]*\)$','',x['k'])[:56-len(x['_c'])].rstrip(' ,')+f" ({x['_c']})"
slug=lambda s:re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',s.lower())).strip('-');F=[]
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
print(len(F),'new',sum(1 for x in F if x.get('p')),'priced;',len(PT),'patched;',len(CAND),'with pictures;',dict(collections.Counter(x['b'] for x in F)));print(dict(no))
if '-n' in sys.argv:
    import random;random.seed(int(sys.argv[-1]));B=sys.argv[2] if len(sys.argv)>3 else None
    for x in random.sample([x for x in F if not B or x['b']==B],min(26,sum(1 for x in F if not B or x['b']==B))):print(x['b'][:8],'|',x['k'],'|',x['n'][:46],'|',x['s'],x['g'][0],x.get('fp') or x['p'],x.get('cl'),x.get('mt'),x.get('spec'),len(CAND.get(x['id'],{'im':[]})['im']))
else:
    open(OUT+'kb.products.jsonl','w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in F));open(OUT+'zzkb.patches.jsonl','w').write(''.join(json.dumps(dict(id=i,patch=z),ensure_ascii=False)+'\n' for i,z in PT.items()));json.dump(CAND,open('.work/lux/cand_big.json','w'),ensure_ascii=False)
