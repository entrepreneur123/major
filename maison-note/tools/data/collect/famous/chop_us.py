# Chopard shows no price on its Korean pages; its US pages do, in the page's own product record (item_id = reference) -> .work/lux/chop_us.jsonl
import re,sys,json,time,urllib.parse;sys.path[:0]=['.work/lux','.work'];import ck,rob
LIM=float(sys.argv[1]);T0=time.time();Q=urllib.parse.unquote;F='.work/lux/chop_us.jsonl';enc=lambda u:urllib.parse.quote(Q(u),safe=":/?&=%,;+@!$'()*~#-._")
try:D={json.loads(l)['u'] for l in open(F)}
except FileNotFoundError:D=set()
U=[json.loads(l)['u'] for l in open('.work/lux/kr/chopard.jsonl')]+[p['src'] for p in map(json.loads,open('.work/cur.jsonl')) if p['b']=='chopard' and 'chopard.com' in (p.get('src') or '')];U=list(dict.fromkeys(U));O=ck.op();rb=ck.get(O,'https://www.chopard.com/robots.txt')[2];o=open(F,'a');bad=n=c=0
for u in U:
    if u in D or time.time()-T0>LIM:continue
    m=re.search(r'/([0-9A-Za-z-]{6,})\.html$',Q(u))
    if not m:continue
    v=enc(re.sub(r'chopard\.com/[a-z]{2}-[a-z]{2}/','chopard.com/en-us/',Q(u)))
    if not rob.allowed(rb,v,'catalog-facts-check')[0]:continue
    r=dict(u=u,ref=m[1])
    try:
        t=ck.get(O,v,25)[2];bad=0;ref=m[1].upper()
        for q in re.finditer(r'"event":"view_item".{0,400}?"value":"([\d.]+)".{0,300}?"item_id":"([^"]+)".{0,200}?"currency":"(\w+)","price":"([\d.]+)"',t.replace('&quot;','"'),re.S):
            if q[2].upper()==ref:r.update(p=float(q[4]),cur=q[3],v=v);n+=1;break
    except Exception as e:
        r['x']=str(e)[:40]
        if re.search('403|429',str(e)) or bad>8:print('stop',e,c,flush=True);break
        if '404' not in str(e):bad+=1;time.sleep(1);continue
    o.write(json.dumps(r)+'\n');o.flush();c+=1;time.sleep(1.1)
print('read',c,'prices',n,flush=True)
