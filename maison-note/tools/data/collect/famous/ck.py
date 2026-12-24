import sys,re,time,gzip,urllib.request,http.cookiejar,threading,html
from urllib.parse import quote,unquote as Q
MAX=9000000;UA='catalog-facts-check/1.0'
def op():return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
def get(o,u,t=22):
    q=urllib.request.Request(quote(Q(u),safe=":/?&=%-_.~+@$,;!()'*"),headers={'User-Agent':UA,'Accept':'text/html,application/xhtml+xml,application/xml','Accept-Language':'ko-KR,ko;q=0.9,en;q=0.8','Accept-Encoding':'gzip'})
    with o.open(q,timeout=t) as r:
        b=r.read(MAX)
        while b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
        return r.status,r.geturl(),b.decode('utf8','replace')
if __name__=='__main__':
    U=sys.argv[1:];R={}
    def w(u):
        try:
            s,g,t=get(op(),u);L=list(dict.fromkeys(re.findall(r'<loc>\s*(.*?)\s*</loc>',t) or re.findall(r'href=["\']?([^"\'\s>]+)',t)));m=re.findall(r'(?:₩|KRW|[$]|€)\s?[0-9][0-9.,]+|[0-9,]{7,} ?원',re.sub('<[^>]+>',' ',html.unescape(t)))
            L=[Q(x) for x in L if not re.search(r'\.(css|js|png|svg|ico|woff2?)(\?|$)',x)];n=len(L);R[u]=f'{s} {g[:100]} len={len(t)//1000}k links={n} money={m[:4]} title={(re.search("(?s)<title[^>]*>(.*?)</title>",t) or [0,""])[1].strip()[:60]}\n     '+' '.join(sorted(L,key=len)[-5:])[:900]+'\n     '+' '.join(L[n//2:n//2+3])[:400]
        except Exception as e:R[u]='X '+str(e)[:90]
    T=[threading.Thread(target=w,args=(u,),daemon=True) for u in U];[t.start() for t in T];t0=time.time();[t.join(max(.1,45-(time.time()-t0))) for t in T]
    for u in U:print('==',u[-90:],R.get(u,'slow'))
