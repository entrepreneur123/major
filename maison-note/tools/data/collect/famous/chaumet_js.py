# Chaumet's Korean product data (public product json of the shop): Korean name, won price, pictures; one at a time
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,time,urllib.request,os
L=sorted({l.strip().split('?')[0] for l in open('.work/lux/map/chaumet.txt') if '/ko-kr/products/' in l});F='.work/probe/chaumet_kr.jsonl'
D={json.loads(l)['u'] for l in open(F)} if os.path.exists(F) else set();o=open(F,'a');bad=0
for u in L:
    if u in D:continue
    try:
        r=urllib.request.Request(u+'.js',headers={'User-Agent':'catalog-facts-check/1.0','Accept':'application/json,*/*;q=0.8','Accept-Language':'ko-KR,ko;q=0.9'});j=json.loads(urllib.request.urlopen(r,timeout=15).read());bad=0
        o.write(json.dumps(dict(u=u,t=j.get('title'),d=j.get('description'),ty=j.get('type'),p=j.get('price'),pm=j.get('price_min'),px=j.get('price_max'),cp=j.get('compare_at_price'),av=j.get('available'),op=j.get('options'),v=[dict(t=v.get('title'),p=v.get('price'),s=v.get('sku'),a=v.get('available')) for v in j.get('variants') or []][:12],im=j.get('images')),ensure_ascii=False)+'\n');o.flush()
    except Exception as e:
        print(u,str(e)[:60],flush=True);bad+=1
        if '429' in str(e) or '403' in str(e) or bad>4:print('stop',flush=True);break
    time.sleep(1.2)
print('END',flush=True)
