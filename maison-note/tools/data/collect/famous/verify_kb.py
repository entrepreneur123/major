# independent of the converter: every number and every plain word of a new item must stand on the page it was read from
import json,re,html,collections,random,sys
from urllib.parse import unquote as Q
PG={}
for b in 'van-cleef cartier rolex tudor brioni prada miu-miu bottega-veneta balenciaga alexander-mcqueen givenchy breitling hublot breguet'.split():
    for l in open(f'.work/lux/kr/{b}.jsonl'):
        x=json.loads(l);PG[Q(x['u'])]=x
F=[json.loads(l) for l in open('tools/data/catalog/kb.products.jsonl')]
PT=[json.loads(l) for l in open('tools/data/catalog/zzskb.patches.jsonl')];CUR={json.loads(l)['id']:json.loads(l) for l in open('.work/cur0.jsonl')}
R=collections.Counter();B=collections.defaultdict(list)
def chk(i,b,it,name):
    x=PG.get(Q(it.get('src') or ''))
    if not x:R[b,'no page']+=1;return
    ld=x['ld'];t=json.dumps(ld,ensure_ascii=False)+' '+x['x']+' '+x['h1']+' '+x['u']+' '+' '.join(x['og'].values());t=html.unescape(t).replace('\\"','"');d=re.sub(r'(?<=\d),(?=\d{3})','',re.sub(r'\b\d+(?:\.\d+)?E\d\b',lambda m:str(int(float(m[0]))),t));R[b,'seen']+=1
    p=it.get('fp')[0] if it.get('fp') else it.get('p')
    if p and not re.search(r'(?<!\d)'+re.escape(str(p))+r'(?:\.0+)?(?!\d)',d) and not re.search(r'(?<!\d)'+re.escape(f'{p:,}'),t):R[b,'price']+=1;B['price'].append((b,name,p,it['src'][-60:]))
    for k,v in (it.get('spec') or {}).items():
        if k in('고를 수 있는 크기',):continue
        for n in re.findall(r'\d+(?:\.\d+)?',v.replace(',','')):
            f=float(n);al={n,n.replace('.',','),f'{f*10:g}',f'{f/10:g}',f'{f:.1f}',f'{f:.2f}',str(int(f)) if f==int(f) else n,'0'+n.lstrip('0')}
            if k=='방수':al|={f'{f/10:g}'}
            if not any(re.search(r'(?<![\d,])'+re.escape(a)+r'(?!\d)',d) for a in al):R[b,'number '+k]+=1;B['number '+k].append((b,name,v,it['src'][-50:]));break
for x in F:chk(x['id'],x['b'],x,x['k'])
n1=len(F);
for z in PT:
    q=CUR.get(z['id'])
    if q and z['patch'].get('src'):chk(z['id'],q['b'],{'src':z['patch']['src'],'p':z['patch'].get('p'),'fp':z['patch'].get('fp'),'spec':{}},'(had) '+q['k'])
for k,v in sorted(R.items()):
    if k[1]!='seen':print(k,v)
print({b:n for (b,w),n in R.items() if w=='seen'})
random.seed(1)
for k,l in B.items():
    print('##',k,len(l));[print('   ',*z) for z in random.sample(l,min(7,len(l)))]
