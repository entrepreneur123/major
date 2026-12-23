# every house whose own shop publishes its product list: its newest products and its own best seller corner (robots.txt respected, one request at a time a host)
import json,re,sys,time,os,threading,queue,urllib.error;sys.path.insert(0,'.work');import fetch,rob
fetch.UA='catalog-facts-check/1.0';H=json.load(open('.work/lux/shophosts.json'));Q=queue.Queue();T0=time.time();LIM=float(sys.argv[1]) if len(sys.argv)>1 else 280
for h in H:
    if not os.path.exists(f'.work/lux/shop/{h}.json'):Q.put(h)
BEST=re.compile(r'(?i)^(the-)?(best-?sellers?|bestselling|best-selling|most-loved|most-wanted|icons?|iconic|the-icons|our-icons|signatures?|best-of)(-[a-z0-9]+)?$')
def one(h):
    b='https://'+h;R={'b':H[h]};rb=''
    for pre in('','www.'):
        try:rb=fetch.get(f'https://{pre}{h}/robots.txt',10)[2];b=f'https://{pre}{h}';break
        except urllib.error.HTTPError as e:
            if e.code==404:b=f'https://{pre}{h}';break
        except Exception:continue
    def j(p):
        if not rob.allowed(rb,b+p,'catalog-facts-check')[0]:return None
        time.sleep(1.1);t=fetch.get(b+p,20)[2];return json.loads(t)
    try:
        R['new']=(j('/products.json?limit=250') or {}).get('products')
        c=(j('/collections.json?limit=250') or {}).get('collections') or [];R['cols']=[[x['handle'],x['title'],x.get('products_count')] for x in c]
        L=sorted([x for x in c if BEST.match(x['handle']) and 0<(x.get('products_count') or 0)<=120],key=lambda x:(0 if 'best' in x['handle'] else 1,-(x.get('products_count') or 0)))
        if L:R['best']=[L[0]['handle'],L[0]['title'],[p['handle'] for p in (j(f"/collections/{L[0]['handle']}/products.json?limit=120") or {}).get('products',[])]]
    except Exception as e:R['err']=str(e)[:80]
    json.dump(R,open(f'.work/lux/shop/{h}.json','w'),ensure_ascii=False)
def w():
    while time.time()-T0<LIM:
        try:h=Q.get_nowait()
        except queue.Empty:return
        try:one(h)
        except Exception as e:print(h,str(e)[:80],flush=True)
A=[threading.Thread(target=w) for _ in range(14)];[t.start() for t in A];[t.join() for t in A];print('END',Q.qsize(),flush=True)
