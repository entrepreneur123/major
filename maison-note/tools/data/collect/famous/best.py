# the products of each house's own best seller corner, whole records this time -> .work/lux/bestp/<host>.json
import json,glob,re,os,sys,time,threading,queue;sys.path.insert(0,'.work');import fetch
fetch.UA='catalog-facts-check/1.0';os.makedirs('.work/lux/bestp',exist_ok=True);Q=queue.Queue()
for f in glob.glob('.work/lux/shop/*.json'):
    h=f.split('/')[-1][:-5];x=json.load(open(f));b=x.get('best')
    if b and 'best' in b[0] and not re.search(r'best-of|vip|gifts?$',b[0]) and not re.search(r'(?i)off|edit$|incontour',b[1]) and b[2] and not os.path.exists(f'.work/lux/bestp/{h}.json'):Q.put((h,b))
print(Q.qsize())
def w():
    while 1:
        try:h,b=Q.get_nowait()
        except queue.Empty:return
        for pre in('','www.'):
            try:
                P=json.loads(fetch.get(f'https://{pre}{h}/collections/{b[0]}/products.json?limit=120',20)[2])['products']
                if P:json.dump({'c':b[:2],'p':P},open(f'.work/lux/bestp/{h}.json','w'),ensure_ascii=False);break
            except Exception as e:err=str(e)[:60]
            time.sleep(1)
A=[threading.Thread(target=w) for _ in range(12)];[t.start() for t in A];[t.join() for t in A];print(len(glob.glob('.work/lux/bestp/*')))
