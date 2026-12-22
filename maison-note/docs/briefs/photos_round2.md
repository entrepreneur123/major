# Photo round 2 for MAISON NOTE (read docs/briefs/photos.md first; this file overrides it where they differ)

First read docs/briefs/photos.md completely: rules on sources, licences,
identity checks, network pacing, helper and cutout tools all still apply (repo helper paths unchanged).

What changed since that brief
- The catalogue is now tools/data/catalog/*.products.jsonl (one JSON object per line: id, b = brand id,
  n = official name, k = Korean name, c = category, s = type, cl = colours, es = editor score, gen).
  It is still growing while you work: other workers append to it. Re-read it about every 15 products.
- 50 items already have photos: skip ids for which web/img/p/<id>.webp exists.
- Items without a photo are now shown with the brand logo, so a missing photo is acceptable and a wrong
  or ugly one is not. But the owner wants as many real photos as possible: aim for 60-90 good ones in
  your group. Go for breadth: high "es" items and brands that have no photo at all first.
- Search efficiently: start from Commons categories of a brand or model (`cat "Category:Omega Speedmaster"`,
  `cat "Category:Perfume bottles"`, `cat "Category:Montblanc"` ...), list what exists, then match what exists
  to catalogue items, rather than looking for each item one by one.
- A photo must show the SAME MODEL LINE as the catalogue item. If size, colour, reference or generation
  differs, that is fine but write it in "note_ko" (one short Korean sentence in 해요체 for the reader, e.g.
  "사진은 1990년대 모델이에요." / "사진은 다른 색상이에요."). If it is a different model, do not use it.
- If you find a good photo of a well-known product of a roster brand (tools/data/catalog/roster.json) that
  is NOT in the catalogue, you may add it as a new product: append a line to
  tools/data/catalog/photo<yourgroup>.products.jsonl following the "Product line" and "Korean copy"
  sections of docs/briefs/catalogue.md exactly (valid ids are in
  web/js/tax.js; a source page you really opened goes in "src"; the price is only an estimate, never add
  pAt). Validate with `node tools/data/catalog.cjs check photo<yourgroup>`. At most 25 such additions.

Record: tools/photos/credits-r2<yourgroup>.json (JSON array, always valid; same
fields as in the old brief: id, file, page, original, author, license, license_url, source, date,
attribution_required_text, mode, changes, shows, confidence, plus note_ko, or "" when the photo matches).
Only list products that got a photo; keep a short list of ids you tried without success in your final report.
Use your own folders dl/r2-<yourgroup>/ and out/r2-<yourgroup>/. cutout.py: one run at a time, and if the
machine is busy it is slow, be patient. Delete nothing that is not yours. No git. No app code.
Work for at most about 2.5 hours or until good candidates run out, saving after every photo.

Final message, short plain text: number of photos, number of new products, brands covered, doubtful ones.
