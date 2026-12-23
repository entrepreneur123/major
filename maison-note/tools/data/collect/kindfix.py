import json,re,collections
K=set(open('.work/keep.txt').read().split())
A={p['id']:p for p in map(json.loads,open('.work/all_before.jsonl'))}
for l in open('tools/data/catalog/ic.products.jsonl'):
    x=json.loads(l);A.setdefault(x['id'],x)
D=json.load(open('.work/kindfix.json'));P=collections.OrderedDict((x['id'],dict(x['patch'])) for x in D['fix']);drop=[]
def fix(i,kind=None,k=None):
    p=A[i];q=P.setdefault(i,{})
    if kind:
        c,s=kind.split('/')
        q.pop('c',0);q.pop('s',0)
        if c!=p['c']:q['c']=c
        if s!=p['s']:q['s']=s
        q['z']=None
    if k and k!=p['k']:q['k']=k
def end(k,*w):return re.sub(r'\s(?:'+'|'.join(w)+r')$','',k)
for i,p in A.items():
    if p['b'] not in K or not p['fx']:continue
    b,n,k,c,s=p['b'],p['n'],p['k'],p['c'],p['s'];q=c+'/'+s;u=(p.get('src') or p.get('u') or '').lower();L=n.lower()
    if b=='barton-perreira' and q in('home/book','home/game'):
        sun=bool(re.search(r'\bsun\b|sunglass',L));fix(i,'acc/sunglasses' if sun else 'acc/glasses',end(k,'데스크 소품','게임')+(' 선글라스' if sun else ' 안경테'))
    if q=='home/bedding' and k.endswith(' 타월') and not re.search(r'towel|robe|mat\b|beach|bath|serviette|drap de|asciugamano',L):
        if ' pj' in L:fix(i,'clothing/lounge',end(k,'타월')+' 파자마')
        elif not re.search(r'robe|dress',L):fix(i,None,end(k,'타월')+' 침구')
    if b=='assouline' and k.endswith('데스크 소품') and not re.search(r'candle|magnif|bookend|notebook|stand|tote|pen|case|ladder|glove|chess|clock|vase|frame',L):fix(i,None,end(k,'데스크 소품')+' 아트북')
    if q=='home/book' and b in('solange','stephen-webster','theo-fennell','huntsman','henry-poole') and k.endswith('데스크 소품'):fix(i,None,end(k,'데스크 소품')+' 북')
    if q=='acc/lighter' and re.search(r'cigar|sigari',L):fix(i,'home/tray' if 'posacenere' in L or 'ashtray' in L else 'acc/travelacc')
    if b=='vertu' and k.endswith('케이스') and not re.search(r'\bcase\b|cover',L):fix(i,None,end(k,'케이스')+(' 폰' if re.search(r'signature|agent|meta|alphafold|quantum|ivertu|wood|ceramic',L) else ''))
    if b=='roja' and 'hair-perfume' in u:fix(i,None,k+' 헤어 퍼퓸')
    if 'body-lotion' in u and b=='memo-paris' or b=='initio' and 'body-oil' in u or b=='matiere-premiere' and 'body-lotion' in u:fix(i,'beauty/bodycare',k+(' 바디 오일' if 'oil' in u else ' 바디 로션'))
    if b=='ormonde-jayne' and 'reed-diffuser' in u and '디퓨저' not in k:fix(i,'beauty/homescent',k+' 리드 디퓨저')
    if b=='nasonmoretti' and 'portacandele' in L:fix(i,'home/tableware',end(k,'라운지웨어'))
    if b=='waterford' and 'ice bucket' in L:fix(i,'home/glassware')
    if b=='mary-katrantzou' and 'chandelier' in L and re.search('dress|kaftan',L):fix(i,'clothing/onepiece')
    if b=='mary-katrantzou' and 'blush' in L and q=='beauty/eyecheek':fix(i,'clothing/skirt' if 'skirt' in L else 'clothing/blouse' if 'blouse' in L else 'clothing/onepiece')
    if b=='rahul-mishra' and c=='beauty':fix(i,'clothing/onepiece' if re.search('saree',L) else 'clothing/blouse' if 'blouse' in L else 'clothing/suit')
    if b=='purdey' and 'breek' in L:fix(i,'clothing/pants')
    if b=='fox-umbrellas' and re.search(r'dress stick|crutch|walking|derby',L):drop.append(i)
    if b=='lobmeyr' and re.search('l[öo]ffel|gabel|messer',L):fix(i,'home/cutlery',end(k,'글라스'))
    if b=='lobmeyr' and re.search('streuer|salz',L):fix(i,'home/tableware',end(k,'글라스'))
    if b=='lizzie-mandler' and q in('home/cutlery',):fix(i,'jewelry/band' if 'band' in L or 'band' in u else 'jewelry/ring')
    if b=='daum' and q=='clothing/denim':fix(i,'home/vase')
S='''sease-carver|drop
sease-predator|drop
louis-vuitton-hot-stamping-000716|bag/travel|알제르 70 수트케이스
baccarat-set-for-celebration|drop
roll-hill-moor|home/lighting|무어 램프
kiton-white|drop
ds-durga-golden-dawn-mama|drop
ds-durga-sometimes-my-light-s-turned-on|drop
foundrae-reverie-2|home/tableware|레버리 캔들 홀더
golden-goose-skins-brown-striped-laces-with-flower-shaped|drop
golden-goose-running-sole-in-bright-blue-suede-with-white|shoes/runner
emily-p-wheeler-ombre-runner-pacific|home/tableware|옴브레 테이블 러너 퍼시픽
emily-p-wheeler-ombre-runner-dusk|home/tableware|옴브레 테이블 러너 더스크
alaia-second-skin-bodysuit|clothing/top
nymphenburg-allude-cashmere-kamm-fynn|beauty/tool|알루드 캐시미어 빗 핀
thierry-lasry-shorty-6312|acc/sunglasses|쇼티 6312 선글라스
d-porthault-embroidered-larmes-de-joie-handkerchief|acc/twilly|자수 라름 드 주아 손수건
mach-mach-puffy-heart-ring-square-toe-high-heels|shoes/pumps
malone-souliers-maureen-45-blush-leather-kitten-heels|shoes/kitten'''
for l in S.split('\n'):
    i,kind,*k=l.split('|')
    if i not in A:print('no id',i);continue
    if kind=='drop':drop.append(i)
    else:fix(i,kind,k[0] if k else None)
def by(b,t,kind,k=None,cut=()):
    h=[i for i,p in A.items() if p['b']==b and re.search(t,p['n'],re.I)]
    if not h:print('none',b,t)
    for i in h:fix(i,kind,k or (end(A[i]['k'],*cut) if cut else None))
by('waterford','Christmas Stocking','home/vase');by('waterford','Essence Flute','home/glassware');by('waterford','Essence Clock','home/vase');by('waterford','Biscuit Barrel','home/tableware',None,('가구',))
by('christopher-john-rogers','Peel Top','clothing/top');by('cifonelli','Costumes trois','clothing/suit','울 그레이 캐비어 모티프 쓰리피스 수트');by('jl-coquet','caviar','home/tableware')
by('lizzie-mandler','Travel Jewelry','acc/travelacc',None,('캔들',));by('lizzie-mandler','Watch Folder','acc/travelacc',None,('캔들',))
by('theo-fennell','Menu Holder','home/tableware','실버 쇼 점퍼 메뉴 홀더');by('theo-fennell','Perfume Bottle','home/vase');by('dita','Frame.*Case|Case.*Frame|Collectors Case','acc/travelacc')
by('malo','barca ottoman','clothing/knit',None,('가구',));by('verdura','Figure Eight Earclips','jewelry/earring',None,('오브제',));by('gaurav-gupta','Metallic Brooch Bandhgala','clothing/blazer')
by('daum','Montre Molle','home/vase');by('faure-le-page','4-Watch','acc/travelacc');by('golden-goose','Mid Star in Tobacco','shoes/sneakers')
by('lladro','Scarab cuff','jewelry/bangle',None,('오브제',));by('lladro','Magic Forest Cufflinks','acc/cuff',None,('오브제',));by('lladro','Aquarium Brooch','jewelry/brooch',None,('오브제',));by('lladro','Echoes of Nature Candle','beauty/candle',None,('오브제',));by('lladro','perfume diffuser','beauty/homescent',None,('오브제',))
by('herend','^Greyhound','home/vase','그레이하운드 오브제');by('tiffany','Assouline Crafting','home/book',None,('가구',));by('pratesi','Ori Treccia','home/bedding',None,('가구',));by('nymphenburg','Hängeleuchte','home/lighting',None,('오브제',))
by('czapek','Time Jumper - 3N','watch/otherwatch','타임 점퍼 3N 골드');by('czapek','Time Jumper - Stainless','watch/otherwatch','타임 점퍼 스테인리스 스틸')
by('augarten','Wiener Rose Tee','food/tea');by('daum','Tulipe Coupelle','home/tableware')
# the winter round of 2026.12: candle holders are tableware here, paperweights and figures stand under vase (화병·오브제)
for i in('christofle-jardin-d-eden-five-light-candelabra','christofle-babylone-silver-plated-candle-holder','christofle-candle-jewel-perles-silver-plated','baccarat-zenith-candelabra','christofle-1-ring-votive-vertigo-silver-plated','bernardaud-sol-large-candle-tumbler','christofle-silver-plated-centerpiece-vertigo'):fix(i,'home/tableware')
fix('christofle-1-ring-votive-vertigo-silver-plated','home/tableware','버티고 1링 보티브 캔들 홀더')
fix('christofle-candle-jewel-perles-silver-plated','home/tableware','펄 캔들 링 홀더')
fix('roger-vivier-tres-vivier-strass-buckle-mini-key-holder-pouch','acc/pouch')
fix('aquazzura-saint-honore-bootie-wedge-85','shoes/ankle')
lib=[i for i,p in A.items() if p['b']=='libertine' and 'Sticker Sheet' in p['n']];drop+=lib
fix('prada-saffiano-leather-bolo-tie','acc/tie');fix('gucci-women-s-gucci-wave-wedge-sneaker','shoes/sneakers');fix('prada-satin-mini-bucket-bag','bag/bucket')
fix('canali-canali-nuvola-sneakers-derby-in-deerskin-and-sheepski','shoes/sneakers')
for i in ('santoni-men-s-brown-leather-double-buckle-loafer','santoni-men-s-blue-alligator-leather-double-buckle-loafer','santoni-men-s-polished-black-leather-double-buckle-loafer'):fix(i,'shoes/loafer')
fix('lemaire-mini-camera-bag','bag/camera')
for i,(kd,k) in {'judith-leiber-perfume-bottle-flame':('home/vase',None),'judith-leiber-perfume-bottle-sweet-romance':('home/vase',None),'daum-or-d-abeille-flacon-a-parfum':('home/vase','도르 아베이 퍼퓸 보틀'),'daum-camelia-flacon-a-parfum-violet':('home/vase','카멜리아 퍼퓸 보틀 바이올렛'),'caron-la-danseuse-flacon-a-parfum-en-etain':('home/vase','라 당쇠즈 주석 퍼퓸 보틀'),'acqua-di-parma-abbracciami-candle-holder':('home/tableware',None),'acqua-di-parma-due-pezzi-leather-travel-case-ostrich':('acc/travelacc',None),'acqua-di-parma-passepartout-12-ml-holder-calfskin-tan':('acc/travelacc',None),'acqua-di-parma-passepartout-passepartout-12-ml-holder-ostr':('acc/travelacc',None),'kilian-candle-stand':('home/tableware',None),'diptyque-diffuseur-de-parfum-d-interieur-flacon-en-verre':('beauty/homescent','인테리어 디퓨저 글라스 보틀')}.items():fix(i,kd,k)
for i in('lobjet-pagoda-napkin-jewels-set-of-2','lobjet-coral-napkin-jewels-set-of-4','lobjet-pave-band-napkin-jewels-set-of-4'):fix(i,'home/tableware',re.sub('냅킨 주얼스 (\\d)개 세트 링',r'냅킨 링 \1개 세트',A[i]['k']))
fix('begg-the-perfect-pair','acc/scarf','퍼펙트 페어 스카프 & 장갑 세트')
T="""chloe-perfume-case-in-shiny-leather|acc/travelacc|
louis-vuitton-epi-lighter-gold-brass||에피 골드 라이터
frederic-malle-signature-travel-case|acc/travelacc|
acqua-di-parma-due-pezzi-leather-travel-case|acc/travelacc|
fendi-blouson|clothing/leatherjk|레더 블루종
asprey-ship-s-wheel-magnifier-in-sterling-silver||스털링 실버 쉽스 휠 확대경
assouline-archival-magnifying-glass||아카이벌 확대경
assouline-obsessions-notebook|acc/agenda|옵세션 노트
assouline-scandals-notebook|acc/agenda|스캔들 노트
assouline-travel-from-home-notebook-ibiza-bohemia|acc/agenda|트래블 프롬 홈 노트 이비자 보헤미아
assouline-travel-from-home-notebook-mykonos-muse|acc/agenda|트래블 프롬 홈 노트 미코노스 뮤즈
tiffany-paper-desk-designs|home/book|애술린 윈도우즈 앳 티파니 아트북
yohji-yamamoto-polyester-rubber-shoulder-suspender|acc/belt|폴리에스터 러버 숄더 서스펜더
anderson-sheppard-handmade-silk-braces|acc/belt|핸드메이드 실크 서스펜더
anderson-sheppard-cotton-elastic-braces|acc/belt|코튼 엘라스틱 서스펜더
henry-poole-black-moire-dress-braces|acc/belt|블랙 모아레 드레스 서스펜더
henry-poole-white-moire-dress-braces|acc/belt|화이트 모아레 드레스 서스펜더
christopher-john-rogers-wide-leg-culotte|clothing/pants|와이드 레그 퀼로트 팬츠
huntsman-copper||코퍼 하운즈투스 실크 파자마
huntsman-pink||핑크 하운즈투스 실크 파자마
sturia-dessous-de-bouteille-et-de-verre-en-cuir-d-esturgeo|home/tableware|철갑상어 가죽 보틀·글라스 코스터
geoffrey-parker-multi-games-table-3-luxury-games||멀티 게임 테이블
geoffrey-parker-gentlemans-dressing-cabinets|home/furniture|젠틀맨 드레싱 캐비닛
geoffrey-parker-decision-cube||디시전 큐브
geoffrey-parker-mid||그린 레더 백개먼 세트
roll-hill-sit-set||싯 세트 체어
roll-hill-grange||그레인지 벤치
roll-hill-taper||테이퍼 스툴
roll-hill-the-cain||케인 사이드 테이블
roll-hill-chamber||챔버 사이드 테이블
roll-hill-monroe||먼로 테이블
rapport-hyde-park-two-watch-zip-case|acc/travelacc|
connolly-black-small-pen-pot||블랙 스몰 펜 포트
elie-bleu-fruit||프루트 백개먼"""
for l in T.split('\n'):
    i,kind,k=l.split('|')
    if i in A:fix(i,kind or None,k or None)
    else:print('no id',i)
drop+=['golden-goose-men-s-lace-lock-with-clip-in-old-gold-color-w','moorer-shilly','kef-mu7-ear-cushions']
for i,p in A.items():
    if p['b'] in K and '구두 주걱' in p['k']:fix(i,'acc/travelacc')
T4="""christofle-x|x|
saint-louis-3-light|home/lighting|
barrie-robe-longue-en-cachemire-et-coton-a-rayures-dentell|clothing/knitdress|캐시미어 & 코튼 레이스 스트라이프 롱 니트 드레스
barrie-robe-longue-sans-manches-en-cachemire-et-coton|clothing/knitdress|캐시미어 & 코튼 슬리브리스 롱 니트 드레스
barrie-robe-longue-en-cachemire-a-detail-torsade|clothing/knitdress|케이블 디테일 캐시미어 롱 니트 드레스
carven-robe-lingerie-superposee-en-organza-de-soie|clothing/onepiece|실크 오간자 레이어드 란제리 드레스
carven-robe-dos-drape-en-double-satin|clothing/onepiece|더블 새틴 드레이프 백 드레스
carven-robe-a-buste-drape-en-grain-de-poudre|clothing/onepiece|그랑 드 뿌드르 드레이프 뷔스티에 드레스
turnbull-asser-multi-coloured-geometric-square-frame-on-na|acc/twilly|멀티 컬러 지오메트릭 네이비 실크 포켓 스퀘어
turnbull-asser-chequered-navy-on-red-frame-pocket-square-i|acc/twilly|체크 네이비 온 레드 실크 포켓 스퀘어
turnbull-asser-chequered-navy-on-navy-frame-pocket-square|acc/twilly|체크 네이비 온 네이비 실크 포켓 스퀘어
turnbull-asser-blue-bonnet-dots-and-floral-tile-double-sid|acc/twilly|블루 보닛 도트 & 플로럴 양면 실크 포켓 스퀘어
judith-leiber-perry-gradient-caviar-obsidian|bag/evening|페리 그라디언트 캐비어 클러치 옵시디언
judith-leiber-gemma-gradient-caviar-obsidian|bag/evening|젬마 그라디언트 캐비어 클러치 옵시디언
judith-leiber-soap-dish-fullbead-silver|home/tray|풀비드 솝 디쉬 실버
lobjet-linen-sateen-leopard-runner|home/tableware|리넨 새틴 레오파드 테이블 러너
lobjet-haas-joshua-tree-table-runner|home/tableware|하스 조슈아 트리 테이블 러너
foundrae-true-love-2|jewelry/charm|트루 러브 하트 비트 참 옐로 골드
foundrae-personalized-2|jewelry/charm|퍼스널라이즈드 하트 비트 참 레드
elie-bleu-portefeuille-multiple-basilica-de-santiago-colle||바실리카 산티아고 멀티플 지갑, 카사 쿠바나 컬렉션
elie-bleu-chevre-de-feu-grand-briquet-de-table-en-cuir||불의 염소 가죽 테이블 라이터 라지
elie-bleu-cheval-de-feu-grand-briquet-de-table-en-cuir||불의 말 가죽 테이블 라이터 라지
elie-bleu-grand-briquet-de-table-palacio-de-la-revolucion||팔라시오 데 라 레볼루시온 테이블 라이터 라지"""
for l in T4.split('\n'):
    i,kind,k=l.split('|')
    if i in A:fix(i,kind or None,k or None)
for i,p in A.items():
    b,L=p['b'],p['n'].lower()
    if b=='lorenzi-milano' and 'secchiello porta bottiglia' in L:fix(i,'home/tableware')
    if b=='d-porthault' and 'picnic basket' in L:fix(i,'home/tableware')
    if b=='d-porthault' and 'kimono' in L and p['s']=='shorts':fix(i,'clothing/lounge',p['k'] if '로브' in p['k'] else p['k']+' 로브')
    if b=='rahul-mishra' and 'lehenga' in L and p['s']=='lounge':fix(i,'clothing/suit')
    if b=='malo' and 'collo alto' in L:fix(i,'clothing/turtleneck','오리진스 스키 터틀넥' if 'ski' in L else None)
    if b=='scatola-del-tempo' and p['n']=='Travelacc':drop.append(i)
drop+=['aubercy-sonio-ii-plateau-noir-archives','perfumer-h-alphabet-transfer-sheet','perfumer-h-salt-50ml-tester']
for i,p in A.items():
    b,n,k=p['b'],p['n'],p['k'];L=n.lower();q=p['c']+'/'+p['s']
    if b not in K or not p.get('fx'):continue
    if b=='vertu' and p['c']=='home':fix(i,'acc/tech',k+' 폰')
    if b in('apparatus','kelly-wearstler') and p['c']=='jewelry':fix(i,'home/lighting',re.sub(' 네크리스$','',k)+(' 조명' if '조명' not in k else ''))
    if b=='saint-louis' and p['c']=='jewelry':fix(i,'home/lighting',re.sub(' 네크리스$','',k)+('' if k.endswith('라이트') else ' 조명'))
    if b in('la-bouche-rouge','victoria-beckham-beauty') and 'eyebrow pencil' in L:fix(i,'beauty/eyecheek')
    if b=='waterford' and p['c']=='jewelry' or b=='lobmeyr' and p['c']=='jewelry':fix(i,'home/tableware' if b=='lobmeyr' else 'home/vase' if 'frame' in L else 'home/tray')
    if b=='royal-crown-derby' and p['c']=='shoes':fix(i,'home/tableware')
    if b=='mz-skin' and 'eye mask' in L:fix(i,'beauty/skincare')
    if b in('diptyque','caron') and p['c']=='home':
        k2=k.replace('포토 홀더','포토포르').replace('플랫폼 오발레','오벌 플레이트').replace('푸르 캔들 모델 클래식','클래식 캔들용').replace('푸르 캔들 모델 클','클래식 캔들용').replace('푸르 캔들','캔들용').replace('불 네주','스노우볼').replace('비드 포슈','비드 포쉬').replace('그랑 모델','라지').replace('모델 클래식','클래식')
        if k2!=k:fix(i,None,k2)
P=collections.OrderedDict((i,q) for i,q in P.items() if q and i not in drop and set(q)-{'z'})
KIND=json.load(open('.work/subcat.json'))
for i,q in P.items():
    c=q.get('c',A[i]['c']);s=q.get('s',A[i]['s'])
    if s not in KIND[c]:print('BAD',i,c,s)
    if not A[i].get('z') and 'z' in q:pass
IC={json.loads(l)['id'] for l in open('tools/data/catalog/ic.products.jsonl')}
for i in('foundrae-true-love-2',):P[i]['spec']=None;P[i]['mt']=[]
open('tools/data/catalog/zzkind.patches.jsonl','w').write('\n'.join(json.dumps({'id':i,'patch':q},ensure_ascii=False) for i,q in P.items())+'\n')
lv=json.load(open('tools/data/catalog/level.json'));[lv['items'].setdefault(i,'not an item of the app, or its kind cannot be told') for i in sorted(set(drop))];json.dump(lv,open('tools/data/catalog/level.json','w'),ensure_ascii=False,indent=0)
print(len(P),'patches',len(set(drop)),'left out','; for the new file',sum(1 for i in P if i in IC))
