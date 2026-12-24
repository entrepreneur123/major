import sys,re,threading,time,html,json,random;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
from urllib.parse import unquote as Q,quote,urlparse
random.seed(int(sys.argv[1]) if len(sys.argv)>1 else 3)
H={'mulberry':r'/kr/shop/[^/]+/[^/]+/[^/]+$','missoni':r'/en-kr/.*-[A-Z0-9]{12,}\.html$','messika':r'/kr_kr/.*-\d{4,}-\w+$','buccellati':r'/kr_kr/.*\.html$','jo-malone':r'/product/','lanvin':r'/en-us/.*\.html$','glashuette-original':r'/ko/.*\d-\d\d-\d\d-\d\d','cle-de-peau':r'\.html$','jimmy-choo':r'/en/(women|men)/.*[A-Z0-9]{4,}\.html$','kilian':r'/product/','courreges':r'/en-kr/product/|/en-us/product/','parmigiani':r'/en/.*(watch|collection)','franck-muller':r'/collections?/','jacob-co':r'/product/','h-moser':r'/en/.*(product|watch)','dinh-van':r'\.html$','off-white':r'\.html$','christofle':r'\.html$','saint-louis':r'\.html$','qeelin':r'/detail/','ulysse-nardin':r'/watches/','david-yurman':r'\.html$','carolina-herrera':r'/us/en/p'}
R={}
def w(b):
    L=[l.strip() for l in open(f'.work/lux/map/{b}.txt') if re.search(H[b],Q(l.strip()))]
    if not L:R[b]='no match '+' '.join(random.sample([l.strip() for l in open(f'.work/lux/map/{b}.txt')],3))[:300];return
    u=random.choice(L);h=urlparse(u).netloc
    try:
        rb=fetch.get(f'https://{h}/robots.txt',12)[2];v=quote(Q(u),safe=":/?&=%-_.~+@$,;!()'*")
        if not rob.allowed(rb,v,'catalog-facts-check')[0]:R[b]=f'{len(L)} FORBID {u}';return
        s,go,t=fetch.get(v,20);ld=fetch.ld(t);im=list(dict.fromkeys(re.findall(r'https?:[^"\'\s\\<>]+?\.(?:jpe?g|png|webp|avif)[^"\'\s\\<>]*',t.replace('\\u002F','/').replace('\\/','/'))))
        og=re.findall(r'<meta[^>]+property="(og:(?:image|title)|product:price[^"]*)"[^>]+content="([^"]*)"',t);h1=re.search(r'(?s)<h1[^>]*>(.*?)</h1>',t)
        x=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t))))
        R[b]=f'{len(L)} {Q(go)[-110:]} h1={re.sub("<[^>]+>"," ",h1[1]).split() if h1 else 0} ld={json.dumps(ld[:1],ensure_ascii=False)[:600]} og={og[:4]} money={list(dict.fromkeys(re.findall(r"(?:₩|KRW|[$]|€)\s?[0-9][0-9.,]+|[0-9,]{7,} ?원",x)))[:4]} im={len(im)}'
    except Exception as e:R[b]=f'{len(L)} X {str(e)[:60]} {u[-90:]}'
A=sys.argv[2:] or list(H)
T=[threading.Thread(target=w,args=(b,),daemon=True) for b in A];[t.start() for t in T];t0=time.time();[t.join(max(.1,45-(time.time()-t0))) for t in T]
for b in A:print('==',b,R.get(b,'slow'))
