import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import random,json,re,sys,time,threading,gzip,urllib.request,collections;sys.path.insert(0,'.work');import fetch,rob
fetch.UA='catalog-facts-check/1.0'
from urllib.parse import urlparse
O={};E={};t0=time.time();LIM=float(sys.argv[1])
def get(u):
    r=urllib.request.Request(u,headers={'User-Agent':fetch.UA,'Accept-Encoding':'gzip'})
    with urllib.request.urlopen(r,timeout=20) as f:b=f.read(40_000_000)
    for _ in range(2):
        if b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
    return b.decode('utf-8','replace')
WANT=re.compile(r'(?i)(/|_|-|\.)(us|en|int|intl|en-us|en_us|us-en|us_en|international|gb)(/|_|-|\.|$)')
def w(b,h):
    try:rb=fetch.get(f'https://{h}/robots.txt',12)[2]
    except Exception as e:
        if '404' not in str(e):E[b]='robots '+str(e)[:40];return
        rb=''
    q=re.findall(r'(?im)^\s*sitemap:\s*(\S+)',rb) or [f'https://{h}/sitemap.xml'];U=set();seen=set();n=0
    q.sort(key=lambda u:(0 if WANT.search(u) else 1,len(u)))
    while q and time.time()-t0<LIM and n<10:
        s=q.pop(0)
        if s in seen or not s.startswith('http'):continue
        seen.add(s);n+=1
        try:x=get(s)
        except Exception as e:E[b]=str(e)[:50];continue
        L=[u.replace('&amp;','&') for u in re.findall(r'<loc>\s*(?:<!\[CDATA\[)?\s*([^<\]\s]+)',x)]
        if '<sitemapindex' in x:
            L=[u for u in L if not re.search(r'(?i)image|store|boutique|news|blog|video|article|press|career',u)] or L
            L.sort(key=lambda u:(0 if WANT.search(u) else 1,0 if re.search('(?i)product|pdp',u) else 1,len(u)));q=L[:12]+q
        else:U|={u for u in L if not re.search(r'/(ja|zh|ko|de|fr|it|es|ru|ar|pt|jp|cn|kr|zh-[a-z]+|ja-jp|de-de|fr-fr|it-it|es-es|jp-ja|cn-zh|fr_fr|de_de|it_it|es_es|ja_jp|zh_cn|ko_kr)(/|$)',u)}
        time.sleep(.7)
    K=[u for u in U if WANT.search(u)] or list(U);random.seed(3);random.shuffle(K);K=K[:3000]
    U=[u for u in K if rob.allowed(rb,u,'catalog-facts-check')[0]];O[b]=sorted(U)
L=[l.split() for l in open('.work/oh/hosts3.txt') if l.strip()]
import queue
Q=queue.Queue();[Q.put(a) for a in L];DN=[0]
def pool():
    while time.time()-t0<LIM-15:
        try:a=Q.get_nowait()
        except queue.Empty:return
        try:w(*a)
        except Exception as e:E[a[0]]='x '+str(e)[:60]
        DN[0]+=1
T=[threading.Thread(target=pool,daemon=True) for _ in range(48)];[t.start() for t in T];[t.join(max(.1,LIM+8-(time.time()-t0))) for t in T];print('done',DN[0],'of',len(L))
R={k:list(v) for k,v in list(O.items())}
json.dump(R,open('.work/oh/urls3.json','w'));json.dump(dict(E),open('.work/oh/err3.json','w'))
for b,h in L:
    U=R.get(b) or [];pat=collections.Counter('/'.join(re.sub(r'[^/]*\d[^/]*|[^/]{20,}','*',s) for s in urlparse(u).path.split('/')[:6]) for u in U)
    print(b,len(U),E.get(b,''),pat.most_common(6))
import os;sys.stdout.flush();os._exit(0)
