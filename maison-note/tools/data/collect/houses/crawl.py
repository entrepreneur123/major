# a spread of item pages per house -> product files in the same shape as a shop's own product file (.work/nh/pg/<brand>.json)
import json,re,sys,time,threading,html,random,os;sys.path.insert(0,'.work');import fetch,rob
from urllib.parse import urlparse,urljoin
fetch.UA='catalog-facts-check/1.0';t0=time.time();LIM=float(sys.argv[1]);U=json.load(open('.work/nh/urls.json'));os.makedirs('.work/nh/pg',exist_ok=True);random.seed(7)
F={'blumarine':(r'/us/.*\d',110),'zuhair-murad':('/product/',90),'gaziano-girling':('/products/(?!.*archive)',70),'moser':(r'/en/[a-z0-9-]*\b(vase|tumbler|bowl|glass|set|jug|decanter|carafe|candlestick|goblet|ashtray|dish|plate|box|flute)\b',110),'ercuis':(r'/en-gb/(?!.*_vg)',110),'de-bethune':(r'/collections/(?!uncategorized)[^/]+/[^/]+/$',80),'moooi':('/en/product/(?!.*wallcover)',110),'taschen':('/en/books/',110),'noble-panacea':('/en-us/skincare/(?!gift)',50),'clive-christian':('/products/(?!gift)',40),'temple-st-clair':('/products/',0),'nikos-koulis':('/jewel/',90),'picchiotti':('/product/',90),'kuboraum':('/masks/',90),'l-artisan-parfumeur':(r'/uk/en_GB/p/.*(100ml|50ml|candle)',80),'ligne-roset':('/us/p/',110),'tom-dixon':(r'^https?://[^/]+/(furniture|lighting|accessories)/',110),'lee-broom':('/lighting/|/furniture/',80),'rubinacci':('/en/accessories/|/en/new',110),'leo-pizzo':('/en/prodotto/',90),'crivelli':(r'/en/shop-online/.*\d{3}',90),'tony-ward':(r'/en/products/(ready-to-wear|couture|la-mariee)/\d+/look',90),'marchesa':('/shop/p/|/couture-looks/p/(fw2[3-6]|ss2[4-7])',110),'fred-leighton':(r'/shop-jewelry/[^/]{25,}/?$',90),'hastens':(r'/en/.*\.html',60),'barovier-toso':('/en/(wall-sconces|chandeliers|ceiling|table|floor|suspension|pendant)[^/]*/',80)}
def w(b,rx,n):
    L=sorted(u for u in U.get(b,[]) if re.search(rx,u));random.shuffle(L);L=L[:n]
    if not L:return
    h=urlparse(L[0]).netloc
    try:rb=fetch.get(f'https://{h}/robots.txt',10)[2]
    except Exception:rb=''
    f=f'.work/nh/pg/{b}.json';O=json.load(open(f)) if os.path.exists(f) else {};bad=0
    for u in L:
        if u in O:continue
        if time.time()-t0>LIM:break
        if not rob.allowed(rb,u,'catalog-facts-check')[0]:continue
        try:_,g,x=fetch.get(u,20)
        except Exception as e:
            bad+=1
            if re.search('403|429',str(e)) or bad>5:print(b,'stop',str(e)[:40],flush=True);break
            continue
        ld=[]
        for y in fetch.ld(x):ld.append({k:y.get(k) for k in('name','description','image','sku','category','material','color','offers','brand')})
        me={}
        for m in re.finditer(r'<meta[^>]+>',x):
            a=re.search(r'(?:property|name)=["\']([^"\']+)',m[0]);c=re.search(r'content=["\']([^"\']*)',m[0])
            if a and c and a[1].lower() in('og:title','og:image','og:description','description','product:price:amount','product:price:currency'):me.setdefault(a[1].lower(),html.unescape(c[1]))
        t=re.sub(r'(?is)<(script|style|noscript|nav|header|footer|svg)\b.*?</\1>',' ',x);h1=re.search(r'(?is)<h1[^>]*>(.*?)</h1>',t);i=h1.start() if h1 else 0
        im=[urljoin(g,html.unescape(q)) for q in re.findall(r'(?:data-src|src|href|data-zoom-image|data-large_image)=["\']([^"\']+\.(?:jpe?g|png|webp)[^"\']*)',t[max(0,i-60000):i+60000])]
        s=lambda q:re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',q))).strip()
        O[u]=dict(g=g,ld=ld[:3],me=me,h1=s(h1[1]) if h1 else '',tx=s(re.sub(r'(?i)</(li|p|div|dt|dd|tr|h\d)>',' . ',t[i:i+30000]))[:2500],im=list(dict.fromkeys(im))[:14],ti=s((re.search(r'(?is)<title[^>]*>(.*?)</title>',x)or['',''])[1])[:140])
        if len(O)%10==0:json.dump(O,open(f,'w'),ensure_ascii=False)
        time.sleep(1.1)
    json.dump(O,open(f,'w'),ensure_ascii=False);print(b,len(O),'of',len(L),flush=True)
T=[threading.Thread(target=w,args=(b,*v),daemon=True) for b,v in F.items() if v[1]];[t.start() for t in T];[t.join(max(.1,LIM+25-(time.time()-t0))) for t in T];print('done')
