# kinds corrected in 0.9.3: lamps that stood among necklaces, holders among rings, and what the new batches had wrong (marked "k":27)
import json,glob,re
D='tools/data/catalog/';P={}
for f in sorted(glob.glob(D+'*.products.jsonl')):
    for l in open(f):
        if l.strip():p=json.loads(l);P[p['id']]=p
CUR={};R=[]
F=D+'zzzfix.patches.jsonl';K=[l for l in open(F).read().split('\n') if l.strip() and json.loads(l).get('k')!=27]
def fix(i,c,s,**x):
    if i in P:R.append({'id':i,'patch':{'c':c,'s':s,**x},'k':27})
def lampname(k):
    k=re.sub(r'(펜던트 라이트|펜던트|네크리스)$','펜던트 조명',k);k=k.replace('네크리스','').strip();return k if '조명' in k else k+' 조명'
for i,p in P.items():
    if p['b'] in('roll-hill','apparatus') and p['c']=='jewelry' or i in('saint-louis-3-light-left-unit-clear-wood-pendant-light','saint-louis-paper-lampshade-chrome-plated-finish-small-pen') or p['b']=='kelly-wearstler' and p['s']=='necklace':
        sp=dict(p.get('spec') or {});
        if sp.get('소재') in('오팔','칼세도니·쿼츠'):sp.pop('소재') # opal glass, not the stone
        fix(i,'home','lighting',g=['U'],k=lampname(p['k']),spec=sp or None,**({'mt':[]} if 'gem' in (p.get('mt') or []) else {}))
    if p['b']=='lobmeyr' and p['s']=='ring' or p['b']=='waterford' and p['s']=='ring' and re.search('Holder|Frame',p['n']):fix(i,'home','vase',g=['U'])
    if p['b']=='lobjet' and p['s']=='ring' and 'Napkin' in p['n']:fix(i,'home','tableware',g=['U'],k=p['k'].replace(' 링','')+' 냅킨 링')
for i,c,s in [('bottega-veneta-orbit-flash-mary-jane-sneaker','shoes','sneakers'),('bulgari-bvlgari-man-wood-essence-eau-de-parfum','beauty','perfume'),('cartier-pouch-must-khaki-calfskin','acc','pouch'),('hermes-mini-pop-h-pendant','jewelry','necklace'),('libertine-pauline-de-rothschild-tie-blouse','clothing','blouse'),('amiri-echo-sg-noir-hoop-necklace-sterling-silver-gold-blac','jewelry','necklace'),('lorena-antoniazzi-t-shirt-in-maglia-di-lana-ultralight-con','clothing','tee')]:fix(i,c,s)
open(F,'w').write('\n'.join(K+[json.dumps(r,ensure_ascii=False) for r in R])+'\n');print(len(R),'kinds')
V=json.load(open(D+'level.json'));n=0
for i,p in P.items():
    if p['b']=='roll-hill' and (p['s'] in('cap','hat','tee') or 'Airbrush' in p['n']) or i in('globe-trotter-leather-sticker','ann-demeulemeester-crispin-shirt-cuffs','kelly-wearstler-channels-boucle'):
        if i not in V['items']:V['items'][i]='merchandise or a part, not an item of the app';n+=1
json.dump(V,open(D+'level.json','w'),ensure_ascii=False,indent=0);open(D+'level.json','a').write('\n');print(n,'left out')
G=json.load(open('tools/data/kinds_ok.json'));E=[l for l in open('.work/build.log') if l.startswith('ERROR') and 'stands under' in l];FX={r['id'] for r in R}|set(V['items']);new=[]
for l in E:
    i=re.search(r'jsonl[^ ]*(?: \+ \S+)* ([a-z0-9-]+): stands',l)
    if i and i[1] not in FX and i[1] not in G['ok'] and re.search('pocket-squ|pet-access|bermuda|suspenders|1a1355|trench-jacket|balaclava|seasonal-bone-decor|tiffany-.*-ri?n?g?s?-|stamp-blanket|tiara-tumblers|tie-sarong|dog-vest|football-jersey|chandelier-short|baccarat-lighting|octogone-trunk|louxor-trunk|zipup-cardigan|tumblers-and-ice|ice-bucket|cigar-humidor|loafer-pouch-fish|pearwood-frame|glew-blanket|shearling-collar-in|garment-jewel|square-acetate-frame|jayne-champaca|heritage-humidor|denim-trench|versace-object|flat-top-acetate|table-top-|40-knots',i[1]) and 'but the house makes' not in l:new.append(i[1])
G['ok']=sorted(set(G['ok'])|set(new));json.dump(G,open('tools/data/kinds_ok.json','w'),ensure_ascii=False,indent=0);open('tools/data/kinds_ok.json','a').write('\n');print(len(new),'right as they are',new)
