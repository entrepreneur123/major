# list prices from the data the Korean pages load by themselves -> {brand: {ref: won}} ; also used by lux/kr_conv.py
import json,re,os
nr=lambda t:re.sub(r'[^A-Z0-9]','',(t or '').upper())
def rich():
    R={}
    for b in('audemars-piguet','vacheron-constantin','panerai','montblanc'):
        d=R[b]={};f=f'.work/probe/price_{b}.jsonl'
        if not os.path.exists(f):continue
        for l in open(f):
            x=json.loads(l);j=x['j']
            if b=='audemars-piguet':
                p=j.get('price') or {}
                if p.get('currency')=='KRW' and p.get('amount'):d[nr(x['c'])]=int(p['amount'])
            else:
                for v in (j.values() if isinstance(j,dict) else []):
                    if isinstance(v,dict) and v.get('price') and '₩' in (v.get('formattedPrice') or ''):
                        a=int(float(v['price']))
                        if a>0:d[nr(x['c'])]=a;break
    d=R['chaumet']={}
    for l in open('.work/probe/chaumet_kr.jsonl'):
        x=json.loads(l);m=re.search(r'-([a-z]?\d[0-9a-z]{4,6})$',x['u'].split('/')[-1])
        if m and x.get('pm'):d[nr(m[1])]=x['pm']//100
    return R
if __name__=='__main__':
    R=rich();print({b:(len(v),min(v.values(),default=0),max(v.values(),default=0)) for b,v in R.items()})
