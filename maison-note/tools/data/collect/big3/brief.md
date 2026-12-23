# Korean product names for a luxury-goods information app

Input: `in<N>.tsv` (tab separated). Lines starting with `##` name the brand; `#example` lines show names already used in the app for that brand (official English name, Korean name, kind): follow their spelling of line names.
Other lines: `number, official English name, automatic Korean name, kind, wearer (W/M/U), material / size, colours`.

Write `out<N>.tsv` (same folder), one line for EVERY number, in the same order, tab separated:
`number <tab> Korean name <tab> kind <tab> wearer`

## Korean name
- What a Korean department-store site would call the item: line/model name + material or stone + shape + product word, in natural Korean order. 8 to 44 characters. No brand name in front (exception: when the brand name is part of the line, e.g. "Piaget Rose" = 피아제 로즈).
- Transliterate the way the houses' Korean sites do: necklace 네크리스, bracelet 브레이슬릿, earrings 이어링, ring 링, pendant 펜던트, mother-of-pearl 자개, pavé 파베, bag 백, tote 토트백, wallet 월릿, card holder 카드 홀더, loafer 로퍼, sneakers 스니커즈, coat 코트, dress 드레스, trousers 팬츠, cardigan 카디건, sweater 스웨터, shirt 셔츠, scarf 스카프, fork 포크, plate 접시, bowl 볼, cup and saucer 잔과 받침 or 컵 & 소서 (follow examples), vase 화병, figurine 피규린, chair 체어, sofa 소파, lamp 램프, candle 캔들.
- Fix what the machine got wrong: wrong order ("다이아몬드 & 화이트 골드 링 인피니티" -> "인피니티 화이트 골드 다이아몬드 링"), words left in English that have a normal Korean spelling, dropped words (de, by), doubled words, mistranslated homonyms, inches/oz kept as bare numbers (drop inches and oz; keep cm, mm, ml, 인용/개 세트), odd leftovers in brackets.
- Keep model codes and numbers that belong to the name (e.g. 296C, BL9, 3101, XS, SM).
- Never add a fact that is not in the English name / material / colour columns. Do not write marketing words, rarity or investment talk.
- Two items of a brand should not get the same Korean name when their English names differ: keep the word that differs (size, stone, metal, colour, pattern).
- Straight Korean; allowed characters: Hangul, Latin letters, digits, space, & ( ) - / . , : ' + ~ ° No quotes, no ™®.

## Kind (correct it only when wrong; otherwise repeat it)
bag: tophandle tote boston basket clutch evening shoulder chain(chain bag) woc(wallet on chain, phone bag) hobo baguette crossbody camera saddle bucket mini messenger backpack beltbag briefcase duffle travel
clothing: coat trench cape blazer tweed leatherjk blouson denimjk overshirt down shearling parka vest ski knit(sweater) turtleneck cardigan shirt blouse tee polo sweat hoodie top pants denim skirt shorts leatherpt track onepiece(dress) knitdress gown(evening dress) suit jumpsuit swim lounge(pyjama, underwear, robe)
shoes: loafer flats maryjane derby(oxford, brogue, lace-up) monk driving boat pumps slingback mule kitten wedge(platform) sneakers runner slimsneaker slide sandals espadrille clog ankle(ankle, chelsea boots) boots otk combat western rainboots
jewelry: ring signet band(wedding band, plain band) engagement(solitaire, engagement ring) necklace(necklace, pendant) longneck(sautoir, long necklace) pearl(pearl jewellery) stud earring(drop and other earrings) hoop(hoops, ear cuffs) bracelet bangle(bangle, cuff) tennis brooch charm highjewel(tiara, high jewellery)
acc: scarf twilly muffler(wool/cashmere scarf, stole) belt hat cap beanie gloves socks hair sunglasses glasses tie(tie, bow tie) cuff(cufflinks, tie pin) wallet cardholder pouch keyring(key ring, bag charm) tech travelacc writing(pens) agenda(notebooks) lighter umbrella pet
beauty: perfume niche candle homescent discovery lip base eyecheek nail tool skincare sun bodycare bath haircare grooming
home: tableware(plates, bowls, serving) teaware(cups, mugs, pots) glassware cutlery blanket cushion(cushions, rugs) vase(vases, figurines, objects, clocks, candle holders, decorations) tray bedding(towels, robes, linen) furniture(also mirrors, racks) lighting audio game book(desk items too) kids kitchen(corkscrew, wine cooler, tea strainer, kettle, kitchen tools) cam instrument

## Wearer
W, M or U: change only when the English name clearly says otherwise (dress, skirt, pumps = W; tie, cufflinks = M). Home, pens, lighters = U.

## DROP
Write `DROP` as the Korean name when the line should not be in the app: spare parts, samples, care products, fabrics by the metre, services, gift cards, children's items, packaging, something whose English name is meaningless, or items carrying a real person's name used as an endorsement (artists and designers who made the piece are fine). Then put the reason as the kind.

Work by reading and writing the names yourself, batch by batch (about 60 lines at a time, appending to the file); do not write a script that translates word by word, do not use the web. When done, check with a short script that every number of the input has exactly one line in the output, and report only: count, number of DROPs, and any doubts (max 10 lines).

## This round
- food: kinds are chocolate, tea, caviar. Tea names keep their French name in Korean spelling + 티 (Thé à l'Opéra Tea = 테 아 로페라 티). 
- Watches: keep the reference code or model number (BR 03-92, 26331ST) as given.
- Glasses: "Kimber Sunglasses, Santiago Gradient" = 킴버 선글라스 산티아고 그라디언트; model names spelled as they sound; frame colour stays.
- Beauty: say what it is when the English name does not (cream 크림, serum 세럼, candle 캔들, eau de parfum 오 드 퍼퓸 only if stated); lip/base/eyecheek/tool/skincare/bodycare/haircare must fit the product (a brush = tool).
- Sheets, bathrobes = bedding; sideboard, mirror, table = furniture; glasses case = travelacc; bag charm or leather charm = keyring; fur collar = muffler; legging = pants; jogging suit = track.
- Crystal animals, flowers, sculptures = vase. Vases = vase. Candle holders = vase.
- `DROP` also: refills, sets of samples, spare parts, straps, shoe trees, card games, items named after a living celebrity, licensed cartoon characters.
