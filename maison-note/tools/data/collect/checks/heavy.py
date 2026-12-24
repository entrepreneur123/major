# how heavy is a picture of each server, as the app asks for it (w=400)? 4 of each, the largest servers first
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,re,collections,random,urllib.request,threading,time,sys
random.seed(3);O=json.load(open('tools/photos/official.json'));H=collections.defaultdict(list)
for l in O.values():
    for r in l:H[re.match(r'https?://([^/]+)',r[0])[1]].append(r[0])
R={}
def f(h,l):
    s=[]
    for u in random.sample(l,min(4,len(l))):
        try:
            v=urllib.parse.quote(u.replace('{w}','400'),safe=":/?&=%,;+@!$'()*~#")
            with urllib.request.urlopen(urllib.request.Request(v,headers={'User-Agent':'catalog-facts-check/1.0','Accept':'image/avif,image/webp,image/*;q=0.8'}),timeout=20) as g:s.append(len(g.read())//1024)
        except Exception as e:s.append(str(e)[:20])
        time.sleep(.4)
    R[h]=(len(l),s)
import urllib.parse
T=[threading.Thread(target=f,args=x,daemon=True) for x in sorted(H.items(),key=lambda x:-len(x[1]))[:130]]
[t.start() for t in T];[t.join(60) for t in T]
for h,(n,s) in sorted(R.items(),key=lambda x:-sum(z for z in x[1][1] if isinstance(z,int))/max(1,sum(isinstance(z,int) for z in x[1][1]))*x[1][0]):print(n,h,s)
