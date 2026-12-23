# saved pages of the big houses -> product files in the shape mk.py reads (.work/ow/sp), with the list price (the former one where the page shows a reduction)
import json,re,os,html,glob,collections,sys
sys.path[:0]=['.work/ow/py','.work']
S='.work/ow/sp/';[os.remove(f) for f in glob.glob(S+'*')]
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
    im=[('https:'+i if i.startswith('//') else i) for i in im if isinstance(i,str) and re.search(r'\w\.\w+/.+',i)]
    og=v['me'].get('og:image') or '';og='https:'+og if og.startswith('//') else og;A=[i for i in v.get('im') or [] if not re.search(r'(?i)favicon|apple-touch|/logo|apple-icon|\.svg|klarna|social',i)]
    if b in('ulysse-nardin','nomos','arnold-son','bb-italia','poltrona-frau'):im=[og] if og else im
    if b=='nomos':
        G=[x for x in v['im'] if '/webshop/' in x and re.search(r'\.jpe?g$',x) and not re.search(r'(?i)back|rueck|clasp|schliesse|strap|band',x)];im=[re.sub(r'w=\d+','w=1024',x) for x in sorted(G,key=lambda x:(not re.search('(?i)front',x),not re.search('(?i)PR|soldat|packshot',x)))][:4]
    elif b=='schwarz-etienne':pass
    elif b=='christofle':im=[i for i in A if re.search(r'/Packshots/|/media/catalog/product/',i)]
    elif b=='saint-louis':im=[i for i in A if '/catalog/product/' in i];sk=re.search(r'-(\w{8,12})\.html',v['g']);sk=sk[1].lower() if sk else '~~';r=re.search(r'/([\w-]+)-\d+\.jpg',im[0]) if im else None;im=[i for i in im if '/'+sk in i.lower()] or [i for i in im if r and '/'+r[1]+'-' in i]
    elif b=='fp-journe':im=[i.replace('/thumbnail_','/') for i in A if re.search(r'/thumbnail_(Header|\d\dmm|elegante|Elegante)',i)][:1]
    elif b=='urwerk':im=[i for i in A if '/packshots/' in i] or [i for i in A if '/gallery/' in i or '/day-night/' in i]
    elif b=='h-moser':
        rf=(re.search(r'(\d{4}-\d{4})',v['g']) or ['','~'])[1];im=[i for i in im+A if 'soldier' in i and rf in i][:1] or [i for i in im if rf in i] or [i for i in A if rf in i and 'lifestyle' in i]
    elif b=='sacai':
        rf=v['g'].split('?')[0].split('_')[-1].lower();G=[i for i in v['im'] if i.split('/')[-1].lower().startswith(rf)];im=[i for i in G if '_v1' in i.lower()]+[i for i in G if '_v1' not in i.lower()] or im
    elif b=='pelikan':
        A=[i.split('?')[0].split('#')[0] for i in A if '/writing/' in i and not re.search(r'(?i)_intro|/home/|brand',i)];fd=A[0].rsplit('/',1)[0] if A else '~';A=[i for i in A if i.startswith(fd)];im=[i for i in A if re.search(r'(?i)fountain_?pen\W|fountain_pen_1972|_fountain\.|_image\.',i)] or [i for i in A if re.search('(?i)image|header|slider|banner',i)]
    elif b in('sonus-faber','bowers-wilkins') and not im:im=A
    im=[i for i in im if not re.search(r'/(\d{2,3})x(\d{2,3})/',i)]
    if og and not im and b not in('pelikan','fp-journe','sonus-faber','nomos'):im=[og]
    im=[i for i in im if not re.search(r'(?i)image-not-found|/files/logos?_|logo-og|placeholder|no-?image|_PACKAGING|manufacture_84bd|social_1|1200x628|apple-touch',i)]
    return [i.replace('http://','https://') for i in dict.fromkeys(im)][:6]
KINDS='ring|bracelet|earrings?|necklace|pendant|brooch|watch|bangle|cufflinks|wedding ring|cuff|single earring|charm|medallion|chain'
FASH={'burberry','lemaire','alaia','tom-ford','valentino','stella-mccartney','chloe','chanel','churchs','golden-goose','montblanc','delvaux'}
CELEB=re.compile(r'(?i)antetokounmpo|giannis|premier league|erling|haaland|nadal|lebron|norton|ronaldo|messi\b|beatles|warhol|chagall|basquiat|haring|beckham|sinatra|monroe|elvis|muhammad|dylan|hendrix|lennon|jackson|verstappen|hamilton|senna|vettel|leclerc|bubba watson|thibaut')
HINT=[(r'travel box|watch (box|case|roll)','Watch roll'),(r'\bear ?hoops?\b','Hoop earrings'),(r'\bear ?studs?\b|\bstuds$|diamond studs','Stud earrings'),(r'ear clips?','Earrings'),(r'medallion|pedant\b','Pendant'),(r'tiara|head ornament','Necklace'),(r'\bband\b(?!.*(bag|watch|leather|belt|hat))|eternelle','Band ring'),(r'\bpin\b(?! d\b)','Brooch'),(r'^camellia','Brooch'),(r'\bchain\b(?!.*(bag|bracelet|vanity|earring|ring|necklace))|pearls? strand','Necklace'),(r'solitaire diamond$|toi et moi.*diamond$','Ring'),
(r'super-?star|ball star|purestar|true-?star|running sole|\bmarathon\b|\bslide\b.*star','Sneakers'),(r'(vita|pasadena|sally) bag','Shoulder bag'),(r'flap bag','Chain bag'),(r'vanity with chain','Mini bag'),(r'earmuffs','Hat'),(r'\b(glasses|frames)( clip on sun)?$','Eyeglasses'),(r'outershirt','Overshirt'),(r'fit denim$','Jeans'),(r'besace','Messenger bag'),(r'pocket square','Scarf'),(r'fineliner|roller pen|instrument','Ballpoint pen'),(r'folio\b','Notebook'),(r'on-body bag|sling bag','Crossbody bag'),(r'henley','T-shirt'),(r'rib body','Bodysuit'),(r'warmer$','Gilet'),(r'liquid matte|lip colou?r','Lipstick'),(r'pareo','Swimsuit'),(r'badge holder|pass holder','Card holder'),(r'mina 20|le c.ur bag','Tote bag'),(r'platform shoes','Wedge'),(r'kitten heels','Pumps'),(r'scented ornament','Room diffuser'),(r'pin d multi','Card holder'),(r'pencil box|letter rack|pen box|mouse pad','Ballpoint pen'),(r'minijet|line 2 padron|biggy|slimmy|twiggy|megajet','Lighter'),(r'money clip','Wallet'),
(r'\b(high handle |espresso |cappuccino )?cup\b(?!.*egg)','Mug'),(r'corkscrew|stopper|wine cooler|strainer|tea egg|kettle|menorah|pill box|clock|egg cup|gravy boat|soup|sugar pot|etagere|étagère|tableware set|breakfast set|truffle set|placeholder|bombonière|giftbox|gift box|olive branches cup','Plate'),(r'beaker','Tumbler'),(r'centr?e? ?-?piece|centerpiece|easter egg|bauble|decoration|figur|votivelight|rabbit in silver|(eagle|tiger|owl|bear|dog|fox|lion|squirrel) in silver','Figurine'),(r'mirror|pouf|sunbed|sunlounger|chaise|sectional|credenza|screen\b|vitrine|\bbed\b(?! ?linen)|\bbox #|dining\b|\bshelving|coat rack|trolley|cabinet|\brack\b|sideboard|daybed','Armchair'),(r"lighting|pendant(?=.*(light|lamp))|suspension",'Lamp')]
HINT=[(re.compile('(?i)'+p),k) for p,k in HINT]

SHORT={'BAG','TAG','ZIP','BOX','BIG','DAY','OLD','BY','OR','DE','SET','MEN','DUO','LOW','NEW','HAT','AND','THE','PEN','CUP','TOP','SAC','LES','DAD','PRO','OFF','ON','FOR','KEY','POT','ICE','TOE','BAR','EGG','TEA','WAX','JAR','MUG','JUG','LID','ART','SKY','SEA','SUN','RED','BOW','OF','IN','MINI','DU','LA','LE'}
FURN=lambda t:next((k for p,k in((r'mattress|bed ?linen|bulb','DROP'),(r'lamp|chandelier|pendant|sconce|light\b','Lamp'),(r'\brug|carpet|tappeti','Rug'),(r'tray|centre ?piece','Tray'),(r'backpack','Backpack'),(r'placemat|plate\b|bowl','Plate'),(r'glass\b','Glass'),(r'vase','Vase'),(r'cushion|pillow','Cushion')) if re.search('(?i)'+p,t)),'Armchair')
TT=lambda t:' '.join(w if (w.lower() in('of','de','la','le','and','with','in','du','d','en','for','&') and n) else (w[:1].upper()+w[1:].lower() if w.isupper() and (len(w)>3 or w in SHORT) and not re.search(r'\d',w) else w) for n,w in enumerate(t.split()))
IT=[(r'oro bianco','white gold'),(r'oro giallo','yellow gold'),(r'oro rosa','rose gold'),(r'diamanti|diamante','diamonds'),(r'zaffir[oi]','sapphire'),(r'smerald[oi]','emerald'),(r'rubin[oi]','ruby'),(r'tanzanit\w','tanzanite'),(r'acquamarin\w','aquamarine'),(r'tormalin\w','tourmaline'),(r'perl[ae]','pearl'),(r'anello','ring'),(r'orecchini','earrings'),(r'bracciale','bracelet'),(r'collana','necklace'),(r'pendente|ciondolo','pendant'),(r'spilla','brooch'),(r'opal[ei]','opal'),(r'spinell[oi]','spinel'),(r'titanio','titanium'),(r'ceramica','ceramic'),(r'platino','platinum')]
JK=[('ジャンプスーツ','Jumpsuit'),('ワンピース','Dress'),('サングラス','Sunglasses'),('メガネ|眼鏡|オプティカル','Eyeglasses'),('ショートパンツ|ハーフパンツ','Shorts'),('パンツ','Trousers'),('スカート','Skirt'),('コート','Coat'),('ブルゾン','Blouson'),('ジャケット','Jacket'),('カーディガン','Cardigan'),('ベスト','Vest'),('シャツ','Shirt'),('トートバッグ|トート','Tote Bag'),('ショルダーバッグ','Shoulder Bag'),('ハンドバッグ','Handbag'),('バックパック|リュック','Backpack'),('ポーチ|クラッチ','Pouch'),('財布|ウォレット','Wallet'),('カードケース','Card Holder'),('バッグ','Bag'),('グローブ|手袋','Gloves'),('ニット|セーター','Sweater'),('プルオーバー','Top'),('トップ','Top'),('チュニック','Tunic'),('ストール|スカーフ','Scarf'),('帽子|ハット|キャップ','Hat'),('スニーカー','Sneakers'),('ブーツ','Boots'),('サンダル','Sandals'),('シューズ','Shoes'),('ソックス|靴下','Socks'),('腕時計|ウオッチ|ウォッチ','Watch')]
JM=[('ポリエステル','polyester'),('コットン|綿','cotton'),('ウール|毛','wool'),('ナイロン','nylon'),('リネン|麻','linen'),('シルク|絹','silk'),('キュプラ','cupro'),('レーヨン','rayon'),('ポリウレタン','polyurethane'),('アクリル','acrylic'),('トリアセテート','triacetate'),('アセテート','acetate'),('テンセル|リヨセル','lyocell'),('カシミヤ','cashmere')]
FINE=set('roberto-coin picchiotti pasquale-bruni vhernier chimento foundrae oscar-heyman'.split())
FASHB=set('sacai roberto-cavalli au-depart moreau moynat metier dunhill guidi pierre-hardy andrea-wazen rupert-sanderson tyler-ellis begg issey-miyake maison-michel globe-trotter'.split())
AUTO=r'(?i)self-?winding|automatic(?:ally)?[- ](?:wound|winding|movement|calib|micro)|\bautomatic\b|micro-?rotor'
MANU=r'(?i)(?:manual(?:ly)?|hand)[- ](?:wound|winding)|manual movement'
def move(t):
    a=re.search(AUTO,t);m=re.search(MANU,t);q=re.search(r'(?i)electromechanical|quartz movement',t)
    if q:return 'quartz'
    if a and m:return ''
    return 'automatic' if a else 'manual' if m else ''
BAGK=[('backpack','Backpack'),('briefcase|laptop','Briefcase'),('passport','Passport holder'),('card ?holder|card case','Card holder'),('wallet','Wallet'),('luggage tag|address tag','Luggage tag'),('weekend|holdall|duffle|travel bag','Weekend bag'),('washbag|wash bag|toiletry|organiser','Wash bag'),('phone','Phone case'),('basket','Basket bag'),('tote|shopper','Tote bag'),('clutch|pochette','Clutch'),('pouch','Pouch'),('hobo','Hobo'),('bucket','Bucket bag'),('cross-?body','Crossbody bag'),('top[- ]handle|handheld|handbag|hand bag','Handbag'),('shoulder','Shoulder bag'),('\\bbag\\b','Shoulder bag')]
def bagk(t,D):
    from cls import sub
    if sub(t) or any(p.search(t) for p,k in HINT if k in('Messenger bag','Tote bag')):return None
    return next((k for p,k in BAGK if re.search('(?i)'+p,t)),None) or next((k for p,k in BAGK if re.search('(?i)'+p,D[:420])),None)
def former(T,cur):
    """the regular price of an item on sale: 'Regular price . $230 . Regular price . $795 . Sale price' or '$625.00 . Regular price . $895.00 Sale price'"""
    h=T[:420];q=[x for x in money(h)]
    if re.search(r'(?i)sale price|save \d|-\d\d ?%',h) and len(q)>1:
        a=max(x[2] for x in q[:3] if x[1]==q[0][1])
        if a>q[0][2]*1.02 and a<q[0][2]*12:return a,q[0][1]
    return None
def grab(b,u,v):
    o=(v['ld'] or [{}])[0] or {};T=cl(v['tx']);h1=un(v['h1']);ti=un(v['ti']);D=un(o.get('description') or v['me'].get('og:description') or '');q=u.split('?')[0].rstrip('/').split('/');last=q[-1]
    t0=T.find(h1) if h1 else -1;T1=T[t0+len(h1):] if t0>=0 else T;seg=[x.strip() for x in T1.split(' · ')];name=un(o.get('name'))
    r=dict(t=TT(h1),ty=un(o.get('category')).split('>')[-1].strip() if isinstance(o.get('category'),str) else '',body=D,hd=None,col=un(o.get('color')) if isinstance(o.get('color'),str) else '',g='',ref='',lim='',end=False,disc=False,av=True)
    P=price(b,v,o,T1,400);f=former(T1,P[1])
    if f:P=(f[0],f[1],P[2]);LOG[b]['former']+=1
    r['p'],r['cur'],r['av']=P;f1=lambda p,t=T:(re.search(p,t) or [None,''])[1].strip()
    m=re.search(r'(?i)limited (?:edition )?(?:to|of) (\d[\d,]*) (?:pieces|watches|pens|units|copies|bags)',T[:6000])
    if m:r['lim']=m[1].replace(',','')
    W=lambda x:'women' if re.search(r"(?i)\bwom[ea]n'?s?\b|\bladies\b|for her\b",x) and not re.search(r"(?i)\bm[ea]n'?s?\b",x) else 'men' if re.search(r"(?i)\bm[ea]n'?s?\b",x) and not re.search(r"(?i)\bwom[ea]n",x) else ''
    r['g']=W(ti) or W(D[:200])
    if b=='christofle':
        r['t']=ti.split(' | ')[0];x=T.find('Description ·');r['body']=T[x:x+900] if x>0 else '';m=re.search(r'\$([\d,]+) · Add',T);r['p'],r['cur']=(num(m[1]),'USD') if m else (0,'USD')
        if h1 and len(h1)>6:r['t']=h1
        r['ref']=f1(r'Reference · (\w+)');r['ty']=f1(r'Family · ([^·]+)')
        if re.search(r"(?i)colou?r chart|cloth|polish|care|gift|engrav|the .* collection|lookbook",r['t']) or not r['ref']:return
        r['body']+=' . '+f1(r'Materials · ([^·]+)')
    elif b=='saint-louis':
        r['t']=TT(re.sub(r' (?:GB|FR|US|N° ?\d+)$','',ti));r['ref']=f1(r'SKU (\w+)');r['body']='crystal . '+f1(r'· Description · ([^·]+)')[:400]
        if ':' in ti or len(ti)>64:r['t']=TT(h1)
        if re.search(r'(?i)gift|lampshade|replacement|bulb|\bpart\b|stopper',ti):return
    elif b=='carl-hansen':
        m=re.match(r'(?:Buy )?(.+?) \| (.+?)(?: designed)? by (.+?) \|',ti)
        if not m:return
        r['t']=f'{m[1]} {m[2]}';r['ds']=m[3];r['body']=T[T.find('· '+m[1]+' |'):][:500];r['hd']=FURN(m[2])
        if re.search(r'(?i)series|collection|cushion|care|sample',r['t']):return
    elif b=='bb-italia':
        m=re.match(r'(.+?) - B&B',ti);r['t']=m[1] if m else '';r['ds']=seg[1] if len(seg)>1 else '';r['hd']=FURN(u+' '+r['t']);r['body']=f1(r'Technical information · (.{20,700})')[:500]
        r['ref']=''
        if not m:return
    elif b=='poltrona-frau':
        if ' | ' not in h1:return
        r['t']=h1.replace(' | ',' ');r['ds']=re.split(r' - ',ti)[-1] if ' - ' in ti else '';r['hd']=FURN(h1);r['body']=D
    elif b in('fp-journe','urwerk'):
        r['hd']='Watch';r['ref']=f1(r'Ref\. ([A-Z0-9]+)',T1[:120]) if b=='fp-journe' else '';r['body']=T1[:2600]
        if b=='fp-journe':
            r['t']=h1[:1].upper()+h1[1:]+((' '+r['ref']) if r['ref'] and r['ref'].lower() not in h1.lower() else '')
            if 'back' in last or not r['ref'] or not re.search(r'Calibre \d',T1[:200]):return
            c=q[-2].replace('-collection','').replace('-',' ').title()
            if 'black-label' in u:r['t']+=' Black Label'
        else:
            if re.search(r'(?i)spacetime|collection$',h1) or not re.search(r'(?i)ur-|opus|amc|emc',h1) or 'legends' in h1.lower():return
        r['p']=0
    elif b=='ulysse-nardin':
        r['hd']='Watch';r['ref']=f1(r'(\d{3,4}-[\w/-]+)$',h1)
        if not r['ref']:return
        r['disc']='no longer available' in T[:900] or 'discontinued' in u
    elif b=='nomos':
        r['t']=re.split(r' [–|] ',ti)[0];r['hd']='Watch';r['ref']=f1(r'Ref\. ([\w.]+)')
        if not r['ref'] or '/store/' in u or '/give-aways/' in u or not re.search(r'\d',last):return
        r['t']+=' '+r['ref'];i=T.find('Ref. '+r['ref']);r['body']=T[i:];r['p']=0
    elif b=='h-moser':
        r['t']=re.split(r' - H\. Moser',ti)[0];r['hd']='Watch';r['ref']=f1(r'REF\. ([\w-]+)')
        if not r['ref'] or not name:return
        r['t']+=' '+r['ref'];r['body']=T[T.find('Technical Spec'):][:900]
    elif b=='arnold-son':
        r['hd']='Watch';r['ref']=last.split('-')[-3:] and '-'.join(last.split('-')[-3:]).upper()
        if not re.search(r'\d',r['ref']) or not re.search(r'Case Material',T):return
        r['ref']=re.sub('-','.',r['ref']);r['body']=T[T.find('Case Material'):][:700];r['p']=0
    elif b=='laurent-ferrier':
        r['hd']='Watch';r['disc']='No longer available' in T[:700] or bool(re.search('Archive',h1+name));r['t']=re.sub(r'\s*\[Archived?\]','',h1).replace('‑','-');r['ref']=f1(r'(LCF[\w.]+)');r['t']+=' '+r['ref'];r['body']=T
        if re.search(r'(?i)strap|book|pen\b|gift',h1) or not r['ref']:return
    elif b=='schwarz-etienne':
        r['hd']='Watch';r['ref']=f1(r'SKU: (\w+)');r['body']=T[T.find('Additional information'):][:900];r['t']=TT(h1)+(' '+r['ref'] if r['ref'] else '')
    elif b=='roberto-coin':
        r['t']=re.sub(r'^Roberto Coin ','',ti.split(' | ')[0]).replace('Ventian','Venetian').replace(' Xx ',' XX ');r['ref']=f1(r'SKU: (\w+)')
    elif b=='picchiotti':
        m=re.match(r'(\w+)[^"“]*["“](.+?)["”]',ti)
        if not m or not D:return
        e=(m[1]+' . '+D).lower()
        for p,x in IT:e=re.sub(p,x,e)
        kd=next((x for x in('earrings','bracelet','necklace','pendant','brooch','ring') if x in e.split(' . ')[0]),None)
        if not kd:return
        g=[x for x in('sapphire','emerald','ruby','tanzanite','aquamarine','tourmaline','opal','spinel','pearl') if x in e][:1];r['t']=' '.join([re.sub(r'(?i)\s*-?\s*cocktail ring','',re.sub(r'^.*•\s*','',m[2].replace('™',''))).replace(' - ',' ').strip(' -').replace('xpandable','Xpandable')]+[x.title() for x in g]+[kd.title()]);r['body']=e;r['ref']=f1(r'SKU: ([\w-]+)');r['hd']=kd.title()
    elif b=='pasquale-bruni':
        if not h1:return
        x=ti.split(' | ')[0];r['t']=x.replace(': ',', ') if len(x)>8 and 'Luxury' not in x else TT(h1);m=re.search(r'^\W*\$([\d,.]+)',T1[:40]);r['p'],r['cur']=(num(m[1]),'USD') if m else (0,'USD');r['ref']=f1(r'^(\w+)',last).upper();r['body']=(seg[1] if len(seg)>1 else '')+' . '+D
        r['t']=re.sub(r'(?i)collier','necklace',r['t'])
    elif b=='vhernier':
        n=re.split(r' [–|] ',ti)[0];r['t']=n;m=re.search(re.escape(n.upper())+r' · ([^·]+) · (?:From )?\$([\d,.]+)',T) or re.search(re.escape(n.upper())+r' · ([^·]+)',T)
        r['body']=(m[1] if m else '')+' . '+D;r['p'],r['cur']=(num(m[2]),'USD') if m and m.lastindex==2 else (0,'USD');r['ref']=last.split('-')[-1].upper()
        if re.search(r'(?i)earclips?',n):r['hd']='Earrings'
        g=re.findall(r'(?i)white gold|rose gold|yellow gold|titanium|diamond|aluminium|mother[- ]of[- ]pearl|jade|turquoise|rock crystal|ebony',r['body'].split(' . ')[0]);g=list(dict.fromkeys(x.lower() for x in g))[:2]
        if g:r['t']+=', '+' & '.join(TT(x).title() for x in g)
    elif b=='chimento':
        c=re.sub(r'^chimento-|-(ring|earrings?|bracelets?|necklaces?|pendant|bangle|chain|collier).*$','',last).replace('-',' ').title().replace('X Tend','X-Tend');r['ref']=f1(r'^\W*([0-9][A-Z][0-9A-Z]{5,})',T1);r['t']=f'{c} {h1}'+(f" {r['ref']}" if r['ref'] else '');r['p']=0
        x=T.find('Characteristics');r['body']=T[x:x+260] if x>0 else D
        if not r['ref']:return
    elif b=='moynat':
        r['ref']=f1(r'^\W*([A-Z]\w+-\d+)',T1);r['col']=f1(r'Colour - ([^·]+)')
        if re.search(r'(?i)strap|sticker|personal|gift',h1):return
        r['t']=re.sub(r'^(\d+CC)\b(?!.*Card)','\\1 Card Holder',r['t'])
    elif b=='pierre-hardy':
        r['col']=f1(r'COLOR: ([^·]+?)(?: ·| COLLECTION)');r['body']=(seg[0] or (seg[1] if len(seg)>1 else ''))+' . '+D+' . '+f1(r'Product Details · (.{0,500})').split('Care ·')[0]
    elif b=='lladro':
        r['p'],r['cur'],r['av']=(offers({'offers':o.get('offers')}) or [(0,'USD',True)])[0];r['ref']=f1(r'(\d{8})',last)
        if r['ty']=='Test Configurables' or not r['p'] or re.search(r'(?i)gandhi|refill|\(christmas\)|baby ',h1):return
        r['ty']='';r['t']=h1.rstrip('.').replace('. Limited Edition','')
        if 'imited' in h1:r['lim']=r['lim'] or 'Limited'
        r['body']=D+' . porcelain' if 'crystal' not in h1.lower() else D
    elif b=='guidi':
        r['ref']=f1(r'Model: ([\w-]+)');r['t']=TT(h1)+(' '+r['ref'] if r['ref'] and r['ref'].lower() not in h1.lower() else '');r['col']=f1(r'Color: .{0,140}?> · ([A-Z][A-Z ]+) ·')
    elif b=='maison-michel':
        x=(ti+' . '+D)[:240];k={'CHAPEAU':'Hat','Hair Pins, Claws & Clips':'Hair clip'}.get(r['ty']) or next((z for p,z in(('beret','Beret'),('beanie|bonnet','Beanie'),('cap\\b|casquette','Cap'),('headband|serre','Headband'),('barrette|clip|comb','Hair clip'),('scarf|foulard','Scarf'),('glove','Gloves'),('hat|chapeau|fedora|capeline','Hat')) if re.search('(?i)'+p,x)),'Hat')
        if k=='Hat':k=next((z for p,z in(('beret','Beret'),('beanie','Beanie'),('\\bcap\\b','Cap'),('bucket','Bucket Hat'),('fedora','Fedora Hat')) if re.search('(?i)'+p,x)),'Hat')
        r['t']=h1 if k.split()[0].lower() in h1.lower() else f'{h1} {k}';r['hd']=k;r['ref']=last.split('-')[-1];r['col']=f1(r'Color : ([^·]+)');m=re.search(r'(?i)(abaca straw|panama straw|straw|wool felt|rabbit felt|felt|cotton|wool|cashmere|leather|velvet|tweed|raffia|satin|crystal)',D);r['t']+=(', '+m[1].title() if m else '')
        if r['p']==0:r['p'],r['cur']=(money(T1[:160]) or [(0,'USD',0)])[0][2],(money(T1[:160]) or [(0,'USD',0)])[0][1]
    elif b=='globe-trotter':
        if re.search(r'(?i)peanuts|replacement|wheel|strap|label|gift|care\b|handle|packing cube|air ?tag|luggage tags?|snoopy',h1):return
    elif b=='metier':
        hw=[w.lower() for w in h1.split()];x=' '.join(w for w in name.split() if w.lower() not in hw);bag=x.startswith('Bag ');x=x[4:] if bag else x;r['col']=x;r['t']=h1+(' Bag' if bag else '')+(', '+x if x and len(x)<44 else '')
        if re.search(r'(?i)\bset\b|monogram|gift|insert|sunseeker|strap$|^chain|bookmark',h1):return
    elif b=='begg':
        r['t']=re.sub(r'\s*[-|] (?:Reversible Jacquard Blanket - )?Begg x Co.*$','',ti);r['body']=(seg[1] if len(seg)>1 else '')+' . '+D;ix=next((i for i,x in enumerate(seg[:6]) if '%' in x),-1);r['col']=seg[ix+1] if ix>=0 and len(seg)>ix+1 and len(seg[ix+1])<40 else '';r['ty']={'Throws':'Throw blanket'}.get(r['ty'],r['ty'])
        if '%' not in r['body'][:60]:r['body']=f1(r'(\d+% [A-Z][^·]{3,60})',T1[:200])+' . '+D
    elif b=='dunhill':
        r['g']='men';r['body']=D+' . '+f1(r'DETAILS & COMPOSITION · Shipping & Returns .{0,200}? · (- .{10,500}?) ·');r['ref']=last.split('-')[-1].replace('.html','')
        r['col']=r['col'].replace('_',' ').title()
    elif b=='valmont':
        if not name or not r['p']:return
        r['t']=name or h1;r['hd']='Eau de parfum' if re.search(r'(?i)eau de|parfum|fragrance|perfume',T1[:700]) else 'Foundation' if re.search(r'(?i)teint|foundation',h1) else 'Face cream'
        if re.search(r'(?i)gift|set\b|coffret|sample|ritual|priming|\bpack\b',h1):return
    elif b=='oscar-heyman':
        r['t']=re.sub(r'(?i)([\d.]+) ?tcw','\\1ct',h1);r['p']=0;r['ref']=f1(r'Ref\. (\w+)');r['body']=D+' . '+h1
    elif b=='foundrae':
        if re.search(r'(?i)personali|custom|initial|gift|book|chain extender|engravable',name+' '+h1+' '+ti):return
        r['t']=re.sub(r'\s*\|\s*',' ',re.sub(r' \| FoundRae$','',ti));r['body']=name.replace('|',' ')+' . '+D
        if r['p'] and r['cur']!='USD':r['p']=0
    elif b=='andrea-wazen':
        x=(re.search(r'\|\s*(?:Women\'s )?([^|]+?)\s*\|',ti) or ['',''])[1];x='' if x.lower() in('shoe','shoes') else x;y=re.search(r'(?i)(sandal|pump|mule|boot|slingback|flat|clutch|bag|bracelet|sneaker)s?\b',seg[1] if len(seg)>1 else '')
        k=x or (y[1] if y else '');n=TT(re.sub(r'(?i)\bmule\b','Mule',h1)).title().replace('Aw ','AW ')
        hw=set(re.findall(r'[a-z0-9]+',(h1+' '+k).lower()));col='-'.join(w for w in last.split('-') if w not in hw and w not in('copy','high','mid','low'));r['col']=col.replace('-',' ').title() if col and len(col)<30 else ''
        r['t']=n+('' if not k or k.lower() in n.lower() else ' '+k.title())+(', '+r['col'] if r['col'] else '')
        if not k and not re.search('(?i)mule|sandal|boot|pump|bag',n):r['hd']='Pumps' if not re.search('(?i)sandal|strap',D) else 'Sandals'
        r['g']='women'
        if re.search(r'(?i)bebe|baby|\bkids\b',h1+last) or re.search(r'(?i)\bmini\b',h1) and 0<r['p']<400:return
    elif b=='roberto-cavalli':
        if re.search(r'(?i)franck muller|\bwatch\b',h1):return
        q2=money(T1[:60]);r['p'],r['cur']=(q2[0][2],q2[0][1]) if q2 else (0,'EUR');r['ref']=f1(r'ID: ([\w-]+)');x=re.sub(r'(?i)\s*(sunglasses )?roberto cavalli(?=$)',lambda m:' Sunglasses' if m[1] else '',h1).strip();r['t']=re.sub(r'(?i)^eau','Eau',x) or h1;r['g']='women' if '/women/' in u else 'men' if '/men/' in u else r['g'];y=f1(r'(?:Upper|Outer|Main|Fabric)[^:·]{0,14}:([^/·]+)');r['body']=D+(' . '+y if y and 'hircus' not in y and 'taurus' not in y.lower() else '')
        if x in('Sunglasses',''):r['t']=('Cat-Eye ' if 'ateye' in D else '')+'Sunglasses '+r['ref'].split('-')[0]
        r['body']=re.sub(r'(?i)silk loafers','loafers',r['body'])
    elif b=='au-depart':
        r['col']=f1(r'Colour: ([^·]+)');k=next((z for p,z in(('backpack','Backpack'),('top-handle|top handle','Top Handle Bag'),('crossbody','Crossbody Bag'),('shoulder','Shoulder Bag'),('tote','Tote Bag'),('briefcase|document','Briefcase'),('duffle|weekend|travel bag|trunk','Travel Bag'),('card ?holder|card case','Card Holder'),('wallet','Wallet'),('pouch|clutch','Pouch'),('charm|key','Key Ring')) if re.search('(?i)'+p,D[:260])),'')
        r['t']=h1+('' if not k or k.split()[-1].lower() in h1.lower() else ' '+k)+(', '+r['col'] if r['col'] and r['col'].lower() not in h1.lower() else '');r['g']='' 
    elif b=='moreau':
        r['t']=TT(h1);r['col']=f1(r'External Color: ([^·]+?)(?: Other| ·|$)');r['body']=D.split('Shipping')[0]
        if h1 in('Promenade',) :pass
    elif b=='tyler-ellis':
        m=seg[1] if len(seg)>1 and not seg[0] else seg[0];r['t']=h1+(', '+m if m and len(m)<46 and '$' not in m else '');r['body']=m+' . '+D;r['g']='women'
        if r['p']==0:x=money(T1[:200]);r['p'],r['cur']=(x[0][2],x[0][1]) if x else (0,'USD')
    elif b=='rupert-sanderson':
        c=next((x for x in seg[:3] if x and '$' not in x),'');k=next((x for x in seg[:5] if re.search(r'mm \||\| ',x)),'');k=next((z for p,z in(('sling','Slingback Pumps'),('loafer','Loafers'),('sandal','Sandals'),('boot','Boots'),('ballet|flat','Ballet Flats'),('mule','Mules'),('sneaker','Sneakers'),('pump|high heel|mid heel|low heel','Pumps')) if re.search('(?i)'+p,k)),'Pumps');r['t']=f'{h1} {k}'+(', '+c if c else '');r['col']=c;r['g']='women';r['body']=c+' . '+f1(r'(\d+mm)')+' heel . '+D
        if re.search(r'(?i)gift|bridal service|appointment',h1):return
    elif b=='hasselblad':
        if re.search(r'(?i)adapter|battery|charger|cap\b|hood|strap|filter|cable|case|tripod|cleaning|tube|backpack|sling|\bbag\b|ssd|card\b|grip|holster|mask|viewfinder|control|remote|plate',h1):return
        r['hd']='Camera';x=h1.split(' - ')[0];r['t']=x+(' Lens' if x.startswith(('XCD','HC')) and 'Kit' not in x else ' Camera' if re.fullmatch(r'(X2D|907X|X1D)[^K]*',x) else '')
    elif b in('sonus-faber','bowers-wilkins'):
        x=re.split(r' [|] ',ti)[0];x=re.sub(r'^'+re.escape(h1)+r' (?:- )?','',x);r['t']=(h1+' '+TT(x).title()).strip() if x and x.lower()!=h1.lower() else h1;r['hd']='Speaker';r['body']=T1[:900]
        if re.search(r'/details|kit|bracket|mount|stand\b|grille|cable|install',u) or not h1:return
        if b=='sonus-faber':
            r['p']=0;x=re.split(r'\s*\|',ti)[0].strip();r['t']=x
            if re.search('(?i)stand',u+h1) or len(x)<6:return
        elif re.search(r'(?i)in-?wall|in-?ceiling|custom theater|installation|recertified',ti):return
        r['t']=r['t'].replace('Hdmi','HDMI')
    elif b=='pelikan':
        if u.split('?')[0].count('/')<7:return
        n=ti.split(' - ')[0].replace('®','');r['t']=re.sub(r'\s+',' ',n);r['hd']='Fountain pen';r['p']=0;r['body']=T1[:1200]
        if len(n)<5 or re.fullmatch(r'(?i)archive|special editions?|maki-e|classic|souver.n|limited editions?|pura|toledo|jazz|ineo|epoch|raden|stola|twist|elegance|premium|writing',n.strip()):return
    elif b=='sacai':
        r['body']=re.sub(r'(?i)([A-Z ]+?) (\d{1,3}) ?[%“]',lambda m:f' {m[2]}% {m[1].strip().lower()}',re.split(r'(?i)\s(?:PARTS?|LIN(?:ER|ING)|FILLING|FRONT|HANDLE|TOP|LOGO|BODY ?2|CARD|METAL|RIB|SOLE|INSOLE|COLLAR|SLEEVE|TRIM|BOTTOM)\s?\w*\s?\w*\s?:',f1(r'· MATERIALS · (.{4,260}?) · (?:SHIPPING|COUNTRY)'))[0].replace('OUTER:','').replace('BODY1:','').replace('BODY:','').replace('Outer:',''));r['g']='men' if re.search(r'(?i)\d+m-\d+|_scm-|cm-|-m-',last) else 'women' if re.search(r'_\d\d-\d{5}(?!m)',last) else '';r['ref']=last.split('_')[-1].upper();r['col']=f1(r'(?i)color: ([A-Z/ ]+?) ·')
        if re.search(r'(?i)smythson',h1):return
        r['t']=h1
    elif b=='issey-miyake':
        ks=[(m.end(),m.end()-m.start(),e) for p,e in JK for m in re.finditer(p,D.split('。')[0])];k=max(ks)[2] if ks else next((e for p,e in JK if re.search(p,D)),None);br=un((o.get('brand') or {}).get('name') if isinstance(o.get('brand'),dict) else '')
        if not k or not name:return
        name=__import__('unicodedata').normalize('NFKC',name);n=TT(name).title() if name.isupper() else name;n=re.sub(r'\b(Ii|Iii|Iv|Vi|Vii|Viii|Ix|Xi)\b',lambda m:m[1].upper(),n);n=re.sub(r'\s*:\s*',' ',n);n=re.sub(r'\bIm-','IM-',n).replace('Type-U','Type-U');ln={'HOMME PLISSÉ ISSEY MIYAKE':'Homme Plissé','PLEATS PLEASE ISSEY MIYAKE':'Pleats Please','BAO BAO ISSEY MIYAKE':'Bao Bao','IM MEN':'IM Men','132 5. ISSEY MIYAKE':'132 5.','A-POC ABLE ISSEY MIYAKE':'A-POC Able','me ISSEY MIYAKE':'me','HaaT':'HaaT'}.get(br,'')
        r['t']=' '.join(x for x in(ln,n,k if k.lower() not in n.lower() else '') if x);r['hd']=k;r['g']='men' if br in('HOMME PLISSÉ ISSEY MIYAKE','IM MEN') else 'women' if br in('PLEATS PLEASE ISSEY MIYAKE','me ISSEY MIYAKE','HaaT','132 5. ISSEY MIYAKE') else '';r['ref']=last.upper();e=[]
        for p,x in JM:
            for m in re.finditer(r'(?:'+p+r')\s*[:：]?\s*(\d{1,3})\s*[%％]',T):e.append((m.start(),f'{m[1]}% {x}'))
        if not e:
            for p,x in JM:
                if x!='wool' or 'ウール' in D:
                    if re.search(r'(?:'+p+r')(?!の?(?:よう|ライク|調|風))',D[:260]):e.append((D.find('。'),x))
        r['body']=' '.join(x for _,x in sorted(set(e))[:4])+' .';r['ti2']=br
        if re.search(r'(?i)watch|book|moleskine|parfum',br+k):return
    elif b=='flos':return
    else:return
    if re.search(r'(?i)gift card|christmas ornament|^kids|kids. |girls. |boys. |care kit|swatch|replacement|spare part|aftercare|strap only|e-?gift|sample\b|shoe ?care|laces$|dust ?bag',r['t']):LOG[b]['left out by name']+=1;return
    if not r['hd'] and b in('metier','au-depart','moynat','moreau','guidi','globe-trotter','issey-miyake','sacai','pierre-hardy','tyler-ellis'):r['hd']=bagk(r['t'],D) if b!='sacai' and not re.search('(?i)shoe|boot|derby|tobacco|wine|bottle',r['t']) else ('Shoulder bag' if re.search(r'(?i)\bbag\b',r['t']) and bagk(r['t'],'')=='Shoulder bag' else None)
    if not r['hd'] and b=='saint-louis':r['hd']='Tumbler' if re.search(r'(?i)glass|old fashion|shaker|carafe|decanter|tumbler|goblet|flute|bucket|pitcher',r['t']) else 'Vase' if re.search(r'(?i)\bbox\b|paperweight|the rat|egg',r['t']) else None
    if not r['hd'] and b=='guidi' and re.search('(?i)shoe',r['t']):r['hd']='Derby shoes'
    if not r['hd'] and b=='andrea-wazen' and 'latform' in r['t']:r['hd']='Platform sandals' if re.search('(?i)sandal|strap',D) else 'Platform pumps'
    if not r['hd'] and b=='lladro':r['hd']='Tumbler' if 'glass' in r['t'].lower() else 'Mug' if re.search('(?i)cups? ',r['t']) else 'Lamp' if re.search('(?i)lamp|light',r['t']) else None if re.search(r'(?i)table|plate|vase|diffuser|candle|chair',r['t']) else 'Figurine'
    if r['hd']=='DROP':return
    if not r['hd']:
        for p,k in HINT:
            if p.search(r['t']) and not (b in FASHB and k in('Armchair','Lamp','Plate','Figurine','Mug','Tumbler','Brooch','Necklace')):r['hd']=k;break
    if b in FINE:r['body']=re.sub(r'(?i)\b(gold|silver)([- ])(tones?|toned|colou?red?|finish(?:ed)?|metal)\b',' ',r['body'])
    if CELEB.search(r['t']):LOG[b]['celeb']+=1;return
    r['im']=imgs(b,v,o);return r
GM=[(r'18[- ](?:karat|k|ct) gold$','골드','gold'),(r'mineral composite|\bMCF\b','미네랄 컴포지트',''),(r'ceramic composite|\bCCF\b','세라믹 컴포지트',''),(r'honey ?gold','허니 골드','gold'),(r'(?:rose|pink|red|5n|everose|sedna|king|armor) ?gold','로즈 골드','rg'),(r'white ?gold','화이트 골드','wg'),(r'yellow ?gold','옐로 골드','yg'),(r'platin(?:um|ium)','플래티넘','platinum'),(r'titanium','티타늄','titanium'),(r'lucent steel|ever.?brilliant steel|stainless steel|\bsteel\b','스테인리스 스틸','steel'),(r'\bceramic\b','세라믹','ceramic'),(r'bronze','브론즈','bronze'),(r'carbon','카본','carbon'),(r'cermet','서멧','ceramic'),(r'breitlight','브라이트라이트','')]
def metals(t):
    r=[];x=re.sub(r'(?i)(gold|steel|titanium|platinum)[- ](plated|toned?|coloured|colored)',' ',t)
    for p,k,i in GM:
        m=re.search('(?i)'+p,x)
        if m:r.append((m.start(),k,i));x=re.sub('(?i)'+p,' '*3,x)
    return [(k,i) for _,k,i in sorted(r)][:3]

def wfacts(b,v,o,T,r):
    f=lambda p,t=T:(re.search(p,t) or [None,''])[1];mt=d=w=mv=pr='';D=un(o.get('description') or v['me'].get('og:description') or '')
    if b=='ulysse-nardin':mt=f(r'(?i)timepiece [\w/.-]+, (.{3,80}?) case',D) or f(r'(?i)Case · Material:? · ([^·]+)');d=f(r'Ø ([\d.]+) mm');w=f(r'(?i)water[- ]resistance[^·]*:? · (\d+) ?m');mv={'s':'automatic','m':'manual','a':'automatic'}.get(f(r'Caliber UN-[\w-]+ · ([A-Za-z-]+wind)')[:1].lower(),'');pr=f(r'Power Reserve \(H\): · (\d+)')
    elif b=='nomos':
        B=re.sub(r'<[^>]*>?',' ',r['body']);B=B.split('Accessories')[0][:3500];mt=f(r'(?i)\b(two-tone [^·.]{0,60}|stainless steel(?: and [a-z]+ gold)?|(?:18[- ](?:karat|k|ct) )?(?:rose|yellow|white) gold|18[- ](?:karat|k|ct) gold|ceramic|titanium)\b',B);d=f(r'(?i)([\d.]+)[- ]mil+imeters?',B) or f(r'(?i)diameter of ([\d.]+) ?(?:mm|mil)',B);w=f(r'(?i)(\d+) ?atm',B);w=str(int(w)*10) if w else '';mv=move(B) or ('automatic' if 'neomatik' in r['t'].lower() else '');pr=f(r'(?i)power reserve[^·\d]{0,30}·? ?(?:up to |approx\. )?(\d+) hours',B)
        if re.search(r'(?i)\bgold\b|white gold',r['t']) and 'gold' not in mt.lower():mt=''
        if 'two-tone' in mt.lower():mt='stainless steel, yellow gold' if 'yellow gold' in mt.lower() else ''
    elif b=='h-moser':mt=f(r'· Case · Material · ([^·]+)');d=f(r'· Diameter · ([\d.]+)');w=f(r'Water Resistance · (\d+) ATM');w=str(int(w)*10) if w else '';mv=move(f(r'Calibre · [^·]+ · Type · ([^·]+)'));pr=f(r'(?i)Power Reserve · (?:minimum )?(\d+)')
    elif b=='arnold-son':mt=f(r'Case Material: · ([^·]+)');d=f(r'Case Material: · [^·]+ · Diameter: · ([\d.]+)');w=f(r'Water resistance: · [^·]*?\((\d+) met');pr=f(r'Power reserve: · (?:over )?(\d+)');x=f(r'(?i)A&S\d{4}[^.·]{0,40}?(self-winding|automatic|hand-wound|hand-winding|manual(?:ly)?[- ]w\w+)',T);mv='automatic' if x[:1].lower() in 'sa' and x else 'manual' if x else move(T.split('Related')[0])
    elif b=='laurent-ferrier':
        B=D+' '+f(r'Message \(optional\)(.{0,2500})');mt={'G':'white gold','R':'red gold','J':'yellow gold','T':'titanium','A':'stainless steel','P':'platinum'}.get(f(r'LCF\.?\d+(?:\.\d+)?\.([A-Z])\w?\.'),'');d=f(r'(?i)\b(3\d(?:\.\d)?|4\d(?:\.\d)?) ?mm',B);w=f(r'(?i)water[- ]resist[^·\d]{0,20}(?:· )?(?:to )?(\d+) ?m',B);pr=f(r'(?i)power reserve[^·\d]{0,16}(?:· )?(\d+) ?h',B);mv=move(B+' '+r['t'])
    elif b=='schwarz-etienne':mt=f(r'Case ([A-Z][^·]{3,40})');d=f(r'Diameter ([\d.]+) mm');w=f(r'/ (\d+) m\b');mv=move(f(r'· Type ([^·]+)'));pr=f(r'Power reserve (\d+)')
    elif b=='fp-journe':
        T=re.sub(r'\s+',' ',re.sub(r'<[^>]*>',' ',T));B=f(r'Main characteristics(?: ·)* (.{20,900}?)(?: · (?:Dimensions|Indications)| Dimensions | Indications |$)');mt=f(r'· Case: · ([^·]+)');d=f(r'· Case: · [^·]+ · Diameter: · ([\d.]+) ?mm(?! or)') if ' or ' not in f(r'· Case: · [^·]+ · Diameter: · ([^·]+)') else '';mv='quartz' if re.search(r'(?i)electromechanical|quartz',B) else move(B);pr=f(r'Power reserve: (?:min\. )?(\d+)',B);xy=re.search(r'· Case: · [^·]+ · Dimensions: · ([\d.]+) x ([\d.]+) mm',T)
    elif b=='urwerk':
        i=T.find('· Dimensions ·');B=T[i:i+1900] if i>0 else '';d='';mt=f(r'· Case · ([^·]+)',B) or '';w=f(r'(?i)(\d+) ?m\b',f(r'· Water resistance · ([^·]+)',B));mv=move(f(r'· Calibre · ([^·]+)',B));pr=f(r'· Power reserve · (\d+)',B);xy=re.match(r'· Dimensions · (?:Width:? )?([\d.]+) ?mm x (?:length:? )?([\d.]+) ?mm',B)
    else:return {}
    M=metals(mt);k18=bool(re.search(r'(?i)\b18 ?-?(k|ct|carat)|\b750\b|750/1000',mt)) and any('골드' in k for k,_ in M);sp={}
    if M:sp['소재']=', '.join(('18K '+k if k18 and '골드' in k else k) for k,_ in M)
    if d and 14<=float(d)<=60:sp['케이스']=('%.1f'%float(d)).rstrip('0').rstrip('.')+'mm'
    if b in('fp-journe','urwerk') and xy and not d:sp['케이스']=f'{xy[1]} x {xy[2]}mm'
    q=re.search(r'(?i)self-?winding|automatic|quartz|manual|hand-?wound',mv or '')
    if q:sp['무브먼트']={'s':'자동','a':'자동','q':'쿼츠','m':'수동','h':'수동'}.get(q[0][0].lower(),'')
    if w and 20<=int(w)<=3000:sp['방수']=w+'m'
    if pr and 20<=int(pr)<=800 and sp.get('무브먼트')!='쿼츠':sp['파워 리저브']=pr+'시간'
    return {'sp':sp,'mt':[i for _,i in M if i]}
CV=json.load(open('.work/cur_codes.json')) if os.path.exists('.work/cur_codes.json') else {}
REF={};tot=0
for f in sorted(['.work/oh/pg/%s.json'%x for x in json.load(open('.work/ow/brands.json'))]):
    b=os.path.basename(f)[:-5];O=json.load(open(f));P=collections.defaultdict(list);n=0;H=''
    codes=CV.get(b,'')
    for u,v in O.items():
        H=u.split('/')[2]
        a=v['g'].split('?')[0].rstrip('/').lower().split('/')[-1];z=u.split('?')[0].rstrip('/').lower().split('/')[-1]
        if a!=z and not a.replace('.html','').endswith(z.replace('.html','')[-8:]):LOG[b]['moved']+=1;continue
        r=grab(b,u,v)
        if not r or not r['t'] or len(r['t'])<3:LOG[b]['left out']+=1;continue
        if b=='stella-mccartney' and re.search(r'/?K0[23]\d',u):LOG[b]['kids']+=1;continue
        if not r['im']:LOG[b]['no picture']+=1
        ref=re.sub(r'[^a-z0-9]','',r['ref'].lower())
        if len(ref)>=5 and re.search(r'\d',ref) and (ref in codes or b=='jaeger-lecoultre' and 'q'+ref in codes):LOG[b]['have it']+=1;continue
        r['t']=re.sub(r'\s+',' ',re.sub('[™®©]','',r['t'])).strip()
        P[r['cur']].append(dict(id=n,title=r['t'],handle=z,body_html=html.escape(r['body']),vendor='',product_type=r['ty'] or '',hd=r['hd'],tags=[r['g']]*bool(r['g'])+(r.get('tags') or []),variants=[dict(title=r['col'] or 'Default Title',option1=r['col'] or 'Default Title',price=str(r['p']),compare_at_price=None,available=r['av'])],images=[{'src':i} for i in r['im']],options=[{'name':'Color' if r['col'] else 'Title','values':[r['col'] or 'Default Title']}],url=u.replace('http://','https://')))
        REF[u.replace('http://','https://')]=dict(wf=wfacts(b,v,(v['ld'] or [{}])[0] or {},cl(v['tx']),r) if r['hd']=='Watch' else {},kt=r.get('kt') or '',kx=r.get('kx') or '',ds=r.get('ds') or '',exv='excl. VAT' in v['tx'][:3000] and b in('h-moser','schwarz-etienne'),body=(r['body']+' '+cl(v['tx'])[:600])[:1500] if r['hd']=='Watch' else '',g=r['g'],hw=r['hd']=='Watch',ti=(un(v['ti'])+' '+(re.search(r'(?i)(men|women|unisex)[^"]{0,12}watch',un(v['ti'])) or [''])[0])[:200],ref=r['ref'],disc=r['disc'],lim=r['lim'],sizes=r.get('sizes') or [],ko=r.get('ko') or '',av=r['av']);n+=1
    for c,L in P.items():
        json.dump({'h':H,'robots':'','cur':c,'p':L},open(f'{S}{b}@{H}{"" if len(P)==1 else "_"+c}.json','w'),ensure_ascii=False)
    tot+=n;print(b,len(O),'->',n,dict(LOG[b]),{c:len(l) for c,l in P.items()})
json.dump(REF,open('.work/ow/ref.json','w'));json.dump(BADP,open('.work/ow/badp.json','w'));print('total',tot)
