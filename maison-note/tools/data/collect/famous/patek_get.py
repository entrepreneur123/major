# Patek Philippe: every current page of the site map + the Korean list price the page itself asks for (/api/price?market=KR); robots.txt allows both; one request at a time
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import re,json,time,os,urllib.request,urllib.parse,html
UA={'User-Agent':'catalog-facts-check/1.0','Accept':'text/html,application/json,*/*;q=0.8','Accept-Language':'en,ko;q=0.8'}
def g(u):
    with urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=20) as r:return r.read().decode('utf-8','replace')
S=g('https://www.patek.com/sitemap_en-us.xml');U=sorted(set(re.findall(r'<loc>([^<]+/en/(?:collection|accessor|jewel)[^<]+)</loc>',S)));open('.work/patek/urls.txt','w').write('\n'.join(re.findall(r'<loc>([^<]+)</loc>',S)))
U=[u for u in U if re.search(r'/[^/]*\d[^/]*$',u)];print(len(U),'pages',flush=True)
F='.work/patek/pages.jsonl';D={json.loads(l)['u'] for l in open(F)} if os.path.exists(F) else set();o=open(F,'a');bad=0
for u in U:
    if u in D:continue
    try:
        t=g(u);T2=time.time();x=html.unescape(re.sub(r'<[^>]+>',' · ',re.sub(r'(?s)<(script|style|noscript)[^>]*>.*?</\1>',' ',t)));x=re.sub(r'(\s*·\s*)+',' · ',x)
        ref=re.search(r'\\"watch\\":\{\\"permanentRef\\":\\"([^"\\]+)',t) or re.search(r'\\"permanentRef\\":\\"([^"\\]+)',t);ref=ref[1] if ref else u.split('/')[-1].upper()
        p=json.loads(g(f'https://www.patek.com/api/price?permanentRef={urllib.parse.quote(ref)}&locale=en&market=KR'));bad=0
        im=list(dict.fromkeys(b for a,b in re.findall(r'<img alt="([^"]*)"[^>]*?src="([^"]+)"',t) if a.upper()==ref.upper()))
        o.write(json.dumps(dict(u=u,ref=ref,p=p,x=x,ti=re.search(r'<title>([^<]*)',t)[1],im=list(dict.fromkeys(im))[:60]),ensure_ascii=False)+'\n');o.flush()
    except Exception as e:
        print(u,str(e)[:60],flush=True);bad+=1
        if re.search('403|429',str(e)) or bad>4:print('stop',flush=True);break
    time.sleep(.7)
# the pictures of the pages read before they were kept
H={json.loads(l)['ref'] for l in open('.work/patek/pics.jsonl')} if os.path.exists('.work/patek/pics.jsonl') else set();o2=open('.work/patek/pics.jsonl','a')
for l in list(open(F)):
    x=json.loads(l)
    if x['im'] or x['ref'] in H or '/movements/' in x['u']:continue
    try:
        t=g(x['u']);o2.write(json.dumps(dict(ref=x['ref'],im=list(dict.fromkeys(b for a,b in re.findall(r'<img alt="([^"]*)"[^>]*?src="([^"]+)"',t) if a.upper()==x['ref'].upper()))))+'\n');o2.flush()
    except Exception as e:
        print('pic',x['u'],str(e)[:50],flush=True)
        if re.search('403|429',str(e)):break
    time.sleep(.8)
print('END',flush=True)
