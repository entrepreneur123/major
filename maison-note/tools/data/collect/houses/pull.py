import json,re,sys,time,threading;sys.path.insert(0,'.work');import fetch,rob
fetch.UA='catalog-facts-check/1.0'
P=json.load(open('.work/nh/probe.json'));W=sys.argv[1].split(',');O={}
def w(b):
    H=P[b]['H'];t=fetch.get(f'https://{H}/robots.txt',10)[2];A=json.load(open(f'.work/nh/{b}.json'))
    for n in range(2,6):
        if len(A)<250*(n-1):break
        u=f'https://{H}/products.json?limit=250&page={n}'
        if not rob.allowed(t,u,'catalog-facts-check')[0]:break
        time.sleep(1.5)
        try:d=json.loads(fetch.get(u,25)[2])['products']
        except Exception as e:print(b,e);break
        A+=d
    json.dump({'h':H,'robots':t[:200000],'p':A,'cur':P[b]['cur']},open(f'.work/nh/sp/{b}@{H}.json','w'),ensure_ascii=False);O[b]=len(A)
T=[threading.Thread(target=w,args=(b,)) for b in W];[t.start() for t in T];[t.join() for t in T];print(O)
