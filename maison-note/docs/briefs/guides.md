# Brief: MAISON NOTE guide copy (types, moods, ages, occasions)

App context: Korean luxury guide app, folder maison-note/ (read web/js/tax.js for all ids
and tools/data/catalog/base.products.jsonl for the tone used so far). The owner wants countless detailed
categories, each useful to a beginner. Write tools/data/catalog/guides.json :
{
 "types": { "<every one of the 131 sub-category ids>": {
     "d": "what this type is, one plain sentence (30-70 chars)",
     "look": ["3-4 concrete things to check when choosing (size, weight, closure, sole, lining, care ...)"],
     "vs": "one sentence on how it differs from the nearest type (id) ", "near": ["1-3 related sub ids"],
     "care": "one sentence on care or durability",
     "size": "one sentence on sizing / measurements when relevant, else omit" } },
 "moods": { "<24 ids>": { "d":"one plain sentence", "look":["3-5 key pieces or details"], "cl":[colour ids], "mt":[material ids], "avoid":"one sentence: how it goes wrong", "s":[4-7 sub ids that carry the mood], "near":[2 mood ids] } },
 "ages": { "<7 ids>": { "t":"short title (max 22 chars)", "d":"2 sentences on what people at this stage usually need (work, weddings, family events), framed as our suggestion, no stereotypes or statistics", "plan":[{"p":"price band id","t":"what to look at first within this budget"} x3], "s":[5-8 sub ids to start with], "m":[3-4 mood ids], "tip":"one practical sentence" } },
 "occasions": { "<17 ids>": { "d":"one sentence", "do":["3 checks"], "dont":"one sentence", "s":[5-8 sub ids], "m":[2-4 mood ids] } },
 "patterns": { "<16 ids>": {"d":"one plain sentence, with the origin or how it is made if you can confirm it"} },
 "materials": { "<49 ids>": {"d":"what it is, one sentence", "care":"one sentence", "wear":"how it ages / weak point, one sentence"} },
 "terms": [ 60-90 glossary entries beginners meet in luxury shops: {"k":"새들 스티치","e":"saddle stitch","d":"1-2 plain sentences","c":"cat id or null"} ],
 "firsts": [ 12-18 "처음이라면" guides: {"id","k":"첫 명품 가방 고르는 순서","steps":["4-6 short steps"],"f":{filter: keys c,s,lv,pr,a,o,m,g ; lists of tax ids}} ],
 "care": [ 12-16 short care/after-purchase guides (leather bag storage, cashmere washing, watch service interval, jewellery polishing, canvas, suede, patent, buying authentic from official stores, warranty cards, AS): {"id","k","steps":["3-6"],"src":"https URL when a factual claim (interval, method) comes from a page"} ]
}
Accuracy: general fashion knowledge must be correct; confirm anything technical (service intervals,
what caviar leather is, tanning, movement terms, gold purity) with WebSearch and put the URL in "src" for
that entry (optional field allowed everywhere). No made-up statistics, no medical claims.
Tone: plain Korean 해요체, concrete, short; no flowery or "AI-sounding" lines ("시간을 초월한", "~의
태도", "정답"), no resale/investment talk, no emoji, no arrows, no Chinese characters. Vary sentences.
Do not name products or prices (the app attaches items itself). No sub-agents, no git, no other files.
Validate with a small node script that every id in tax.js is covered and every id you reference exists.
Finish with a short report.
