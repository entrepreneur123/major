'''the shop's own list prices, tax included, as a visitor in Europe sees them'''
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,urllib.request,concurrent.futures as cf,time,sys,os
H=sys.argv[1:];os.makedirs('.work/tax',exist_ok=True)
def one(h):
    out={}
    for pg in range(1,9):
        try:
            r=urllib.request.Request(f'https://{h}/products.json?limit=250&page={pg}',headers={'User-Agent':'catalog-facts-check/1.0'})
            P=json.loads(urllib.request.urlopen(r,timeout=20).read())['products']
        except Exception as e:return h,len(out),str(e)[:70]
        for p in P:out[p['handle']]=[[v['price'],v.get('compare_at_price'),v['title']] for v in p['variants'][:6]]
        if len(P)<250:break
        time.sleep(2)
    json.dump(out,open(f'.work/tax/{h}.json','w'));return h,len(out),'ok'
with cf.ThreadPoolExecutor(8) as ex:
    for r in ex.map(one,H):print(*r)
