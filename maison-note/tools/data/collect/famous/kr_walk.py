# a second, longer walk along the shelves of four houses: what the first walk (1,000 items a house) did not reach. The famous houses whose pages answer an ordinary polite request after all: Cartier, Van Cleef & Arpels, Rolex, Tudor, Prada, Miu Miu, Bottega Veneta, Balenciaga, Alexander McQueen, Givenchy, Brioni, Harry Winston
# product addresses from the site map where there is one, else by walking the shelves of the Korean site; the page is kept in the form kr_conv.py reads. One page at a time a house; stops at 403/429
import re,sys,json,time,threading,random,os,html,urllib.parse;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();random.seed(5);Q=urllib.parse.unquote
H={ # host, first shelves, what a shelf looks like, what a product looks like, how many at most, seconds between two pages
'cartier':('www.cartier.com',['/ko-kr/주얼리/','/ko-kr/시계/','/ko-kr/백-및-액세서리/','/ko-kr/주얼리/컬렉션/love/','/ko-kr/향수/','/ko-kr/시계/컬렉션/','/ko-kr/백-및-액세서리/컬렉션/'],r'^/ko-kr/(주얼리|시계|백-및-액세서리|향수|아트-오브-리빙|선물|기프트|웨딩)[^?#.]*/$',r'^/ko-kr/.*-(?:CR)?[A-Z0-9]{6,12}\.html$',3000,1.1),
'van-cleef':('www.vancleefarpels.com','map',None,r'/kr/ko/collections/.*---.*\.html$',1300,1.1),
'rolex':('www.rolex.com','map',None,r'/ko-kr/watches/[^/]+/m\d[0-9a-z-]+$',1500,2.1),
'tudor':('www.tudorwatch.com','map',None,r'/ko/watches/[^/]+/m\d[0-9a-z-]+$',230,1.2),
'brioni':('www.brioni.com','map',None,r'/ko/kr/pr/',1100,1.1),
'harry-winston':('www.harrywinston.com','map',None,r'/ko/products/.*/[^/]+$|/en/products/.*/[^/]+$',300,1.3),
'miu-miu':('www.miumiu.com',['/kr/ko.html','/kr/ko/bags/c/10268KR','/kr/ko/bags.html'],r'^/kr/ko/[^?#]*(/c/\w+|\.html)$|^/kr/ko/[^?#]*/c/\w+',r'^/kr/ko/p/',2600,1.1),
'prada':('www.prada.com',['/kr/ko.html','/kr/ko/womens/bags/c/10128KR'],r'^/kr/ko/[^?#]*/c/\w+(/page/\d+)?$',r'^/kr/ko/p/',2600,1.1),
'bottega-veneta':('www.bottegaveneta.com',['/ko-kr/'],r'^/ko-kr/(?!search|account|login|store)[^?#.]+$',r'^/ko-kr/.*-[A-Z0-9]{9,}\.html$',2600,1.1),
'balenciaga':('www.balenciaga.com',['/ko-kr/'],r'^/ko-kr/(?!search|account|login|store)[^?#.]+$',r'^/ko-kr/.*-[A-Z0-9]{9,}\.html$',2600,1.1),
'alexander-mcqueen':('www.alexandermcqueen.com',['/ko-kr/'],r'^/ko-kr/ca/[^?#.]+$|^/ko-kr/(?!pr/|account|login|store)[^?#.]+$',r'^/ko-kr/pr/',600,1.1),
'breitling':('www.breitling.com','map',None,r'/kr-ko/watches/[^/]+/[^/]+/[A-Z0-9]{8,}/$',600,1.2),
'hublot':('www.hublot.com','map',None,r'/ko-int/watches/[^/]+/[^/]+$',330,1.2),
'breguet':('www.breguet.com','map',None,r'/ko/워치/[^/]+/[^/]*\d[^/]*(/[^/]+)?$',400,1.2),
'givenchy':('www.givenchy.com',['/us/en-US/homepage','/us/en-US/women/bags/','/us/en-US/men/','/us/en-US/women/'],r'^/us/en-US/(?!.*(store|account|cart|corporate))[^?#.]+$',r'^/us/en-US/.*/[A-Z0-9]{8,}-[A-Z0-9]+\.html$',600,1.2)}
KID=re.compile(r'(?i)children|/baby|kids|키즈|아동|유아|sale/|gift-?card|/services/|스트랩-|strap')
def txt(t):
    t=re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t);return re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' · ',t)))
enc=lambda u:urllib.parse.quote(Q(u),safe=":/?&=%,;+@!$'()*~#-._")
def w(b):
    host,seed,shelf,prod,n,dl=H[b];os.makedirs('.work/lux/kr',exist_ok=True)
    try:rb=fetch.get(f'https://{host}/robots.txt',15)[2]
    except Exception as e:
        rb='';print(b,'robots',str(e)[:40],flush=True)
    ok=lambda u:not rb or rob.allowed(rb,u,'catalog-facts-check')[0]
    pf=f'.work/lux/map/{b}.prod2.txt';P=[]
    if seed=='map':
        L=[l.strip() for l in open(f'.work/lux/map/{b}.txt') if l.strip()];P=[u for u in L if re.search(prod,Q(u)) and not KID.search(Q(u))]
        if b=='harry-winston':P=[u for u in P if '/ko/' in u] or P
        if b=='rolex': # up to three dials of each model, every model first
            G={}
            for u in P:G.setdefault(re.search(r'/m(\d+[a-z]*)',u)[1],[]).append(u)
            P=[l[k] for k in range(40) for l in G.values() if len(l)>k]
        elif b!='van-cleef':random.shuffle(P)
    elif os.path.exists(pf):P=[l.strip() for l in open(pf)]
    else:
        W=list(seed);sw=set(W);sp={};bad=0;m=0
        while W and time.time()-T0<1300 and m<650 and len(sp)<n*1.4:
            u=W.pop(0);m+=1
            if not ok(enc(f'https://{host}{u}')):continue
            try:t=fetch.get(enc(f'https://{host}{u}'),20)[2];bad=0
            except Exception as e:
                bad+=1
                if re.search('403|429',str(e)) or bad>9:print(b,'shelf stop',Q(u)[:60],str(e)[:40],flush=True);break
                continue
            A=re.findall(r'href=["\']([^"\'\s>]+)["\']',t)+re.findall(r'"url"\s*:\s*"([^"]+)"',t)
            for a in A:
                a=Q(html.unescape(a).replace('\\/','/'));a=re.sub(r'^https?://'+re.escape(host),'',a)
                if not a.startswith('/'):continue
                a=re.sub(r'[?#].*$','',a)
                if re.search(prod,a):
                    if not KID.search(a):sp.setdefault(a,u)
                elif re.search(shelf,a) and a not in sw and not KID.search(a):sw.add(a);W.append(a)
            time.sleep(dl)
        P=[f'https://{host}{a}' for a in sp];open(pf,'w').write('\n'.join(P)+'\n');print(b,m,'shelves',len(P),'products',len(W),'shelves left',flush=True)
    f=f'.work/lux/kr/{b}.jsonl';D={json.loads(l)['u'] for l in open(f)} if os.path.exists(f) else set();o=open(f,'a');bad=c=0
    if b=='cartier': # the paragraph that names metal, stones and sizes was cut off on these: once more, after the new ones
        L={};[L.__setitem__(z['u'],'간단히 보기' in z['x']) for z in map(json.loads,open(f))];again=[u for u,g in L.items() if not g];D-=set(again);P=[u for u in P if u not in again]+again;print(b,len(again),'again',flush=True)
    P=[u for u in P if u not in D];print(b,len(P),'not read before',flush=True)
    for u in P[:n]:
        if u in D or time.time()-T0>LIM:continue
        v=enc(u)
        if not ok(v):continue
        try:s,go,t=fetch.get(v,20)
        except Exception as e:
            if '404' in str(e):time.sleep(dl);continue
            bad+=1
            if re.search('403|429',str(e)) or bad>6:print(b,'stop',str(e)[:50],c,flush=True);break
            time.sleep(1);continue
        J=[{k:x.get(k) for k in('@type','name','description','image','sku','mpn','category','material','color','offers','hasVariant','width','height','depth','size','audience') if x.get(k)} for x in fetch.ld(t)];bc=[]
        for z in re.findall(r'(?s)<script[^>]*ld\+json[^>]*>(.*?)</script>',t):
            if 'BreadcrumbList' in z:bc=re.findall(r'"name"\s*:\s*"([^"]+)"',z)[:10]
        og=dict(re.findall(r'<meta[^>]+(?:property|name)="((?:og|product):[^"]+)"[^>]+content="([^"]*)"',t)+[(b2,a2) for a2,b2 in re.findall(r'<meta[^>]+content="([^"]*)"[^>]+(?:property|name)="((?:og|product):[^"]+)"',t)])
        im=list(dict.fromkeys(re.findall(r'https?:[^"\'\s\\<>]+?\.(?:jpe?g|png|webp|avif)[^"\'\s\\<>]*',t.replace('\\u002F','/').replace('\\/','/'))))[:60]
        t=re.sub(r'(?s)<style[^>]*>.*?</style>',' ',t);h1=re.search(r'(?s)<h1[^>]*>(.*?)</h1>',t);x=txt(t);h=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',h1[1]))).strip() if h1 else '';nm=(J or [{}])[0].get('name') or '';c9=[x.find(z) for z in(nm[:18],h[:20],h[:9]) if z];c9=[z for z in c9 if z>=0];i=(c9[0] if b in('breitling','hublot','breguet') else min(c9)) if c9 else 0
        if b=='cartier' and '간단히 보기' in x:i=max(0,x.find('간단히 보기')-1900)
        o.write(json.dumps({'u':u,'go':go,'ld':J[:3],'bc':bc,'og':og,'h1':h,'im':im,'x':x[:9000] if b in('rolex','tudor') else x[max(0,i-200):max(0,i-200)+(7000 if b in('prada','miu-miu') else 5200)]},ensure_ascii=False)+'\n');o.flush();c+=1;bad=0;time.sleep(dl)
    print(b,'read',c,'of',len(P),flush=True)
A=[x for x in sys.argv[2:] if x in H] or list(H)
T=[threading.Thread(target=w,args=(b,)) for b in A];[t.start() for t in T];[t.join() for t in T];print('END',flush=True)
