import sys,re,threading,time,html,json;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
from urllib.parse import unquote as Q,quote,urlparse
H=dict(l.split() for l in open(sys.argv[1]) if l.strip())
R={}
def w(b,u):
    h=urlparse(u).netloc;o=[b]
    try:
        rb=''
        try:rb=fetch.get(f'https://{h}/robots.txt',12)[2]
        except Exception as e:o.append('robots '+str(e)[:30])
        sm=re.findall(r'(?im)^\s*sitemap:\s*(\S+)',rb)
        v=quote(u,safe=":/?&=%-_.~+@$,;!()'*")
        if rb and not rob.allowed(rb,v,'catalog-facts-check')[0]:R[b]=o+['ROBOTS FORBID'];return
        s,go,t=fetch.get(v,20)
        ld=fetch.ld(t);pr=[p for p in ld if p.get('@type') in('Product','ProductGroup')]
        o+=[f'{s} {go[:80]} len={len(t)//1000}k title={(re.search(r"(?s)<title[^>]*>(.*?)</title>",t) or [0,""])[1].strip()[:60]!r} links={len(set(re.findall(r"href=.([^ >]+)",t)))} shopify={"cdn.shopify" in t} won={len(re.findall(r"₩|KRW|[0-9,]{7,} ?원",t))} map={sm[:3]} ld={json.dumps(pr[:1],ensure_ascii=False)[:200]}']
    except Exception as e:o.append('X '+str(e)[:70])
    R[b]=o
T=[threading.Thread(target=w,args=x,daemon=True) for x in H.items()];[t.start() for t in T];t0=time.time();[t.join(max(.1,50-(time.time()-t0))) for t in T]
for b in H:print(' | '.join(map(str,R.get(b,[b,'no answer']))),flush=True)
