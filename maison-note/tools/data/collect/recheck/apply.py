# corrected names/kinds of older items -> tools/data/catalog/zzname2.patches.jsonl ; DROP -> .work/oldn/dropped.json
import json,glob,re,collections
CATS=json.load(open('.work/oh/cats.json'));A={}
for l in open('.work/cur.jsonl'):x=json.loads(l);A[x['id']]=x
OH={json.loads(l)['id'] for f in glob.glob('tools/data/catalog/oh*.products.jsonl') for l in open(f) if l.strip()}
K=json.load(open('.work/oldn/key.json'))
for f in glob.glob('.work/oldn/key[0-9]*.json'):K.update(json.load(open(f)))
OK=re.compile(r"^[가-힣A-Za-z0-9 &()\-/.,:'+~°À-ÿ×Ø%#]+$");st=collections.Counter();P={};D=[]
for f in sorted(glob.glob('.work/oldn/out*.tsv')):
    for l in open(f):
        q=[z.strip() for z in l.rstrip('\n').split('\t')]
        if len(q)<2 or q[0] not in K:st['bad line']+=1;continue
        x=A.get(K[q[0]])
        if not x:st['gone']+=1;continue
        if q[1]=='DROP':D.append([x['id'],x['n'],q[2] if len(q)>2 else '']);continue
        p={}
        if re.search('[가-힣]',q[1]) and 2<=len(q[1])<=60 and OK.match(q[1]):
            if q[1]!=x['k']:p['k']=q[1]
        else:st['odd name']+=1;print('odd',q)
        if len(q)>2 and q[2] in CATS and q[2]!=x['s']:
            if CATS[q[2]] not in('car','food','drink') or CATS[q[2]]==x['c']:
                p['s']=q[2]
                if CATS[q[2]]!=x['c']:p['c']=CATS[q[2]];p['z']=None
        if p:P[x['id']]=p;st['kind' if 's' in p else 'name']+=1
# SYSTEMATIC spellings, the same everywhere
def sysfix(x,k):
    k0=k;k=k.replace('투르비옹','투르비용').replace('조제핀','조세핀').replace('메노뜨','메노트')
    if x['b']=='a-lange-soehne':k=k.replace('랑게마틱','\0').replace('랑게','랑에').replace('\0','랑게마틱')
    if (P.get(x['id'],{}).get('s') or x['s'])=='glasses':k=re.sub(r'글라스(?!고)','안경',k)
    if re.search(r'(?i)pav[eé][- ]set',x['n']):k=k.replace('파베 세트','파베 세팅')
    if x['s'] in('scarf','twilly','muffler') and re.search('풀라르|풀라드',k):k=re.sub(r'\s*(풀라르|풀라드)','' if '스카프' in k else ' 스카프',k).strip()
    k=re.sub(r'\bx레이','엑스레이',k)
    return k
for i,x in A.items():
    k=P.get(i,{}).get('k',x['k']);z=sysfix(x,k)
    if z!=k and z and not i in OH:P.setdefault(i,{})['k']=z;st['spelling']+=1
HANDFIX={'chaumet-josephine-watches-collection':{'n':'Joséphine White gold watch, sapphire and diamonds W85187','k':'조세핀 화이트 골드 사파이어 다이아몬드 워치'},'diptyque-socle-paysage-pour-bougie-modele-classique':{'c':'home','s':'vase','z':None}}
for i,h in HANDFIX.items():P[i]={**P.get(i,{}),**h}
# one name per house
U=collections.Counter((x['b'],P.get(i,{}).get('k',x['k'])) for i,x in A.items())
for i,p in list(P.items()):
    if 'k' in p and U[(A[i]['b'],p['k'])]>1:
        st['double']+=1
        m=re.sub(r' ?[\d.]+%','',(A[i].get('spec') or {}).get('소재','')).split(', ')[0];z=f"{p['k']} ({m})" if m and m not in p['k'] else None
        if z and U[(A[i]['b'],z)]==0 and len(z)<=60:p['k']=z;U[(A[i]['b'],z)]+=1
        else:
            p.pop('k')
            if not p:P.pop(i)
json.dump(D,open('.work/oldn/dropped.json','w'),ensure_ascii=False);open('tools/data/catalog/zzname2.patches.jsonl','w').write('\n'.join(json.dumps({'id':i,'patch':p},ensure_ascii=False) for i,p in P.items())+'\n');print(len(P),dict(st),D)
