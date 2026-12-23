import json,os,collections
D=[json.loads(l) for l in open('.work/cur.jsonl')];T={}
for f in os.listdir('.work/tax'):T[f[:-5]]=json.load(open('.work/tax/'+f))
C=collections.defaultdict(collections.Counter);E=collections.defaultdict(list)
for x in D:
    if not x.get('fp') or '/products/' not in str(x['src']):continue
    h=x['src'].split('/')[2]
    if h not in T or x['src'].split('/products/')[0].count('/')>2 and '/en-us' in x['src']:continue
    k=x['src'].split('/products/')[1].split('?')[0].split('#')[0];v=T[h].get(k)
    if not v:C[(h,x['b'],x['fp'][1])]['gone']+=1;continue
    P=[float(z[0]) for z in v if float(z[0])>0]+[float(z[1]) for z in v if z[1] and float(z[1])>0]
    if not P:continue
    q=min(P,key=lambda z:abs(z-x['fp'][0]));r=q/x['fp'][0]
    if abs(r-1)>.004:
        m=max(float(z[1] or z[0]) for z in v[:1]);r=m/x['fp'][0]
    C[(h,x['b'],x['fp'][1])]['%.2f'%r]+=1
    if abs(r-1)>.004:E[h].append((x['fp'][0],v[0][:2]))
for k,c in sorted(C.items(),key=lambda z:-(sum(z[1].values())-z[1]['1.00']-z[1]['gone'])):
    n=sum(c.values());o=n-c['1.00']-c['gone']
    if o:print(k,'n',n,dict(c.most_common(6)),E[k[0]][:2])
print(sum(c['1.00'] for c in C.values()),'the same',sum(c['gone'] for c in C.values()),'gone')
O=json.load(open('.work/curask.json'));print('--- label differs from the shop, numbers the same')
for k,c in C.items():
    v=O.get(k[0])
    if v and not isinstance(v[2],str) and v[2][0][1]!=k[2] and c['1.00']>2:print(k,'shop',v[2][0][1],dict(c))
