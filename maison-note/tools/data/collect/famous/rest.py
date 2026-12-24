import json,glob,sys
from urllib.parse import urlparse
R=set();SKIP=set(sys.argv[1:])
for f in glob.glob('.work/i3/*.json'):
    try:R|=set(json.load(open(f)))
    except Exception:pass
O={}
for c in('kr','so','big','src','sk'):
    for i,x in json.load(open(f'.work/lux/cand_{c}.json')).items():
        L=[u for u in x['im'] if (u[0] if isinstance(u,list) else u) not in R and urlparse(u[0] if isinstance(u,list) else u).netloc not in SKIP]
        if L:O[c+'~'+i]={'im':L}
json.dump(O,open('.work/lux/cand_rest.json','w'));print(sum(len(v['im']) for v in O.values()))
