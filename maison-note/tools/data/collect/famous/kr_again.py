# the other views of an item: kr_big.py kept the first 60 picture addresses of a page, and on these sites the menu fills them. Once more, only the pictures that carry the item's own reference -> .work/lux/views/<house>.jsonl
import re,sys,json,time,threading,os,urllib.parse;sys.path.insert(0,'.work');import fetch,rob;fetch.UA='catalog-facts-check/1.0'
LIM=float(sys.argv[1]);T0=time.time();Q=urllib.parse.unquote;os.makedirs('.work/lux/views',exist_ok=True);LOG='.work/lux/kr_big.log';N0=len(open(LOG).read())
enc=lambda u:urllib.parse.quote(Q(u),safe=":/?&=%,;+@!$'()*~#-._")
def own(b,u,t):
    u=Q(u);t=t.replace('\\u002F','/').replace('\\/','/');L=list(dict.fromkeys(re.findall(r'https?:[^"\'\s\\<>]+?\.(?:jpe?g|png|webp|avif)[^"\'\s\\<>]*',t)))
    if b=='miu-miu':
        m=re.search(r'/([A-Z0-9]{5,}_[A-Z0-9]+_F[0-9A-Z]{4})',u);return list(dict.fromkeys(re.sub(r'/_jcr_content.*$','',i) for i in L if m and '/'+m[1] in i))[:12]
    m=re.search(r'([A-Z0-9]{12,})\.html$',u);o={}
    for i in L:
        q=re.search(r'\.dam\.kering\.com/asset/[^/]+/(?:Medium|eCom|Original-Ecom)/'+(m[1] if m else '~')+r'_([A-Z]+\d?)\.jpg',i)
        if q and(q[1] not in o or '/Medium/' in i):o[q[1]]=re.sub('/(eCom|Original-Ecom)/','/Medium/',i)
    return list(o.values())
def w(b):
    while time.time()-T0<LIM and not re.search(r'(?m)^'+b+r' (read|stop)',open(LOG).read()[N0:]):time.sleep(5)
    P=[json.loads(l)['u'] for l in open(f'.work/lux/kr/{b}.jsonl')];P=list(dict.fromkeys(P));f=f'.work/lux/views/{b}.jsonl';D={json.loads(l)['u'] for l in open(f)} if os.path.exists(f) else set();o=open(f,'a');bad=c=0
    rb=fetch.get('https://'+P[0].split('/')[2]+'/robots.txt',15)[2]
    for u in P:
        if u in D or time.time()-T0>LIM or not rob.allowed(rb,enc(u),'catalog-facts-check')[0]:continue
        try:t=fetch.get(enc(u),20)[2];bad=0
        except Exception as e:
            if '404' not in str(e):bad+=1
            if re.search('403|429',str(e)) or bad>6:print(b,'halt',str(e)[:50],c,flush=True);break
            time.sleep(1);continue
        o.write(json.dumps({'u':u,'im':own(b,u,t)},ensure_ascii=False)+'\n');o.flush();c+=1;time.sleep(1.1)
    print(b,'views',c,flush=True)
T=[threading.Thread(target=w,args=(b,)) for b in sys.argv[2:]];[t.start() for t in T];[t.join() for t in T];print('END',flush=True)
