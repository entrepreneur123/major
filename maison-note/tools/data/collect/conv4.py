import json,re,os,collections
os.chdir('/home/user/major/maison-note');OUT='tools/data/catalog/'
WON={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1538.46,'CNY':199.96,'CAD':925.93,'JPY':8.25,'HKD':170.27,'KRW':1}
WH={'USD':'미국','EUR':'유럽','GBP':'영국','JPY':'일본','CHF':'스위스'}
have={l.split()[0].strip() for l in open('.work/ag4/have_brands.txt') if l.strip()}
cl=lambda t:re.sub(r'\s+',' ',re.sub(r'\s*[（(]?[\u4e00-\u9fff\u3040-\u30ff]+[）)]?','',t).replace('α','Alpha ').replace('♭','플랫').replace('E플랫','E 플랫')).strip()
def rows(d):
    f=f'.work/ag4/{d}/final.json';return json.load(open(f)) if os.path.exists(f) else [json.loads(x) for x in open(f'.work/ag4/{d}/items.jsonl')]
ros=json.load(open(OUT+'roster.json'));rep=[]
for d in('car','drink','etc'):
    B={b['id']:b for b in map(json.loads,open(f'.work/ag4/{d}/brands.jsonl'))};I=rows(d);P=[]
    for x in I:
        s={'camera':'cam'}.get(x['s'],x['s']);sp={}
        for k,v in x['spec'].items():
            v=re.sub(r'\s+',' ',str(v)).strip()
            if k=='유통':
                k='안내'
                if v in('공식 온라인 매장','무게 단위 판매'):continue
            if k=='차종' and v in(x['k'],):continue
            if k=='크기' and re.fullmatch(r'[\w .]*\d+ 모델|[A-Z] ?\d+',v):continue
            if k=='좌석':
                if '프레임셋' in v:k='구성'
                elif v.startswith('시트고'):k,v='시트 높이',v.replace('시트고 ','')
                elif v.startswith('최대'):k='탑승 인원'
                elif not re.search(r'인승|명',v):continue
            if k=='길이':
                if v.startswith('시트 높이'):k,v='시트 높이',v.replace('시트 높이 ','')
                elif '라인업' in v or '확장' in v:k='안내'
                elif '휠베이스' in v:k='차체'
            if k=='종류' and '라인업' in v and x['c']=='car' or k=='종류' and v in('커스터마이즈 가능',):k='안내'
            if k in('제작','구성') and '협업' in v:k='안내'
            sp[k]=cl(v)[:80]
        p=dict(id=x['id'],b=x['b'],n=cl(x['n'])[:90],k=cl(x['k']),c=x['c'],s=s,g=['U'],fx=1,spec=sp,src=x['src'] if isinstance(x['src'],str) else x['src'][0])
        if x.get('d'):p['note']=cl(x['d'])
        if x.get('y'):p['y']=x['y']
        if x.get('end'):p['end']=x['end']
        if 'frw.co.uk' in p['src']:p['src']=B[x['b']]['web'] # a wine shop: facts were read there, no link goes there
        q=x.get('price')
        if q and not x.get('end') and q['at']>='2025.01':
            won=round(q['v']*WON[q['cur']]);won=won if q['cur']=='KRW' else round(won/1000)*1000
            if won>=1000:
                press='보도' in str(q.get('kr'));p['p']=int(won);old=q['at']<'2026.12'
                p['pAt']=f"{q['at']} {'보도' if press or old else '확인'}"
                p['pSrc']=(f"언론 보도({re.match(r'언론 보도.([^,)]+)',q['kr'])[1].strip()}, {q['at'][:4]}년 {int(q['at'][5:7])}월) 기준") if press else '브랜드 공식 한국 사이트 가격' if q['cur']=='KRW' else f"브랜드 공식 {'보도자료' if old else '온라인 스토어'}의 {WH[q['cur']]} 가격"
                if q['cur']!='KRW':p['fp']=[q['v'],q['cur']]
                if q.get('from'):p['pz']='기본 사양'
        if 'p' not in p:p['p']=0;p['np']=1
        P.append(p)
    by=collections.defaultdict(list)
    for p in P:by[p['b']].append(p)
    R=[]
    for b in by:
        if b in have and b not in B:continue
        z=B[b];sig=[]
        for p in by[b]:
            if len(sig)<4 and p.get('note') and p['s'] not in[q['s'] for q in sig]:sig.append({'s':p['s'],'t':p['k'][:40],'d':p['note'][:120]})
        R.append(dict(id=b,n=z['n'],k=z['k'],co=z['co'],y=z['y'],tier=z['tier'],web=None if 'wikipedia' in z['web'] else z['web'].rstrip('/') if z['web'].count('/')<=3 else z['web'],alias=[z['k'],z['n'].lower()],line=z['line'],note=z['note'],sig=sig,src=z['src'],fx=1))
    g={'car':'car','drink':'drink','etc':'taste'}[d]
    open(OUT+f'{g}.products.jsonl','w').write(''.join(json.dumps(p,ensure_ascii=False)+'\n' for p in P));open(OUT+f'{g}.brands.jsonl','w').write(''.join(json.dumps(p,ensure_ascii=False)+'\n' for p in R))
    ros[g]={'target':len(P),'brands':[f"{r['id']}|{r['n']}" for r in R]};print(d,len(P),len(R),sum(1 for p in P if p.get('pAt')),[b for b in by if b in have])
json.dump(ros,open(OUT+'roster.json','w'),ensure_ascii=False,indent=1)
