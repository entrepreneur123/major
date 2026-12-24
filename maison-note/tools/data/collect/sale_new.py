# Reduced items of the houses' Korean sale pages that the catalogue does not have yet -> tools/data/catalog/zsale.products.jsonl
# and their pictures -> .work/sale/pics.json (sale_pics.py measures them).
#   python3 -I tools/data/collect/sale_new.py        after sale_pick.py (it writes .work/sale/new.json)
# Facts only, all from the list page: name, kind, wearer, colour, list price. Items that do not fit the app (children's,
# home, underwear sets, Weekend and Sportmax, which are labels of their own) and names we cannot place are left out.
import json, re, sys, collections, pathlib
HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE / 'famous'), str(HERE)]
from ksub import ksub, CATOF
from lat import hangul, MISS  # needs .work/dic and .work/lux/sk_words.tsv (README.md)
CATOF['wedge'] = CATOF['slingback'] = CATOF['flats'] = CATOF['derby'] = 'shoes'
OUT = pathlib.Path('tools/data/catalog/zsale.products.jsonl')
N = json.load(open('.work/sale/new.json')); L = json.load(open('.work/items.json'))
old = [json.loads(l) for l in open(OUT)] if OUT.exists() else []
mine = {p['id'] for p in old}; have = {re.sub(r'[?#].*', '', p.get('src') or '') for p in L if p['id'] not in mine}; ids = {p['id'] for p in L if p['id'] not in mine}
names = collections.defaultdict(set)
for p in L:
    if p['id'] not in mine: names[p['b']].add(p['k'])
EN = dict(tee='T-shirt', blouson='Blouson', muffler='Scarf', hoodie='Hoodie', scarf='Silk scarf', shirt='Shirt', onepiece='Dress', trench='Trench coat', polo='Polo shirt', keyring='Key ring', cardholder='Card holder', swim='Swimwear', wallet='Wallet', cap='Cap', sneakers='Sneakers', sunglasses='Sunglasses', pants='Trousers', tie='Tie', knit='Sweater', cardigan='Cardigan', blazer='Jacket', beltbag='Belt bag', down='Down jacket', boston='Boston bag', shoulder='Shoulder bag', tote='Tote bag', hat='Hat', top='Top', lounge='Loungewear', track='Track pants', coat='Coat', cape='Cape', sandals='Sandals', shorts='Shorts', socks='Socks', shearling='Shearling jacket', loafer='Loafers', crossbody='Crossbody bag', skirt='Skirt', clutch='Clutch', backpack='Backpack', belt='Belt', vest='Vest', pumps='Pumps', bucket='Bucket bag', gloves='Gloves', tophandle='Top handle bag', pouch='Pouch', denim='Jeans', boots='Boots', blouse='Blouse', hoop='Hoop earrings', overshirt='Overshirt', sweat='Sweatshirt', stud='Stud earrings', earring='Earrings', flats='Ballet flats', derby='Lace-up shoes', bracelet='Bracelet', ring='Ring', clog='Clogs', denimjk='Denim jacket', necklace='Necklace', beanie='Beanie', leatherjk='Leather jacket', jumpsuit='Jumpsuit', ankle='Ankle boots', mule='Mules', cuff='Cufflinks', combat='Combat boots', slide='Slides', brooch='Brooch', duffle='Duffle bag', bangle='Bangle', tech='Phone case', charm='Charm', hair='Hair accessory', briefcase='Briefcase', otherwatch='Watch', basket='Basket bag', mini='Mini bag', slingback='Slingback pumps', driving='Driving shoes', suit='Suit', turtleneck='Turtleneck', knitdress='Knit dress', tweed='Tweed jacket', evening='Evening bag', hobo='Hobo bag', gown='Evening gown', western='Western boots', glasses='Glasses', camera='Camera bag', maryjane='Mary Janes', parka='Parka', leatherpt='Leather trousers', kitten='Kitten heels', wedge='Platform shoes', boat='Boat shoes', espadrille='Espadrilles', monk='Monk straps', twilly='Neck scarf', chain='Chain bag', woc='Wallet on chain', runner='Running sneakers', slimsneaker='Slim sneakers', otk='Over-the-knee boots', rainboots='Rain boots', saddle='Saddle bag', messenger='Messenger bag', pearl='Pearl jewellery', longneck='Long necklace', umbrella='Umbrella', travelacc='Travel accessory', travel='Suitcase', baguette='Baguette bag', signet='Signet ring', band='Band ring')
# the shelf a list page stands for, in the words ksub knows
SHELF = {'t-shirts': '티셔츠', 'sweatshirts': '스웨트셔츠', 'shoes': '슈즈', 'hats': '모자', 'jeans': '데님 팬츠', 'outerwear': '의류', 'shirts': '셔츠', 'blouses': '블라우스', 'dresses': '드레스', 'knitwear': '니트웨어', 'trousers': '팬츠', 'shorts': '쇼츠', 'scarves': '스카프', 'bags': '가방', 'suit-jackets': '재킷', 'slg': '가죽 소품', 'skirts': '스커트', 'accessories': '액세서리',
         'public-ready-to-wear': '의류', 'public-shoes': '슈즈', 'public-accessories': '액세서리', 'woman-sale-shoes': '슈즈', 'man-sale-shoes': '슈즈', 'woman-sale-ready-to-wear': '의류', 'man-sale-ready-to-wear': '의류',
         'womens-coat': '코트', 'womens-knitwear-sweaters': '니트웨어', 'womens-scarves-and-neck-scarves': '스카프', 'womens-jackets-and-blazers': '재킷', 'womens-trousers-and-jeans': '팬츠', 'womens-blouses-and-shirts': '셔츠', 'womens-down-jackets-and-padded-jackets': '다운 재킷', 'womens-dresses': '드레스', 'womens-bags': '가방', 'womens-tops-and-t-shirts': '티셔츠', 'womens-shoes': '슈즈', 'capes': '케이프', 'womens-hats': '모자', 'womens-belts': '벨트', 'womens-bijoux-and-jewellery': '주얼리', 'trench': '트렌치 코트', 'womens-gloves': '장갑', 'coats-and-jackets': '의류', 'clothing': '의류', 'bags-and-shoes': '',
         '레디-투-웨어': '의류', '핸드백': '가방', '가방': '가방', '슈즈': '슈즈', '셔츠-탑': '의류', '드레스-스커트': '의류', '코트-재킷': '의류', '팬츠': '팬츠', '백': '가방', '의류': '의류', '패션-주얼리': '주얼리', '비치웨어-및-언더웨어': '의류', '신발-및-가방': '', '액세서리': '액세서리'}
VERSACE = [('watches', 'otherwatch'), ('swimwear', 'swim'), ('sunglasses', 'sunglasses'), ('optical', 'glasses'), ('hair accessories', 'hair'), ('keychains', 'keyring'), ('cufflinks', 'cuff'), ('silks and scarves', ''), ('sneakers', 'sneakers'), ('belts', 'belt'), ('hats', ''), (':rings', 'ring'), ('necklaces', 'necklace'), ('bracelets', ''), ('earrings', ''), ('jeans', 'denim'), ('pouches', 'pouch'), ('coin purses', 'wallet')]
CM = [('로즈 골드', 'rosegold'), ('핑크 골드', 'rosegold'), ('골드', 'gold'), ('gold', 'gold'), ('실버', 'silver'), ('silver', 'silver'), ('투명', 'clear'), ('라이트 블루', 'sky'), ('light blue', 'sky'), ('스카이', 'sky'), ('sky', 'sky'), ('네이비', 'navy'), ('navy', 'navy'), ('다크 블루', 'navy'), ('midnight', 'navy'), ('에크루', 'white'), ('ecru', 'white'), ('화이트', 'white'), ('white', 'white'), ('아이보리', 'white'), ('ivory', 'white'), ('크림', 'white'), ('cream', 'white'), ('버건디', 'burgundy'), ('burgundy', 'burgundy'), ('보르도', 'burgundy'), ('bordeaux', 'burgundy'), ('터콰이즈', 'sky'), ('turquoise', 'sky'), ('블루', 'blue'), ('blue', 'blue'), ('레드', 'red'), (' red', 'red'), ('코랄', 'orange'), ('오렌지', 'orange'), ('orange', 'orange'), ('rust', 'orange'), ('푸시아', 'pink'), ('푸크시아', 'pink'), ('핑크', 'pink'), ('pink', 'pink'), ('fuchsia', 'pink'), ('퍼플', 'purple'), ('라일락', 'purple'), ('lilac', 'purple'), ('purple', 'purple'), ('violet', 'purple'), ('바이올렛', 'purple'), ('카키', 'khaki'), ('kaki', 'khaki'), ('khaki', 'khaki'), ('올리브', 'khaki'), ('olive', 'khaki'), ('그린', 'green'), ('green', 'green'), ('브라운', 'brown'), ('brown', 'brown'), ('bown', 'brown'), ('tobacco', 'brown'), ('chocolate', 'brown'), ('초콜릿', 'brown'), ('코냑', 'brown'), ('cognac', 'brown'), ('카멜', 'beige'), ('camel', 'beige'), ('베이지', 'beige'), ('beige', 'beige'), ('sand', 'beige'), ('샌드', 'beige'), ('누드', 'beige'), ('옐로', 'yellow'), ('yellow', 'yellow'), ('그레이', 'grey'), ('grey', 'grey'), ('gray', 'grey'), ('차콜', 'grey'), ('안트라사이트', 'grey'), ('블랙', 'black'), ('black', 'black'), ('멀티', 'multi'), ('multi', 'multi')]
MM = [('시어링', 'shearlingm'), ('스웨이드', 'suede'), ('페이턴트', 'patent'), ('카프스킨', 'calf'), ('카프 레더', 'calf'), ('송아지', 'calf'), ('램스킨', 'lambskin'), ('나파', 'lambskin'), ('양가죽', 'lambskin'), ('키드스킨', 'leather'), ('그레인 가죽', 'grained'), ('레더', 'leather'), ('가죽', 'leather'), ('캐시미어', 'cashmere'), ('트위드', 'tweedm'), ('알파카', 'alpaca'), ('모헤어', 'alpaca'), ('데님', 'denimm'), ('코튼', 'cotton'), ('리넨|린넨', 'cotton'), ('실크', 'silk'), ('벨벳', 'velvet'), ('레이스(?!업)', 'lace'), ('나일론', 'nylon'), ('라피아', 'raffia'), ('저지', 'jersey'), ('비스코스', 'jersey')]
FAKE = re.compile(r'인조|비건|페이크|에코|대체|효과|프린트 가죽|얼터')
WORD = [('알파카 코트', 'coat'), ('캡모자', 'cap'), ('오버 더 니 부츠|사이 하이 부츠', 'otk'), ('슬링백 펌프스', 'slingback'), ('플랫슈즈', 'flats'), ('플랫폼', 'wedge'), ('레이스업 가죽 슈즈', 'derby'), ('트윌 리본', 'twilly'), ('블루머', 'shorts'), ('니트 바디$', 'top'), ('커버업', 'swim')]  # what ksub leaves open
uq = lambda l: list(dict.fromkeys(l))
def cols(t):
    r = []
    for z in re.split(r'[,&/]| 및 |\+', (' ' + t).lower()):
        for k, v in CM:
            if k in z: r.append(v); break
    return uq(r)
def mats(b, t):
    t = re.sub('데님 (블루|느낌)', '', t); r = [v for k, v in MM if re.search(k, t)]
    if re.search(r'(^|\s)(버진 ?)?울(\s|$)', t): r.append('wool')
    leather = {'suede', 'patent', 'calf', 'lambskin', 'leather', 'grained', 'shearlingm'}
    if b == 'stella-mccartney' or FAKE.search(t): r = [x for x in r if x not in leather]  # this house uses no leather or fur
    if len(leather & set(r)) > 1: r = [x for x in r if x != 'leather']
    return uq(r)[:3]
def name(b, k):
    k = re.sub(r'\s+', ' ', re.sub(r'\(.*?\)|\[.*?\]|버전$', '', k)).strip(' .,-')
    if b == 'valentino': k = re.sub(r'^발렌티노 (가라바니 )?(?=\S{2})', '', k)
    h = hangul(k, b)  # a slogan or a model name we have no Korean word for stays as the house writes it
    k = k if re.search('[A-Za-zÀ-ÿ]{4,}', h) else h
    return re.sub(r'(\d) ?mm\b', r'\1mm', k.replace('자켓', '재킷'), flags=re.I)
why = collections.Counter(); O = []; PICS = {}; seen = set()
for r in N:
    b = r['b']; k = name(b, r['k']); last = [x.rstrip('/').rsplit('/', 1)[-1] for x in r['in']]; kind = r.get('kind', '')
    def no(w): why[f'{b}: {w}'] += 1
    if re.sub(r'[?#].*', '', r['u']) in have: no('already here'); continue
    if r.get('line') in ('WEEKEND MAX MARA', 'SPORTMAX'): no('a label of its own'); continue
    if b == 'versace' and (kind.startswith('home') or 'boxers' in kind or 'briefs' in kind) or '홈-할인' in ' '.join(r['in']) and not kind.startswith(('women', 'men')): no('home or underwear'); continue
    if re.search(r'(?i)키즈|아동|유아|베이비|kids|향수|퍼퓸|머그|타월|쿠션|양초', k): no('not for this app'); continue
    if b == 'valentino': bc = [kind] if kind and 'SHELF' not in kind else [SHELF.get(x, '') for x in last]
    else: bc = [SHELF.get(x, '') for x in last]
    s = 'brooch' if 'rooch' in (r.get('n') or '') else next((v for a, v in VERSACE if b == 'versace' and a in kind), '') or next((v for a, v in WORD if re.search(a, k)), '') or ksub(k, [x for x in bc if x])
    if not s or s not in EN: no('kind not clear'); print('  ?', b, k, bc, kind, s); continue
    c = CATOF[s]
    if c not in ('bag', 'clothing', 'shoes', 'acc', 'jewelry', 'watch'): no('not for this app'); continue
    path = ' '.join(r['in']); w = bool(re.search(r'여성|women|woman|womens|public-', path) or b in ('chloe', 'max-mara', 'stella-mccartney') or kind.startswith('women') or r.get('g') == '여성'); m = bool(re.search(r'남성|/men/|/man/|man-sale', path.replace('woman', 'w')) or kind.startswith('men') or r.get('g') == '남성')
    if kind.startswith(('women', 'men')): w, m = kind.startswith('women'), kind.startswith('men')
    g = ['U'] if w and m else ['W'] if w else ['M'] if m else None
    if not g: no('wearer not clear'); continue
    if not (2 <= len(k) <= 60) or not re.search('[가-힣]', k): no('name'); print('  name', b, k); continue
    code = re.sub(r'[^a-z0-9]+', '-', r['code'].lower()).strip('-'); en = EN[s]
    i = f"{b}-{re.sub(r'[^a-z0-9]+', '-', en.lower())}-{code}"
    if i in ids or i in seen: no('id twice'); continue
    seen.add(i); color = '' if r.get('color', '').startswith('rgb') else r.get('color', '')
    n = re.sub(r'\s+', ' ', r.get('n') or '').strip(); n = ' '.join(x if x.isupper() and len(x) > 1 else x[:1].upper() + x[1:] for x in n.split(' ')) if n and len(n) < 66 and not re.search('[가-힣]', n) else en
    p = dict(id=i, b=b, n=f'{n} {r["code"]}'[:90], k=k, c=c, s=s, g=g, fx=1, p=r['was'], pAt=r['at'].replace('-', '.') + ' 확인', pSrc='브랜드 공식 한국 사이트 가격')
    cl = cols(color) or cols(k)
    if cl: p['cl'] = cl[:6]
    mt = mats(b, k)
    if mt: p['mt'] = mt
    p['src'] = re.sub(r'[?#].*', '', r['u'])
    O.append(p); PICS[i] = r['im']
# the same name in another colour: the colour behind the name, else the number tells them apart
cnt = collections.Counter((p['b'], p['k']) for p in O)
KO = dict(black='블랙', white='화이트', beige='베이지', brown='브라운', grey='그레이', navy='네이비', blue='블루', sky='스카이블루', red='레드', burgundy='버건디', orange='오렌지', yellow='옐로', pink='핑크', purple='퍼플', green='그린', khaki='카키', gold='골드', rosegold='로즈골드', silver='실버', clear='투명', multi='멀티')
used = collections.defaultdict(set)
for p in O:
    if cnt[p['b'], p['k']] > 1 or p['k'] in names[p['b']]:
        base = p['k']; tag = '·'.join(KO[x] for x in p.get('cl', [])[:2]); k = f'{base} ({tag})' if tag and not cols(base) else base
        if k in used[p['b']] or k in names[p['b']]: k = f'{base} ({tag + ", " if tag and not cols(base) else ""}{p["n"].rsplit(" ", 1)[-1]})'
        p['k'] = k if len(k) <= 60 else base
    used[p['b']].add(p['k'])
OUT.write_text(''.join(json.dumps(p, ensure_ascii=False) + '\n' for p in O)); json.dump(PICS, open('.work/sale/pics.json', 'w'), ensure_ascii=False)
print('Latin words left:', dict(MISS.most_common(80)))
print(len(O), 'new items', collections.Counter(p['b'] for p in O), collections.Counter(p['c'] for p in O)); print(why)
