# newest products of the houses' own shops (.work/lux/shop, read once) -> .work/oy/sp in the shape mk.py reads
import json,re,glob,collections,os
from urllib.parse import urlparse
host=lambda u:re.sub(r'^www\.','',urlparse(u or '').netloc.lower())
CUR=[json.loads(l) for l in open('.work/cur.jsonl')];BR={};
for f in glob.glob('tools/data/catalog/*.brands.jsonl'):
    for l in open(f):
        if l.strip():b=json.loads(l);BR.setdefault(b['id'],{}).update({k:v for k,v in b.items() if k in('n','k')})
HV=set();CU=collections.defaultdict(collections.Counter);CT=collections.defaultdict(collections.Counter);GN=collections.defaultdict(collections.Counter)
for p in CUR:
    u=p.get('src') or '';h=host(u);m=re.search(r'/products/([^/?#]+)',u)
    if m:HV.add((h,m[1].lower()))
    CT[p['b']][p['c']]+=1;GN[p['b']][''.join(p['g'])]+=1
    if p.get('pAt') and m:CU[h][(p.get('fp') or [0,'KRW'])[1]]+=1
[os.remove(f) for f in glob.glob('.work/oy/sp/*')]
SKIP={'shop.doverstreetmarket.com','kith.com'};PUB={};n=0;M=[];st=collections.Counter()
for f in sorted(glob.glob('.work/lux/shop/*.json')):
    h=os.path.basename(f)[:-5];x=json.load(open(f));b=x['b']
    if h in SKIP or not x.get('new') or b not in BR:continue
    L=[]
    for p in x['new']:
        a,c=(p.get('published_at') or '')[:10],(p.get('created_at') or '')[:10]
        if a<'2026-11-26' or c<'2026-10-01':continue
        if (h,p['handle'].lower()) in HV:st['have']+=1;continue
        if not p.get('images'):st['no picture']+=1;continue
        if re.search(r'(?i)gift ?card|sample|swatch|e-?gift|repair|shipping|engraving|donation|care kit',p['title']+' '+(p.get('product_type') or '')):st['not an item']+=1;continue
        L.append((a,p))
    L.sort(key=lambda z:z[0],reverse=True);L=L[:60]
    if not L:continue
    cu=CU[h].most_common(1);cu=cu[0][0] if cu else None
    if not cu:st['currency unknown']+=len(L);continue
    for a,p in L:
        PUB[f"{h}/{p['handle'].lower()}"]=a
        p['tags']=p['tags'] if isinstance(p['tags'],list) else [t.strip() for t in (p['tags'] or '').split(',')]
    q=f'.work/oy/sp/{b}@{h}.json'
    if glob.glob(f'.work/oy/sp/{b}@*'):q=glob.glob(f'.work/oy/sp/{b}@*')[0];J=json.load(open(q));J['p']+=[p for a,p in L] if J['cur']==cu else []
    else:J={'p':[p for a,p in L],'h':h,'cur':cu}
    json.dump(J,open(q,'w'),ensure_ascii=False);n+=len(L)
    M.append(f"{b}|{BR[b].get('n')}|{BR[b].get('k')}|{'fr'}|lux|U|x")
# what a house keeps in its own best seller corner and the app has not
nb=0
for f in sorted(glob.glob('.work/lux/bestp/*.json')):
    h=os.path.basename(f)[:-5];x=json.load(open(f));b=json.load(open(f'.work/lux/shop/{h}.json'))['b'];cu=CU[h].most_common(1);cu=cu[0][0] if cu else None
    if h in SKIP or b not in BR or not cu:continue
    q=(glob.glob(f'.work/oy/sp/{b}@*') or [f'.work/oy/sp/{b}@{h}.json'])[0];J=json.load(open(q)) if os.path.exists(q) else {'p':[],'h':h,'cur':cu}
    if J['cur']!=cu or J['h']!=h:continue
    hs={p['handle'] for p in J['p']};k=0
    for p in x['p']:
        if (h,p['handle'].lower()) in HV or p['handle'] in hs or not p.get('images') or re.search(r'(?i)gift ?card|sample|swatch|discovery|refill|e-?gift|repair|shipping|engraving|donation|care kit',p['title']+' '+(p.get('product_type') or '')):continue
        p['tags']=p['tags'] if isinstance(p['tags'],list) else [t.strip() for t in (p['tags'] or '').split(',')];J['p'].append(p);hs.add(p['handle']);k+=1;nb+=1
        if k>=22:break
    if k:json.dump(J,open(q,'w'),ensure_ascii=False);M.append(f"{b}|{BR[b].get('n')}|{BR[b].get('k')}|fr|lux|U|x")
print('best',nb)
open('.work/oy/meta1.txt','w').write('\n'.join(sorted(set(M)))+'\n');json.dump(PUB,open('.work/oy/pub.json','w'));print(n,len(set(M)),dict(st))
