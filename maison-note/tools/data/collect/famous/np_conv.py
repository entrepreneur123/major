# nopic.jsonl -> .work/lux/cand_np.json: only a picture that belongs to the item: the page is a product's page, its name shares a word with ours, the picture is not shared by several items; and US/EU prices for items without one
import json,re,collections,unicodedata,html
from urllib.parse import unquote as Q
nz=lambda t:re.sub(r'[^a-z0-9가-힣]+',' ',unicodedata.normalize('NFKD',t or '').encode('ascii','ignore').decode().lower()+' '+''.join(c if '가'<=c<='힣' else ' ' for c in t or '')).split()
P={p['id']:p for p in map(json.loads,open('.work/cur.jsonl'))};L=[r for r in map(json.loads,open('.work/lux/nopic.jsonl')) if 'x' not in r];cnt=collections.Counter()
for r in L:
    for i in set((r['ld'] or [])[:1]+[r['og']]):cnt[re.sub(r'\?.*$','',i)]+=1
BADI=re.compile(r'(?i)logo|favicon|placeholder|no-?image|fallback|default|open-?graph|social-?image|seo-image|share|\.svg|\.ico|/icons?/|campaign|manufacture|noimage')
C={};why=collections.Counter();PR={}
STOP=set('the and in with of for de la le a an new collection men women s mm cm eau parfum bag ring watch necklace bracelet earrings leather gold white black yellow rose pink blue green red silver steel pendant pendants earring stud ballet flat flats boot boots shoe shoes sneaker sneakers sandal sandals loafer loafers pump pumps dress coat jacket shirt top pants skirt sweater cardigan knit tote shoulder crossbody mini small medium large model wallet card holder case belt scarf hat cap clutch pouch lamp vase chair table sofa glass plate bowl cup tray candle diffuser diamond diamonds carnelian onyx pearl mother silk wool cotton cashmere calfskin lambskin suede canvas satin automatic chronograph date day solitaire band bangle brooch charm sunglasses frame eyeglasses edt edp toilette spray intense extrait no n'.split())
for r in L:
    p=P.get(r['id'])
    if not p or p['b'] in('van-cleef','belvedere'):continue
    t=nz(r['nm']+' '+re.sub(r'[|–-].*$','',r['ot']));own=[w for w in nz(p['n']) if w not in STOP and len(w)>1];url=Q(r['u']).lower();go=Q(r.get('go') or '').lower()
    if re.search('404|not found|찾을 수 없',r['ot'].lower()) or go.rstrip('/').count('/')<=3:why['not its page']+=1;continue
    if url.rstrip('/').split('/')[-1][-12:] not in go and not r['nm']:why['sent elsewhere']+=1;continue
    own2=own or [w for w in nz(p['n']) if len(w)>1];hit=len(set(own2)&set(t))/max(1,min(4,len(set(own2)))) if own2 else 0;hit=hit if own else hit*.62
    im=[i for i in (r['gal'] or r['ld'] or ([r['og']] if r['og'] else [])) if i.startswith('http') and not BADI.search(i.split('?')[0].rsplit('/',1)[-1]) and cnt[re.sub(r'\?.*$','',i)]<=1]
    if not im:why['no picture of its own']+=1;continue
    if not (r['nm'] or r['gal'] or re.search(r'(?i)product|/p/|watch|shop|collection',go)):why['not a product page']+=1;continue
    if hit<.6:why['name differs']+=1;continue
    C[p['id']]={'im':[[html.unescape(i),''] for i in im[:7]],'new':0};why['taken']+=1
    of=r.get('of') or [None,None]
    try:
        if not p.get('p') and of[0] and float(of[0])>0 and hit>=.7:PR[p['id']]=[float(of[0]),of[1],p['k'],r['nm'],p['n']]
    except ValueError:pass
json.dump(C,open('.work/lux/cand_np.json','w'),ensure_ascii=False);json.dump(PR,open('.work/lux/np_price.json','w'),ensure_ascii=False);print(len(C),dict(why));print(len(PR),list(PR.values())[:12]);print(collections.Counter(P[i]['b'] for i in C).most_common(40))
