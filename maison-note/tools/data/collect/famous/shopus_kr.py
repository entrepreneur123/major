# the Korean price of the same shops where they have one (?country=KR) -> .work/lux/shopus_kr/<host>.json {handle: [[price, was], ...]}
import sys,re,json,threading,time,os,queue,glob,statistics;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();os.makedirs('.work/lux/shopus_kr',exist_ok=True)
FX={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1500,'DKK':190}
q=queue.Queue();[q.put(f) for f in sorted(glob.glob('.work/lux/shopus/*.jsonl'))]
def w():
    while time.time()-T0<LIM:
        try:f=q.get_nowait()
        except queue.Empty:return
        h=os.path.basename(f)[:-6];o=f'.work/lux/shopus_kr/{h}.json'
        if os.path.exists(o):continue
        L=[json.loads(l) for l in open(f)];B={x['handle']:float(x['v'][0][1] or 0) for x in L if x['v']};cur=L[0].get('cur') or 'USD';R={};n=1;say=''
        while time.time()-T0<LIM and n<30:
            try:d=json.loads(fetch.get(f'https://{h}/products.json?limit=250&page={n}&country=KR',30)[2])['products']
            except Exception as e:say=str(e)[:40];break
            if not d:break
            for x in d:R[x['handle']]=[[v['price'],v.get('compare_at_price')] for v in x['variants'][:24]]
            if n==1:
                r=[float(R[k][0][0])/B[k] for k in R if B.get(k) and R[k]];m=statistics.median(r) if r else 0
                if not(.6*FX.get(cur,1333)<=m<=2.2*FX.get(cur,1333)):say=f'no won ({m:.2f})';R={};break
                say=f'won x{m:.0f}'
            n+=1;time.sleep(1.1)
        json.dump(R,open(o,'w'));print(h,cur,len(L),len(R),say,flush=True)
T=[threading.Thread(target=w,daemon=True) for _ in range(20)];[t.start() for t in T];[t.join(max(1,LIM+20-(time.time()-T0))) for t in T];print('END',q.qsize(),flush=True)
