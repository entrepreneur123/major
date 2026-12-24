# Level Shoes (Chalhoub Group, Dubai: the authorised shop of the houses whose own sites refuse to be read): a shelf page carries up to 100 products with article number, list price, colour and pictures -> .work/lux/level/list.jsonl, then the pages of what no shelf showed -> page.jsonl. One page at a time
import sys,re,json,time,html,os,collections;sys.path[:0]=['.work/lux','.work'];import ck,rob,fetch;ck.MAX=90_000_000
LIM=float(sys.argv[1]);T0=time.time();B=sys.argv[2:];os.makedirs('.work/lux/level',exist_ok=True);F='.work/lux/level/list.jsonl';O=ck.op();rb=ck.get(O,'https://www.levelshoes.com/robots.txt',15)[2];ok=lambda u:rob.allowed(rb,u,'catalog-facts-check')[0]
X=[l.strip() for l in open('.work/lux/map/levelshoes.txt')];S=collections.defaultdict(list)
for u in X:
    m=re.search(r'levelshoes\.com/(?:(women|men|kids)/)?brands/([a-z0-9-]+?)(?:\.html|/(.*))?$',u)
    if m and m[1]!='kids' and not re.search('kids|baby|girl|boy',u):S[m[2]].append(u)
try:D={};[D.__setitem__(r['vpn'],1) for r in map(json.loads,open(F))]
except FileNotFoundError:D={}
SEEN=set(open('.work/lux/level/urls.txt').read().split()) if os.path.exists('.work/lux/level/urls.txt') else set();o=open(F,'a');su=open('.work/lux/level/urls.txt','a');bad=0
def pl(t):
    m=re.search(r'(?s)<script id="__NEXT_DATA__"[^>]*>(.*?)</script>',t);R=json.loads(m[1])['props']['pageProps']['__APOLLO_STATE__']['ROOT_QUERY'];return next(v for k,v in R.items() if k.startswith('_productList'))
for b in B:
    L=sorted(S.get(b,[]),key=lambda u:-u.count('/'));L=[u for u in L if '/women/' in u or '/men/' in u] or L;n0=len(D);c=0
    for u in L:
        if u in SEEN or time.time()-T0>LIM or bad>5:continue
        v=u+'?page=2'
        if not ok(v):continue
        try:P=pl(ck.get(O,v,40)[2]);bad=0
        except Exception as e:
            bad+=1;print(b,u[-60:],repr(e)[:80],flush=True)
            if re.search('403|429',str(e)):bad=9
            time.sleep(2);continue
        for p in P['products']:
            if p.get('vpn') in D:continue
            D[p['vpn']]=1;a=p.get('analytics') or {};o.write(json.dumps(dict(vpn=p['vpn'],b=b,brand=p.get('brandName'),n=p.get('name'),col=p.get('color'),op=p.get('rawOriginalPrice'),sp=p.get('rawSalePrice'),g=a.get('gender'),c1=a.get('category1'),c2=a.get('category2'),c3=a.get('category3'),im=[re.sub(r'\?ts=.*','',z['url']) for z in p.get('imagePreviewGallery') or []] or [re.sub(r'\?ts=.*','',(p.get('image') or {}).get('url') or '')],u=(p.get('action') or {}).get('url'),st=p.get('isInStock'),ty=p.get('productType'),age=p.get('ageGroupLabel'),sty=p.get('eComStyle'),bd=[z.get('text') for z in (p.get('badges') or [])+(p.get('bottomBadges') or [])]),ensure_ascii=False)+'\n')
        o.flush();su.write(u+'\n');su.flush();c+=1;time.sleep(1.4)
    print(b,c,'shelves',len(D)-n0,'products',flush=True)
print('END',len(D),flush=True)
