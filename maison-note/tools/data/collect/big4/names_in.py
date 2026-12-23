# lists for the people who read the Korean names: number, English, machine's Korean, kind, wearer, material/size, colours
import json,glob,collections,random
CUR=[json.loads(l) for l in open('.work/cur.jsonl')];EXA=collections.defaultdict(list)
for p in CUR:EXA[p['b']].append(p)
L=[json.loads(l) for f in sorted(glob.glob('tools/data/catalog/oy*.products.jsonl')) for l in open(f) if l.strip()];BN={}
for f in glob.glob('tools/data/catalog/*.brands.jsonl'):
    for l in open(f):
        if l.strip():b=json.loads(l);BN.setdefault(b['id'],b.get('n'))
OK=json.load(open('.work/oy/names/key.json')) if len(__import__('sys').argv)>1 else {};L=[x for x in L if x['src'] not in set(OK.values())];OFF=int(__import__('sys').argv[1]) if OK else 0;N=int(__import__('sys').argv[2]) if OK else 6;P=[[] for _ in range(N)];K=dict(OK);n=len(K);by=collections.defaultdict(list)
for x in L:by[x['b']].append(x)
random.seed(3)
for b,l in sorted(by.items(),key=lambda z:-len(z[1])):
    w=min(range(N),key=lambda i:sum(1 for y in P[i] if y[0]!='#'));P[w].append(f'## brand {b}')
    ks={x['s'] for x in l};ex=[p for p in EXA[b] if p['s'] in ks];random.shuffle(ex);ex=ex[:6]
    for p in ex:P[w].append(f"#example\t{p['n']}\t{p['k']}\t{p['s']}")
    for x in l:
        n+=1;K[str(n)]=x['src'];s=x.get('spec') or {}
        P[w].append('\t'.join([str(n),x['n'],x['k'],x['s'],x['g'][0],' / '.join(str(s[q]) for q in('소재','크기') if q in s),','.join(x.get('cl') or [])]))
for i,l in enumerate(P):open(f'.work/oy/names/in{i+1+OFF}.tsv','w').write('\n'.join(l)+'\n')
json.dump(K,open('.work/oy/names/key.json','w'));print(n,[sum(1 for y in l if y[0]!='#') for l in P])
