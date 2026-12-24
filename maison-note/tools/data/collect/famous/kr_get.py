# new products of the famous houses from their own Korean pages -> .work/lux/kr/<brand>.jsonl (one page at a time a house, robots.txt respected, stops at 403/429)
import re,sys,json,time,threading,random,os,html,urllib.parse;sys.path.insert(0,'.work')
sys.path.insert(0,'.work/lux');import fetch,rob,gal;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();random.seed(9)
Q=urllib.parse.unquote
# brand: (which addresses are products, the part that names the style, how many)
H={'tiffany':(r'/(jewelry|watches|accessories|fragrance|home-accessories|engagement|love-engagement)/.*-\d{8,}\.html$',r'-(\d{8,})\.html',260),
'burberry':(r'burberry\.com/[^/]+-p\d{7,}$',r'-p(\d{7,})$',220),
'valentino':(r'/ko-kr/product-.*_[A-Z0-9]+$',r'-([A-Z0-9]{8,})_[A-Z0-9]+$',220),
'moncler':(r'/ko-kr/(men|women|grenoble|genius|collections?)/.*-[A-Z0-9]{12,}\.html$',r'-([A-Z]\d{4}[0-9A-Z]{5,7})',170),
'prada':(r'/kr/ko/p/|\.html$',r'/([A-Z0-9_]{8,})(?:\.html)?$',200),
'maison-margiela':(r'/ko-kr/[^/]+-S[A-Z0-9]{10,}\.html$',r'-(S[A-Z0-9]{8})',220),
'jaeger-lecoultre':(r'/kr-ko/watches/(?!collectibles).*-q[0-9a-z]{6,}$',r'-(q[0-9a-z]{6,})$',120),
'iwc':(r'/kr-ko/watches/.*iw[a-z]*\d{5,}',r'(iw[a-z]*\d{5,})',120),
'piaget':(r'/kr-ko/(jewelry|watches)/.*-[gG]\d[0-9A-Za-z]{5,}$',r'-([gG]\d[0-9A-Za-z]{5,})$',220),
'chopard':(r'/ko-kr/(watch|bracelet|pendant|ring|earrings|necklace|bangle|brooch|bags?|scar|belt|sunglasses|perfume|fragrance)[^/]*/.*\.html$',r'/([0-9A-Za-z-]{6,})\.html$',200),
'chaumet':(r'/ko-kr/products/',r'-([a-z]?\d{5,}[0-9a-z-]*)$',170),
'montblanc':(r'/kr/ko/collection/.*/mb\d+[^/]*\.html$',r'/(mb\d+)',130),
'audemars-piguet':(r'/kr/ko/watch-collection/[^/]+/[0-9A-Z]{5,}\.',r'/(\d{5}[A-Z]{2}[^/]*)$',110),
'vacheron-constantin':(r'/kr/ko/collections/[^/]+/[0-9a-z]{4,}-.*\.html$',r'/([0-9a-z]+-[0-9a-z-]+)\.html$',110),
'panerai':(r'/kr/ko/(collections|watch)[^/]*/.*pam\d+.*\.html$',r'(pam\d+)',90),
'etro':(r'/kr-ko/[^/]+-[MWR][A-Z0-9]{12,}\.html$',r'-([MWR][A-Z0-9]{8})[A-Z0-9]*\.html$',120),
'dolce-gabbana':(r'/ko-kr/(패션|뷰티)/(?!.*(어린이|children|키즈|baby)).*-[A-Z0-9]{10,}\.html$',r'-([A-Z]{1,2}[A-Z0-9]{5})[A-Z0-9]*\.html$',200),
'thom-browne':(r'/ko-kr/products/',r'-([a-z]{3}\d{3}[a-z]?)-',160),
'zegna':(r'/kr-ko/.*product\.',r'\.([A-Z0-9-]{8,})/?$',110),
'versace':(r'/kr/ko/(?!.*(sale|세일)).+/[A-Z0-9_-]{10,}\.html$',r'/([A-Z0-9]{5,})[-_][A-Z0-9_-]+\.html$',160),
'jil-sander':(r'/ko-kr/[^/]+/J[A-Z0-9]{10,}\.html$',r'/(J[A-Z0-9]{8})',140),
'marni':(r'/ko-kr/[^/]+-[A-Z0-9]{12,}\.html$',r'-([A-Z0-9]{8})[A-Z0-9]*\.html$',140)}
NN=json.load(open('.work/lux/kr_n.json')) if os.path.exists('.work/lux/kr_n.json') else {}
KID=re.compile(r'(?i)children|/baby|kids|키즈|아동|유아|베이비|sale/|last-chance|outlet|gift-?card|/services/|strap')
def pick(b):
    rx,sr,n=H[b];n=NN.get(b,n);L=[l.strip() for l in open(f'.work/lux/map/{b}.txt') if l.strip()];L=['https://'+u if u.startswith('www') else u for u in L]
    L=[u for u in L if re.search(rx,Q(u)) and not KID.search(Q(u))]
    have=' '.join((p.get('src') or '')+' '+p['n']+' '+p['id'] for p in CUR.get(b,[])).lower();have=re.sub(r'[^a-z0-9]','',have)
    G={}
    for u in L:
        m=re.search(sr,Q(u));k=m[1].lower() if m else Q(u).rstrip('/').split('/')[-1].lower()
        if re.sub(r'[^a-z0-9]','',k) in have:continue
        G.setdefault(k,u)
    # spread over the shelves / the first words of the name
    C={}
    for k,u in G.items():
        q=Q(u).split('/');w='/'.join(q[4:-1]) if len(q)>6 else '-'.join(q[-1].split('-')[-4:-1]);C.setdefault(w,[]).append(u)
    for l in C.values():random.shuffle(l)
    R=[];K=sorted(C,key=lambda k:-len(C[k]))
    while len(R)<n and any(C.values()):
        for k in K:
            if C[k] and len(R)<n:R.append(C[k].pop())
    return R,len(L),len(G)
def txt(t):
    t=re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t);return re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' · ',t)))
def w(b):
    R,a,g=pick(b);host=urllib.parse.urlparse(R[0]).netloc if R else ''
    if '-n' in sys.argv:print(b,'listed',a,'new styles',g,'to read',len(R),Q(R[0])[-90:] if R else '',flush=True);return
    if not R:return
    try:rb=fetch.get(f'https://{host}/robots.txt',15)[2]
    except Exception as e:print(b,'robots',str(e)[:40],flush=True);return
    m=re.search(r'(?i)crawl-delay:\s*(\d+)',rb);dl=min(8,max(1.1,float(m[1]) if m else 0));f=f'.work/lux/kr/{b}.jsonl';D={json.loads(l)['u'] for l in open(f)} if os.path.exists(f) else set();o=open(f,'a');bad=n=0
    for u in R:
        if u in D or time.time()-T0>LIM:continue
        v=urllib.parse.quote(u,safe=":/?&=%,;+@!$'()*~#-._")
        if not rob.allowed(rb,v,'catalog-facts-check')[0]:continue
        try:s,go,t=fetch.get(v,20)
        except Exception as e:
            if '404' in str(e):time.sleep(dl);continue
            bad+=1
            if re.search('403|429',str(e)) or bad>6:print(b,'stop',str(e)[:50],n,flush=True);break
            time.sleep(1);continue
        T_=t
        P=[{k:x.get(k) for k in('@type','name','description','image','sku','mpn','category','material','color','offers','hasVariant','width','height','depth','size','audience') if x.get(k)} for x in fetch.ld(t)]
        bc=[]
        for z in re.findall(r'(?s)<script[^>]*ld\+json[^>]*>(.*?)</script>',t):
            if 'BreadcrumbList' in z:
                bc=re.findall(r'"name"\s*:\s*"([^"]+)"',z)[:10]
        og=dict(re.findall(r'<meta[^>]+(?:property|name)="((?:og|product):[^"]+)"[^>]+content="([^"]*)"',t)+[(b2,a2) for a2,b2 in re.findall(r'<meta[^>]+content="([^"]*)"[^>]+(?:property|name)="((?:og|product):[^"]+)"',t)])
        im=list(dict.fromkeys(re.findall(r'https?:[^"\'\s\\<>]+?\.(?:jpe?g|png|webp|avif)[^"\'\s\\<>]*',t.replace('\\u002F','/').replace('\\/','/'))))[:60]
        h1=re.search(r'(?s)<h1[^>]*>(.*?)</h1>',t);x=txt(t);i=x.find(re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',h1[1]))).strip()[:20]) if h1 else 0
        o.write(json.dumps({'u':u,'go':go,'ld':P[:3],'bc':bc,'og':og,'h1':re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',h1[1]))).strip() if h1 else '','im':im,'gal':gal.gallery(b,T_,Q(u)),'x':x[max(0,i-200):max(0,i-200)+4200]},ensure_ascii=False)+'\n');o.flush();n+=1;bad=0;time.sleep(dl)
    print(b,'read',n,flush=True)
CUR={}
for l in open('.work/cur.jsonl'):
    p=json.loads(l)
    if p['b'] in H:CUR.setdefault(p['b'],[]).append(p)
A=[x for x in sys.argv[2:] if x in H] or list(H)
T=[threading.Thread(target=w,args=(b,)) for b in A];[t.start() for t in T];[t.join() for t in T];print('END',flush=True)
