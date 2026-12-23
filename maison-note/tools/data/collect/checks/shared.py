import json,re,collections
O=json.load(open('tools/photos/official.json'));D={x['id']:x for x in map(json.loads,open('.work/cur.jsonl'))}
C={}
import glob
for f in ['.work/cand_ic.json']+glob.glob('.work/*/cand.json')+['.work/nh/cand_looks.json','.work/nh/cand_tw.json']:
    try:C.update(json.load(open(f)))
    except Exception:pass
G=collections.defaultdict(list)
for i,v in O.items():
    if i in D and v:
        u=v[0][0];G[re.sub(r'\?.*$','',u) if '_next/image' not in u else u].append(i)
R=[(u,s) for u,s in G.items() if len(s)>1]
print(len(R),sum(len(s) for u,s in R));L=[]
for u,s in sorted(R,key=lambda z:D[z[1][0]]['b']):
    print(D[s[0]]['b'],'|',u.split('/')[-1][:50],'|',' || '.join(f"{D[i]['n'][:36]}({len(O[i])})" for i in s));L.append(s)
json.dump(L,open('.work/ox/shared.json','w'));json.dump([i for s in L for i in s[:3]],open('.work/ox/ids_sh.json','w'))
