import json,glob,re,collections
# what we hold without the wearer patches themselves
I={};U={}
for f in glob.glob('tools/data/catalog/*.products.jsonl'):
    for l in open(f):
        x=json.loads(l);I[x['id']]=x
for f in sorted(glob.glob('tools/data/catalog/*.patches.jsonl')):
    if 'zzzgender' in f:continue
    for l in open(f):
        if l.strip():
            x=json.loads(l)
            if x['id'] in I and 'g' in x['patch']:I[x['id']]['g']=x['patch']['g']
for x in I.values():
    u=x.get('src')
    if isinstance(u,str):U[u.replace('http://','https://').rstrip('/')]=x
P=glob.glob('.work/ox/pg/*.json')+glob.glob('.work/ow/pg/*.json')+glob.glob('.work/oh/pg/*.json')+glob.glob('.work/nh/pg/*.json')+glob.glob('.work/g2/pg/*.json')
cnt=collections.Counter();bad=[];seen=set()
for f in P:
    d=json.load(open(f))
    for u,v in d.items():
        if u in seen:continue
        seen.add(u);x=U.get(u.replace('http://','https://').rstrip('/'))
        if not x:cnt['nomatch']+=1;continue
        me=' '.join(str(z) for k,z in (v.get('me') or {}).items() if 'image' not in k)
        t=me+' '+str(v.get('tx') or '')[:400]
        both=re.search(r"(?i)\b(wom[ae]n (and|or|&) m[ae]n|m[ae]n (and|or|&) wom[ae]n|unisex)\b",t)
        W=len(re.findall(r"(?i)\b(?:for|clothing|shoes|accessories|bags) (?:a )?wom[ae]n\b|\bwomen['’]?s\b|\bladies['’]|\. women \. ",t));M=len(re.findall(r"(?i)\b(?:for|clothing|shoes|accessories|bags) (?:a )?m[ae]n\b|(?<!wo)\bmen['’]s\b|\. men \. ",t))
        if re.search(r'(?i)/(women|woman|donna|femme|ladies)s?[/-]',u):W+=3
        if re.search(r'(?i)/(men|man|uomo|homme)s?[/-]',u):M+=3
        e='W' if W and not M else 'M' if M and not W else ''
        if both:e='U' if not re.search(r'(?i)/(wo)?m[ae]n/',u) else e
        if both and (x['b'] in('maison-michel','chaumet','ulysse-nardin') or x['id'].endswith('for-men')) or both and re.search('eyewear for men and women|colorways for men and women',t):e=''
        if not e:continue
        cnt['ev']+=1;g=''.join(x['g']);cnt['ok' if g==e else g+'->'+e]+=1
        if g!=e:bad.append((x['b'],x['c'],x['s'],x['n'][:50],g,e,x['id'],f.split('/')[1]))
print(cnt);json.dump(bad,open('.work/ox/gbad.json','w'),ensure_ascii=False)
B=collections.defaultdict(collections.Counter)
for b in bad:B[b[7]+' '+b[0]+' '+b[1]][b[4]+'->'+b[5]]+=1
for b,c in sorted(B.items()):print(b,dict(c),end='; ')
