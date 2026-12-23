# list prices the houses' Korean pages load beside the page itself: Audemars Piguet (home.price.<ref>.kr.json, robots: 5 s between requests), Vacheron Constantin, Panerai, Montblanc (<page>.productinfo.KR.variants.json)
import sys,json,re,time,threading,os,urllib.parse;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
CUR=[json.loads(l) for l in open('.work/cur.jsonl')]+[json.loads(l) for l in open('tools/data/catalog/ko.products.jsonl')]
nz=lambda t:re.sub(r'[^a-z0-9]','',t.lower())
def w(b,dl):
    F=f'.work/probe/price_{b}.jsonl';D={json.loads(l)['c'] for l in open(F)} if os.path.exists(F) else set();o=open(F,'a');bad=0
    M=[l.strip() for l in open(f'.work/lux/map/{b}.txt') if l.strip()];K=[json.loads(l)['u'] for l in open(f'.work/lux/kr/{b}.jsonl')]
    M=['https://'+u if u.startswith('www') else u for u in M]
    if b=='audemars-piguet':
        J={}
        for t in M+K+[p.get('src') or '' for p in CUR if p['b']==b]+[p['n'] for p in CUR if p['b']==b]:
            for m in re.findall(r'(\d{5}[A-Z]{2}\.[A-Z0-9]{2}\.[A-Z0-9]{4,6}\.\d{2})',t.upper()):J[m]=f'https://www.audemarspiguet.com/kr/ko/home.price.{m}.kr.json'
        # those of the app first, then the rest of the site map
        app=' '.join((p.get('src') or '')+p['n'] for p in CUR if p['b']==b).upper();J=sorted(J.items(),key=lambda x:x[0] not in app)
    else:
        want=nz(' '.join((p.get('src') or '')+' '+p['n']+' '+json.dumps(p.get('spec') or {},ensure_ascii=False) for p in CUR if p['b']==b));J={}
        rx={'vacheron-constantin':r'/([0-9a-z]+-[0-9a-z-]+)\.html$','panerai':r'(pam\d+)','montblanc':r'/(mb\d+)'}[b]
        for u in M:
            m=re.search(rx,u)
            if m and '/kr/ko/' in u and (nz(m[1]) in want or (b!='montblanc' and nz(m[1])[:9] in want)):J[m[1]]=u
        for u in K:
            m=re.search(rx,u)
            if m:J[m[1]]=u
        J=[(c,re.sub(r'\.html$','',u)+'.productinfo.KR.variants.json') for c,u in J.items()]
    print(b,len(J),'to ask',flush=True)
    for c,u in J:
        if c in D:continue
        try:
            t=fetch.get(urllib.parse.quote(u,safe=':/%.-_~'),15)[2];o.write(json.dumps(dict(c=c,u=u,j=json.loads(t)),ensure_ascii=False)+'\n');o.flush();bad=0
        except Exception as e:
            bad+=1;print(b,c,str(e)[:50],flush=True)
            if '429' in str(e) or '403' in str(e) or bad>6:print(b,'stop',flush=True);return
        time.sleep(dl)
    print(b,'END',flush=True)
T=[threading.Thread(target=w,args=a) for a in(('audemars-piguet',5),('vacheron-constantin',1.3),('panerai',1.3),('montblanc',1.5))]
[t.start() for t in T];[t.join() for t in T]
