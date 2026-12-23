import json,glob
D={d[0] for d in json.load(open('.work/oldn/dropped.json'))};n=0
for f in glob.glob('tools/data/catalog/*.products.jsonl')+glob.glob('tools/data/catalog/*.patches.jsonl'):
    L=open(f).read().split('\n');K=[l for l in L if not(l.strip() and json.loads(l)['id'] in D)]
    if len(K)!=len(L):n+=(len(L)-len(K))*('products' in f);open(f,'w').write('\n'.join(K))
A=set(json.load(open('.work/oldn/dropped_all.json'))) if __import__('os').path.exists('.work/oldn/dropped_all.json') else set();json.dump(sorted(A|D),open('.work/oldn/dropped_all.json','w'))
print('removed',n,'of',len(D),'all',len(A|D))
