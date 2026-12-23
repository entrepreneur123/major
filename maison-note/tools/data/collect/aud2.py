# our own items against the maker's page saved earlier: numbers and materials that the page does not say
import json,gzip,os,re,html,collections
from multiprocessing import Pool
P=json.load(open('.work/own.json'))
def text(i):
    t=''
    for f in(f'.work/html2/{i}.gz',f'.work/html/{i}.pg.gz',f'.work/html/{i}.gz',f'.work/html/{i}.x.gz'):
        if os.path.exists(f):t+=' '+gzip.open(f,'rt',errors='replace').read()
    t=html.unescape(html.unescape(t));ld=' '.join(re.findall(r'<script[^>]*ld\+json[^>]*>(.*?)</script>',t,re.S))
    v=re.sub(r'(?s)<(style|svg)\b.*?</\1>',' ',t);return re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',v))
MW={'캐시미어':r'cashmere|cachemire|캐시미어|カシミヤ','실크':r'silk|soie|seta|실크|シルク|견|絹','울':r'wool|laine|lana|울|양모|ウール|merino|메리노','코튼':r'cotton|coton|cotone|코튼|면|コットン|綿','카프스킨':r'calf|veau|vitello|카프|송아지|소가죽|カーフ|cowhide|bovine','램스킨':r'lamb|agneau|agnello|nappa|램|양가죽|나파|ラム|sheep','스웨이드':r'suede|velours|daim|스웨이드|スエード|nubuck|누벅|camoscio','나일론':r'nylon|나일론|polyamid|폴리아미드|ナイロン','티타늄':r'titan|티타늄|チタン','플래티넘':r'platin|플래티|プラチナ','린넨':r'linen|\blin\b|lino|린넨|리넨|リネン','아세테이트':r'acetate|아세테이트|アセテート'}
NUM={}
def one(p):
    t=text(p['id'])
    if len(t)<1500:return None
    T=t.replace(',','.').lower();o=[]
    for k in('크기','굽','케이스','용량','사이즈'):
        v=p['spec'].get(k)
        if not v:continue
        for n in re.findall(r'\d+(?:\.\d+)?',v):
            f=float(n);c={n,n.rstrip('0').rstrip('.') if '.' in n else n,'%g'%(f*10),'%g'%(f/10),'%.1f'%f}|{'%g'%round(f/2.54,q) for q in(0,1,2)}|{'%.1f'%(f/2.54)}
            nums=NUM.setdefault(p['id'],{float(x) for x in re.findall(r'(?<![\d.])\d{1,3}(?:\.\d{1,2})?(?![\d])',T)}|{int(a or 0)+int(b)/int(c) for a,b,c in re.findall(r'(?:(\d{1,2})[ -])?(\d)/([248]|16)\b',T) if int(c)})
            if any(abs(x*2.54-f)<.64 or abs(x-f)<.51 or abs(x/10-f)<.06 for x in nums):continue
            if not any(re.search(r'(?<![\d.])'+re.escape(x)+r'(?![\d])',T) for x in c):o.append((k,n,v))
    m=p['spec'].get('소재') or p['spec'].get('겉감') or ''
    for w,r in MW.items():
        if w in m and not re.search(r,T):o.append(('소재',w,m))
    return p['id'],o
if __name__=='__main__':
    with Pool() as q:R=[x for x in q.imap_unordered(one,[p for p in P if any(os.path.exists(f'.work/html/{p["id"]}{e}') for e in('.pg.gz','.gz','.x.gz'))],chunksize=20) if x]
    B=[x for x in R if x[1]];print(len(R),'checked',len(B),'with something the page does not say',collections.Counter(k for _,o in B for k,_,_ in o))
    json.dump(B,open('.work/aud2.json','w'),ensure_ascii=False);I={p['id']:p for p in P}
    for i,o in sorted(B)[:70]:print(i,'|',I[i]['k'],'|',o[:3])
