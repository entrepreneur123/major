# Task: widen the range of the big houses with facts from their official sites

The app is a plain Korean information app about luxury goods. You collect many different current products of the houses in your list, using only the **WebSearch** tool (load with ToolSearch `select:WebSearch`; mode "standard"). **Nothing may be invented**: a missing fact is fine, a wrong one is not.

## How
1. For each house search its own site, mostly in **Korean** with `allowed_domains: ["<domain>"]`, e.g. `까르띠에 네크리스 옐로우 골드 다이아몬드 가격` on cartier.com: the Korean site then gives the official Korean names and prices in won. If a house has no Korean site, search in English (US site, USD). Go through its categories one after another (bags by type, small leather goods, shoes by type, coats/jackets/knits/dresses/shirts/pants, scarves, belts, hats, sunglasses, rings, earrings, necklaces, bracelets, watches by collection, perfume, home …) and its known lines by name. Send 4–6 searches in the same turn.
2. From every result write **every product that has its own page among the links** and that is not yet in `.work/icons/have.tsv` (brand id, Korean name, English name; grep it once per house). Aim at 4–8 products per search. Category pages, lookbooks and stories are not products. The same product in other colours or countries = one line (list the colours; prefer the Korean page, then US).
3. Only the house's own site counts. No shops, no resale, no Wikipedia.
4. Append to your output file after every turn (Bash heredoc with quoted 'E'), so nothing is lost. Use your own private file names in the scratchpad if you need helpers.

6. **Details matter this time.** For every product try to have material and size: put words such as `소재 크기 cm`, `dimensions`, `case diameter mm` into the query, and prefer products for which the text states them. A product with only a name is worth little: write it only when at least one of material, colour, size or price is stated for it.
7. Read the kind from the product itself, not from one syllable of its name (a 슬립온 is a shoe, not a lip product). For shoes choose the exact kind (sneakers, loafer, ankle, boots, pumps, sandals …), for bags the exact kind (tophandle, tote, shoulder, chain, crossbody, hobo, bucket …).
8. Prices reduced in a sale are not list prices: leave them out.

## Output: one product per line, fields separated by ` | ` (space, bar, space), exactly 12 fields, `-` when unknown
brand id | category/sub | gender W, M or U | Korean name | official English (or original) name | 소재 (Korean) | 크기 or 케이스 (Korean, cm/mm) | colour ids, comma separated | material ids, comma separated | price amount | currency | code

Example:
cartier | jewelry/necklace | W | LOVE 네크리스, 다이아몬드 2개 | LOVE necklace, 2 diamonds | 18K 옐로 골드, 다이아몬드 | - | gold | yg,diamond | 4490000 | KRW | CRB7219500
saint-laurent | bag/crossbody | W | 스몰 크로스바디 백 스무스 가죽 | Saint Laurent small crossbody bag in smooth leather | 스무스 가죽 | - | black | leather | 1900 | USD | 8210032R20E1000

- brand ids: `.work/icons/brands.tsv`; category, colour and material ids: `.work/icons/ids.txt` (use only those).
- Korean name: as on the Korean site; if only an English page exists, the usual Korean spelling. No brand name in front unless it belongs to the name, no "[NEW]", at most 48 characters, must contain Hangul. Do not add adjectives.
- English name: as on the site; if only a Korean page exists, a plain literal English form of the name. At most 90 characters.
- price: only when the result text states the price of exactly this product on the house's own site; digits only (6100 or 24.95). Otherwise `-` for amount and currency. When two different prices are given for the same product and country, `-`.
- code: a piece of the product page's URL (at least 6 characters: item number or the last words of the address, exactly as in the link, no percent signs) that occurs in this link only. A script looks the address up in your search results and compares price and size with the text of the same result; lines that do not match are thrown away.
- No celebrity names, rankings, resale talk, or effect claims.

At the end reply in at most 5 lines: number of lines, houses covered, houses with poor results. No other report.
