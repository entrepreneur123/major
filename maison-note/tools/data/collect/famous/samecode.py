# the same article number of a house under two entries: one stays (our own notes first, then the fuller one), the other goes to level.json
import json,re,collections,glob,sys
from urllib.parse import unquote,urlsplit
CODE={'messika':r'-(\d{4,}-[a-z]{2})$','chaumet':r'(\d{6}(?:-\d+)?)$','cartier':r'((?:CR)?[A-Z]{1,3}\d{5,8})','rolex':r'(m\d{4,6}[a-z]*-\d{4})','van-cleef':r'(vcar[a-z0-9]{6,})','chanel':r'/p/([A-Z0-9]{5,})/','boucheron':r'(j[a-z]{2,3}\d{5})','omega':r'(\d{14})','tiffany':r'(\d{8,10})$','piaget':r'(g0[a-z0-9]{6})','chopard':r'(\d{5,6}[a-z]?-\d{4})','prada':r'/([0-9A-Z]{5,7}_[0-9A-Z]{3,4}_[0-9A-Z]+)','miu-miu':r'/([0-9A-Z]{5,7}_[0-9A-Z]{3,4}_[0-9A-Z]+)'}
MAN={ # looked at one by one: number the same, price from another country or none
 'chanel-stud-earrings-metal-mother-of-pearl-and-resin':'chanel-stud-earrings-metal-mother-of-pearl-resin','bulgari-serpentine-pouch':'bulgari-serpentine-pouch-calf-leather-ivory','bulgari-serpenti-viper-necklace-rose-gold-full-pave-357795':'bulgari-serpenti-viper-necklace-rose-gold','chanel-cat-eye-eyeglasses-frame-acetate':'chanel-cat-eye-eyeglasses-black-a75355','fred-force-10-necklace-medium-model-yellow-gold-diamonds':'fred-force-10-necklace-18k-yellow-gold-and-diamonds-medium-m','fred-force-10-bracelet-small-model-yellow-gold-diamonds':'fred-force-10-bracelet-18k-yellow-gold-and-diamonds-small-mo','prada-monolith-foam-rubber-sandals':'prada-sandals-1x853m-3lkk'}
P=[json.loads(l) for l in open('.work/cur.jsonl')];O=json.load(open('tools/photos/official.json'));I={p['id']:p for p in P}
g=collections.defaultdict(list)
for p in P:
    r=CODE.get(p['b'])
    if not r:continue
    s=re.sub(r'\.html?$','',urlsplit(unquote(p.get('src') or '')).path.rstrip('/'));m=re.findall(r,s,re.I)
    if m:c=m[-1].upper();g[p['b'],re.sub('^CR(?=[A-Z])','',c) if p['b']=='cartier' else c].append(p)
F='tools/data/catalog/level.json';D=json.load(open(F));W='the same piece stands under another entry';n=0;Z='tools/data/catalog/zzzfix.patches.jsonl';X={};N={}
def rank(p):return (0 if not p.get('fx') else 1,-(min(len(O.get(p['id'],[])),4)>0),0 if not p.get('fp') and p.get('p') else 1,-len(p.get('spec',{})),len(p['id']))
for (b,c),l in g.items():
    if len({p.get('p') for p in l})>1 or len(l)<2:continue
    if len({p['c'] for p in l})>1:print('two categories',c,[p['id'] for p in l]);continue
    if b=='rolex':l=[p for p in l if not re.search(r'm\d{4,6}[a-z]*-\d{4}',p['id']) or c.lower() in p['id']] # its own number says otherwise
    if len(l)<2:print('its number differs',c);continue
    l.sort(key=rank);k=l[0]
    for p in l[1:]:
        D['items'][p['id']]=W;n+=1
        if k.get('fx') and set(p.get('spec',{}))-set(k.get('spec',{})):X[k['id']]={**p['spec'],**X.get(k['id'],k.get('spec',{}))}
        q=re.sub(r' \([^()]*\d{5,}[^()]*\)$','',p['k'])
        if k.get('fx') and len(k['k'])<.62*len(q):N[k['id']]=q
        if '-v' in sys.argv:print(b,c,'keep',k['id'],'|',k['k'],'| drop',p['id'],'|',p['k'])
for a,k in MAN.items():
    if a in I and k in I:D['items'][a]=W;n+=1
json.dump(D,open(F,'w'),ensure_ascii=False,indent=0);open(F,'a').write('\n')
L=[l for l in open(Z) if l.strip()];K={json.loads(l)['id'] for l in L if 'k' in json.loads(l)['patch']};open(Z,'a').write(''.join(json.dumps({'id':i,'patch':{'k':s}},ensure_ascii=False)+'\n' for i,s in N.items() if i not in K));print('fuller names',N)
if X:
    L=[l for l in open(Z) if l.strip()];K={json.loads(l)['id'] for l in L if 'spec' in json.loads(l)['patch']}
    open(Z,'a').write(''.join(json.dumps({'id':i,'patch':{'spec':s}},ensure_ascii=False)+'\n' for i,s in X.items() if i not in K))
print(n,'entries that stood twice,',len(X),'fuller now')
