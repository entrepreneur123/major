# a spread of new item pages per big house -> .work/oh/pg/<brand>.json (same shape as nh/crawl.py)
import json,re,sys,time,threading,html,random,os;sys.path.insert(0,'.work');import fetch,rob
from urllib.parse import urlparse,urljoin
fetch.UA='catalog-facts-check/1.0';t0=time.time();LIM=float(sys.argv[1]);U=json.load(open('.work/oh/new.json'));os.makedirs('.work/oh/pg',exist_ok=True)
F=json.load(open(sys.argv[2]))
def pickn(b,rx,no,n):
    L=[u for u in U.get(b,[]) if re.search(rx,u) and not(no and re.search(no,u))];random.seed(11);random.shuffle(L)
    G={}
    for u in L:
        q=urlparse(u).path.rstrip('/').split('/');k=re.sub(r'[^a-z]+','-',re.sub(r'[a-z]*\d[a-z0-9]*','',q[-1].lower()));k=k if len(k)>7 else '/'.join(q[-3:]).lower()
        G.setdefault('-'.join(k.split('-')[:5]),u)
    # round robin over the collections / kinds so one line does not fill the list
    C={}
    for u in G.values():
        q=urlparse(u).path.strip('/').split('/');C.setdefault('/'.join(q[:-1]) if len(q)>3 else '-'.join(q[-1].split('-')[:2]),[]).append(u)
    R=[]
    while len(R)<n and any(C.values()):
        for k in list(C):
            if C[k] and len(R)<n:R.append(C[k].pop())
    return R
def w(b,rx,no,n):
    L=pickn(b,rx,no,n)
    if not L:print(b,'none');return
    h=urlparse(L[0]).netloc
    try:rb=fetch.get(f'https://{h}/robots.txt',10)[2]
    except Exception:rb=''
    m=re.search(r'(?i)crawl-delay:\s*(\d+)',rb);dl=min(8,max(1.2,float(m[1]) if m else 0))
    f=f'.work/oh/pg/{b}.json';O=json.load(open(f)) if os.path.exists(f) else {};bad=0
    for u in L:
        if u in O:continue
        if time.time()-t0>LIM:break
        if not rob.allowed(rb,u,'catalog-facts-check')[0]:continue
        try:_,g,x=fetch.get(u,20)
        except Exception as e:
            bad+=1
            if re.search('403|429',str(e)) or bad>5:print(b,'stop',str(e)[:60],len(O),flush=True);break
            time.sleep(1);continue
        ld=[]
        for y in fetch.ld(x):ld.append({k:y.get(k) for k in('@type','name','description','image','sku','category','material','color','offers','brand','hasVariant','productID','mpn')})
        me={}
        for m in re.finditer(r'<meta[^>]+>',x):
            a=re.search(r'(?:property|name)=["\']([^"\']+)',m[0]);c=re.search(r'content="([^"]*)"|content=\'([^\']*)\'',m[0])
            if a and c and a[1].lower() in('og:title','og:image','og:description','description','product:price:amount','product:price:currency'):me.setdefault(a[1].lower(),html.unescape(c[1] or c[2] or ''))
        t=re.sub(r'(?is)<(script|style|noscript|nav|header|footer|svg)\b.*?</\1>',' ',x);h1=re.search(r'(?is)<h1[^>]*>(.*?)</h1>',t);i=h1.start() if h1 else 0
        im=[urljoin(g,html.unescape(q)) for q in re.findall(r'(?:data-src|src|href|data-zoom-image|data-large_image)=["\']([^"\']+\.(?:jpe?g|png|webp)[^"\']*)',t[max(0,i-60000):i+60000])]
        s=lambda q:re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',q))).strip()
        O[u]=dict(g=g,ld=ld[:3],me=me,h1=s(h1[1]) if h1 else '',tx=s(re.sub(r'(?i)</(li|p|div|dt|dd|tr|h\d|span|td)>',' . ',t[i:i+40000]))[:3000],im=list(dict.fromkeys(im))[:14],ti=s((re.search(r'(?is)<title[^>]*>(.*?)</title>',x)or['',''])[1])[:140])
        if len(O)%10==0:json.dump(O,open(f,'w'),ensure_ascii=False)
        time.sleep(dl)
    json.dump(O,open(f,'w'),ensure_ascii=False);print(b,len(O),'of',len(L),'delay',dl,flush=True)
T=[threading.Thread(target=w,args=(b,*v),daemon=True) for b,v in F.items()];[t.start() for t in T];[t.join(max(.1,LIM+25-(time.time()-t0))) for t in T];print('done')
sys.stdout.flush();os._exit(0)
