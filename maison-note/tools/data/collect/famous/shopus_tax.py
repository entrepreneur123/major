# two shops show visitors from abroad the price without the British or Austrian tax (every figure is round only once 20 % is put back on): the list price is the one with it. Run once a file (the mark "tax" says it is done)
import json,os
for h,t in(('www.asprey.com',1.2),('augarten.com',1.2)):
    f=f'.work/lux/shopus/{h}.jsonl'
    if not os.path.exists(f):continue
    L=[json.loads(l) for l in open(f)]
    if L and L[0].get('tax'):continue
    for x in L:
        x['tax']=t;x['v']=[(a[0],f'{round(float(a[1] or 0)*t*2)/2:g}',(f'{round(float(a[2])*t*2)/2:g}' if a[2] else a[2]),*a[3:]) for a in x['v']]
    open(f,'w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in L));print(h,len(L),L[0]['v'][0][:3])
