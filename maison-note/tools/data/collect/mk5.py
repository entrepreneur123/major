import json,re
R={'USD':1333.33,'EUR':1428.57,'GBP':1703.58,'CHF':1538.46,'CNY':199.96}
C={'USD':'미국','EUR':'유럽','GBP':'영국','CHF':'스위스','CNY':'중국'}
L='''maison-margiela-replica-by-the-fireplace 170 USD 100ml
maison-margiela-replica-lazy-sunday-morning 170 USD 100ml
margiela-tabi-boots 1550 USD
margiela-tabi-ballerina 1090 USD
margiela-tabi-mary-jane 1350 USD
margiela-replica-sneakers 880 USD
diptyque-do-son-hair-mist 85 USD
diptyque-set-of-5-edt 145 USD
diptyque-set-of-3-small-candles 111 GBP
tom-ford-tobacco-vanille-edp 300 USD 50ml
le-labo-santal-26-candle 92 USD
kilian-good-girl-gone-bad 185 USD 30ml
frederic-malle-carnal-flower 295 USD 50ml
frederic-malle-musc-ravageur 275 USD 50ml
saint-louis-tommy-purple-hock 490 EUR
saint-louis-bubbles-flute 325 EUR
saint-louis-folia-portable-lamp 970 EUR
saint-louis-folia-darkwood-lamp 2490 EUR
saint-louis-apollo-tea-set 960 EUR
saint-louis-matrice-vase 460 EUR
maxmara-101801 4490 USD
trudon-figuerie-candle 140 USD
moncler-maya 1995 USD
edward-green-dover 2090 USD
edward-green-chelsea 1750 USD
edward-green-piccadilly 1750 USD
edward-green-galway 2175 USD
oliver-peoples-gregory-peck-optical 414 USD
oliver-peoples-gregory-peck-sun 516 USD
oliver-peoples-cary-grant-sun 514 USD
oliver-peoples-finley-esq 414 USD
oliver-peoples-sheldrake 454 USD
manolo-blahnik-campari-105 1025 USD
manolo-blahnik-carolyne 995 USD
manolo-blahnik-hangisi-105 1450 USD
manolo-blahnik-maysale 950 USD
jimmy-choo-romy-85 875 USD
jimmy-choo-bing-100 1250 USD
churchs-shannon 1390 USD
churchs-grafton 1450 USD
zegna-il-conte-oasi-cashmere-jacket 4350 CHF
bottega-knot-earrings 600 USD
royal-copenhagen-half-lace 215 USD
frederique-constant-heart-beat-moonphase 3195 USD
tag-heuer-monaco-gulf-2025 9900 CHF
tag-heuer-carrera-tourbillon-42 38250 CHF
visvim-skagway-hi-g-patten 1470 USD
visvim-social-sculpture-shirt-dmgd 1000 USD
visvim-two-ii-boots-folk 2290 USD
visvim-kayenta-shoulder-bag-m 729 USD
proenza-small-bowler-madder 2290 USD
proenza-raffia-bucket-plum 850 USD
proenza-ps1-medium 2190 USD
proenza-ps1-tiny 1790 USD
proenza-large-ruched-tote 1095 USD
proenza-marlene-pant 790 USD
proenza-sandra-turtleneck 1490 USD
proenza-slash-loafer 890 USD
proenza-bronco-boots 1295 USD
altuzarra-origami-baguette-satin 695 USD
altuzarra-fenice-jacket 1895 USD
altuzarra-delani-dress 1495 USD
altuzarra-fowler-sweater 895 USD
altuzarra-origami-bag-mini 895 USD
altuzarra-cubetto 995 USD
altuzarra-knot-basket-large 995 USD
altuzarra-maverick-belt 595 USD
amouage-guidance-hand-cream 64 USD
jpg-conic-bra 1040 USD
jpg-mariniere-top 490 USD
jpg-painted-garment-long-dress 800 USD
christofle-uni-japanese-chopsticks 135 USD
christofle-graffiti-tray 330 USD
christofle-oh-de-round-tray 600 USD
christofle-uni-pencil-cup 445 USD
christofle-mood-24 2450 USD
christofle-malmaison-24 3930 USD
christofle-mood-party-tray 1560 USD
lalique-wingen-tumbler 340 USD
parmigiani-tonda-pf-micro-rotor 24200 CHF
parmigiani-toric-petite-seconde 56500 CHF
parmigiani-tonda-pf-gmt-rattrapante 91000 CHF
harry-winston-emerald-33 29900 USD
harry-winston-premier-precious-peacock 64000 USD
harry-winston-ocean-biretrograde 100600 USD
harry-winston-sapphire-tennis-bracelet 50500 USD
tudor-black-bay-58-gmt 5525 USD
montblanc-meisterstuck-legrand-rollerball 660 EUR
meissen-blue-onion-mug 233 USD
fornasetti-tema-variazioni-plate 185 USD
aquazzura-bow-tie-pumps 980 USD
jlc-reverso-tribute-duoface 15600 USD
mbandf-lm101-evo 62000 CHF
montblanc-iced-sea-38 4500 USD'''
KR='''piaget-sixtie 62000000
piaget-altiplano-origin-38 42000000
tamburins-perfume-sunshine 165000 50ml
tamburins-perfume-balm-chamo 46500
marli-cleo-slim-ring 4377000
marli-cleo-huggie-earrings 3556400
burberry-x 0'''
# Loewe: the price of the item page itself (one Product on each page)
for l in open('.work/shop2.txt'):
    if l.startswith('loewe-'):
        i=l.split(' | ')[0];m=re.search(r"js \['([\d.]+)'\]",l);assert m,(i,l);L+=f'\n{i} {m[1]} USD'+(' 50ml' if i.endswith('-edp') else '')
f='tools/data/catalog/zzprice5.patches.jsonl';old=[json.loads(x) for x in open(f)];have={x['id'] for x in old};new=[]
for l in L.split('\n'):
    a=l.split();v=float(a[1]);v=int(v) if v==int(v) else v
    if a[0] in have:continue
    p={'np':None,'p':round(v*R[a[2]]),'fp':[v,a[2]],'pAt':'2026.12 확인','pSrc':f"브랜드 공식 온라인 스토어의 {C[a[2]]} 가격"}
    if len(a)>3:p['pz']=a[3]
    new.append({'id':a[0],'patch':p})
for l in KR.split('\n'):
    a=l.split()
    if a[1]=='0' or a[0] in have:continue
    p={'np':None,'fp':None,'p':int(a[1]),'pAt':'2026.12 확인','pSrc':'브랜드 공식 한국 사이트 가격' if a[0].startswith('piaget') else '브랜드 공식 온라인 스토어의 한국 가격'}
    if len(a)>2:p['pz']=a[2]
    new.append({'id':a[0],'patch':p})
json.dump(new,open('.work/new5.json','w'),ensure_ascii=False)
open(f,'w').write(''.join(json.dumps(x,ensure_ascii=False)+'\n' for x in old+new));print(len(old),len(new))
