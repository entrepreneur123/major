# pictures found on the official pages of the searched items -> .work/cand_ic.json, after leaving out what is not the item's own picture
import json,re,collections,unicodedata
from urllib.parse import urlparse,unquote,quote
O=json.load(open('.work/ogic.json'));A=[json.loads(l) for l in open('.work/cur.jsonl')]
sl=lambda s:re.sub(r'[^a-z0-9]','',unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower())
W={'a-lange-soehne':'alange','santa-maria-novella':'smnovella','la-mer':'cremedelamer','valmont':'lamaisonvalmont','issey-miyake':'isseymiyake','mb-f':'mbandf','mbandf':'mbandf','st-dupont':'stdupont','creed':'creed','suntory':'suntory','hibiki':'suntory','yamazaki':'suntory','hakushu':'suntory','usm':'usm','kilian':'bykilian','moet-chandon':'moet','chateau-haut-brion':'hautbrion','dassai':'','undercover':'undercover','comme-des-garcons':'commedesgarcons','le-labo':'lelabo','frederic-malle':'fredericmalle','jo-malone':'jomalone','giusti':'giusti','nomos':'nomos','glashuette-original':'glashuette','dammann-freres':'dammann','qeelin':'qeelin','mikimoto':'mikimoto','kef':'kef','porthault':'porthault','bang-olufsen':'bangolufsen','born':'born','patron':'patron','remy-martin':'remymartin','casa-dragones':'casadragones','steinway':'steinway','tom-ford-beauty':'tomford','the-dalmore':'dalmore','leica':'leica','lemaire':'lemaire','perfumer-h':'perfumerh'}
BADI=re.compile(r'(?i)schema\.org|\.svg|open-graph/|ogp|seo-image|/logo|og-share|og_image_default|thumbnail-fallback|clientlibs|default\b|placeholder|theme-majesty|\.pdf|manufacture_|share\.|\.php$|blank|sprite|hl-bei-lobmeyr|\.com[A-Z ]')
OLDC=set(json.load(open('.work/cand_ic.json')))
DR=json.load(open('.work/pic_drop.json'))
import sys;sys.path.insert(0,'.work');from tmpl import tmpl
def nz(i):
    if re.match(r'https://img\.(piaget|alange-soehne|rogerdubuis|jaeger-lecoultre)\.com/',i):return tmpl(i)
    i=i.replace('%5Cu0026','&').replace('\\u0026','&')
    if 'cdn.shopify.com' in i or '/cdn/shop/' in i:
        m=re.search(r'[?&]v=(\d+)',i);return i.split('?')[0]+'?'+(f'v={m[1]}&' if m else '')+'width={w}'
    return i
st=collections.Counter();chg=[];C={};rev=[];use=collections.defaultdict(set)
for u,v in O.items():
    for i in v.get('im') or []:use[i.split('?')[0]].add(u.split('?')[0])
STOP=set('the and with for from in of de la le bag ring watch eau parfum'.split())
tk=lambda s:{w for w in re.split(r'[^a-z0-9]+',unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()) if len(w)>2 and w not in STOP}
for x in A:
    v=O.get(x.get('src') or '')
    if x['id'] in DR['all']:continue
    if (x.get('ph') and x['id'] not in OLDC) or not v or not v.get('im'):continue
    h=sl(urlparse(x['src']).netloc);b=sl(x['b'].replace('-',''));w=W.get(x['b'])
    if not(b in h or b[:6] in h and len(b)>=6 or w and w in h):st['host']+=1;continue
    im=[i for i in v['im'] if not BADI.search(i) and len(use[i.split('?')[0]])<=2 and re.match('https://[^/]+/.+',i)]
    if not im:st['generic']+=1;continue
    g=v.get('g')
    if g:
        a=[q for q in urlparse(g).path.split('/') if q];z=[q for q in urlparse(x['src']).path.split('/') if q]
        if len(a)<len(z)-1 or not a:st['moved']+=1;continue
    t=tk(v['t']+' '+unquote(urlparse(g or x['src']).path));n=tk(x['n'])|tk((x['n']+' '+x['k']).replace('.',''))
    ko=set(re.findall(r'[가-힣]{2,}',v['t']))&set(re.findall(r'[가-힣]{2,}',x['k']))
    code=[q for q in re.findall(r'[A-Za-z0-9]{6,}',unquote(urlparse(x['src']).path)) if re.search(r'\d.*\d',q)]
    same=any(q.lower() in re.sub(r'[^a-z0-9]','',i.lower()) for q in code for i in im[:2])
    if n and not (n&t) and not ko and not same:st['title']+=1;rev.append((x['b'],x['n'][:40],x['k'][:24],v['t'][:60]));continue
    # a page that shows every colour: the pictures whose file name carries this item's own number come first (Santoni: only those)
    N=lambda i:re.sub(r'[^a-z0-9]','',i.lower());hit=[i for i in v['im'] if any(q.lower() in N(i) for q in code) and not BADI.search(i)]
    if hit and im and im[0] not in hit:im=hit;st['own number']+=1;chg.append((x['id'],hit[0][-60:]))
    elif x['b']=='santoni' and code:im=hit
    if not im:st['other colour']+=1;continue
    im=list(dict.fromkeys(nz(i) for i in im if i not in DR['url']))
    C[x['id']]={'im':[[quote(i,safe=":/?&=%,;+@!$'()*~#{}"),''] for i in im[:5]],'new':1};st['ok']+=1
json.dump(C,open('.work/cand_ic.json','w'),ensure_ascii=False);print(st,sum(len(c['im']) for c in C.values()));[print(r) for r in rev[:40]]

print('own number',chg)
