# items of the famous houses without a picture -> the same model in another metal, stone, colour or size that has one
import json,re,unicodedata,collections,subprocess
P=[json.loads(l) for l in open('.work/cur.jsonl')]
PH=set(json.loads(subprocess.check_output(['node','--input-type=module','-e',"const m=await import('/home/user/major/maison-note/web/js/media.js');process.stdout.write(JSON.stringify(Object.keys(m.PHOTOS)))"])))
FAME=set('chanel hermes louis-vuitton dior cartier van-cleef gucci prada bulgari tiffany saint-laurent bottega-veneta balenciaga celine miu-miu fendi loewe burberry valentino givenchy goyard the-row omega rolex patek-philippe audemars-piguet jaeger-lecoultre iwc panerai chloe alexander-mcqueen'.split())
nz=lambda t:re.sub(r'[^a-z0-9.+~]+',' ',unicodedata.normalize('NFKD',t).encode('ascii','ignore').decode().lower().replace("'",' ')).strip()
METAL='yellow white rose pink gold platinum steel silver palladium permabrass plated plaque vermeil ruthenium metal tone finish'.split()
COL='black white ivory beige brown camel tan navy blue sky red burgundy bordeaux orange pink purple green khaki grey gray gold silver multicolor multicolour ecru cream etoupe noir blanc craie nata taupe chocolate caramel natural light dark sand trench optic anthracite'.split()
STONE='diamond diamonds onyx malachite carnelian turquoise lapis lazuli chalcedony mother of pearl guilloche tiger eye agate coral emerald emeralds sapphire sapphires ruby rubies paved pave semi half tsavorite tsavorites quartz amethyst peridot letterwood snakewood wood porcelain'.split()
SIZE='mini small medium large extra nano micro teen maxi big giant pm mm gm bb xs xl model size cm mm short long double tour 1 2 3 4 5 6 7 8 9'.split()
FILL='the in with and de la le of a an en et di for s du d l set'.split()
MAT='calfskin leather grained smooth epsom togo clemence taurillon swift box canvas monogram damier ebene azur empreinte epi lambskin suede nappa saffiano re-nylon satin shiny patent supple textured raffia crocodile alligator lizard'.split()
VAR=set(METAL+COL+STONE+SIZE+FILL+MAT)
def core(p):
    w=[x for x in nz(p['n']).split() if x not in VAR and not re.fullmatch(r'\d+([.,]\d+)?(mm|cm|ml)?|[a-z]*\d{4,}[a-z0-9]*|m?\d{5,}.*',x)]
    num=[x for x in nz(p['n']).split() if re.fullmatch(r'\d{1,2}',x)] if p['c']=='bag' else []
    return ' '.join(sorted(set(w)))
pic=lambda p:p.get('ph') or p['id'] in PH
G=collections.defaultdict(list)
for p in P:
    if p['b'] in FAME and pic(p) and not p.get('end'):G[(p['b'],p['s'],core(p))].append(p)
R=[]
for p in P:
    if p['b'] not in FAME or pic(p):continue
    k=core(p)
    if len(k)<4 or k in('bag','ring','bracelet','necklace','earrings','watch','wallet','scarf','sandals','loafers','sneakers','coat','jacket','dress','skirt','shirt','belt','sunglasses'):continue
    L=G.get((p['b'],p['s'],k))
    if not L:continue
    a=set(nz(p['n']).split());q=max(L,key=lambda x:len(a&set(nz(x['n']).split()))-.3*len(a^set(nz(x['n']).split())))
    d=(a^set(nz(q['n']).split()));kind=[n for n,s in(('stone',STONE),('metal',METAL),('colour',COL),('size',SIZE),('material',MAT)) if d&set(s)]
    if q['cl']!=p['cl'] and not kind and q.get('cl') and p.get('cl'):kind=['colour']
    R.append((p['id'],q['id'],kind,p['b'],p['n'],q['n']))
json.dump(R,open('.work/lux/sib.json','w'),ensure_ascii=False);print(len(R),collections.Counter(r[3] for r in R))
for r in R:print(r[3][:9],'|',r[4][:70],'<=',r[5][:70],r[2])
