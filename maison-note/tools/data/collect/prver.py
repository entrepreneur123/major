# open the pages the prices are said to be on and look for the number next to its currency
import sys,json,re,html,time,threading,collections,urllib.parse,os,gzip
sys.path.insert(0,'.work');import fetch as F
f=sys.argv[1];L=[json.loads(l) for l in open(f'.work/pr/{f}.out.jsonl') if l.strip()]
by=collections.defaultdict(list)
for x in L:
    if x.get('p'):by[urllib.parse.urlparse(x['url']).netloc].append(x)
R={};t0=time.time();C={}
def num(v):
    v=float(v);s={f'{v:,.2f}',f'{v:.2f}'}
    if v==int(v):s|={f'{int(v):,}',str(int(v)),f'{int(v):,}'.replace(',','.'),f'{int(v):,}'.replace(',',' ')}
    if v>=1e4 and v%1e4==0:s|={f'{int(v/1e4):,}만',f'{int(v/1e4)}만'}
    if v>=1e4 and v%1e3==0:s|={f'{int(v//1e4)}만{int(v%1e4/1e3)}천',f'{int(v//1e4)}만 {int(v%1e4/1e3)}천',f'{int(v//1e4)}만{int(v%1e4)}'}
    return s
def w(h,X):
    rp=F.robots(h)
    if isinstance(rp,str) and '404' not in rp:
        for x in X:R[x['id']]='no robots '+rp[:30]
        return
    for x in X:
        if time.time()-t0>75:R[x['id']]='later';continue
        u=x['url']
        if not isinstance(rp,str) and not rp.can_fetch(F.UA,u):R[x['id']]='robots';continue
        try:
            if u not in C:s,g,t=F.get(u,20);C[u]=t;time.sleep(1.2)
            t=C[u];n=[m.group(0) for v in num(x['p']) for m in re.finditer(r'.{0,40}(?<![\d.,])'+re.escape(v)+r'(?![\d]|[.,]\d{3}).{0,25}',t)]
            R[x['id']]=('OK ' if n else 'NOT ')+(re.sub(r'\s+',' ',n[0]) if n else f'len {len(t)}')
        except Exception as e:
            R[x['id']]=str(e)[:40]
            if any(c in str(e) for c in('403','429')):
                for y in X:R.setdefault(y['id'],'blocked')
                return
T=[threading.Thread(target=w,args=a) for a in by.items()];[t.start() for t in T];[t.join() for t in T]
json.dump(R,open(f'.work/pr/{f}.ver.json','w'),ensure_ascii=False)
print(collections.Counter(v.split()[0] for v in R.values()))
for x in L:
    if x.get('p') and not R[x['id']].startswith('OK'):print(x['id'],x['p'],x['cur'],urllib.parse.urlparse(x['url']).netloc,'|',R[x['id']][:60],'|',x['quote'][:90])
