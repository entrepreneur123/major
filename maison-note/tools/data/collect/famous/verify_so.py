# every new item of so.products.jsonl and every price of zzsso.patches.jsonl against the shop's own row (or the page the item was read from)
import sys,json,re,glob,collections,html
from urllib.parse import unquote
R={}
KR={};BY={};RAW={}
for f in glob.glob('.work/lux/shopus/*.jsonl'):
    h=f.split('/')[-1][:-6];kf=f'.work/lux/shopus_kr/{h}.json'
    try:KR[h]=json.load(open(kf))
    except FileNotFoundError:KR[h]={}
    for l in open(f):x=json.loads(l);R[h,x['handle'].lower()]=x
norm=lambda u:unquote(u).split('?')[0].rstrip('/').lower()
for f in glob.glob('.work/lux/pgshop/*.jsonl'):
    for l in open(f):x=json.loads(l);BY[norm(x['url'])]=x
    b=f.split('/')[-1][:-6]
    if '+' in b:continue
    for l in open(f'.work/lux/kr/{b}.jsonl'):y=json.loads(l);RAW[norm(y['u'])]=y
# the two authorised shops: the row as it came, not as it was turned
SHOPS={}
for y in map(json.loads,open('.work/lux/level/list.jsonl')):SHOPS[norm(y['u'])]=('level',y)
for y in map(json.loads,open('.work/lux/level/bloom.jsonl')):SHOPS[norm(y['u'])]=('bloom',y)
FX={'AED':363.06,'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1500.0}
def lists(x,p):
    k=KR.get(x['h'],{}).get(x['handle']) if x['h'] in KR and KR[x['h']] else None
    if x['h'] in KR and KR[x['h']]:return {max(float(a or 0),float(c or 0)) for a,c in (k or []) if float(a or 0)>0},'KRW'
    return {max(float(v[1]),float(v[2] or 0)) for v in x['v'] if float(v[1] or 0)>0},x.get('cur') or 'USD'
bad=collections.Counter();ex=[]
def note(w,*a):
    bad[w]+=1
    if bad[w]<=6 or bad[w]<=40 and '-a' in sys.argv:ex.append((w,*a))
def row(u):
    if norm(u) in BY:return BY[norm(u)]
    m=re.match(r'https://([^/]+)/.*products/([^/?#]+)$',u);return R.get((m[1],unquote(m[2]).lower())) if m else None
P=[json.loads(l) for l in open('tools/data/catalog/so.products.jsonl')]
for p in P:
    x=row(p['src'])
    if not x:note('no row',p['id'],p['src']);continue
    lst,cur=lists(x,p);price=p['fp'][0] if p.get('fp') else p['p']
    if (p.get('fp') or [0,'KRW'])[1]!=cur:note('currency',p['id'],p.get('fp'),cur)
    if not any(abs(price-z)<.51 for z in lst) or abs(price-min(lst))>.51:note('price',p['id'],price,sorted(lst)[:4])
    if p.get('fp') and abs(p['p']-round(price*FX[cur]/1000)*1000)>1000:note('converted',p['id'],p['p'],p['fp'])
    y=RAW.get(norm(p['src'])) # what the page itself says, read again from the raw page
    if y:
        t=re.sub(r'(?<=\d)[\s\u202f\xa0](?=\d{3}\b)',',',re.sub(r'(\s*·\s*)+',' · ',y['x']));t=re.sub(r'\$ ?(\d{1,3}(?:\.\d{3})*),00(?!\d)',lambda m:'$'+m[1].replace('.',''),t)+' '+json.dumps(y['ld'])+' '+' '.join(map(str,y['og'].values()));t=re.sub(r'(?<=\d) · , · (?=\d{3})',',',t) if p['b']=='canali' else t;t=re.sub(r'\$ · (?=\d)','$',t) if p['b']=='canali' else t;M={float(re.sub("[,'’]",'',q)) for q in re.findall(r"\d[\d,'’]*(?:\.\d+)?",t)}
        if price not in M:note('not on the page',p['id'],price)
        h=re.sub(r'\s+',' ',html.unescape(y['h1'] or ''))[:20];i=t.find(h) if h else -1
        if i>=0:
            near=[float(re.sub("[,'’]",'',q)) for q in re.findall(r"(?:[$€]|USD|CHF|US\$) ?(?:· )?(\d[\d,'’]*(?:\.\d\d)?)",t[i:i+900])]
            if near and price not in near[:4]:note('not near the name',p['id'],price,near[:4])
    if norm(p['src']) in SHOPS:
        w_,y=SHOPS[norm(p['src'])];n_shop=globals().get('n_shop',0)+1
        if w_=='level' and price!=y['op']:note('shop price',p['id'],price,y['op'])
        if w_=='bloom' and price not in {float(a) for a,k in y['pb'] if 'Regular' in k}:note('shop price',p['id'],price,y['pb'])
        nm=(y['brand'] if w_=='level' else y['ld']['brand']['name']).lower();nm=''.join(c for c in __import__('unicodedata').normalize('NFD',nm) if c.isalnum())
        if p['b'].replace('-','')[:5] not in nm and nm[:5] not in p['b'].replace('-','') and p['b'] not in('mfk','bulgari','alexander-mcqueen'):note('shop brand',p['id'],nm)
        full=json.dumps(y,ensure_ascii=False)
        for k_,v_ in (p.get('spec') or {}).items():
            if k_=='시즌' and w_=='bloom' and v_[:4] not in (y['c'].get('c_seasondesc') or ''):note('shop season',p['id'],v_)
            if w_=='bloom':
                for q in re.findall(r'\d+(?:\.\d+)?',v_):
                    if q not in re.findall(r'\d+(?:\.\d+)?',full) and not any(abs(float(z)/10-float(q))<.06 for z in re.findall(r'\d+(?:\.\d+)?',full)):note('shop number '+k_,p['id'],v_)
        continue
    T=html.unescape(re.sub('<[^>]+>',' ',x['body'] or ''))+' '+x['t']+' '+' '.join(sum([list(map(str,v)) for _,v in x['opt']],[]))+' '+x['handle'].replace('-',' ')+' '+' '.join(x['tags']);T=T.replace('\xa0',' ')
    N=set(re.sub(r'\.0+$','',q.replace(',','.')) for q in re.findall(r'\d+(?:[.,]\d+)?',T))
    for k,v in (p.get('spec') or {}).items():
        if k in('레퍼런스',):
            if not any(str(v) in (w[3] or '') for w in x['v']):note('ref',p['id'],v)
            continue
        if k=='시즌':
            y=v[2:4]
            if not re.search(y,' '.join(x['tags'])+T):note('season',p['id'],v)
            continue
        for q in re.findall(r'\d+(?:\.\d+)?',v):
            if q in N or k=='굽' and str(int(round(float(q)*10))) in N or k=='보석' and any(float(n)==float(q) for n in N) or q in('18','14') and k=='소재':continue
            if any(abs(float(n)-float(q))<.06 for n in N) or k in('크기',) and any(abs(float(n)/10-float(q))<.06 or abs(float(n)*2.54-float(q))<.1 for n in N):continue
            note('number '+k,p['id'],v,q)
    if p.get('st'):
        av={}
        for v in x['v']:
            for z in p['st']:
                z0=z.lstrip('!')
                if (' / '+z0+' / ') in (' / '+v[0]+' / '):av[z0]=av.get(z0,False) or bool(v[4])
        for z in p['st']:
            if av.get(z.lstrip('!'))!=(z[0]!='!'):note('stock',p['id'],z)
    if p.get('av') and any(v[4] for v in x['v']):note('sold out',p['id'])
    if re.search(r"(?i)\bkids?\b|enfant",x['t']+' '+x['ty']+' '.join(x['tags'][:0])):note('kids',p['id'],x['t'])
n=0
C={p['id']:p for p in map(json.loads,open('.work/cur_base.jsonl'))}
for l in open('tools/data/catalog/zzsso.patches.jsonl'):
    q=json.loads(l);z=q['patch'];p=C[q['id']];u=z.get('src') or p['src'];x=row(u) or next((R[k] for k in R if k[1]==unquote(u.rstrip('/').split('/')[-1]).lower()),None)
    if 'p' in z:
        n+=1
        if not x:note('patch no row',q['id'],u);continue
        lst,cur=lists(x,p);pr=(z.get('fp') or [z['p']])[0]
        if not lst or abs(pr-min(lst))>.51:note('patch price',q['id'],z['p'],sorted(lst)[:3])
print(len(P),'items',n,'patched prices',n_shop,'from the two shops',dict(bad))
for e in ex:print(*e)
