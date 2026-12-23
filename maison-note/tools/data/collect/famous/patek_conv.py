# Patek Philippe pages (.work/patek/pages.jsonl) -> list prices, full tables of facts, and the references we lacked: pk.products.jsonl, zzpk.patches.jsonl, .work/patek/cand.json
import json,re,collections,sys
L={}
for l in open('.work/patek/pages.jsonl'):x=json.loads(l);L[x['ref'].upper()]=x
C=[json.loads(l) for l in open('.work/cur.jsonl')];OUT='tools/data/catalog/'
try:ME={json.loads(l)['id'] for l in open(OUT+'pk.products.jsonl')}
except FileNotFoundError:ME=set()
C=[p for p in C if p['id'] not in ME];P=[p for p in C if p['b']=='patek-philippe'];IDS={p['id'] for p in C}
nr=lambda s:re.sub(r'[^A-Z0-9]','',s.upper())
MET=[('White gold and rose gold','화이트 골드, 로즈 골드',['wg','rg']),('Rose gold and white gold','로즈 골드, 화이트 골드',['rg','wg']),('Rose gold and steel','로즈 골드, 스테인리스 스틸',['rg','steel']),('Steel and rose gold','스테인리스 스틸, 로즈 골드',['steel','rg']),('White gold','화이트 골드',['wg']),('Rose gold','로즈 골드',['rg']),('Yellow gold','옐로 골드',['yg']),('Platinum','플래티넘',['platinum']),('Steel','스테인리스 스틸',['steel']),('Titanium','티타늄',['titanium']),('Sterling','스털링 실버',['silver']),('Silver','실버',['silver'])]
COL=[('blue-gray','블루 그레이','blue'),('blue-green','블루 그린','blue'),('midnight blue','미드나이트 블루','navy'),('navy blue','네이비','navy'),('ice blue','아이스 블루','sky'),('ice-blue','아이스 블루','sky'),('peacock blue','피콕 블루','blue'),('royal blue','로열 블루','blue'),('dusk blue','더스크 블루','blue'),('sapphire blue','사파이어 블루','blue'),('light blue','라이트 블루','sky'),('dark blue','다크 블루','navy'),('blue','블루','blue'),('olive green','올리브 그린','khaki'),('khaki green','카키 그린','khaki'),('bottle green','보틀 그린','green'),('green','그린','green'),('charcoal gray','차콜 그레이','grey'),('slate gray','슬레이트 그레이','grey'),('light gray','라이트 그레이','grey'),('gray','그레이','grey'),('graphite','그래파이트','grey'),('ebony black','에보니 블랙','black'),('black','블랙','black'),('chocolate brown','초콜릿 브라운','brown'),('dark chestnut','다크 체스트넛','brown'),('chestnut','체스트넛 브라운','brown'),('dark brown','다크 브라운','brown'),('light brown','라이트 브라운','brown'),('matara brown','마타라 브라운','brown'),('vintage brown','빈티지 브라운','brown'),('brown','브라운','brown'),('sand beige','샌드 베이지','beige'),('beige','베이지','beige'),('taupe','토프','brown'),('ivory','아이보리','white'),('cream','크림','white'),('rose-gilt','로즈 길트','rosegold'),('rose gilt','로즈 길트','rosegold'),('silvery','실버','silver'),('carmine red','카민 레드','red'),('burgundy','버건디','burgundy'),('red','레드','red'),('purple','퍼플','purple'),('violine','바이올린 퍼플','purple'),('plum','플럼','purple'),('orange','오렌지','orange'),('yellow','옐로','yellow'),('pink','핑크','pink'),('salmon','새먼','pink'),('golden','골드','gold'),('white','화이트','white')]
def col(t):
    t=' '+t.lower();b=[(t.find(' '+e),k,c) for e,k,c in COL if ' '+e in t]
    b=[x for x in b if not any(y is not x and y[0]==x[0] and len(y[1])>len(x[1]) for y in b)]
    return sorted(b)[0][1:] if b else ('','')
def dial(t):
    a=re.split(r'\. |, (?=(?:white|rose|yellow|gold|steel|black|transfer|hand|sword|applied|blackened|diamond|\d))',t)[0];l=a.lower();k,c=col(re.sub(r'with black[- ]gradient[- ]rim|and black[- ]gradient[- ]rim|with golden.*','',a.split(',')[0]));o=[]
    if 'mother-of' in l:k,c=(k+' ' if k else '')+'마더 오브 펄',c or 'white'
    elif 'paved' in l:k,c=('바게트 다이아몬드 파베' if 'baguette' in l else '다이아몬드 파베')+(', 사파이어' if 'sapphire' in l else ', 에메랄드' if 'emerald' in l else ', 루비' if 'rub' in l else ''),'silver'
    elif 'cloisonn' in l:k=(k+' ' if k else '')+'클루아조네 에나멜'
    elif 'enamel' in l:k=(k+' ' if k else '')+('그랑 푀 에나멜' if 'grand feu' in l else '에나멜')
    elif 'sapphire crystal' in l or 'transparent sapphire' in l:k='사파이어 글라스'+(f', {k}' if k else '')
    elif not k:return '',''
    elif re.search(r'(?i)hour circle|outer|disk|disc|hands|sky|crystal|openwork|skelet',a.split(',')[0]) or (len(a.split(',')[0])>60 and not re.match(r'(?i)(sunburst|lacquered|opaline|silvery|textured)',a)):return '',''
    if 'sunburst' in l:o.append('선버스트')
    if 'lacquer' in l:o.append('래커')
    if 'opaline' in l:o.append('오팔린')
    if 'varnish' in l:o.append('바니시')
    if 'guilloch' in l:o.append('기요셰')
    if 'embossed' in t.split(' applied')[0].lower() or 'carbon' in t.lower():o.append('엠보싱 무늬')
    if 'grained' in l:o.append('그레인')
    if 'black-gradient' in l or 'black gradient' in l:o.append('블랙 그러데이션')
    n=(', 아라비아 숫자' if re.search('arabic',t,re.I) else ', 로마 숫자' if re.search('roman',t,re.I) else ', 숫자 인덱스' if re.search('numerals',t,re.I) else '')
    n=', 브레게 숫자' if re.search('breguet numerals',t,re.I) else n
    return (k+(' '+' '.join(o[:3]) if o else '')+n),c
def strap(t,kind):
    a=t.split('. ')[0];l=a.lower();k,_=col(a)
    if kind=='Bracelet' or re.match(r'(?i)(rose gold|white gold|yellow gold|steel|platinum)',a) and 'leather' not in l:
        m=next((m for e,m,_ in MET if a.lower().startswith(e.lower())),'');return m+' 브레이슬릿' if m else ''
    s='악어가죽' if l.startswith('alligator') else '송아지 가죽' if 'calfskin' in l else '컴포지트 소재' if 'composite' in l else '새틴' if 'satin' in l else '누벅' if 'nubuck' in l else ''
    x=' 누벅' if 'nubuck' in l and s!='누벅' else ' 데님 무늬' if 'denim' in l else ' 카본 무늬' if 'carbon' in l else ' 패브릭 무늬' if 'fabric' in l else ''
    return (k+' '+s+x).strip() if s else ''
FN=[('Grande sonnerie','그랑 소네리'),('Minute repeater','미닛 리피터'),('Split-seconds','스플릿 세컨즈 크로노그래프'),('Instantaneous perpetual calendar','퍼페추얼 캘린더'),('In-line perpetual calendar','인라인 퍼페추얼 캘린더'),('Perpetual calendar','퍼페추얼 캘린더'),('Annual Calendar','애뉴얼 캘린더'),('Weekly calendar','위클리 캘린더'),('Tourbillon','투르비용'),('Flyback chronograph','플라이백 크로노그래프'),('1/10th of a second monopusher chronograph','1/10초 크로노그래프'),('hronograph','크로노그래프'),('World Time','월드 타임'),('Two time zones','두 시간대 표시'),('24-hour alarm','알람'),('Local time strike','현지 시각 타종'),('Moon phase','문페이즈'),('Grand date','그랑 데이트'),('ower reserve indication','파워 리저브 표시'),('Automaton','오토마톤'),('Regulator','레귤레이터'),('celestial','천체 표시'),('Date','날짜'),('Day, date','날짜'),('mall seconds','스몰 세컨즈')]
FAM=[('grand-complications','Grand Complications','그랑 컴플리케이션'),('complications','Complications','컴플리케이션'),('golden-ellipse','Golden Ellipse','골든 일립스'),('rare-handcrafts','Rare Handcrafts','레어 핸드크래프트'),('nautilus','Nautilus','노틸러스'),('aquanaut','Aquanaut','아쿠아넛'),('calatrava','Calatrava','칼라트라바'),('gondolo','Gondolo','곤돌로'),('cubitus','Cubitus','큐비투스'),('twenty','Twenty~4','트웬티~4'),('pocket','Pocket Watch','포켓 워치')]
def facts(x):
    t=x['x'];i=t.find('Technical characteristics')
    if i<0:return None
    q=t[i:];j=q.find(' · Front · ');q=q[:j if j>0 else 2600];g=lambda a:(re.search(r' · '+a+r' · ([^·]+)',q) or [0,''])[1].strip();s=collections.OrderedDict();s['레퍼런스']=x['ref'];mt=[];case=g('Case')
    for e,k,m in MET:
        if case.lower().startswith(e.lower()):s['소재']=k;mt=list(m);break
    pc=q[q.find(' · Case · '):q.find(' · Movement · ')];d=re.search(r'(?:Diameter[^·]*|Dimensions[^·]*|Width[^·]*|Size[^·]*): · ([\d.]+(?: ?[x×] ?[\d.]+)?) ?mm',pc);h=re.search(r'Thickness[^·]*: · ([\d.]+) ?mm',pc)
    if d:s['케이스']=d[1].replace('×','x').replace(' ','').replace('x',' x ')+'mm'+(f', 두께 {h[1]}mm' if h else '')
    dl,c=dial(g('Dial'))
    if dl:s['다이얼']=dl
    mv=re.search(r' · Movement · (.*?)(?: · (?:Diameter|Dimensions|Thickness|Number)|$)',q);fl=mv[1].split(' · ') if mv else []
    if fl:
        w='자동' if any(z.startswith('Self-wind') for z in fl) else '수동' if any('anual' in z for z in fl) else '쿼츠' if any('uartz' in z for z in fl) else ''
        s['무브먼트']=(w+(', ' if w else '')+'칼리버 '+fl[0].strip())[:80]
        o=[]
        for z in fl[1:]:
            for e,k in FN:
                if e.lower() in z.lower() and not(k=='날짜' and ('alendar' in ' '.join(fl) or not z.startswith('Date'))):
                    if k not in o and not(k=='크로노그래프' and any('크로노' in y for y in o)):o.append(k)
                    break
        if o:s['기능']=', '.join(o[:6])
    w=re.search(r'Water-resistant to (\d+) ?m',q)
    if w:s['방수']=w[1]+'m'
    elif 'Humidity- and dust' in q:s['방수']='습기·먼지 보호(방수 아님)'
    r=re.search(r'Power reserve: · (?:min\. )?(\d+)(?: hours)?(?: ?[–-] ?max\. (\d+))? ?hours',q) or re.search(r'Power reserve: · (?:min\. )?(\d+) (days)',q)
    if r:s['파워 리저브']=f'{r[1]}일' if r[2]=='days' else f'{r[1]}–{r[2]}시간' if r[2] else f'{r[1]}시간'
    for kd in('Strap','Bracelet'):
        b=strap(g(kd),kd) if g(kd) else ''
        if b:s[('브레이슬릿' if '브레이슬릿' in b else '스트랩')]=b;break
    if re.search(r'Gemsetting|diamond',q[:q.find(' · Movement')]) and re.search('diamond',q[:q.find(' · Movement')]):mt.append('diamond')
    if re.search(r'(?<!synthetic )(emerald|sapphires|rubies|tsavorite|spessartite)',q[:q.find(' · Movement')]):mt.append('gem')
    return s,mt,c,fl
def kind(fl,fam):
    t=' '.join(fl).lower()
    if 'minute repeater' in t or 'sonnerie' in t or 'split-seconds' in t:return 'complication'
    if 'tourbillon' in t:return 'tourbillon'
    if 'skelet' in t:return 'skeleton'
    if 'calendar' in t:return 'calendar'
    if 'chronograph' in t:return 'chrono'
    if 'world time' in t or 'time zones' in t:return 'gmt'
    if fam in('nautilus','aquanaut','cubitus'):return 'luxsport'
    return {'calatrava':'dress','golden-ellipse':'dress','gondolo':'shaped','twenty':'jewelwatch'}.get(fam,'otherwatch')
N=[];PT={};CAND={};no=collections.Counter();AT='2026.12.23 확인';SRC='브랜드 공식 한국 가격'
BY=collections.defaultdict(list)
for p in P:BY[nr(p['n'])+' '+nr((p.get('src') or '').split('/')[-1])].append(p)
for ref,x in sorted(L.items()):
    f=facts(x);pr=x['p'];won=int(pr['amount']) if pr.get('state')=='priced' and pr.get('currency')=='KRW' and pr['amount']>0 else 0
    if not f or '/movements/' in x['u'] or '소재' not in f[0] and not won:no['not a watch page']+=1;continue
    s,mt,c,fl=f;fam=next((a for a in FAM if a[0] in x['u'].split('/')[5]),None)
    m=[p for k,l in BY.items() if nr(ref) in k for p in l if re.search(r'(?<![0-9])'+re.escape(nr(ref))+r'(?![0-9])',k)]
    if m:
        for p in m:
            z={}
            if won:z.update(p=won,pAt=AT,pSrc=SRC,np=None,fp=None)
            sp=dict(p.get('spec') or {});keep={k:v for k,v in sp.items() if k not in s and k not in('파워리저브','표시','숫자','베젤','브레이슬릿','스트랩')};ns=dict(s)
            for k,v in keep.items():
                if len(ns)<(9 if p.get('fx') else 5):ns[k]=v
            if not p.get('fx'):ns=dict(list({**{k:v for k,v in s.items() if k!='레퍼런스'}}.items())[:5]) # the older items show five facts
            z['spec']=ns;z['mt']=list(dict.fromkeys(mt))[:5]
            if c:z['cl']=[c]
            z['src']=x['u'];PT[p['id']]=z
            if not p.get('ph'):CAND[p['id']]=x['u']
        continue
    if not fam:no['family '+x['u'].split('/')[5]]+=1;continue
    fn=s.get('기능','').split(', ')[0];t2={'날짜':'','스몰 세컨즈':'','문페이즈':'문페이즈'}.get(fn,fn);en={'미닛 리피터':'Minute Repeater','퍼페추얼 캘린더':'Perpetual Calendar','인라인 퍼페추얼 캘린더':'In-Line Perpetual Calendar','애뉴얼 캘린더':'Annual Calendar','크로노그래프':'Chronograph','플라이백 크로노그래프':'Flyback Chronograph','월드 타임':'World Time','두 시간대 표시':'Travel Time','투르비용':'Tourbillon','스플릿 세컨즈 크로노그래프':'Split-Seconds Chronograph','문페이즈':'Moon Phases','알람':'Alarm','위클리 캘린더':'Weekly Calendar'}.get(t2,'')
    if t2=='두 시간대 표시':t2='트래블 타임'
    n=f"{fam[1]} {ref}"+(' '+en if en else '');k=f"{fam[2]} {ref}"+(' '+t2 if t2 and en else '')
    i=re.sub(r'-+','-',re.sub(r'[^a-z0-9]+','-',('patek-philippe-'+n).lower())).strip('-')[:64].strip('-')
    if i in IDS:no['id']+=1;continue
    IDS.add(i);w=bool(re.search(r'\bladies|\bwomen|feminine|Luce',x['x'][:x['x'].find('Technical char')]) or fam[0]=='twenty')
    q=dict(id=i,b='patek-philippe',n=n,k=k,c='watch',s=kind(fl,fam[0]),g=['W'] if w else ['U'],fx=1)
    q.update(p=won,pAt=AT,pSrc=SRC) if won else q.update(p=0,np=1)
    q.update(cl=[c] if c else [],mt=list(dict.fromkeys(mt))[:5],spec=dict(list(s.items())[:9]),src=x['u'])
    N.append({a:b for a,b in q.items() if b not in([],{},None)});CAND[i]=x['u']
print(len(L),'pages;',len(PT),'items we had get facts,',sum('p' in z for z in PT.values()),'a won price;',len(N),'new,',sum(1 for q in N if q.get('p')),'with price; lacking a picture',len(CAND),dict(no))
import random
if '-n' in sys.argv:
    random.seed(int(sys.argv[-1]));B={p['id']:p for p in P}
    for i in random.sample(list(PT),min(14,len(PT))):print(B[i]['k'],B[i].get('spec'),'\n  ->',{k:v for k,v in PT[i].items() if v is not None})
    for q in random.sample(N,min(10,len(N))):print('NEW',q)
else:
    open(OUT+'pk.products.jsonl','w').write(''.join(json.dumps(q,ensure_ascii=False)+'\n' for q in N));open(OUT+'zzpk.patches.jsonl','w').write(''.join(json.dumps(dict(id=i,patch=z),ensure_ascii=False)+'\n' for i,z in PT.items()));json.dump(CAND,open('.work/patek/cand_pages.json','w'),indent=0)
