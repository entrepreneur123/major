#!/usr/bin/env python3
"""Shops on Shopify put pictures up anew now and then: the address changes and the app shows a logo. This reads the
present addresses from the shop's own product data and puts them in place of the dead ones.

  python3 -I tools/data/collect/pics_again.py <house> [seconds]     -> tools/photos/official.json

Only pictures of the same name are taken over (the name without the shop's own number at its end), so a picture never
changes its kind; items without such a picture are listed. One request at a time, robots.txt respected.
"""
import json, os, pathlib, re, sys, time, urllib.parse as up
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); os.chdir(HERE.parents[2])
import fetch, rob  # noqa: E402

fetch.UA = 'catalog-facts-check/1.0'
house = sys.argv[1]; limit = float(sys.argv[2]) if len(sys.argv) > 2 else 55; T0 = time.time()
UUID = r'_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
name = lambda u: re.sub(UUID, '', up.unquote(u.split('?')[0].rsplit('/', 1)[-1])).rsplit('.', 1)[0].lower()
F = pathlib.Path('tools/photos/official.json'); O = json.loads(F.read_text())
KEEP = pathlib.Path(f'.work/pics_again_{house}.json'); seen = json.loads(KEEP.read_text()) if KEEP.exists() else {}
L = [p for p in json.load(open('.work/items.json')) if p['b'] == house and '/products/' in p['src'] and any('shopify' in x[0] or '/cdn/shop/' in x[0] for x in O.get(p['id'], []))]
robots = {}
for p in L:
    if p['id'] in seen or time.time() - T0 > limit: continue
    u = p['src'].split('?')[0]; host = up.urlparse(u).netloc
    if host not in robots: robots[host] = fetch.get(f'https://{host}/robots.txt', 15)[2]
    if not rob.allowed(robots[host], u + '.json', 'catalog-facts-check')[0]: continue
    try: seen[p['id']] = [x['src'] for x in json.loads(fetch.get(u + '.json', 20)[2])['product']['images']]
    except Exception as e:
        code = getattr(e, 'code', 0); seen[p['id']] = None
        if code in (403, 429): del seen[p['id']]; print('refused', code); break
    time.sleep(.25)
KEEP.write_text(json.dumps(seen))
left = [p['id'] for p in L if p['id'] not in seen]; new = same = 0; lost = []
if not left:
    for p in L:
        now = {name(x): x.split('?')[0] for x in reversed(seen[p['id']] or [])}; out = []
        for v in O[p['id']]:
            got = now.get(name(v[0]))
            if got: new += got != v[0].split('?')[0]; same += got == v[0].split('?')[0]; out.append([got + '?width={w}', *v[1:]])
        if out: O[p['id']] = out
        else: lost.append(p['id'])
    F.write_text(json.dumps(O, ensure_ascii=False, indent=0))
print(house, len(L), 'items,', len(left), 'left to read; addresses renewed', new, 'as before', same, '; no picture of that name', len(lost), lost[:6])
