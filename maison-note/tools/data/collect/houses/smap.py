# product addresses the sites list themselves in their sitemaps -> .work/nh/urls.json {brand:[...]}
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,re,sys,time,threading,gzip,urllib.request,collections;sys.path.insert(0,'.work');import fetch,rob
fetch.UA='catalog-facts-check/1.0'
from urllib.parse import urlparse
P=json.load(open('.work/nh/probe.json'));W=sys.argv[1].split(',');O={};t0=time.time();LIM=50
def get(u):
    r=urllib.request.Request(u,headers={'User-Agent':fetch.UA,'Accept-Encoding':'gzip'})
    with urllib.request.urlopen(r,timeout=20) as f:b=f.read(30_000_000)
    for _ in range(2):
        if b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
    return b.decode('utf-8','replace')
def w(b):
    d=P[b];h=urlparse(d.get('g') or '').netloc or b
    q=[u for u in d.get('sm') or []] or [f'https://{h}/sitemap.xml'];U=set();seen=set();n=0
    try:rb=fetch.get(f'https://{h}/robots.txt',10)[2]
    except Exception:rb=''
    while q and time.time()-t0<LIM and n<14:
        s=q.pop(0)
        if s in seen or not s.startswith('http'):continue
        seen.add(s);n+=1
        try:x=get(s)
        except Exception as e:O.setdefault('_'+b,[]).append(str(e)[:40]);continue
        L=[u.replace('&amp;','&') for u in re.findall(r'<loc>\s*(?:<!\[CDATA\[)?\s*([^<\]\s]+)',x)]
        if '<sitemapindex' in x:
            L.sort(key=lambda u:(0 if re.search('(?i)product|prodott',u) else 1,0 if re.search('(?i)/en|en[-_]|_en|us|gb|intl',u) else 1,len(u)));q=L+q
        else:U|=set(L)
        time.sleep(.6)
    U=[u for u in U if rob.allowed(rb,u,'catalog-facts-check')[0]];O[b]=sorted(U)
T=[threading.Thread(target=w,args=(b,),daemon=True) for b in W if b in P];[t.start() for t in T];[t.join(max(.1,LIM+5-(time.time()-t0))) for t in T]
F='.work/nh/urls.json'
try:A=json.load(open(F))
except Exception:A={}
A.update({k:v for k,v in O.items() if v});json.dump(A,open(F,'w'))
for b in W:
    U=O.get(b) or []
    pat=collections.Counter('/'.join(re.sub(r'[^/]*\d[^/]*|[^/]{18,}','*',s) for s in urlparse(u).path.split('/')[:5]) for u in U)
    print(b,len(U),O.get('_'+b,[])[:2],pat.most_common(6))
