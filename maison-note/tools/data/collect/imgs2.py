# opens each candidate picture once in a small size, the way another site would show it; keeps only what loads and measures its ground
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,re,os,threading,time,io,urllib.request,collections,sys
from urllib.parse import urlparse,quote
from PIL import Image
import numpy as np
C=json.load(open('.work/cand_fx.json'));out='.work/imgs_fx.json';R=json.load(open(out)) if os.path.exists(out) else {};os.makedirs('.work/tf',exist_ok=True);T0=time.time();LIM=float(sys.argv[1])
def look(b):
    im=Image.open(io.BytesIO(b));im.load();W,H=im.size
    a=im.convert('RGBA');bg=Image.new('RGBA',a.size,(255,255,255,255));bg.alpha_composite(a);im=bg.convert('RGB')
    s=np.asarray(im.resize((60,60))).astype(int);edge=np.concatenate([s[:3].reshape(-1,3),s[-3:].reshape(-1,3),s[:,:3].reshape(-1,3),s[:,-3:].reshape(-1,3)])
    m=np.median(edge,0);d=np.abs(edge-m).max(1)
    e=np.concatenate([s[0],s[-1],s[:,0],s[:,-1]]);h='%02x%02x%02x'%tuple(int(x) for x in np.median(e,0));g=np.asarray(im.convert('L').resize((16,16))).astype(int);sg=''.join('1' if x else '0' for x in (g>g.mean()).ravel())
    return dict(w=W,h=H,uni=round(float((d<14).mean()),2),lum=round(float(m.mean())),sat=round(float(m.max()-m.min())),ink=round(float((np.abs(s-m).max(2)>20).mean()),3),e=h,sg='%x'%int(sg,2)),im
by=collections.defaultdict(list)
for i,x in C.items():
    for n,(u,l) in enumerate(x['im']):
        if u not in R:by[urlparse(u).netloc].append((n,i,u))
for l in by.values():l.sort()
L=threading.Lock();print(sum(map(len,by.values())),len(by),flush=True)
def w(h,l):
    bad=0
    for n,i,u in l:
        if time.time()-T0>LIM:return
        try:
            v=quote(u.replace('{w}','240'),safe=":/?&=%,;+@!$'()*~#");q=urllib.request.Request(v,headers={'User-Agent':'catalog-facts-check/1.0','Accept':'image/webp,image/*;q=0.8','Referer':'https://preview.example/'})
            with urllib.request.urlopen(q,timeout=20) as f:b=f.read(9_000_000);ty=f.headers.get('Content-Type','')
            r,im=look(b);r['kb']=len(b)//1024;r['ty']=ty[:20]
            if n==0:im.thumbnail((150,150));im.save(f'.work/tf/{i}.jpg',quality=75)
            bad=0
        except Exception as e:r={'err':str(e)[:60]};bad+=1
        with L:R[u]=r
        if bad>4:print('stop',h,r,flush=True);return
        time.sleep(.1 if 'shopify' in h else .35)
th=[]
for h,l in by.items():
    k=12 if h=='cdn.shopify.com' else 1
    th+=[threading.Thread(target=w,args=(h,l[a::k]),daemon=True) for a in range(k)]
[t.start() for t in th]
while any(t.is_alive() for t in th):
    time.sleep(6)
    with L:json.dump(R,open(out+'.t','w'));os.replace(out+'.t',out)
with L:json.dump(R,open(out,'w'))
print('done',len(R),sum('err' in v for v in R.values()),flush=True)
