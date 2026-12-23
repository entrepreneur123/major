# main picture of the article of the cars that have none yet (one page every 4 s)
import json,re,sys,os,urllib.parse,time;sys.path.insert(0,'tools/photos');import commons as C
C.GAP['en.wikipedia.org']=4.0;W='.work/g2/';J=lambda f:json.load(open(W+f))
K=set(open('.work/keep.txt').read().split());have=J('car_pics.json');G=[json.loads(l) for l in open('tools/data/catalog/g2car.products.jsonl')]
need={x['src'] for x in G if x['b'] in K and x['id'] not in have};Cc=J('cars1.json');T=J('wp_titles.json');A=[(u,T.get(u) or c['n']) for u,c in Cc.items() if not c.get('img') and ('https://en.wikipedia.org/wiki/'+urllib.parse.quote((T.get(u) or c['n']).replace(' ','_')) in need or True)]
D=set(J('carimg_done.json')) if os.path.exists(W+'carimg_done.json') else set();F=J('files_carx.json');print(len(need),len(A),flush=True)
for u,t in A:
    if u in D or Cc[u]['mk'] in('Daimler Company','Packard','Volvo Cars','Infiniti','Horch','Isotta Fraschini','Lancia','Alfa Romeo'):continue
    try:h=C.fetch('https://en.wikipedia.org/wiki/'+urllib.parse.quote(t.replace(' ','_'),safe=':/()\',!&'))
    except Exception as e:print(t,str(e)[:60],flush=True);time.sleep(40);continue
    D.add(u);i=(h or '').find('<table class="infobox');m=re.search(r'href="(?:https?://en\.wikipedia\.org)?/wiki/File:([^"]+)"',h[i:i+6000]) if i>=0 else None
    if m:Cc[u]['img']=urllib.parse.unquote(m[1]).replace('_',' ').replace('&amp;','&');F.append('File:'+Cc[u]['img'])
    else:print('none',t,flush=True)
    for f,o in(('cars1.json',Cc),('files_carx.json',F),('carimg_done.json',sorted(D))):json.dump(o,open(W+f+'.t','w'),ensure_ascii=False);os.replace(W+f+'.t',W+f)
print('done',len(D))
