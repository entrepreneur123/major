# prices of the items without one, read from the page's own product data (no browser needed); one page at a time a site
import json,re,sys,time,threading,os,html,urllib.parse,random;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
J=json.load(open(sys.argv[1]));OUT=sys.argv[2];LIM=float(sys.argv[3]);T0=time.time();L=threading.Lock();D={json.loads(l)['u'] for l in open(OUT)} if os.path.exists(OUT) else set();o=open(OUT,'a')
def w(k,U):
    h=k.split('|')[1];rb=fetch.robots(h);bad=0
    for u in U:
        if u in D or time.time()-T0>LIM:continue
        if not isinstance(rb,str) and not rb.can_fetch(fetch.UA,u):continue
        try:
            st,fu,t=fetch.get(urllib.parse.quote(u,safe=":/?&=%,;+@!$'()*~#-._"),15);ld=[]
            for x in fetch.ld(t):
                of=x.get('offers');of=of if isinstance(of,list) else [of] if of else [];v=x.get('hasVariant') or [];v=v if isinstance(v,list) else [v]
                for y in v:
                    q=y.get('offers') if isinstance(y,dict) else None;of+=q if isinstance(q,list) else [q] if q else []
                ld.append(dict(n=x.get('name'),sku=x.get('sku'),of=[{a:b for a,b in q.items() if a in('price','lowPrice','highPrice','priceCurrency','sku','availability','priceSpecification')} for q in of if isinstance(q,dict)][:12],mat=x.get('material') if isinstance(x.get('material'),str) else None,col=x.get('color') if isinstance(x.get('color'),str) else None))
            og=dict(re.findall(r'<meta[^>]+(?:property|name|itemprop)="((?:og:|product:)?price[^"]*|og:title)"[^>]+content="([^"]*)"',t));h1=re.search(r'(?s)<h1[^>]*>(.*?)</h1>',t);h1=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',h1[1]))).strip()[:120] if h1 else ''
            x=re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t);x=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',x)));i=x.find(h1) if h1 else -1
            sp=re.findall(r'"compare_at_price":\s*("?[\d.]+"?|null)',t)[:3]
            with L:o.write(json.dumps(dict(k=k,u=u,f=fu,h=h1,og=og,ld=ld[:3],cp=sp,near=x[i:i+900] if i>=0 else x[:200],ti=html.unescape((re.search(r'(?s)<title[^>]*>(.*?)</title>',t) or [0,''])[1]).strip()[:140]),ensure_ascii=False)+'\n');o.flush()
            bad=0
        except Exception as e:
            bad+=1
            if re.search('403|429',str(e)) or bad>5:print(k,'stop',str(e)[:40],flush=True);return
        time.sleep(random.uniform(1,1.5))
    print(k,'END',flush=True)
T=[threading.Thread(target=w,args=(k,U)) for k,U in J.items()];[t.start() for t in T];[t.join() for t in T];print('ALL')
