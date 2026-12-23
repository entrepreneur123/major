# all pictures of each Patek page that carry the reference itself -> .work/patek/cand.json (added behind the ones we have)
import json,re
P={}
for l in open('.work/patek/pages.jsonl'):
    x=json.loads(l)
    if x['im']:P[x['ref'].upper()]=x['im']
for l in open('.work/patek/pics.jsonl'):
    x=json.loads(l)
    if x['im']:P.setdefault(x['ref'].upper(),x['im'])
O=json.load(open('tools/photos/official.json'));C={};U={}
for f in('zzpk.patches','pk.products'):
    for l in open(f'tools/data/catalog/{f}.jsonl'):
        x=json.loads(l);sp=(x.get('patch') or x).get('spec') or {};U[x['id']]=((x.get('patch') or x).get('src') or '').split('/')[-1]
R={json.loads(l)['u'].split('/')[-1]:json.loads(l)['ref'].upper() for l in open('.work/patek/pages.jsonl')}
for i,s in U.items():
    im=P.get(R.get(s,''),[]);seen=set();o=[]
    for u in im:
        k=re.search(r'/media/(\d+)/',u);k=k[1] if k else u
        if k in seen:continue
        seen.add(k);o.append([u,''])
    if o:C[i]={'im':o[:9],**({'old':1} if i in O else {'new':1})}
json.dump(C,open('.work/patek/cand.json','w'));print(len(U),len(C),sum('old' in x for x in C.values()),sum(len(x['im']) for x in C.values()))
