# the page's visible list price for an item: the former price where the page shows a reduced one -> {id:[list price, how]}
import re,gzip,os,json,collections,sys
MK=re.compile(r'(?i)(reduced from|strike-?through|original[ _-]?price|"old"|price-old|m-old|"oldPrice"|regular price|price--full|prices__full|compare_?at|<del\b|<s\b|full_price|was_?price|price-standard|list-?price|"listPrice"|crossed|prix barr|_was\b|price-was|initial-?price)')
NUM=re.compile(r'(?<![\d.,])(\d{1,3}(?:[,. ’\u00a0\u202f]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,4})?)(?![\d])')
def num(s):
    s=re.sub(r'[ ’\u00a0\u202f]','',s)
    if re.fullmatch(r'\d{1,3}(,\d{3})+(\.\d+)?',s):s=s.replace(',','')
    elif re.fullmatch(r'\d{1,3}(\.\d{3})+(,\d+)?',s):s=s.replace('.','').replace(',','.')
    else:s=s.replace(',','.')
    try:return float(s)
    except ValueError:return 0
NICE=[d/100 for d in range(10,75,5)]
def forms(q):
    s=f'{q:,.0f}' if q%1<.005 else f'{q:,.2f}';return {s,s.replace(',','.'),s.replace(',',' '),s.replace(',','\u202f'),s.replace(',','\u00a0'),s.replace(',',''),s.replace(',','’'),str(int(round(q)))}
def look(x,q):
    F=collections.Counter();Q=re.compile('|'.join(r'(?<![\d.,])'+re.escape(a)+r'(?!\d)' for a in forms(q)))
    for m in MK.finditer(x):
        if not Q.search(x[max(0,m.start()-500):m.end()+700]):continue
        for n in NUM.finditer(x[m.end():m.end()+170]):
            v=num(n[1])
            if q*1.04<v<=q*3.6 and any(abs(v*(1-d)-q)<=max(1.01,.006*q) for d in NICE):F[v]+=1
    if F:return [F.most_common(1)[0][0],'former']
    V=collections.Counter()
    for r in(r'(?:product|og):price:amount["\'][^>]*?content=["\']([\d.,]+)',r'content=["\']([\d.,]+)["\'][^>]*?(?:product|og):price:amount',r'itemprop=["\']price["\'][^>]*?content=["\']([\d.,]+)',r'class=["\']value["\'][^>]*?content=["\']([\d.,]+)'):
        for m in re.finditer(r,x):V[num(m[1])]+=1
    V.pop(0,None);same=[v for v in V if abs(v-q)<=.012*q]
    t=re.sub(r'(?s)<script.*?</script>|<style.*?</style>','',x)
    s=f'{q:,.0f}' if q%1<.005 else f'{q:,.2f}';al=[s,s.replace(',','.'),s.replace(',',' '),s.replace(',','\u202f'),s.replace(',','\u00a0'),s.replace(',',''),s.replace(',','’')]
    vis=any(re.search(r'(?<![\d.,])'+re.escape(a)+r'(?!\d)',t) for a in al)
    if V and not same and not vis:return [None,'other visible '+str(list(V)[:3])]
    return [q,'visible' if vis else 'meta' if same else 'data only']
def one(a):
    i,q,f=a;v,h=look(gzip.open(f,'rt').read()[:3_000_000],q);return i,[v,h,q]
if __name__=='__main__':
    from multiprocessing import Pool
    J=[]
    for l in json.load(open('.work/icprice_log.json')):
        q=l[2] if l[0]=='new' else l[3];f=f'.work/icpg/{l[1]}.gz'
        if l[0] in('new','changed') and os.path.exists(f):J.append((l[1],q,f))
    with Pool(4) as p:R=dict(p.imap_unordered(one,J,8))
    json.dump(R,open('.work/icvis.json','w'));print(len(R),collections.Counter(v[1].split(' ')[0] for v in R.values()))
