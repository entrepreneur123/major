# saved item pages -> product files in the shape mk.py reads
import json,re,os,html,hashlib,sys
sys.path.insert(0,'.work')
S='.work/nh/sp/'
def num(s):
    s=s.strip('.,').replace(' ','')
    if re.fullmatch(r'\d{1,3}(,\d{3})+(\.\d+)?',s):s=s.replace(',','')
    elif re.fullmatch(r'\d{1,3}(\.\d{3})+(,\d+)?',s):s=s.replace('.','').replace(',','.')
    else:s=s.replace(',','.')
    try:return float(s)
    except ValueError:return 0
def offers(o):
    r=[]
    def w(x):
        if isinstance(x,list):[w(y) for y in x]
        elif isinstance(x,dict):
            ps=x.get('priceSpecification');ps=ps[0] if isinstance(ps,list) and ps else ps
            p=x.get('price') or (ps or {}).get('price');c=x.get('priceCurrency') or (ps or {}).get('priceCurrency')
            if p:r.append((num(str(p)),c,str(x.get('url') or '')+' '+str(x.get('name') or ''),'OutOfStock' not in str(x.get('availability'))))
            if x.get('offers'):w(x['offers'])
    w(o);return r
CUR={'€':'EUR','£':'GBP','$':'USD'}
IT=[('Anello','Ring'),('Bracciale','Bracelet'),('Orecchini','Earrings'),('Collana','Necklace'),('Pendente','Pendant'),('Spilla','Brooch'),('Gemelli','Cufflinks'),('Fedina','Band ring'),('Ciondolo','Pendant')]
ITG=[('in oro bianco e rosa','in white gold and rose gold'),('in oro bianco','in 18k white gold'),('in oro rosa','in 18k rose gold'),('in oro giallo','in 18k yellow gold'),('in platino','in platinum'),('zaffiri','sapphires'),('zaffiro','sapphire'),('rubini','rubies'),('rubino','ruby'),('smeraldi','emeralds'),('smeraldo','emerald'),('diamanti','diamonds'),('diamante','diamond')]
CURB={'blumarine':'USD','clive-christian':'GBP','crivelli':'EUR','ercuis':'GBP','hastens':'EUR','moooi':'EUR','moser':'USD','marchesa':'USD','nikos-koulis':'EUR','taschen':'EUR','tom-dixon':'GBP','rubinacci':'USD','picchiotti':'EUR','barovier-toso':'EUR','leo-pizzo':'EUR'}
for f in sorted(os.listdir('.work/nh/pg')):
    b=f[:-5]
    if b not in CURB:continue
    O=json.load(open('.work/nh/pg/'+f));P=[];host='';seen=set()
    for u,v in O.items():
        host=u.split('/')[2];o=(v['ld'] or [{}])[0];me=v['me'];t=(v['h1'] or re.split(r' [|–] ',str(o.get('name') or me.get('og:title') or v['ti']))[0]);t=re.sub(r'<[^>]+>',' ',html.unescape(t)).strip()
        d=html.unescape(re.sub(r'<[^>]+>',' ',str(o.get('description') or me.get('og:description') or me.get('description') or '')));tx=v['tx'];ty=str(o.get('category') or '');cur=CURB[b];pr=0;av=True;var=[]
        of=[q for q in offers(o.get('offers')) if q[1] in(None,cur)]
        im=o.get('image');im=im if isinstance(im,list) else [im] if im else [];im=[i.get('url') if isinstance(i,dict) else i for i in im];im=[i for i in im if i and re.search(r'\w\.\w+/.+',str(i))] or ([me['og:image']] if me.get('og:image') else [])
        if of:pr=of[0][0];av=any(q[3] for q in of)
        m=re.search(r'(?i)price reduced from\s*(?:USD|\$|€|£)?\s*([\d.,]+)',tx)
        if m:pr=num(m[1])
        if b=='blumarine':
            if not pr:continue
            tx=''
        elif b=='clive-christian':
            if re.search(r'(?i)set|gift|sample|collection|discover|candle$',t) and not re.search('(?i)candle',t):continue
            z=re.search(r'Volume=(\d+)',str(o.get('offers')));ty='candle' if re.search('(?i)candle',t) else 'Perfume';t=t if ty=='candle' else t+' Perfume'
            if z and ty=='Perfume':t+=f' {z[1]}ml'
            tx=''
        elif b=='crivelli':
            m=re.search(r'€\s?([\d.]+,\d\d)',tx[:500]);pr=num(m[1]) if m else 0;t=re.sub(r'(?i)\s*(prêt-à-porter|classic edition|chromatic edition|unique edition|naked edition)\s*$','',t).title();gc=re.search(r'Gold color:\s*(\w+)',tx);d+=(f' {gc[1].lower()} gold' if gc else '');tx=''
        elif b=='ercuis':
            tx=d+' silver plated' if re.search('(?i)silver ?plate',v['ti']) else d+(' stainless steel' if 'stainless steel' in d.lower() else '')
            if not re.search(r'(?i)silver|plated',v['ti']+d):pass
        elif b=='hastens':
            if re.search(r'(?i)mattress|topper|bed frame|protector|children|kids|teddy|pet\b',t):continue
            pr=0
        elif b=='moooi':
            m=re.search(r'€\s?([\d.,]+)',tx[:400]);pr=num(m[1]) if m else 0;ty=ty.split('>')[-1].strip()
            if re.search('(?i)wallcover|sample|bulb|spare|part\\b|swatch',t+ty):continue
            d+=' '+str(o.get('material') or '');tx='';im=[re.sub(r'^https://www\.moooi\.com/_next/image\?url=([^&]+).*$',lambda q:__import__('urllib.parse').parse.unquote(q[1]),i) for i in im]
        elif b=='moser':
            m=re.search(r'Size \. (.*?) \. ',tx);tx=(m[1] if m and m[1].count(' cm')==1 else '')+' lead-free crystal'
            c=re.match(r'(?i)(?:clear|red|blue|green|turquoise|violet|purple|amber|yellow|pink|black|smoke|brown|grey|orange)\w*',me.get('og:title',''));d=(c[0]+' ' if c else '')+d
        elif b=='marchesa':
            if '/couture-looks/' in u:continue
            q=[num(x) for x in re.findall(r'\$([\d,]+\.\d\d)',tx[:300])];pr=max(q[:2]) if q else pr
        elif b=='nikos-koulis':
            m=re.search(r'€\s?([\d.,]{4,})',tx[:300]);pr=pr if pr>300 else num(m[1]) if m else 0;tx=''
        elif b=='taschen':
            if '/sex/' in u or re.search(r'(?i)nude|erotic|sex|porn|bizarre|penis|breast|butt|pin-?up|naked|playboy|calendar|notebook|stationery',t+u+d[:200]) or not v['h1']:continue
            ty='book';eu=[q for q in offers(o.get('offers')) if q[1]=='EUR'];pr=eu[0][0] if eu else 0;tx='';d=''
        elif b=='tom-dixon':
            pa=u.split('/')[3:-1];ty={'lighting':'lamp'}.get(pa[0],pa[1] if len(pa)>1 else pa[0]);sub=v['me'].get('og:title','').split(' | ');d+=' '+(sub[1] if len(sub)>1 else '')
            if re.search(r'(?i)bulb|spare|cable|canopy|plug|driver|led (module|lamp)|swatch|clean',t):continue
            if pa[0]=='lighting' and not re.search('(?i)lamp|light|lantern|chandelier|pendant',t):t+=' Lamp'
            tx=''
        elif b=='rubinacci':
            if not pr or 'http' not in str(im) or im==['https://www.marianorubinacci.com/']:im=[i for i in v['im'] if re.search(r'(?i)/(cache|img|products?|images?)/',i) and not re.search('(?i)logo|flag|icon',i)][:5]
            tx=''
        elif b=='picchiotti':
            q=re.match(r'(\w+) "(.+?)"',me.get('og:title') or '')
            if not q or not d:continue
            k=dict(IT).get(q[1])
            if not k:continue
            line=re.sub(r'(?i)\s*-?\s*(fine jew\w+|xpandable™?|master?pi[ec]+es|quintessentially picchiotti|cocktail ring|diamonds|emeralds|sapphires|rubies)\s*-?\s*',' ',q[2]).strip();line=re.sub(r'(?i)^for the love of colou?r$','Love of Color',line);x='Xpandable' if 'pandable' in q[2].lower() else '';g=d
            for a,z in ITG:g=re.sub(r'(?i)\b'+a+r'\b',z,g)
            st=[z for z in('emerald','ruby','sapphire','diamond') if re.search(z.replace('ruby','rub(?:y|ies)'),g)];t=' '.join(q for q in [line,x,' and '.join(s.title() for s in st[:2]),k] if q);d=g;tx=''
        elif b=='barovier-toso':
            ty='lamp';kind={'wall-sconces':'Wall Sconce','chandeliers':'Chandelier','suspension-lamps':'Suspension Lamp','table-lamps':'Table Lamp','floor-lamps':'Floor Lamp','ceiling-lamps':'Ceiling Lamp'}.get(u.split('/')[4])
            if not kind:continue
            t=f'{t} {kind}';d='glass '+d;tx=''
        elif b=='gaziano-girling':
            m=re.search(r'£\s?([\d.,]+)',tx[:200]);pr=num(m[1]) if m else 0;q=re.match(r'"?([^"]+)"?\s*(.*?) - ',v['ti'].replace('“','"').replace('”','"'));t=re.sub(r'["“”]','',v['ti']).split(' - Gaziano')[0];t=re.sub(r' - \w+\d+$','',t);im=[i for i in v['im'] if '/uploads/' in i and not re.search(r'(?i)favicon|logo|icon|-\d{2,3}x\d{2,3}\.',i)][:5];ty='' if re.search('(?i)loafer|sneaker|boot|slipper',t+d[:200]) else 'shoes';tx=''
            for w_ in('loafer','sneaker','chukka','chelsea boot','boot','slipper','oxford','derby','monk'):
                if re.search(w_,t+' '+d[:220],re.I):
                    if not re.search(w_,t,re.I):t+=' '+w_.title()
                    break
        im=[('https:'+i if i.startswith('//') else i.replace('http://','https://')) for i in im if isinstance(i,str)][:6]
        if not im or len(t)<3:continue
        hd=re.split(r'(?i)\s+(?:with|in)\s+|\s[-–]\s|, ',t)[0]
        if b in('picchiotti','crivelli'):hd=t.split()[-1]
        k=(t.lower(),pr)
        if k in seen:continue
        seen.add(k)
        P.append(dict(hd=hd,id=int(hashlib.md5(u.encode()).hexdigest()[:12],16),title=t,handle=u.rstrip('/').split('/')[-1],body_html=(d+' . '+tx)[:3000],vendor='',product_type=ty,tags=[],variants=[dict(title='Default Title',option1='Default Title',price=str(pr),compare_at_price=None,available=av)],images=[{'src':i} for i in im],options=[{'name':'Title','values':['Default Title']}],url=u))
    json.dump({'h':host,'robots':'','p':P,'cur':CURB[b]},open(f'{S}{b}@{host}.json','w'),ensure_ascii=False);print(b,len(O),'->',len(P),[ (p['title'][:40],p['product_type'],p['variants'][0]['price'],p['images'][0]['src'][-40:]) for p in P[:3]])
