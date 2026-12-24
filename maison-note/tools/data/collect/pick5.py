# measured pictures of all items -> tools/photos/official.json: what loads elsewhere, the plain view first (clothes: the shop's own order), pictures of people wearing the item marked 착용
import json,re,collections,glob,os
F='tools/photos/official.json';O=json.load(open(F));C=json.load(open('.work/cand_fx2.json'))
for i,x in json.load(open('.work/cand_off.json')).items():
    if i in C:C[i]['im']+=x['im']
    else:C[i]={'im':x['im'],'old':1}
for f in('.work/cand_ic.json','.work/nh/cand.json','.work/nh/cand_looks.json','.work/nh/cand_tw.json','.work/oh/cand.json','.work/ow/cand.json','.work/ox/cand.json','.work/oy/cand.json','.work/lux/cand_chanel.json','.work/lux/cand_chrome.json','.work/lux/cand_kr.json','.work/lux/cand_sk.json','.work/lux/cand_so.json','.work/lux/cand_np.json','.work/patek/cand.json','.work/probe/cand_pics.json','.work/lux/cand_big.json'):
    if os.path.exists(f):C.update(json.load(open(f)))
if os.path.exists('.work/lux/cand_src.json'):
    for i,x in json.load(open('.work/lux/cand_src.json')).items():
        if i not in C or not any(u in C for u in ()):C.setdefault(i,x)
OHC=set(json.load(open('.work/oh/cand.json')))|set(json.load(open('.work/ow/cand.json')))|set(json.load(open('.work/ox/cand.json')))|set(json.load(open('.work/oy/cand.json')));NHC=set(json.load(open('.work/nh/cand.json')))|set(json.load(open('.work/cand_ic.json')))|OHC|set(json.load(open('.work/lux/cand_chanel.json')))|set(json.load(open('.work/lux/cand_chrome.json')))|set(json.load(open('.work/lux/cand_kr.json')))|set(json.load(open('.work/lux/cand_sk.json')))|set(json.load(open('.work/lux/cand_so.json')))
R={}
for f in sorted(glob.glob('.work/i3/*.json'),key=os.path.getmtime):
    for u,v in json.load(open(f)).items():
        if 'err' not in v or u not in R:R[u]=v
for u,v in R.items(): # these are shown in a smaller size (tools/photos/slim.cjs)
    if 'kb' in v and re.search(r'ctfassets\.net|\.dam\.kering|panerai\.com/content/dam/rcq|vancleefarpels|chanel\.com/images|media\.assets\.burberry|mcprod\.courreges|images\.armani|jimmychoo|canalius\.vtex|cdn\.media\.amplience|productimage\.zegna|admin\.aquazzura|omegawatches|www\.(?:prada|miumiu|buccellati|graff|dolcegabbana|marni|maisonmargiela|jilsander|versace|lanvin|montblanc)\.com',u):v['kb']=min(v['kb'],100)
SK={}
for f in glob.glob('.work/i4/*.json'):SK.update(json.load(open(f)))
CAT={}
for f in glob.glob('tools/data/catalog/*.products.jsonl'):
    for l in open(f):
        if l.strip():p=json.loads(l);CAT[p['id']]=(p['c'],p['b'])
good=lambda v:v and 'err' not in v and .4<=v['w']/v['h']<=2.5 and v['ink']>.004 and v['kb']<=1200 and not v.get('ty','').startswith('image/svg')
def fit(v):
    ar=v['w']/v['h'];e=v['e'];mn=min(int(e[k:k+2],16) for k in(0,2,4))
    if v['uni']>=.72 and v['lum']>=252 and v['sat']<=6:return 1
    if .65<=ar<=.93:return 0
    if v['uni']>=.55:return 1 if mn>=250 else e
    return 0
WC={'clothing','bag','shoes','jewelry','acc','watch'}
NW=set(json.load(open('.work/notworn.json')))
def worn(v,c):return bool(v) and c in WC and (v.get('per',0)>=.8 or v.get('per',0)>=.3 and v.get('po',0)>=18) and v.get('np',0)<=2
def live(u):z=SK.get(u);return u not in NW and ( z is None or z[0]<0 or z[1]==1 or z[0]>=.006) # a tailor's dummy shows no skin
PDROP=set(json.load(open('.work/pic_drop.json'))['all'])
for i in PDROP:C.pop(i,None);O.pop(i,None)
seen=collections.Counter((CAT[i][1],R[x['im'][0][0]]['sg'],R[x['im'][0][0]]['lum']) for i,x in C.items() if i in CAT and x['im'][0][0] in R and 'sg' in R[x['im'][0][0]])
why=collections.Counter()
def lab(l,w):return (l+' 착용' if l else '착용') if w else l
strip=lambda l:re.sub(r'\s*착용$','',l or '')
for i,x in C.items():
    if i not in CAT:continue
    c,b=CAT[i];old=O.get(i) if x.get('old') else None
    L=[(u,l,R.get(u)) for u,l in x['im']];L=[z for z in L if good(z[2])]
    if old:
        res=[];us=set()
        for r in old:
            v=R.get(r[0]);t=lab(strip(r[2] if len(r)>2 else ''),worn(v,c) and live(r[0]));res.append([r[0],r[1],t] if t else [r[0],r[1]]);us.add(r[0])
            if v and 'sg' in v:us.add((v['sg'],v['lum']))
    else:
        if not L:why['none']+=1;O.pop(i,None);continue
        if x.get('new') and b=='chanel':
            M=[z for z in L if (z[2]['w'],z[2]['h'])!=(3000,4000)] # the item stands very small at the top of these
            if M:L=M
        if not x.get('new') and seen[(b,L[0][2]['sg'],L[0][2]['lum'])]>3:why['shared']+=1;L=L[1:]
        if not L:O.pop(i,None);continue
        if c!='clothing' and not(c=='beauty' and i in NHC):
            plain=[] if c=='watch' and i in OHC else [z for z in L[:5] if z[2]['uni']>=.7 and not worn(z[2],c)][:0] or [z for z in L[:4] if z[2]['uni']>=.8 and .03<=z[2]['ink']<=.75 and not worn(z[2],c)]
            if plain and (L[0][2]['uni']<.8 or worn(L[0][2],c)):L.remove(plain[0]);L.insert(0,plain[0])
        if b=='montblanc' and i in OHC and c=='acc': # a whole pen before the nib from close by
            q=[z for z in L if z[2]['uni']>=.8 and z[2]['ink']>=.015 and not worn(z[2],c)]
            if q and L[0][2]['ink']>.3 or q and worn(L[0][2],c):q.sort(key=lambda z:z[2]['ink']);L.remove(q[0]);L.insert(0,q[0])
        res=[];us=set()
    for u,l,v in L:
        k=(v['sg'],v['lum'])
        if k in us or u in us:continue
        us.add(k);t=lab(l,worn(v,c) and live(u));res.append([u,fit(v),t] if t else [u,fit(v)])
    # the item itself, up to four people wearing it, and the other colours
    O[i]=res[:8]
for i in [i for i in O if i not in CAT]:O.pop(i)
# pictures of an item that stood in the catalogue twice, and pictures that show something else
for i,v in json.load(open('.work/pic_move.json')).items():
    if i in CAT:
        a=O.get(i) or [];h={re.sub(r'\?.*$','',r[0]) for r in a};a=a+[r for r in v if re.sub(r'\?.*$','',r[0]) not in h];O[i]=a[:8]
for i,s in json.load(open('.work/pic_item.json')).items():
    if i in O:
        O[i]=[r for r in O[i] if s!='*' and not re.search(s,r[0])]
        if not O[i]:O.pop(i)
# a picture that stands on four items or more (a box, a sample of the metal, a table laid with the whole set) is not a picture of the item; nor are packing and the house's own banner
SRC={json.loads(l)['id']:json.loads(l) for l in open('.work/cur.jsonl')};KER=re.compile(r'\.dam\.kering\.com/asset/[^/]+/[^/]+/([A-Z0-9]{6})[A-Z0-9]*_')
for i,v in list(O.items()): # addresses cut at the first quotation mark; the file of a Kering house carries the number of the item: it must be ours
    for r in v:r[0]=re.split(r'["<>]',r[0])[0]
    p=SRC.get(i)
    if p and p['b'] in('balenciaga','bottega-veneta','alexander-mcqueen'):
        t=(p.get('src') or '').upper()+' '+p['n'].upper()+' '+json.dumps(p.get('spec') or {}).upper();q=[r for r in v if not KER.search(r[0]) or KER.search(r[0])[1] in t]
        if len(q)<len(v) and re.search(r'[A-Z0-9]{9,}\.HTML',t):why['another number on the picture']+=len(v)-len(q);O[i]=q
        if not O[i]:O.pop(i)
for i,v in O.items(): # Chanel: on these sheets the item stands very small; they come last
    if i in CAT and CAT[i][1]=='chanel' and len(v)>1:v.sort(key=lambda r:(R.get(r[0]) or {}).get('w')==3000 and (R.get(r[0]) or {}).get('h')==4000)
for i,v in O.items(): # glasses: the whole pair before a hinge from close by
    if 'glasses' in i and len(v)>1 and (R.get(v[0][0]) or {}).get('ink',0)>.22:
        q=[r for r in v if len(r)<3 and .04<=(R.get(r[0]) or {}).get('ink',0)<=.2]
        if q:v.remove(q[0]);v.insert(0,q[0])
LIVE={json.loads(l)['id'] for l in open('.work/cur.jsonl')}|{json.loads(l)['id'] for q in('kb','ko','lx','pk') for l in open(f'tools/data/catalog/{q}.products.jsonl')}
bare=lambda u:u if '/_next/' in u else re.sub(r'\?.*$','',u);ON=collections.defaultdict(set)
for i,v in O.items():
    if i in LIVE:
        for r in v:ON[bare(r[0])].add(i)
BOX=re.compile(r'(?i)packaging|/open-graph/van|material_component|ring_?box|/moon_blank|/pan-assets/')
for i,v in list(O.items()):
    q=[];us=set()
    for r in v:
        k=bare(r[0])
        if k in us:why['twice on one item']+=1;continue
        us.add(k)
        if len(ON[k])>3 or BOX.search(k):why['not the item itself']+=1;continue
        q.append(r)
    if q:O[i]=q
    else:O.pop(i);why['no picture left']+=1
# the best picture of someone wearing each item: a whole figure for clothes, a clear one for the rest, on a calm ground
LK={}
for i,v in O.items():
    if i not in CAT:continue
    c=CAT[i][0];b=None
    for n,r in enumerate(v):
        if len(r)<3 or not r[2].endswith('착용'):continue
        z=R.get(r[0]) or {};sk=SK.get(r[0])
        if z.get('per',0)<.86 or not sk or sk[0]<0:continue
        x,y,w,h=z['box'];q=z['per']+.35*sk[1]+.25*z['uni']+(.5*(h>=.8)+.15*(y>.015) if c=='clothing' else .3*(h>=.6)+.2*(sk[0]>.05))-(.4 if h<.45 else 0)-.02*n
        if b is None or q>b[0]:b=(q,n)
    if b and b[0]>=(1.35 if c=='clothing' else 1.3):LK[i]=[b[1],round(b[0],2)]
json.dump(LK,open('tools/photos/worn.json','w'),ensure_ascii=False,indent=0);print('for the page of looks',len(LK))
open(F,'w').write('{\n'+',\n'.join(json.dumps(k_)+':'+json.dumps(v_,ensure_ascii=False,separators=(',',':')) for k_,v_ in O.items())+'\n}\n')
print(len(O),why,'worn pictures',sum(1 for v in O.values() for r in v if len(r)>2 and r[2].endswith('착용')),'items with one',sum(1 for v in O.values() if any(len(r)>2 and r[2].endswith('착용') for r in v)),collections.Counter(len(v) for v in O.values()))
