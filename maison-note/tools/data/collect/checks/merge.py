import json,re,glob,collections
D={x['id']:x for x in map(json.loads,open('.work/cur.jsonl'))}
ox={json.loads(l)['id'] for f in glob.glob('tools/data/catalog/ox*.products.jsonl') for l in open(f)}
P=json.load(open('.work/ox/pairs.json'));R=[s for k,s in enumerate(P) if k not in(19,)]
def slug(u):return re.sub(r'[?#].*','',u).rstrip('/').split('/')[-1].lower().replace('.html','')
G=collections.defaultdict(list)
for x in D.values():
    if isinstance(x.get('src'),str) and x['src'].startswith('http'):
        s=slug(x['src'])
        if len(s)>7 and re.search(r'\d|-.*-',s):G[(x['b'],s)].append(x['id'])
NOB={'chanel','frederic-malle','montegrappa','barovier-toso','john-lobb','graff','dior','meissen','cutler-and-gross','cutler-gross'}
for (b,s),v in G.items():
    if len(v)==2 and b not in NOB and D[v[0]]['c']==D[v[1]]['c'] and len({re.sub(r'[?#].*','',D[i]['src']).replace('www.','').rstrip('/') for i in v})>1:
        if b=='repossi' and 'Pink Gold' in D[v[0]]['n']+D[v[1]]['n']:continue
        R.append(v)
A=collections.defaultdict(list)
for x in D.values():
    if x['b'] in('jacques-marie-mage',) or x['id'].startswith('max-mara-teddy-bear-icon-coat') or x['n'] in('Tangente 35','Tangente 101') and x['b']=='nomos':A[(x['b'],re.sub(r'[?#].*','',x['src']))].append(x['id'])
R+=[v for v in A.values() if len(v)>1]
n=lambda b,t:[x['id'] for x in D.values() if x['b']==b and x['n']==t]
for b,a,c in(('chimento','Chocolat Gold ring with diamonds','Anello in oro con diamanti'),('chimento','Chocolat Gold bracelet with diamonds','Bracciale in oro e diamanti')):
    q=[x['id'] for x in D.values() if x['b']==b and (x['n'].startswith(a) or x['n'].startswith(c))];print(b,[D[i]['n'] for i in q])
t=[x['id'] for x in D.values() if x['b']=='max-mara' and x['n'].startswith('Teddy Bear Icon Coat') and x.get('p')==6227000];R+=[t] if len(t)>1 else []
# groups that touch become one
S={}
for g in R:
    m=set(g)
    for i in g:m|=S.get(i,set())
    for i in m:S[i]=m
seen=set();drop=[];patch=[];PR=('p','fp','pSrc','pAt')
def rank(i):
    x=D[i];kr=bool(x.get('p')) and not x.get('fp') and '한국' in (x.get('pSrc') or '')+'';return (not x.get('fx'),kr,bool(x.get('p')),i not in ox,len(x['spec']),len(x.get('cl') or []),bool(re.search(r'\d{4}',x['n'])))
for i,m in S.items():
    if i in seen:continue
    seen|=m;L=sorted(m,key=rank,reverse=True);k=L[0]
    for d in L[1:]:drop.append((d,k))
    x=D[k];p={}
    if not x.get('p'):
        for d in L[1:]:
            if D[d].get('p'):p.update({q:D[d][q] for q in PR if D[d].get(q)});break
    if x.get('fx'):
        sp=dict(x['spec'])
        for d in L[1:]:
            for a,b in D[d]['spec'].items():
                if a not in sp and a in('크기','케이스','무브먼트','방수','용량','소재','파워 리저브','제조','굽 높이'):sp[a]=b
        if sp!=x['spec']:p['spec']=sp
    for d in L[1:]:
        if d in ox and x['b'] in('daum','barrie','la-prairie') :p['n']=D[d]['n'];p['k']=D[d]['k'];p['s']=D[d]['s']
    if x['b']=='iwc' and 'Iw506003' in x['n']:p['n']="Big Pilot's Watch TOP GUN Edition Mojave Desert IW506003"
    if x['b']=='van-cleef' and x['n'].startswith('Vcarf'):p['n']='Etruscan Inspiration Cuff Bracelet';p['k']=D[L[1]]['k']
    if 'H049' in x['n']:p['n']=D[L[1]]['n'];p['k']=D[L[1]]['k']
    if p:patch.append({'id':k,'patch':p})
json.dump([[a,b] for a,b in drop],open('.work/merge_drop.json','w'))
print(len(S),'items in',len(set(map(frozenset,S.values()))),'groups, drop',len(drop),'patched',len(patch))
for a,b in drop:print(D[a]['b'][:10],'-',D[a]['n'][:40],round(D[a].get('p',0)/1e4),'=> +',D[b]['n'][:40],round(D[b].get('p',0)/1e4))
open('tools/data/catalog/zzzmerge.patches.jsonl','w').write(''.join(json.dumps(p,ensure_ascii=False)+'\n' for p in patch))
