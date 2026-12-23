# numbers in the notes of the new makers against the pages named as their source
import sys,re,json,html,glob,threading,time,collections,urllib.parse,os,gzip
sys.path.insert(0,'.work');import fetch as F
B=[json.loads(l) for c in('car','drink','taste') for l in open(f'tools/data/catalog/{c}.brands.jsonl')]
SR=collections.defaultdict(list);IT=collections.defaultdict(str)
for f in glob.glob('tools/data/catalog/*.products.jsonl'):
    for l in open(f):
        p=json.loads(l);IT[p['b']]+=' '+p['n']+' '+p['k'];SR[p['b']].append(p.get('src') or '')
P={}
for f in glob.glob('.work/ag4/pages/*.txt'):
    u,_,b=open(f).read().partition('\n');P[u.rstrip('/').lower()]=b
os.makedirs('.work/brp',exist_ok=True)
T=collections.defaultdict(str);E={}
def clean(t):return re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',html.unescape(re.sub(r'(?s)<(style|svg).*?</\1>','',t))))
t0=time.time()
def w(x):
    us=list(dict.fromkeys(x['src']+[x.get('web')]))
    for u in SR[x['id']]:
        T[x['id']]+=' '+P.get(u.rstrip('/').lower(),'')
    for u in us:
        if not u:continue
        k=u.rstrip('/').lower();fn='.work/brp/'+re.sub(r'\W+','_',k)[:120]+'.gz'
        if k in P:T[x['id']]+=' '+P[k]
        if os.path.exists(fn):T[x['id']]+=' '+clean(gzip.open(fn,'rt').read());continue
        if time.time()-t0>70:E[x['id']]='later';return
        h=urllib.parse.urlparse(u).netloc;rp=F.robots(h)
        if isinstance(rp,str) and '404' not in rp or not isinstance(rp,str) and not rp.can_fetch(F.UA,u):E[x['id']]=f'robots {rp if isinstance(rp,str) else ""}';continue
        try:
            s,g,t=F.get(u,15);gzip.open(fn,'wt').write(t);T[x['id']]+=' '+clean(t)
        except Exception as e:E[x['id']]=str(e)[:40]
S=threading.Semaphore(24)
def ww(x):
    with S:w(x)
L=[threading.Thread(target=ww,args=(x,)) for x in B];[a.start() for a in L];[a.join() for a in L]
n=0
for x in B:
    t=T[x['id']];tt=t.replace(',','')
    items=[('y',str(x['y']),str(x['y']))] if x.get('y') else []
    for s in [x.get('line',''),x.get('note','')]+[g['t']+': '+g['d'] for g in x.get('sig',[])]:
        items+=[('n',m,s) for m in re.findall(r'\d[\d,]*(?:\.\d+)?',s)]
    miss=[(m,s) for k,m,s in items if m.strip(',').replace(',','') not in tt and m.strip(',') not in IT[x['id']] ]
    if miss:
        n+=1;print(x['id'],'|',E.get(x['id'],''),'len',len(t),'|',x['src'][0],'|',' ;; '.join(dict.fromkeys(f'[{m}] {s[:110]}' for m,s in miss)))
print(n,'of',len(B),collections.Counter(v[:12] for v in E.values()))
