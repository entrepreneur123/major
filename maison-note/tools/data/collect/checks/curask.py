'''one product file per shop: which currency are its prices in'''
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,glob,collections,urllib.request,concurrent.futures as cf,os,re
D=[json.loads(l) for l in open('.work/cur.jsonl')]
SP={}
for f in glob.glob('.work/sp/*.json')+glob.glob('.work/*/sp/*.json'):
    J=json.load(open(f))
    if isinstance(J,dict) and J.get('h'):
        for p in J.get('p') or []:SP[(J['h'],p['handle'])]=1
W={}
for x in D:
    if x.get('fp') and isinstance(x.get('src'),str) and '/products/' in x['src']:
        h=x['src'].split('/')[2];k=x['src'].split('/products/')[1].split('?')[0]
        if (h,k) in SP:W.setdefault(h,[]).append((k,x['fp'],x['b'],x['src']))
OUT=json.load(open('.work/curask.json')) if os.path.exists('.work/curask.json') else {}
def ask(h):
    k,fp,b,src=W[h][0]
    try:
        r=urllib.request.Request(src.split('?')[0]+'.json',headers={'User-Agent':'catalog-facts-check/1.0'})
        v=json.loads(urllib.request.urlopen(r,timeout=12).read())['product']['variants']
        return h,[b,fp,[(z.get('price'),z.get('price_currency')) for z in v[:3]],len(W[h])]
    except Exception as e:return h,[b,fp,str(e)[:60],len(W[h])]
T=[h for h in W if h not in OUT];print(len(W),'shops, to ask',len(T))
with cf.ThreadPoolExecutor(24) as ex:
    for h,r in ex.map(ask,T):OUT[h]=r
json.dump(OUT,open('.work/curask.json','w'))
c=collections.Counter()
for h,(b,fp,v,n) in sorted(OUT.items()):
    if isinstance(v,str):c['no answer']+=1;continue
    cs={z[1] for z in v}
    if None in cs:c['no currency field']+=1;continue
    if cs=={fp[1]}:c['agrees']+=1
    else:c['OTHER']+=1;print(b,h,'we:',fp,'shop:',v,'items',n)
print(c)
