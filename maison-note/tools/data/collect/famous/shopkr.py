# which official shops (Shopify) have a Korean market of their own: /ko-kr/, /en-kr/ or /ko/ with won prices. One request at a time a shop -> .work/lux/shopkr.json
import sys,re,json,threading,time,collections,queue;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
H=collections.defaultdict(collections.Counter);P={}
for l in open('.work/cur.jsonl'):
    p=json.loads(l);m=re.match(r'https://([^/]+)/(?:[a-z-]{2,5}/)?(?:collections/[^/]+/)?products/([^/?#]+)',p.get('src') or '')
    if m:H[m[1]][p['b']]+=1;P.setdefault(m[1],[]).append((m[2],p.get('p'),p.get('fp')))
q=queue.Queue();[q.put(h) for h in sorted(H,key=lambda h:-sum(H[h].values()))];R={};T0=time.time();LIM=float(sys.argv[1])
def w():
    while time.time()-T0<LIM:
        try:h=q.get_nowait()
        except queue.Empty:return
        r=None;base=None
        for pre in('','ko-kr/','en-kr/','kr/','ko/'):
            if time.time()-T0>LIM:break
            try:
                s,go,t=fetch.get(f'https://{h}/{pre}products.json?limit=3',12);d=json.loads(t)['products'] if t[:1]=='{' else None
                if d:
                    a=[(x['handle'],x['title'][:40],float(x['variants'][0]['price'])) for x in d]
                    if pre=='':base=a;continue
                    r=(pre,a);b0=dict((x[0],x[2]) for x in base or []);rt=[y[2]/b0[y[0]] for y in a if b0.get(y[0])]
                    if rt and max(rt)>50:break
                    if re.search('[가-힣]',str(a)):break
                    if not rt and max(y[2] for y in a)>=30000:break
                    r=None
                elif pre=='':base=None
            except Exception as e:
                if re.search('403|429',str(e)):r=('X',str(e)[:30]);break
                if pre=='' and 'timed' in str(e):break
            time.sleep(.6)
        R[h]=dict(b=dict(H[h]),r=r,base=base)
T=[threading.Thread(target=w,daemon=True) for _ in range(24)];[t.start() for t in T];[t.join(max(1,LIM+8-(time.time()-T0))) for t in T]
try:O=json.load(open('.work/lux/shopkr.json'))
except Exception:O={}
O.update(R);json.dump(O,open('.work/lux/shopkr.json','w'),ensure_ascii=False);print(len(H),'shops',len(R),'asked;',q.qsize(),'left')
K=[(sum(v['b'].values()),h,v['r']) for h,v in O.items() if v['r'] and v['r'][0]!='X'];print(len(K),sum(k[0] for k in K));[print(n,h,r[0],r[1][0]) for n,h,r in sorted(K,reverse=True)[:70]]
