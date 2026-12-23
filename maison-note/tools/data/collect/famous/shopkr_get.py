# the whole public product list of the shops with a Korean market (shopkr.py) -> .work/lux/shopkr/<host>.jsonl
import sys,re,json,threading,time,os;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
S=json.load(open('.work/lux/shopkr.json'));LIM=float(sys.argv[1]);T0=time.time();os.makedirs('.work/lux/shopkr',exist_ok=True)
K=[(h,v['r'][0],v['b']) for h,v in S.items() if v['r'] and v['r'][0]!='X' and h not in('www.chaumet.com','fritzhansen.com','www.fritzhansen.com','lemaire.fr','barrie.com','www.pomellato.com','patou.com')]
def w(h,pre,b):
    f=f'.work/lux/shopkr/{h}.jsonl'
    if os.path.exists(f) and os.path.getsize(f)>100:return
    try:rb=fetch.get(f'https://{h}/robots.txt',12)[2]
    except Exception:rb=''
    if rb and not rob.allowed(rb,f'https://{h}/{pre}products.json','catalog-facts-check')[0]:print(h,'not allowed',flush=True);return
    o=[];n=1
    while time.time()-T0<LIM and n<40:
        try:d=json.loads(fetch.get(f'https://{h}/{pre}products.json?limit=250&page={n}',30)[2])['products']
        except Exception as e:print(h,n,str(e)[:40],flush=True);break
        if not d:break
        for x in d:
            V=x['variants'];o.append(dict(h=h,pre=pre,handle=x['handle'],t=x['title'],ty=x.get('product_type'),tags=x['tags'][:40],body=x.get('body_html') or '',pub=x.get('published_at'),opt=[(z['name'],z['values'][:30]) for z in x.get('options') or []],v=[(z['title'],z['price'],z.get('compare_at_price'),z.get('sku'),z.get('available')) for z in V[:24]],im=[i['src'] for i in x['images'][:8]]))
        n+=1;time.sleep(1)
    open(f,'w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in o));print(h,pre,len(o),b,flush=True)
T=[threading.Thread(target=w,args=k,daemon=True) for k in K];[t.start() for t in T];[t.join(max(1,LIM+20-(time.time()-T0))) for t in T];print('END')
