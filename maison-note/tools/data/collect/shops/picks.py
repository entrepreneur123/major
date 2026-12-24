# 신상 and 베스트 -> tools/data/catalog/picks.json. Every list has a source outside this app:
#   NEW    the day the house put the item in its own shop (created and published in the last weeks)
#   SEASON the collection a house names on its own site
#   ICON   the models of .work/famous.txt (lines a house has carried for years), the ones with a picture
#   BEST   what a house keeps in its own best seller corner
import json,glob,re,collections,datetime
from urllib.parse import urlparse
AT='2026-12-23';FROM='2026-11-23'
host=lambda u:re.sub(r'^www\.','',urlparse(u or '').netloc.lower())
P=[json.loads(l) for l in open('.work/cur.jsonl')];ID={p['id']:p for p in P};BY={}
import subprocess
PH=set(json.loads(subprocess.check_output(['node','--input-type=module','-e',"const m=await import('/home/user/major/maison-note/web/js/media.js');process.stdout.write(JSON.stringify(Object.keys(m.PHOTOS)))"])))
pic=lambda p:p.get('ph') or p['id'] in PH
for p in P:
    m=re.search(r'/products/([^/?#]+)',p.get('src') or '')
    if m:BY[(host(p['src']),m[1].lower())]=p['id']
FAME='chanel hermes louis-vuitton dior cartier van-cleef rolex gucci prada bulgari tiffany saint-laurent bottega-veneta balenciaga celine miu-miu fendi loewe burberry valentino givenchy patek-philippe audemars-piguet omega chrome-hearts maison-margiela the-row chloe alexander-mcqueen moncler'.split()
T={}
for f in glob.glob('tools/data/catalog/*.brands.jsonl'):
    for l in open(f):
        if l.strip():b=json.loads(l);T.setdefault(b['id'],{}).update({'t':b['tier']} if b.get('tier') else {})
rank=lambda b:FAME.index(b) if b in FAME else {'top':40,'high':50,'core':60}.get(T.get(b,{}).get('t'),70)
def turns(L,cap):
    '''one of each house in turn, the best known houses first'''
    G=collections.OrderedDict()
    for p in sorted(L,key=lambda p:rank(p['b'])):G.setdefault(p['b'],[]).append(p)
    o=[]
    for k in range(cap):
        for l in G.values():
            if k<len(l):o.append(l[k]['id'])
    return o
# new
D={}
for i,(a,c) in {**json.load(open('.work/lux/pub.json')),**(json.load(open('.work/lux/pub_sk.json')) if glob.glob('.work/lux/pub_sk.json') else {}),**(json.load(open('.work/lux/pub_so.json')) if glob.glob('.work/lux/pub_so.json') else {})}.items():
    if i in ID and a>=FROM and c>='2026-10-01':D[i]=a
for f in glob.glob('.work/lux/shop/*.json'):
    h=f.split('/')[-1][:-5];x=json.load(open(f))
    for p in x.get('new') or []:
        a,c=(p.get('published_at') or '')[:10],(p.get('created_at') or '')[:10];i=BY.get((h,p['handle'].lower()))
        if i and a>=FROM and c>='2026-10-01':D[i]=a
week=lambda d:(lambda z:(z-datetime.timedelta(days=z.weekday())).isoformat())(datetime.date.fromisoformat(d))
W=collections.defaultdict(list)
for i,d in D.items():
    if pic(ID[i]) and not ID[i].get('end'):W[week(d)].append(ID[i])
NEW=[]
for w in sorted(W,reverse=True):
    W[w].sort(key=lambda p:(p.get('np') or 0,D[p['id']]),reverse=False);NEW+=[[i,D[i]] for i in turns(W[w],6)[:260]]
# the collections Chanel names itself
SEASON=[]
for l in('2027 봄·여름 프리','2026/27 크루즈','2026 코코 네쥬','2026 가을·겨울'):
    q=[p for p in P if p['b']=='chanel' and (p.get('spec') or {}).get('시즌')==l and pic(p)];kinds=collections.OrderedDict()
    for p in q:kinds.setdefault(p['s'],[]).append(p)
    o=[]
    for k in range(4):
        for z in kinds.values():
            if k<len(z):o.append([z[k]['id'],l])
    SEASON+=o[:24]
# a name that met another thing than the model it stands for
NO=set("louis-vuitton|Dauphine;chanel|Classic Flap;chanel|Boy;chanel|Gabrielle;chanel|Les Exclusifs;hermes|Constance;hermes|Chaîne d'Ancre;valentino|Rockstud;valentino|VLogo;chloe|Marcie;moncler|Grenoble;maison-margiela|Cardigan;maison-margiela|Numeric;montblanc|Heritage;montblanc|Sartorial;montblanc|Iced Sea;montblanc|Extreme;creed|Aventus;creed|Millésime Impérial;diptyque|Do Son;diptyque|Fleur de Peau;diptyque|Eau des Sens;diptyque|Feu de Bois;burberry|Goddess;burberry|Brit;burberry|Pocket;cartier|C de Cartier;cartier|Tank Américaine;balenciaga|Cargo;balenciaga|Rodeo;balenciaga|Cash;bottega-veneta|Pouch;bottega-veneta|Loop;bottega-veneta|Knot;dior|Sauvage;jo-malone|Red Roses;jo-malone|Cologne Intense;van-cleef|Midnight;prada|Buckle;prada|Double;jimmy-choo|Diamond".split(';'))
ICON=turns([ID[y['id']] for x in json.load(open('.work/lux/icons.json')) for y in x['o'] if y['id'] in ID and pic(ID[y['id']]) and f"{x['b']}|{y['n']}" not in NO],14)
B=[];hs=set()
for f in glob.glob('.work/lux/bestp/*.json'):
    h=f.split('/')[-1][:-5]
    for p in json.load(open(f))['p']:
        i=BY.get((h,p['handle'].lower()))
        if i and pic(ID[i]) and not ID[i].get('end') and i not in hs:B.append(ID[i]);hs.add(i)
BEST=turns(B,9)
json.dump({'at':AT,'new':NEW,'season':SEASON,'icon':ICON,'best':BEST},open('tools/data/catalog/picks.json','w'),ensure_ascii=False,indent=0)
print('new',len(NEW),{w:len(l) for w,l in sorted(W.items())},'season',collections.Counter(l for i,l in SEASON),'icon',len(ICON),'best',len(B),len(BEST),'houses',len({ID[i]['b'] for i in BEST}))
print([ID[i]['b']+':'+ID[i]['k'] for i,d in NEW[:24]]);print([ID[i]['b']+':'+ID[i]['k'] for i in ICON[:24]]);print([ID[i]['b']+':'+ID[i]['k'] for i in BEST[:24]])
