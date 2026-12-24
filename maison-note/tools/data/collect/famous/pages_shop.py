# pages read by kr_op.py (English-language houses) -> the row form of a shop list, so that shopus_conv.py can treat them like the rest: .work/lux/pgshop/<house>.jsonl
import json,re,html,os,sys,collections
from urllib.parse import unquote as Q
os.makedirs('.work/lux/pgshop',exist_ok=True);D='.work/lux/kr/'
CODE={'lanvin':r'-([A-Z0-9]{12,})\.html$','jimmy-choo':r'-([A-Z0-9]{8,})\.html$','manolo-blahnik':r'-(\d{4,})\.html$','missoni':r'-([A-Z0-9]{12,})\.html$','courreges':r'-([0-9a-z]{16,})$','david-yurman':r'-([A-Z]+\d+[A-Z0-9+]*)\.html$','dinh-van':r'-(\d{5,}[a-z0-9-]*)\.html$','jacob-co':r'/product/([a-z0-9-]+)$','saint-louis':r'-([0-9]{6,}[a-z0-9]*)\.html$','kilian':r'/product/\d+/(\d+)','cle-de-peau':r'/([A-Za-z0-9]+)\.html$','graff':r'/([A-Z0-9]+_[A-Z0-9]+)\.html$','parmigiani':r'/en/watches/([^/]+)/$','ulysse-nardin':r'/watches/[^/]+/([0-9a-z-]+)$','h-moser':r'-(\d{4}-\d{4})$','girard-perregaux':r'/watches/[^/]+/([0-9][0-9a-z-]+)$','rene-caovilla':r'-([CB][A-Z0-9]{10,})\.html$','gianvito-rossi':r'/([A-Z0-9]{5,8}\.[A-Z0-9]{3,8}\.[A-Z0-9]+)\.html$','aquazzura':r'-([a-z0-9]{6,9}-[a-z0-9]{3}-[a-z0-9]{3})$','mikimoto':r'/us_en/([a-z0-9-]+)$','tom-ford':r'/([A-Z0-9]+-[A-Z0-9]+-[A-Z0-9]+)\.html$','canali':r'-([a-z0-9]{8,})/p$','churchs':r'/p/[a-z0-9-]+/([A-Z0-9_]+)$'}
HOST={'lanvin':'www.lanvin.com','jimmy-choo':'us.jimmychoo.com','manolo-blahnik':'www.manoloblahnik.com','missoni':'www.missoni.com','courreges':'www.courreges.com','david-yurman':'www.davidyurman.com','dinh-van':'www.dinhvan.com','jacob-co':'jacobandco.com','saint-louis':'www.saint-louis.com','kilian':'www.bykilian.com','cle-de-peau':'www.cledepeaubeaute.com','graff':'www.graff.com','parmigiani':'www.parmigiani.com','ulysse-nardin':'www.ulysse-nardin.com','h-moser':'h-moser.com','girard-perregaux':'www.girard-perregaux.com','rene-caovilla':'www.renecaovilla.com','gianvito-rossi':'www.gianvitorossi.com','aquazzura':'www.aquazzura.com','mikimoto':'www.mikimotoamerica.com','tom-ford':'www.tomfordfashion.com','canali':'us.canali.com','churchs':'www.church-footwear.com'}
CUR={'rene-caovilla':'KRW','dinh-van':'EUR','parmigiani':'CHF','ulysse-nardin':'CHF','h-moser':'CHF'}
WATCH={'parmigiani','ulysse-nardin','h-moser','girard-perregaux'}
clean=lambda t:re.sub(r'\s+',' ',html.unescape(html.unescape(re.sub(r'<[^>]+>',' ',t or '')))).strip()
num=lambda s:float(re.sub(r"[,'’ ]",'',s)) if s.count('.')<2 else float(s.replace('.',''))
alnum=lambda s:re.sub('[^A-Z0-9]','',s.upper())
def offers(d):
    V=d.get('hasVariant') or [];V=V if isinstance(V,list) else [V];O=d.get('offers') or [];O=O if isinstance(O,list) else [O]
    for v in V:
        o=v.get('offers') or [];O+=o if isinstance(o,list) else [o]
    return [o for o in O if isinstance(o,dict)]
def conv(b):
    R=[];why=collections.Counter();seen=set()
    for l in open(D+b+'.jsonl'):
        x=json.loads(l);u=Q(x['u']);m=re.search(CODE[b],u)
        if not m:why['code']+=1;continue
        code=m[1]
        if code in seen:why['twice']+=1;continue
        seen.add(code);d=(x['ld'] or [{}])[0];og={k:clean(v) for k,v in x['og'].items()};h=clean(x['h1']);t=re.sub(r'(\s*·\s*)+',' · ',x['x']);O=offers(d)
        if b=='canali':t=re.sub(r'\$ · (?=\d)','$',re.sub(r'(?<=\d) · \. · (?=\d\d\b)','.',re.sub(r'(?<=\d) · , · (?=\d{3})',',',t)))
        O=O;cur=CUR.get(b,'USD');P=[]
        if b=='david-yurman': # one page lists every metal: only the offers of the version whose number the address carries
            V=d.get('hasVariant') or [];q=[v for v in V if alnum(v.get('sku') or '').startswith(alnum(code))];O=[v['offers'] for v in q if isinstance(v.get('offers'),dict)]
            if not O and not V:O=offers(d)
        vol=''
        if b=='kilian':
            V=[v for v in (d.get('hasVariant') or []) if isinstance(v.get('offers'),dict) and re.search(r'(?i)perfume|mist|lotion|candle|cream|wash',str(v.get('size'))) and v['offers'].get('price')];V.sort(key=lambda v:float(v['offers']['price']))
            if V:O=[V[0]['offers']];q=re.search(r'(\d+) ?ml',str(V[0].get('size')));vol=q[1]+'ml' if q else ''
        for o in O:
            try:
                p=float(o.get('price') or o.get('lowPrice') or 0)
                if p>0 and (o.get('priceCurrency') or cur)==cur:P.append((p,'OutOfStock' not in str(o.get('availability')) and 'SoldOut' not in str(o.get('availability'))))
            except ValueError:pass
        i=t.find(h[:22]) if h else -1;near=[]
        for mm in re.finditer(re.escape(h[:22]),t) if h else []:
            near=[num(z) for z in re.findall({'USD':r'(?:US)?(?:\$|USD) ?(\d[\d,]*(?:\.\d\d)?)','EUR':r'€ ?(\d[\d,]*(?:\.\d\d)?)','KRW':r'₩ ?(\d[\d.]*)','CHF':r"CHF(?: ·)? ?(\d[\d,'’]*)"}[cur],t[mm.end():mm.end()+(150 if b!='graff' else 260)])]
            if near:break
        if not P and near and b in('saint-louis','graff','h-moser','parmigiani'):P=[(near[0],True)]
        if b=='david-yurman' and near:P=[(near[0],any(a for _,a in P) if P else True)] # what the page shows for this version
        if b=='canali':
            mm=re.search(re.escape(h)+r' · (?:(?!You may|Complete the look)[^$])*?\$([\d,]+(?:\.\d\d)?)',t[t.rfind(h+' · '+h):] if h+' · '+h in t else t);P=[(num(mm[1]),any(a for _,a in P) if P else True)] if mm else []
        if b=='aquazzura': # what the page shows, not the data behind it (an older price)
            mm=re.search(re.escape(h)+r' · \$([\d,]+)(?: · \$([\d,]+) · -\d+ · %)?',t);P=[(num(mm[2] or mm[1]),True)] if mm else []
        if b=='churchs' and d.get('offers',{}).get('priceCurrency')!='USD':why['another language']+=1;continue
        if not P:p=0
        else:p=min(a for a,_ in P)
        was=0
        if p and near and p in near[:3]:
            c=[z for z in near[:2] if p<z<=p*3.4];was=max(c) if c else 0
        elif b=='lanvin' and near and p<near[0]<=p*4:was=near[0] # the page shows the list price, the data behind it the reduced one
        if b=='tom-ford':
            mm=re.search(re.escape(h[:22])+r'[^$]{0,90}\$([\d,]+)(?:\.\d\d)? · Price reduced from · \$([\d,]+)',t)
            if mm:was=num(mm[2]);p=min(p,num(mm[1])) if p else num(mm[1])
            elif not p:
                mm=re.search(re.escape(h)+r' · \$([\d,]+)(?:\.\d\d)? · (?!Price)',t);p=num(mm[1]) if mm else 0
            if not x['bc']:
                mm=re.search(r'· ((?:Men|Women) · [^$]*?)'+re.escape(h)+r' · \$',t);x['bc']=['']+(mm[1].strip(' ·').split(' · ') if mm else [])+['']
        if b=='rene-caovilla' and p%7750:p=0;why['reduced, list price not shown']+=1 # list prices are whole euros in fives at a fixed rate
        if not p:why['no price']+=1
        if b=='jimmy-choo' and p%5:p=0;why['reduced, list price not shown']+=1
        kd='';sp={};av=any(a for _,a in P) if P else True;body=clean(d.get('description') or og.get('og:description') or '');ti=h or clean(d.get('name'));ty='';tags=[];col=clean(d.get('color') if isinstance(d.get('color'),str) else '');mat=clean(d.get('material') if isinstance(d.get('material'),str) else '')
        seg=u.split('://',1)[1].split('/')[1:-1];IM=d.get('image') or [];IM=IM if isinstance(IM,list) else [IM];IM=IM or ([og['og:image']] if b=='tom-ford' and og.get('og:image') else []);IM=[(z.get('contentUrl') or z.get('url')) if isinstance(z,dict) else z for z in IM];A=[re.sub(r'["\'].*$','',html.unescape(html.unescape(z))) for z in x['im']]
        k=alnum(code);key=k
        if b=='rene-caovilla':
            ti=clean(d.get('name')).title();col=clean(d.get('color'));body=re.sub(r'^.*?(?=(?:Leather|Satin|Suede|Lace|Mesh|Velvet|Fabric|Cashmere|Nappa|Patent|Glitter|Strass|Denim|Silk|PVC|Technical|Metallic|Calf|Tulle|Lurex|Sequin)[^.]{0,60}(?:Hand|Stiletto|Heel|Pointed|Rounded|Block|Flat|Stardust|Made))','',clean(d.get('description')));ty=x['bc'][2] if len(x['bc'])>2 else 'shoes';tags=['women'];mm=re.search(r'Heel height[^\d]{0,8}0*(\d+) ?mm',t)
            if col and re.search(r'(?i)\b'+re.escape(col)+r'\b',ti) and len(re.sub(r'(?i)\b'+re.escape(col)+r'\b','',ti).split())>1:ti=re.sub(r'\s+',' ',re.sub(r'(?i)\b'+re.escape(col)+r'\b','',ti)).strip()
            if col.lower()=='nero':col='Black'
            ti=re.sub(r'(?i)^(.*?) ((?:in|with) .*) (\d{2,3})$',r'\1 \3 \2',ti)
            sz=re.findall(r'· (\d\d(?:\.5)?) ·(?= (Notify me|Only|\d\d|Please)?)',t[t.find('Select size'):t.find('Please Select size')]);av=any(q!='Notify me' for _,q in sz) if sz else av;key=k
        elif b=='gianvito-rossi':
            nm=clean(d.get('name')).title();ty=' '.join(x['bc'][1:4]);body=clean(d.get('description'));mm=re.search(r'Composition: ([^·]+)',t);cp=clean(mm[1]) if mm else '';W_={'pumps':'Pump','slingback':'Slingback','platforms':'Platform','boots':'Boots','booties':'Bootie','sneakers':'Sneakers'};cat=next((z for z in seg if z in W_ or z in('sandals-and-mules','loafers-and-ballerinas','flats','formal','casual')),'')
            q=W_.get(cat) or next((w_ for w_ in ('Mule','Sandal','Ballerina','Loafer','Slipper','Espadrille','Chelsea Boot','Boot','Bootie','Derby','Oxford','Sneaker','Slide','Pump') if re.search(r'(?i)\b'+w_+r's?\b',nm+' '+body)),'') or {'sandals-and-mules':'Sandal','loafers-and-ballerinas':'Loafer'}.get(cat,'')
            if cat=='loafers-and-ballerinas' and not re.search('(?i)loafer|ballerina|ballet|flat|moccasin',nm+body):why['kind not said']+=1;continue
            if cat=='sandals-and-mules' and not re.search('(?i)sandal|mule|slide|sabot|clog|flip',nm+body):q='Sandal'
            ti=nm if not q or q.lower().rstrip('s') in nm.lower() or not cat else nm+' '+q
            mm=re.search(r'Color: · Please select · (.*?) · size',t);cs=[z.split(' - ')[0].strip() for z in mm[1].split(' · ')] if mm else [];sf={'NERO':'Black','BIAN':'White','ARGE':'Silver','ROUG':'Red','MOKA':'Brown'}.get(code[-4:]);col=(cs[0] if len(set(cs))==1 else sf if sf and any(sf.lower() in z.lower() for z in cs) else '').title()
            body=(cp.lower()+' . ' if cp else '')+' . '.join(re.findall(r'(?i)[^.]*heel[^.]*',body)[:1]);tags=['men' if '/man/' in u else 'women'];key=k
            if 'mygianvito' in u:continue
        elif b=='aquazzura': # colour and material in the page's data are a placeholder ("Black Suede"): the picture title and the text say what it is
            ot=[z.strip() for z in re.sub(r'(?i)\s*@? ?official.*$','',og.get('og:title','')).split('|')];ti=re.sub(r'(?i)\bSling (?!Pump|back)','Slingback ',(clean(d.get('name')) or h)+' ').strip();mid=ot[1] if len(ot)>2 else '';mm=re.search(r'· Colour · ([^·]+) · product_color',t);col=mm[1].title() if mm else '';body=mid+' . '+clean(d.get('description'));ty=mid or ' '.join(x['bc'][1:2]);tags=['women'];key=k
            if '/home' in u or re.search(r'(?i)\b(plates?|glass|napkins?|placemats?|table\w*|candles?|bowls?|cups?|saucers?|trays?|vases?|pitcher|decanter|teapot|jug|tumblers?|flutes?|goblets?)\b',ti):kd='tableware';tags=[]
            elif re.search('(?i)sunglasses',mid+body[:200]):kd='sunglasses'
        elif b=='mikimoto':
            ti=re.sub(r'\s+',' ',h or clean(d.get('name'))).strip();body=clean(d.get('description'));gd=re.search('(?i)(white|yellow|pink|rose) gold|platinum',ti)
            if re.search('(?i)white gold|yellow gold|pink gold|rose gold|platinum',body) and (not gd or gd[0].lower() not in body.lower()) :body=re.sub('(?i)(18k )?(white|yellow|pink|rose) gold|platinum','',body) if gd else body
            ty='jewelry';tags=['men' if re.search("(?i)men's|cuff ?links|tie ",ti) else 'women'];key='~';A=[z for z in A if 'catalog/product' in z and re.search(r'height=800&',z) and 'placeholder' not in z];IM=IM[:1]+[re.sub(r'\?.*$','',z) for z in A]
            ti=re.sub(r'\bWG\b','White Gold',re.sub(r'\bYG\b','Yellow Gold',re.sub(r'\bPG\b|\bRG\b','Pink Gold',ti.replace('–','').replace(' - ',' ').replace('  ',' '))))
            if re.search('(?i)jewelry box|tray|frame|care|gift',ti) or len(ti.split())<3:continue
        elif b=='canali':
            h=h;h_=re.sub(r'(?i)(loafers?|oxfords?|derb(?:y|ies)|brogues?|monk ?straps?|boots?) dress shoes?\b',r'\1',h);h_=re.sub(r'(?i)\bdress shoes?\b','Derby shoes' if 'lace' in h.lower() else 'shoes',h_)
            ti=re.sub(r'(?i)^canali nuvola (.*)$',lambda m_:'Nuvola '+m_[1],h_);ti=re.sub(r' - Inter Collection$','',re.sub(r'(?i)\s+with (natural |feather |real )*(down )?(and [a-z ]+)?filling\b','',re.sub(r'(\d{3})[’\']s\b',r'Super \1',ti)));mm=re.search(r'((?:Clothing|Shoes|Accessories) · (?:[^·]+ · ){0,2}?)'+re.escape(h),t);ty=(mm[1] if mm else '').replace(' · ',' ');tags=['men'];V=d.get('hasVariant') or [];col=next((v.get('color') for v in V if code.lower() in str(v.get('url')).lower()),None) or (d.get('color') if isinstance(d.get('color'),str) else '') or '';body=mat+' . '+' . '.join(re.findall(r'(?i)[^.]*(?:lining|\d+ ?(?:cm|mm)|made in)[^.]*',clean(d.get('description')))[:3]);key='~';A=[z for z in A if code.lower() in re.sub('[^a-z0-9]','',z.split('?')[0].lower().rsplit('/',1)[-1])];IM=(IM if not V else next(([w_ for w_ in v['image']] for v in V if code.lower() in str(v.get('url')).lower() and isinstance(v.get('image'),list)),[]))+A
        elif b=='churchs':
            mm=re.search(r'· ([A-Z][^·]{2,28}) · '+re.escape(h)+r' · \$',t);ti=((mm[1].strip()+' ') if mm and mm[1].lower() not in h.lower() else '')+h;ty=' '.join(x['bc'][1:]);tags=['women' if 'Women' in x['bc'] else 'men'];mm=re.search(r'· Colour · ([^·]+) ·',t);col=mm[1] if mm else '';body='';key='~';av=True;fm=code.lower();IM=list(dict.fromkeys(re.sub(r'(\.jpg)/_jcr_content.*$',r'\1',re.sub(r'^https://www\.church-footwear\.com(?=https)','',z)) for z in A if fm in z.lower()));IM=[z+'/_jcr_content/renditions/cq5dam.web.1200.1200.jpg' for z in IM if z.endswith('.jpg')]
        elif b=='tom-ford':
            nm=clean(d.get('name')) or h;ti=re.sub(r"(?<=[a-z])'S\b","'s",nm.title()) if nm.isupper() else nm;ti=re.sub(r'(?i)\s+with (open back|satin contrast details|contrast details)$','',ti);ty=' '.join(x['bc'][2:-1]);tags=['men' if 'Men' in x['bc'][:3] else 'women' if 'Women' in x['bc'][:3] else ''];mm=re.search(r'Color: · ([^·]+) · Select Color',t);col=re.sub(r' \+ .*','',mm[1]).strip().title() if mm else '';body=re.sub(r'<[^>]+>',' . ',str(d.get('description') or ''));q=re.search(r'(?i)composition ?:[^.]*',body);body=(q[0]+' . ' if q else '')+' . '.join(z for z in re.split(r' \. |\. ',body) if re.search(r'(?i)made in|length|heel|height|width|cm\b|mm\b|fit\b',z));key='~';sz=re.search(r'Select a size · (.*?) · Quantity',t)
            if sz:av=bool(re.search(r'\b(\d\d|[XSML]+|\d+\.5|OS|ONE)\b(?! · Out)',sz[1]))
            if re.search(r'(?i)gift|fragrance|perfume|lipstick',nm):continue
        elif b=='lanvin':
            if 'kids' in u or 'archive' in u.lower():why['kids']+=1;continue
            ty=' '.join(z.replace('-',' ') for z in seg[2:]);tags=[seg[1]];mm=re.search(r'COMPOSITION · (.*?) · ',t);body+=' . '+(clean(mm[1]) if mm else mat);key=k[:-2]
        elif b=='jimmy-choo':
            ty=x['bc'][3] if len(x['bc'])>3 else '';tags=[seg[1] if len(seg)>1 else ''];mm=re.search(r'· Color · ([^·]+) ·',t);col=mm[1].split('/')[0] if mm else '';fam=clean(d.get('name'));ti=h;key=k
        elif b=='manolo-blahnik':
            nm=clean(d.get('name'));q=re.sub(r'^.*US\$[\d.,]+\s*','',h) if '$' in h else '';ti=(nm.title()+' '+q).strip();mm=re.search(r'· Colour: ([a-z ]+)',t);col=mm[1] if mm else '';ty=q;tags=['men' if '/men' in u else ''];key=re.sub('[^a-z0-9]','',nm.lower())
        elif b=='missoni':ty=' '.join(seg[1:]).replace('-',' ');body+=' . '+mat;kd='swim' if re.search(r'(?i)cover-?up|kaftan|caftan|sarong|pareo',ti) else 'onepiece' if re.search(r'(?i)\bdress\b',ti) else 'bath' if re.search('(?i)bath ?mat|towel|bathrobe',ti) and 0 else '';ti=re.sub(r'(?i)\s+with (a )?belt.*$','',ti);tags=['women' if re.search('(?i)women',body+u) else 'men' if re.search(r'(?i)\bmen',body+u) else '']
        elif b=='courreges':
            mm=re.search(r'Composition · : · ([^·]+)',t);body+=' . '+(clean(mm[1]) if mm else '');mm=re.search(re.escape(h)+r' · USD [\d,]+(?: · USD [\d,]+)? · ([^·]{3,24}) ·',t);col=mm[1] if mm else '';tags=['men' if re.search(r'(?i)\bmen',body) and not re.search('(?i)women',body) else 'women']
        elif b=='david-yurman':
            ti=re.sub(r'\s*[®™]\s*',' ',clean(d.get('name')) or h);ty=(x['bc'][2] if len(x['bc'])>2 else '');tags=[seg[0]];body=body[-400:]
            if re.search(r'(?i)refill|polish|cloth|gift',ti):continue
        elif b=='dinh-van':body+=' . '+col;ty=clean(d.get('category') if isinstance(d.get('category'),str) else '');col=''
        elif b=='jacob-co':ty='jewelry' if not re.search('watch|tourbillon|astronomia|epic',code) else 'watch'
        elif b=='saint-louis':
            kd='lighting' if re.search(r'(?i)lamp|chandelier|sconce|lampshade|pendant|\blight\b|candelabra',h) else 'vase' if re.search('(?i)vase|paperweight|presse|centerpiece|box|bowl',h) else '';
            mm=re.search(r'(?i)Skip to footer · ([^·]{3,40}) · '+re.escape(h),t);ti=((mm[1]+' ') if mm and mm[1].lower() not in h.lower() and 'skip' not in mm[1].lower() else '')+h;ti=ti.title();ty='crystal';mm=re.search(r'· Description · (.{0,500})',t);body+=' . '+(clean(mm[1]) if mm else '')+' . crystal'
        elif b=='kilian':
            if re.search('/samples/|sample|gift-?card|engrav',u):continue
            ty='perfume' if re.search('/perfume/',u) else 'candle' if 'candle' in u else '';ti=re.sub(r' - .*$','',ti);mm=re.search(r'· (\d+(?:\.\d+)? ?(?:ml|oz\.?)[^·]{0,16}) ·',t);body=''
        elif b=='cle-de-peau':
            if re.search(r'(?i)value\)|collection|set\b|sample|refill|bundle|sponge|puff|brush|case$',ti+' '+code):why['set']+=1;continue
            ty=' '.join(x['bc'][1:4]);body=body[:200];IM=[og.get('og:image')] if 'noimage' not in (og.get('og:image') or 'noimage') else [];key='~'
        elif b=='graff':
            mm=re.search(re.escape(h)+r' · ([^·]{5,80}) · (?:from · )?\$',t);body=(clean(mm[1]) if mm else '')+' . '+body;mm=re.search(r'· Metal: ([^·]+)',t);ty='watch' if '/watch' in u else 'jewelry';me=re.search('(?i)(white|yellow|rose) gold|platinum|titanium',body[:90]);sp['소재']={'white gold':'화이트 골드','yellow gold':'옐로 골드','rose gold':'로즈 골드','platinum':'플래티넘','titanium':'티타늄'}[me[0].lower()] if me else '';col=''
            if re.search('(?i)high jewel|unique',u):pass
        if b in WATCH:
            ty='watch';ti=clean(d.get('name')) or h;ti=re.sub(r'\s+\d[0-9A-Z/.-]{6,}.*$','',ti);mm=re.search(r'Ø ?(\d\d(?:[.,]\d+)?) ?mm|(?:Diameter|Case size|diameter)[^0-9]{0,20}(\d\d(?:[.,]\d+)?) ?mm|\b(\d\d(?:\.\d)?) ?mm',t[i if i>0 else 0:][:5000]);ma=re.search(r'(?i)(stainless steel|18ct rose gold|rose gold|red gold|white gold|platinum|titanium|5N[^·,.]{0,12}gold|bronze|ceramic|carbon|steel)(?= case|[^·]{0,30}case|)',t[i if i>0 else 0:][:5000]+' '+body);pr=re.search(r'(?i)power reserve[^0-9]{0,30}(\d{2,4}) ?(hours|h\b|days)',t)
            x_=[z for z in(mm.groups() if mm else []) if z]
            body=(('case '+ma[1]+' . ') if ma else '')+(f'{x_[0]}mm . ' if x_ else '')+(f'power reserve {pr[1]} {pr[2]} . ' if pr else '')+('self-winding automatic . ' if re.search(r'(?i)self-?winding|automatic',t) else 'manual winding . ' if re.search(r'(?i)manual|hand-?wound|hand-?winding',t) else '')
            if 'no longer available' in t[:3000]:av=False;tags=['ended']
            ti=ti+' '+(d.get('sku') or code).upper() if b not in('parmigiani',) else ti
        L=[z for z in IM if isinstance(z,str) and z.startswith('http')]+[z for z in A if key!='~' and (key.lower() in re.sub('[^a-z0-9]','',Q(z).split('?')[0].lower().rsplit('/',1)[-1]) if b!='manolo-blahnik' else len(key)>3 and key in re.sub('[^a-z0-9]','',Q(z).split('?')[0].lower().rsplit('/',1)[-1]))]
        if b=='missoni':L=[og.get('og:image')] if og.get('og:image','').startswith('http') and not L else L
        im=[];sn=set()
        for z in L:
            z=z.replace(' ','%20');f=re.sub(r'/_jcr_content.*$','',re.sub(r'\?.*$','',z)).rsplit('/',1)[-1].lower();f=re.sub(r'-?\d+x\d+','',f)
            if f in sn or re.search(r'(?i)\.svg|logo|favicon|icon|swatch|_sw\.|w_\d\d,|caliber|calibre|noimage|placeholder',z):continue
            sn.add(f);im.append(z)
        if not ti or not im:why['picture or name']+=1;continue
        R.append(dict(h=HOST[b],pre='',handle=code.lower(),url=x['u'],t=ti,ty=ty,vendor='',tags=[z for z in tags if z],body=body,pub='2026-01-01',opt=[('Color',[col])] if col else [],v=[(col or 'Default',str(p),str(was) if was else None,code.upper(),av)],im=im[:8],cur=cur,np=0 if p else 1,kd=kd,sp={k:v for k,v in dict(sp,**({'용량':vol} if vol else {})).items() if v}))
    open(f'.work/lux/pgshop/{b}.jsonl','w').write(''.join(json.dumps(r,ensure_ascii=False)+'\n' for r in R));print(b,len(R),'was',sum(1 for r in R if r['v'][0][2]),dict(why),'|',[(r['t'][:44],r['v'][0][1],r['v'][0][2],r['opt'],len(r['im'])) for r in R[5:200:70]])
for b in(sys.argv[1:] or CODE):
    if os.path.exists(D+b+'.jsonl'):conv(b)
