import json,re
I=json.load(open('.work/ox/w.json'));A={x['id']:x for x in map(json.loads,open('.work/cur.jsonl'))};TW=json.load(open('.work/tw.json'))
P={}
def pt(i,**k):P.setdefault(i,{}).update(k)
n=lambda k:I[k]
# kinds
for k,kk,nn in((501,'미니 요트 캐시미어 숄 칼라 카디건','Mini Yacht Cashmere Shawl-Collar Cardigan'),(502,'아스펜 케이블 니트 캐시미어 카디건','Aspen Cable-Knit Cashmere Cardigan'),(503,'요트 캐시미어 숄 칼라 카디건','Yacht Cashmere Shawl-Collar Cardigan')):pt(n(k),c='clothing',s='cardigan',k=kk,n=nn)
pt(n(621),c='jewelry',s='bracelet',k='베르투 코르 체인 브레이슬릿 스몰 리프 레드 샌달우드')
pt(n(624),s='belt',k='버건디 커머번드')
pt(n(1825),c='bag',s='clutch',k='에메랄드 컷 링 실버 클러치')
for k in(2065,2066):pt(n(k),s='necklace',k=A[n(k)]['k'].replace('테니스 브레이슬릿','네크리스'))
for k in range(2067,2071):pt(n(k),s='necklace',k=A[n(k)]['k'].replace('테니스 브레이슬릿','리비에르 네크리스').replace('테니스 네크리스','리비에르 네크리스'))
pt(n(2370),s='suit');pt(n(2371),s='suit');pt(n(2958),s='lounge',k='네이비 & 화이트 폴카 도트 실크 로브');pt(n(3266),s='suit')
pt(n(3717),s='denim',k='헤비 인디고 데님 에드워드 진');pt(n(4004),c='acc',s='muffler',k='애디슨 숄');pt(n(4134),s='overshirt');pt(n(4369),s='top')
for x in A.values():
    if x['b']=='lardini' and re.search(r'^Abito',x['n']):pt(x['id'],s='suit',k=x['k'].replace('드레스','수트'),n={'Abito smoking nero':'Black Tuxedo Suit','Abito doppiopetto glicine':'Lilac Double-Breasted Suit'}.get(x['n'],'Black Stretch Fresco Wool Tuxedo Suit'))
pt('sease-runner',c='clothing',s='top',k='러너 베이스레이어 톱 미드나잇 블루');pt('jimmy-choo-rafi-45',c='shoes',s='sandals',k='라피 45 글러브 레더 샌들')
# who wears it
S=json.load(open('.work/tagsex.json'))
for i,v in S.items():
    if v[1] not in('fox-umbrellas','rapport'):pt(i,g=[v[0]])
M=json.load(open('.work/moorer.json'))
for x in A.values():
    if x['b']=='moorer':
        k=x['src'].split('/products/')[-1].split('?')[0];g='W' if k in M['W'] else 'M' if k in M['M'] else 'U'
        if [g]!=x['g'] and not (g=='U' and x['n'] not in('Arvya','Olinda')):pt(x['id'],g=[g])
for k,g in {706:'U',869:'U',870:'U',878:'U',879:'U',1259:'U',1262:'W',1264:'W',1532:'U',1554:'U',1688:'U',1689:'U',1967:'W',2751:'W',4482:'M'}.items():pt(n(k),g=[g])
f='tools/data/catalog/zzzfix.patches.jsonl';L=[json.loads(l) for l in open(f) if l.strip()];L=[x for x in L if not x.get('w')]
open(f,'w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in L)+''.join(json.dumps({'id':i,'patch':p,'w':1},ensure_ascii=False)+'\n' for i,p in P.items()))
print(len(P))
# pictures that show something else, and pictures without a person
D=json.load(open('.work/pic_item.json'))
for k in(49,804,1011,1433,1828,1967,1975,2046,2340,2488,2989,3623,3731,3767,3768,4225,4226,4268,4805,550,677,678,683,1351,1971):
    u=re.escape(re.sub(r'\?.*$','',TW[n(k)]).split('/')[-1]);D[n(k)]=D[n(k)]+'|'+u if n(k) in D and D[n(k)]!='*' and u not in D[n(k)] else D.get(n(k)) or u
json.dump(D,open('.work/pic_item.json','w'),ensure_ascii=False,indent=0)
json.dump([TW[n(k)] for k in(531,4327,4328,4329,31,289,178,184,186,353,354)],open('.work/notworn.json','w'))
print([ (A[n(k)]['n'][:30],A[n(k)]['k']) for k in range(2065,2071)])
