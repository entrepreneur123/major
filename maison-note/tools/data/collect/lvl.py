import json,collections,statistics as st
R=[json.loads(l) for l in open('.work/all.jsonl')];B=json.load(open('.work/brands_all.json'))
REF='celine maison-margiela saint-laurent gucci prada loewe balenciaga givenchy valentino burberry fendi bottega-veneta miu-miu dior chanel louis-vuitton alexander-mcqueen jil-sander'.split()
ref=collections.defaultdict(list);cat=collections.defaultdict(list);al=collections.defaultdict(list)
for p in R:
    if p['p']>0 and not p.get('end'):
        al[p['s']].append(p['p'])
        if p['b'] in REF:ref[p['s']].append(p['p']);cat[p['c']].append(p['p'])
rm={s:st.median(v) for s,v in ref.items() if len(v)>=5};am={s:st.median(v) for s,v in al.items()}
D=collections.defaultdict(lambda:[0,collections.Counter(),[],[]])
for p in R:
    d=D[p['b']];d[0]+=1;d[1][p['c']]+=1
    if p['p']>0 and not p.get('end'):
        d[2].append(p['p'])
        q=rm.get(p['s']) or am.get(p['s']);d[3].append(p['p']/q)
out={}
for b,(n,c,pr,ra) in D.items():out[b]=dict(n=n,c=c.most_common(1)[0][0],cs=dict(c),med=st.median(pr) if pr else 0,r=round(st.median(ra),2) if ra else None)
json.dump(out,open('.work/lvl.json','w'))
