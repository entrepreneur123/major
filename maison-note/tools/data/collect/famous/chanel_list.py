import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import sys,json,urllib.request,gzip,time,re,os;sys.path.insert(0,'.work/lux')
from chl import grid
B='https://www.chanel.com';D='.work/lux/';out=open(D+'chl.jsonl','a')
done={json.loads(l)['from'] for l in open(D+'chl.jsonl')} if os.path.getsize(D+'chl.jsonl') else set()
Q=[l.strip() for l in open(D+'seeds.txt') if l.strip()];seen=set(Q);bad=0
while Q:
    p=Q.pop(0)
    if p in done:continue
    try:
        r=urllib.request.Request(B+p,headers={'User-Agent':'catalog-facts-check/1.0','Accept':'text/html','Accept-Language':'ko-KR,ko;q=0.9','Accept-Encoding':'gzip'})
        with urllib.request.urlopen(r,timeout=30) as f:
            b=f.read();b=gzip.decompress(b) if f.headers.get('Content-Encoding')=='gzip' else b
        y=grid(b.decode('utf-8','replace'));n=0
        if y:
            for G in y['products']:
                for e in G.get('elements') or []:
                    out.write(json.dumps({'from':p,'grp':G.get('groupingLabel'),'e':e},ensure_ascii=False)+'\n');n+=1
            for z in y['list']:
                z=z.replace(B,'');z=z if z.endswith('/') else z+'/'
                if z not in seen and '/page-' in z:seen.add(z);Q.insert(0,z)
            out.flush()
        print(p,n,(y or {}).get('page'),flush=True);bad=0
    except Exception as e:
        print(p,'ERR',str(e)[:80],flush=True);bad+=1
        if bad>3:break
        time.sleep(20 if '403' in str(e) or '429' in str(e) else 2)
    time.sleep(.6)
print('END',flush=True)
