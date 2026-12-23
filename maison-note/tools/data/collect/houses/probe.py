import json,re,sys,threading,urllib.error;sys.path.insert(0,'.work');import fetch,rob
fetch.UA='catalog-facts-check/1.0'
L=[l.strip().split('|') for l in open(sys.argv[1]) if '|' in l and not l.strip().endswith('|x')];O={};k=threading.Lock();S=threading.Semaphore(50)
def w(b,h):
    with S:
        r={}
        try:t=fetch.get(f'https://{h}/robots.txt',10)[2]
        except Exception as e:
            if '404' not in str(e):
                r['e']='robots '+str(e)[:70]
                with k:O[b]=r
                return
            t=''
        r['sm']=re.findall(r'(?im)^sitemap:\s*(\S+)',t)[:4];r['all']=rob.allowed(t,f'https://{h}/products/x','catalog-facts-check')[0]
        try:
            s,g,x=fetch.get(f'https://{h}/',12);r['g']=g;r['shop']=bool(re.search(r'cdn\.shopify|/cdn/shop/',x));r['woo']='woocommerce' in x;r['len']=len(x);r['t']=(re.search(r'<title[^>]*>(.*?)</title>',x,re.S)or['',''])[1].strip()[:60]
            r['cur']=(re.search(r'Shopify\.currency\s*=\s*\{"active":"([A-Z]{3})',x)or['',''])[1]
        except Exception as e:r['e']='home '+str(e)[:70]
        if r.get('shop'):
            from urllib.parse import urlparse
            H=urlparse(r['g']).netloc;u=f'https://{H}/products.json?limit=250'
            if rob.allowed(t,u,'catalog-facts-check')[0]:
                try:d=json.loads(fetch.get(u,25)[2])['products'];r['n']=len(d);r['H']=H;json.dump(d,open(f'.work/nh/{b}.json','w'),ensure_ascii=False)
                except Exception as e:r['pj']=str(e)[:50]
            else:r['pj']='robots'
        with k:O[b]=r
T=[threading.Thread(target=w,args=a,daemon=True) for a in L]
[t.start() for t in T];[t.join(50) for t in T]
json.dump(O,open(sys.argv[2],'w'),ensure_ascii=False,indent=0)
for b,r in sorted(O.items(),key=lambda z:(-z[1].get('n',0),z[1].get('e',''))):print(b,r.get('n',''),r.get('cur',''),r.get('pj',''),'shop' if r.get('shop') else 'woo' if r.get('woo') else '-',r.get('e',''),len(r.get('sm',[])),(r.get('t')or'').replace('\n',' ')[:45])
