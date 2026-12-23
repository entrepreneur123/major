# is the price on the page a reduced one? the page is read once more and searched for a former price
import gzip,os,json,re,sys,time,threading,collections;sys.path.insert(0,'.work');import fetch,rob
from urllib.parse import urlparse
fetch.UA='catalog-facts-check/1.0';t0=time.time();LIM=float(sys.argv[1]);F='.work/icsale.json'
try:R=json.load(open(F))
except Exception:R={}
A={x['id']:x for x in map(json.loads,open('.work/cur.jsonl'))};H=collections.defaultdict(list)
for l in json.load(open('.work/icprice_log.json')):
    if l[0] in('new','changed') and l[1] not in R:
        H[urlparse(A[l[1]]['src']).netloc].append((l[1],l[2] if l[0]=='new' else l[3]))
KEY=re.compile(r'(?i)(?:list|was|original|full|regular|standard|compare_?at|strike(?:through)?|crossed|before|initial|msrp|previous)[_-]?(?:price|amount|value|retail)?[\w-]{0,14}["\']?\s{0,2}[:=>]\s{0,2}(?:\{[^{}]{0,80}?["\'](?:value|amount|centAmount|decimalPrice)["\']:\s{0,2})?["\']?\s{0,2}(?:US)?[$€£₩]?\s{0,2}(\d[\d.,]{0,12})')
WORD=re.compile(r'(?i)(-\s?\d{2}\s?%|\d{2}\s?% off|\bon sale\b|markdown|"isOnSale"\s*:\s*true|"on_?sale"\s*:\s*true|\bwas\b [$€£]|sale-price|price--sale|discountPercentage"\s*:\s*"?[1-9])')
def num(s):
    s=s.strip('.,')
    if re.fullmatch(r'\d{1,3}(,\d{3})+(\.\d+)?',s):s=s.replace(',','')
    elif re.fullmatch(r'\d{1,3}(\.\d{3})+(,\d+)?',s):s=s.replace('.','').replace(',','.')
    else:s=s.replace(',','.')
    try:return float(s)
    except ValueError:return 0
k=threading.Lock()
def w(h,L):
    for i,q in L:
        if time.time()-t0>LIM:return
        try:x=fetch.get(A[i]['src'],20)[2]
        except Exception as e:
            with k:R[i]=['e',str(e)[:40]]
            if re.search('403|429',str(e)):return
            continue
        os.makedirs('.work/icpg',exist_ok=True);gzip.open(f'.work/icpg/{i}.gz','wt').write(x);x=x[:3_000_000]
        up=sorted({n for m in KEY.finditer(x) for n in [num(m[1])] for n in [n,n/100] if q*1.04<n<=q*3.4})
        with k:R[i]=['sale?' if up or WORD.search(x) else 'plain',q,up[:6],[m[0][:30] for m in WORD.finditer(x)][:3]]
        time.sleep(1.1)
T=[threading.Thread(target=w,args=a,daemon=True) for a in H.items()];print(sum(map(len,H.values())),len(H),flush=True)
[t.start() for t in T]
while any(t.is_alive() for t in T) and time.time()-t0<LIM+20:
    time.sleep(3)
    with k:json.dump(R,open(F,'w'))
print(len(R),collections.Counter(v[0] for v in R.values()))
