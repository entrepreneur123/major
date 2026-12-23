# preview pictures (og:image, product data) of the official pages of items that have no picture yet; robots.txt respected, one page at a time per site, stops at 403/429
import json,re,sys,time,html,threading,collections,os;sys.path.insert(0,'.work');import fetch,rob
from urllib.parse import urlparse,urljoin
fetch.UA='catalog-facts-check/1.0'
t0=time.time();LIM=float(sys.argv[1]);O={};F='.work/ogic.json';B='.work/ogic_block.json'
if os.path.exists(F):O=json.load(open(F))
BL=json.load(open(B)) if os.path.exists(B) else {}
A=[json.loads(l) for l in open('.work/cur.jsonl')]
OUT=re.compile(r'louisvuitton|dior\.com|gucci\.com|celine\.com|ysl\.com|fendi\.com|goyard\.com|bulgari\.com|loropiana\.com|loewe\.com|ssense|wikipedia|bluemercury|monochrome|news|hodinkee|farfetch|mytheresa|net-a-porter|saksfifth|neiman|nordstrom|selfridges|harrods')
hb=collections.defaultdict(set)
for x in A:hb[urlparse(x.get('src')or'').netloc].add(x['b'])
slug=lambda s:re.sub(r'[^a-z0-9]','',s.lower())
P=[x for x in A if not x.get('ph') and x.get('src')]
H=collections.defaultdict(list);skip=collections.Counter()
for x in P:
    u=x['src'];h=urlparse(u).netloc
    if OUT.search(h):skip['closed '+h]+=1;continue
    b=slug(x['b'])
    if not(b[:5] in slug(h) or slug(h.split('.')[-2])[:5] in b or len(hb[h])==1):skip['not the house '+h]+=1;continue
    if len(urlparse(u).path)<2:continue
    if u in O or h in BL:continue
    if u not in H[h]:H[h].append(u)
if len(sys.argv)>2:print(sum(map(len,H.values())),'pages',len(H),'sites',skip.most_common(40));sys.exit()
lk=threading.Lock()
def pics(x,g):
    im=[]
    for m in re.finditer(r'<meta[^>]*(?:property|name)=["\'](?:og:image(?::secure_url)?|twitter:image)["\'][^>]*>',x,re.I):
        q=re.search(r'content=["\']([^"\']+)',m[0]);im.append(html.unescape(q[1])) if q else 0
    pr=[]
    for m in re.findall(r'<script[^>]*ld\+json[^>]*>(.*?)</script>',x,re.S|re.I):
        if '"Product' in m:
            for q in re.findall(r'"image"\s*:\s*(\[[^\]]*\]|"[^"]+"|\{[^}]*\})',m)[:2]:im+=re.findall(r'"(https?:[^"]+)"',q.replace('\\/','/'))
            pr+=re.findall(r'"(?:price|lowPrice|highPrice)"\s*:\s*"?([\d.,]+)',m)[:4]+re.findall(r'"priceCurrency"\s*:\s*"([A-Z]{3})',m)[:1]
    im=[urljoin(g,i).replace('http://','https://') for i in im if i and not re.search(r'(?i)logo|favicon|placeholder|social|default|no[-_]?image',i)]
    return list(dict.fromkeys(im))[:6],pr
def w(h,L):
    try:t=fetch.get(f'https://{h}/robots.txt',10)[2]
    except Exception as e:
        if '404' not in str(e):
            with lk:BL[h]='robots '+str(e)[:50]
            return
        t=''
    bad=0
    for u in L:
        if time.time()-t0>LIM:return
        if not rob.allowed(t,u,'catalog-facts-check')[0]:
            with lk:O[u]={'e':'robots'}
            continue
        try:s,g,x=fetch.get(u,20)
        except Exception as e:
            e=str(e)
            if re.search('403|429|401',e):
                with lk:BL[h]=e[:40]
                return
            with lk:O[u]={'e':e[:40]}
            bad+=1
            if bad>4:return
            continue
        bad=0;im,pr=pics(x,g);ttl=(re.search(r'<title[^>]*>(.*?)</title>',x,re.S) or [0,''])[1];alts=[]
        if '/products/' in u and re.search(r'cdn\.shopify|/cdn/shop/',x):
            j=urlparse(u);q=f'https://{h}{j.path.rstrip("/")}.js'
            if rob.allowed(t,q,'catalog-facts-check')[0]:
                time.sleep(.6)
                try:
                    d=json.loads(fetch.get(q,20)[2]);im=['https:'+i if i.startswith('//') else i for i in d.get('images',[])][:8] or im
                    alts=[d.get('title'),d.get('price'),[o.get('name') for o in d.get('options',[]) if isinstance(o,dict)]]
                except Exception as e:
                    if re.search('403|429',str(e)):
                        with lk:BL[h]=str(e)[:40]
        with lk:O[u]={'im':im,'t':html.unescape(ttl).strip()[:120],'p':pr,'g':g if g!=u else '','s':alts}
        if h in BL:return
        time.sleep(1.2)
def save():
    with lk:json.dump(O,open(F+'.t','w'),ensure_ascii=False);json.dump(BL,open(B,'w'),ensure_ascii=False)
    os.replace(F+'.t',F)
T=[threading.Thread(target=w,args=a,daemon=True) for a in H.items()]
for t in T:t.start()
while any(t.is_alive() for t in T) and time.time()-t0<LIM+30:time.sleep(5);save()
save();print(len(O),'pages',sum(1 for v in O.values() if v.get('im')),'with a picture;',len(BL),'sites closed')
