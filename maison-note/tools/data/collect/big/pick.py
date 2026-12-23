# per house: product addresses (US or international English page) that the catalogue has not got yet
import json,re,collections,random
from urllib.parse import urlparse
O=json.load(open('.work/oh/urls.json'));A=[json.loads(l) for l in open('.work/cur.jsonl')]
P={'piaget':r'/us-en/(watches|jewelry)/','chaumet':r'/en-fr/products/|/en-us/products/','jaeger-lecoultre':r'/us-en/watches/','grand-seiko':r'/us-en/collections/','burberry':r'burberry\.com/[^/]*-p?\d{6,}','breitling':r'/us-en/watches/','bernardaud':r'/en/us/','roger-dubuis':r'/gb-en/watches/','creed':r'/products/','valentino':r'/en-be/','lemaire':r'/products/','pomellato':r'/en-us/products/|/en-it/products/','a-lange-soehne':r'/us-en/timepieces/','delvaux':r'/en/products/|/us/products/|/products/','royal-copenhagen':r'/en-us/products/','qeelin':r'/en/qeelin/detail/','mikimoto':r'/us_en/','golden-goose':r'/us/en/.*\.html','knoll':r'/shop/en_us/','bang-olufsen':r'/en/be/','georg-jensen':r'/en-us/','gubi':r'/en/us/products/','de-beers':r'/en-us/','alaia':r'/en-us/product/','patek-philippe':r'/en/collection/','fritz-hansen':r'fritzhansen\.com/products/','herman-miller':r'\.html|/','stella-mccartney':r'/be/en/','montblanc':r'/en-sg/','st-dupont':r'/products/','tom-ford':r'/en-us/','dinh-van':r'/en_int/','meissen':r'/en/','churchs':r'/eu/en/','richard-mille':r'/collections|/watches','parmigiani':r'/en/watches/','aquazzura':r'/eu_en/','miu-miu':r'/be/en/','prada':r'/be/en/'}
norm=lambda u:urlparse(u).path.rstrip('/').lower().split('/')[-1]
have=collections.defaultdict(set);cnt=collections.Counter();ph=collections.Counter()
for x in A:
    cnt[x['b']]+=1;ph[x['b']]+=x.get('ph',0)
    if x.get('src'):have[x['b']].add(norm(x['src']))
R={}
for b,p in P.items():
    U=[u for u in O.get(b) or [] if re.search(p,u)]
    n=[u for u in U if norm(u) not in have[b]];R[b]=n
    random.seed(1);print(b,'have',cnt[b],'ph',ph[b],'| pages',len(U),'new',len(n),[urlparse(u).path[-75:] for u in random.sample(n,min(3,len(n)))])
json.dump(R,open('.work/oh/new.json','w'))
