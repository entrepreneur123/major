'''last corrections for the ox family: what a rule read wrongly on these pages'''
import json,glob,re,collections
n=collections.Counter();WB={'paris-texas','jenny-packham','lorena-antoniazzi','rodarte','mugler','elie-saab','monique-lhuillier','oscar-de-la-renta','simone-rocha','erdem','emilia-wickstead','naeem-khan','ermanno-scervino','schiaparelli','carven','patou','barrie','akris','courreges','zuhair-murad','cfcl','mame-kurogouchi','jacques-wei','ulla-johnson','huishan-zhang','marchesa','peserico','adam-lippes','brandon-maxwell','rosie-assoulin'}
CO={'burgundy':'burgundy','sage':'green','magenta':'pink','navy':'navy','black':'black','green':'green','blue':'blue','lapis':'blue','grey':'grey','white':'white','silver':'silver','garnet':'red','dove':'grey','carbon':'black','flame':'orange'}
for f in glob.glob('tools/data/catalog/oy*.products.jsonl'):
    L=[json.loads(l) for l in open(f)]
    for x in L:
        s=x['spec'];slug=x['src'].split('?')[0].rstrip('/').split('/')[-1].lower()
        def mat(txt,mt):
            s.pop('소재',None)
            if txt:s['소재']=txt
            x['mt']=mt;n[x['b']+' material']+=1
        if x['c']=='home' and x['b'] in('lalique','baccarat','daum') and '새틴' in s.get('소재',''):mat(', '.join(m for m in s['소재'].split(', ') if m!='새틴'),[m for m in x['mt'] if m!='silk'])
        if re.search(r'(?i)ostrich feather',x['n']):mat('오스트리치 깃털',[])
        if re.search(r'(?i)\beel\b',x['n']) and x['c']=='acc':mat('장어 가죽',['exotic'])
        if x['id'].startswith('jacques-marie-mage-collector-s-tray'):mat('소가죽',['leather'])
        if s.get('소재') in('나파 가죽, 가죽',):mat('나파 가죽',[m for m in x['mt'] if m!='leather'] or x['mt'])
        if x['b']=='baccarat' and 'Arcadia' in x['n'] and x['c']=='home' and 'Tumbler' not in x['n']:mat('도자기',['porcelain'])
        if x['b']=='baccarat' and s.get('소재')=='유리':mat('크리스털',['crystal'])
        if x['b']=='asprey' and x['c'] in('acc','bag','home'):
            t=re.sub(r'saddle|leather|crystal|polka-gold|white-wine','',slug);t=t[-26:] if x['c']!='home' else t
            c=[v for k,v in CO.items() if re.search(r'(^|-)'+k+r'($|-)',t)]
            if c:x['cl']=list(dict.fromkeys(c));x.pop('cn',None);n['asprey colour']+=1
            elif 'saddle' in slug:x['cl']=[]
    for x in L:
        # houses that make for women only: the shop's text did not repeat it
        if x['b'] in WB and x['c'] in('clothing','shoes') and x['g']==['U']:x['g']=['W'];n['wearer']+=1
        if x['b']=='roll-hill' and x['c']!='home':x['c'],x['s'],x['g']='home','lighting',['U'];n['lamp']+=1
    open(f,'w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in L))
print(dict(n))
