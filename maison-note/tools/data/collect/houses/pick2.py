# up to 60 models a brand (never more than half of what its shop lists), spread over the kinds; facts are read from the shop's text
import json,re,sys,collections,math,glob;sys.path[:0]=['.work/nh/py','.work']
import warnings;warnings.filterwarnings('ignore')
from mk import *
C=json.load(open('.work/nh/cand1.json'));B=collections.defaultdict(list)
for e in C:B[e['b']].append(e)
CAPN=int(sys.argv[1]) if len(sys.argv)>1 else 48;KEEP=[];st=collections.Counter();OLDCAP=int(sys.argv[2]) if len(sys.argv)>2 else 90
FXH=collections.defaultdict(set)
for f in glob.glob('tools/data/catalog/fx*.products.jsonl'):
    for l in open(f):
        q=json.loads(l);FXH[q['b']].add(re.sub(r'\?.*','',q['src']).rstrip('/').split('/')[-1]);FXH[q['b']].add('n:'+nrm(q['n']))
def spec_of(e):
    b=e['b']
    t=e['body'];T=e['t']+' . '+' ; '.join(i['title'] for i in e['items'][:2]);sp={};mt=[];c=e['c']
    lin=re.split(r'(?i)\b(lining|doublure|fodera|lined (in|with)|sole|semelle)\b',t)[0] if c in('clothing','bag') else t
    mo=e['opt'].get('material') or e['opt'].get('matériau') or []
    cp=comp(' '.join(map(str,mo))) or comp(lin) or comp(t)
    if c in('clothing','acc','home') and cp:
        sp['소재']=', '.join(f'{k} {num(str(p))}%' for p,k,i in cp[:4]);mt=[i for p,k,i in cp if i and p>=10]
    else:
        NO=re.compile(r"(?i)\b(leather|calf(skin)?|suede|cotton|silk|satin|lambskin|rubber|canvas|metal|wool|cashmere|cupro|viscose|nylon|wood(en)?|grosgrain|gold|silver|crystal|pearl)[- ]?(lin(ed|ing)|sole[sd]?|insole|trim\w*|details?|patch|strap|piping|buttons?|label|tab|drawstring|laces?|heel|tips?|base|dust|handles?|accents?|plated|tone|toned|finish\w*|hardware)\b|\b(lined (in|with)|trimmed (in|with)|available in|also (in|available)|pairs? with|inspired by|like)\b[^.;]{0,60}")
        def find(x,k=3):
            g=[];x=NO.sub(' ',LOOK.sub(' ',x))
            for r,ko,i in MW:
                m=r.search(x)
                if m:g.append((m.start(),ko,i));x=x[:m.start()]+' '*(m.end()-m.start())+x[m.end():]
            g.sort();h=[]
            sk={'calf','lambskin','grained','suede','patent','exotic','shearlingm'}
            for _,ko,i in g:
                if i=='leather' and any(y[2] in sk for y in g):continue
                h.append((ko,i))
            return h
        ok={'jewelry':{'yg','wg','rg','platinum','silver','titanium','steel','ceramic','diamond','mop','pearl','gem','crystal','bronze'},'watch':{'yg','wg','rg','platinum','titanium','steel','ceramic','bronze','diamond'},'home':{'porcelain','crystal','glass','wood','steel','silver','bronze','aluminum','leather','cashmere','wool','cotton','silk','resin','metal','ceramic','suede','calf','grained','exotic','alpaca','platinum'}}.get(c) or {'calf','lambskin','grained','suede','patent','exotic','shearlingm','leather','raffia','canvas','jacquard','nylon','rubber','mesh','silk','velvet','lace','tweedm','denimm','jersey','cashmere','vicuna','alpaca','wool','cotton','downm','resin','titanium','synthetic'}|({'silver','yg','steel','wood'} if e['s'] in('glasses','sunglasses','umbrella','writing','lighter','cuff','keyring','tech','hair','tie') else set())
        flt=lambda g:[x for x in g if x[1] in ok]
        got=flt(find(T)) if c!='beauty' else []
        if not got and c!='beauty':
            s2=re.split(r'(?<=[.!])\s',lin);got=flt(find(' . '.join(s2[:2]))) or flt(find(' . '.join(s2[2:7])))
        if c in('jewelry','watch'):
            me=[x for x in got if x[1] in('yg','wg','rg','platinum','silver','titanium','steel','ceramic','bronze')]
            if len(me)>1 and not flt(find(T)):got=[x for x in got if x not in me] # several metals offered: none is this item's own
            if c=='jewelry' and got and not any(x[1]=='diamond' for x in got) and re.search(r'(?i)\bdiamonds?\b',lin[:400]) and not re.search(r'(?i)without diamond',lin):got.append(('다이아몬드','diamond'))
        if e['s'] in('glasses','sunglasses'):got=[x for x in got if x[1] in('resin','titanium','steel','wood')]
        if got:sp['소재']=', '.join(dict.fromkeys(k for k,i in got[:3]));mt=[i for k,i in got[:3]]
    if c=='beauty':
        z=[x for x in sum([list(map(str,v)) for n,v in e['opt'].items() if re.search('size|title|taille|format|volume',n)],[]) if re.search(r'(?i)\d\s?(ml|g|oz)\b',x)]
        z=list(dict.fromkeys(re.sub(r'\s','',m[0]).lower() for x in z for m in [re.search(r'(?i)\d+(\.\d+)?\s?(ml|g)\b',x)] if m)) or [re.sub(r'\s','',m[0]).lower() for m in [re.search(r'(?i)\b\d{2,3}\s?(ml|g)\b',T)] if m]
        if z:sp['용량']=', '.join(z[:4])
        nt=[]
    if c in('bag','acc','home') or e['s'] in('charm','brooch'):
        d=dims(t)
        if d:sp['크기']=d
    if c=='shoes':
        m=re.search(r'(?i)(\d{1,3}(?:[.,]\d)?)\s?(mm|cm)\b[^.;,]{0,24}\b(heel|stiletto|platform|wedge)\b',t) or re.search(r'(?i)\b(?:heel(?: height)?|stiletto|talon)\b[^.;0-9]{0,22}(\d{1,3}(?:[.,]\d)?)\s?(mm|cm)\b',t)
        if m:
            v=float(m[1].replace(',','.'))/(10 if m[2].lower()=='mm' else 1)
            if .5<=v<=17:sp['굽']=num(str(v))+'cm';e['z']='h0' if v<2 else 'h1' if v<=4.4 else 'h2' if v<7.6 else 'h3'
    if e['s'] in('glasses','sunglasses'):
        m=re.search(r'\b([3-7]\d)\s?[-□x/ ]\s?([12]\d)(?:\s?[-x/ ]\s?(1[2-5]\d))?\b',' '.join(map(str,sum(e['opt'].values(),[])))+' '+T)
        if m:sp['크기']=f'렌즈 {m[1]}mm, 브리지 {m[2]}mm'+(f', 다리 {m[3]}mm' if m[3] else '')
    if c=='watch':
        m=re.search(r'(?i)\b(2\d|3\d|4\d)(?:[.,](\d))?\s?mm\b',T+' '+' '.join(map(str,sum(e['opt'].values(),[])))+' '+t)
        if m:
            v=float(m[1]+'.'+(m[2] or '0'));sp['케이스']=num(str(v))+'mm';e['z']='w1' if v<30 else 'w2' if v<36 else 'w3' if v<40 else 'w4' if v<43 else 'w5'
        m=re.search(r'(?i)\b(automatic|self-winding|quartz|manual(?:ly)?[- ]w\w+|hand-wound|automatique|remontage manuel)\b',t)
        if m:sp['무브먼트']={'a':'자동','s':'자동','q':'쿼츠','m':'수동','h':'수동','r':'수동'}[m[1][0].lower()]
        m=re.search(r'(?i)water[- ]resistan\w*[^.;0-9]{0,20}(\d{2,4})\s?(m\b|met)|(\d{2,4})\s?(m\b|met\w*)[^.;]{0,14}water',t)
        if m:sp['방수']=(m[1] or m[3])+'m'
    if c=='jewelry':
        m=re.search(r'(?i)\b(\d{1,2}(?:[.,]\d{1,2})?|[.,]\d{1,2})\s?(ct|cts|carats?|tcw|ctw)\b(?! ?(gold|yellow|white|rose))',t+' '+T)
        if m:
            v=float(m[1].replace(',','.') if m[1][0] not in '.,' else '0.'+m[1][1:])
            al={float(q[0].replace(',','.') if q[0][0] not in '.,' else '0.'+q[0][1:]) for q in re.findall(r'(?i)\b(\d{1,2}(?:[.,]\d{1,2})?|[.,]\d{1,2})\s?(ct|cts|carats?|tcw|ctw)\b(?! ?(?:gold|yellow|white|rose))',t+' '+T)}-{9.,14.,18.,22.,24.}
            tot=re.search(r'(?i)(\d{1,2}[.,]\d{1,2})\s?(?:tcw|ctw|ct\.? ?tw|carats? total|ct total)|total(?:ling|ing)?\b[^.;\d]{0,40}?(\d{1,2}[.,]\d{1,2})\s?(?:ct|carat)',t+' '+T)
            if tot and float((tot[1] or tot[2]).replace(',','.'))>=.05:sp['보석']=f"총 {('%.2f'%float((tot[1] or tot[2]).replace(',','.'))).rstrip('0').rstrip('.')}캐럿"
            elif len(al)==1 and .03<=v<=60 and v not in(9,14,18,22,24):sp['보석']=f"{('%.2f'%v).rstrip('0').rstrip('.')}캐럿"
    if e['s']=='game':sp.pop('소재',None);mt=[]
    P=[('핏',[('oversized|over-?sized|ample|loose[- ]fit','오버핏'),('relaxed fit|relaxed[- ]fit|coupe décontractée|relaxed silhouette','릴랙스 핏'),('slim[- ]fit|slim fit|fitted silhouette|fitted waist|coupe ajustée','슬림 핏'),('regular[- ]fit|classic fit|straight fit|coupe droite','레귤러 핏'),('boxy','박시 핏'),('wide[- ]leg','와이드 레그'),('straight[- ]leg','스트레이트 레그')]),
     ('여밈',[('double-?breasted','더블 브레스티드'),('single-?breasted','싱글 브레스티드'),('magnetic (snap|closure|flap|button|clasp|fastening)','자석'),('(two-way )?zip(per)? (closure|fastening|front|fly)|zip-?up|zip fastening','지퍼'),('turn-?lock|twist[- ](clasp|lock)','회전 잠금'),('button (closure|front|fastening|placket)|front button','단추'),('drawstring','조임 끈'),('hook[- ]and[- ]eye','훅'),('buckle (closure|fastening)|belt buckle fastening','버클'),('lace-?up','끈'),('elasticated waist(band)?','허리 밴드'),('slip-?on','끈 없이 신는 형태')]),
     ('넥라인',[('crew[- ]?neck|round neck|col rond','크루넥'),('v-?neck(line)?','브이넥'),('turtle-?neck|roll-?neck','터틀넥'),('mock-?neck|funnel neck|high neck','하이넥'),('boat neck','보트넥'),('halter','홀터넥'),('off-the-shoulder','오프숄더'),('strapless','스트랩리스'),('notch(ed)? lapel','노치드 라펠'),('peak(ed)? lapel','피크드 라펠'),('hood(ed)?','후드'),('scoop(ed)? neck','스쿱넥')]),
     ('앞코',[('pointed[- ]toe|pointed','포인티드'),('almond[- ]toe','아몬드'),('square(d)?[- ]toe|squared','스퀘어'),('round(ed)?[- ]toe','라운드'),('open[- ]toe|peep[- ]toe','오픈 토')])]
    for key,l in P:
        if key in('핏','넥라인') and c!='clothing' or key=='앞코' and c!='shoes' or key=='여밈' and c not in('clothing','bag','shoes') or len(sp)>=5:continue
        for r,ko in l:
            if key=='핏' and ko in('와이드 레그','스트레이트 레그') and e['s'] not in('pants','denim','jumpsuit','leatherpt'):continue
            if key=='넥라인' and e['s'] in('pants','denim','skirt','shorts','leatherpt','track','swim','lounge'):continue
            if key=='넥라인' and ko.endswith('라펠') and e['s'] not in('blazer','coat','suit','tweed','trench'):continue
            if key=='여밈' and c=='clothing' and ko in('자석','회전 잠금','끈','버클','끈 없이 신는 형태') or key=='여밈' and c=='shoes' and ko in('더블 브레스티드','싱글 브레스티드','단추','허리 밴드','자석','조임 끈') or key=='여밈' and c=='bag' and ko in('더블 브레스티드','싱글 브레스티드','끈','허리 밴드','끈 없이 신는 형태','훅'):continue
            if re.search(r'(?i)\b(?:'+r+r')\b',T+' . '+t):sp[key]=ko;break
    m=re.search(r'(?i)\b(SS|SPRING[- /]?SUMMER|SUMMER|SPRING|FW|AW|FALL[- /]?WINTER|AUTUMN[- /]?WINTER|WINTER|FALL|PF|PRE[- ]?FALL|RESORT|CRUISE|PS|PRE[- ]?SPRING)[- _]?(?:20)?(2[4-7])\b',' ; '.join(e['tags'])+' ; '+(t if c in('clothing','shoes','bag','acc') else ''))
    if m and c in('clothing','shoes','bag','acc') and len(sp)<5:
        k=m[1].upper().replace(' ','').replace('-','').replace('/','');q='프리폴' if k in('PF','PREFALL') else '리조트' if k in('RESORT','CRUISE') else '프리스프링' if k in('PS','PRESPRING') else '봄·여름' if k[0]=='S' else '가을·겨울'
        if int(m[2])<27 or q in('봄·여름','리조트','프리스프링','프리폴'):sp['시즌']=f'20{m[2]}년 {q}'
    md=made(t)
    if md and not(b=='jm-weston' and md!='프랑스') and len(sp)<5:sp['제조']=md
    return sp,list(dict.fromkeys(mt))[:5]
def brand(x):
    b,L=x;st=collections.Counter()
    n0=sum(1 for e in L if any(i['handle'] in FXH[b] for i in e['items']));cap=-n0+min(CAPN if b in META else OLDCAP,math.ceil(len(L)*(.5 if b in META else .55))) if len(L)>20 else math.ceil(len(L)*.7);G=collections.defaultdict(list)
    for e in L:
        n=nrm(e['t'])
        if n in have[b] or any(i['handle'] in hs for i in e['items']):st['have']+=1;continue
        if 'n:'+n in FXH[b] or any(i['handle'] in FXH[b] for i in e['items']):st['fx']+=1;continue
        e['spec'],e['mt']=spec_of(e);e['col']=list(dict.fromkeys(c for i in e['items'] for c in i['col']))[:6]
        if e['c']=='jewelry' or e['c']=='watch':
            e['col']=[c for c in dict.fromkeys({'yg':'gold','wg':'silver','rg':'rosegold','platinum':'silver','silver':'silver','steel':'silver','gem':'multi'}.get(m) for m in e['mt']) if c] or e['col']
        if e['c']=='beauty':e['col']=[]
        if e['g']==['U'] and b in U and e['c']=='bag' and e['s'] in('tophandle','tote','shoulder','clutch','evening','hobo','baguette','chain','bucket','mini','woc','basket'):e['g']=['W']
        if not e['spec'] and not (e['c'] in('beauty','home','food','watch','jewelry') or e['col']):st['nospec']+=1;continue
        e['av']=any(i['av'] for i in e['items']);e['q']=(-3 if not e['spec'] else 0)+(2 if e['av'] else 0)+min(3,len(e['spec']))+min(2,len(e['items'])-1)*.6+(1 if e['col'] else 0)
        G[e['s']].append(e)
    for g in G.values():g.sort(key=lambda e:-e['q'])
    out=[]
    while len(out)<cap and any(G.values()):
        for s in sorted(G,key=lambda s:-len(G[s])):
            k=max(1,round(len(G[s])/12))
            for _ in range(k):
                if G[s] and len(out)<cap:out.append(G[s].pop(0))
    return out,st
from multiprocessing import Pool
with Pool() as P_:
    for o,s_ in P_.imap(brand,list(B.items()),6):KEEP+=o;st.update(s_)
json.dump(KEEP,open('.work/nh/keep.json','w'),ensure_ascii=False)
print(len(KEEP),st,collections.Counter(e['c'] for e in KEEP));print(collections.Counter(len(e['spec']) for e in KEEP),sum(1 for e in KEEP if e['col']),sum(1 for e in KEEP if e['mt']))
import random;random.seed(7)
for e in random.sample(KEEP,45):print(e['b'],'|',e['t'][:52],'|',e['s'],e['g'],'|',e['spec'],'|',e['col'],e['mt'],'|',e['items'][0]['pr'],e['cur'],(e['items'][0]['kr'] or [['','','']])[0][1])
