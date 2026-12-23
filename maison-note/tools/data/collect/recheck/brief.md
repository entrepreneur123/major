# Checking machine-made Korean product names (luxury-goods information app)

Input `in<N>.tsv`, tab separated: `number, official name (English, French, German or Italian), Korean name in the app, kind`. `## x` lines give the brand.
Read every line. Write `out<N>.tsv` with ONLY the lines that are wrong, tab separated: `number <tab> corrected Korean name <tab> kind`.

A line is wrong when
1. a word is mistranslated (puffer fish -> 패딩; French "platine" -> 턴테이블; "coupe-cigare" -> 쿠페; "Becher" -> 비커; "assiette creuse à aile" -> 플레이트 크뢰즈 엘; "pour bougie" -> 푸르 캔들; "light" weight/lamp mix-ups, "Double-boucle" -> 부클레);
2. a foreign-language description was only spelled by sound although it says what the thing is, its material, colour, size or motif (French "vert platine" = 그린 플래티넘, German "mit Goldrand" = 골드 림, Italian "in seta" = 실크): translate it. Names of lines and collections stay in sound (Rêves du Nil = 레브 뒤 닐, Bolero = 볼레로);
3. important words are missing (de/du/des dropped inside a line name: 레브 닐 -> 레브 뒤 닐; the product word itself), left as a stray letter ("D 캔들"), or the order is unnatural Korean;
4. a wrong product word was added at the end (a cigar cutter ending in 글라스, a plate ending in 글라스);
5. the kind is wrong (list below).
Do not touch lines that are merely a matter of taste; do not "improve" correct names. Usually 10-35 % of the lines need a correction.

Corrected name: what a Korean department-store site would write; 4-50 characters, line/model name + material/colour/motif + product word; no brand name in front; no quotes, no ™®; only Hangul, Latin letters, digits, space and & ( ) - / . , : ' + ~ °; never add a fact that is not in the official name; drop inches/oz, keep cm/mm/ml and numbers of pieces (6개 세트, 5피스).

Kinds (repeat the old one when it is right):
home: tableware(plates, bowls, serving dishes) teaware(cups, mugs, pots) glassware cutlery blanket cushion(cushions, rugs) vase(vases, figurines, objects, clocks, candle holders, frames, boxes) tray(trays, ashtrays) bedding(towels, robes, linen) furniture lighting audio game book(books, desk items) kids kitchen(kitchen and wine tools) cam instrument
bag: tophandle tote boston basket clutch evening shoulder chain woc hobo baguette crossbody camera saddle bucket mini messenger backpack beltbag briefcase duffle travel
clothing: coat trench cape blazer tweed leatherjk blouson denimjk overshirt down shearling parka vest ski knit turtleneck cardigan shirt blouse tee polo sweat hoodie top pants denim skirt shorts leatherpt track onepiece knitdress gown suit jumpsuit swim lounge
shoes: loafer flats maryjane derby monk driving boat pumps slingback mule kitten wedge sneakers runner slimsneaker slide sandals espadrille clog ankle boots otk combat western rainboots
jewelry: ring signet band engagement necklace longneck pearl stud earring hoop bracelet bangle tennis brooch charm highjewel
acc: scarf twilly muffler belt hat cap beanie gloves socks hair sunglasses glasses tie cuff wallet cardholder pouch keyring tech travelacc writing agenda lighter umbrella pet
beauty: perfume niche candle homescent discovery lip base eyecheek nail tool skincare sun bodycare bath haircare grooming

Work by reading, in batches of about 150 lines, appending to the output; no word-by-word script, no web. If a line should not be in such an app at all (spare part, sample, fabric, service), write `DROP` as the name and the reason as the kind. At the end check with a short script that every output line has 3 fields and a number of the input. Report only counts and doubts, at most 8 lines.

## For N = 7 and higher (English names mostly)
Be strict about what counts as wrong: real mistakes only (mistranslated or meaningless words; wrong order such as "블랙 오 드 퍼퓸 러브" for "Love in Black"; missing words that matter: material, size, "of/de/la" inside a line name, the product word; wrong product word; wrong kind; stray letters; inches/oz left as bare numbers; eyeglasses called 글라스 instead of 안경; "Foulard" = 스카프; clothing words like "vest", "jumper", "pumps" are fine as they are). Expect 10-20 %. Do not rewrite a name that is right only because another wording is nicer.
