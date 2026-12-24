# the famous houses whose pages answer an ordinary polite request after all: Cartier, Van Cleef & Arpels, Rolex, Tudor, Prada, Miu Miu, Bottega Veneta, Balenciaga, Alexander McQueen, Givenchy, Brioni, Harry Winston
# product addresses from the site map where there is one, else by walking the shelves of the Korean site; the page is kept in the form kr_conv.py reads. One page at a time a house; stops at 403/429
import re,sys,json,time,threading,random,os,html,urllib.parse;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();random.seed(5);Q=urllib.parse.unquote
H={
'chloe':('www.chloe.com',['/ko-kr','/ko-kr/c/bags','/ko-kr/c/ready-to-wear','/ko-kr/c/shoes','/ko-kr/c/accessories'],r'^/ko-kr/c/(?!.*sale)[^?#.]+$',r'^/ko-kr/p/.*\.html$',1400,1.1),
'max-mara':('kr.maxmara.com',['/','/clothing','/outerwear/coats','/accessories','/bags'],r'^/(?!sale|weekend|sportmax|p-|.*(editorial|runway-|faq|stores?|legal|privacy|account|wishlist))[a-z0-9-]+(/[a-z0-9-]+)*$',r'^/p-\d{8,}[^?#]*$',700,1.1),
'acne-studios':('www.acnestudios.com',['/kr/ko/home','/kr/ko/man/shoes-and-accessories/view-all-accessories/','/kr/ko/woman/shoes-and-accessories/view-all-accessories/'],r'^/kr/ko/(wo)?man/[^?#.]*/$',r'^/kr/ko/[^/]+/[A-Z0-9]{5,}-[A-Z0-9]{3,4}\.html$',1400,1.1),
'stella-mccartney':('www.stellamccartney.com',['/kr/ko/','/kr/ko/여성/액세서리/신제품'],r'^/kr/ko/여성[^?#.]*$',r'^/kr/ko/.*\d{4,}[A-Z0-9]*\.html$',900,1.1),
'golden-goose':('www.goldengoose.com',['/kr/ko/'],r'^/kr/ko/ls/[^?#]*$',r'^/kr/ko/.*-cod-[A-Z0-9.]+\.html$',400,10),
'baccarat':('www.baccarat.com',['/ko_kr/'],r'^/ko_kr/(조명|홈데코|바웨어|프래그런스|주얼리|쥬얼리|선물)[^?#.]*/$',r'^/ko_kr/.*--[A-Z0-9]+\.html$',900,1.1),
'bang-olufsen':('www.bang-olufsen.com',['/ko/kr/speakers','/ko/kr/headphones','/ko/kr/earphones','/ko/kr/televisions','/ko/kr/accessories'],r'^/ko/kr/(speakers|headphones|earphones|televisions|accessories|soundbars?|sound-systems)$',r'^/ko/kr/(speakers|headphones|earphones|televisions|accessories|soundbars?|sound-systems)/[^/?#]+$',160,1.1),
'a-lange-soehne':('www.alange-soehne.com','map',None,r'/kr-ko/timepieces/.*-\d{3}-\d{3}$',400,1.3),
'roger-dubuis':('www.rogerdubuis.com','map',None,r'/kr-ko/watches/.*rddb[a-z0-9]+$',200,1.3),
'alaia':('www.maison-alaia.com',['/ko-kr/'],r'^/ko-kr/(?!legal|service|account|store)[^?#.]*/$',r'^/ko-kr/.*[A-Z0-9]{8,}\.html$',500,1.1),
'loewe':('www.loewe.com',['/usa/en/home','/usa/en/women/shoes/loafers','/usa/en/women/bags','/usa/en/men'],r'^/usa/en/(women|men|bags|home|small-leather-goods|perfumes)[^?#.]*$',r'^/usa/en/.*/[A-Z0-9]{6,}-[A-Z0-9]{4,}\.html$',800,1.2)}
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
    pf=f'.work/lux/map/{b}.prod.txt';P=[]
    if seed=='map':
        L=[l.strip() for l in open(f'.work/lux/map/{b}.txt') if l.strip()];P=[u for u in L if re.search(prod,Q(u)) and not KID.search(Q(u))]
        if b=='harry-winston':P=[u for u in P if '/ko/' in u] or P
        if b=='rolex': # up to three dials of each model, every model first
            G={}
            for u in P:G.setdefault(re.search(r'/m(\d+[a-z]*)',u)[1],[]).append(u)
            P=[l[k] for k in range(3) for l in G.values() if len(l)>k]
        elif b!='van-cleef':random.shuffle(P)
    elif os.path.exists(pf):P=[l.strip() for l in open(pf)]
    else:
        W=list(seed);sw=set(W);sp={};bad=0;m=0
        while W and time.time()-T0<LIM*.4 and m<260 and len(sp)<n*1.4:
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
        o.write(json.dumps({'u':u,'go':go,'ld':J[:3],'bc':bc,'og':og,'h1':h,'im':im,'x':x[:9000] if b in('a-lange-soehne','roger-dubuis') else x[max(0,i-200):max(0,i-200)+(7000 if b in('prada','miu-miu') else 5200)]},ensure_ascii=False)+'\n');o.flush();c+=1;bad=0;time.sleep(dl)
    print(b,'read',c,'of',len(P),flush=True)
A=[x for x in sys.argv[2:] if x in H] or list(H)
T=[threading.Thread(target=w,args=(b,)) for b in A];[t.start() for t in T];[t.join() for t in T];print('END',flush=True)
