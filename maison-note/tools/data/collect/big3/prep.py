# saved pages of the big houses -> product files in the shape mk.py reads (.work/ox/sp), with the list price (the former one where the page shows a reduction)
import json,re,os,html,glob,collections,sys
sys.path[:0]=['.work/ox/py','.work']
S='.work/ox/sp/';[os.remove(f) for f in glob.glob(S+'*')]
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

CHROME={}
def chrome(b):
    '''pictures that stand on many pages of a house: menus, adverts, recommended items'''
    if b not in CHROME:
        c=collections.Counter();O=json.load(open('.work/ox/pg/%s.json'%b))
        for v in O.values():c.update({re.sub(r'\?.*$','',i) for i in v.get('im') or [] if '/_next/image' not in i})
        CHROME[b]={i for i,n in c.items() if n>=max(5,len(O)*.12)}
    return CHROME[b]
def imgs(b,v,o):
    im=o.get('image');im=im if isinstance(im,list) else [im] if im else []
    im=[(i.get('contentUrl') or i.get('url')) if isinstance(i,dict) else i for i in im]
    im=[('https:'+i if i.startswith('//') else i) for i in im if isinstance(i,str) and re.search(r'\w\.\w+/.+',i)]
    og=v['me'].get('og:image') or '';og='https:'+og if og.startswith('//') else og;A=[i for i in v.get('im') or [] if not re.search(r'(?i)favicon|apple-touch|/logo|apple-icon|\.svg|klarna|/icons?/|wishlist|banner|payment|measurement|size-?guide',i)]
    A=[i for i in A if re.sub(r'\?.*$','',i) not in chrome(b)]
    A=[re.sub(r'_(?:\d+x\d*|x\d+|small|medium|large|grande)(?=\.\w+(?:\?|$))','',i) for i in A]
    code=re.sub(r'[^a-z0-9]','',v['g'].split('?')[0].rstrip('/').split('/')[-1].replace('.html','').lower());k=(re.findall(r'(?:srcm|srmo|srac|sr)[a-z0-9]{8,}|\d{6,}|[a-z]{2,}\d{4,}\w*',v['g'].split('?')[0].lower()) or ['~~~~'])[-1]
    if b in('serapian','repossi','garrard','verdura','crivelli','naim','bell-ross','santoni','giuseppe-zanotti','canada-goose','bally','savette','akillis') and len(im)<2:
        B=[i for i in A if k[:12] in re.sub(r'[^a-z0-9]','',i.lower().split('/')[-1])] if len(k)>5 else []
        im=im+(B or ([] if im else A[:3]))
    if b in('bell-ross','savette') and og:im=[og]+[i for i in im if b=='bell-ross' and re.sub(r'\?.*$','',i) not in chrome(b) and k[:12] in re.sub(r'[^a-z0-9]','',i.lower())]
    if b=='la-maison-du-chocolat' or b=='mariage-freres' or not im:im=im or ([og] if og else A[:3])
    if b=='naim':im=[i for i in A if 'bynder' in i or '/m/' in i][:4]
    if b=='courreges':im=[i for i in im if '_base' in i]+[i for i in im if '_base' not in i]
    im=[re.sub(r'_(?:\d+x\d*|x\d+)(?=\.\w+(?:\?|$))','',i) if '/cdn/shop' in i or 'cdn.shopify' in i else i for i in im]
    im=[i for i in im if not re.search(r'(?i)image-not-found|/files/logos?_|logo-og|placeholder|no-?image|_PACKAGING|/packaging|default-og|social_1|1200x628|apple-touch|swatch|icon',i)]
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
FINE=set('garrard asprey boodles stephen-webster repossi verdura paspaley akillis crivelli leo-pizzo roberto-coin picchiotti pasquale-bruni vhernier chimento foundrae oscar-heyman'.split())
FASHB=set('herno off-white carolina-herrera courreges giorgio-armani giuseppe-zanotti lanvin valextra bally moschino sergio-rossi amina-muaddi jacques-marie-mage santoni jw-anderson carven savette serapian barrie marchesa canada-goose sacai roberto-cavalli au-depart moreau moynat metier dunhill guidi pierre-hardy andrea-wazen rupert-sanderson tyler-ellis begg issey-miyake maison-michel globe-trotter'.split())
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
    r=dict(t=TT(h1 or name),ty=un(o.get('category')).split('>')[-1].strip() if isinstance(o.get('category'),str) else '',body=D+' . '+T1[:900],hd=None,col=un(o.get('color')) if isinstance(o.get('color'),str) else '',g='',ref='',lim='',end=False,disc=False,av=True)
    P=price(b,v,o,T1,420);f=former(T1,P[1])
    if f:P=(f[0],f[1],P[2]);LOG[b]['former']+=1
    r['p'],r['cur'],r['av']=P;f1=lambda p,t=T1:(re.search(p,t) or [None,''])[1].strip()
    m=re.search(r'(?i)limited (?:edition )?(?:production batch )?(?:to|of) (\d[\d,]*)(?: ·)? *(?:pieces|watches|copies|bags|exemplaires|\.|·|$)',T[:5000])
    if m and int(m[1].replace(',',''))>1:r['lim']=m[1].replace(',','')
    W=lambda x:'women' if re.search(r"(?i)\bwom[ea]n'?s?\b|\bladies\b|for her\b",x) and not re.search(r"(?i)\bm[ea]n'?s?\b",x) else 'men' if re.search(r"(?i)\bm[ea]n'?s?\b",x) and not re.search(r"(?i)\bwom[ea]n",x) else ''
    r['g']=W(ti) or W(h1) or ('women' if re.search(r'(?i)/wom[ae]n/',u) else 'men' if re.search(r'(?i)/m[ae]n/',u) else '')
    if b=='herno':r['body']=D+' . '+un(o.get('material'));r['ref']=f1(r'([A-Z]{2}\w{6,})\.html',last)
    elif b=='mykita':
        k='Sunglasses' if '/sunglasses/' in u else 'Eyeglasses';fr=f1(r'Frame colour: · ([^·]+)');r['t']=f'{TT(h1).title() if len(h1)>3 else h1} {k}'+(f', {re.sub(r"^[A-Z]+[0-9]+ ","",fr)}' if fr else '');r['hd']=k;r['col']=fr;r['body']=f1(r'Frame material: · ([^·]+)').replace('MYLON®','')+' . '+D.replace('MYLON®','');r['ref']=last.split('-')[-1];r['g']=''
    elif b=='off-white':
        if not h1:return
        r['body']=un(o.get('material')).replace('Material:','')+' . '+D
        q2=money(T1[:60]);
        if len(q2)>1 and '%' in T1[:60]:r['p'],r['cur']=max(q2[:2],key=lambda x:x[2])[2],q2[0][1]
    elif b=='carolina-herrera':
        rp=re.search(r'Regular price : [.· ]*\$([\d,]+)',cl(v['tx'])[:300])
        if rp:r['p'],r['cur']=num(rp[1]),'USD'
        m=re.search(r'Price : · \$([\d,.]+)',T1);r['p'],r['cur']=(num(m[1]),'USD') if m else (r['p'],r['cur'])
        if re.search(r'(?i)travel|sponge|tassel|refill|sample|mini|set\b|case|charm|pouch$|discovery',h1):return
        if '/p-fragrance' in u:r['hd']='Body cream' if re.search(r'(?i)leg elixir|body|lotion|cream|shower|deodorant',h1) else 'Eau de parfum'
        elif '/p-makeup' in u:r['hd']=next((z for p,z in(('lip','Lipstick'),('mascara|eye','Eyeshadow'),('powder|foundation|cushion','Foundation')) if re.search('(?i)'+p,h1)),None)
        r['t']=re.sub(r'\s*\d+(\.\d+)? ?(fl\.? ?)?oz.*$','',h1);r['g']='' if '/p-fragrance' in u or '/p-makeup' in u else 'women'
        if '/p-makeup' in u and not r['hd']:return
        r['body']=f1(r'Product Details · ([^·]+)')+' . '+f1(r'(?i)composition[ :·]*([^·]{4,120})')
    elif b=='mariage-freres':
        m=re.search(r'([^·]*\btea\b[^·]*) · REF (\w+) · €([\d.]+)|([^·]*\btea\b[^·]*) · REF (\w+)',T1);r['ty']=(m[1] or m[4]).strip() if m else '';r['ref']=(m[2] or m[5]) if m else ''
        if not m or 'tea' not in last and 'the' not in last:return
        r['t']=re.sub(r'(?i) tea$','',TT(h1.replace('™','').replace('®','').strip()).title())+' Tea';r['hd']='Tea';r['body']='tea . '+r['ty']+' . '+f1(r'(\d+ ?g)\b');r['cur']='EUR';p=re.search(r'€([\d.]+)',T1[:200]);r['p']=float(p[1]) if p else 0
    elif b=='la-maison-du-chocolat':
        if not r['p'] or 'g-us' not in last:return
        r['hd']='Chocolate';r['g']=''
    elif b=='ercuis':
        r['t']=f"{h1} {re.search(r', ([^,]*(?:plate|silver|steel)[^,]*)',ti)[1] if re.search(r', ([^,]*(?:plate|silver|steel)[^,]*)',ti) else ''}".strip();r['ref']=f1(r'(F\w+-\w+?)_',last);r['hd']='Fork' if re.search(r'(?i)knives|cutlery|spoon|fork|tongs|ladle|server',h1) else None
    elif b=='daum':
        n=re.split(r' [–|] | \| ',ti)[0].replace('Daum ','');r['t']=n if len(n)>=len(h1) else h1;r['col']=seg[1] if len(seg)>1 and not seg[0] else seg[0];r['col']=r['col'] if len(r['col'])<24 and '$' not in r['col'] and 'rice' not in r['col'] else '';r['t']+=(', '+r['col'] if r['col'] and r['col'].lower() not in r['t'].lower() else '');r['body']='crystal . '+D+' . '+f1(r'(?i)dimensions?[ :·]*([^·]{5,80})')
        if re.search(r'(?i)125ex|\bexemplaires',last) and not r['lim']:r['lim']=''
    elif b=='baccarat':r['ref']=f1(r'(\d{7})',last);r['body']='crystal . '+D;r['hd']='Tumbler' if re.search(r'(?i)glass|goblet|flute|tumbler|decanter|pitcher|carafe|cooler|bucket',h1) else 'Lamp' if re.search(r'(?i)chandelier|lamp|sconce|light',h1) else 'Figurine' if re.search(r'(?i)sculpture|figur|bear|cat\b|horse|paperweight|heart\b|butterfl',h1) else None
    elif b=='lalique':
        x=next((s_ for s_ in seg[1:4] if s_ and '$' not in s_ and s_.lower()!=h1.lower() and not re.search('(?i)price',s_)),'');r['t']=h1+(', '+x if x and len(x)<46 else '');r['body']=x+' . '+D+' . '+f1(r'Product information · (.{10,300})');r['ref']=f1(r'-(\d{7,8})$',last)
        r['hd']=None if re.search(r'(?i)ring|earring|necklace|bracelet|pendant|brooch|cufflink|perfume|candle|diffuser|mirror|table|chair|lamp|chandelier|vase|bowl|plate|glass|tumbler|decanter|scarf|pen\b|clock|tray|placemat|bangle|cuff|box|candle|ashtray|console|cabinet|sconce|light|coaster|cork|cooler|carafe|panel|door|bar\b|stool|sofa|cushion',h1) else 'Figurine'
    elif b=='courreges':
        q2=money(T1[:60]);r['p'],r['cur']=(max(q2[:2],key=lambda x:x[2])[2],q2[0][1]) if q2 else (0,'GBP');r['body']=f1(r'Composition : ([^·]+)')+' . '+D;r['ref']=last.split('-')[-1].upper();r['ty']=re.sub(r"(?i)(wo)?men's ",'',r['ty']) if 'Past' not in r['ty'] else '';r['g']='women' if "Women" in str(o.get('category')) or 'Past' in str(o.get('category')) else 'men' if "Men" in str(o.get('category')) else '';r['t']=re.sub(r"'S\b","'s",TT(h1))
    elif b=='giorgio-armani':
        c=re.search(r'^\W*\$ ?[\d,]+(?:\.\d\d)? ([^|]{3,30}) \|',T1[:80]);r['col']=c[1].strip() if c else '';r['ref']=f1(r'cod-([\w-]+)$',last);r['body']=D+' . '+f1(r'(?i)composition[ ·:]*(.{6,200}?) ·')+' . '+T1[:1200]
        r['t']=r['t'][:1].upper()+r['t'][1:]
        if re.search(r'(?i)snorkel|towel mask|corso como|gift',h1):return
        if re.search(r'(?i)mascara|foundation|lipstick|fluid|serum|cream|parfum|toilette|blush|palette|eyeshadow',h1):r['g']=''
    elif b=='giuseppe-zanotti':
        q2=[num(x.replace(',','')) for x in re.findall(r'([\d,]{6,}) KRW',T1[:120])];r['p'],r['cur']=(max(q2[:2]),'KRW') if q2 else (0,'KRW');d=re.search(r'KRW ([A-Z][^·]{10,220}?\.) ?([A-Z][A-Z /-]{2,24})?(?= [A-Z][a-z])',T1[:420]);r['body']=(d[1] if d else D);r['col']=(d[2] or '').title() if d else '';r['ref']=last.split('-')[-1].upper();r['t']=TT(h1).title()
        k=next((z for p,z in(('sneaker','Sneakers'),('loafer','Loafers'),('slingback','Slingback'),('sandal','Sandals'),('mule','Mules'),('ankle boot','Ankle boots'),('boot','Boots'),('ballet|flat','Ballet flats'),('pump','Pumps'),('derby|lace-up|oxford','Derby shoes'),('clutch','Clutch'),('bag','Shoulder bag'),('slide|slipper','Slides')) if re.search('(?i)'+p,r['body'])),'')
        if not k:return
        r['hd']=k
        if k.split()[-1].rstrip('s').lower() not in r['t'].lower() and not re.search(r'(?i)\bbag\b',r['t']):r['t']+=' '+k.title()
        if r['col'] and len(r['col'])<22:r['t']+=', '+r['col']
    elif b=='lanvin':
        q2=money(T1[:40]);
        if q2 and q2[0][2]>=(r['p'] or 0):r['p'],r['cur']=q2[0][2],q2[0][1]
        r['body']=un(o.get('material'))+' . '+D;r['ref']=f1(r'([A-Z0-9]{12,})\.html',last);r['t']=TT(h1).title().replace("'S","'s")
    elif b=='valextra':
        x=seg[0] or (seg[1] if len(seg)>1 else '');x=x.split(' The ')[0].split(' Our ')[0];r['col']=x if len(x)<30 and '$' not in x else '';r['ref']=last.split('-')[-1].upper()
    elif b=='bally':
        r['ty']=re.sub(r"(?i)^(wo)?men's\s*",'',r['ty']).replace('Moccassin','Loafers');r['ref']=last.split('-')[-1];r['g']=W(str(o.get('category')))or r['g']
    elif b=='moschino':
        r['body']=D or f1(r'^\W*([^$]{20,400}) · \$');r['ref']=last.split('-')[-1].upper()
        q2=money(T1[:520])
        if len(q2)>1 and q2[1][2]>q2[0][2]*1.05 and q2[1][2]<q2[0][2]*6:r['p'],r['cur']=q2[1][2],q2[1][1]
        if re.search(r'(?i)kid|child|teen|baby|junior|dog|pet\b|love moschino',h1+D[:200]+T1[:160]):return
    elif b=='sergio-rossi':
        n=re.split(r' - ',h1);r['t']=n[0]+(', '+n[1] if len(n)>1 else '');r['col']=n[1] if len(n)>1 else '';r['g']='men' if 'man' in ti.lower().split() else 'women';r['ref']=f1(r'([a-z]\d{5}\w+)-\d+$',last).upper()
    elif b=='amina-muaddi':
        r['t']=name or h1;r['g']='women';r['col']=name.replace(h1,'').strip() if name else '';r['hd']='Slingback pumps' if re.search(r'(?i)\bsling',r['t']) else 'Ankle boots' if 'ootie' in r['t'] else None
    elif b=='jacques-marie-mage':
        n=re.sub(r' in ',', ',h1,count=1);r['t']=TT(n).title();r['hd']='Sunglasses' if 'unglasses' in ti+D else 'Eyeglasses' if re.search(r'(?i)optical|eyeglass|frame',ti+D[:300]) else None;r['t']=r['t'].replace(',',' '+(r['hd'] or '')+',',1) if r['hd'] and r['hd'].lower() not in r['t'].lower() else r['t'];r['g']='';p=re.search(r'([\d,]+) USD',T1[:300]);r['p'],r['cur']=(num(p[1]),'USD') if p else (r['p'],r['cur'])
        if not r['hd'] and not re.search(r'(?i)bracelet|ring|necklace|pendant|scarf|belt|hat|bag|wallet',h1):return
    elif b=='oliver-peoples':
        fr=f1(r'Frame: · ([^·]+)');k='Sunglasses' if re.search(r'(?i)\blens(es)?\b',ti) and re.search(r'(?i)sun',D+T1[:900]) else 'Eyeglasses';r['hd']=k;r['t']=f'{h1} {k}'+(', '+re.sub(r' (Acetate|Titanium|Metal)$','',fr) if fr else '');r['body']=fr+' . '+D;p=re.search(r'\$([\d,.]+)',T1[:60]);r['p'],r['cur']=(num(p[1]),'CAD') if p else (0,'CAD');r['g']='';r['ref']=last.upper().lstrip('0')
    elif b in('garrard','asprey','boodles','stephen-webster','repossi','verdura','paspaley','akillis'):
        r['t']=re.sub(r'\s*\|\s*',' ',name if b in('garrard','paspaley') and name else h1);r['t']=re.sub(r'(?i)\bin (18ct|18k|platinum)',lambda m:'in '+m[1],r['t'])
        if b=='boodles':r['cur']='USD';p=re.search(r'\$([\d,]+)',T1[:120]);r['p']=num(p[1]) if p else 0
        if b=='garrard':p=re.search(r'\$([\d,.]+)',T1);r['p'],r['cur']=(num(p[1]),'USD') if p else (0,'USD');r['ref']=f1(r'Product code: (\w+)');r['body']=f1(r'(\d\d carat [^·]{4,160})')+' . '+f1(r'(?i)([^·]{0,60}totall?ing [^·]{4,60})')+' . '+D[:200]
        if b=='verdura':p=re.search(r'\$([\d,.]+)',T1[:80]);r['p'],r['cur']=(num(p[1]),'USD') if p else (0,'USD')
        if b=='stephen-webster':x=next((s_ for s_ in seg if re.search(r'(?i)^(18ct|18k|sterling|platinum)[^$]{2,40}$',s_)),'');r['body']=x+' . '+D;r['t']+=(', '+x if x and not re.search(r'(?i)gold|silver',h1) else '');p=re.search(r'\$([\d,]+)',T1[:80]);r['p']=num(p[1]) if p else 0
        if b=='repossi':m=re.search(r'€([\d ]+\d)',T1[:40]);r['p'],r['cur']=(num(m[1].replace(' ','')),'EUR') if m else (0,'EUR');r['ref']=f1(r'\b([A-Z]{3}\w{8,12})\b');r['body']=D;x=re.search(r'(?i)in-([a-z]+-gold|titanium|platinum|silver)',last) or re.search(r'(?i)in (\w+ gold|titanium|silver)',D);r['t']+=', '+x[1].replace('-',' ').title() if x and 'gold' not in h1.lower() else ''
        if b=='repossi' and re.search(r'(?i)personali[sz]ed',h1):return
        if b=='paspaley':r['g']='women';r['ref']=last.upper()
        if b=='akillis':r['ref']=last.split('-')[-1].upper();r['body']=h1+' . '+D
        if re.search(r'(?i)polish|cleaning|gift|book\b',r['t']):return
        if b=='asprey':r['ref']=f1(r'SKU: · (\w+)')
        if b=='boodles' and re.search(r'(?i)\bwatch|patek|vintage',h1):return
    elif b=='santoni':r['body']=D+' . '+un(o.get('material'));r['t']=re.sub(r"(?i)^(wo)?men[’']s ",'',h1);r['t']=r['t'][:1].upper()+r['t'][1:];r['ref']=f1(r'([A-Z]{4}\w{8,})\.html',last);r['g']='women' if re.search(r"(?i)\bwomen[’']s",h1) else 'men' if re.search(r"(?i)\bmen[’']s",h1) else r['g']
    elif b=='jw-anderson':
        n=re.sub(r'(?i)^cl_','',name);r['g']='men' if re.match(r"(?i)men'?s",n) else 'women' if re.match(r"(?i)women'?s",n) else '';n=re.sub(r"(?i)^(wo)?men'?s ",'',n);r['t']=TT(n).title().replace(' In ',' in ').replace(' With ',' with ');r['body']=T1[-1500:] if 'Details' not in T1 else f1(r'(?i)Details(?: ·)? (.{20,600})');p=re.search(r'\$([\d,]+)',T);r['p'],r['cur']=(num(p[1]),'USD') if p else (0,'USD')
        if re.search(r'(?i)georg|paintings|century|antique|vintage|\b1[789]\d\d\b|pottery|wine label|vase|chair|book|honey|tea\b|spoon|print\b$',r['t']):return
    elif b=='carven':
        r['col']=seg[0] or (seg[1] if len(seg)>1 else '');r['col']=r['col'] if len(r['col'])<26 and '$' not in r['col'] else '';r['body']=f1(r'Exterior: ([^·(]+)')+' . '+D;r['ty']={'Robes':'Dress','Jupes':'Skirt','Pantalons':'Trousers','Sacs':'Shoulder bag','Chaussures':'','Manteaux & Vestes':''}.get(r['ty'],'');r['g']='women';r['ref']=f1(r'/products/(\w+)-',u).upper()
    elif b=='savette':p=re.search(r'\$([\d,]+)',T1[:120]);r['p'],r['cur']=(num(p[1]),'USD') if p else (0,'USD');r['g']='women';r['col']=f1(r'Color · (\w+)')
    elif b=='crivelli':
        r['t']=TT(re.sub(r'(?i)prêt-à-porter|chromatic edition|classic edition','',h1).strip()).title();m=re.search(r'€ · ([\d.,]+)',T1);r['p'],r['cur']=(num(m[1]),'EUR') if m else (0,'EUR');gc=f1(r'(?i)gold colou?r: (\w+)');r['body']=(gc+' gold 18k . ' if gc else '')+T1[:260]+' . '+f1(r'(?i)Carats?:? ([\d.,]+)');r['ref']=f1(r'mod-(\d+-\w+)',u).upper();r['t']+=(f", {gc} Gold" if gc else '')+' '+r['ref'];r['g']='women'
    elif b in('la-prairie','sisley','amouage','augustinus-bader','buly-1803'):
        r['g']='';ln=f1(r'(?i)^La Prairie ((?:Skin Caviar|White Caviar|Platinum Rare|Pure Gold|Life Matrix)?)',ti) if b=='la-prairie' else '';r['t']=(ln+' ' if ln and ln.lower() not in h1.lower() else '')+TT(h1).title();r['body']=D+' . '+T1[:500]
        p=re.search(r'(?i)crossed-out price · \$([\d,.]+)',T1);r['p'],r['cur']=(num(p[1]),'USD') if p else (r['p'],r['cur'])
        if b=='augustinus-bader' and not r['p']:
            q3=[x[0] for x in offers({'hasVariant':o.get('hasVariant'),'offers':o.get('offers')}) if x[0]>10];r['p']=min(q3) if q3 else 0;r['cur']='USD'
        if b=='la-prairie':
            x=ti.split(' | ')[0].replace('La Prairie ','');r['t']=x if h1.lower() in x.lower() and len(x)<60 else r['t']
        r['t']=re.sub(r'\b(\d+) ?Ml\b',r'\1ml',r['t'])
        if b=='la-prairie':p=re.search(r'([$£€])([\d,.]+) Add',T1.replace(' · ',' '));r['p'],r['cur']=(num(p[2]),{'$':'USD','£':'GBP','€':'EUR'}[p[1]]) if p else (0,'USD')
        r['hd']='Eau de parfum' if b=='amouage' and not re.search(r'(?i)candle|soap|shower|lotion|cream|mist|diffuser|oil\b|incense|gel',h1) else next((z for p,z in(('\\bbrush\\b(?!.*(hair|tooth|shaving))','Makeup brush'),('candle','Candle'),('diffuser|incense|scented|alabaster','Room diffuser'),('lip','Lipstick'),('mascara|eyeshadow|eye pencil|khol|brow','Eyeshadow'),('foundation|teint|concealer|powder|blush','Foundation'),('sun\\b|spf|sunleya','Sun cream'),('shampoo|hair|scalp|conditioner','Shampoo'),('hand|body|bath|shower|soap|deodorant','Body cream'),('eau |parfum|perfume|fragrance|cologne','Eau de parfum'),('comb|brush|glove|sponge|razor','Hair brush'),('cream|serum|oil|mask|balm|lotion|emulsion|cleans|gel|toner|essence|fluid|mist|peel|elixir|scrub|water|treatment','Face cream')) if re.search('(?i)'+p,h1)),None) or next((z for p,z in(('eau |parfum|fragrance|attar','Eau de parfum'),('cream|serum|skin|face','Face cream')) if re.search('(?i)'+p,D[:300]+ti)),None)
        if not r['hd'] or not h1 or re.search(r'(?i)\bset\b|\bkit\b|gift|coffret|collection\b|duo\b|trio|ritual|vessel|holder|potent, personal|days of|chest|dolce vita|vanity',h1+' '+ti):return
    elif b=='moooi':
        m=re.search(r' by ([A-Z][^,|·]{3,40})(?:,| \|)',ti+' | '+T[:200]);r['ds']=m[1].strip() if m and 'Moooi' not in m[1] else '';r['ty']=un(o.get('category'));r['hd']=FURN(h1+' '+r['ty'].replace('Furniture','').replace('Lighting','lamp')) if re.search(r'(?i)furniture|lighting|carpet|rug|floor',str(o.get('category'))+h1) else None;r['body']=f1(r'Material description · (.{10,300}?) ·',T) or un(o.get('material'))
        if re.search(r'(?i)wallcover|swatch|sample|fabric|pillowcase|bulb|cover\b|notebook|tote',h1+r['ty']):return
        p=re.search(r'\$([\d,]+)\.\d\d',T);r['p'],r['cur']=(num(p[1]),'USD') if p else (r['p'],r['cur'])
    elif b=='naim':
        x=re.split(r' [|-] ',re.sub(r'^Naim ','',ti));r['t']=x[0]+(' '+x[1] if len(x)>1 and 'Naim' not in x[1] else '');r['hd']='Speaker';r['p']=0;r['body']=''
        if re.search(r'(?i)power supply|cable|stand|mount|remote|discontinued|burndy|lead\b|clip|sleeve|rack|fraim|headline|flatcap|\bpsu\b',r['t']+' '+last):return
    elif b=='serapian':
        r['t']=TT(h1).title().replace(' In ',' in ').replace(' And ',' and ');r['col']=f1(r'Color: ([^·]+)');r['t']+=(', '+r['col'] if r['col'] else '');r['body']=f1(r'Description · (.{20,700})');r['ref']=last.split('_')[-1].upper();r['g']='men' if re.search(r"(?i)\bmen[’']?s",ti) else 'women' if re.search(r"(?i)women",ti) else ''
    elif b=='bell-ross':
        if r['ty']!='Watch':return
        r['hd']='Watch';r['ref']=f1(r'\b(BR\w*-[\w/-]+)\b');r['p']=0;r['cur']='CHF';p=re.search(r'CHF ([\d,.’\']+)',T1[:700]);r['p']=num(p[1]) if p else 0;r['t']=re.sub(r'\s+',' ',h1);r['body']=T1[:2600];r['g']=''
    elif b=='audemars-piguet':
        r['hd']='Watch';r['ref']=last.upper();r['body']=T[:2600];r['p']=0;m=re.search(r'Return to My Collection (.{8,140}?) · Ref\. ([\w.]+)',T)
        if not re.search(r'\d{5}',r['ref']) or not m:return
        x=m[1].strip();h=len(x)
        for n in range(len(x)//2,6,-1): # the page says the model's name twice
            if x.endswith(' '+x[-n:]) and x[:-n].rstrip().endswith(x[-n:]):x=x[:-n].rstrip();break
        x=re.sub(r'\b(.{4,40}?) \1\b',r'\1',x)
        r['t']=x+' '+r['ref'].split('.')[0]
    elif b=='pinarello':
        if not re.search(r'(?i)dura ace|ultegra|sram|campagnolo|105|grx',T1[:200]):return
        r['hd']='Racket';r['p']=0;r['body']=T1[:300];return
    elif b=='barrie':
        r['col']=f1(r'Color : · (\w[\w ]{2,18})');r['body']=D+' . '+f1(r'(?i)(\d+% ?cashmere[^·]*)');p=re.search(r'([\d ,.]+) €',T1[:40]);r['p'],r['cur']=(num(p[1].strip()),'EUR') if p else (r['p'],'EUR');r['g']=W(D+ti) or ''
    elif b=='marchesa':
        r['t']=re.split(r' [–—] ',h1)[0];r['col']=f1(r'Colour: (\w+)');r['g']='women';m=re.search(r'Original Price: · \$([\d,.]+)',T1);r['p']=num(m[1]) if m else r['p']
        if 'ridesmaid' in h1:return
    elif b=='leo-pizzo':
        r['p']=0;r['g']='women';r['body']=D+' . '+T1[:500];n=TT(h1).title();r['t']=n
        if not h1:return
    elif b=='canada-goose':
        n=ti.split(' | ')[0];r['t']=re.sub(r"(?i)^(wo)?men's ",'',n);r['g']=W(n) or ('women' if last.endswith('w') else 'men' if last.endswith('m') else '');i=T.find('Description');m=re.search(r'€ ?([\d.,]+)',T);r['p'],r['cur']=(num(m[1]),'EUR') if m else (0,'EUR');r['body']=T[i:i+700] if i>0 else D;r['ref']=last.split('-')[-1].upper()
    else:return
    if re.search(r'(?i)gift card|christmas ornament|^kids|kids. |girls. |boys. |care kit|swatch|replacement|spare part|aftercare|strap only|e-?gift|sample\b|shoe ?care|laces$|dust ?bag',r['t']):LOG[b]['left out by name']+=1;return
    if not r['hd'] and b in('valextra','bally','serapian','savette','asprey','giorgio-armani','lanvin','moschino','carven','courreges','amina-muaddi','santoni','jw-anderson','off-white'):
        from cls import sub
        if not sub(r['t']) and not sub(r['ty']) and re.search(r'(?i)\bbag|clutch|tote|pouch|wallet|card|satchel|hobo',r['t']+' '+D[:260]) and not re.search(r'(?i)shoe|boot|sandal|sneaker|dress|skirt|shirt|jacket|coat|trouser|pants',r['t']):r['hd']=bagk(r['t'],D)
    if not r['hd']:
        t_=r['t']
        if re.search(r'(?i)ear ?clips?|gem drops',t_):r['hd']='Earrings'
        elif b=='savette':r['hd']=next((z for q_,z in(('necklace|earring|belt|card|wallet|zip card',None),('cuff|bangle','Bangle'),('tray|dish','Tray'),(r'\bbox\b','Vase'),('pouch','Clutch')) if re.search('(?i)'+q_,t_)),'Shoulder bag')
        elif b in('asprey','garrard','jw-anderson') and re.search(r'(?i)\bglass(es)?\b(?!.*(case|sun))',t_) and not re.search('(?i)sunglass|eyeglass',t_):r['hd']='Tumbler'
        elif b=='daum':r['hd']=None if re.search(r'(?i)vase|bowl|lamp|sconce|light|chandelier|tray|plate|ashtray|candle|mirror|table|pendant|necklace|ring|earring|clock|bookend|decanter|glass|perfume',t_) else 'Figurine'
        elif b=='baccarat' and re.search('(?i)wall unit',t_):r['hd']='Lamp'
        elif b=='baccarat' and re.search('(?i)votive',t_):r['hd']='Candle holder vase'
        elif re.search(r'(?i)\bchoc?ker\b',t_):r['hd']='Necklace'
        elif b=='off-white' and 'weatshort' in t_:r['hd']='Shorts'
        elif b=='courreges' and re.search(r'\b[Bb]ag\b',t_):r['hd']='Hobo' if 'obo' in t_ else 'Shoulder bag'
        elif b in('lanvin','amina-muaddi','moschino','serapian','carven','jw-anderson') and re.search(r'(?i)\bbag\b',t_):r['hd']=bagk('',D) or 'Shoulder bag'
        elif b=='serapian' and 'Glasses Holder' in t_:r['hd']='Card holder'
        elif b=='carven' and 'open toe' in t_:r['hd']='Sandals'
    if r['hd']=='DROP':return
    if r['hd'] is None and re.search(r'(?i)\b(handbag|pochette|bag)\b.*chain',r['t']):r['hd']='Chain bag'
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

def T1_(T,v):
    i=T.find(un(v['h1']));return T[i:] if i>=0 else T
def wfacts(b,v,o,T,r):
    f=lambda p,t=T:(re.search(p,t) or [None,''])[1];mt=d=w=mv=pr='';D=un(o.get('description') or v['me'].get('og:description') or '')
    if b=='bell-ross':
        B=T.split('You may also')[0];mt=f(r'(?i)Case[^·]{0,6}(?:·|:) ?([^·]{0,120}?(?:steel|titanium|ceramic|gold|bronze|carbon)[^·]{0,30})',B);d=f(r'^[^·]*· ([\d.]+) mm',T1_(T,v)) or f(r'\b([34]\d(?:\.\d)?) ?mm',B);w=f(r'(?i)water[- ]resist[^·\d]{0,20}(?:· )?(\d+) ?m',B);mv=move(B);pr=f(r'(?i)power reserve[^·\d]{0,16}(?:· )?(\d+)',B)
    elif b=='audemars-piguet':
        mt=f(r'· Case · Material · ([^·]+)',T);d=f(r'· Case · Material · .{0,160}?Size · ([\d.]+) ?mm',T);w=f(r'(?i)water resistance · (\d+) ?m',T);mv=move(T);pr=f(r'(?i)power reserve[^·\d]{0,24}(?:· )?(\d+)',T)
    elif b=='ulysse-nardin':mt=f(r'(?i)timepiece [\w/.-]+, (.{3,80}?) case',D) or f(r'(?i)Case · Material:? · ([^·]+)');d=f(r'Ø ([\d.]+) mm');w=f(r'(?i)water[- ]resistance[^·]*:? · (\d+) ?m');mv={'s':'automatic','m':'manual','a':'automatic'}.get(f(r'Caliber UN-[\w-]+ · ([A-Za-z-]+wind)')[:1].lower(),'');pr=f(r'Power Reserve \(H\): · (\d+)')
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
for f in sorted(['./.work/ox/pg/%s.json'%x for x in json.load(open('.work/ox/brands.json'))]):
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
        REF[u.replace('http://','https://')]=dict(wf=wfacts(b,v,(v['ld'] or [{}])[0] or {},cl(v['tx']),r) if r['hd']=='Watch' else {},kt=r.get('kt') or '',kx=r.get('kx') or '',ds=r.get('ds') or '',exv='excl. VAT' in v['tx'][:3000] and False,body=(r['body']+' '+cl(v['tx'])[:600])[:1500] if r['hd']=='Watch' else '',g=r['g'],hw=r['hd']=='Watch',ti=(un(v['ti'])+' '+(re.search(r'(?i)(men|women|unisex)[^"]{0,12}watch',un(v['ti'])) or [''])[0])[:200],ref=r['ref'],disc=r['disc'],lim=r['lim'],sizes=r.get('sizes') or [],ko=r.get('ko') or '',av=r['av']);n+=1
    for c,L in P.items():
        json.dump({'h':H,'robots':'','cur':c,'p':L},open(f'{S}{b}@{H}{"" if len(P)==1 else "_"+c}.json','w'),ensure_ascii=False)
    tot+=n;print(b,len(O),'->',n,dict(LOG[b]),{c:len(l) for c,l in P.items()})
json.dump(REF,open('.work/ox/ref.json','w'));json.dump(BADP,open('.work/ox/badp.json','w'));print('total',tot)
