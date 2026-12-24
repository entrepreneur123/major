# product addresses from the sitemaps that the sites themselves name in robots.txt (few requests, one at a time per site)
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json,re,sys,time,gzip,html,urllib.request;sys.path.insert(0,'.work');import fetch,rob
from urllib.parse import urlparse,unquote
from concurrent.futures import ThreadPoolExecutor
R=json.load(open('.work/sp/_r.json'));SP={b for b,v in R.items() if any(isinstance(x[1],int) and x[1] for x in v)}
import subprocess
B=json.loads(subprocess.check_output(['node','-e',"import('./web/js/data.js').then(d=>process.stdout.write(JSON.stringify(d.BRANDS.map(b=>[b.id,b.web]))))"]));A=json.loads(subprocess.check_output(['node','-e',"import('./web/js/data.js').then(async d=>{await d.loadDetails();process.stdout.write(JSON.stringify(d.PRODUCTS.map(p=>[p.b,p.src])))})"]))
def raw(u):
    q=urllib.request.Request(u,headers={'User-Agent':fetch.UA,'Accept':'*/*','Accept-Encoding':'gzip'})
    with urllib.request.urlopen(q,timeout=25) as f:
        b=f.read(25_000_000)
        while b[:2]==b'\x1f\x8b':b=gzip.decompress(b)
        return b.decode('utf-8','replace')
KO=re.compile(r'(?i)(ko[-_]kr|kr[-_/]ko|/kr/|[-_]kr[-_.]|/ko/|korea|\bkr\.)');EN=re.compile(r'(?i)(en[-_]us|us[-_/]en|/us/|en[-_]gb|/uk/|en[-_]int|/int/|/en/|[-_]us[-_.]|usa)')
def w(x):
    b,web=x
    import os
    if b in SP or not web or os.path.exists(f'.work/sm/{b}.json') or b=='hermes':return
    hs=[urlparse(web).netloc]+list(dict.fromkeys(urlparse(s).netloc for pb,s in A if pb==b and s and urlparse(web).netloc.replace('www.','').split('.')[-2] in s));hs=list(dict.fromkeys(hs))[:2];res=[];log=[]
    for h in hs:
        try:t=fetch.get(f'https://{h}/robots.txt',12)[2]
        except Exception as e:log.append(f'{h} robots {str(e)[:30]}');continue
        S=re.findall(r'(?im)^sitemap:\s*(\S+)',t) or [f'https://{h}/sitemap.xml'];todo=sorted(S,key=lambda u:-(3*bool(KO.search(u))+2*bool(re.search('(?i)prod|pdp',u))+bool(EN.search(u))))[:3];n=0;seen=set()
        while todo and n<6:
            u=html.unescape(todo.pop(0));n+=1
            if u in seen or not rob.allowed(t,u)[0]:continue
            seen.add(u)
            try:x=raw(u)
            except Exception as e:log.append(f'{u[:60]} {str(e)[:30]}');time.sleep(1);continue
            L=[html.unescape(m) for m in re.findall(r'<loc>\s*(?:<!\[CDATA\[)?\s*(.*?)\s*(?:\]\]>)?\s*</loc>',x)]
            if '<sitemapindex' in x[:3000]:
                c=sorted(L,key=lambda u:-(3*bool(KO.search(u))+2*bool(re.search('(?i)prod|pdp',u))+bool(EN.search(u))));todo=c[:4]+todo
            else:res+=L if len(L)<6000 else ([u for u in L if KO.search(u)] or [u for u in L if EN.search(u)] or L)[:20000]
            time.sleep(1.2)
        if res:break
    json.dump(res,open(f'.work/sm/{b}.json','w'));return b,len(res),log[:3],res[len(res)//2:len(res)//2+1]
with ThreadPoolExecutor(40) as p:
    for r in p.map(w,B):
        if r:print(r[0],r[1],r[2] if not r[1] else '',(r[3] or [''])[0][:110],flush=True)
