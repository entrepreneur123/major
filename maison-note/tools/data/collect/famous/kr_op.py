# the famous houses whose pages answer an ordinary polite request after all: Cartier, Van Cleef & Arpels, Rolex, Tudor, Prada, Miu Miu, Bottega Veneta, Balenciaga, Alexander McQueen, Givenchy, Brioni, Harry Winston
# product addresses from the site map where there is one, else by walking the shelves of the Korean site; the page is kept in the form kr_conv.py reads. One page at a time a house; stops at 403/429
import re,sys,json,time,threading,random,os,html,urllib.parse;sys.path.insert(0,'.work');sys.path.insert(0,'.work/lux');import fetch,rob,ck;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();random.seed(5);Q=urllib.parse.unquote
H={ # host, first shelves or 'map', what a shelf looks like, what a product looks like, how many at most, seconds between two pages, name of the page parameter of a shelf
'omega':('www.omegawatches.co.kr',['/watches/constellation/catalog','/watches/seamaster/catalog','/watches/speedmaster/catalog','/watches/de-ville/catalog','/watches/specialities/catalog','/watches/','/accessories/','/accessories/fine-leather/catalog'],r'^/(watches|accessories|fine-jewellery|jewellery)(/[a-z0-9-]+)*/?$',r'^/(watch-omega|[a-z-]*omega|fine-jewellery|jewellery|eyewear|leather|perfume|fragrance)[a-z0-9-]*-[a-z0-9]{8,}$',900,2.2,'p'),
'boucheron':('www.boucheron.com','map',None,r'/ko/.*\.html$',900,10,''),
'graff':('www.graff.com',['/us-en/jewellery-collections/view-by-category/','/us-en/jewellery-collections/view-by-collection/','/us-en/watches/','/us-en/home/'],r'^/us-en/(jewellery-collections|jewelry|jewellery|watches|watch-collections|engagement|bridal)[^?#.]*/$',r'^/us-en/.*_[A-Z0-9]+\.html$',500,2,''),
'manolo-blahnik':('www.manoloblahnik.com',['/us/women.html','/us/men.html','/us/women/style/pumps.html','/us/men/style/laceup.html'],r'^/us/(women|men|wedding-collection)[^?#]*\.html/?$',r'^/us/[a-z0-9-]+-\d{4,}\.html$',420,1.6,'p'),
'giorgio-armani':('www.armani.com',['/ko-kr/giorgio-armani/woman/','/ko-kr/giorgio-armani/man/','/ko-kr/giorgio-armani/woman/bags/','/ko-kr/giorgio-armani/man/shoes/'],r'^/ko-kr/giorgio-armani/(woman|man)/[^?#.]*$',r'^/ko-kr/giorgio-armani/.*-cod-[A-Z0-9-]+/$',800,1.3,'page'),
'girard-perregaux':('www.girard-perregaux.com',['/en-us/watches','/en-us/watches/laureato','/en-us/watches/bridges','/en-us/watches/1966','/en-us/watches/cats-eye','/en-us/watches/vintage-1945','/en-us/watches/new-creations','/en-us/watches/laureato/81010-11-3684-1gm'],r'^/en-us/watches/[a-z0-9-]+(/[0-9][0-9a-z-]+)?$',r'^/en-us/watches/[a-z0-9-]+/[0-9][0-9a-z-]+$',160,1.6,''),
'jo-malone':('www.jomalone.co.kr',['/colognes','/colognes/100ml-colognes','/colognes/cologne-intense','/bath-body','/home/candles','/home/sprays','/home-scents','/gents/view-all-grooming'],r'^/(colognes|bath-body|home|gents|scents|home-scents)(/[a-z0-9-]+)*$',r'^/product/\d+/\d+',220,1.6,''),
'frederic-malle':('www.fredericmalle.co.kr',['/category/PRODUCTS/42/','/category/PERFUME/43/'],r'^/category/[^?#]+/\d+/$',r'^/product/[^?#]+/\d+/category/',120,10,'page'),
'messika':('www.messika.com','map',None,r'/kr_kr/.*-\d{4,}-\w+$',1300,1.2,''),
'buccellati':('www.buccellati.com','map',None,r'/kr_kr/.*-[a-z]{3,}\d+[a-z0-9]*\.html$',1800,1.2,''),
'missoni':('www.missoni.com','map',None,r'/en-kr/(?!.*(kids|girl|boy|baby)).*-[A-Z0-9]{12,}\.html$',800,1.2,''),
'lanvin':('www.lanvin.com','map',None,r'/en-us/(?!sale|archive|kids).*\.html$',600,1.2,''),
'jimmy-choo':('us.jimmychoo.com','map',None,r'/en/(?!.*(sale|outlet)).*[A-Z0-9]{8,}\.html$',900,1.2,''),
'cle-de-peau':('www.cledepeaubeaute.com','map',None,r'\.html$',210,1.6,''),
'saint-louis':('www.saint-louis.com','map',None,r'-\d{6,}\.html$',850,1.4,''),
'david-yurman':('www.davidyurman.com','map',None,r'davidyurman\.com/(womens|mens|high-jewelry|wedding)/.*\.html$',1200,1.3,''),
'parmigiani':('www.parmigiani.com','map',None,r'/en/watches/[^/]+/$',140,1.6,''),
'ulysse-nardin':('www.ulysse-nardin.com','map',None,r'/watches/[^/]+/[0-9a-z-]+$',220,1.6,''),
'dinh-van':('www.dinhvan.com','map',None,r'/en_int/.*-\d{5,}[a-z0-9-]*\.html$',520,1.4,''),
'kilian':('www.bykilian.com','map',None,r'/product/\d+/\d+',250,1.6,''),
'glashuette-original':('www.glashuette-original.com','map',None,r'/ko/watches/.*\d-\d\d-\d\d-\d\d',270,1.6,''),
'jacob-co':('jacobandco.com','map',None,r'/product/',60,2,''),
'courreges':('www.courreges.com','map',None,r'/us/product/',1437,1.2,''),
'qeelin':('www.qeelin.com','map',None,r'/kr/qeelin/detail/',370,1.4,''),
'h-moser':('h-moser.com','map',None,r'h-moser\.com/en/(endeavour|pioneer|streamliner|heritage|venturer)[a-z-]*/[a-z0-9-]+$',160,1.6,''),
'rene-caovilla':('www.renecaovilla.com',['/kr/en/shoes/view-all/','/kr/en/shoes/sandals/','/kr/en/shoes/pumps/','/kr/en/shoes/slingbacks/','/kr/en/shoes/mules/','/kr/en/shoes/platforms/','/kr/en/bags/','/kr/en/new-in/'],r'^/kr/en/(shoes|bags|new-|bridal|icons|caovilla|accessories|sandals|mules)[a-z0-9/-]*/$',r'^/kr/en/.*-[CB][A-Z0-9]{10,}\.html$',420,1.3,''),
'gianvito-rossi':('www.gianvitorossi.com',['/us_en/woman/shoes/','/us_en/man/shoes/','/us_en/bags/','/us_en/woman/shoes/pumps/','/us_en/woman/shoes/boots/'],r'^/us_en/(woman|man|bags)/[a-z0-9/-]*$',r'^/us_en/(woman|man|bags)/.*/[A-Z0-9]{5,8}\.[A-Z0-9]{3,8}\.[A-Z0-9]+\.html$',520,1.3,'p'),
'tom-ford':('www.tomfordfashion.com',['/en-us/men/ready-to-wear/','/en-us/women/ready-to-wear/','/en-us/men/shoes/','/en-us/women/shoes/','/en-us/men/bags/','/en-us/women/bags/','/en-us/women/handbags/','/en-us/men/accessories/','/en-us/women/accessories/','/en-us/men/underwear/'],r'^/en-us/(men|women|new-women|new-men)/[a-z0-9/-]*$',r'^/en-us/[a-z0-9-]+/[A-Z0-9]+-[A-Z0-9]+-[A-Z0-9]+\.html$',900,1.2,''),
'aquazzura':('www.aquazzura.com','map',None,r'/us_en/[a-z0-9-]+$',560,1.3,''),
'mikimoto':('www.mikimotoamerica.com','map',None,r'/us_en/[a-z0-9-]+$',640,1.3,''),
'canali':('us.canali.com','map',None,r'canali\.com/[a-z0-9%-]+/p$',664,1.2,''),
'churchs':('www.church-footwear.com',['/us/en/c/men/style','/us/en/c/women/style','/us/en/c/men/style/loafers','/us/en/c/men/accessories','/us/en/c/women/accessories'],r'^/us/en/c/(men|women)[a-z0-9/-]*$',r'^/us/en/p/[a-z0-9-]+/[A-Z0-9_]+$',360,1.3,'page'),
'carolina-herrera':('www.carolinaherrera.com','map',None,r'/ae/ar/p-ready-to-wear/',0,1.4,'')}
KID=re.compile(r'(?i)children|/baby|kids|키즈|아동|유아|sale/|gift-?card|/services/|스트랩-|strap')
def txt(t):
    t=re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t);return re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' · ',t)))
enc=lambda u:urllib.parse.quote(Q(u),safe=":/?&=%,;+@!$'()*~#-._")
def w(b):
    host,seed,shelf,prod,n,dl,pg=H[b];O=ck.op();G=lambda u,t:ck.get(O,u,t);os.makedirs('.work/lux/kr',exist_ok=True)
    try:rb=G(f'https://{host}/robots.txt',15)[2]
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
        while W and time.time()-T0<LIM*.35 and m<220 and len(sp)<n*1.3:
            u=W.pop(0);m+=1
            if not ok(enc(f'https://{host}{u}')):continue
            try:t=G(enc(f'https://{host}{u}'),20)[2];bad=0
            except Exception as e:
                bad+=1
                if re.search('403|429',str(e)) or bad>9:print(b,'shelf stop',Q(u)[:60],str(e)[:40],flush=True);break
                continue
            shelf_new=[];n0=len(sp)
            A=re.findall(r'href=["\']([^"\'\s>]+)["\']',t)+re.findall(r'"url"\s*:\s*"([^"]+)"',t)
            for a in A:
                a=Q(html.unescape(a).replace('\\/','/'));a=re.sub(r'^https?://'+re.escape(host),'',a)
                if not a.startswith('/'):continue
                a=re.sub(r'[?#].*$','',a)
                if re.search(prod,a):
                    if not KID.search(a):sp.setdefault(a,u);a in shelf_new or shelf_new.append(a)
                elif re.search(shelf,a) and a not in sw and not KID.search(a):sw.add(a);W.append(a)
            if pg and len(sp)-n0>=8:
                k=re.search(r'[?&]'+pg+r'=(\d+)',u);k=int(k[1]) if k else 1;W.insert(0,re.sub(r'\?.*$','',u)+f'?{pg}={k+1}')
            time.sleep(dl)
        P=[f'https://{host}{a}' for a in sp];open(pf,'w').write('\n'.join(P)+'\n');print(b,m,'shelves',len(P),'products',len(W),'shelves left',flush=True)
    f=f'.work/lux/kr/{b}.jsonl';D={json.loads(l)['u'] for l in open(f)} if os.path.exists(f) else set();o=open(f,'a');bad=c=0
    if b=='cartier': # the paragraph that names metal, stones and sizes was cut off on these: once more, after the new ones
        L={};[L.__setitem__(z['u'],'간단히 보기' in z['x']) for z in map(json.loads,open(f))];again=[u for u,g in L.items() if not g];D-=set(again);P=[u for u in P if u not in again]+again;print(b,len(again),'again',flush=True)
    for u in P[:n]:
        if u in D or time.time()-T0>LIM:continue
        v=enc(u)
        if not ok(v):continue
        try:s,go,t=G(v,20)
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
