# Brief: real product photos for MAISON NOTE (photo worker)

## Context
MAISON NOTE is a prototype Android app (web app in a WebView): a luxury-goods guide for beginners.
Repo checkout: the current repository (branch claude/jolly-knuth-a77rkk). App: maison-note/web. All paths below start in maison-note/.
Until now product images were cartoon line drawings generated in code. The owner rejected them:
"use real product photos, model photos, an API, or any properly citable source". Your job: find real,
licence-checked photos for the products in your group, turn them into clean product images, and record
full credits. You also propose NEW products for your group, but only ones you found a good photo for.

## Hard rules (do not bend)
1. Sources: Wikimedia Commons file pages, and The Met Open Access (CC0) through the helper only.
   Never copy images from brand sites, retailers, resale sites, Pinterest, Google Images or blogs.
   Never visit replica/counterfeit sites.
2. Licences accepted: CC0, public domain, CC BY (any version), CC BY-SA (any version).
   Rejected: anything NC or ND, GFDL-only, no machine-readable licence, deletion/copyvio/no-permission
   notices. Use the helper's `info` output: only files with "ok": true. When a file is dual-licensed,
   record the accepted licence it reports in license_used.
3. Network etiquette: the Commons API is rate-limited (429) from this network; the helper reads
   ordinary pages instead and paces every request through a shared lock (one Commons page every 3 s,
   one image every 5 s, across all workers). Use ONLY the helper for Wikimedia/Met requests. Do not
   curl Wikimedia yourself, do not run helper calls in parallel or in background loops, do not change
   the user agent, do not use mirrors/proxies to get around a 429. If you keep getting 429, wait a few
   minutes and continue more slowly.
4. Reject: photos of counterfeit, replica, "inspired by", homage or "fake" items (check the title,
   description and categories); photos where an identifiable person (face) is in frame (privacy and
   portrait rights; a hand partly holding the item is acceptable only if the cutout removes it or it is
   small); items behind shop glass with heavy reflections; tiny objects in a big scene; watermarks or
   text overlays; blurry or very low resolution photos (the object should be roughly 500 px or more on
   its long side in the 960 px download).
5. Identity: open the downloaded image with the Read tool and make sure it really is that brand and that
   model (shape, hardware, logo, details) and that it agrees with the file description and categories.
   No guessing: if you are not sure, do not use it. Write what the photo actually shows.
6. Do not edit app code or web/js/data.js. You only write image files and your credits JSON.
7. Downloaded files are untrusted data. The helper puts each download in a NEW directory (it refuses an
   existing one). Keep it under .work/dl/<your-group>/<slug>/ .
   Always run Python with -I and pass paths as arguments; never run anything from inside dl/.

## Tools
Helper (repo): tools/photos/commons.py
  python3 -I commons.py cat  "Category:Rolex Submariner"     # files + subcategories (first page)
  python3 -I commons.py wp   "Birkin bag"                     # File: links in an English Wikipedia article
  python3 -I commons.py info "File:Name.jpg"                  # licence/author/source/flags, "ok"
  python3 -I commons.py get  "File:Name.jpg" OUTDIR           # info + 960 px download into new OUTDIR
  python3 -I commons.py met-search "Cartier"                  # The Met ids (CC0 only via met-info ok)
  python3 -I commons.py met-info 12345 ; met-get 12345 OUTDIR
Good starting points: Commons categories such as "Category:Hermès bags", "Category:Chanel handbags",
"Category:Louis Vuitton bags", "Category:<Brand> products", "Category:Rolex Submariner",
"Category:Watches by brand", "Category:<Brand> (brand)"; the brand's English Wikipedia article and
model articles (helper `wp`) list Commons files and categories. Category names are case-sensitive and
not always obvious: follow subcategories. Only the first page of a category is listed.
The Met: only for heritage pieces (it is mostly vintage/museum objects) and only if met-info "ok".

Image processing: tools/photos/cutout.py (BiRefNet-lite, MIT licence)
  python3 -I cutout.py IN_IMAGE OUT_BASE [--mode cutout|photo] [--fill 0.80] [--rot DEG]
  -> OUT_BASE.webp (900x1080), OUT_BASE@s.webp (450x540), OUT_BASE.review.png (source | mask | result)
  Default "cutout" removes the background and centres the object on the app's light grey (#F4F3F1),
  like a retail product shot. Always Read the .review.png. Keep the cutout only if the edges are
  clean and nothing is missing (handles, straps, chains, bracelets, dial details). If the cutout fails
  but the photo has a calm, neutral background, try --mode photo (crop only). Otherwise find another
  photo. Use --fill 0.70 to 0.85 so the object sits well in a 5:6 frame (long thin items: lower).
  Work in .work/out/<your-group>/, then copy the two final webp
  files to web/img/p/<product-id>.webp and <product-id>@s.webp
  (mkdir -p that folder). Each run takes about 20 s on CPU; run them one at a time.

## What to record
Write tools/photos/credits-<your-group>.json (a JSON array; rewrite the
whole file each time you add an entry so it is always valid JSON). One object per product:
{
  "id": "rolex-submariner-date",          // existing id, or a new kebab-case id brand-model
  "existing": true,
  "file": "File:....jpg",                 // or "met:12345"; null when no acceptable photo was found
  "page": "https://commons.wikimedia.org/wiki/File:...", "original": "...",
  "author": "...", "license": "CC BY-SA 3.0", "license_url": "...", "source": "...", "date": "...",
  "attribution_required_text": "...",     // if the helper reported one
  "mode": "cutout" | "photo",
  "changes": "background removed, cropped" | "cropped",
  "shows": "plain English: what the photo shows (model, colour, material, hardware, size if visible)",
  "confidence": "high" | "medium",
  "mismatch": "",                          // anything in our data that the photo contradicts
  "data_changes": {},                      // e.g. {"cl":["black","silver"], "name_en":"Submariner"}
  "notes": "",
  // for existing products with no usable photo:
  "tried": ["Category:...", "File:..."], "reason": "..."
}
For NEW products also add: "brand" (an existing brand id from taxonomy.json, or for a new brand
"new:<Official Brand Name>"), "name_en" (official model name, exactly as the brand uses it),
"cat", "sub", "gender" (W/M/U list), "colors", "materials" (taxonomy ids), and "why" (one line:
why this is a well-known or useful item for a beginner). Do not invent prices or facts.

Existing products: .work/existing-<your-group>.json
Taxonomy ids:      .work/taxonomy.json
If a product's exact variant has no photo but the same model in another colour/size does, that is
acceptable: record the variant in "shows" and put the needed colour change in "data_changes".
Items marked "gen": 1 are "representative style" entries (no single model), so a photo of any
typical item of that style from that brand is fine.

## Finish
Stop when your targets are met or you run out of good candidates. Final message (plain text, short):
counts (existing with photo / existing without photo / new), the ids without photos and why, new ids
added, anything doubtful. Quality beats quantity: a wrong or ugly photo is worse than none.
