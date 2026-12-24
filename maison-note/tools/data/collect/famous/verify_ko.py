# every item of ko.products.jsonl and every price of zzsko.patches.jsonl against the saved page of the house: price, numbers of the facts, words of the name
import json,re,glob,collections,html
from urllib.parse import unquote as Q
norm=lambda u:Q(u).split('?')[0].rstrip('/').lower()
R={}
for f in glob.glob('.work/lux/kr/*.jsonl'):
    b=f.split('/')[-1][:-6]
    for l in open(f):x=json.loads(l);R[norm(x['u'])]=(b,x)
P=[json.loads(l) for l in open('tools/data/catalog/ko.products.jsonl')]
bad=collections.Counter();ex=collections.defaultdict(list);per=collections.defaultdict(collections.Counter)
def note(w,b,*a):
    bad[w]+=1;per[w][b]+=1
    if len(ex[w])<14:ex[w].append((b,)+a)
def text(x):return html.unescape(json.dumps(x['ld'],ensure_ascii=False)+' '+x['x']+' '+' '.join(x['og'].values())+' '+Q(x['u'])+' '+x['h1']+' '.join(x['bc'])).replace('\xa0',' ')
import sys;sys.path.insert(0,'.work/probe');import richmap;RICH=richmap.rich()
CH={}
try:
    for l in open('.work/lux/chaumet_js.jsonl'):y=json.loads(l);CH[str(y.get('sku') or y.get('ref'))]=y
except Exception:pass
def prices(x):
    T=text(x);return {int(a.replace(',','')) for a in re.findall(r'\d{1,3}(?:,\d{3})+',T)}|{int(float(a)) for a in re.findall(r'"price": "?(\d+(?:\.\d+)?)"?',T)}|{int(float(a)) for a in re.findall(r'(\d{5,9})(?:\.0+)?',x['og'].get('og:price:amount','')+' '+x['og'].get('product:price:amount',''))}
n=0;st=collections.Counter()
CHA={norm(y['u']):y for y in map(json.loads,open('.work/probe/chaumet_kr.jsonl'))} # Chaumet: the shop's own product list instead of the page
# prices that stand somewhere else than on the Korean page: Chopard and Zegna on their US pages, Montblanc in its product data
FX={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1500.0};US=collections.defaultdict(set);MB=collections.defaultdict(set)
for f_ in('chop_us','zegna_us'):
    for y in map(json.loads,open(f'.work/lux/{f_}.jsonl')):
        if y.get('p'):US[f_[:4],(y.get('ref') or '').upper()].add(float(y['p']));US[f_[:4],(re.search(r'\.(\d{6,})/?$',y.get('u') or '') or ['',''])[1]].add(float(y['p']))
for y in map(json.loads,open('.work/lux/views3/montblanc.jsonl')):
    for k_,v_ in (y.get('info') or {}).items():
        if v_.get('price'):MB[k_.upper()].add(int(float(v_['price'])))
def elsewhere(p):
    c=Q(p['src']).split('/')[-1 if not p['src'].endswith('/') else -2]
    if p['b']=='chopard':return US['chop',c.replace('.html','').upper()]
    if p['b']=='zegna':return US['zegn',c.split('.')[-1]]
    if p['b']=='montblanc':return MB[(re.search(r'(?i)(mb\d+)',c) or ['',''])[1].upper()]
    return set()
def foreign(p,x):
    a,c=p['fp'];t=text(x);M={float(re.sub("[,'’ ]",'',q)) for q in re.findall(r"\d[\d,'’]*(?:\.\d+)?",t)}
    if abs(p['p']-a*FX[c])>1001:note('converted',p['b'],p['id'],p['p'],p['fp'])
    if a in elsewhere(p):st['from the US page']+=1;return
    if a not in M:note('foreign price not on the page',p['b'],p['id'],p['fp'])
for p in P:
    q=R.get(norm(p['src']))
    if not q and p['b']=='chaumet' and norm(p['src']) in CHA:
        y=CHA[norm(p['src'])];n+=1;st['Chaumet list']+=1;T=html.unescape(json.dumps(y,ensure_ascii=False))
        if p.get('p') and p['p']!=(y.get('pm') or 0)//100:note('price not on the page','chaumet',p['id'],p['p'],y.get('pm'))
        for k,v in (p.get('spec') or {}).items():
            for a in re.findall(r'\d+(?:\.\d+)?',v):
                if a not in re.findall(r'\d+(?:\.\d+)?',T.replace(',','.')) and a not in('18','950'):note('number '+k,'chaumet',p['id'],v,a)
        continue
    if not q:note('no page',p['b'],p['id'],p['src'][:90]);continue
    b,x=q
    if b!=p['b'] and not (b=='frederic-malle' and p['b']=='astier-de-villatte'):note('another house',p['b'],p['id'],b)
    if p.get('fp'):n+=1;foreign(p,x)
    elif p.get('p'):
        n+=1;A=prices(x)|{int(z) for z in elsewhere(p)}
        if p['p'] not in A and any(v==p['p'] for k,v in RICH.get(b,{}).items() if k and k in richmap.nr(p['src'].split('/')[-1]+p['n'])):st['from the price service']+=1
        elif p['p'] not in A:note('price not on the page',b,p['id'],p['p'],sorted(A)[:4])
        else:
            h=x['h1'][:18];T=re.sub(r'(\s*·\s*)+',' · ',x['x']);i=T.find(h) if h else -1
            near=[int(a.replace(',','')) for a in re.findall(r'\d{1,3}(?:,\d{3})+',T[i:i+1500])] if i>=0 else []
            ld=(x['ld'] or [{}])[0];lp=[int(float(a)) for a in re.findall(r'"price": "?(\d+(?:\.\d+)?)"?',json.dumps(ld))]
            if near and p['p'] not in near[:6] and p['p'] not in lp:note('price not near the name',b,p['id'],p['p'],near[:4])
            if lp and p['p']<min(lp)*.98:note('below the shop\'s own price',b,p['id'],p['p'],lp[:3])
            if lp and max(lp)>9999 and p['p']>max(lp)*3.5:note('far above',b,p['id'],p['p'],lp[:3])
    T=text(x);N={re.sub(r'\.0+$','',a.replace(',','.')) for a in re.findall(r'\d+(?:[.,]\d+)?',T)};F=[float(a) for a in N if re.fullmatch(r'\d+(\.\d+)?',a)]
    for k,v in (p.get('spec') or {}).items():
        for a in re.findall(r'\d+(?:\.\d+)?',v if k!='레퍼런스' else ''):
            a_=re.sub(r'\.0+$','',a)
            if a_ in N or re.sub(r'(\.\d*?)0+$',r'\1',a_).rstrip('.') in {re.sub(r'(\.\d*?)0+$',r'\1',z).rstrip('.') for z in N if '.' in z} or any(abs(f/10-float(a))<.051 or abs(f*10-float(a))<.051 for f in F if k in('굽','크기','길이','폭')) or a_ in('18','750','950') :continue
            note('number '+k,b,p['id'],v,a)
        st[k]+=1
C={p['id']:p for p in map(json.loads,open('.work/cur_base.jsonl'))};m=0
for l in open('tools/data/catalog/zzsko.patches.jsonl'):
    q=json.loads(l);z=q['patch']
    if not z.get('p'):continue
    m+=1;x=R.get(norm(z.get('src') or C[q['id']]['src']))
    if not x:note('patch without page',q['id'].split('-')[0],q['id'],z.get('src'));continue
    if z.get('fp'):foreign(dict(z,b=x[0],id=q['id'],src=z.get('src') or C[q['id']]['src']),x[1]);continue
    if z['p'] not in prices(x[1])|{int(v) for v in elsewhere(dict(b=x[0],src=z.get('src') or C[q['id']]['src']))}:note('patch price',x[0],q['id'],z['p'])
print(len(P),'items',n,'prices',m,'patched prices',dict(st));print(dict(bad))
for w in ex:
    print('##',w,dict(per[w]))
    for e in ex[w]:print('  ',*e)
