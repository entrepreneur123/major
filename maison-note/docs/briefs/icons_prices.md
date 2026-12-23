# Task: prices and sizes the app still lacks
The app is a plain Korean information app about luxury goods. Your list holds items it already shows **without a price**. Find what each house's **own official site** says today, using only the **WebSearch** tool (load with ToolSearch `select:WebSearch`; mode "standard"). **Nothing may be invented**; a missing price is fine, a wrong one is not.

List file: tab-separated `id, brand, Korean name, English name, address of the page (may be empty), category/sub`.

## How
1. Search the house's own site in Korean first (`allowed_domains: ["<domain>"]`), e.g. `네버풀 MM 모노그램 가격 크기` on louisvuitton.com: the Korean site gives won. Put 2–3 items of the same kind into one search. If no won price comes, try once in English for the US price. 4–6 searches in the same turn. At most 110 searches in all; go on after one or two tries per item.
2. Write a line only when the result states the price (or size) of exactly this item: same name, same size, same material as far as the list tells. "from" prices, sale prices, prices of another size or metal, prices the text calls old or cached: leave them out. When two prices are given for the same thing and country: leave it out.
3. Only the house's own site counts. No shops, no resale, no press.
4. Append to your output file after every turn (Bash heredoc with quoted 'E').
5. Products of the same house you meet on the way that are not in `.work/icons/have.tsv` and have their own page: write them too, in the 12-field form of `.work/icons/BRIEF3.md` (read its "Output" part), into the same file.

## Output: exactly 6 fields, separated by ` | `, `-` when unknown
id | 크기 or 케이스 (Korean, cm/mm) | 소재 (Korean) | price amount | currency | code

- price: digits only (4500000 or 2450). code: a piece of the page's address (at least 6 characters, exactly as in the link, no percent signs) that occurs in this link only. A script compares price and size with the text of the same result and throws away what does not match.
- Example: `lv-neverfull-mm | 31 x 28 x 14 cm | 모노그램 캔버스 | 2930000 | KRW | M40995`

At the end reply in at most 5 lines: number of lines, houses covered, what gave nothing. No other report.
