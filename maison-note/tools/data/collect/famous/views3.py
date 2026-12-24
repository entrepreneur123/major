# the whole gallery (and Montblanc's price) of pages read before gal.py existed -> .work/lux/views3/<house>.jsonl {u, gal, info}
import re,sys,json,time,threading,os,urllib.parse;sys.path[:0]=['.work/lux','.work'];import ck,rob,gal
LIM=float(sys.argv[1]);T0=time.time();Q=urllib.parse.unquote;os.makedirs('.work/lux/views3',exist_ok=True)
enc=lambda u:urllib.parse.quote(Q(u),safe=":/?&=%,;+@!$'()*~#-._")
def w(b):
    P=[json.loads(l) for l in open(f'.work/lux/kr/{b}.jsonl')];P=list(dict.fromkeys(p['u'] for p in P if not p.get('gal')))[::-1];f=f'.work/lux/views3/{b}.jsonl';D={json.loads(l)['u'] for l in open(f)} if os.path.exists(f) else set();o=open(f,'a');bad=c=0;O=ck.op()
    rb=ck.get(O,'https://'+P[0].split('/')[2]+'/robots.txt',15)[2]
    for u in P:
        if u in D or time.time()-T0>LIM or not rob.allowed(rb,enc(u),'catalog-facts-check')[0]:continue
        inf=None
        try:
            t=ck.get(O,enc(u),25)[2];bad=0
            if b=='montblanc':
                m=re.search(r'data-url-productInfo="([^"]+\.productinfo\.KR\.variants\.json)"',t)
                if m:
                    time.sleep(1)
                    try:inf=json.loads(ck.get(O,'https://www.montblanc.com'+m[1],20)[2])
                    except Exception as e:
                        if re.search('403|429',str(e)):print(b,'halt',str(e)[:50],c,flush=True);break
        except Exception as e:
            if '404' not in str(e):bad+=1
            if re.search('403|429',str(e)) or bad>6:print(b,'halt',str(e)[:50],c,flush=True);break
            time.sleep(1);continue
        i={k:{q:v.get(q) for q in('price','stock','sellable')}|{'col':((v.get('additionals') or {}).get('mtb') or {}).get('mainColorLabel')} for k,v in inf.items() if isinstance(v,dict)} if inf else None
        o.write(json.dumps({'u':u,'gal':gal.gallery(b,t,Q(u)),'info':i},ensure_ascii=False)+'\n');o.flush();c+=1;time.sleep(1.05)
    print(b,'views',c,flush=True)
T=[threading.Thread(target=w,args=(b,)) for b in sys.argv[2:]];[t.start() for t in T];[t.join() for t in T];print('END',flush=True)
