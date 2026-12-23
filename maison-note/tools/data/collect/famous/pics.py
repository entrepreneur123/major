# pictures (and facts) of the Vacheron Constantin, Panerai and Montblanc items that have none -> .work/probe/pics.jsonl ; one page at a time a site
import json,re,time,threading,sys,html,urllib.parse;sys.path.insert(0,'.work');import fetch;fetch.UA='catalog-facts-check/1.0'
Q=json.load(open('.work/probe/pic_in.json'));O=json.load(open('tools/photos/official.json'))
for l in open('tools/data/catalog/ko.products.jsonl'):
    p=json.loads(l)
    if p['b'] in('montblanc','vacheron-constantin') and p['id'] not in O:Q[p['b']][p['id']]=p['src']
import os
F='.work/probe/pics.jsonl';D={json.loads(l)['id'] for l in open(F)} if os.path.exists(F) else set();o=open(F,'a');L=threading.Lock()
KR={}
for b in('vacheron-constantin',):
    for l in open(f'.work/lux/kr/{b}.jsonl'):x=json.loads(l);KR[x['u']]=x
def w(b,U):
    bad=0
    for i,u in U.items():
        if i in D:continue
        if u in KR:
            x=KR[u];im=[a for a in x['im'] if 'vacdetail' in a] or ([x['og']['og:image']] if x['og'].get('og:image') else [])
            with L:o.write(json.dumps(dict(id=i,b=b,u=u,im=im[:6],x=''),ensure_ascii=False)+'\n');o.flush()
            continue
        try:
            t=fetch.get(urllib.parse.quote(u,safe=":/?&=%,;+@!$'()*~#-._"),20)[2];h='https://'+u.split('/')[2]
            if b=='montblanc':a=re.findall(r'(/content/dam/rcq/mtb/[^" ,]+?\.transform\.global_image_(?:540_2x|800)\.png)',t)
            else:a=re.findall(r'property="og:image"[^>]*content="([^"]+)"|content="([^"]+)"[^>]*property="og:image"',t);a=[x or y for x,y in a]+re.findall(r'(?:https://www\.vacheron-constantin\.com)?(/dam/rcq/vac/[^" ,]+?\.transform\.vacdetail\.png)',t)[:1]
            im=[];s=set()
            for z in a:
                k=re.sub(r'\.transform.*$','',z).split('/')[-1]
                if k not in s:s.add(k);im.append(z if z.startswith('http') else h+z)
            x=re.sub(r'(?s)<(script|style|noscript|svg|head)[^>]*>.*?</\1>',' ',t);x=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' · ',x)))
            with L:o.write(json.dumps(dict(id=i,b=b,u=u,im=im[:7],x=re.sub(r'(\s*·\s*)+',' · ',x)[:200000] if b!='montblanc' else ''),ensure_ascii=False)+'\n');o.flush()
            bad=0
        except Exception as e:
            bad+=1;print(b,i,str(e)[:50],flush=True)
            if re.search('403|429',str(e)) or bad>5:print(b,'stop',flush=True);return
        time.sleep(1.2)
    print(b,'END',flush=True)
T=[threading.Thread(target=w,args=(b,Q[b])) for b in Q];[t.start() for t in T];[t.join() for t in T]
