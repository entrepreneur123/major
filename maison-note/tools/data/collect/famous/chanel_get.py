# Chanel, official Korean site: product facts of the pages listed in its own sitemap (robots.txt allows them); one page at a time
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import urllib.request,re,json,time,gzip,sys,html,os
UA='catalog-facts-check/1.0';D='.work/lux/'
U=[l.strip() for l in open(D+'ckr.urls') if re.search(r'/kr/[a-z-]+/p/',l) and not re.search('PODIUM|COMMERCIAL|/look-',l)]
rank={'fashion':0,'fine-jewelry':1,'watches':1,'eyewear':3,'fragrance':2,'makeup':4,'skincare':4}
# one page a group first: same model number (first letters and figures) and same address words
def grp(u):
    x=u.rstrip('/').split('/');c=re.match(r'[A-Z]*\d{4,5}',x[-2]) if x[4]in('fashion','eyewear') else None
    return (x[4],c[0] if c else '',x[-1])
def pri(u):
    x=u.split('/');c=x[6]
    if x[4]=='fashion':return 0 if re.match(r'A(S\d|\d)',c) else 2 if c.startswith('G') else 3 if c.startswith('AP') else 4 if c.startswith('P') else 5 if c.startswith('AB') else 6
    return {'fine-jewelry':1,'watches':1,'fragrance':7,'skincare':8,'makeup':8,'eyewear':9}.get(x[4],9)
import collections
G=collections.Counter();O=[]
for u in U:G[grp(u)]+=1;O.append((G[grp(u)]>1,pri(u),u))
O.sort(key=lambda x:x[:2]);U=[u for a,b,u in O if not a or u.split('/')[4]in('fashion','fine-jewelry','watches')]
have={json.loads(l)['u'] for l in open(D+'chanel.jsonl')} if os.path.exists(D+'chanel.jsonl') else set()
out=open(D+'chanel.jsonl','a');bad=0
for n,u in enumerate(U):
    if u in have:continue
    t0=time.time()
    try:
        r=urllib.request.Request(u,headers={'User-Agent':UA,'Accept':'text/html','Accept-Language':'ko-KR,ko;q=0.9','Accept-Encoding':'gzip'})
        with urllib.request.urlopen(r,timeout=12) as f:
            b=f.read();b=gzip.decompress(b) if f.headers.get('Content-Encoding')=='gzip' else b
            if f.geturl().rstrip('/')!=u.rstrip('/') and '/p/' not in f.geturl():
                out.write(json.dumps({'u':u,'gone':f.geturl()})+'\n');out.flush();time.sleep(.3);continue
        t=b.decode('utf-8','replace');ld=[]
        for m in re.findall(r'<script[^>]*ld\+json[^>]*>(.*?)</script>',t,re.S):
            try:x=json.loads(m,strict=False)
            except Exception:continue
            if x.get('@type') in('Product','ProductGroup','BreadcrumbList'):ld.append(x)
        og=dict(re.findall(r'<meta (?:property|name)="(og:[^"]+)" content="([^"]*)"',t))
        dim=re.findall(r'data-test="strPanelDetailLabel"[^>]*>([^<]*)</h3>(.*?)(?=<h3|</section|</ul>)',t,re.S);dl=re.findall(r'<(?:dt|h3|h4)[^>]*>([^<]{1,40})</(?:dt|h3|h4)>\s*<(?:dd|p|div)[^>]*>([^<]{1,300})<',t)
        out.write(json.dumps({'u':u,'ld':ld,'og':{k:html.unescape(v) for k,v in og.items()},'dl':dl[:40],'sec':round(time.time()-t0,1),'dim':[[a,re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',b)).strip()[:300]] for a,b in dim][:30]},ensure_ascii=False)+'\n');out.flush();bad=0
    except urllib.error.HTTPError as e:
        out.write(json.dumps({'u':u,'err':e.code})+'\n') if e.code in(404,410) else None
        if e.code in(403,429):
            bad+=1;print(n,e.code,u,flush=True)
            if bad>2:print('STOP');break
            time.sleep(60);continue
    except Exception as e:print(n,str(e)[:80],u,flush=True)
    time.sleep(.3)
print('END',n,len(U),flush=True)
