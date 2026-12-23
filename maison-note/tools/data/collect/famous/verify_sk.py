# every new item of sk.products.jsonl and every price of zzssk.patches.jsonl against the shop's own row
import json,re,glob,collections,html
from urllib.parse import unquote
R={}
for f in glob.glob('.work/lux/shopkr/*.jsonl'):
    h=f.split('/')[-1][:-6]
    for l in open(f):x=json.loads(l);R[h,x['handle'].lower()]=x
bad=collections.Counter();ex=[]
def note(w,*a):
    bad[w]+=1
    if bad[w]<=6:ex.append((w,*a))
def row(u):
    m=re.match(r'https://([^/]+)/.*products/([^/?#]+)$',u);return R.get((m[1],unquote(m[2]).lower())) if m else None
P=[json.loads(l) for l in open('tools/data/catalog/sk.products.jsonl')]
for p in P:
    x=row(p['src'])
    if not x:note('no row',p['id'],p['src']);continue
    V=[v for v in x['v'] if float(v[1] or 0)>0];lst={max(float(v[1]),float(v[2] or 0)) for v in V};price=p['fp'][0] if p.get('fp') else p['p']
    if price not in lst or price!=min(lst):note('price',p['id'],price,sorted(lst)[:4])
    if any(float(v[2] or 0)>float(v[1]) for v in V) and price<max(float(v[2] or 0) for v in V if float(v[2] or 0)>float(v[1])) and len(lst)==1:note('reduced',p['id'],price)
    T=html.unescape(re.sub('<[^>]+>',' ',x['body'] or ''))+' '+x['t']+' '+' '.join(sum([list(map(str,v)) for _,v in x['opt']],[]))+' '+x['handle'].replace('-',' ')+' '+' '.join(x['tags']);T=T.replace('\xa0',' ')
    N=set(re.sub(r'\.0+$','',q.replace(',','.')) for q in re.findall(r'\d+(?:[.,]\d+)?',T))
    for k,v in (p.get('spec') or {}).items():
        if k in('레퍼런스',):
            if not any(str(v) in (w[3] or '') for w in x['v']):note('ref',p['id'],v)
            continue
        if k=='시즌':
            y=v[2:4]
            if not re.search(y,' '.join(x['tags'])+T):note('season',p['id'],v)
            continue
        for q in re.findall(r'\d+(?:\.\d+)?',v):
            if q in N or k=='굽' and str(int(round(float(q)*10))) in N or k=='보석' and any(float(n)==float(q) for n in N) or q in('18','14') and k=='소재':continue
            if any(abs(float(n)-float(q))<.06 for n in N) or k in('크기',) and any(abs(float(n)/10-float(q))<.06 or abs(float(n)*2.54-float(q))<.1 for n in N):continue
            note('number '+k,p['id'],v,q)
    if p.get('st'):
        av={}
        for v in x['v']:
            for z in p['st']:
                z0=z.lstrip('!')
                if (' / '+z0+' / ') in (' / '+v[0]+' / '):av[z0]=av.get(z0,False) or bool(v[4])
        for z in p['st']:
            if av.get(z.lstrip('!'))!=(z[0]!='!'):note('stock',p['id'],z)
    if p.get('av') and any(v[4] for v in x['v']):note('sold out',p['id'])
    if re.search(r"(?i)\bkids?\b|enfant",x['t']+' '+x['ty']+' '.join(x['tags'][:0])):note('kids',p['id'],x['t'])
n=0
C={p['id']:p for p in map(json.loads,open('.work/cur_base.jsonl'))}
for l in open('tools/data/catalog/zzssk.patches.jsonl'):
    q=json.loads(l);z=q['patch'];p=C[q['id']];u=z.get('src') or p['src'];x=row(u) or next((R[k] for k in R if k[1]==unquote(u.rstrip('/').split('/')[-1]).lower()),None)
    if 'p' in z:
        n+=1
        if not x:note('patch no row',q['id'],u);continue
        lst={max(float(v[1]),float(v[2] or 0)) for v in x['v'] if float(v[1] or 0)>0}
        if z['p']!=min(lst):note('patch price',q['id'],z['p'],sorted(lst)[:3])
print(len(P),'items',n,'patched prices',dict(bad))
for e in ex:print(*e)
