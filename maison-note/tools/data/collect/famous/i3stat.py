import json,glob,collections,sys
from urllib.parse import urlparse
R={}
for f in glob.glob('.work/i3/*.json'):
    try:R.update(json.load(open(f)))
    except Exception:pass
C=json.load(open(sys.argv[1]));a=collections.defaultdict(lambda:[0,0,0]);E=collections.defaultdict(list)
for k,v in C.items():
    for u in v['im']:
        u=u[0] if isinstance(u,list) else u;h=urlparse(u).netloc
        if u not in R:a[h][2]+=1
        elif 'err' in R[u]:a[h][1]+=1;E[h].append((u,R[u]['err']))
        else:a[h][0]+=1
print(len(R),'known; ok/err/not seen')
for h,z in sorted(a.items(),key=lambda q:-q[1][1]-q[1][2]):
    if z[1]+z[2]>3:print(h,z,E[h][:2])
