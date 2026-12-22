# Evidence: catalogue group "wear" (shoes, accessories, travel)

Checked: 2026-12-22 (UTC). Worker: catalogue / wear. Inputs: `tools/photos/credits-wearacc.json`, `tools/photos/credits-shoes2.json` (records with `"existing": false`).
Outputs: `new-products-wear.json` (8 products), `new-brands-wear.json` (5 brands). data.js was not edited. `node tools/data/merge.cjs --dry` reported 0 problems.

## Summary

| id | brand | gen | price (KRW) | price status | photo vs entry |
|---|---|---|---:|---|---|
| prada-americas-cup-high | prada | no | 1,440,000 | **CHECKED** (official KR page opened) | photo = high-top version (introduced 2002, not on the KR site now); price = current low-top base model |
| thombrowne-tb001 | thom-browne | 1 | 1,220,000 | **CHECKED** (official KR page opened) | photo = older TB-001 (not sold now); price = current Titanium Round Sunglasses UES119A |
| louboutin-pigalle-plato | christian-louboutin (new) | 1 | 1,700,000 | **UNVERIFIED** (example) | photo = Pigalle Plato 120 (2011), no longer sold |
| louboutin-altadama | christian-louboutin (new) | 1 | 1,700,000 | **UNVERIFIED** (example) | photo = Altadama 140 (2011), no longer sold |
| jimmy-choo-clue | jimmy-choo (new) | 1 | 1,500,000 | **UNVERIFIED** (example) | photo = Clue (around 2011), no current listing found |
| tods-suede-tassel-loafer | tods (new) | 1 | 1,000,000 | **UNVERIFIED** (example) | exact model unknown (sole not visible) |
| balenciaga-triple-s | balenciaga (new) | no | 1,600,000 | **UNVERIFIED** (example) | current model line; photo colourway silver/grey/red |
| rimowa-original | rimowa (new) | no | 2,300,000 | **UNVERIFIED** (search-engine excerpt of the official KR page only) | photo = Topas (pre-2018 name of Original); size not stated in the photo source |

Dropped on the coordinator's instruction (no entry written): `st-dupont-lighter`, `balenciaga-defender`, `pelikan-souveran-m800`. No S.T. Dupont or Pelikan brand written.

Prices checked: 2 of 8. Examples (no pAt/pSrc, the app shows them as 예시 정가): 6 of 8.

Access notes: Prada KR and Thom Browne KR pages opened normally. rimowa.com, balenciaga.com, tods.com, jimmychoo.com and us.christianlouboutin.com returned HTTP 403 to automated requests; christianlouboutin.com/kr_ko/ redirects to the US store (Louboutin has no Korean online store). I did not try to get around the 403s. No dated Korean news report with a current price was found for Louboutin, Jimmy Choo, Tod's, Balenciaga (Triple S) or Rimowa (latest found: 2023).

---

## Products

### prada-americas-cup-high (non-gen)
- **Name**: n "Prada America's Cup Sneakers", k "프라다 아메리카 컵 스니커즈": the Korean name Prada KR uses for the America's Cup sneakers (e.g. product 4P723_3LK7_F02ZT, PS906_3LK7_F02ZT). Source: https://www.prada.com/kr/ko/mens/shoes/americas-cup/c/10297KR (page title "남성 Prada America's Cup 스니커즈 | 프라다 - 대한민국"), opened 2026-12-22.
- **Is the photo's model sold?** The KR men's America's Cup category (same URL, 2026-12-22) lists only low-tops: "프라다 아메리카 컵 페이턴트 가죽 및 기능성 소재 스니커즈" and "프라다 아메리카 컵 오리지널 스니커즈" at ₩1,440,000, and the configurable "프라다 아메리카 컵 스니커즈" (strap / lace-up, AC Factory) at ₩1,620,000. No high-top. The entry is named after the line, not the high-top; the note says the photo is the high-top version.
- **Price ₩1,440,000: CHECKED.** https://www.prada.com/kr/ko/p/%ED%94%84%EB%9D%BC%EB%8B%A4-%EC%95%84%EB%A9%94%EB%A6%AC%EC%B9%B4-%EC%BB%B5-%ED%8E%98%EC%9D%B4%ED%84%B4%ED%8A%B8-%EA%B0%80%EC%A3%BD-%EB%B0%8F-%EA%B8%B0%EB%8A%A5%EC%84%B1-%EC%86%8C%EC%9E%AC-%EC%8A%A4%EB%8B%88%EC%BB%A4%EC%A6%88/4E3400_ASZ_F0002_F_G000 , opened 2026-12-22: "프라다 아메리카 컵 페이턴트 가죽 및 기능성 소재 스니커즈 ₩ 1.440.000", colour 블랙, product code 4E3400_ASZ_F0002_F_G000 (JSON-LD price "1440000.00", KRW). This is the closest current version (black, low-top, no strap), not the high-top in the photo; pSrc says "현행 로우탑 페이턴트 가죽 모델".
- **Spec**: same page: "어퍼: 페이턴트 가죽 및 기능성 소재", "텅과 솔에 프라다 리네아 로사 로고", "가볍고 유연한 40mm 러버 솔", "주 소재: 송아지 가죽". Strap page (4P723_3LK7_F02ZT, en): "Soft yet durable leather and innovative, breathable bike fabric".
- **Facts in the note**: Prada's own timeline on the KR category page: 1997 "루나 로사 팀의 요구에 따라 1997년에 ... 대표적인 스니커즈를 디자인"; 1999 SS campaign debut; 2002 "새로운 하이탑 및 스트랩 여밈이 있는 로우탑 스니커즈가 등장". Photo (credits): black leather, silver-grey mesh, ankle hook-and-loop strap, red Linea Rossa tab.
- Materials: `leather`, `mesh` (new taxonomy id; photo shows mesh panels).

### thombrowne-tb001 (gen 1)
- **Name**: n "Titanium Round Sunglasses", k "티타늄 라운드 선글라스": Thom Browne's current product name on the KR site. Generic name because the photo model TB-001 is not sold now.
- **Is TB-001 sold?** Thom Browne store search (https://www.thombrowne.com/search/suggest.json?q=UES001, 2026-12-22) returns only "LIMITED EDITION ACETATE AND TITANIUM ROUND SUNGLASSES" (UES001L-G0003-712, ₩4,500,000 on the KR page, US$2,790): described as "톰 브라운의 아이코닉한 아이웨어 스타일을 재해석한 리에디션 모델로, 중세기 안전 고글에서 영감" with "펀칭 처리된 스테인리스 스틸 사이드 실드" and 18K gold plating. That is a limited gold re-edition, not the grey/navy TB-001 in the photo. A retailer (Leidmann, via search excerpt) calls it a 500-piece re-edition of the TB-001 shape. The regular TB-001 was not found in the current catalogue.
- **Price ₩1,220,000: CHECKED** for the closest current equivalent. https://www.thombrowne.com/ko-kr/products/titanium-round-sunglasses-ues119a-g0001-046 , opened 2026-12-22: "티타늄 라운드 선글라스 ₩1,220,000", "실버 티타늄 플레이트, 다크 그레이 렌즈, 라운드 쉐입, 시그니처 4-바, 스트라이프 에나멜 템플 팁", "렌즈 폭: 52mm", "티타늄 100%", "일본에서 제조", code UES119A-G0001-046; compare_at_price null (not a sale price). Other current round model: UES935A-G0001-005 ₩1,070,000 (https://www.thombrowne.com/ko-kr/products/titanium-round-sunglasses-ues935a-g0001-005).
- **Material `titanium`**: current model is 100% titanium (above). Photo model: uploader lists TB-001C-T-48; an eBay listing names "TB-001B T ... Round Titanium" (search excerpt), so T is probably titanium (not confirmed for the photo pair).
- Colours from the photo (credits): navy rims, grey/silver metal.

### louboutin-pigalle-plato (gen 1)
- **Name**: n "Pointed-Toe Platform Pumps", k "포인티드 토 플랫폼 펌프스" (generic). Photo: Pigalle Plato 120 in red patent ("coquelicot"), uploader's own photo, 2011.
- **Is it sold?** Not found in the current catalogue. Louboutin's official KSA store (Shopify; the KR address redirects to the US store, which returns 403): https://sa.christianlouboutin.com/collections/la-pigalle (checked 2026-12-22) lists "La Pigalle" (100 mm, e.g. red patent 3260751r95a, 4,800 SAR: "sharply pointed ... toe", "100 mm stiletto heel", "Empire red patent calf leather"), La Pigalle Strass, La Pigalle Follies Strass (85 mm), La Pigaletta, La Pigalle Booty. Store search for "pigalle plato" returns no Plato version. Press: FashionUnited, "Christian Louboutin presents its Fall 2026 collection" (2026-04-28): the Pigalle returns as "La Pigalle". The note's sentence "피갈 라인은 2026년 굽 100mm의 라 피갈로 다시 나왔어요" rests on these two sources.
- **Closest current equivalents**: La Pigalle 100 (same line, no platform, 4,800 SAR) and Hot Chick Alta 120 (pointed platform pump, 120 mm, patent calf, 5,300 SAR): https://sa.christianlouboutin.com/collections/platforms .
- **Price ₩1,700,000: UNVERIFIED (example).** No Korean official store, no dated Korean news report found. Rough basis only: KSA 5,300 SAR incl. 15% VAT. Do not show as checked.
- **Spec**: heel 120 mm from the model name (Louboutin's number = heel height in mm; resale listings, e.g. https://www.fashionphile.com/products/christian-louboutin-patent-pigalle-plato-120-pumps-35-fluo-souris-craie-283902 ); red lacquered sole is the house signature (Wikipedia, Christian Louboutin: first red soles 1992 or 1993). The red sole itself is not visible in this photo (the shoe is red all over).

### louboutin-altadama (gen 1)
- **Name**: n "Platform Pumps", k "플랫폼 펌프스" (coordinator's suggested generic name). Photo: black patent stiletto pumps with red soles, uploader's own photo 2011, model "Altadama 140".
- **Is it sold?** No. KSA official store search for "altadama" (2026-12-22) returns only other "Alta" models (Rosalie Alta, Just Nothing Alta, Loubi Queen Alta, Hot Chick Alta, Fannylove Alta, Pavlova Booty Alta). Resale listings only: e.g. https://www.yoogiscloset.com/cl0615c-christian-louboutin-red-vinaccia-eel-skin-altadama-platform-peep-toe-140-pumps-size-6-5.html ("Altadama platform peep toe 140").
- **Closest current equivalent**: a current 120–150 mm Louboutin platform pump (Hot Chick Alta 120, 5,300 SAR; Rosalie Alta 150, 5,300 SAR on the KSA store).
- **Price ₩1,700,000: UNVERIFIED (example)**, same basis as above.
- **Spec**: 140 mm heel and front platform from the model name and resale listings ("Altadama platform peep toe 140"). Peep toe not stated in the entry because the toe is not visible in the photo.

### jimmy-choo-clue (gen 1)
- **Name**: n "Platform Slingback Pumps", k "플랫폼 슬링백 펌프스" (coordinator's suggested generic name). Photo: black elaphe peep-toe platform slingbacks, rear view, sole stamped "JIMMY CHOO LONDON", uploader's own photo 2011, model "Clue".
- **Is it sold?** No current listing found. jimmychoo.com returned 403. Search for "Jimmy Choo Clue" found only resale listings: https://www.bagborroworsteal.com/mobile/shoes/jimmy-choo-tie-dye-clue-slingbacks---size-8.5-/-38.5/61689//0 ("Heel: 4.5" (115mm) Platform: .75" (20mm)", per search excerpt) and https://www.1stdibs.com/fashion/clothing/shoes/jimmy-choo-black-satin-clue-peep-toe-platform-slingback-sandals-size-39/id-v_26426572 . A current platform peep-toe style is Ziva 120 (120 mm heel, 30 mm platform; Moda Operandi / Mytheresa, search excerpts), not checked further.
- **Price ₩1,500,000: UNVERIFIED (example).** No Korean official online store found; no dated Korean news report on Jimmy Choo prices found. Marketplace prices seen (11st, not acceptable evidence): 1,063,400–1,899,000원 for various pumps.
- **Spec**: 115 mm heel, 20 mm platform: uploader's description of the photo pair and the Bag Borrow or Steal listing of a Clue agree. Elaphe (snakeskin) from the uploader; mapped to `leather`.

### tods-suede-tassel-loafer (gen 1, as set by the photo worker)
- **Name**: n "Suede Tassel Loafers", k "스웨이드 태슬 로퍼" (generic; the uploader gives no model name; the sole is not visible, so Gommino vs leather sole cannot be told).
- **Price ₩1,000,000: UNVERIFIED (example).** tods.com returned 403; no dated Korean news report found. Marketplace reference only (not acceptable): SSG "고미노 로퍼 XXM22L0JV80RE0S611" 판매가 950,000원 (search excerpt, https://m.ssg.com/item/itemView.ssg?itemId=1000790616715 ).
- **Facts**: Gommino introduced 1979: Wikipedia, Tod's ("They introduced the "Gommino" leather suede loafers in 1979"). Spec (suede, moccasin stitching, leather tassels) is what the photo shows (credits record).
- Gender M: photo worker's judgement from the shape; Tod's also sells similar women's loafers.

### balenciaga-triple-s (non-gen)
- **Name**: n "Triple S Sneakers", k "트리플 S 스니커즈" (common Korean reading; balenciaga.com/ko-kr could not be opened, so the official Korean product name was not checked).
- **Still sold**: retailers list it in 2026 (e.g. Harrods US $1,150, Mytheresa IT €925; search excerpts 2026-12-22). Not confirmed on balenciaga.com (403).
- **Price ₩1,600,000: UNVERIFIED (example).** No Korean official page opened, no dated Korean news report found. Rough basis: 2026 US retail around $1,090–1,190 (third-party excerpts). KREAM "발매가" figures (1,369,000–1,480,000원) are older releases.
- **Facts**: Fall/Winter 2017 men's collection; in stores 21 September 2017; sole moulded from running, basketball and track shoe soles; logo and shoe size embroidered on the upper. Sources: https://www.fashion-press.net/news/33343 ("17年秋冬のバレンシアガメンズコレクション", "ランニングシューズ、バスケットボールシューズ、トラックシューズの3種類のスポーツソールから型を取った", "バレンシアガのロゴとシューズサイズの刺繍", "発売日：2017年9月21日"); https://i-d.co/?p=117956 ("unveiled on the autumn/winter 17", "available in stores worldwide on 21 September 2017").
- Materials: `mesh` (visible) and `leather` (photo worker: leather overlays on this pair). Spec says the overlay materials vary by version (current versions are sold as mesh with faux suede / faux leather, per retailer titles).
- Gender: `U` (sold in men's and women's sizing; credits said M+W).

### rimowa-original (non-gen)
- **Name**: n "Original Cabin", k "오리지널 캐빈". The Korean site uses "캐빈" for this model (search excerpts of https://www.rimowa.com/kr/ko/luggage-collection-original-cabin/92553004.html , title "캐빈"). Named after the base size because the price is for the Cabin; the photo source does not state the size.
- **Photo**: Topas (uploader, 2014). Topas became "Original" in the 2018 relaunch: https://hypebeast.com/2018/6/rimowa-aluminum-luggage-suitcase-redesign (Original/Essential redesign, new logo), https://bagaholicboy.com/2020/02/rimowa-the-difference-between-the-classic-cabin-the-original-cabin/ (Topas Cabin Multiwheel became the Original Cabin, search excerpt).
- **Price ₩2,300,000: UNVERIFIED.** Only a search-engine excerpt of the official KR page (Original Cabin silver 92553004 "₩2,300,000"); the page returned 403, so the snapshot date is unknown. Last dated news found: News1 / 파이낸셜뉴스 2023-07-27 (https://www.fnnews.com/news/202307271438441017): 오리지널 캐빈 169만원→194만원. Re-check before showing as checked.
- **Spec**: aluminium shell, multiwheel, TSA locks: official KR page excerpt ("외부 소재는 알루미늄", "멀티휠 시스템, TSA 인증 잠금장치"); 55 cm: Harrods product title "Original Cabin Suitcase (55cm) SILVER" (search result). The excerpt also gave 55 × 40 × 23 cm, 4.3 kg, 35 L, not used because the page could not be opened.
- **Grooves since 1950**: Wikipedia, Rimowa ("introduced parallel grooves to the aluminium shells of its suitcases" in 1950).
- Material id: `metal` (label 메탈(도금)) is the closest existing id; aluminium is not plated. Flag for the taxonomy owner.

---

## Brands (new)

| id | n | k | co | y | sources |
|---|---|---|---|---:|---|
| christian-louboutin | Christian Louboutin | 크리스찬 루부탱 | fr | 1991 | Wikipedia (Christian Louboutin): "he opened a Paris shoe salon in 1991", HQ Paris. Korean name: 보그 코리아 2016-04-07 "크리스찬 루부탱" (청담 플래그십), 레이디경향 2023-01-05 "크리스찬 루부탱, 더 현대 서울 팝업스토어". |
| jimmy-choo | Jimmy Choo | 지미추 | uk | 1996 | Wikipedia (Jimmy Choo Ltd): founded 1996, HQ London, owner Capri Holdings (since 2017). Korean name: 지미추코리아(유) (Korean subsidiary, Albamon company page excerpt); 마리끌레르 코리아 tag "지미추(Jimmy Choo)". |
| tods | Tod's | 토즈 | it | 1920 | Wikipedia (Tod's) infobox: 1920, founder Filippo Della Valle, HQ Sant'Elpidio a Mare. **Sources differ**: the article body says "the late 1920s", Tod's own history page says "early 1900s" (search excerpt; tods.com 403). Either way the era is heritage (before 1980). Korean name: 롯데인터넷면세점 brand page "토즈". |
| balenciaga | Balenciaga | 발렌시아가 | fr | 1917 | Kering (owner) brand page https://www.kering.com/en/houses/fashion-and-leather-goods/balenciaga/ : "founded by visionary dressmaker Cristóbal Balenciaga in Spain in 1917"; couture house at 10 Avenue George V, Paris, 1937. **Sources differ**: Wikipedia infobox says 1919 (San Sebastián). Used the owner's 1917. HQ Paris (Wikipedia). Korean name: 인사이트 "발렌시아가" article; common usage. |
| rimowa | Rimowa | 리모와 | de | 1898 | Wikipedia (Rimowa): "traces its origins to 1898, when Paul Morszeck established a luggage-making business in Cologne"; HQ Cologne (Richard-Byrd-Str. 13); LVMH agreed to buy 80% in October 2016; owner LVMH. Korean name: 이데일리 / 뉴스1 / 파이낸셜뉴스 articles "리모와". Polycarbonate line (Essential): Wikipedia/Wikiwand product list. |

Brand notes state only: founding year/place (above), Louboutin red soles (Wikipedia), Jimmy Choo pumps and sandals (brand known for them; no superlatives), Tod's Gommino 1979 (Wikipedia), Balenciaga Spain 1917 → Paris 1937 (Kering), Rimowa Cologne HQ and aluminium grooved cases (Wikipedia).

---

## Could not verify / for the main session
1. Six of eight prices are examples (UNVERIFIED). Rimowa ₩2,300,000 is probably right (official-page excerpt) but the page could not be opened.
2. `louboutin-pigalle-plato` was not flagged by the coordinator, but the Pigalle Plato is also no longer sold, so I wrote it as gen 1 with a generic name, the same way as Altadama and Clue.
3. Photo-caption suggestions (photo-notes.json style), if wanted:
   - prada-americas-cup-high: "사진은 발목 스트랩이 달린 하이탑 버전이에요. 가격은 현행 로우탑 기준이에요."
   - thombrowne-tb001: "사진은 사이드 실드가 달린 예전 모델 TB-001이에요."
   - rimowa-original: "사진은 2018년 이전 이름인 토파즈 시절 제품이고, 크기는 확인하지 못했어요."
   - louboutin-pigalle-plato / louboutin-altadama / jimmy-choo-clue: "사진은 2011년 무렵의 이전 스타일이에요."
4. Taxonomy: aluminium has no id (`metal` used).
