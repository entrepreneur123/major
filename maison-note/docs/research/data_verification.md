# MAISON NOTE: catalogue data verification

Checked: 2026-12-21. Input: `web/js/data.js` (30 brands, 72 products). data.js was not modified.

## 요약 (Korean summary)

- 가격 72개 중 출처로 확인된 것은 16개이며, data.js 값과 일치한 것은 0개입니다. 확인된 16개는 모두 data.js 값과 다릅니다. 나머지 56개는 확인하지 못했습니다(UNVERIFIED). 이 값들은 사실처럼 표시하면 안 됩니다.
- 확인된 가격 중 5개는 공식 페이지를 직접 열지 못해(403/503) 검색엔진 발췌로만 확인했습니다. 시점이 불명확하므로 게시 전에 다시 확인해야 합니다.
- 브랜드 설립연도 30개는 모두 출처와 일치합니다. 출처끼리 다른 경우(미우미우 1992/1993, 더 로우 2005/2006 등)는 양쪽을 모두 적었습니다.
- 국가(`co`) 필드: 몽클레르(프랑스에서 설립, 현재 이탈리아 본사)와 롤렉스(런던에서 설립, 1919년부터 제네바)는 필드 정의에 따라 달라집니다. 정의를 정해야 합니다.
- 주요 이름 수정: 버버리 켄싱턴→**켄징턴**, 반클리프 페를리→**뻬를리**, 에르메스 피코탄 락→**피코탄 록**, 에블린 16→**에블린 16 아마존**, 로에베 Puzzle→**Puzzle Edge**, 더 로우 Margaux 15→**Soft Margaux 15**.
- 주요 사양 수정: 막스마라 테디베어 코트는 알파카 62%·울 26%·실크 12%, 샤넬 슬링백 기본형은 고트스킨, 티파니 하드웨어 스몰 링크 목걸이는 '그래듀에이티드' 아님, 디올 북 토트는 자카드가 아니라 자수.

## Summary counts

| Field | OK | CORRECTION | UNVERIFIED | Total |
|---|---:|---:|---:|---:|
| brand.y | 30 | 0 | 0 | 30 |
| brand.co | 30 | 0 | 0 | 30 |
| product.name | 41 | 5 | 26 | 72 |
| product.nameKo | 11 | 6 | 55 | 72 |
| product.price | 0 | 16 | 56 | 72 |
| product.spec (spot checks) | 25 | 4 | 3 | 32 |
| **All checks** | **137** | **31** | **140** | **308** |

Price corrections by evidence type: official page opened = 6, dated Korean news = 5, search-engine excerpt of an official page that could not be opened = 5.

### How to read the status

- **OK**: the data.js value matches the cited source.
- **CORRECTION**: the cited source shows a different value. The new value and its exact variant are given. For prices, `evidence` says how it was seen:
  - `official-page`: an official brand page I opened and read on the check date.
  - `news`: a dated Korean news article; the publication date is given.
  - `official-snippet`: only a search-engine excerpt of an official page, because the page returned 403/503. The snapshot date is unknown. Treat these as medium confidence and re-check before publishing.
- **UNVERIFIED**: no acceptable source was found, or the item was not checked. The data.js value must not be presented as fact.

A CORRECTION on a price means the data.js sample price is wrong for the stated variant. It does not mean the new figure is current forever: luxury houses changed Korean prices several times in 2026.

## Most important findings

1. **Prices**: every price that could be checked differs from data.js; 15 of 16 data.js prices are too low.
   - `chanel-classic-1112`: data.js ₩15,900,000 → ₩18,800,000 (Classic flap bag, medium (클래식 11.12 / 미디엄), as reported by news; news, published 2026-07-14).
   - `hermes-picotin-18`: data.js ₩5,300,000 → ₩5,450,000 ('피코탄' as named in the article; size and leather not stated; news, published 2026-01-05).
   - `hermes-evelyne-16`: data.js ₩3,200,000 → ₩3,410,000 (에블린 16 아마존 백; news, published 2026-01-05).
   - `delvaux-brillant-mm`: data.js ₩7,600,000 → ₩11,200,000 (브리앙 MM (material not stated); news, published 2026-01-05).
   - `burberry-kensington`: data.js ₩3,300,000 → ₩3,720,000 (Men's Mid-Length (also Short and Long) Kensington Heritage Trench Coat; official-page).
   - `moncler-maya`: data.js ₩2,900,000 → ₩2,790,000 (Maya Hooded Short Down Jacket (K20911A5360068950999); official-snippet).
   - `loro-summer-walk`: data.js ₩1,600,000 → ₩2,200,000 (Men's Summer Walk Loafer, suede, chocolate (FAQ7923_H026); official-snippet).
   - `prada-monolith-loafer`: data.js ₩1,600,000 → ₩1,760,000 (Women's Brushed leather Monolith loafers; official-snippet).
   - `cartier-love-bracelet`: data.js ₩11,300,000 → ₩12,700,000 (LOVE 브레이슬릿, 클래식 모델, yellow gold, B6067517 (pink gold B6067417 same price); official-page).
   - `cartier-juste-un-clou-bracelet`: data.js ₩10,900,000 → ₩13,700,000 (클래식 모델, yellow gold, B6048217 (pink gold same; white gold ₩14,700,000); official-page).
   - `cartier-trinity-ring`: data.js ₩2,600,000 → ₩3,700,000 (트리니티 링, 클래식 모델, three golds, CRB4234200; official-page).
   - `boucheron-quatre-classique`: data.js ₩5,600,000 → ₩6,990,000 (Quatre Classique ring, small; news, published 2026-10-13).
   - `cartier-tank-must`: data.js ₩4,300,000 → ₩6,350,000 (탱크 머스트 드 까르띠에 워치, Large, steel, quartz, leather strap, CRWSTA0108; official-page).
   - `cartier-santos-medium`: data.js ₩11,000,000 → ₩13,100,000 (산토스 드 까르띠에 워치, medium, steel, automatic (CRWSSA0029 / CRWSSA0107); official-page).
   - `rolex-datejust-36`: data.js ₩12,000,000 → ₩15,630,000 (126234-0061: White Rolesor (steel + white gold), fluted bezel, Jubilee, white dial; official-snippet).
   - `rolex-submariner-date`: data.js ₩14,500,000 → ₩18,340,000 (126610LN, Oystersteel, black dial, 41 mm; official-snippet).
2. **Korean names**: 켄싱턴→켄징턴 (Burberry), 페를리→뻬를리 (Van Cleef & Arpels), 피코탄 락→피코탄 록 (Hermès URL), 디올 북 토트→'Dior Book Tote 미디엄 백' (Dior keeps the Latin name), 러브→'LOVE' (Cartier keeps Latin LOVE).
3. **Product names**: Evelyne 16 → Evelyne 16 Amazone; Loewe Puzzle → Small Puzzle Edge; The Row Margaux 15 (soft calfskin) → Soft Margaux 15; Moncler Maya → Maya Hooded Short Down Jacket; Burberry Kensington needs a length (Short / Mid-Length / Long). BV 'Teen Jodie' was not found on the official site (now 'Small Jodie'?).
4. **Generic names that are not real product names** (cannot be priced or verified): Moncler 'Short Down Jacket', Brunello Cucinelli 'Cashmere Cardigan' and 'Linen Shirt', Khaite 'Cashmere Crewneck Sweater', The Row 'Wool Wide-Leg Trousers', Chanel 'Tweed Jacket'; also YSL 'Tuxedo Jacket' and Thom Browne '4-Bar Cardigan' are too broad.
5. **Specs**: Max Mara Teddy is 62% alpaca / 26% virgin wool / 12% silk (not '울 혼방'); Chanel slingback core version is goatskin, not lambskin; Tiffany HardWear Small Link is not 'graduated' (that is a different necklace); Dior Book Tote signature version is embroidery, not jacquard. Goyard Saint Louis 'reversible' is confirmed by Goyard.
6. **Country field (`co`)**: Moncler (`it`) was founded in France; Rolex (`ch`) was founded in London. Both are right only if `co` means current home. Decide the definition (or add an `hq` field).
7. **Size/variant must be stored with each price**: e.g. Cartier LOVE classic vs medium vs small differ by up to ₩4.4M; Tank Must small vs large vs XL; Rolex Datejust steel vs Rolesor.

## What could not be checked

- Official Korean sites that returned **403** to automated access (not circumvented): kr.louisvuitton.com, hermes.com/kr, dior.com/ko_kr, gucci.com/kr, chanel.com/kr, rolex.com/ko-kr (pages), vancleefarpels.com/kr/ko, bulgari.com/ko-kr, moncler.com/en-kr; news site inews24.com.
- **503**: montblanc.com (KR pages), kr.loropiana.com. **404**: boucheron.com/kr/.
- **tiffany.co.kr** could not be reached at all: this session's network policy blocks the host. Allowing it in the environment's network settings would let both Tiffany prices be checked.
- No 2025–26 Korean price was found for: Louis Vuitton (3), Dior (6), Gucci (4), Celine (3), Saint Laurent (2), Bottega Veneta (2), Loewe, Fendi, Prada (3 of 4), Miu Miu (2), The Row (2), Max Mara (2), Moncler women's jacket, Loro Piana sweater, Cucinelli (2), Thom Browne, Khaite, Chanel jacket and slingback, Margiela, Goyard (2), Hermès Oran / Carré / Twilly, Van Cleef & Arpels (3), Tiffany (2), Bulgari (2), Boucheron earrings, Montblanc (2), Burberry scarf.
- Chanel does not publish bag prices online; the Chanel figure comes from news.

## Incidental data issues (not in scope, not fixed)

- `BRANDS` Loewe alias list contains the typo `'로ewe'`.
- `BRANDS` maison-margiela alias list contains `'마르지엘라'` twice.
- Miu Miu `miumiu-wander-hobo`: name is the regular hobo but the spec says 미니 호보; a separate 'Hobo Mini-bag' exists.

## Brands

| Brand | Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|---|
| Hermès (`hermes`) | y (founded) | 1837 | Founded 1837 in Paris by Thierry Hermès (harness workshop). | <https://www.hermes.com/us/en/content/235056-six-generations-of-artisans/><br><https://en.wikipedia.org/wiki/Herm%C3%A8s> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://www.hermes.com/us/en/content/235056-six-generations-of-artisans/> | 2026-12-21 | OK |
| Chanel (`chanel`) | y (founded) | 1910 | Chanel dates the house to 1910 (Gabrielle Chanel's millinery boutique, 21 rue Cambon, Paris). | <https://www.chanel.com/au/about-chanel/the-house-of-chanel/1910/> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://www.chanel.com/au/about-chanel/the-house-of-chanel/1910/> | 2026-12-21 | OK |
| Louis Vuitton (`louis-vuitton`) | y (founded) | 1854 | Founded 1854 in Paris (trunk-maker workshop, rue Neuve-des-Capucines). | <https://us.louisvuitton.com/eng-us/magazine/articles/heritage><br><https://www.lvmh.com/houses/fashion-leather-goods/louis-vuitton/> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://us.louisvuitton.com/eng-us/magazine/articles/heritage> | 2026-12-21 | OK |
| Dior (`dior`) | y (founded) | 1946 | Founded 16 Dec 1946 in Paris; first show 12 Feb 1947 (some sources use 1947). | <https://www.lvmh.com/en/our-maisons/fashion-leather-good/christian-dior><br><https://www.dior.com/en_us/fashion/the-house-of-dreams> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://www.lvmh.com/en/our-maisons/fashion-leather-good/christian-dior> | 2026-12-21 | OK |
| Celine (`celine`) | y (founded) | 1945 | Founded 1945 in Paris by Céline Vipiana. | <https://en.wikipedia.org/wiki/Celine_(brand)> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://en.wikipedia.org/wiki/Celine_(brand)> | 2026-12-21 | OK |
| Saint Laurent (`saint-laurent`) | y (founded) | 1961 | Couture house founded 4 Dec 1961; first collection Jan 1962 (some sources give 1962). | <https://museeyslparis.com/en/biography/la-creation-de-la-maison-de-couture-yves-saint-laurent> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://museeyslparis.com/en/biography/la-creation-de-la-maison-de-couture-yves-saint-laurent> | 2026-12-21 | OK |
| Goyard (`goyard`) | y (founded) | 1853 | Goyard name dates from 1853 (François Goyard took over Maison Martin, itself founded 1792). Some sources cite 1792 as the house origin. | <https://en.wikipedia.org/wiki/Goyard><br><https://www.purseblog.com/goyard/goyard-handbags-history/> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://en.wikipedia.org/wiki/Goyard> | 2026-12-21 | OK |
| Cartier (`cartier`) | y (founded) | 1847 | Founded 1847 in Paris by Louis-François Cartier. | <https://timeline.cartier.com/en><br><https://en.wikipedia.org/wiki/Louis-Fran%C3%A7ois_Cartier> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://timeline.cartier.com/en> | 2026-12-21 | OK |
| Van Cleef & Arpels (`van-cleef`) | y (founded) | 1906 | Founded 1906 (first boutique, 22 Place Vendôme, Paris). | <https://vancleefarpels.com/en/the-maison/timeline/origins.html> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://vancleefarpels.com/en/the-maison/timeline/origins.html> | 2026-12-21 | OK |
| Boucheron (`boucheron`) | y (founded) | 1858 | Founded 1858 by Frédéric Boucheron, Paris (Palais Royal). | <https://www.boucheron.com/us/our-maison/the-family-spirit/frederic-boucheron> | 2026-12-21 | OK |
| | co (country) | fr (France) | French house, Paris. | <https://www.boucheron.com/us/our-maison/the-family-spirit/frederic-boucheron> | 2026-12-21 | OK |
| Maison Margiela (`maison-margiela`) | y (founded) | 1988 | Founded 1988 in Paris by Martin Margiela and Jenny Meirens. | <https://en.wikipedia.org/wiki/Maison_Margiela> | 2026-12-21 | OK |
| | co (country) | fr (France) | Founded in Paris by a Belgian designer; Paris-based house. 'fr' is consistent with sources. | <https://en.wikipedia.org/wiki/Maison_Margiela> | 2026-12-21 | OK |
| Gucci (`gucci`) | y (founded) | 1921 | Founded 1921 in Florence by Guccio Gucci. | <https://en.wikipedia.org/wiki/Gucci> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house, Florence. | <https://en.wikipedia.org/wiki/Gucci> | 2026-12-21 | OK |
| Prada (`prada`) | y (founded) | 1913 | Founded 1913 in Milan (Galleria Vittorio Emanuele II store). | <https://www.prada.com/us/en/pradasphere/places/galleria-1913.html> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house, Milan. | <https://www.prada.com/us/en/pradasphere/places/galleria-1913.html> | 2026-12-21 | OK |
| Miu Miu (`miu-miu`) | y (founded) | 1993 | Sources conflict: most give 1993; Wikipedia and Harrods say established 1992 and launched 1993. Report both. | <https://en.wikipedia.org/wiki/Miu_Miu><br><https://www.harrods.com/en-lu/designers/miu-miu><br><https://umbrex.com/resources/fashion-brand-profiles/miu-miu/> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian (Prada Group), Milan. | <https://en.wikipedia.org/wiki/Miu_Miu> | 2026-12-21 | OK |
| Bottega Veneta (`bottega-veneta`) | y (founded) | 1966 | Founded 1966 in Vicenza. | <https://en.wikipedia.org/wiki/Bottega_Veneta> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house, Vicenza/Milan. | <https://en.wikipedia.org/wiki/Bottega_Veneta> | 2026-12-21 | OK |
| Fendi (`fendi`) | y (founded) | 1925 | Founded 1925 in Rome (first boutique opened 1926). | <https://www.lvmh.com/en/our-maisons/fashion-leather-good/fendi> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house, Rome. | <https://www.lvmh.com/en/our-maisons/fashion-leather-good/fendi> | 2026-12-21 | OK |
| Loro Piana (`loro-piana`) | y (founded) | 1924 | Founded 1924 (Pietro Loro Piana, Quarona). | <https://en.wikipedia.org/wiki/Loro_Piana><br><https://www.lvmh.com/houses/fashion-leather-goods/loro-piana/> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house. | <https://en.wikipedia.org/wiki/Loro_Piana> | 2026-12-21 | OK |
| Brunello Cucinelli (`brunello-cucinelli`) | y (founded) | 1978 | Founded 1978 (Solomeo/Perugia area). | <https://wikipedia.com/wiki/Brunello_Cucinelli_SpA><br><https://fashionunited.com/companies/brunello-cucinelli> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian company. | <https://wikipedia.com/wiki/Brunello_Cucinelli_SpA> | 2026-12-21 | OK |
| Max Mara (`max-mara`) | y (founded) | 1951 | Founded 1951 in Reggio Emilia by Achille Maramotti. | <https://en.wikipedia.org/wiki/Max_Mara> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house. | <https://en.wikipedia.org/wiki/Max_Mara> | 2026-12-21 | OK |
| Bulgari (`bulgari`) | y (founded) | 1884 | Founded 1884 in Rome by Sotirios Voulgaris. | <https://www.bulgari.com/en-in/bvlgari-history/1884> | 2026-12-21 | OK |
| | co (country) | it (Italy) | Italian house, Rome. | <https://www.bulgari.com/en-in/bvlgari-history/1884> | 2026-12-21 | OK |
| Moncler (`moncler`) | y (founded) | 1952 | Founded 1952 in Monestier-de-Clermont, near Grenoble, France. | <https://www.monclergroup.com/en/moncler/history> | 2026-12-21 | OK |
| | co (country) | it (Italy) | DEFINITION NEEDED: founded in France (origin = fr); headquartered in Milan, Italy since the Ruffini era (current home = it). 'it' is correct only if `co` means current home/nationality. The app's own brand note already describes both. | <https://www.monclergroup.com/en/moncler/history><br><https://en.wikipedia.org/wiki/Moncler> | 2026-12-21 | OK |
| Loewe (`loewe`) | y (founded) | 1846 | Loewe dates itself to 1846 (Madrid leather workshop); Enrique Loewe Roessberg joined/renamed it in 1872 (some sources 1876). | <https://www.loewe.com/eur/en/stories/welcome-to-loewe.html> | 2026-12-21 | OK |
| | co (country) | es (Spain) | Spanish house, Madrid. | <https://www.loewe.com/eur/en/stories/welcome-to-loewe.html> | 2026-12-21 | OK |
| Burberry (`burberry`) | y (founded) | 1856 | Founded 1856 by Thomas Burberry in Basingstoke, England. | <https://ie.burberry.com/c/our-history> | 2026-12-21 | OK |
| | co (country) | uk (United Kingdom) | British house, London. | <https://ie.burberry.com/c/our-history> | 2026-12-21 | OK |
| Montblanc (`montblanc`) | y (founded) | 1906 | Founded 1906 in Germany. Sources disagree on the city (Berlin vs Hamburg); Hamburg is the long-time HQ. | <https://en.worldtempus.com/article/montblanc-soulmakers-for-100-years-14252.html><br><https://encyclopedia.com/books/politics-and-business-magazines/montblanc-international-gmbh> | 2026-12-21 | OK |
| | co (country) | de (Germany) | German company (Hamburg). | <https://en.worldtempus.com/article/montblanc-soulmakers-for-100-years-14252.html> | 2026-12-21 | OK |
| Rolex (`rolex`) | y (founded) | 1905 | Founded 1905 in London as Wilsdorf & Davis; 'Rolex' trademark registered 1908; moved to Geneva 1919. | <https://www.rolex.com/en-hk/about-rolex/history/1905-1919> | 2026-12-21 | OK |
| | co (country) | ch (Switzerland) | DEFINITION NEEDED: founded in London, UK (origin = uk); Swiss company in Geneva since 1919 (current home = ch). 'ch' is correct only if `co` means current home/nationality. The app's own brand note already says '1905년 런던에서 시작해 제네바에 자리 잡은'. | <https://www.rolex.com/en-hk/about-rolex/history/1905-1919> | 2026-12-21 | OK |
| Tiffany & Co. (`tiffany`) | y (founded) | 1837 | Founded 1837 in New York by Charles Lewis Tiffany and John B. Young. | <https://press.tiffany.com/our-story/tiffanys-legacy-pioneer-of-american-luxury> | 2026-12-21 | OK |
| | co (country) | us (United States) | American house, New York. | <https://press.tiffany.com/our-story/tiffanys-legacy-pioneer-of-american-luxury> | 2026-12-21 | OK |
| The Row (`the-row`) | y (founded) | 2006 | Sources conflict: most give 2006 (Wikipedia); Net-a-Porter says 2005. Report both. | <https://en.wikipedia.org/wiki/The_Row_(fashion_label)><br><https://www.net-a-porter.com/shop/designer/The-Row> | 2026-12-21 | OK |
| | co (country) | us (United States) | American label, Los Angeles/New York. | <https://en.wikipedia.org/wiki/The_Row_(fashion_label)> | 2026-12-21 | OK |
| Khaite (`khaite`) | y (founded) | 2016 | Founded 2016 in New York by Catherine Holstein. | <https://scmp.com/magazines/style/people/icons-influencers/article/3304300/khaite-founder-cate-holstein-blends-practicality-passion-building-luxury-brand-focused-quality><br><https://umbrex.com/resources/fashion-brand-profiles/khaite/> | 2026-12-21 | OK |
| | co (country) | us (United States) | American label, New York. | <https://scmp.com/magazines/style/people/icons-influencers/article/3304300/khaite-founder-cate-holstein-blends-practicality-passion-building-luxury-brand-focused-quality> | 2026-12-21 | OK |
| Thom Browne (`thom-browne`) | y (founded) | 2001 | Founded 2001 in New York (began with five suits, made-to-measure). | <https://runway360.cfda.com/designers/thom-browne><br><https://hypebeast.com/brands/thom-browne> | 2026-12-21 | OK |
| | co (country) | us (United States) | American label, New York. | <https://runway360.cfda.com/designers/thom-browne> | 2026-12-21 | OK |
| Delvaux (`delvaux`) | y (founded) | 1829 | Founded 1829 in Brussels by Charles Delvaux (Delvaux: 'since 1829'). | <https://eu.delvaux.com/en/since-1829><br><https://cms.richemont.com/our-maisons/delvaux> | 2026-12-21 | OK |
| | co (country) | be (Belgium) | Belgian house, Brussels. | <https://eu.delvaux.com/en/since-1829> | 2026-12-21 | OK |

## Products

Each table: name, Korean name (`k`), price (`p`), then any spec fields that were spot-checked.

### `chanel-classic-1112` (Chanel Classic 11.12 Handbag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Classic 11.12 Handbag | chanel.com/kr returned 403. Korean news calls this bag the 클래식 플랩백 (미디엄) / 클래식 11.12; the official product name was not seen. | <https://www.fnnews.com/news/202607141028434151> | 2026-12-21 | UNVERIFIED |
| nameKo | 클래식 11.12 핸드백 | Official Korean name not seen (site 403). | — | 2026-12-21 | UNVERIFIED |
| price | ₩15,900,000 | **₩18,800,000** for Classic flap bag, medium (클래식 11.12 / 미디엄), as reported by news. Evidence: news (published 2026-07-14), confidence medium. News reports the medium classic flap at 1,880만원 after a July 2026 increase. Chanel does not publish bag prices online, so this is a news-reported figure. Earlier in 2026: 1,666만 -> 1,790만원 (SBS Biz, 2026-01-13). | <https://www.fnnews.com/news/202607141028434151><br><https://biz.sbs.co.kr/amp/article/20000284434> | 2026-12-21 | CORRECTION |

Note: Specs (lambskin, gold-tone metal, turn-lock) not checked: Chanel site blocked.

### `hermes-picotin-18` (Hermès Picotin Lock 18)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Picotin Lock 18 | Official name 'Picotin Lock 18 bag'. | <https://www.hermes.com/us/en/product/picotin-lock-18-bag-H056289CKY1/> | 2026-12-21 | OK |
| nameKo | 피코탄 락 18 | Official Korean URL reads '피코탄 록 18 백' (록, not 락). Page itself returned 403; name taken from the official URL. | <https://www.hermes.com/kr/ko/product/%ED%94%BC%EC%BD%94%ED%83%84-%EB%A1%9D-18-%EB%B0%B1-H056289CK37/> | 2026-12-21 | CORRECTION |
| price | ₩5,300,000 | **₩5,450,000** for '피코탄' as named in the article; size and leather not stated. Evidence: news (published 2026-01-05), confidence medium. Newsis: 피코탄 517만 -> 545만원 (Hermès KR price rise, Jan 2026). The article does not state the size, so it may not be the 18. | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | CORRECTION |
| spec: 소재 | 카프스킨 | US listings include Taurillon Clemence (calfskin) versions; other leathers exist. | <https://www.hermes.com/us/en/product/picotin-lock-18-bag-H056289CKY1/> | 2026-12-21 | OK |
| spec: 하드웨어 | 팔라듐 톤 메탈 | Varies by version (a gold-plated lock version is also listed). Palladium not confirmed for a specific SKU. | — | 2026-12-21 | UNVERIFIED |

### `hermes-evelyne-16` (Hermès Evelyne 16)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Evelyne 16 | The 16 cm Evelyne is sold as 'Evelyne 16 Amazone' (news caption: 에블린 16 아마존 백). | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | CORRECTION |
| nameKo | 에블린 16 | Use 에블린 16 아마존 (백), per the news caption. | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | CORRECTION |
| price | ₩3,200,000 | **₩3,410,000** for 에블린 16 아마존 백. Evidence: news (published 2026-01-05), confidence high. Newsis photo caption: 에블린 16 아마존 백 330만 -> 341만원 (Jan 2026). | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | CORRECTION |

### `lv-neverfull-mm` (Louis Vuitton Neverfull MM)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Neverfull MM | Official KR site has Neverfull MM product URLs (e.g. neverfull-mm-monogram). | <https://kr.louisvuitton.com/kor-kr/products/neverfull-mm-monogram-000794> | 2026-12-21 | OK |
| nameKo | 네버풀 MM | kr.louisvuitton.com returned 403; Korean display name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,900,000 | No 2025-26 KR price found for the Monogram Neverfull MM. Search snippet of the official KR site shows a different variant, Neverfull MM Epi (M14856), at ₩3,890,000 (snapshot date unknown). Not used as the price for this item. | <https://kr.louisvuitton.com/kor-kr/products/neverfull-mm-epi-nvprod6380018v/M14856> | 2026-12-21 | UNVERIFIED |

### `lv-speedy-25` (Louis Vuitton Speedy Bandoulière 25)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Speedy Bandoulière 25 | Official KR site has Speedy Bandoulière 25 product URLs. | <https://kr.louisvuitton.com/kor-kr/products/speedy-bandouliere-25-monogram-empreinte-nvprod7950001v/M2A383> | 2026-12-21 | OK |
| nameKo | 스피디 반둘리에 25 | kr.louisvuitton.com returned 403; Korean display name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,600,000 | No 2025-26 KR price found for the Monogram canvas Speedy Bandoulière 25. | — | 2026-12-21 | UNVERIFIED |

### `lv-keepall-50` (Louis Vuitton Keepall Bandoulière 50)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Keepall Bandoulière 50 | Official KR site has Keepall Bandoulière 50 product URLs. | <https://kr.louisvuitton.com/kor-kr/products/keepall-bandouliere-50-monogram-eclipse-nvprod2350050v/M45392> | 2026-12-21 | OK |
| nameKo | 키폴 반둘리에 50 | kr.louisvuitton.com returned 403; Korean display name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩3,600,000 | No KR price found for the Monogram canvas version (M41416); the only figure for that code came from a resale site, which is not used. Search snippet of the official KR site shows Keepall Bandoulière 50 Monogram Eclipse (M45392) at ₩3,840,000 (different variant; snapshot date unknown). | <https://kr.louisvuitton.com/kor-kr/products/keepall-bandouliere-50-monogram-eclipse-nvprod2350050v/M45392> | 2026-12-21 | UNVERIFIED |

### `dior-lady-medium` (Dior Lady Dior Medium)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Lady Dior Medium | Official KR URL slug: 레이디 디올 미디엄 백 (M0565ONGE). | <https://www.dior.com/ko_kr/fashion/products/M0565ONGE_M900-%EB%A0%88%EC%9D%B4%EB%94%94-%EB%94%94%EC%98%AC-%EB%AF%B8%EB%94%94%EC%97%84-%EB%B0%B1> | 2026-12-21 | OK |
| nameKo | 레이디 디올 미디엄 | Official KR naming: 레이디 디올 미디엄 백 (data.js omits 백; acceptable). | <https://www.dior.com/ko_kr/fashion/products/M0565ONGE_M900-%EB%A0%88%EC%9D%B4%EB%94%94-%EB%94%94%EC%98%AC-%EB%AF%B8%EB%94%94%EC%97%84-%EB%B0%B1> | 2026-12-21 | OK |
| price | ₩8,700,000 | Official KR page returned 403. Only dated figure found: 760만원 as of Jan 2022 (too old to use). | <https://view.asiae.co.kr/en/article/2023070520393955969> | 2026-12-21 | UNVERIFIED |

### `dior-book-tote-medium` (Dior Dior Book Tote Medium)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Dior Book Tote Medium | Official KR title 'Dior Book Tote 미디엄 백'. | <https://www.dior.com/ko_kr/fashion/products/M1324CETK_M34I> | 2026-12-21 | OK |
| nameKo | 디올 북 토트 미디엄 | Dior Korea keeps the Latin name: 'Dior Book Tote 미디엄 백' (not 디올 북 토트 미디엄). | <https://www.dior.com/ko_kr/fashion/products/M1324CETK_M34I> | 2026-12-21 | CORRECTION |
| price | ₩4,700,000 | No KR price found (official site 403). | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 자수 자카드 | The signature version is Dior Oblique embroidery (자수), not jacquard. Retail listing title: 'Medium Dior Book Tote Dior Oblique embroidery'. Many other embroidered/printed versions exist. | <https://www.24s.com/en-kr/medium-dior-book-tote-dior-oblique-embroidery-dior_DIO8VM64> | 2026-12-21 | CORRECTION |

### `dior-saddle` (Dior Saddle Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Saddle Bag | Official 'Saddle Bag' in grained calfskin (M0455CBAA). | <https://www.dior.com/en_us/fashion/products/M0455CBAA_M900> | 2026-12-21 | OK |
| nameKo | 새들 백 | Korean name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,400,000 | No KR price found (official site 403). | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 그레인드 카프스킨 | Grained calfskin version exists (others too). | <https://www.dior.com/en_us/fashion/products/M0455CBAA_M900> | 2026-12-21 | OK |
| spec: 디테일 | CD 메탈 장식 | Antique gold-finish CD signature on the strap, D stirrup clasp. | <https://www.dior.com/en_us/fashion/products/M0455CBAA_M84P-saddle-bag-with-strap-sand-pink-grained-calfskin> | 2026-12-21 | OK |

### `celine-teen-triomphe` (Celine Teen Triomphe Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Teen Triomphe Bag | Official 'Teen Triomphe Bag in shiny calfskin'. | <https://www.celine.com/en-us/women/handbags/triomphe/teen-triomphe-bag-in-shiny-calfskin-188423BF4.38NO.html> | 2026-12-21 | OK |
| nameKo | 틴 트리옹프 백 | Korean official name not checked; Korean media use 트리옹프. | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,200,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재/잠금 | 샤이니 카프스킨 / 트리옹프 클래스프 | Shiny calfskin, Triomphe clasp, adjustable leather strap. | <https://www.celine.com/en-us/women/handbags/triomphe/teen-triomphe-bag-in-shiny-calfskin-188423BF4.38NO.html> | 2026-12-21 | OK |

### `celine-ava` (Celine Ava Bag in Triomphe Canvas)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Ava Bag in Triomphe Canvas | Official name is 'Ava Bag in Triomphe Canvas and Calfskin' (data.js drops 'and Calfskin'; minor). | <https://celine.com/en-us/celine-shop-women/bags/ava/ava-bag-in-triomphe-canvas-and-calfskin-193952BZJ.04LU.html> | 2026-12-21 | OK |
| nameKo | 아바 백 트리옹프 캔버스 | Korean official name not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,900,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 트리옹프 캔버스, 카프스킨 | Triomphe canvas with calfskin trim. | <https://celine.com/en-us/celine-shop-women/bags/ava/ava-bag-in-triomphe-canvas-and-calfskin-193952BZJ.04LU.html> | 2026-12-21 | OK |

### `ysl-le-5a7-hobo` (Saint Laurent Le 5 à 7 Hobo Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Le 5 à 7 Hobo Bag | Official 'LE 5 À 7 in smooth leather', a hobo bag. | <https://www.ysl.com/en-us/pr/le-5-a-7-in-smooth-leather-6572282R20W1000.html> | 2026-12-21 | OK |
| nameKo | 르 5 아 7 호보백 | Korean official name not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩3,600,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 디테일 | 카산드라 장식 | Leather tab with Cassandre logo. | <https://www.ysl.com/en-us/pr/le-5-a-7-in-smooth-leather-6572282R20W1000.html> | 2026-12-21 | OK |

### `goyard-saint-louis-pm` (Goyard Saint Louis PM)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Saint Louis PM | Official 'Saint Louis PM Bag'. | <https://www.goyard.com/us_en/stlouipml.html> | 2026-12-21 | OK |
| nameKo | 생루이 PM | Korean name not seen (Goyard has no Korean e-shop page checked). | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,300,000 | No KR price found. Goyard does not sell online in Korea; US listing starts at $1,960 (not a KRW price). | — | 2026-12-21 | UNVERIFIED |
| spec: 구성 | 양면 사용 가능, 파우치 포함 | Official page: lightweight unlined Goyardine canvas, reversible design, removable pouch. | <https://www.goyard.com/us_en/stlouipml.html> | 2026-12-21 | OK |

Note: Earlier forum sources disputed reversibility; the official page states it is reversible, so OK.

### `gucci-jackie-1961-small` (Gucci Jackie 1961 Small Shoulder Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Jackie 1961 Small Shoulder Bag | Official 'Gucci Jackie 1961 small shoulder bag'. | <https://www.gucci.com/us/en/pr/women/handbags/crossbody-bags-for-women/gucci-jackie-1961-small-shoulder-bag-p-810232AAD5V2542> | 2026-12-21 | OK |
| nameKo | 재키 1961 스몰 숄더백 | gucci.com/kr returned 403; Korean name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩3,700,000 | No KR price found (official site 403). | — | 2026-12-21 | UNVERIFIED |
| spec: 잠금 | 피스톤 클로저 | Piston closure. | <https://www.gucci.com/us/en/pr/women/handbags/crossbody-bags-for-women/gucci-jackie-1961-small-shoulder-bag-p-810232AAD5V2542> | 2026-12-21 | OK |
| spec: 소재 | 카프스킨 | Official copy says 'cuir leather'; calfskin not stated explicitly. | — | 2026-12-21 | UNVERIFIED |

### `gucci-horsebit-1955` (Gucci Horsebit 1955 Shoulder Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Horsebit 1955 Shoulder Bag | Name used by retailers and Korean media; not confirmed on gucci.com. | <https://www.giglio.com/ko-kr/women-s-must-haves/gucci-horsebit.html> | 2026-12-21 | UNVERIFIED |
| nameKo | 홀스빗 1955 숄더백 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩3,400,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `prada-re-edition-2005` (Prada Re-Edition 2005 Re-Nylon Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Re-Edition 2005 Re-Nylon Bag | Name used by retailers (e.g. 'Re-Edition 2005 nylon'); official page not opened. | <https://hbx.com/kr/archives/brands/prada/prada-re-edition-2005-nylon-hobo-shoulder-bag-mint-green> | 2026-12-21 | UNVERIFIED |
| nameKo | 리에디션 2005 리나일론 백 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,200,000 | No KR price found. Note: Prada raised KR prices in June 2026 and again on 2026-11-25. | <https://biz.sbs.co.kr/amp/article/20000348861><br><https://mobile.newsis.com/view/NISX20260611_0003665549> | 2026-12-21 | UNVERIFIED |

### `prada-galleria-medium` (Prada Galleria Saffiano Leather Medium Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Galleria Saffiano Leather Medium Bag | Official 'Medium Prada Galleria Saffiano leather bag' (word order differs; fine). | <https://www.prada.com/us/en/p/medium-prada-galleria-saffiano-leather-bag/1BA863_MNZV_F0442_V_EOO> | 2026-12-21 | OK |
| nameKo | 갤러리아 사피아노 미디엄 백 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,600,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `miumiu-wander-hobo` (Miu Miu Wander Matelassé Nappa Leather Hobo Bag)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Wander Matelassé Nappa Leather Hobo Bag | Official 'Wander Matelassé Nappa Leather Hobo Bag'. | <https://www.miumiu.com/us/en/p/wander-matelasse-nappa-leather-hobo-bag/5BC125_AN88_F0002_V_OOY> | 2026-12-21 | OK |
| nameKo | 원더 마틀라세 호보백 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,900,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 마틀라세 나파 가죽 | Matelassé nappa leather (spec line on the page says lambskin). | <https://www.miumiu.com/us/en/p/wander-matelasse-nappa-leather-hobo-bag/5BC125_AN88_F0002_V_OOY> | 2026-12-21 | OK |

Note: A separate 'Hobo Mini-bag' also exists; data.js spec says '미니 호보' while the name is the regular hobo. Pick one.

### `bv-teen-jodie` (Bottega Veneta Teen Jodie)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Teen Jodie | No 'Teen Jodie' found on bottegaveneta.com; the current official listing for this size appears as 'Small Jodie'. Likely renamed, not confirmed by the brand. | <https://www.bottegaveneta.com/en-us/small-jodie-black-690225VCPP01229.html><br><https://forum.purseblog.com/threads/bottega-veneta-jodie-bag.1024592/page-124> | 2026-12-21 | UNVERIFIED |
| nameKo | 틴 조디 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩4,600,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `bv-cassette` (Bottega Veneta Cassette)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Cassette | Official 'Cassette' (e.g. 'Cassette in calfskin'), Intreccio crossbody. | <https://www.bottegaveneta.com/en-us/cassette-black-737950VB1K08480.html> | 2026-12-21 | OK |
| nameKo | 카세트 백 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩3,700,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 형태 | 크로스바디 | Crossbody. | <https://www.bottegaveneta.com/en-us/cassette-black-737950VB1K08480.html> | 2026-12-21 | OK |

### `loewe-puzzle-small` (Loewe Puzzle Bag Small)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Puzzle Bag Small | Current official name is 'Small Puzzle Edge bag in classic calfskin'. | <https://www.loewe.com/usa/en/women/bags/puzzle/small-puzzle-bag-in-classic-calfskin/A510P60X41-1100.html> | 2026-12-21 | CORRECTION |
| nameKo | 퍼즐 백 스몰 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩4,500,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 클래식 카프스킨 | Classic calfskin. | <https://www.loewe.com/usa/en/women/bags/puzzle/small-puzzle-bag-in-classic-calfskin/A510P60X41-1100.html> | 2026-12-21 | OK |
| spec: 구조 | 기하학 패널 구조, 접어서 보관 가능 | 'Fold flat' not seen on the page checked. | — | 2026-12-21 | UNVERIFIED |

### `fendi-baguette` (Fendi Baguette)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Baguette | Official 'Baguette' in nappa leather with FF clasp. | <https://www.fendi.com/us-en/woman/baguette-black-nappa-leather-bag-with-ff-motif-8br600a72vf15zw> | 2026-12-21 | OK |
| nameKo | 바게트 백 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩4,300,000 | No 2025-26 KR price found; the only KR figure (390만 -> 413만원) is from Oct 2022, too old to use. | <https://www.wikitree.co.kr/articles/798926> | 2026-12-21 | UNVERIFIED |
| spec: 소재/디테일 | 나파 가죽 / FF 버클 | Nappa leather, FF clasp. | <https://www.fendi.com/us-en/woman/baguette-black-nappa-leather-bag-with-ff-motif-8br600a72vf15zw> | 2026-12-21 | OK |

### `the-row-margaux-15` (The Row Margaux 15)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Margaux 15 | The soft calfskin version described in data.js is officially 'Soft Margaux 15'. ('Margaux 15 Ceinture' is a different canvas version.) | <https://www.therow.com/products/soft-margaux-15-black> | 2026-12-21 | CORRECTION |
| nameKo | 마고 15 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩7,200,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 소프트 카프스킨 | Grained calfskin, soft structure. | <https://www.therow.com/products/soft-margaux-15-black> | 2026-12-21 | OK |

### `delvaux-brillant-mm` (Delvaux Brillant MM)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Brillant MM | Korean news names the item 브리앙 MM. | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | OK |
| nameKo | 브리앙 MM | 브리앙 MM matches news usage. | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | OK |
| price | ₩7,600,000 | **₩11,200,000** for 브리앙 MM (material not stated). Evidence: news (published 2026-01-05), confidence high. Newsis: Delvaux 브리앙 MM 1,086만 -> 1,120만원, effective 2026-01-19. | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | CORRECTION |

### `maxmara-101801` (Max Mara 101801 Icon Coat)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | 101801 Icon Coat | 'Virgin Wool-Cashmere 101801 Icon Coat' (authorised retailer listing; Max Mara page not opened). | <https://harrods.com/en-au/p/max-mara-virgin-wool-cashmere-101801-icon-coat-000000000007729964> | 2026-12-21 | OK |
| nameKo | 101801 아이콘 코트 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩4,300,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 울·캐시미어 | Virgin wool and cashmere. | <https://harrods.com/en-au/p/max-mara-virgin-wool-cashmere-101801-icon-coat-000000000007729964> | 2026-12-21 | OK |

### `maxmara-teddy` (Max Mara Teddy Bear Icon Coat)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Teddy Bear Icon Coat | 'Teddy Bear Icon Coat'. | <https://www.harveynichols.com/brand/maxmara/488701-teddy-bear-icon-coat/p4289336/> | 2026-12-21 | OK |
| nameKo | 테디베어 아이콘 코트 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,100,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 울 혼방 파일 | Official composition: alpaca and wool on a silk base, 62% alpaca / 26% virgin wool / 12% silk. '울 혼방 파일' understates it; also the `mt` material tag 'wool' misses alpaca. | <https://nz.maxmara.com/p-1016044206016-tedgirl-kaki> | 2026-12-21 | CORRECTION |

### `burberry-kensington` (Burberry The Kensington Heritage Trench Coat)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | The Kensington Heritage Trench Coat | Official names include the length: 'Short / Mid-Length / Long Kensington Heritage Trench Coat'. Pick one length. | <https://kr.burberry.com/l/mens-trench-coats/heritage-trench-coats/> | 2026-12-21 | CORRECTION |
| nameKo | 켄싱턴 헤리티지 트렌치코트 | Official spelling is 켄징턴 (e.g. 미드 렝스 켄징턴 헤리티지 트렌치코트), not 켄싱턴. | <https://kr.burberry.com/l/mens-trench-coats/heritage-trench-coats/> | 2026-12-21 | CORRECTION |
| price | ₩3,300,000 | **₩3,720,000** for Men's Mid-Length (also Short and Long) Kensington Heritage Trench Coat. Evidence: official-page, confidence high. Official KR men's listing shows ₩3,720,000 for Short, Mid-Length and Long Kensington Heritage trench coats. data.js marks the item unisex; the women's price was not checked. | <https://kr.burberry.com/l/mens-trench-coats/heritage-trench-coats/><br><https://kr.burberry.com/mid-length-gabardine-kensington-trench-coat-p81111491> | 2026-12-21 | CORRECTION |
| spec: 소재/핏 | 코튼 개버딘 / 클래식 핏, 더블 브레스티드 | Cotton gabardine (gabardine named in the official product URLs), classic heritage cut. Double-breasted not explicitly confirmed on the listing page. | <https://kr.burberry.com/mid-length-gabardine-kensington-trench-coat-p81111491> | 2026-12-21 | OK |

### `moncler-maya` (Moncler Maya Short Down Jacket)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Maya Short Down Jacket | Official name 'Maya Hooded Short Down Jacket' (minor). | <https://www.moncler.com/en-kr/K20911A5360068950999.html> | 2026-12-21 | CORRECTION |
| nameKo | 마야 쇼트 다운 재킷 | Moncler KR site is English; Korean name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,900,000 | **₩2,790,000** for Maya Hooded Short Down Jacket (K20911A5360068950999). Evidence: official-snippet, confidence medium. Search-engine excerpt of the official en-kr page shows ₩2,790,000. The page itself returned 403, so the snapshot date is unknown. Re-check before publishing. | <https://www.moncler.com/en-kr/K20911A5360068950999.html> | 2026-12-21 | CORRECTION |

### `moncler-short-down-w` (Moncler Short Down Jacket)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Short Down Jacket | Generic description, not a specific Moncler product name. Needs a real model (e.g. a named women's short down jacket). | — | 2026-12-21 | UNVERIFIED |
| nameKo | 우먼 숏 다운 재킷 | Generic. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,700,000 | Cannot price a generic item. | — | 2026-12-21 | UNVERIFIED |

### `loro-babycashmere-crew` (Loro Piana Baby Cashmere Crew Neck Sweater)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Baby Cashmere Crew Neck Sweater | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 베이비 캐시미어 크루넥 스웨터 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,600,000 | No KR price found (kr.loropiana.com returned 503). | — | 2026-12-21 | UNVERIFIED |

### `cucinelli-cashmere-cardigan` (Brunello Cucinelli Cashmere Cardigan)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Cashmere Cardigan | Generic description, not a specific product name. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 캐시미어 카디건 | Generic. | — | 2026-12-21 | UNVERIFIED |
| price | ₩4,200,000 | Cannot price a generic item. | — | 2026-12-21 | UNVERIFIED |

### `thombrowne-4bar-cardigan` (Thom Browne 4-Bar Cardigan)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | 4-Bar Cardigan | '4-Bar' is a real Thom Browne signature, but 'Cardigan' alone does not identify one product (gauge/fibre vary). | — | 2026-12-21 | UNVERIFIED |
| nameKo | 4-바 카디건 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,900,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `khaite-cashmere-crew` (Khaite Cashmere Crewneck Sweater)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Cashmere Crewneck Sweater | Generic description; Khaite gives its knits model names. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 캐시미어 크루넥 스웨터 | Generic. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,800,000 | Cannot price a generic item. | — | 2026-12-21 | UNVERIFIED |

### `chanel-tweed-jacket` (Chanel Tweed Jacket)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Tweed Jacket | Generic description; changes every season. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 트위드 재킷 | Generic. | — | 2026-12-21 | UNVERIFIED |
| price | ₩10,800,000 | Cannot price a generic item; Chanel site blocked. | — | 2026-12-21 | UNVERIFIED |

### `dior-bar-jacket` (Dior Bar Jacket)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Bar Jacket | No search result found on dior.com in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 바 재킷 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩6,900,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `ysl-tuxedo-jacket` (Saint Laurent Tuxedo Jacket)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Tuxedo Jacket | No search result found on ysl.com in this pass; 'Tuxedo Jacket' is generic. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 턱시도 재킷 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,600,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `prada-renylon-blouson` (Prada Re-Nylon Blouson Jacket)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Re-Nylon Blouson Jacket | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 리나일론 블루종 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,900,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `cucinelli-linen-shirt` (Brunello Cucinelli Linen Shirt)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Linen Shirt | Generic description, not a specific product name. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 린넨 셔츠 | Generic. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,200,000 | Cannot price a generic item. | — | 2026-12-21 | UNVERIFIED |

### `the-row-wide-trousers` (The Row Wool Wide-Leg Trousers)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Wool Wide-Leg Trousers | Generic description; The Row names its trousers individually. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 울 와이드 트라우저 | Generic. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,900,000 | Cannot price a generic item. | — | 2026-12-21 | UNVERIFIED |

### `miumiu-satin-ballerinas` (Miu Miu Satin Ballerinas)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Satin Ballerinas | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 새틴 발레리나 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,500,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `gucci-horsebit-1953-loafer` (Gucci Horsebit 1953 Loafer)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Horsebit 1953 Loafer | Name used by retailers and media; not confirmed on gucci.com in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 홀스빗 1953 로퍼 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,300,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `loro-summer-walk` (Loro Piana Summer Walk Loafers)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Summer Walk Loafers | Official 'Summer Walk Loafer'. | <https://kr.loropiana.com/en/shoes/man/white-sole/summer-walk-loafer-FAQ7923_H026.html> | 2026-12-21 | OK |
| nameKo | 서머 워크 로퍼 | Official KR page is English; Korean name not seen. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,600,000 | **₩2,200,000** for Men's Summer Walk Loafer, suede, chocolate (FAQ7923_H026). Evidence: official-snippet, confidence medium. Search-engine excerpt of the official KR page shows ₩2,200,000; the page itself returned 503 (snapshot date unknown). A different model, Summer Charms Walk, rose 145만 -> 162만원 in Jan 2026 (Newsis). | <https://kr.loropiana.com/en/shoes/man/white-sole/summer-walk-loafer-FAQ7923_H026.html><br><https://mobile.newsis.com/view/NISX20260112_0003473564> | 2026-12-21 | CORRECTION |
| spec: 소재 | 스웨이드 | Suede version exists (other leathers too). | <https://kr.loropiana.com/en/shoes/man/white-sole/summer-walk-loafer-FAQ7923_H026.html> | 2026-12-21 | OK |

### `prada-monolith-loafer` (Prada Monolith Brushed Leather Loafers)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Monolith Brushed Leather Loafers | Official KR listing: 'Brushed leather Monolith loafers'. | <https://www.prada.com/kr/en/womens/shoes/c/10070KR/page/6> | 2026-12-21 | OK |
| nameKo | 모노리스 브러시드 레더 로퍼 | KR page seen in English only. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,600,000 | **₩1,760,000** for Women's Brushed leather Monolith loafers. Evidence: official-snippet, confidence medium. Search-engine excerpt of the official KR category page shows ₩1,760,000 (snapshot date unknown). Prada raised KR prices 3-4% on 2026-11-25, so the current price may be higher. | <https://www.prada.com/kr/en/womens/shoes/c/10070KR/page/6><br><https://biz.sbs.co.kr/amp/article/20000348861> | 2026-12-21 | CORRECTION |

### `dior-b23-high` (Dior B23 High-Top Sneaker)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | B23 High-Top Sneaker | No search result found on dior.com in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | B23 하이탑 스니커즈 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,650,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `margiela-tabi-boots` (Maison Margiela Tabi Ankle Boots)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Tabi Ankle Boots | Tabi ankle boots are listed in the official women's Tabi category; retailer titles: 'Tabi calfskin ankle boots'. | <https://www.maisonmargiela.com/en-us/maison-margiela/women/shoes/tabi/><br><https://hbx.com/kr/women/brands/maison-margiela/black-tabi-calfskin-ankle-boots> | 2026-12-21 | OK |
| nameKo | 타비 앵클부츠 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,700,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `chanel-slingback` (Chanel Slingbacks)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Slingbacks | Official product name 'Slingbacks'. | <https://www.chanel.com/au/fashion/p/G31318Y50006C8378/slingbacks-goatskin-grosgrain/> | 2026-12-21 | OK |
| nameKo | 투톤 슬링백 | Chanel KR site blocked; '투톤 슬링백' is a descriptive name. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,800,000 | No KR price found (Chanel KR site 403). | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 램스킨, 그로그랭 | The core beige/black version is 'Goatskin & Grosgrain' (G31318Y50006C8378), not lambskin. A laminated-lambskin variant also exists, so state which one. | <https://www.chanel.com/au/fashion/p/G31318Y50006C8378/slingbacks-goatskin-grosgrain/> | 2026-12-21 | CORRECTION |

### `hermes-oran` (Hermès Oran Sandal)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Oran Sandal | Official 'Oran sandal'. | <https://www.hermes.com/us/en/product/oran-sandal-H021056Zv01/> | 2026-12-21 | OK |
| nameKo | 오란 샌들 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,050,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 카프스킨 | Calfskin, cut-out H. | <https://www.hermes.com/us/en/product/oran-sandal-H021056Zv01/> | 2026-12-21 | OK |

### `vca-vintage-alhambra-pendant` (Van Cleef & Arpels Vintage Alhambra Pendant)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Vintage Alhambra Pendant | Official 'Vintage Alhambra pendant' (VCARA45900: 18K yellow gold, mother-of-pearl). | <https://vancleefarpels.com/kr/en/collections/jewelry/alhambra/vcara45900---vintage-alhambra-pendant.html> | 2026-12-21 | OK |
| nameKo | 빈티지 알함브라 펜던트 | Korean product page not seen (site 403). | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,300,000 | Price for the yellow gold / mother-of-pearl pendant not found. The official KR collection page lists other variants, e.g. Vintage Alhambra pendant, yellow gold with diamond ₩13,800,000 (not this item). | — | 2026-12-21 | UNVERIFIED |
| spec: 소재 | 18K 옐로 골드, 자개 | 18K yellow gold, white mother-of-pearl, golden-bead border. | <https://vancleefarpels.com/kr/en/collections/jewelry/alhambra/vcara45900---vintage-alhambra-pendant.html> | 2026-12-21 | OK |

### `vca-sweet-alhambra-bracelet` (Van Cleef & Arpels Sweet Alhambra Bracelet)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Sweet Alhambra Bracelet | Appears in an official KR gift listing in search results; the product page was not opened. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 스위트 알함브라 브레이슬릿 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,700,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `vca-perlee-ring` (Van Cleef & Arpels Perlée Signature Ring)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Perlée Signature Ring | Perlée collection; KR listing includes '시그니처 링, 18K 로즈 골드'. | <https://vancleefarpels.com/kr/ko/collections/jewelry/perlee.html> | 2026-12-21 | OK |
| nameKo | 페를리 시그니처 링 | Official Korean spelling is 뻬를리 (e.g. 뻬를리 시그니처 링), not 페를리. | <https://vancleefarpels.com/kr/ko/collections/jewelry/perlee.html> | 2026-12-21 | CORRECTION |
| price | ₩2,300,000 | No KR price found (site 403). | — | 2026-12-21 | UNVERIFIED |

### `cartier-love-bracelet` (Cartier LOVE Bracelet)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | LOVE Bracelet | LOVE bracelet, classic model. | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EC%BB%AC%EB%A0%89%EC%85%98/love/> | 2026-12-21 | OK |
| nameKo | 러브 브레이슬릿 | Official Korean name keeps Latin 'LOVE': 'LOVE 브레이슬릿, 클래식 모델' (minor). | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EC%BB%AC%EB%A0%89%EC%85%98/love/> | 2026-12-21 | CORRECTION |
| price | ₩11,300,000 | **₩12,700,000** for LOVE 브레이슬릿, 클래식 모델, yellow gold, B6067517 (pink gold B6067417 same price). Evidence: official-page, confidence high. Official KR page: classic yellow or pink gold ₩12,700,000; medium white gold ₩11,200,000; small pink gold ₩8,300,000. SBS Biz (2026-01-27) reported medium 970만 -> 1,050만원, so prices rose again later in 2026. | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EC%BB%AC%EB%A0%89%EC%85%98/love/><br><https://biz.sbs.co.kr/amp/article/20000287554> | 2026-12-21 | CORRECTION |
| spec: 소재 | 18K 골드 | 18K gold (yellow, pink, white). | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EC%BB%AC%EB%A0%89%EC%85%98/love/> | 2026-12-21 | OK |

### `cartier-juste-un-clou-bracelet` (Cartier Juste un Clou Bracelet)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Juste un Clou Bracelet | 저스트 앵 끌루 브레이슬릿, 클래식 모델. | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF/%EC%A0%80%EC%8A%A4%ED%8A%B8-%EC%95%B5-%EB%81%8C%EB%A3%A8/> | 2026-12-21 | OK |
| nameKo | 저스트 앵 끌루 브레이슬릿 | Matches the official Korean name. | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF/%EC%A0%80%EC%8A%A4%ED%8A%B8-%EC%95%B5-%EB%81%8C%EB%A3%A8/> | 2026-12-21 | OK |
| price | ₩10,900,000 | **₩13,700,000** for 클래식 모델, yellow gold, B6048217 (pink gold same; white gold ₩14,700,000). Evidence: official-page, confidence high. Official KR page. Small model (no diamonds) is ₩6,450,000-6,900,000 by metal. | <https://www.cartier.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF/%EC%A0%80%EC%8A%A4%ED%8A%B8-%EC%95%B5-%EB%81%8C%EB%A3%A8/> | 2026-12-21 | CORRECTION |

### `cartier-trinity-ring` (Cartier Trinity Ring)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Trinity Ring | 트리니티 링, 클래식 모델 (CRB4234200). | <https://www.cartier.com/ko-kr/jewellery/collections/trinity/> | 2026-12-21 | OK |
| nameKo | 트리니티 링 | Matches the official Korean name. | <https://www.cartier.com/ko-kr/jewellery/collections/trinity/> | 2026-12-21 | OK |
| price | ₩2,600,000 | **₩3,700,000** for 트리니티 링, 클래식 모델, three golds, CRB4234200. Evidence: official-page, confidence high. Official KR page; small model CRB4235100 is ₩2,690,000. SBS Biz (2026-01-27) also reports the classic at 370만원. | <https://www.cartier.com/ko-kr/jewellery/collections/trinity/><br><https://biz.sbs.co.kr/amp/article/20000287554> | 2026-12-21 | CORRECTION |
| spec: 소재 | 18K 옐로·화이트·핑크 골드 | White, yellow and pink gold. | <https://www.cartier.com/ko-kr/jewellery/collections/trinity/> | 2026-12-21 | OK |

### `boucheron-quatre-classique` (Boucheron Quatre Classique Ring)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Quatre Classique Ring | Article names it 'Quatre Classic Small Ring'. Specify the size (small/large). | <https://biz.heraldcorp.com/article/10900627> | 2026-12-21 | OK |
| nameKo | 콰트로 클래식 링 | Korean wording in the article not captured; Boucheron KR site returned 404. | — | 2026-12-21 | UNVERIFIED |
| price | ₩5,600,000 | **₩6,990,000** for Quatre Classique ring, small. Evidence: news (published 2026-10-13), confidence high. Herald Business: Boucheron cut Quatre prices in Oct 2026; the Classic small ring fell about 5.5% to 699만원. | <https://biz.heraldcorp.com/article/10900627> | 2026-12-21 | CORRECTION |

### `boucheron-serpent-boheme-earrings` (Boucheron Serpent Bohème Earrings)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Serpent Bohème Earrings | Serpent Bohème earrings exist in several versions (e.g. 'pendant earrings, XS and L motifs, yellow gold', JCO01289). Specify which. | <https://www.boucheron.com/sg_en/serpent-boheme-pendant-earrings-xs-and-l-motifs-yellow-gold-jco01289.html> | 2026-12-21 | OK |
| nameKo | 세르펑 보헴 이어링 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩2,900,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `tiffany-t1-ring` (Tiffany & Co. Tiffany T T1 Ring)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Tiffany T T1 Ring | Official 'Tiffany T T1 Ring'. | <https://www.tiffany.ca/jewelry/rings/tiffany-t-t1-ring-GRP11530/> | 2026-12-21 | OK |
| nameKo | 티파니 T T1 링 | tiffany.co.kr could not be reached from this environment (blocked by network policy). | — | 2026-12-21 | UNVERIFIED |
| price | ₩3,100,000 | tiffany.co.kr not reachable. Tiffany raised KR prices 5-10% in Feb 2026 (SBS Biz). | <https://biz.sbs.co.kr/amp/article/20000292162> | 2026-12-21 | UNVERIFIED |

### `tiffany-hardwear-necklace` (Tiffany & Co. HardWear Small Link Necklace)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | HardWear Small Link Necklace | Official 'Tiffany HardWear Small Link Necklace' (18k yellow gold, small links). | <https://www.tiffany.com/jewelry/items/tiffany-hardwear-link-necklace-38086758> | 2026-12-21 | OK |
| nameKo | 하드웨어 스몰 링크 네크리스 | tiffany.co.kr not reachable. | — | 2026-12-21 | UNVERIFIED |
| price | ₩4,900,000 | tiffany.co.kr not reachable. | <https://biz.sbs.co.kr/amp/article/20000292162> | 2026-12-21 | UNVERIFIED |
| spec: 형태 | 그래듀에이티드 링크 | '그래듀에이티드 링크' describes a different product, the HardWear Graduated Link Necklace. The Small Link necklace has uniform small links. | <https://www.international.tiffany.com/jewelry/necklaces-pendants/tiffany-hardwear-graduated-link-necklace-72615875> | 2026-12-21 | CORRECTION |

### `bulgari-serpenti-viper-bracelet` (Bulgari Serpenti Viper Bracelet)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Serpenti Viper Bracelet | Official KR name 세르펜티 바이퍼 브레이슬릿 (from official KR URLs). | <https://www.bulgari.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF/%EC%84%B8%EB%A5%B4%ED%8E%9C%ED%8B%B0-%EB%B0%94%EC%9D%B4%ED%8D%BC-%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF-%EB%A1%9C%EC%A6%88-%EA%B3%A8%EB%93%9C-357272> | 2026-12-21 | OK |
| nameKo | 세르펜티 바이퍼 브레이슬릿 | Matches official KR naming. | <https://www.bulgari.com/ko-kr/%EC%A3%BC%EC%96%BC%EB%A6%AC/%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF/%EC%84%B8%EB%A5%B4%ED%8E%9C%ED%8B%B0-%EB%B0%94%EC%9D%B4%ED%8D%BC-%EB%B8%8C%EB%A0%88%EC%9D%B4%EC%8A%AC%EB%A6%BF-%EB%A1%9C%EC%A6%88-%EA%B3%A8%EB%93%9C-357272> | 2026-12-21 | OK |
| price | ₩6,800,000 | A plain 18K gold (no diamond) version was not found. Search excerpt of the official KR site: yellow gold with pavé diamond head and tail, BR860040, ₩20,000,000 (not this item). | <https://www.bulgari.com/ko-kr/product/BR860040> | 2026-12-21 | UNVERIFIED |

### `bulgari-bzero1-ring` (Bulgari B.zero1 Ring)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | B.zero1 Ring | Official KR naming 비제로원 (e.g. '비제로원 락 4밴드 링'). | <https://www.bulgari.com/ko-kr/AN859026.html> | 2026-12-21 | OK |
| nameKo | 비제로원 링 | 비제로원 matches official KR naming. | <https://www.bulgari.com/ko-kr/AN859026.html> | 2026-12-21 | OK |
| price | ₩2,400,000 | Plain gold B.zero1 ring price not found. The KR site excerpt shows B.zero1 Rock 4-band ring with diamonds AN859026 at ₩20,600,000 (not this item). | — | 2026-12-21 | UNVERIFIED |

Note: 'B.zero1 Ring' covers 1-, 2-, 3- and 4-band versions; specify which.

### `dior-tribales-earrings` (Dior Mise en Dior Tribales Earrings)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Mise en Dior Tribales Earrings | Mentioned in search results (antique gold-finish metal and white resin pearls) but the product page was not opened. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 미즈 앙 디올 트리발 이어링 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩720,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `cartier-tank-must` (Cartier Tank Must)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Tank Must | Official KR name '탱크 머스트 드 까르띠에 워치'. | <https://www.cartier.com/ko-kr/watches/all-collections/tank/> | 2026-12-21 | OK |
| nameKo | 탱크 머스트 | 탱크 머스트 is a fair short form of the official name. | <https://www.cartier.com/ko-kr/watches/all-collections/tank/> | 2026-12-21 | OK |
| price | ₩4,300,000 | **₩6,350,000** for 탱크 머스트 드 까르띠에 워치, Large, steel, quartz, leather strap, CRWSTA0108. Evidence: official-page, confidence high. Official KR page. A small steel model without diamonds was not visible on the page; small with diamonds CRW4TA0035 ₩10,500,000; XL automatic CRWSTA0053 ₩9,350,000. data.js does not say which size. | <https://www.cartier.com/ko-kr/watches/all-collections/tank/> | 2026-12-21 | CORRECTION |
| spec: 케이스/스트랩 | 스틸 / 가죽 | Steel case, leather strap (Large CRWSTA0108). | <https://www.cartier.com/ko-kr/watches/all-collections/tank/> | 2026-12-21 | OK |

### `cartier-santos-medium` (Cartier Santos de Cartier Medium)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Santos de Cartier Medium | 산토스 드 까르띠에 워치, medium. | <https://www.cartier.com/ko-kr/%EC%8B%9C%EA%B3%84/%EC%BB%AC%EB%A0%89%EC%85%98/%EC%82%B0%ED%86%A0%EC%8A%A4-%EB%93%9C-%EA%B9%8C%EB%A5%B4%EB%9D%A0%EC%97%90/> | 2026-12-21 | OK |
| nameKo | 산토스 드 까르띠에 미디엄 | Matches official naming. | <https://www.cartier.com/ko-kr/%EC%8B%9C%EA%B3%84/%EC%BB%AC%EB%A0%89%EC%85%98/%EC%82%B0%ED%86%A0%EC%8A%A4-%EB%93%9C-%EA%B9%8C%EB%A5%B4%EB%9D%A0%EC%97%90/> | 2026-12-21 | OK |
| price | ₩11,000,000 | **₩13,100,000** for 산토스 드 까르띠에 워치, medium, steel, automatic (CRWSSA0029 / CRWSSA0107). Evidence: official-page, confidence high. Official KR page; both medium steel references ₩13,100,000. | <https://www.cartier.com/ko-kr/%EC%8B%9C%EA%B3%84/%EC%BB%AC%EB%A0%89%EC%85%98/%EC%82%B0%ED%86%A0%EC%8A%A4-%EB%93%9C-%EA%B9%8C%EB%A5%B4%EB%9D%A0%EC%97%90/> | 2026-12-21 | CORRECTION |
| spec: 브레이슬릿 | 스틸, 교체형 | Interchangeable steel bracelet plus leather strap. | <https://www.cartier.com/ko-kr/%EC%8B%9C%EA%B3%84/%EC%BB%AC%EB%A0%89%EC%85%98/%EC%82%B0%ED%86%A0%EC%8A%A4-%EB%93%9C-%EA%B9%8C%EB%A5%B4%EB%9D%A0%EC%97%90/> | 2026-12-21 | OK |

### `rolex-datejust-36` (Rolex Datejust 36)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Datejust 36 | 데이트저스트 36. | <https://www.rolex.com/ko-kr/watches/datejust/m126234-0061> | 2026-12-21 | OK |
| nameKo | 데이트저스트 36 | Matches official Korean naming. | <https://www.rolex.com/ko-kr/watches/datejust/m126234-0061> | 2026-12-21 | OK |
| price | ₩12,000,000 | **₩15,630,000** for 126234-0061: White Rolesor (steel + white gold), fluted bezel, Jubilee, white dial. Evidence: official-snippet, confidence medium. Search-engine excerpt of the official KR page (page 403; snapshot date unknown). Rolex raised KR prices in Jan and June 2026 (GQ Korea), so the snippet may be pre-June. The fluted-bezel spec in data.js implies a Rolesor model like this one; an all-steel smooth-bezel 126200 was shown at ₩12,910,000. | <https://www.rolex.com/ko-kr/watches/datejust/m126234-0061><br><https://gqkorea.co.kr/2026/12/11/%ed%95%98%eb%a3%bb%eb%b0%a4%ec%97%90-407%eb%a7%8c-%ec%9b%90-%ec%83%81%ec%8a%b9-%ec%98%ac%ed%95%b4-%ea%b0%92%ec%9d%b4-%ea%b0%80%ec%9e%a5-%eb%a7%8e%ec%9d%b4-%ec%98%a4%eb%a5%b8-%ec%8b%9c%ea%b3%84-5/><br><https://www.rolex.com/ko-kr/watches/datejust/m126200-0026> | 2026-12-21 | CORRECTION |
| spec: 베젤 |  | Official page: the fluted bezel on Datejust 36 is always gold (so not an all-steel watch). | <https://www.rolex.com/ko-kr/watches/datejust/m126234-0061> | 2026-12-21 | OK |

### `rolex-submariner-date` (Rolex Submariner Date)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Submariner Date | 서브마리너 데이트. | <https://www.rolex.com/ko-kr/watches/submariner/all-models> | 2026-12-21 | OK |
| nameKo | 서브마리너 데이트 | Matches official Korean naming. | <https://www.rolex.com/ko-kr/watches/submariner/all-models> | 2026-12-21 | OK |
| price | ₩14,500,000 | **₩18,340,000** for 126610LN, Oystersteel, black dial, 41 mm. Evidence: official-snippet, confidence medium. Search-engine excerpt of the official KR all-models page (page 403; snapshot date unknown). GQ Korea (2026-12-11): Rolex raised KR prices in Jan and June 2026; the no-date steel Submariner went 1,470만 -> 1,554만원 in January. | <https://www.rolex.com/ko-kr/watches/submariner/all-models><br><https://gqkorea.co.kr/2026/12/11/%ed%95%98%eb%a3%bb%eb%b0%a4%ec%97%90-407%eb%a7%8c-%ec%9b%90-%ec%83%81%ec%8a%b9-%ec%98%ac%ed%95%b4-%ea%b0%92%ec%9d%b4-%ea%b0%80%ec%9e%a5-%eb%a7%8e%ec%9d%b4-%ec%98%a4%eb%a5%b8-%ec%8b%9c%ea%b3%84-5/> | 2026-12-21 | CORRECTION |
| spec: 케이스 | 스틸 | Oystersteel. | <https://www.rolex.com/ko-kr/watches/submariner/all-models> | 2026-12-21 | OK |

### `hermes-carre-90` (Hermès Carré 90 Silk Scarf)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Carré 90 Silk Scarf | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 까레 90 실크 스카프 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩820,000 | No KR price for a specific Carré 90 found. Newsis lists other 90 cm silk scarves: Bouquet Final 88만 -> 99만원; Petit Duc double face 109만 -> 121만원 (design-dependent). | <https://mobile.newsis.com/view/NISX20260105_0003465013> | 2026-12-21 | UNVERIFIED |

Note: Carré prices vary by design and print technique; pick a specific design to price.

### `hermes-twilly` (Hermès Twilly)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Twilly | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 트윌리 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩330,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `burberry-check-cashmere-scarf` (Burberry Check Cashmere Scarf)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Check Cashmere Scarf | Burberry's KR page features a '버버리 체크 캐시미어 스카프', but the classic fringed scarf was not visible in the listings checked. | <https://kr.burberry.com/c/burberry-world/heritage/made-in-uk-scarf> | 2026-12-21 | UNVERIFIED |
| nameKo | 체크 캐시미어 스카프 | '체크 캐시미어 스카프' appears on the official KR page. | <https://kr.burberry.com/c/burberry-world/heritage/made-in-uk-scarf> | 2026-12-21 | OK |
| price | ₩820,000 | Classic check cashmere scarf not visible. Official KR listings show related scarves: Slim (narrow) check cashmere ₩750,000; Reversible check cashmere ₩1,000,000; Gradient ₩940,000. | <https://kr.burberry.com/l/mens-accessories/scarves/cashmere/><br><https://kr.burberry.com/l/womens-accessories/scarves/cashmere/> | 2026-12-21 | UNVERIFIED |

### `goyard-saint-sulpice` (Goyard Saint-Sulpice Card Wallet)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Saint-Sulpice Card Wallet | Official 'Saint-Sulpice Card Wallet'. | <https://www.goyard.com/us_en/porte-cartes-saint-sulpice.html> | 2026-12-21 | OK |
| nameKo | 생쉴피스 카드지갑 | Not checked. | — | 2026-12-21 | UNVERIFIED |
| price | ₩620,000 | No KR price (Goyard does not sell online in Korea). US price $470 is not a KRW price. | — | 2026-12-21 | UNVERIFIED |
| spec: 소재/구성 | 코팅 캔버스, 가죽 / 카드 슬롯 | Goyardine canvas with calfskin; four card slots plus a central slot. | <https://www.goyard.com/us_en/porte-cartes-saint-sulpice-bandes-initiales-eco.html> | 2026-12-21 | OK |

### `montblanc-meisterstuck-cardholder` (Montblanc Meisterstück Card Holder)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Meisterstück Card Holder | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 마이스터스튁 카드 홀더 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩360,000 | No KR price found (montblanc.com returned 503). | — | 2026-12-21 | UNVERIFIED |

### `montblanc-meisterstuck-149` (Montblanc Meisterstück 149 Fountain Pen)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Meisterstück 149 Fountain Pen | Official KR URLs list 'Meisterstück Gold-Coated / Platinum-Coated 149 Fountain Pen'. Specify trim and nib. | <https://www.montblanc.com/kr/ko/collection/writing-instruments/meisterstuck/mb132112-meisterstueck-gold-coated-149-fountain-pen-f.html> | 2026-12-21 | OK |
| nameKo | 마이스터스튁 149 만년필 | KR pages returned 503; Korean display name not seen directly. | — | 2026-12-21 | UNVERIFIED |
| price | ₩1,500,000 | Regular 149 pages on the KR site show pre-order with no price (per search excerpts). Only the special 'The Origin Collection 149 M' showed ₩2,330,000 (special edition, not this item). | <https://www.montblanc.com/kr/ko/collection/writing-instruments/meisterstuck/mb131336-meisterstueck-the-origin-collection-149-fountain-pen-m.html> | 2026-12-21 | UNVERIFIED |

### `gucci-gg-marmont-card-case` (Gucci GG Marmont Card Case)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | GG Marmont Card Case | Retailers call it 'GG Marmont (leather) card holder'; Gucci's own naming not checked. | <https://www.mytheresa.com/kr/en/women/gucci-gg-marmont-leather-card-holder-black-p00368599> | 2026-12-21 | UNVERIFIED |
| nameKo | GG 마몽 카드 케이스 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩520,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

### `celine-triomphe-sunglasses` (Celine Triomphe Sunglasses)

| Field | Value in data.js | Finding | Source URL | Date checked | Status |
|---|---|---|---|---|---|
| name | Triomphe Sunglasses | Not found in this pass; Celine has several Triomphe sunglasses models, so specify one. | — | 2026-12-21 | UNVERIFIED |
| nameKo | 트리옹프 선글라스 | Not checked against an official page in this pass. | — | 2026-12-21 | UNVERIFIED |
| price | ₩620,000 | No KR price found. | — | 2026-12-21 | UNVERIFIED |

---

Method: web search and opening individual pages only, no crawling or scraping scripts. Resale, grey-market and replica sites (e.g. KREAM, VIVER, Bunjang), and third-party price trackers were not used as evidence. International retailers (Harrods, 24S, Mytheresa, HBX, Harvey Nichols) were used only to confirm product names or materials, never for Korean prices.
