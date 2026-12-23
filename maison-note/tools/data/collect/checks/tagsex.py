import json,glob,re,collections
A={}
for x in map(json.loads,open('.work/cur.jsonl')):
    s=str(x.get('src'))
    if '/products/' in s:A.setdefault((s.split('/')[2].replace('www.',''),s.split('/products/')[1].split('?')[0].split('#')[0]),[]).append(x)
T={}
for f in glob.glob('.work/sp/*.json')+glob.glob('.work/*/sp/*.json')+glob.glob('.work/raw/*.json')+glob.glob('.work/*/raw/*.json'):
    try:J=json.load(open(f))
    except Exception:continue
    if isinstance(J,dict) and J.get('h'):
        for p in J.get('p') or []:
            t=p.get('tags') or [];t=t if isinstance(t,list) else t.split(',')
            T[(J['h'].replace('www.',''),p['handle'])]=[q.strip().lower() for q in t]+[str(p.get('product_type') or '').lower()]
WX=re.compile(r"(?:^|[^a-z])(women|woman|womens|women's|womenswear|donna|femme|ladies|lady|damen)(?:$|[^a-z])");MX=re.compile(r"(?:^|[^a-z])(men|man|mens|men's|menswear|uomo|homme|gents|herren)(?:$|[^a-z])");UX=re.compile(r'unisex|genderless|all.?gender')
C=collections.defaultdict(collections.Counter);out={}
for k,L in A.items():
    t=T.get(k)
    if not t:continue
    w=sum(bool(WX.search(q)) for q in t);m=sum(bool(MX.search(q)) for q in t);u=any(UX.search(q) for q in t)
    e='U' if u or (w and m) else 'W' if w else 'M' if m else ''
    for x in L:
        if x['c'] in('home','beauty','food','drink','car','watch') or not e:continue
        g=''.join(x['g']);C[x['b']][g+'->'+e]+=1
        if g!=e:out[x['id']]=(e,x['b'],x['n'][:40],g,[q for q in t if WX.search(q) or MX.search(q) or UX.search(q)][:3])
tot=collections.Counter()
for b,c in sorted(C.items()):
    d={a:n for a,n in c.items() if a[0]!=a[-1]}
    for a,n in c.items():tot[a]+=n
    if d:print(b,d,'ok',sum(c.values())-sum(d.values()),end=' ; ')
print();print(tot);json.dump(out,open('.work/tagsex.json','w'),ensure_ascii=False)
import random
random.seed(3)
for i in random.sample(sorted(i for i,v in out.items() if v[0]!='U' and v[3]!='U'),min(25,sum(1 for v in out.values() if v[0]!='U' and v[3]!='U'))):print(out[i])
