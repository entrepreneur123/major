# saved product pages -> plain facts per page (name, price, currency, stock, colour, material, texts, pictures)
import gzip,glob,json,re,html,os
from urllib.parse import urljoin
from multiprocessing import Pool
os.chdir('/home/user/major/maison-note')
def T(x):
    x=html.unescape(str(x or ''));x=html.unescape(x);x=re.sub(r'(?i)<br\s*/?>|</(p|li|div|h\d|dd|dt|tr|td)>',' ; ',x);x=re.sub(r'<[^>]+>',' ',x);return re.sub(r'\s+',' ',x.replace('\u200b','').replace('\xa0',' ')).strip()
def walk(o):
    if isinstance(o,dict):
        yield o
        for v in o.values():yield from walk(v)
    elif isinstance(o,list):
        for v in o:yield from walk(v)
def isP(o):
    t=o.get('@type');return t in('Product','ProductGroup','IndividualProduct','http://schema.org/Product') or isinstance(t,list) and 'Product' in t
def m1(p,h):
    m=re.search(p,h,re.S|re.I);return T(m[1]) if m else ''
def meta(h,n):
    return m1(r'<meta[^>]*(?:property|name)=["\']%s["\'][^>]*content="([^"]*)"'%re.escape(n),h) or m1(r'<meta[^>]*content="([^"]*)"[^>]*(?:property|name)=["\']%s["\']'%re.escape(n),h)
def offers(o):
    for x in walk(o.get('offers') or {}):
        p=x.get('price') or x.get('lowPrice') or (x.get('priceSpecification') or {}).get('price') if isinstance(x.get('priceSpecification') or {},dict) else x.get('price')
        c=x.get('priceCurrency') or ((x.get('priceSpecification') or {}).get('priceCurrency') if isinstance(x.get('priceSpecification') or {},dict) else None)
        if p not in(None,'',0,'0') and c:yield p,c,str(x.get('availability') or '')
def num(p):
    s=re.sub(r'[^\d.,]','',str(p))
    if re.fullmatch(r'\d{1,3}(,\d{3})+(\.\d+)?',s):s=s.replace(',','')
    elif re.fullmatch(r'\d{1,3}(\.\d{3})+(,\d+)?',s):s=s.replace('.','').replace(',','.')
    else:s=s.replace(',','.')
    try:return float(s)
    except:return None
def one(a):
    b,d=a;h=d['h'];r={'b':b,'u':d['u'],'g':d['g']}
    L=[]
    for x in re.findall(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>',h,re.S|re.I):
        x=x.strip()
        for y in (x,html.unescape(x)):
            try:L.append(json.loads(y,strict=False));break
            except Exception:pass
    P=[o for o in walk(L) if isP(o)]
    r['bc']=' > '.join(dict.fromkeys(T(y.get('name') or (y.get('item') or {}).get('name') if isinstance(y.get('item'),dict) else y.get('name')) for o in walk(L) if o.get('@type')=='BreadcrumbList' for y in (o.get('itemListElement') or []) if isinstance(y,dict)))[:300]
    if not r['bc']:
        q=re.search(r'(?is)<(?:nav|ol|ul|div)[^>]*(?:breadcrumb)[^>]*>(.{20,2500}?)</(?:nav|ol|ul)>',h);r['bc']=T(q[1])[:300] if q else ''
    r['og']=meta(h,'og:title');r['title']=m1(r'<title[^>]*>(.*?)</title>',h);r['h1']=m1(r'<h1[^>]*>(.*?)</h1>',h)
    r['desc']=(meta(h,'og:description') or meta(h,'description'))[:700]
    im=[]
    if P:
        o=P[0]
        if o.get('hasVariant') and not o.get('offers'):
            v=o['hasVariant'];v=v if isinstance(v,list) else [v]
            if v:o={**v[0],**{k:w for k,w in o.items() if w}}
        r['name']=T(o.get('name'));r['ldd']=T(o.get('description'))[:1500]
        c=o.get('color');r['color']=T(c if not isinstance(c,list) else ', '.join(map(str,c)));mt=o.get('material');r['mat']=T(mt if not isinstance(mt,list) else ', '.join(map(str,mt)));r['cat']=T(o.get('category') if isinstance(o.get('category'),str) else '');r['sku']=T(o.get('sku') or o.get('mpn') or '')
        for p,c,av in offers(o):
            r['p']=num(p);r['cur']=str(c).upper();r['av']=av.split('/')[-1];break
        for x in walk({'i':o.get('image')}):
            for v in x.values():
                for w in (v if isinstance(v,list) else [v]):
                    if isinstance(w,str) and re.match(r'(https?:)?//|/[^/]',w) and re.search(r'(?i)\.(jpe?g|png|webp|avif)|/image|media',w):im.append(urljoin(d['g'],w))
    if not r.get('p'):
        p=meta(h,'product:price:amount') or meta(h,'og:price:amount');c=meta(h,'product:price:currency') or meta(h,'og:price:currency')
        if p and c:r['p'],r['cur']=num(p),c.upper()
    o=meta(h,'og:image') or meta(h,'og:image:secure_url')
    if o:im.insert(0,urljoin(d['g'],o))
    q=re.search(r'<meta[^>]*itemprop=["\']og:image["\'][^>]*content=["\']([^"\']+)',h)
    if q and not o:im.insert(0,urljoin(d['g'],html.unescape(q[1])))
    pl=[html.unescape(z) for z in re.findall(r'<link[^>]*rel=["\']preload["\'][^>]*href=["\']([^"\']*/dw/image/v2/[^"\']+)["\'][^>]*as=["\']image|<link[^>]*rel=["\']preload["\'][^>]*as=["\']image["\'][^>]*href=["\']([^"\']*/dw/image/v2/[^"\']+)',h) for z in z if z]
    if pl and P and all('/dw/image/v2/' not in x for x in im):im=pl[:4]
    r['img']=[('https:'+x if x.startswith('//') else x).replace('http://','https://') for x in dict.fromkeys(im)][:8]
    r['lang']=m1(r'<html[^>]*\blang=["\']([^"\']+)',h)
    en=[u for l,u in re.findall(r'<link[^>]*hreflang=["\']([^"\']+)["\'][^>]*href=["\']([^"\']+)',h) if re.match(r'(?i)en(-us|-gb|$)',l)] or [u for u,l in re.findall(r'<link[^>]*href=["\']([^"\']+)["\'][^>]*hreflang=["\']([^"\']+)',h) if re.match(r'(?i)en(-us|-gb|$)',l)]
    r['en']=html.unescape(en[0]) if en else ''
    v=re.sub(r'(?s)<(script|style|noscript|svg|nav|footer|header)\b.*?</\1>',' ',h);v=T(v)
    # what stands beside the price: an older, higher price there is the list price
    if r.get('p'):
        i=int(r['p']);fr=round(r['p']-i,2);f=f'{i:,}';al=[f,f.replace(',','.'),f.replace(',',' '),f.replace(',',"'"),f.replace(',','’'),str(i)]
        al+=[i_+' . 00' for i_ in (str(i),f)]
        if fr:al=[a+q for a in al for q in('.%02d'%round(fr*100),',%02d'%round(fr*100))]
        nr=[]
        for a in dict.fromkeys(al):
            for m in re.finditer(r'(?<![\d.,])'+re.escape(a)+r'(?![\d])',v):
                nr.append(v[max(0,m.start()-90):m.end()+90])
                if len(nr)>=2:break
            if nr:break
        r['near']=nr
    # the lines around the words that carry facts
    W=r'(?i)(material|composition|소재|구성|원단|fabric|outer|lining|안감|겉감|leather|cotton|wool|cashmere|silk|사이즈|크기|dimension|width|height|높이|너비|가로|굽|heel|case|케이스|diameter|직경|지름|water|방수|movement|무브먼트|calib|칼리버|power reserve|made in|제조국|원산지|carat|캐럿|gold|골드|platinum|diamond|다이아몬드|\d ?ml\b|\d+ ?mm|\d+ ?cm)'
    sp=[];last=-999
    for m in re.finditer(W,v):
        if m.start()-last<170:continue
        last=m.start();sp.append(v[max(0,last-60):last+200])
        if len(sp)>=9:break
    r['txt']=' … '.join(sp)[:2000]
    return r
def job(f):
    b=f.split('/')[-1].split('.')[0];o=[]
    for l in gzip.open(f,'rt'):
        try:o.append(one((b,json.loads(l))))
        except Exception as e:print(b,repr(e)[:80])
    return o
if __name__=='__main__':
    with Pool() as p:R=[x for l in p.imap_unordered(job,sorted(glob.glob('.work/np/*.gz'),key=os.path.getsize,reverse=True)) for x in l]
    s=set();O=[]
    for x in R:
        if x['g'] in s:continue
        s.add(x['g']);O.append(x)
    json.dump(O,open('.work/raw2.json','w'),ensure_ascii=False);print(len(O))
