'''list prices put right: tax the shop leaves off for visitors from abroad, and currency labels that did not match the shop'''
import json,glob,collections,os
X={}
for f in glob.glob('tools/data/catalog/*.products.jsonl'):
    for l in open(f):
        if l.strip():x=json.loads(l);X[x['id']]=x
for f in sorted(glob.glob('tools/data/catalog/*.patches.jsonl')):
    if 'zzzprice' in f:continue
    for l in open(f):
        if l.strip():
            p=json.loads(l)
            if p['id'] in X:X[p['id']].update({k:v for k,v in p['patch'].items() if k in('p','fp','pSrc','pAt','src')})
RATE={'USD':4000/3,'EUR':1428.571,'GBP':1703.582,'INR':14.428};NAME={'USD':'미국','EUR':'유럽','GBP':'영국','INR':'인도'}
T={f[:-5]:json.load(open('.work/tax/'+f)) for f in os.listdir('.work/tax')}
n=collections.Counter();out=[]
def put(x,v,cur,why):
    v=round(v,2);v=int(v) if v==int(v) else v
    if [v,cur]==x.get('fp'):return
    w=round(v*RATE[cur]/1000)*1000 if v*RATE[cur]>=20000 else round(v*RATE[cur]/100)*100
    out.append({'id':x['id'],'patch':{'p':w,'fp':[v,cur],'pSrc':f'브랜드 공식 온라인 스토어의 {NAME[cur]} 가격'}});n[x['b']+' '+why]+=1
def shop(x,k):
    '''our item in the shop's list: the variant whose price stands nearest to ours times k'''
    h=x['src'].split('/')[2];v=T.get(h,{}).get(x['src'].split('/products/')[1].split('?')[0].split('#')[0])
    if not v:return None
    P=[max(float(a),float(b or 0)) for a,b,_ in v if float(a)>0]
    return min(P,key=lambda q:abs(q/x['fp'][0]-k)) if P else None
for x in X.values():
    b,fp=x['b'],x.get('fp');s=str(x.get('src'))
    if not fp:continue
    c=fp[1]
    if b in('asprey','geoffrey-parker') and c=='GBP':
        if b=='asprey':
            q=shop(x,1) if '/products/' in s else None
            if q and abs(q/fp[0]-1)>.05:continue
        v=fp[0]*1.2;assert abs(v-round(v))<.02,(x['id'],fp);put(x,round(v),'GBP','tax')
    elif '/products/' in s and b in('lock-co','garrick') and c=='GBP':
        q=shop(x,1.2)
        if q and abs(q/fp[0]-1.2)<.01:put(x,q,'GBP','tax')
        else:n[b+' no match']+=1
    elif '/products/' in s and (b,c) in {('lorenzi-milano','EUR'):1,('augarten','EUR'):1,('debauve-gallais','EUR'):1,('rahul-mishra','INR'):1}:
        q=shop(x,{'lorenzi-milano':1.22,'augarten':.8,'debauve-gallais':.91,'rahul-mishra':.95}[b])
        if q and .75<q/fp[0]<1.3:put(x,q,c,'now')
        else:n[b+' no match']+=1
    elif '/products/' in s and (b,c) in {('erdem','GBP'),('globe-trotter','GBP'),('roja','GBP')}:
        q=shop(x,{'erdem':.63,'globe-trotter':.71,'roja':.76}[b])
        if q and .5<q/fp[0]<.85:put(x,q,'GBP','dollar figure')
        elif b=='erdem' and not q:put(x,fp[0],'USD','dollar figure, no longer sold') # every one of this shop that could be checked carried the dollar figure
        else:n[b+' no match']+=1
    elif b=='cutler-and-gross' and c=='EUR':
        q=shop(x,.95)
        if q:put(x,q,'GBP','now')
    elif b=='oliver-peoples' and c=='CAD':
        q=shop(x,.8)
        if q and .65<q/fp[0]<.9:put(x,q,'USD','own market')
        else:n[b+' no match']+=1
    elif b=='royal-copenhagen' and c=='USD' and 'www.royalcopenhagen.com/products' in s:
        if shop(x,1)==fp[0]:put(x,fp[0],'EUR','label')
        else:n[b+' no match']+=1
    elif b=='royal-copenhagen' and c=='USD' and '//royalcopenhagen.com/products' in s and shop(x,.89)==429:put(x,429,'EUR','now')
    elif b=='la-prairie' and c=='CHF' and 'www.laprairie.com/products' in s:
        if shop(x,1)==fp[0]:put(x,fp[0],'USD','label')
    elif b=='wedgwood' and c=='GBP' and fp[0]==60 and shop(x,1.17)==70:put(x,70,'GBP','now')
open('tools/data/catalog/zzzprice.patches.jsonl','w').write(''.join(json.dumps(o,ensure_ascii=False)+'\n' for o in out))
print(len(out),dict(n));[print(X[o['id']]['n'][:40],X[o['id']]['fp'],X[o['id']]['p'],o['patch']['fp'],o['patch']['p']) for o in out[::23]]
