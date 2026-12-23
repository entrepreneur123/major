'''who wears it, as the house's own page says it (words, size run, code): patches for what we had otherwise'''
import json,glob,re,collections
exec(open('.work/gcheck.py').read().split("print(cnt)")[0])
P={b[6]:b[5] for b in bad}
def leaf(v):
    s=[]
    for o in v.get('ld') or []:
        for z in o.get('hasVariant') or []:s.append((z.get('name') or '').split(' - ')[-1])
    return s
n=collections.Counter()
for f in glob.glob('.work/ox/pg/*.json'):
    b=f.split('/')[-1][:-5]
    for u,v in json.load(open(f)).items():
        x=U.get(u.replace('http://','https://').rstrip('/'))
        if not x or x['id'] in P or x['c'] in('home','beauty','food','watch'):continue
        e=''
        if b=='moschino':
            s=leaf(v)
            if '54' in s or '46' in s and '39' in s and '36' not in s or 'zza' in u or 'zzj' in u:e='M'
            elif '38' in s or 'aef262v2a' in u or re.search(r'aef\d{3}[ed]-',u):e='W'
        elif b=='giuseppe-zanotti':
            m=re.search(r'-([a-z])([a-z])\d{8}$',u)
            if m:e='M' if m[2]=='u' else 'W' if x['c']=='shoes' else ''
        elif b=='courreges':
            m=re.search(r'model is (1[.,]\d\d) ?m',str(v['tx']))
            if m:e='M' if float(m[1].replace(',','.'))>=1.84 else 'W' if float(m[1].replace(',','.'))<=1.8 else ''
            elif x['s']=='cap':e='U'
        elif b in('stephen-webster','valextra','asprey','serapian','barrie') and x['g']==['M'] and x['s'] not in('tie','cuff'):
            t=' '.join(str(z) for z in (v.get('me') or {}).values())
            if not re.search(r"(?i)(?<!wo)\bm[ae]n\b|men's",t):e='U'
        if e and x['g']!=[e]:P[x['id']]=e;n[b+' '+''.join(x['g'])+'->'+e]+=1
print(dict(n))
have={x['id'] for x in U.values()}
with open('tools/data/catalog/zzzgender.patches.jsonl','w') as o:
    for i in sorted(P):
        if i in have:o.write(json.dumps({'id':i,'patch':{'g':[P[i]]}},ensure_ascii=False)+'\n')
print(len(P),collections.Counter(P.values()))
