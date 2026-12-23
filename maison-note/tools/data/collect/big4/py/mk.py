# products.json files of the brands' own shops -> candidate items with facts only (.work/new.json)
import json,glob,re,html,sys,collections,subprocess,unicodedata
sys.path[:0]=['.work/oy/py','.work'];from cls import sub,CAT
EX=json.loads(subprocess.check_output(['node','-e',"import('./web/js/data.js').then(async d=>{await d.loadDetails();process.stdout.write(JSON.stringify(d.PRODUCTS.filter(p=>!p.fx).map(({id,b,n,k,c,s,src,g})=>({id,b,n,k,c,s,src,g}))))})"]))
nrm=lambda x:re.sub(r'[^a-z0-9]+',' ',unicodedata.normalize('NFKD',x or '').encode('ascii','ignore').decode().lower()).strip()
bc=collections.defaultdict(set);have=collections.defaultdict(set);hs=set()
for p in EX:
    bc[p['b']].add(p['c']);have[p['b']].add(nrm(p['n']));hs.add(re.sub(r'\?.*','',p.get('src') or '').rstrip('/').split('/')[-1])
CUR={x['b']:x for x in []}
META={l.split('|')[0]:l.rstrip('\n').split('|') for f in sorted(glob.glob('.work/oy/meta*.txt')) for l in open(f) if l.strip()}
DEF={**dict.fromkeys('godiva vosges debauve-gallais mariebelle toak venchi compartes'.split(),'chocolate'),'harney':'tea','sturia':'caviar','joselito':'caviar',**dict.fromkeys('kef audeze meze-audio grado la-boite master-dynamic'.split(),'audio'),**dict.fromkeys('bettinardi miura bomber'.split(),'game'),'vertu':'tech','silver-cross':'kids',**dict.fromkeys('scatola-del-tempo rapport swiss-kubik'.split(),'travelacc'),**dict.fromkeys('briggs-riley fpm-milano zero-halliburton'.split(),'travel'),'le-klint':'lighting','dcw-editions':'lighting','sferra':'bedding','pratesi':'bedding','matouk':'bedding','d-porthault':'bedding','society-limonta':'bedding','the-rug-company':'cushion','cc-tapis':'cushion','nanimarquina':'cushion'}
VEND={'kith':'Kith'}
DEF.update({'naim':'audio','mariage-freres':'tea','la-maison-du-chocolat':'chocolate'})
CAT.update({'cam':'home','audio':'home','tea':'food','chocolate':'food'})
DEF.update({'mbr':'skincare','barovier-toso':'lighting','taschen':'book','noble-panacea':'skincare'})
DEF.update({**dict.fromkeys('armin-strom reservoir louis-moinet junghans u-boat schofield minase muehle hanhart eberhard schwarz-etienne edox'.split(),'dress'),**dict.fromkeys('carthusia ramon-monegal jul-et-mad bois-1920 laboratorio-olfattivo parle-moi'.split(),'niche'),**dict.fromkeys('charbonnel-walker wittamer teuscher'.split(),'chocolate'),'estoublon':'caviar','marset':'lighting','foscarini':'lighting','aurora':'writing','onoto':'writing','geoffrey-parker':'game','mason-pearson':'tool','rossano-ferretti':'haircare','swiss-perfection':'skincare','haviland':'tableware','royal-crown-derby':'tableware','lobmeyr':'glassware','lgr':'sunglasses','blake-kuwahara':'glasses','kirk-kirk':'glasses','ic-berlin':'glasses','vispring':'bedding'})
DEF.update({**dict.fromkeys('fortis alpina-watches anordain lorier atelier-wen louis-erard pequignet vulcain nivada bamford'.split(),'dress'),'sorcinelli':'niche','imaginary-authors':'niche','bon-parfumeur':'niche','cazal':'glasses','cross':'writing','cellcosmet':'skincare','biologique-recherche':'skincare','philip-b':'haircare','rahua':'haircare','e-marinella':'tie','roll-hill':'lighting','dedon':'furniture','audo':'furniture','savoir':'bedding','royal-doulton':'tableware',**dict.fromkeys('boadicea borntostandout matiere-premiere nasomatto zoologist vilhelm initio escentric-molecules'.split(),'niche'),**dict.fromkeys('fears garrick graham hautlence ressence serica speake-marin trilobe massena-lab doxa'.split(),'dress'),'ancient-greek-sandals':'sandals','la-perla':'lounge','zimmerli':'lounge','laboratorio-paravicini':'tableware','nymphenburg':'vase','fox-umbrellas':'umbrella',**dict.fromkeys('eve-lom dr-sebagh rationale royal-fern sarah-chapman la-prairie'.split(),'skincare'),'leonor-greyl':'haircare'})
BODYCAT={'nodaleto':'shoes','rupert-sanderson':'shoes','pierre-hardy':'shoes','castaner':'shoes','moreau':'bag','paraboot':'shoes','belgian-shoes':'shoes','sophia-webster':'shoes','charlotte-olympia':'shoes','paris-texas':'shoes','premiata':'shoes','philippe-model':'shoes','barker':'shoes','foster-son':'shoes','whites-boots':'shoes','zonkey-boot':'shoes','septieme-largeur':'shoes','meermin':'shoes','emme-parsons':'shoes','wtaps':'clothing','kolor':'clothing','orlebar-brown':'clothing','moorer':'clothing','apc':'clothing','thierry-lasry':'acc','selima':'acc'}
NOTW=re.compile(r'(?i)\b(strap|buckle|tool|gravure|pi[eè]ces de bout|screwdriver|link|clock|pen|dial|printing|shock absorber|skin|consultation|facial|ritual|routine|set|edit|kit|marvels|collection|case|service|cap|book|print|poster|mug|t-?shirt|keyring|travel tray)s?\b')
GEND=json.load(open('.work/gend.json')) if glob.glob('.work/gend.json') else {}
FORCE={k:v for k,v in DEF.items() if v in('chocolate','tea','caviar','audio')}
FORCE['bang-olufsen']='audio'
FORCE.update(dict.fromkeys('charbonnel-walker wittamer teuscher'.split(),'chocolate'))
CC={'royal-copenhagen':'USD','toteme':None,'akris':None,'bell-ross':'EUR','amina-muaddi':'EUR','polene':'KRW','issey-miyake':'JPY'}
BAD=re.compile(r'''(?i)\b(in our|in manish|as seen on|wears|worn by|ear ?pads?|adapters?|chain for|story behind|kit pulizia|(leder|kautschuk|textil|velours|canvas|stahl|milanaise|edelstahl|velourslede?r?)(arm)?band|\w*armband|wandkalender|discontinued|walking (stick|cane)|sample|[ée]chantillon|gwp|gift ?card|e-?gift|carte cadeau|refill|recharge|ricarica|care kit|cleaner|cleansing kit|nettoyant|renovator|protector|shoe (tree|care|horn)|polish|prescription|rox|payment link|shipping|donation|repair|engraving|personali[sz]ation|spare|replacement|feet (for|with)|glider|warranty|test|do not use|hidden|deposit|laces|dust ?bag|watch strap|strap - |extra strap|lid|snuffer|wick trimmer|matchbox|allumettes|tote bag gift|loyalty|promotional|for kids|kids|boys?|girls?|enfant|junior|toddler|bundle|coffret|virtual|voucher|swatch|insole|holiday box|boucle en acier|boucle ardillon|bracelet en (caoutchouc|cuir)|wrapping|catalogu?e|advent|carte|payment)\b''')
SMALL=re.compile(r'(?i)(?<![\d.])([0-9](\.\d+)?|1[0-5](\.\d)?)\s?ml\b')
W=set('khaite polene toteme amina-muaddi sergio-rossi altuzarra self-portrait erdem oscar-de-la-renta proenza-schouler akris agnona patou rabanne schiaparelli pucci the-attico victoria-beckham demellier anya-hindmarch moynat repetto n21 pomellato repossi vhernier mellerio garrard marli sophie-bille-brahe marco-bicego anita-ko lemaire2 mugler2'.split());M=set('moorer rhude'.split());U=set('bell-ross laurent-ferrier fear-of-god post-archive-faction shihara jacob-co oliver-peoples persol matsuda jacques-marie-mage linda-farrow cutler-and-gross smythson globe-trotter serapian valextra swaine st-dupont assouline ghurka johnstons-of-elgin comme-des-garcons2'.split());W|={b for b,m in META.items() if m[5]=='W'};M|={b for b,m in META.items() if m[5]=='M'};U|={b for b,m in META.items() if m[5]=='U'}
def sizes(p):
    '''[[size, in stock]] as the shop lists them'''
    k=next((i for i,o in enumerate(p['options']) if re.search(r'(?i)size|taille|taglia|gr[oö]ße|サイズ|사이즈|talla',o['name'])),None)
    if k is None:return []
    d=collections.OrderedDict()
    for v in p['variants']:
        x=str(v.get(f'option{k+1}') or '').strip()
        if x:d[x]=d.get(x,False) or bool(v.get('available'))
    return [[x,a] for x,a in d.items()][:24]
def gender(b,t,ty,tags):
    x=' '.join([t,ty]+tags)
    w=bool(re.search(r"(?i)\b(wom[ae]n('?s|swear)?|womenswear|donna|femme|ladies|lady's)\b|W_|WOMEN",x));m=bool(re.search(r"(?i)(?<!wo)(?<![a-z])(men('?s|swear)?|menswear|uomo|homme|man)\b|(?<!WO)MEN_",x))
    if re.search(r'(?i)unisex',x) or (w and m):return ['U']
    if w:return ['W']
    if m:return ['M']
    if b=='rick-owens':
        if re.match(r'(RU|RM|DU)',t):return ['M']
        if re.match(r'(RO|RP|RR|DS)',t):return ['W']
    if b=='giuseppe-zanotti':return ['W'] if re.search(r'(?i)sandal|pump|mule|heel|wedge|slingback|stiletto|bootie',t) else None
    if b in W:return ['W']
    if b in M:return ['M']
    return ['U'] if b in U else None
LOOK=re.compile(r"(?i)\b(croc\w*|alligator|python|snake\w*|lizard|ostrich|pony|leopard|zebra|reptile|shearling|leather|suede|denim|silk|pearl|raffia|wood)[- ](effect|embossed|embossing|print(?:ed)?|stamped|look|like|style|pattern(?:ed)?|motif|textured?|inspired|toned?)\b|(?:크로커\w*|크록|파이톤|스네이크\w*|리자드|오스트리치|레오파드)\s?(엠보\S*|프린트|효과|패턴|무늬|스타일)")
COL=[(c,re.compile(r'(?i)\b('+w+r')\b')) for c,w in [('multi','multi\w*|multicolou?red|rainbow|print(ed)?|patchwork'),('rosegold','rose gold|pink gold|or rose|oro rosa'),('gold','yellow gold|gold|or jaune|oro( giallo)?|brass|dor[ée]e?|golden'),('silver','silver|argent|argento|white gold|platinum|palladium|steel|chrome|ruthenium'),('navy','navy|midnight|dark blue|marine|ink blue|blu notte|indigo'),('sky','light blue|sky( blue)?|pale blue|powder blue|baby blue|ice blue|ciel|celeste|azzurro'),('burgundy','burgundy|bordeaux|oxblood|wine|maroon|merlot|garnet|bordo|aubergine|cherry'),('khaki','khaki|olive|army|moss|military|kaki|sage|loden'),('black','black|noir|nero|onyx|jet|ebony|schwarz|carbon'),('white','white|ivory|cream|ecru|off-white|chalk|milk|blanc|bianco|avorio|pearl|bone|optic|écru|natural|vanilla|eggshell|alabaster'),('beige','beige|camel|sand|tan|nude|taupe|stone|oat\w*|champagne|cammello|sabbia|biscuit|khaki beige|fawn|latte|wheat|ecru beige|buttercream|parchment'),('brown','brown|chocolate|cognac|tobacco|coffee|espresso|chestnut|walnut|caramel|marron|marrone|mocha|hazel(nut)?|rust|cocoa|toffee|whisk(e)?y|tortoise\w*|havana|cacao|bark|saddle|bronze'),('grey','gr[ea]y|gris|grigio|charcoal|anthracite|slate|graphite|ash|smoke|heather|pewter|stormy?'),('red','red|rouge|rosso|scarlet|crimson|ruby|vermillion|carmine|poppy'),('pink','pink|rose|rosa|blush|fuchsia|magenta|salmon|coral|peony|bubblegum'),('purple','purple|violet|lilac|lavender|plum|mauve|viola|amethyst|damson'),('orange','orange|terracotta|apricot|tangerine|arancio|papaya|amber|burnt orange'),('yellow','yellow|mustard|lemon|butter|jaune|giallo|saffron|citron|canary'),('green','green|vert|verde|emerald|forest|pine|mint|pistachio|teal|jade|bottle|verdigris|malachite|lime'),('blue','blue|bleu|blu|cobalt|royal|denim|sapphire|petrol|azure|turquoise|aqua|lapis'),('clear','clear|transparent|crystal|cristal')]]
def colours(s,n=6):
    o=[];x=re.sub(r'(?i)\b((red|white|ros[eé]|sweet) )?wine\b(?! (red|colou?r))|\bchampagne (flute|coupe|glass|bucket|cooler|bowl|stopper)s?|\bolive (oil|wood|dish|spoon)|\bmilk (chocolate|jug|pitcher)|\bbutter (dish|knife)|\bsalt\b|\brose (bowl|water)|\bgolden (goose|hour)|\bstone set\b',' ',s) if re.search(r'(?i)wine|champagne|olive|milk|butter|rose|golden|stone set',s) else s
    for c,r in COL:
        if r.search(x):
            o.append(c);x=r.sub(' ',x)
    return o[:n]
FIB=[('virgin wool|laine vierge|lana vergine','버진 울','wool'),('merino( wool)?','메리노 울','wool'),('cashmere|cachemire','캐시미어','cashmere'),('vicuna|vicuña','비쿠냐','vicuna'),('alpaca|alpaga','알파카','alpaca'),('mohair','모헤어','alpaca'),('camel hair|camel','카멜 헤어','wool'),('wool|laine|lana','울','wool'),('mulberry silk|silk|soie|seta','실크','silk'),('organic cotton|cotton|coton|cotone','코튼','cotton'),('linen|lin|lino|flax','리넨','cotton'),('viscose|rayon|lyocell|modal|tencel','비스코스','jersey'),('cupro','큐프로',''),('acetate|acétate','아세테이트','resin'),('polyester|poliestere','폴리에스터','synthetic'),('polyamide|poliammide','폴리아미드','nylon'),('nylon','나일론','nylon'),('polyurethane','폴리우레탄','synthetic'),('elastane|spandex|elasthanne|elastan','엘라스탄',''),('acrylic','아크릴','synthetic'),('triacetate','트리아세테이트','synthetic'),('hemp','헴프','cotton'),('metallic (fib(er|re)|yarn)|lurex','메탈릭 원사','synthetic'),('calf ?skin|calf leather|veau|vitello','카프스킨','calf'),('lamb ?skin|agneau|sheepskin|agnello|lamb leather','램스킨','lambskin'),('goat ?skin|goat leather|chèvre','고트스킨','leather'),('cow(hide)?( leather)?|bovine( leather)?|cow leather','소가죽','leather'),('shearling|mouton','시어링','shearlingm'),('leather|cuir|pelle','가죽','leather')]
FB=[(re.compile(r'(?i)^\s*('+p+r')\b'),k,m) for p,k,m in FIB]
MATW=[('(?:faux|vegan|imitation|synthetic|artificial|eco)[- ]?(?:nappa |patent |grained )?leather|simili ?cuir|cuir synth[ée]tique|ecopelle|finta pelle|leatherette','인조 가죽','synthetic'),('(?:faux|vegan|imitation|synthetic|artificial|eco)[- ]?suede|su[ée]dine|microsuede','인조 스웨이드','synthetic'),('(?:faux|eco|artificial|synthetic|imitation|fake)[- ]?(?:fur|shearling)|fausse fourrure|eco-?pelliccia','페이크 퍼','synthetic'),('grained calfskin|grained calf|pebbled? (grain )?(calf)?leather|grained leather|saffiano|tumbled leather','그레인드 가죽','grained'),('nappa lamb(skin)?|lamb(skin)? nappa','램스킨','lambskin'),('nappa calf(skin)?|calf(skin)? nappa','카프스킨','calf'),('nappa( leather)?','나파 가죽','leather'),('patent( leather| calf)?','페이턴트 가죽','patent'),('suede( calf(skin)?)?|nubuck|velours|daim','스웨이드','suede'),('calf ?skin|calf leather|box ?calf|veau|calf','카프스킨','calf'),('lamb ?skin|sheepskin|agneau','램스킨','lambskin'),('alligator|crocodile|python|lizard|ostrich','이그조틱 가죽','exotic'),('shearling|mouton','시어링','shearlingm'),('raffia|straw','라피아','raffia'),('coated canvas|stepan','코팅 캔버스','canvas'),('canvas','캔버스','jacquard'),('jacquard','자카드','jacquard'),('nylon','나일론','nylon'),('rubber','러버','rubber'),('mesh','메쉬','mesh'),('satin','새틴','silk'),('velvet|velours de','벨벳','velvet'),('lace|dentelle|pizzo','레이스','lace'),('tulle','튤','lace'),('organza','오간자','lace'),('chiffon|georgette','시폰','lace'),('tweed|bouclé','트위드','tweedm'),('denim','데님','denimm'),('jersey','저지','jersey'),('cashmere','캐시미어','cashmere'),('vicuna|vicuña','비쿠냐','vicuna'),('alpaca|mohair','알파카·모헤어','alpaca'),('merino|wool|laine|lana','울','wool'),('flannel','플란넬',''),('silk|twill silk|soie|seta','실크','silk'),('linen|lin\\b|lino','리넨','cotton'),('cotton|coton|cotone','코튼','cotton'),('poplin|popeline','포플린',''),('goose down|duck down|down[- ]filled|down[- ]fill|down feathers?|down jacket|doudoune','다운','downm'),('18 ?(?:-)?(?:k|ct|carat|karat|kt|kts)\.? ?(yellow gold)|yellow gold','18K 옐로 골드','yg'),('18 ?(?:-)?(?:k|ct|carat|karat|kt|kts)\.? ?(white gold)|white gold','18K 화이트 골드','wg'),('18 ?(?:-)?(?:k|ct|carat|karat|kt|kts)\.? ?(rose|pink|red) gold|(rose|pink) gold','18K 로즈 골드','rg'),('platinum','플래티넘','platinum'),('sterling silver|925','스털링 실버','silver'),('titanium','티타늄','titanium'),('stainless steel','스테인리스 스틸','steel'),('ceramic','세라믹','ceramic'),('bronze','브론즈','bronze'),('alumini?um','알루미늄','aluminum'),('diamonds?|diamanti','다이아몬드','diamond'),('mother[- ]of[- ]pearl','자개','mop'),('pearls?','진주','pearl'),('sapphires?','사파이어','gem'),('rub(?:y|ies)','루비','gem'),('emeralds?(?! (cut|green))','에메랄드','gem'),('topaz(es)?','토파즈','gem'),('amethysts?','자수정','gem'),('tourmalines?','투르말린','gem'),('garnets?|rhodolites?|tsavorites?','가넷','gem'),('aquamarines?','아콰마린','gem'),('opals?','오팔','gem'),('turquoises?','터콰이즈','gem'),('malachites?','말라카이트','gem'),('lapis( lazuli)?','라피스 라줄리','gem'),('tanzanites?','탄자나이트','gem'),('peridots?','페리도트','gem'),('citrines?','시트린','gem'),('moonstones?','문스톤','gem'),('spinels?','스피넬','gem'),('morganites?','모거나이트','gem'),('chalcedony|carnelian|agate|chrysoprase|quartz','칼세도니·쿼츠','gem'),('onyx','오닉스','mop'),('crystals?','크리스털','crystal'),('acetate','아세테이트','resin'),('fine bone china|bone china','본차이나','porcelain'),('jasper(ware)?','재스퍼','porcelain'),('porcelain|fine china|stoneware|earthenware','도자기','porcelain'),('glass','유리','glass'),('oak|walnut|wood(en)?|ebony','우드','wood'),('leather|cuir|pelle|vachetta','가죽','leather')]
MW=[(re.compile(r'(?i)\b('+p+r')\b'),k,m) for p,k,m in MATW]
CODE={'CO':('코튼','cotton'),'VI':('비스코스','jersey'),'CV':('비스코스','jersey'),'SE':('실크','silk'),'EA':('엘라스탄',''),'EL':('엘라스탄',''),'PA':('폴리아미드','nylon'),'PL':('폴리에스터','synthetic'),'PES':('폴리에스터','synthetic'),'AC':('아세테이트','synthetic'),'LI':('리넨','cotton'),'WO':('울','wool'),'WV':('버진 울','wool'),'WS':('캐시미어','cashmere'),'WP':('알파카','alpaca'),'WM':('모헤어','alpaca'),'PU':('폴리우레탄','synthetic'),'CU':('큐프로',''),'PC':('아크릴','synthetic'),'PAN':('아크릴','synthetic')}
def comp(t):
    """first stated composition: [(per cent, Korean, id)]; parts like "Lining: ..." never count for the item"""
    t=re.sub(r'(?i)\b(lining|sole|outsole|insole|rib details?|trims?|padding|filling|embroidery|pocket lining|doublure|fodera|semelle)\b\s*:?[^;.]*?(?=(\b(upper|exterior|outer|shell|main|fabric|material|composition|body)\b)|[;.]|$)',' ',t) if re.search(r'(?i)\b(upper|exterior|outer|shell|main|fabric|material|body)\b[^:;.]{0,14}:',t) else t
    for k in(1,2,3):
        o=[];last=0
        P={1:r'(\d{1,3}(?:[.,]\d)?)\s?%\s*(?:of\s+|recycled |organic |raw |pure |fine |certified |responsible )*([A-Za-zÀ-ÿ][A-Za-zÀ-ÿ -]{2,28})',2:r'([A-Za-zÀ-ÿ -]{3,24}?)\s*:?\s*(\d{1,3}(?:[.,]\d)?)\s?%',3:r'(\d{1,3})\s?%\s?([A-Z]{2,3})(?![A-Za-z])'}[k]
        for m in re.finditer(P,t):
            pc,w=(m[2],m[1]) if k==2 else (m[1],m[2])
            if o and m.start()-last>28:break
            hit=CODE.get(w) if k==3 else next(((q,i) for r,q,i in FB if r.match(w)),None)
            if hit:o.append((float(pc.replace(',','.')),*hit));last=m.end()
            elif o:break
            if sum(x[0] for x in o)>=99.5:break
        if o and 97<=sum(x[0] for x in o)<=101:return o
    return []
num=lambda x:('%.1f'%float(x.replace(',','.'))).rstrip('0').rstrip('.')
def dims(t):
    a={}
    U=r'\s*(cm|mm|inch(?:es)?|in\b|")?'
    for k,p in [('폭',r'(?:depth|gusset|D|P|profondeur)'),('높이',r'(?:height|H|hauteur|altezza)'),('가로',r'(?:width|length|W|L|largeur|larghezza|longueur)')]:
        m=re.search(r'(?<![A-Za-z])'+p+r'\s*[:.]?\s*(\d{1,3}(?:[.,]\d{1,2})?)\s*(cm|mm)\b',t) or re.search(r'(?<![A-Za-z\d])(\d{1,3}(?:[.,]\d{1,2})?)\s*(cm|mm)\s*\(?'+p+r'(?![A-Za-z])',t) or re.search(r'(?<![A-Za-z\d.,])(\d{1,3}(?:[.,]\d{1,2})?)\s*'+p+r'(?=\s*(?:x|×|cm))',t)
        if m:
            v=float(m[1].replace(',','.'));u=m[2] if m.lastindex>1 else 'cm';a[k]=v/10 if u=='mm' else v
    if len(a)==3 and all(1<=v<=200 for v in a.values()):return '가로 %s x 높이 %s x 폭 %scm'%tuple(num(str(a[k])) for k in('가로','높이','폭'))
    m=re.search(r'(?<![\d.,])(\d{1,3}(?:[.,]\d{1,2})?)\s*(?:cm)?\s*[x×]\s*(\d{1,3}(?:[.,]\d{1,2})?)\s*(?:cm)?(?:\s*[x×]\s*(\d{1,3}(?:[.,]\d{1,2})?))?\s*cm\b',t)
    if m:return ' x '.join(num(x) for x in m.groups() if x)+'cm'
    return ''
MADE={'italy':'이탈리아','italia':'이탈리아','italie':'이탈리아','france':'프랑스','japan':'일본','japon':'일본','portugal':'포르투갈','spain':'스페인','espagne':'스페인','england':'영국','scotland':'스코틀랜드','great britain':'영국','the uk':'영국','united kingdom':'영국','usa':'미국','the usa':'미국','united states':'미국','los angeles':'미국','new york':'미국','germany':'독일','switzerland':'스위스','canada':'캐나다','romania':'루마니아','china':'중국','turkey':'튀르키예','peru':'페루','austria':'오스트리아','korea':'한국','belgium':'벨기에','denmark':'덴마크','hungary':'헝가리','bulgaria':'불가리아','india':'인도','vietnam':'베트남','mongolia':'몽골','tunisia':'튀니지','moldova':'몰도바','albania':'알바니아','croatia':'크로아티아','madagascar':'마다가스카르'}
def made(t):
    t=re.sub(r'(?i)\b(leather|fabric|canvas|cotton|cashmere|wool|silk|satin|denim|acetate|hides?|yarn|felt|lace|jersey|twill|tweed|material|diamonds?|lens(es)?|velvet|suede)\b[^.;]{0,30}\b(made|crafted|manufactured|woven|produced|tanned)\b',' ',t)
    m=re.search(r'(?i)(?:made|crafted|manufactured|woven|handmade|hand-?crafted|produced|fabriqu[ée]e?|confectionn[ée]e?|réalisée?|prodotto|realizzat[oa]|fatto)\s+(?:\w+\s+){0,2}?(?:in|en|au|à|by hand in)\s+(the uk|the usa|great britain|united kingdom|united states|los angeles|new york|[A-Za-z]+)',t)
    return MADE.get(m[1].lower(),'') if m else ''
def ttl(b,t):
    t=html.unescape(t).strip()
    t=re.sub(r'(?i)\s*[-–|(\[*]*\s*\b(final sale|the outlet|outlet|archive sale|sample sale|sale|pre-?order|sold out|new in|online exclusive|exclusive online|made to order|limited stock|last one|last piece|coming soon|back in stock|new)\b\s*[)\]*]*\s*$','',t)
    if b=='rick-owens':t=t.split('|',1)[-1].strip()
    if b=='jm-weston':t=re.sub(r'\s*\[.*','',t)
    if b=='moorer':t=re.sub(r'(?:-[A-Z0-9]{1,5})+$','',t).strip() or t
    if b=='paraboot':t=t.split('/')[0].strip().title()
    if b=='castaner':t=t.split('/')[0].strip().title()
    if b in('ghurka',):t=t.split('|')[0].strip()
    if b=='globe-trotter':t=re.sub(r'^.*?·\s*','',t).split('|')[0].strip() if '·' in t else t.split('|')[0].strip()
    if b=='amiri':t=re.sub(r"^(WOMEN|MEN)\s*-\s*",'',t);t=re.sub(r"(?i)^(wo)?men's\s+",'',t)
    if b=='jw-anderson':t=re.sub(r"(?i)^(wo)?mens\s+",'',t)
    t=re.sub(r'(?i)\s*[-–|/]\s*(black|white|navy|brown|beige|blue|red|green|grey|gray|pink|ivory|cream|camel|tan|dark|light|off|natural|gold|silver|multi|yellow|orange|purple|burgundy|khaki|olive)\b.*$','',t)
    t=re.sub(r'\s*\((?:[A-Z0-9 /-]{2,}|pre-?order)\)$','',t);t=re.sub(r'\s+[|]\s+.*$','',t)
    return re.sub(r'\s+',' ',t).strip(' -–|·')
CW=re.compile(r'(?i)\s+(?:in|en|in the colou?r)\s+((?:(?:dark|light|pale|deep|bright|soft|off|optic|vintage|washed|faded|medium|warm|cool|burnt|dusty|royal|midnight|navy|sky|powder|ice|hunter|forest|bottle|military|burnt|natural|rich|pure|classic)[ -])*)(black|white|ivory|cream|navy|blue|red|green|grey|gray|pink|brown|beige|camel|tan|khaki|olive|yellow|orange|purple|burgundy|bordeaux|chocolate|natural|gold|silver|multi\w*|taupe|sand|nude|ecru|charcoal|stone|cognac|midnight|butter|mocha|oat\w*|espresso|noir|nero|rust|teal|lilac|mint|rose|coral|oxblood|merlot|wine|sage|toffee|caramel|tangerine|benson)\b.*$')
TAILC=re.compile(r'(?i)\s+((?:dark|light|pale|deep|off|midnight|optic)[ -])?(black|white|ivory|cream|navy|blue|red|green|grey|gray|pink|brown|beige|camel|tan|khaki|olive|yellow|orange|purple|burgundy|bordeaux|chocolate|taupe|sand|ecru|charcoal|stone|cognac|espresso|noir|ash|rye|macadamia|oat|merlot)(/\w+)?$')
def base(t):
    x=CW.sub('',t);x=TAILC.sub('',x) if len(x.split())>2 else x
    return x.strip(' -–')
HW='dress|gown|skirt|top|blouse|shirt|t-shirt|tee|pants|trousers|jeans|shorts|jacket|blazer|coat|cardigan|sweater|jumpsuit|bodysuit|vest|earrings?|necklace|pendant|ring|bracelet|bangle|bag|tote|clutch|pouch|sandals?|pumps?|mules?|boots?|loafers?|sneakers?|scarf|hat|belt|wallet|candle|plates?|bowls?|vase|blanket|throw|pillow|cushion|tray|umbrella|sunglasses|brooch|hoodie|sweatshirt|bikini|swimsuit|robe|kimono|cape|poncho|gloves|socks|tie|tumblers?|glass|glasses|jug|decanter|carafe|mugs?|cups?|lamp|chair|stool|towel|watch|leggings|polo|pyjamas|pajamas|keychain|key ring|jewell?ery box|jewell?ery case'
HR=re.compile(r'(?i)^(.*\b(?:'+HW+r'))$')
FLAT=re.compile(r'(?i)\b(flat|baker ?boy|newsboy|paperboy|driving|tweed) cap\b')
def head(t):
    '''the noun an English name ends with says what the item is: "silk scarf midi dress" is a dress'''
    if re.search(r'(?i)\b(eau de (parfum|toilette|cologne)|extrait de parfum|parfum|perfume oil)\b(?! .*(necklace|candle|bottle|funnel|case))',t) and not re.search(r'(?i)candle|soap|lotion|cream|diffuser|hair|shower|body',t):return '_perfume'
    if FLAT.search(t):return 'hat'
    x=re.split(r'(?i)\s+(?:in|with|w/|by|for|on|from)\s+|\s*[|,/(]\s*|\s[-–]\s',t)[0].strip();x=re.sub(r'(?i)\s+(\d+(\.\d+)?\s?(oz|cm|mm|ml|cl|l)?|set|small|medium|large|mini|xl|xs)$','',x).strip()
    m=HR.match(x)
    if not m or len(x.split())<3:return None
    w=x.split();q=sub(' '.join(w[-2:]));f=sub(x)
    if not q or not f or q==f:return None
    cq,cf=CAT.get(q),CAT.get(f)
    if cq!=cf:return q
    return q if q in('onepiece','gown','skirt','shirt','jumpsuit','tie','glassware','pants','shorts') and f in('scarf','tee','knit','top','twilly','shirt','blouse','sweat','denim','tableware') and not(f=='denim' and q=='pants') else None
NS=[];DOM=json.load(open('.work/oy/dom.json'))
def one(F):
    OUT=[];rep=[];seenb=set()
    for f in [F]:
        b,h=f.split('/')[-1][:-5].split('@');J=json.load(open(f));P=J['p'];new=True
        if new and (b not in META or b in seenb or not P):continue
        seenb.add(b)
        if new:h=J['h'];bc[b]=set(CAT.values())|{'food'}
        import os
        K={p['id']:p for p in json.load(open(f.replace('/sp/','/sp/kr_')))} if os.path.exists(f.replace('/sp/','/sp/kr_')) else {}
        cur=J.get('cur') or CC.get(b,CUR.get(b,{}).get('cur'));G=collections.OrderedDict();why=collections.Counter()
        for p in P:
            t0=html.unescape(p['title']);ty=p['product_type'] or '';body=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',(p['body_html'] or '').replace('</li>','. </li>').replace('<br',' . <br'))))
            if b in VEND and p['vendor']!=VEND[b]:continue
            if BAD.search(t0) or BAD.search(ty) or SMALL.search(t0) or SMALL.search(ty):why['bad']+=1;NS.append((b,'BAD '+t0[:70],ty));continue
            v=[x for x in p['variants'] if float(x['price'] or 0)>0 or True]
            if not v or not p['images']:why['noprice']+=1;continue
            t0=(ty+' '+t0 if b=='doxa' and ty.startswith('SUB') else t0);t=ttl(b,t0);s1=(sub(p['hd']) if p.get('hd') else None) or head(t) or sub(t0);s2=sub(ty);s=s1
            if s1 and s2 and CAT.get(s1.replace('crossbody2','crossbody').replace('cufff','hoop').replace('_watch','dress').replace('_perfume','perfume'))!=CAT.get(s2.replace('crossbody2','crossbody').replace('cufff','hoop').replace('_watch','dress').replace('_perfume','perfume')):s=s2
            s=s or s2
            if b in FORCE and not (s and CAT.get(s) in('clothing',)):s=FORCE[b]
            if not s and b in BODYCAT:
                q=sub(body[:260]) or sub(' '.join(p['tags'][:12]));s=q if q and CAT.get(q)==BODYCAT[b] else None
            if not s and b in DEF and not (DEF[b] in('dress','skincare','haircare') and NOTW.search(t0+' '+ty)):s=DEF[b]
            if b=='pxg' and re.search(r'(?i)\b(driver|iron|wedge|putter|hybrid|fairway|wood)\b',t0):s='game'
            if s=='crossbody2':s=s2 if s2 not in(None,'crossbody2') else ('crossbody' if re.search(r'(?i)cross-?body',body) else 'tophandle' if re.search(r'(?i)top[- ]handle',body) else 'shoulder' if re.search(r'(?i)shoulder',body) else None)
            if s=='audio' and re.search(r'(?i)\b(cord|splitter|headband|starter kit|case|stand|adapter|mount|bracket|pads?|grille|remote|cover|bag|tips?|wall ?mount|feet|foot|spikes?|plug|charger|battery|accessor\w+|t-?shirt|cap|hat|mug)\b',t0):why['bad']+=1;continue
            if s=='cufff':s='hoop'
            if s=='_perfume':s='niche' if 'niche' in {x['s'] for x in EX if x['b']==b} else 'perfume'
            if s=='_watch':s='dress'
            if not s:why['nosub']+=1;NS.append((b,t0[:70],ty));continue
            c={'chocolate':'food','tea':'food','caviar':'food'}.get(s) or CAT[s]
            if c not in bc[b] and not (s1 and s2 and CAT.get(s1)==CAT.get(s2)==c) and not (c=='acc' and s1 and bc[b]&{'clothing','shoes','bag'}):why['cat '+c]+=1;continue
            g=['U'] if c in('beauty','home') or s in('agenda','writing','umbrella','lighter','pet','keyring','tech','travelacc') else gender(b,t0,ty,p['tags'])
            if not g and b in GEND:g={'W':['W'],'M':['M'],'WM':['U'],'MW':['U']}.get(GEND[b].get(p['handle'],''))
            if not g:g=DOM.get(b+'/'+c)
            if not g:why['gender']+=1;NS.append((b,'GEN '+t0[:70],ty));continue
            bt=t if c in('jewelry','watch','home','beauty') else base(t);key=nrm(bt)
            if len(key)<3 or not re.search('[A-Za-z가-힣]',bt):why['name']+=1;continue
            opt={o['name'].lower():o['values'] for o in p['options']};cv=next((x for n,x in opt.items() if re.search('colou?r|couleur|colore|カラー|shade',n) and 'strap' not in n),[])
            ct=' ; '.join(map(str,cv)) or t0
            e=G.setdefault((key,c),dict(b=b,h=h,t=bt,s=s,c=c,g=g,body=body,ty=ty,tags=p['tags'],items=[],opt=opt))
            e['items'].append(dict(id=p['id'],handle=p['handle'],url=p.get('url'),title=t0,col=colours(ct) or colours(t0),img=[i['src'] for i in p['images'][:6]],pr=max(float(v[0]['price']),float(v[0].get('compare_at_price') or 0)),av=any(x.get('available') for x in p['variants']),sz=sizes(p),v=[(x['title'],x['price'],x.get('compare_at_price')) for x in v[:8]],kr=[(x['title'],x['price'],x.get('compare_at_price')) for x in K[p['id']]['variants'][:8]] if p['id'] in K else None))
        rep.append((b,len(P),len(G),dict(why.most_common(6))));OUT+=[dict(e,cur=cur) for e in G.values()]
    return OUT,rep
if __name__=='__main__':
    from multiprocessing import Pool
    fs=[];sb=set()
    for f in sorted(glob.glob('.work/oy/sp/*@*.json')):
        b=f.split('/')[-1].split('@')[0]
        if '/kr_' in f:continue
        sb.add(b);fs.append(f)
    OUT=[];rep=[]
    with Pool() as p:
        for o,r in p.imap(one,fs,4):OUT+=o;rep+=r
    json.dump(OUT,open('.work/oy/cand1.json','w'),ensure_ascii=False)
    print(len(OUT),'models',sum(len(e['items']) for e in OUT))
    for r in rep:print(*r)
