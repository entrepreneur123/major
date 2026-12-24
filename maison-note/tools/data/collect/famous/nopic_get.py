# items without a picture whose own page is on a site that answers: the page once more, for its product picture (and price) -> .work/lux/nopic.jsonl
import json,re,time,threading,sys,html,collections,os;sys.path[:0]=['.work/lux','.work'];import ck,rob,fetch,gal
from urllib.parse import unquote as Q,quote,urlparse
LIM=float(sys.argv[1]);T0=time.time();F='.work/lux/nopic.jsonl'
REF=re.compile(r'hermes|dior\.com|fendi|guerlain|louisvuitton|gucci|celine|bulgari|tods|rogervivier|louboutin|fred\.com|loropiana|cucinelli|rimowa|berluti|ysl|macallan|tagheuer|damiani|zenith|jacquemus|le-?labo|sisley|ralphlauren|goyard|pucci|fusalp|loewe|ssense|farfetch|net-a-porter|24s|mytheresa|jomalone|mulberry|cultbeauty|lookfantastic|kurly|wikimedia|wikipedia|santoni|sothebys|christies|levelshoes|modaoperandi|nordstrom|harryrosen|pursebop|bluemercury|ssfshop|autoview|zdnet|openers|monochrome|fratello|thejewelleryeditor|watchonista|vogue|hodinkee|elle|mirror|news|naver|saks|bergdorf|neiman|cettire|matches|braun-hamburg|giglio|italist|luisaviaroma')
BUSY={'www.prada.com','www.valentino.com','www.montblanc.com','www.dolcegabbana.com','kr.burberry.com','www.chopard.com','www.boucheron.com','www.omegawatches.co.kr','www.saint-louis.com','www.missoni.com','www.courreges.com','www.rolex.com','www.graff.com','www.buccellati.com','www.messika.com','us.jimmychoo.com','www.davidyurman.com','www.fredericmalle.co.kr'}
try:D={json.loads(l)['id'] for l in open(F)}
except FileNotFoundError:D=set()
H=collections.defaultdict(list)
for p in map(json.loads,open('.work/cur.jsonl')):
    u=p.get('src') or '';h=urlparse(u).netloc
    if h and not p['ph'] and p['id'] not in D and not REF.search(h) and not(h in BUSY and '-a' not in sys.argv):H[h].append(p)
L_=threading.Lock();o=open(F,'a');C=collections.Counter()
def w(h):
    O=ck.op()
    try:rb=ck.get(O,f'https://{h}/robots.txt',12)[2]
    except Exception:rb=''
    bad=0
    for p in H[h]:
        if time.time()-T0>LIM:return
        u=quote(Q(p['src']),safe=":/?&=%,;+@!$'()*~#-._")
        if rb and not rob.allowed(rb,u,'catalog-facts-check')[0]:continue
        r=dict(id=p['id'],u=u)
        try:
            s,g,t=ck.get(O,u,20);bad=0;ld=fetch.ld(t);d=ld[0] if ld else {};og=dict((a,html.unescape(z)) for a,z in re.findall(r'<meta[^>]+(?:property|name)="((?:og|product):[^"]+)"[^>]+content="([^"]*)"',t)+[(b,a) for a,b in re.findall(r'<meta[^>]+content="([^"]*)"[^>]+(?:property|name)="((?:og|product):[^"]+)"',t)]);I=d.get('image') or [];I=I if isinstance(I,list) else [I];I=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in I]
            of=d.get('offers') or {};of=of[0] if isinstance(of,list) and of else of
            r.update(go=g,ld=[i for i in I if isinstance(i,str)][:8],nm=str(d.get('name') or '')[:80],og=og.get('og:image',''),ot=og.get('og:title','')[:90],of=[of.get('price') or of.get('lowPrice'),of.get('priceCurrency')] if isinstance(of,dict) else None,gal=gal.gallery(p['b'],t,Q(g)));C['ok']+=1
        except Exception as e:
            r['x']=str(e)[:50];C['x']+=1
            if re.search('403|429',str(e)):
                with L_:print(h,'refuses',len(H[h]),flush=True)
                return
            if '404' not in str(e) and '410' not in str(e):
                bad+=1
                if bad>3:return
                time.sleep(1);continue
        with L_:o.write(json.dumps(r,ensure_ascii=False)+'\n');o.flush()
        time.sleep(1.1)
import queue
q=queue.Queue();[q.put(h) for h in sorted(H,key=lambda h:-len(H[h]))]
def run():
    while time.time()-T0<LIM:
        try:h=q.get_nowait()
        except queue.Empty:return
        try:w(h)
        except Exception as e:print(h,'!',e,flush=True)
T=[threading.Thread(target=run,daemon=True) for _ in range(40)];[t.start() for t in T];[t.join(max(1,LIM+15-(time.time()-T0))) for t in T];print(len(H),'hosts',sum(map(len,H.values())),'items',dict(C),q.qsize(),'left',flush=True)
