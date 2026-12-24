# polite reader of item pages: robots.txt respected, one request per host at a time, stops for a host at 403/429
import json,re,sys,time,threading,urllib.request,urllib.robotparser,urllib.parse,html,os,gzip
from collections import defaultdict
UA='catalog-facts-check/1.0'
OUT='.work/pg/';os.makedirs(OUT,exist_ok=True)
import sys as _s; _s.path.append('tools/data/collect'); from closed import Closed,check # houses that do not want robots are not asked
def get(u,t=15):
    check(u)
    r=urllib.request.Request(u,headers={'User-Agent':UA,'Accept':'text/html,application/xhtml+xml','Accept-Language':'ko-KR,ko;q=0.9,en;q=0.8','Accept-Encoding':'gzip'})
    with urllib.request.urlopen(r,timeout=t) as f:
        b=f.read(6_000_000)
        if f.headers.get('Content-Encoding')=='gzip': b=gzip.decompress(b)
        return f.status,f.geturl(),b.decode('utf-8','replace')
def robots(host):
    rp=urllib.robotparser.RobotFileParser()
    try: s,_,t=get(f'https://{host}/robots.txt',10);rp.parse(t.splitlines());return rp
    except Exception as e: return str(e)[:60]
def ld(t):
    o=[]
    for m in re.finditer(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>',t,re.S|re.I):
        try:o.append(json.loads(html.unescape(m.group(1)) if '&quot;' in m.group(1) else m.group(1),strict=False))
        except Exception:pass
    fl=[]
    def w(x):
        if isinstance(x,list):[w(y) for y in x]
        elif isinstance(x,dict):
            ty=x.get('@type');ty=ty if isinstance(ty,list) else [ty]
            if 'Product' in ty or 'ProductGroup' in ty: fl.append(x)
            for k,v in x.items():
                if k in('@graph','mainEntity','hasVariant','itemListElement','item'):w(v)
    w(o);return fl
def facts(t):
    r={}
    P=ld(t);pr=[]
    for x in P:
        of=x.get('offers');of=of if isinstance(of,list) else [of]
        for f in of:
            if not isinstance(f,dict):continue
            sub=f.get('offers');fs=[f]+(sub if isinstance(sub,list) else [])
            for g in fs:
                if not isinstance(g,dict):continue
                sp=g.get('priceSpecification');sp=sp[0] if isinstance(sp,list) and sp else sp
                v=g.get('price') or g.get('lowPrice') or (sp or {}).get('price') if isinstance(sp,(dict,type(None))) else g.get('price')
                c=g.get('priceCurrency') or ((sp or {}).get('priceCurrency') if isinstance(sp,dict) else None)
                if v:pr.append([str(v),c,str(g.get('availability','')).split('/')[-1]])
        ar=x.get('aggregateRating')
        if isinstance(ar,dict) and ar.get('ratingValue'):r['rate']=[ar.get('ratingValue'),ar.get('reviewCount') or ar.get('ratingCount'),ar.get('bestRating')]
        if x.get('name'):r.setdefault('names',[]).append(str(x['name'])[:90])
        if x.get('color'):r.setdefault('colors',[]).append(str(x['color'])[:60])
    if not pr:
        m=re.search(r'(?:product|og):price:amount"\s+content="([^"]+)"',t);c=re.search(r'(?:product|og):price:currency"\s+content="([^"]+)"',t)
        if m:pr.append([m.group(1),c and c.group(1),''])
    if pr:r['price']=pr[:12]
    for k in('names','colors'):
        if k in r:r[k]=list(dict.fromkeys(r[k]))[:20]
    m=re.search(r'<title[^>]*>(.*?)</title>',t,re.S);r['title']=html.unescape(m.group(1)).strip()[:110] if m else ''
    return r
def run(jobs,gap=3,budget=50,res=None):
    res=res if res is not None else {}
    by=defaultdict(list)
    for i,u in jobs:by[urllib.parse.urlparse(u).netloc].append((i,u))
    t0=time.time()
    def host(h,l):
        rp=robots(h)
        for n,(i,u) in enumerate(l):
            if time.time()-t0>budget:return
            if isinstance(rp,urllib.robotparser.RobotFileParser) and not rp.can_fetch(UA,u):res[i]={'u':u,'err':'robots'};continue
            if isinstance(rp,str) and ('403' in rp or '429' in rp):res[i]={'u':u,'err':'robots '+rp};return
            try:s,g,t=get(u);res[i]={'u':u,'g':g,'len':len(t),**facts(t)}
            except Exception as e:
                res[i]={'u':u,'err':str(e)[:80]}
                if re.search('403|429|Forbidden|timed out',str(e)):return
            time.sleep(gap)
    th=[threading.Thread(target=host,args=(h,l),daemon=True) for h,l in by.items()]
    [t.start() for t in th];[t.join(max(.1,budget+12-(time.time()-t0))) for t in th]
    return res
