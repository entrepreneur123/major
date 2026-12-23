import json,sys,random,re
random.seed(int(sys.argv[2]));n=int(sys.argv[3]);W=int(sys.argv[4])
cl=lambda s:re.sub(r'\s+',' ',re.sub(r'(\s\.)+\s',' · ',' '+s+' ')).strip(' ·')
for b in sys.argv[1].split(','):
    O=json.load(open(f'.work/oh/pg/{b}.json'))
    for u,v in random.sample(list(O.items()),min(n,len(O))):
        o=(v['ld'] or [{}])[0] or {};T=cl(v['tx']);i=T.find(v['h1'][:20]) if v['h1'] else 0
        k=sys.argv[5] if len(sys.argv)>5 else ''
        if k:
            m=re.search(k,T);i=m.start() if m else 0
        print('==',b,u[-90:],'| h1',v['h1'][:50],'| ti',v['ti'][:90],'| im',len(v.get('im') or []),(v.get('im') or [''])[:1],'og',(v['me'].get('og:image') or '')[:120],'\n   D:',str(o.get('description') or v['me'].get('og:description'))[:260],'\n   T:',T[max(i,0):max(i,0)+W])
