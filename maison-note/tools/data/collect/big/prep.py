# saved pages of the big houses -> product files in the shape mk.py reads (.work/oh/sp), with the list price (the former one where the page shows a reduction)
import json,re,os,html,glob,collections,sys
S='.work/oh/sp/';[os.remove(f) for f in glob.glob(S+'*')]
cl=lambda s:re.sub(r'\s+',' ',re.sub(r'(\s\.)+\s',' · ',' '+s+' ')).strip(' ·')
un=lambda s:re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',str(s or '')))).strip()
def num(s):
    s=re.sub(r"[ ’'\u00a0\u202f]",'',s).strip('.,')
    if re.fullmatch(r'\d{1,3}(,\d{3})+(\.\d+)?',s):s=s.replace(',','')
    elif re.fullmatch(r'\d{1,3}(\.\d{3})+(,\d+)?',s):s=s.replace('.','').replace(',','.')
    else:s=s.replace(',','.')
    try:return float(s)
    except ValueError:return 0
N=r"(\d[\d.,’'\u00a0\u202f]*(?: \d{3})*)"
SY=[('SGD',r'S\$ ?'+N),('CAD',r'C\$ ?'+N),('USD',r'(?:USD|US\$|(?<![A-Z])\$)[ ·]*'+r"(\d[\d.,]*(?: , \d{3})*)"),('EUR',r'€[ ·]*'+N),('EUR',N+r' ?€'),('JPY',r'¥ ?'+N),('CHF',r'CHF[ ·]*'+N),('GBP',r'£ ?'+N)]
def money(t):
    r=[]
    for c,p in SY:
        for m in re.finditer(p,t):r.append((m.start(),c,num(m[1].replace(' , ',''))))
    r=[x for x in sorted(r) if x[2]>0];return r
def offers(o):
    r=[]
    def w(x):
        if isinstance(x,list):[w(y) for y in x]
        elif isinstance(x,dict):
            ps=x.get('priceSpecification');ps=ps[0] if isinstance(ps,list) and ps else ps
            p=x.get('price') or x.get('lowPrice') or (ps or {}).get('price');c=x.get('priceCurrency') or (ps or {}).get('priceCurrency')
            if p and num(str(p)):r.append((float(p) if re.fullmatch(r'\d+(\.\d+)?',str(p)) else num(str(p)),c,'OutOfStock' not in str(x.get('availability')) and 'SoldOut' not in str(x.get('availability')) and 'Discontinued' not in str(x.get('availability'))))
            for k in('offers','hasVariant'):
                if x.get(k):w(x[k])
    w(o);return r
LOG=collections.defaultdict(collections.Counter);BADP=[]
def price(b,v,o,T,head=500):
    """list price shown on the page: the former price of a reduction, else what the page prints, checked against its own data"""
    of=[x for x in offers({'offers':o.get('offers'),'hasVariant':o.get('hasVariant')})]
    av=any(x[2] for x in of) if of else True;h=T[:head]
    for p in(r'(?i)price reduced from[ ·]*([^·]{1,20})',r'(?i)original price[ ·]*([^·]{1,16}?) sale price',r'(?i)^.{0,140}?(\S+) · - ?\d\d ?% ·'):
        m=re.search(p,h)
        if m:
            q=money(m[1])
            if q:LOG[b]['former']+=1;return q[0][2],q[0][1],av
    q=money(h)
    if of and q:
        a=min(of)[0];c=min(of)[1]
        if any(abs(x[2]-y[0])<.011*x[2] and (not y[1] or x[1]==y[1]) for x in q[:3] for y in of):
            x=next(x for x in q[:3] for y in of if abs(x[2]-y[0])<.011*x[2]);LOG[b]['both']+=1;return x[2],x[1],av
        LOG[b]['differs']+=1;BADP.append((b,q[:2],of[:2]));return 0,q[0][1],av
    if q:LOG[b]['text']+=1;return q[0][2],q[0][1],av
    if of and of[0][1]:LOG[b]['data']+=1;return of[0][0],of[0][1],av
    LOG[b]['none']+=1;return 0,'USD',av
def imgs(b,v,o):
    im=o.get('image');im=im if isinstance(im,list) else [im] if im else []
    im=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in im]
    for hv in (o.get('hasVariant') or [])[:1]:
        if not im and isinstance(hv,dict):
            q=hv.get('image');q=q if isinstance(q,list) else [q] if q else [];im=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in q]
    im=[('https:'+i if i.startswith('//') else i) for i in im if isinstance(i,str) and re.search(r'\w\.\w+/.+',i)]
    og=v['me'].get('og:image') or ''
    og=re.sub(r'^https?://[^/]+(?=https?://)','',og);og='https:'+og if og.startswith('//') else og
    if og and not im:im=[og]
    im=[i for i in im if not re.search(r'(?i)image-not-found|/files/logos?_|logo-og|placeholder|no-?image|_PACKAGING',i)]
    if b=='tom-ford':
        base=re.match(r'(.*?/[A-Z0-9-]+_[A-Z0-9]+_)',im[0]) if im else None;im=[i for i in im if base and i.startswith(base[1])];od='ABGCIJF' if '/FT' in (im or [''])[0] else 'AGIJFBCDE'
        im=[i for i in sorted(im,key=lambda i:od.find(i.split('?')[0][-1]) if i.split('?')[0][-1] in od else 9) if not('/FT' in i and i.split('?')[0].endswith('_D'))]
    if b=='grand-seiko':im=[i for i in v['im'] if '/Product--Image/' in i][:1]+im
    return [i.replace('http://','https://') for i in dict.fromkeys(im)][:6]
KINDS='ring|bracelet|earrings?|necklace|pendant|brooch|watch|bangle|cufflinks|wedding ring|cuff|single earring|charm|medallion|chain'
FASH={'burberry','lemaire','alaia','tom-ford','valentino','stella-mccartney','chloe','chanel','churchs','golden-goose','montblanc','delvaux'}
CELEB=re.compile(r'(?i)antetokounmpo|giannis|premier league|erling|haaland|nadal|lebron|norton|ronaldo|messi\b|beatles|warhol|chagall|basquiat|haring|beckham|sinatra|monroe|elvis|muhammad|dylan|hendrix|lennon|jackson|verstappen|hamilton|senna|vettel|leclerc|bubba watson|thibaut')
HINT=[(r'travel box|watch (box|case|roll)','Watch roll'),(r'\bear ?hoops?\b','Hoop earrings'),(r'\bear ?studs?\b|\bstuds$|diamond studs','Stud earrings'),(r'ear clips?','Earrings'),(r'medallion|pedant\b','Pendant'),(r'tiara|head ornament','Necklace'),(r'\bband\b(?!.*(bag|watch|leather|belt|hat))|eternelle','Band ring'),(r'\bpin\b(?! d\b)','Brooch'),(r'^camellia','Brooch'),(r'\bchain\b(?!.*(bag|bracelet|vanity|earring|ring|necklace))|pearls? strand','Necklace'),(r'solitaire diamond$|toi et moi.*diamond$','Ring'),
(r'super-?star|ball star|purestar|true-?star|running sole|\bmarathon\b|\bslide\b.*star','Sneakers'),(r'(vita|pasadena|sally) bag','Shoulder bag'),(r'flap bag','Chain bag'),(r'vanity with chain','Mini bag'),(r'earmuffs','Hat'),(r'\b(glasses|frames)( clip on sun)?$','Eyeglasses'),(r'outershirt','Overshirt'),(r'fit denim$','Jeans'),(r'besace','Messenger bag'),(r'pocket square','Scarf'),(r'fineliner|roller pen|instrument','Ballpoint pen'),(r'folio\b','Notebook'),(r'on-body bag|sling bag','Crossbody bag'),(r'henley','T-shirt'),(r'rib body','Bodysuit'),(r'warmer$','Gilet'),(r'liquid matte|lip colou?r','Lipstick'),(r'pareo','Swimsuit'),(r'badge holder|pass holder','Card holder'),(r'mina 20|le c.ur bag','Tote bag'),(r'platform shoes','Wedge'),(r'kitten heels','Pumps'),(r'scented ornament','Room diffuser'),(r'pin d multi','Card holder'),(r'pencil box|letter rack|pen box|mouse pad','Ballpoint pen'),(r'minijet|line 2 padron|biggy|slimmy|twiggy|megajet','Lighter'),(r'money clip','Wallet'),
(r'\b(high handle |espresso |cappuccino )?cup\b(?!.*egg)','Mug'),(r'corkscrew|stopper|wine cooler|strainer|tea egg|kettle|menorah|pill box|clock|egg cup|gravy boat|soup|sugar pot|etagere|étagère|tableware set|breakfast set|truffle set|placeholder|bombonière|giftbox|gift box|olive branches cup','Plate'),(r'beaker','Tumbler'),(r'centr?e? ?-?piece|centerpiece|easter egg|bauble|decoration|figur|votivelight|rabbit in silver|(eagle|tiger|owl|bear|dog|fox|lion|squirrel) in silver','Figurine'),(r'mirror|pouf|sunbed|sunlounger|chaise|sectional|credenza|screen\b|vitrine|\bbed\b(?! ?linen)|\bbox #|dining\b|\bshelving|coat rack|trolley|cabinet|\brack\b|sideboard|daybed','Armchair'),(r"lighting|pendant(?=.*(light|lamp))|suspension",'Lamp')]
HINT=[(re.compile('(?i)'+p),k) for p,k in HINT]
def grab(b,u,v):
    o=(v['ld'] or [{}])[0] or {};T=cl(v['tx']);h1=un(v['h1']);ti=un(v['ti']);D=un(o.get('description') or v['me'].get('og:description') or '');seg=[x.strip() for x in T.split(' · ')];q=u.split('?')[0].rstrip('/').split('/');last=q[-1]
    r=dict(t=h1,ty='',body=D,hd=None,col='',g='',ref='',lim='',end=False,disc=False);P=price(b,v,o,T[len(h1):] if T.startswith(h1) else T);r['p'],r['cur'],r['av']=P
    if b=='piaget':
        coll=re.sub(r'(?i)\s*\b(open|hoop|large model|small model|decor palace|(?<=possession )large)\b.*$','',re.sub(r'(?i)\s*\b('+KINDS+r')\b.*$','',h1)).strip();big='large model' in h1.lower() or 'large model' in T[:120].lower();s=seg[1] if len(seg)>1 else '';ref=last.split('-')[-1].upper()
        if '/jewelry/' in u and not re.search(r'(?i)gold|platinum',s):s=next((x for x in seg[1:4] if re.search(r'(?i)gold|platinum',x)),'')
        if not s or '$' in s:return
        s=re.sub(r'(?i)\s+-\s+',' ',s).title().replace('Mother-Of-Pearl','Mother-of-Pearl').replace(' And ',' and ')
        r['t']=(coll+' ' if coll and coll.lower() not in s.lower() else '')+s;r['ref']=ref;ty=re.search(r'Product type · ([^·]+)',T);r['hd']=r['ty']=ty[1].strip() if ty else ''
        if big:r['t']+=', Large Model'
        if '/watches/' in u:r['t']+=' '+ref;r['hd']='Watch'
        m=re.search(r'Characteristics · (.*?)(Discover more|More about|Daily Care|$)',T);r['body']=D+' . '+(m[1].replace(' · ',' . ') if m else '')
        r['body']=re.sub(r'Strap (material|color|buckle) \. [^.]+\.',' ',r['body'])
        if r['ty']=='Watch' and re.search(r'(?i)movement type \. (self-winding|automatic)',r['body']):r['body']+=' automatic'
    elif b=='chaumet':
        m=re.match(r"([A-ZÉÈÀ' -]{5,}?)(?: WATCHES)?(?: COLLECTION)?(?=$| [A-Z]?[a-z\d])",h1);coll=(m[1] if m else '').strip();rest=h1[len(m[0]):].strip() if m else h1;s=rest or (seg[1] if len(seg)>1 else '')
        if not s or '$' in s:return
        coll=re.sub(r'\s+WATCHES.*| COLLECTION.*','',coll).title().replace("'S","'s").replace(' De ',' de ').replace('Josephine','Joséphine');r['t']=(coll+' ' if coll.lower() not in s.lower() else '')+s;r['ref']=last.split('-')[-1].upper()
        one=', sold individually' in s;w=s.replace(', sold individually','');sz=re.findall(r'\d+(?:\.\d+)? ?mm|\d+(?:\.\d+)?[- ]carat',w);w2=re.sub(r',? ?\d+(?:\.\d+)? ?mm','',w);md=re.search(r'(?i),? (small|medium|large|mini|xs|maxi) model',w2);w2=re.sub(r'(?i),? (small|medium|large|mini|xs|maxi) model','',w2);a=[x.strip() for x in w2.split(',') if x.strip()]
        nn=re.match(r'(.*?)\b((?:hoop |solitaire |wedding |engagement |chain |plastron |single )*(?:'+KINDS+r'|tiara|earcuff|band|head ornament|sautoir|plastron)s?)$',a[0],re.I) if a else None
        if nn and len(a)>1:a[1:]=[x for x in a[1:] if not (x=='diamonds' and 'diamond' in ' '.join(a[1:]).replace('diamonds',''))] or a[1:];kt=nn[1]+' '.join(a[1:]).replace(' and ',' ')+' '+nn[2]
        else:kt=' '.join(a)
        r['kt']=(coll+' ' if coll.lower() not in s.lower() else '')+kt;r['kx']=' '.join(([{'small':'스몰','medium':'미디엄','large':'라지','mini':'미니','xs':'XS','maxi':'맥시'}[md[1].lower()]] if md else [])+[z.replace(' mm','mm').replace('-carat','캐럿').replace(' carat','캐럿') for z in sz]+(['한 쪽'] if one else []))
        r['body']=un(o.get('name'))+' . '+s+' . '+un(o.get('material'))+' . '+D;r['hd']='Watch' if re.search(r'(?i)\bwatch\b',s) else None
        if r['hd']:r['t']+=' '+r['ref']
        if re.search(r'(?i)head ornament|tiara',s):r['hd']='Hair clip' if False else None;r['ty']='Hair accessory'
    elif b=='jaeger-lecoultre':
        r['ref']=re.sub(r'^Q','',last.split('-')[-1].upper());h=re.sub(r'(?i)^the collectibles\s*','',h1);h=' '.join(w.capitalize() if w.isupper() and len(w)>3 else w for w in h.split());r['t']=h+' Q'+r['ref'];r['hd']='Watch'
        m=re.search(r'\d\d(?:\.\d)? ?(?:mm|x)[^·]{5,90}Watch',T);r['body']=(m[0] if m else '')+' . '+D+' . '+(re.search(r'Features · (.*?)(Discover|Warranty|$)',T) or ['',''])[1][:700].replace(' · ',' . ');r['disc']='not available in our current collection' in T;r['lim']='Limited' if re.search(r'(?i)limited edition',T[:600]) else ''
    elif b=='grand-seiko':
        coll=seg[1] if len(seg)>1 and 'Collection' in seg[1] else '';r['t']=(coll+' ' if coll else 'Grand Seiko ')+h1;r['ref']=h1;r['hd']='Watch'
        m=re.search(r'Specifications · (.*)',T);r['body']=(m[1][:900] if m else '').replace(' · ',' . ')+' . '+' '.join(seg[2:9])[:500];r['lim']='Limited' if re.search(r'(?i)limited edition',T[:900]) else ''
    elif b=='breitling':
        r['ref']=q[-1].upper();r['t']=h1+' '+r['ref'];r['hd']='Watch';m=re.search(r'Key features · (.*?)<div',T);r['body']=(m[1] if m else T[:900]).replace(' · ',' . ').replace('Case material . ','case material ')[:900]
        r['body']=re.sub(r'(?i)strap material \. [^.]+\.|strap color \. [^.]+\.','',r['body']);r['lim']='Limited' if 'Limited' in h1 else ''
    elif b=='roger-dubuis':
        r['ref']=last.split('-')[-1].upper();t=re.split(r' \| | - Roger',ti)[0];t=re.sub(r'(?i)\bwatch\b','',t);r['t']=re.sub(r'\s+',' ',t).strip();r['t']+='' if r['ref'] in r['t'].upper() else ' '+r['ref'];r['hd']='Watch'
        m=re.search(r'· Case · (.*?)· Strap',T);r['body']=(seg[1] if len(seg)>1 else '')+' . '+(m[1] if m else '')[:700].replace(' · ',' . ')+' . '+D[:200]
    elif b=='a-lange-soehne':
        m=re.search(r'Reference ([\d.]+[A-Z]*)',T);r['ref']=m[1] if m else '.'.join(last.split('-')[-2:]);me=next((s for s in seg[1:4] if s.lower().startswith('in ')),'');me=re.sub(r'(?i)^in |750 |950 |18-carat |®','',me).strip()
        h=' '.join(w.capitalize() if w.isupper() and len(w)>2 and not re.search(r'\d',w) else w for w in re.sub('[“”„"]','',h1).replace('UP/DOWN','Up/Down').split());r['t']=f"{h} {me.title()} {r['ref']}";r['hd']='Watch'
        m=re.search(r'Technical Details · (.*?)(Full details|<store|$)',T);r['body']=me.replace('HONEYGOLD','honey gold')+' . '+(m[1] if m else '')[:500].replace(' · ',' . ');r['disc']='not part of our current collection' in T;k=re.search(r'Limited · (\d+) pieces',T);r['lim']=(k[1] if k else 'Limited') if 'Limited Edition' in T[:300] else '';r['p']=0
    elif b=='patek-philippe':
        r['ref']=h1;t=re.split(r' \| ',ti)[0].replace(' ref. ',' ').strip();r['t']=t;r['hd']='Watch';m=re.search(r'Case · (.*?)· (Strap|Bracelet)',T);k=re.search(r'Movement · (.*?)· (Ultra|Diameter)',T);r['body']=(m[1] if m else '')+' . '+(k[1] if k else '').replace(' · ',' . ')+' . '+D[:260];r['p']=0
    elif b=='parmigiani':
        r['t']=re.sub(r'(?i)\s*\bcosc\b','',re.split(r' - Parmigiani',ti)[0]).title().replace('Pf','PF').replace('Gmt','GMT').replace('Micro-Rotor','Micro-Rotor');r['ref']=un(o.get('sku'));r['hd']='Watch';m=re.search(r'product · CHF.*?(Caliber.*?)(Strap|Buckle|warranty|$)',T,re.I);r['body']=un(o.get('material'))+' case . '+(m[1] if m else '')[:600].replace(' · ',' . ')
        k=re.search(r'Water resistance: \. (\d+)',r['body']);r['body']+=f' water resistant to {k[1]} m' if k and int(k[1])>=30 else '';r['body']+=' automatic' if re.search('(?i)automatic|micro-rotor',r['t']) else ''
    elif b=='chopard':
        r['ref']=last.replace('.html','').upper();s=seg[1] if len(seg)>1 else ''
        if not re.search(r'\d+(\.\d)? mm|gold|steel|titanium',s):return
        r['t']=re.sub('["“”]','',h1)+' '+r['ref'];r['hd']='Watch' if '/watch/' in u else None;r['body']=s.replace('ethical ','')+' .';m=re.findall(r'\$([\d,]+(?:\.\d\d)?) · (?:Get notified|Add to|Contact|Order|Book|Boutique)',T[:1500]);r['p']=num(m[0]) if m else 0;r['cur']='USD';g=re.search(r'(?i)luxury (women|men|unisex)',ti);r['g']=g[1] if g else '';LOG[b]['own']+=bool(m)
    elif b=='richard-mille':
        r['t']=re.sub(r'\bRm (\d\d) (\d\d)',r'RM \1-\2',' '.join(w.capitalize() for w in last.split('-')));r['hd']='Watch';r['body']=D;r['ko']=ti
    elif b=='bernardaud':
        s=seg[1] if len(seg)>1 else '';r['t']=(re.sub(r'^(.+?) \1$',r'\1',h1,flags=re.I)).title()+' '+s;r['body']='porcelain . '+D
        if '$' in s or not s or re.search('(?i)lithophane bulb|refill',s):return
    elif b=='creed':
        r['t']=h1+(' Eau de Parfum' if re.search('(?i)eau de parfum',T[:260]) and not re.search('(?i)candle|soap|oil|cream|lotion|ornament|diffuser|shower|gel|balm|deodorant',h1) else '')
        if re.search(r'(?i)trunk|wallet|atomi[sz]er|funnel',h1):return
        z=re.search(r'\b(\d{2,3}) ?(ml|g)\b',ti+' '+T[:900]);r['body']=(z[0] if z else '')+' . '+D[:200];r['ty']='Candle' if 'andle' in h1 else ''
    elif b=='lemaire':
        p=[x.strip() for x in re.split(r'\s[|]\s',ti)[0].split(' - ')];r['t']=p[0];g=p[-1] if p[-1].lower() in('women','men','unisex','woman','man') else '';r['g']=g or ('women' if re.search(r'-wom[ae]n-',last) else 'men' if re.search(r'-m[ae]n-',last) else '');p=p[1:-1] if g else p[1:]
        r['col']=p[0] if p else '';r['body']=(p[1] if len(p)>1 else '')+' . '+D
    elif b=='pomellato':
        r['t']=re.split(r' - ',ti)[0].split(' | ')[0];k=next((s for s in seg[1:6] if re.search(r'18K|gold|silver',s)),'');r['body']=k;r['hd']=un(o.get('category')) or None;r['ref']=re.search(r'(p[a-z]{2}\w\d{3}-?\w*-?\w*)',last)[1].upper() if re.search(r'(p[a-z]{2}\w\d{3}-?\w*-?\w*)',last) else ''
    elif b=='delvaux':
        c=ti.split(' - ');r['t']=re.sub(r'(?i)\s*\|\s*delvaux.*','',h1);mt=seg[1] if len(seg)>1 else '';r['hd']='Bag charm' if 'Charm' in h1 else None;cat=c[-1].strip() if len(c)>1 else '';r['ty']={'Top handles':'Top handle bag','Shoulder bags':'Shoulder bag','Crossbody bags':'Crossbody bag','Clutches':'Clutch','Totes':'Tote bag','Mini bags':'Mini bag','Belt bags':'Belt bag','Bucket bags':'Bucket bag'}.get(cat,cat)
        r['col']=re.sub(r'^.*?'+re.escape(h1)+r'\s*','',re.sub(r'\s-\s(Top handles|Shoulder bags|Crossbody bags|Clutches|Totes|Mini bags|Belt bags|Bucket bags).*$','',ti)).strip();m=re.search(r'W ([\d.]+) / H ([\d.]+) / D ([\d.]+) (cm|in)\b',T)
        r['body']=mt.replace('Taurillon','bull leather Taurillon')+' . '+(f'{m[1]} x {m[2]} x {m[3]} cm . ' if m and m[4]=='cm' else '')+(re.search(r'(Bag|Wallet|Pouch|Clutch|Card holder|Charm|Strap)[^·]{10,200}',T) or [''])[0]
        if re.search(r'(?i)ribbon|strap\b',h1):return
        if '/handbags/' in u and not r['ty']:r['ty']='Handbag'
    elif b=='qeelin':
        s=next((x for x in seg[1:4] if re.search(r'(?i)\bin 18K|gold|silver|set with',x)),'');s=re.sub(r'\b([A-Z][a-z]{2,})\1\b',r'\1',s);s=re.sub(r'^(\w+(?: \w+)?) \1\b',r'\1',s)
        if not s:return
        r['t']=re.sub(r'(?i) set with .*','',s);r['body']=s+' . '+D.split('* Natural')[0];r['ref']=last;r['p']=0
    elif b=='mikimoto':
        r['t']=re.sub(r'\s*-\s*Mikimoto.*','',h1 or un(o.get('name')))
        if not o or not o.get('name') or len(r['t'].split())<2:return
        r['ref']=''
    elif b=='golden-goose':
        r['g']='women' if re.search('(?i)wom[ae]n',h1) else 'men' if re.search(r"(?i)\bm[ae]n['’]?s?\b",h1) else ('women' if re.search(r'(?i)W',last.split('cod-')[-1][1]) else 'men' if last.split('cod-')[-1][1:2]=='M' else '');r['t']=re.sub(r"(?i)\b(wo)?m[ae]n['’]s\s+",'',h1).strip(' .');r['ty']=un(o.get('category'));r['body']=r['t']+' . '+D
    elif b=='knoll':
        r['t']=h1
        if re.search(r'(?i)cover|cushion|glide|swatch|sample|kit\b|pillow insert',h1):return
        r['hd']=None;r['body']=D[:600];r['ty']={'living':'','outdoor':'','dining':'','office':'','lighting':'Lamp','rugs':'Rug','accessories':''}.get(q[5].split('-')[0] if len(q)>5 else '','')
    elif b=='georg-jensen':
        r['t']=re.sub(r'\s+-\s+Design inspired by.*','',h1,flags=re.I);m=seg[1] if len(seg)>1 else '';r['body']=m+' . '+D;r['ref']=un(o.get('sku'))
        r['hd']='Cutlery' if '/silver-cutlery/' in u else None
    elif b=='gubi':
        r['t']=re.sub(r'^GUBI ','',re.split(r' \| ',ti)[0]);r['body']=D[:700]
        if re.search(r'(?i)kvadrat|dedar|leather$|fabric|glide|chase erwin|pierre frey|\bvelvet$|boucl[eé]$|bracket|cord\b|canopy|bulb|lelievre|maharam|dimmer|extension|connect',r['t']+' '+h1) or 'swatch' in T[:300].lower() or re.search(r'(?i)martindale|upholster(y|ed) (fabric|textile)|composition',D[:400]) and not re.search(r'(?i)chair|sofa|stool|ottoman|bench|bed',h1):return
    elif b=='de-beers':
        r['t']=h1;m=re.search(r'Material: ([^·]+)',T);k=re.search(r'(Total )?[Cc]arat[^·]*?([\d.]+)',T);r['body']=(m[1] if m else '')+' . '+D[:300];r['ref']=last.replace('.html','')
        z=re.search(r'Original price · (From )?\$([\d,]+)',T);r['p']=num(z[2]) if z and not z[1] else 0;r['cur']='USD';LOG[b]['own']+=bool(r['p'])
    elif b=='alaia':
        r['t']=re.sub(r'(?i)^ALAÏA\s+','',h1);r['col']=un(o.get('color'));r['body']=D+' . '+un(o.get('material')).split('PRODUCT REFERENCE')[0].replace('MAIN MATERIAL','main').replace('MAIN LINING','lining');r['g']='women'
        c=q[5] if len(q)>5 else '';r['ty']={'shoulder-bags':'Shoulder bag','handbags':'Handbag','clutches-mini-bags':'','top-handles':'Top handle bag','dresses':'Dress','jewels':'Jewellery','coats-jackets':'','denim':'','knitwear':'Knit','skirts':'Skirt','bodysuits':'Bodysuit','belts':'Belt','sunglasses':'Sunglasses','boots':'Boots','flats':'Flats','pumps-slingbacks':'Pumps','sandals':'Sandals'}.get(c,'')
        if re.search('perfume|candle',c):r['ty']='Candle' if 'candle' in last else 'Perfume';r['body']='';r['g']=''
    elif b=='fritz-hansen':
        r['t']=re.sub(r'\s+(\d+ x )?\d+(,\d)? ?(cm|mm)\.?$|\s+Ø ?\d+ ?mm\.?$','',h1);r['ty']=re.sub('(?i)Kitchen & Dining Room ','',un(o.get('category'))).replace('Ceiling Light Fixtures','Pendant lamp').replace('Lamps','Lamp').replace('Tables','Table').replace('Chairs','Chair').replace('Sofas','Sofa');r['body']=D[:700]
        if re.search(r'(?i)\bbase for\b|spare|cover|pin for|glide|linking|tray for|shade for|cable',h1):return
        m=re.search(r'\$([\d,]+\.\d\d) USD',T);r['p']=num(m[1]) if m else r['p'];r['cur']='USD' if m else r['cur']
    elif b=='herman-miller':
        r['t']=h1
        if re.search(r'(?i)collegiate|poster|gaming|kit|cover|armpad|caster|print\b',h1+u) or 'lang=en_CA' in v['g'] or r['cur']!='USD':return
        r['body']=D[:600]
    elif b=='st-dupont':
        n=un(o.get('name'));i=T.lower().find(n.lower());s=T[i+len(n):T.find('REF')] if i>=0 and 'REF' in T else '';ex=[x.strip(' ·') for x in s.split(' · ') if x.strip(' ·')]
        if re.search(r'(?i)cigar|cutter|ashtray|humidor|refill|matchbox',n+h1+u+un(o.get('category')).replace('Cigar Cases','')):return
        r['t']=' '.join(dict.fromkeys([h1.title(),n]+[x.title() for x in ex[:2]]));r['col']=ex[-1] if ex else '';r['ty']='Lighter' if 'ighter' in n and 'case' not in n.lower() else 'Pen' if 'pen' in n.lower() or 'rollerball' in n.lower() else '';r['body']=D[-400:]
    elif b=='tom-ford':
        m=re.search(r'Label --> Color: ([^·]+)',T);r['t']=h1.replace('Opticals','Glasses').replace('OPTICALS','GLASSES');r['col']=m[1].strip().title() if m else '';k=re.search(r'· Details · (.*?)(Find In Store|$)',T);r['body']=D+' . '+(k[1].replace(' · ',' . ') if k else '');r['sizes']=re.findall(r'(?<![\w.])(\d{2}(?:\.5)?)(?= (?:Out of Stock )?·)',(re.search(r'Select a size · (.*?)Quantity',T) or ['',''])[1])
    elif b=='dinh-van':
        m=next((s for s in seg[1:4] if re.search(r'(?i)gold|silver|platinum|titanium|steel',s)),un(o.get('color')));r['t']=re.sub(r'\s+\d+mm$','',h1)+(' in '+m if m and not re.search('(?i)gold|silver|platinum',h1) else '');k=re.search(r'Details · REF[^·]*· ([^·]+)',T);r['body']=m+' . '+(k[1] if k else '')+' . '+D[:200];r['ref']=un(o.get('sku'));r['ty']='Wedding ring' if 'edding' in un(o.get('category')) else ''
    elif b=='meissen':
        r['t']=re.sub(r'^Single Figurines (.+)$',r'\1 Figurine',h1);r['t']=re.sub(r'^Figurines (.+)$',r'\1 Figurine',r['t']);r['body']='porcelain . '+(re.search(r'(?i)(height|size|dimensions?|diameter|h:)[^·]{0,6}(?: · )?[^·]{0,60}',T) or [''])[0]
        if re.search(r'(?i)gift ?box|book|voucher|bottle top',h1):return
        r['ref']=last[:-5]
    elif b=='valentino':
        r['g']='women' if ' for Woman' in ti else 'men' if ' for Man' in ti else '';m=re.search(r' for (?:Woman|Man) in ([^|]+)',ti);r['col']=m[1].strip() if m else '';r['t']=h1;r['body']=D
    elif b=='stella-mccartney':
        r['g']='women';m=re.match(r'Women (.+?) '+re.escape(h1[:12]),ti);r['col']=m[1] if m else '';r['t']=h1;r['body']=D+' . '+(re.search(r'(?i)(composition|material)[^·]{0,8}(?: · )?[^·]{0,160}',T) or [''])[0]
        if re.search(r'(?i)\b(kids?|baby|girls?|boys?|adidas|joggers.*monster)\b',h1+' '+ti):return
    elif b=='montblanc':
        r['t']=h1;r['body']=D+' . '+(re.search(r'(?i)dimensions?[^·]{0,8}(?: · )?[^·]{0,80}',T) or [''])[0];m=re.search(r'Label --> Colou?r: · ([^·]+)',T);r['col']=m[1].strip() if m else ''
    elif b=='churchs':
        kd=re.findall(r'(?i)loafer|boot|oxford|derby|sandal|sneaker|brogue|monk|lace-?up|slipper|mule|belt|holder|wallet|bag|cap|scarf|tie|jacket|shirt|sweater|trouser|coat',h1)
        if not kd or not re.search(kd[-1],last+q[-2]+D,re.I) or r['p']>4000:return
        r['g']='women' if re.search(r"(?i)\bwom[ae]n",D+ti.replace('for Men and Women','')) else 'men';r['col']=ti.split(h1)[0].strip();r['body']=D
    elif b=='bang-olufsen':
        if re.search(r'(?i)multiroom|set with|custom|bracket|stand|charging|for your tele',h1) or not o:return
        r['t']=h1;r['ty']='speaker' if 'headphones' not in u and 'earphones' not in u else 'headphones';r['hd']='speaker';r['body']=D[:300];r['col']=un(o.get('color')) if ',' not in un(o.get('color')) else ''
    elif b=='chanel':
        s=[x.strip(' .') for x in seg if x.strip(' .')];se=''
        if s and re.match(r'(?i)(fall|spring|cruise|metiers|pre-|coco|20\d\d).{0,20}\d',s[0]):se=s.pop(0)
        if len(s)<3:return
        mt=s[1] if '$' not in s[1] and not re.match('(?i)(fall|spring|cruise|metiers|pre-)',s[1]) else '';col=s[2] if '$' not in s[2] and not re.search(r'20\d\d|View',s[2]) else ''
        r['t']=s[0].strip(' .');r['t']+=(', '+mt.lower() if mt else '');r['col']=col.strip();r['body']=mt+' . '+(re.search(r'\d[\d.]* [×x] \d[\d.]*(?: [×x] \d[\d.]*)? cm',T) or [''])[0];r['g']='women';r['ref']=q[-2] if len(q)>2 else '';kd={'eyewear':'Sunglasses' if 'unglass' in s[0] else 'Glasses'}.get(q[4] if len(q)>4 else '');r['hd']=kd or s[0].strip(' .');r['tags']=[x for x in [se]+s[:6] if re.search(r'20\d\d',x)]
        if '/watches/' in u:r['hd']='Watch'
    elif b=='buccellati':
        s=next((x for x in seg[2:9] if re.search(r'(?i)gold|silver|platinum|diamond|leather|steel',x) and 'SKU' not in x and '$' not in x),'');n=h1 or seg[0];r['t']=n.replace('CALCEDONY','CHALCEDONY').replace('Calcedony','Chalcedony');r['body']=s;m=re.search(r'SKU ([A-Z0-9]{8,})',T);r['ref']=m[1] if m else ''
        if '/watch' in u or 'watch' in n.lower():r['hd']='Watch';r['t']+=' '+(r['ref'] or '')
    elif b=='messika':
        n=re.split(r' \| ',ti)[0];
        if 'Collection' in n or not re.search(r'\d{5}',last):return
        r['t']=n;m=re.search(r'Item details (.*?)Category',T);k=next((s for s in seg[1:6] if re.search(r'(?i)karat|gold|diamond',s)),'');r['body']=k+' . '+(re.sub(r'(Metal|Stones|Total diamond weight|Center stone):',r' . \1:',m[1]) if m else '');r['ref']=(re.search(r'\d{5}-\w+',last) or [''])[0].upper()
    elif b=='chloe':
        r['t']=re.sub(r'^The\s+','',h1);r['t']=re.sub(r'(?i)^chlo[ée]\s+','',r['t']);r['g']='women';m=re.search(r'Color: · ([^·]+)',T);r['col']=m[1].strip() if m else '';r['body']=D+' . '+(re.search(r'Product Details · (.{0,500})',T) or ['',''])[1].replace(' · ',' . ');c=q[6] if len(q)>6 else '';r['ty']=c.replace('-',' ')
    elif b=='royal-copenhagen':
        r['t']=re.split(r' \| ',ti)[0];r['body']='porcelain . '+D[:200] if not re.search(r'(?i)glass|cutlery|steel|vase, glass',ti) else D[:200];r['ref']=last.split('-')[-1]
        if re.search(r'(?i)\b20\d\d\b|gift card|christmas ornament',ti):return
    elif b=='burberry':
        t=re.split(r'(?i) (?:original )?price ',h1)[0].strip();r['t']=re.sub(r'(?i)\s+new in$','',t);x=un(o.get('name'));m=re.search(r' in (.+?) - (Women|Men|Children|Unisex)',x)
        if not m or m[2]=='Children':return
        r['g']=m[2].lower();r['col']=un(o.get('color'));r['body']=D+' . '+un(o.get('material'))+' . '+(re.search(r'Product Details · (.{0,700})',T) or ['',''])[1].replace(' · ',' . ')
    else:return
    if re.search(r'(?i)adjustable strap in|leather strap with|\bhood$|interchangeable buckle|polishing wipes|airtag|sketch pen leads|tip set|charging case|^screws|jab chivasso|, limonta|leather sleeve|traveller$|coffret|seat pad|^kids|kids. |girls. |boys. |aftercare|care kit|^material:|bejewelled bag|gift card|langarm',r['t']):LOG[b]['left out by name']+=1;return
    if not r['hd'] and b not in('bang-olufsen',):
        for p,k in HINT:
            if p.search(r['t']) and not (b in('fritz-hansen','gubi','knoll') and k in('Necklace','Brooch','Band ring','Pendant')):r['hd']=k;break
        else:
            if b=='meissen' and not re.search(r'(?i)plate|bowl|cup|saucer|vase|dish|mug|pot\b|tray|jug|box|candle|platter|lamp|clock|pendant|necklace|ring|cufflink|earring|spoon|bracelet|tile|picture|painting|cushion|tureen|service|espresso|teapot',r['t']):r['hd']='Figurine'
    if b=='breitling' and ' NFL ' in r['t']:
        LOG[b]['nfl']+=1
        if LOG[b]['nfl']>4:return
    if b=='tom-ford':
        k=re.match(r'[A-Z]+',last.replace('.html','').upper());k=k[0] if k else '';r['g']='' if k=='FT' else 'women' if k in('AB','ABJ','ACK','BIJ','CA','CSL','GCD','GCK','GCL','GI','GID','GIL','L','MAK','PAD','PAW','S','SH','TS','TSK','TU','W') else 'men'
    if CELEB.search(r['t']):LOG[b]['celeb']+=1;return
    r['im']=imgs(b,v,o);return r
GM=[(r'mineral composite|\bMCF\b','미네랄 컴포지트',''),(r'ceramic composite|\bCCF\b','세라믹 컴포지트',''),(r'honey ?gold','허니 골드','gold'),(r'(?:rose|pink|red|5n|everose|sedna|king|armor) ?gold','로즈 골드','rg'),(r'white ?gold','화이트 골드','wg'),(r'yellow ?gold','옐로 골드','yg'),(r'platin(?:um|ium)','플래티넘','platinum'),(r'titanium','티타늄','titanium'),(r'lucent steel|ever.?brilliant steel|stainless steel|\bsteel\b','스테인리스 스틸','steel'),(r'\bceramic\b','세라믹','ceramic'),(r'bronze','브론즈','bronze'),(r'carbon','카본','carbon'),(r'cermet','서멧','ceramic'),(r'breitlight','브라이트라이트','')]
def metals(t):
    r=[];x=re.sub(r'(?i)(gold|steel|titanium|platinum)[- ](plated|toned?|coloured|colored)',' ',t)
    for p,k,i in GM:
        m=re.search('(?i)'+p,x)
        if m:r.append((m.start(),k,i));x=re.sub('(?i)'+p,' '*3,x)
    return [(k,i) for _,k,i in sorted(r)][:3]
def wfacts(b,v,o,T,r):
    f=lambda p,t=T:(re.search(p,t) or [None,''])[1];mt='';d='';w='';mv='';pr='';D=un(o.get('description') or '')
    if b=='breitling':mt=f(r'Case · Case material · ([^·]+)') or f(r'Case material · ([^·]+)');d=f(r'Diameter · ([\d.]+) mm');w=f(r'Water resistance · \d+ bars? \((\d+) m');mv=f(r'· Movement · ([^·]*(?:winding|Quartz|quartz|wound)[^·]*)');pr=f(r'Power reserve · (?:Approx\. )?(\d+) h')
    elif b=='parmigiani':mt=un(o.get('material'));d=f(r'Diameter: · Ø ?([\d.]+)');w=f(r'Water resistance: · (\d+)');pr=f(r'Power reserve: · (\d+)')
    elif b=='chopard':s=T.split(' · ')[1];d=f(r'^([\d.]+) mm',s);mt=s;mv=s
    elif b=='jaeger-lecoultre':
        s=f(r'(\d\d(?:\.\d)? ?(?:mm|x)[^·]{5,90}Watch)');mt=f(r'· Case · (.{3,120}?) (?:Diameter|Dimensions|Height|Length|Size)') or s;d=f(r'Diameter: ([\d.]+) ?mm') if 'reverso' not in v['h1'].lower() else '';xy=re.match(r'(\d\d(?:\.\d)?) x (\d\d(?:\.\d)?) mm',s);w=f(r'Water resistance · (\d+) bar');w=str(int(w)*10) if w else '';mv=s;pr=f(r'(\d+) hours of power reserve') or f(r'Power [Rr]eserve · (\d+)')
    elif b=='grand-seiko':mt=f(r'Exterior: ([^·,]+)') ;d=f(r'Case size: (?:Diameter )?([\d.]+) ?mm');w=f(r'(?i)water resistance:?[ ·]*(\d+) ?(?:m\b|bar)');w=str(int(w)*10) if w and re.search(r'(?i)water resistance:?[ ·]*\d+ ?bar',T) else w;mv=f(r'Movement Type: ([^·]+)') or f(r'Movement [Tt]ype:? · ([^·]+)');pr=f(r'Power reserve: (?:Approx(?:imately|\.)? )?(\d+) hours')
    elif b=='roger-dubuis':mt=re.split(r'(?i)\bcase\b',f(r'· Case · ([^·]+)'))[0];d=f(r'Size: ([\d.]+) ?mm') or f(r' ([\d.]+)mm,');w=f(r'\((\d+) m\)');mv=f(r'\dmm, ([^·]+)');pr=f(r'(?i)power reserve:? · ?(\d+)')
    elif b=='a-lange-soehne':mt=r['body'].split(' . ')[0];d=f(r'Case diameter: ([\d.]+)');mv=f(r'Winding mechanism · ([^·]+)');pr=f(r'Power reserve · (\d+) hours')
    elif b=='patek-philippe':mt=f(r'· Case · ([^·]+)');mt=mt.split('iameter')[0];d=f(r'Diameter: ([\d.]+) ?mm',f(r'· Case · ([^·]+)'));w=f(r'[Ww]ater-resistant to (\d+) ?m');mv=f(r'· Movement · [^·]+ · ([^·]+)');pr=f(r'Power reserve:? (?:min\. )?(\d+) hours')
    elif b=='piaget':mt=f(r'· Metal · ([^·]+)');d=f(r'(?:^|[ ,])([\d.]+) mm\.',D);d='' if re.search(r'x ?'+re.escape(d or '~')+' mm',D) else d;w=f(r'Waterproofness · (\d+) bar');w=str(int(w)*10) if w else '';mv=f(r'Movement type · ([^·]+)');pr=f(r'Power reserve \(in hours\) · (\d+)')
    elif b=='chanel':mt=v['h1'];d=f(r'(?i)size:?[ ·]*([\d.]+) ?mm')
    elif b in('buccellati','chaumet','dinh-van'):mt=r['t']+(', diamond' if 'diamond' in r['t'].lower() else '');d=f(r'(?i)(?:diameter|size)[^·\d]{0,12}([\d.]+) ?mm')
    else:return {}
    M=metals(mt);k18=bool(re.search(r'(?i)\b18 ?-?(k|ct|carat)|\b750\b|750/1000',mt)) and any('골드' in k for k,_ in M);sp={}
    if M:sp['소재']=', '.join(('18K '+k if k18 and '골드' in k else k) for k,_ in M)+(', 다이아몬드' if re.search(r'(?i)diamond',mt) and b in('chopard','roger-dubuis','patek-philippe','buccellati','chaumet','dinh-van') else '')
    if b=='jaeger-lecoultre' and xy and not d and float(xy[1])<=60 and float(xy[1])<2.5*float(xy[2]):sp['케이스']=f'{xy[1]} x {xy[2]}mm'
    if d and 14<=float(d)<=60:sp['케이스']=('%.1f'%float(d)).rstrip('0').rstrip('.')+'mm'
    q=re.search(r'(?i)self-?winding|automatic|quartz|manual|hand-?wound|spring drive',mv)
    if q:sp['무브먼트']={'s':'자동','a':'자동','q':'쿼츠','m':'수동','h':'수동'}.get(q[0][0].lower(),'')
    if re.search(r'(?i)spring drive',mv):sp['무브먼트']='스프링 드라이브'
    if w and 20<=int(w)<=3000:sp['방수']=w+'m'
    if pr and 20<=int(pr)<=800 and sp.get('무브먼트')!='쿼츠':sp['파워 리저브']=pr+'시간'
    return {'sp':sp,'mt':[i for _,i in M if i]}
CV=json.load(open('.work/cur_codes.json')) if os.path.exists('.work/cur_codes.json') else {}
REF={};tot=0
for f in sorted(glob.glob('.work/oh/pg/*.json')):
    b=os.path.basename(f)[:-5];O=json.load(open(f));P=collections.defaultdict(list);n=0;H=''
    codes=CV.get(b,'')
    for u,v in O.items():
        H=u.split('/')[2]
        a=v['g'].split('?')[0].rstrip('/').lower().split('/')[-1];z=u.split('?')[0].rstrip('/').lower().split('/')[-1]
        if a!=z and not (b=='delvaux') and not a.replace('.html','').endswith(z.replace('.html','')[-8:]):LOG[b]['moved']+=1;continue
        r=grab(b,u,v)
        if not r or not r['t'] or len(r['t'])<3:LOG[b]['left out']+=1;continue
        if b=='stella-mccartney' and re.search(r'/?K0[23]\d',u):LOG[b]['kids']+=1;continue
        if not r['im']:LOG[b]['no picture']+=1
        ref=re.sub(r'[^a-z0-9]','',r['ref'].lower())
        if len(ref)>=5 and re.search(r'\d',ref) and (ref in codes or b=='jaeger-lecoultre' and 'q'+ref in codes):LOG[b]['have it']+=1;continue
        r['t']=re.sub(r'\s+',' ',re.sub('[™®©]','',r['t'])).strip()
        P[r['cur']].append(dict(id=n,title=r['t'],handle=z,body_html=html.escape(r['body']),vendor='',product_type=r['ty'] or '',hd=r['hd'],tags=[r['g']]*bool(r['g'])+(r.get('tags') or []),variants=[dict(title=r['col'] or 'Default Title',option1=r['col'] or 'Default Title',price=str(r['p']),compare_at_price=None,available=r['av'])],images=[{'src':i} for i in r['im']],options=[{'name':'Color' if r['col'] else 'Title','values':[r['col'] or 'Default Title']}],url=u.replace('http://','https://')))
        REF[u.replace('http://','https://')]=dict(wf=wfacts(b,v,(v['ld'] or [{}])[0] or {},cl(v['tx']),r) if r['hd']=='Watch' else {},kt=r.get('kt') or '',kx=r.get('kx') or '',body=(r['body']+' '+cl(v['tx'])[:600])[:1500] if r['hd']=='Watch' else '',g=r['g'],hw=r['hd']=='Watch',ti=(un(v['ti'])+' '+(re.search(r'(?i)(men|women|unisex)[^"]{0,12}watch',un(v['ti'])) or [''])[0])[:200],ref=r['ref'],disc=r['disc'],lim=r['lim'],sizes=r.get('sizes') or [],ko=r.get('ko') or '',av=r['av']);n+=1
    for c,L in P.items():
        json.dump({'h':H,'robots':'','cur':c,'p':L},open(f'{S}{b}@{H}{"" if len(P)==1 else "_"+c}.json','w'),ensure_ascii=False)
    tot+=n;print(b,len(O),'->',n,dict(LOG[b]),{c:len(l) for c,l in P.items()})
json.dump(REF,open('.work/oh/ref.json','w'));json.dump(BADP,open('.work/oh/badp.json','w'));print('total',tot)
