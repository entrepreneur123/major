import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,io,os,sys,time,threading,collections,urllib.request
from urllib.parse import urlparse,quote
from PIL import Image
O=json.load(open('tools/photos/official.json'));IDS=[]
for f in sys.argv[2:]:IDS+=[i for i in json.load(open(f)) if i in O]
os.makedirs('.work/tn',exist_ok=True);t0=time.time();LIM=float(sys.argv[1]);H=collections.defaultdict(list)
for i in IDS:
    if not os.path.exists(f'.work/tn/{i}.jpg'):H[urlparse(O[i][0][0]).netloc].append(i)
def w(L):
    for i in L:
        if time.time()-t0>LIM:return
        try:
            u=quote(O[i][0][0].replace('{w}','240'),safe=":/?&=%,;+@!$'()*~#")
            with urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'catalog-facts-check/1.0','Accept':'image/webp,image/*;q=0.8'}),timeout=20) as f:b=f.read(8_000_000)
            im=Image.open(io.BytesIO(b)).convert('RGBA');g=Image.new('RGBA',im.size,(255,)*4);g.alpha_composite(im);g=g.convert('RGB');g.thumbnail((200,200));g.save(f'.work/tn/{i}.jpg',quality=80)
        except Exception as e:pass
        time.sleep(.15)
T=[]
for h,l in H.items():
    n=8 if h=='cdn.shopify.com' else 1
    T+=[threading.Thread(target=w,args=(l[a::n],),daemon=True) for a in range(n)]
print(sum(map(len,H.values())),len(H),flush=True);[t.start() for t in T];[t.join(max(.1,LIM+20-(time.time()-t0))) for t in T];print('have',sum(os.path.exists(f'.work/tn/{i}.jpg') for i in IDS),'of',len(IDS))
