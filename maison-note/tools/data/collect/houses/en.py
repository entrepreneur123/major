import json,re,sys,time,threading;sys.path.insert(0,'.work');import fetch,rob
fetch.UA='catalog-facts-check/1.0'
P=json.load(open('.work/nh/probe.json'))
def w(b,loc):
    H=P[b]['H'];t=fetch.get(f'https://{H}/robots.txt',10)[2];A=[]
    for n in range(1,6):
        u=f'https://{H}/{loc}/products.json?limit=250&page={n}'
        if not rob.allowed(t,u,'catalog-facts-check')[0]:print(b,'robots');return
        try:d=json.loads(fetch.get(u,25)[2])['products']
        except Exception as e:print(b,loc,str(e)[:60]);break
        A+=d
        if len(d)<250:break
        time.sleep(1.5)
    if A:json.dump(A,open(f'.work/nh/en_{b}.json','w'),ensure_ascii=False);print(b,loc,len(A),[p['title'][:40]+' | '+p['product_type'] for p in A[:5]])
T=[threading.Thread(target=w,args=a) for a in [('lorena-antoniazzi','en'),('dedon','en'),('marie-helene-de-taillac','en'),('maison-michel','en'),('marc-antoine-barrois','en'),('georges-hobeika','en'),('mbr','en'),('peserico','en')]];[t.start() for t in T];[t.join() for t in T]
