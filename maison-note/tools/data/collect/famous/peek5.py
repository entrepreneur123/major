import sys,re,threading,time,html;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
from urllib.parse import unquote as Q,quote,urlparse
H=dict(l.split() for l in open(sys.argv[1]) if l.strip());R={}
def w(b,u):
    try:
        s,go,t=fetch.get(quote(Q(u),safe=":/?&=%-_.~+@$,;!()'*"),22);h=urlparse(go).netloc
        L=list(dict.fromkeys(re.sub(r'^https?://'+re.escape(h),'',Q(html.unescape(x))).split('?')[0] for x in re.findall(r'href=["\']?([^"\'\s>]+)',t)));L=[x for x in L if x.startswith('/') and not re.search(r'\.(css|js|png|ico|svg|woff2?|jpg|webp|json|pdf)$|^/_|^//',x)]
        x=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t))))
        L.sort(key=len);n=len(L);R[b]=f'{go} links={n} money={re.findall(r"(?:₩|KRW|[$]|€)\s?[0-9][0-9.,]+|[0-9,]{7,} ?원",x)[:4]} ld={len(fetch.ld(t))}\n   short '+' '.join(L[3:3+18])[:700]+'\n   mid '+' '.join(L[n//2:n//2+6])[:600]+'\n   long '+' '.join(L[-6:])[:900]
    except Exception as e:R[b]='X '+str(e)[:80]
T=[threading.Thread(target=w,args=x,daemon=True) for x in H.items()];[t.start() for t in T];t0=time.time();[t.join(max(.1,45-(time.time()-t0))) for t in T]
for b in H:print('==',b,R.get(b,'slow'))
