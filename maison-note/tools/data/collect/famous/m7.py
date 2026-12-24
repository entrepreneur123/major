import sys,re,time,threading,html,json;sys.path[:0]=['.work/lux','.work'];import ck,fetch;ck.MAX=60_000_000
from urllib.parse import unquote as Q
def walk(b,roots,keep,skip=r'(?i)store|content|blog|image|categor|folder'):
    O=ck.op();W=list(roots);seen=set(W);L=[];n=0
    while W and n<14:
        u=W.pop(0);n+=1
        try:t=ck.get(O,u,30)[2]
        except Exception as e:print(b,'X',u[-60:],str(e)[:50],flush=True);continue
        X=[html.unescape(x) for x in re.findall(r'<loc>\s*(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?\s*</loc>',t)]
        if '<sitemapindex' in t:W+=[x for x in X if x not in seen and not re.search(skip,x.split('/')[-1])];seen|=set(X)
        else:L+=X
        time.sleep(1)
    L=[x for x in dict.fromkeys(L) if re.search(keep,Q(x))];open(f'.work/lux/map/{b}.txt','w').write('\n'.join(L)+'\n')
    if not L:print(b,0,flush=True);return
    u=L[len(L)//2];time.sleep(1)
    try:
        s,g,t=ck.get(O,u);x=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',re.sub(r'(?s)<(script|style)[^>]*>.*?</\1>',' ',t))));d=fetch.ld(t)
        print(b,len(L),Q(g)[-110:],json.dumps(d[:1],ensure_ascii=False)[:520],re.findall(r'(?:₩|KRW|[$]|€) ?[0-9][0-9.,]+',x)[:4],flush=True)
    except Exception as e:print(b,len(L),u[-80:],'X',e,flush=True)
J=[('zegna-us',['https://www.zegna.com/us-en.sitemap-index.xml'],r'product\.'),('rene-caovilla',['https://www.renecaovilla.com/sitemap_index.xml'],r'/kr/en/.*\.html'),('aquazzura',['https://www.aquazzura.com/sitemap/index.xml'],r'/us_en/'),('trudon',['https://trudon.com/sitemaps/sitemap_us_en.xml'],r'.'),('bo-us',['https://www.bang-olufsen.com/en/sitemap-en-us.xml'],r'.')]
T=[threading.Thread(target=walk,args=j,daemon=True) for j in J];[t.start() for t in T];t0=time.time();[t.join(max(.1,55-(time.time()-t0))) for t in T]
