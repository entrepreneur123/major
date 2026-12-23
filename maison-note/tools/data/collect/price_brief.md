# Find the current list price of well-known luxury items (facts only)

Input: a JSONL file, one item a line: id, brand, c (category), name, ko (Korean name), spec, page (a page we know about it).
Output: `/home/user/major/maison-note/.work/pr/<letter>.out.jsonl`, one line per item, written as you go:
`{"id":"…","p":<number>,"cur":"KRW|USD|EUR|GBP|AUD|CHF|JPY","size":"50ml / 25cm / … or empty","url":"<page that shows the price>","quote":"<the exact words on that page/search text with the price>","when":"2026-12","kind":"brand|retailer|news"}`
or `{"id":"…","p":null,"why":"short reason"}`.

Order of preference: (1) Korean list price in won: the brand's Korean site, or a Korean news article of 2026 (or late 2025) that states the price of exactly this model; (2) the brand's own site in USD / EUR / GBP; (3) an authorised retailer's full price (Sephora, Nordstrom, Bloomingdale's, Selfridges, Mecca, Lookfantastic, Mytheresa, SSENSE, Net-a-Porter …) – the full price, never a sale price.

Rules – the most important thing is that nothing is wrong:
- Exactly the same model, size and material as the item (a perfume: state the size the price is for; prefer the size in our spec, else 100 ml, else 50 ml). If the name covers several versions (e.g. a "Kelly" in many sizes), give the price of the version in our spec, or of the smallest/most usual one and say which in "size".
- Never guess, never average, never convert a currency, never take second-hand / auction / reseller prices (Fashionphile, The RealReal, Vestiaire, Chrono24, eBay, StockX, Farfetch resale, Rebag …), never take prices older than October 2025. No price found after about two tries: p null and go on.
- The number must be literally in the text you saw; copy that text into "quote".
- Use WebSearch (mode "standard") first – one search can serve several items of one brand; use WebFetch only for a page that is likely to show the price. A page that answers 403/429 or a captcha: leave it, do not try to get round it. Do not download pictures. Do not touch any other file of the project. Do not commit anything.
- Do several searches at once in one turn to save time. Aim to finish in about 15 minutes; a partly filled file is fine.

Your last message: only the number of prices found and the number of nulls.
