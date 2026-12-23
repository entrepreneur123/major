# article pages of well-known cars: item number, info box, main picture (one page every 4 s)
import json,re,sys,os,urllib.parse,time;sys.path.insert(0,'tools/photos');import commons as C
C.GAP['en.wikipedia.org']=4.0;W='.work/g2/';J=lambda f:json.load(open(W+f))
L=[l.rstrip('\n').split('|') for l in open(W+'carx.txt') if '|' in l];IM=[];seen=set(json.load(open(W+'carh_done.json'))) if os.path.exists(W+'carh_done.json') else set()
def save(f,o):json.dump(o,open(W+f+'.t','w'),ensure_ascii=False);os.replace(W+f+'.t',W+f)
for t,mk in L:
    if t in seen:continue
    try:h=C.fetch('https://en.wikipedia.org/wiki/'+urllib.parse.quote(t.replace(' ','_'),safe=':/()\',!&'))
    except Exception as e:print(t,str(e)[:60],flush=True);time.sleep(40);continue
    seen.add(t)
    if not h:print('no page',t,flush=True);save('carh_done.json',sorted(seen));continue
    q=re.search(r'"wgWikibaseItemId":"(Q\d+)"',h);ti=re.search(r'"wgTitle":"((?:[^"\\]|\\.)*)"',h);ti=json.loads('"'+ti[1]+'"') if ti else t
    if not q:print('no item',t,flush=True);continue
    b={};i=re.search(r'<table class="infobox[^>]*>(.*?)</table>\s*(?=<(?:p|div|meta|figure|style|link|table|ul|section))',h,re.S);img=''
    if i:
        m=re.search(r'href="/wiki/File:([^"]+)"',i[1]);img=urllib.parse.unquote(m[1]).replace('_',' ') if m else ''
        for k,v in re.findall(r'<tr[^>]*>\s*<th[^>]*>(.*?)</th>\s*<td[^>]*>(.*?)</td>',i[1],re.S):
            v=re.sub(r'<sup.*?</sup>','',v,flags=re.S);v=re.sub(r'<(br|li|div)[^>]*>',' ; ',v);k=C.strip(k);v=re.sub(r'(\s*;\s*)+',' ; ',C.strip(v)).strip(' ;')
            if k and v and k not in b:b[k]=v[:220]
    u='http://www.wikidata.org/entity/'+q[1];Cc=J('cars1.json');R=J('wp.json');T=J('wp_titles.json')
    if u not in Cc:Cc[u]={'n':ti,'mk':mk,'img':img,'a':[],'b':[],'cls':[]}
    elif not Cc[u].get('img'):Cc[u]['img']=img
    R[u]={'t':ti,'b':b};T[u]=ti;save('cars1.json',Cc);save('wp.json',R);save('wp_titles.json',T);save('carh_done.json',sorted(seen))
    F=json.load(open(W+'files_carx.json')) if os.path.exists(W+'files_carx.json') else []
    f='File:'+(Cc[u].get('img') or img)
    if f!='File:' and f not in F:save('files_carx.json',F+[f])
print('done',len(seen))
