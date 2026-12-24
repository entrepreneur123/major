# two entries of a house with the same first picture: the same piece when the names agree but for a colour or a metal and the prices do; -v lists what is left alone
import json,re,collections,sys
P=[json.loads(l) for l in open('.work/cur.jsonl')];O=json.load(open('tools/photos/official.json'));I={p['id']:p for p in P}
NO={'boodles','asprey','cutler-and-gross','roger-dubuis','graff','piaget','testoni','charbonnel-walker','gurhan'} # looked at: other metals, sizes or editions with a borrowed picture
YES=[l.split() for l in open('.work/lux/samepic_yes.txt') if l.strip()] # looked at one by one: kept dropped
g=collections.defaultdict(list)
for p in P:
    if O.get(p['id']) and p['c'] not in('car','drink'):g[(p['b'],p['c'],O[p['id']][0][0])].append(p)
SIZE=re.compile(r'(?i)^(\d.*|스몰|미디엄|라지|미니|맥시|엑스트라|핑키|아시아|핏|세트|쇼트|롱|마이크로|나노|small|medium|large|mini|xs|s|m|l|xl|pm|mm|gm|asia|fit|set|short|long|extra|pinky|micro|nano|bb|refill|리필|cm|ml|moon|문|double|더블|single|싱글|half|full|jacket|suit|pants|skirt|top)$')
def tk(t,b):
    t=re.sub(r'\([^()]*\)',' ',t).lower().replace('옐로우','옐로').replace('플래티늄','플래티넘').replace('숏','쇼트')
    return [w for w in re.findall(r'[a-z가-힣]+|\d+(?:\.\d+)?',t) if w not in('티파니','tiffany','the','and','in','with','of','및','드','de','by',b)]
M=[];K=[];krw=lambda z:bool(z.get('p') and not z.get('fp'))
rank=lambda p:(0 if not p.get('fx') else 1,0 if krw(p) else 1 if p.get('p') else 2,-len(p.get('spec',{})),len(p['id']))
for (b,c,u),l in g.items():
    if len(l)<2:continue
    l.sort(key=rank);k=l[0]
    for p in l[1:]:
        r=(p.get('p') or 0)/k['p'] if k.get('p') and p.get('p') else None
        price=k.get('p')==p.get('p') or (krw(k)!=krw(p)) and r and .5<r<1.5 or not k.get('p') or not p.get('p');ok=False
        for f in('k','n'):
            a,d=set(tk(k[f],b)),set(tk(p[f],b))
            if f=='n':a,d=({w for w in z if not re.fullmatch(r'[a-z]*\d[a-z0-9]{5,}',w)} for z in(a,d))
            x=(a|d)-(a&d) if a<=d or d<=a else None
            if x is not None and min(len(a),len(d))>=2 and not any(SIZE.match(w) for w in x):ok=True
        if c=='watch' and re.findall(r'[A-Z]{3,}\d{4,}',k['k'])!=re.findall(r'[A-Z]{3,}\d{4,}',p['k']):ok=False
        (M if price and ok and b not in NO else K).append((k,p))
M+=[(I[a],I[b]) for a,b in YES if a in I and b in I and not any(m[1]['id']==b for m in M)]
F='tools/data/catalog/level.json';D=json.load(open(F));W='the same piece stands under another entry';X={}
for k,p in M:
    if D['items'].get(k['id']):continue
    D['items'][p['id']]=W
    if krw(p) and not krw(k):X[k['id']]={'p':p['p'],'pAt':p['pAt'],'pSrc':p['pSrc'],'np':None,'fp':None,'src':p['src']}
    if k.get('fx') and set(p.get('spec',{}))-set(k.get('spec',{})):X.setdefault(k['id'],{})['spec']=dict(list({**p['spec'],**k.get('spec',{})}.items())[:9])
json.dump(D,open(F,'w'),ensure_ascii=False,indent=0);open(F,'a').write('\n')
Z='tools/data/catalog/zzzfix.patches.jsonl';L=[l if l.endswith('\n') else l+'\n' for l in open(Z) if l.strip()]
open(Z,'w').write(''.join(L)+''.join(json.dumps({'id':i,'patch':z},ensure_ascii=False)+'\n' for i,z in X.items()))
print(len(M),'merged',len(X),'fuller',[(i,z.get('p')) for i,z in X.items() if 'p' in z])
if '-v' in sys.argv:
    for k,p in K:print(k['b'],'|',k['k'][:44],k.get('p'),'|',p['k'][:44],p.get('p'),'|',k['id'],p['id'])
