# one spelling for one name inside a house: Latin words left in Korean names -> the Korean spelling the other items of the house use (zzsla.patches.jsonl)
import json,re,sys,collections;sys.path[:0]=['.work/lux','.work']
from lat import hangul,LN
B=set('chloe alaia stella-mccartney acne-studios max-mara golden-goose baccarat the-row balmain thom-browne patou pomellato repossi lemaire barrie jw-anderson amiri dries-van-noten giuseppe-zanotti victoria-beckham johnstons-of-elgin fornasetti xerjoff rick-owens valextra sease ann-demeulemeester dita paris-texas brioni'.split())
P=[json.loads(l) for l in open('.work/cur.jsonl')];K=collections.defaultdict(set);nk=lambda t:re.sub(r'[^a-z0-9가-힣]','',t.lower())
for p in P:K[p['b']].add(nk(p['k']))
O=[];left=collections.Counter()
for p in P:
    if p['b'] not in B or p['c'] in('car',):continue
    L=[w for w in re.findall(r"[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'\-]{3,}",p['k']) if not re.search(r'\d',w)]
    if not L:continue
    m=re.search(r'\s*\([^()]*\)$',p['k']);t=m[0] if m else '';k=hangul(p['k'][:len(p['k'])-len(t)],'')+t # what stands in brackets at the end is a number
    k=re.sub(r'\s+',' ',k)
    if k!=p['k'] and nk(k) not in K[p['b']] and len(k)<=(60 if p.get('fx') else 48) and re.search('[가-힣]',k):O.append({'id':p['id'],'patch':{'k':k}});K[p['b']].add(nk(k))
    for w in re.findall(r"[A-Za-zÀ-ÿ]{4,}",re.sub(r'\([^()]*\)$','',k)):left[p['b']+' '+w]+=1
print(len(O));[print(next(p['k'] for p in P if p['id']==o['id']),'->',o['patch']['k']) for o in O[::max(1,len(O)//45)]];print(left.most_common(70))
if '-n' not in sys.argv:open('tools/data/catalog/zzsla.patches.jsonl','w').write('\n'.join(json.dumps(o,ensure_ascii=False) for o in O)+'\n')
