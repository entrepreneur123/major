#!/usr/bin/env python3
"""Second reading of every item that sale_items.py found reduced: its own page data, which names the currency.

  python3 -I tools/data/collect/sale_check.py [seconds]      -> .work/sale/check/<host>.json

An item whose list price we know in won is asked for with the shop's Korean market (country=KR, or the /ko-kr/ address);
one we know in another currency as the shop shows it by default. sale_pick.py lets an item in only when this answer says
the same as the first one. Same manners as sale_items.py: robots.txt, one request at a time a shop, stop at 403 and 429.
"""
import collections, json, os, pathlib, queue, re, sys, threading, time
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE)); os.chdir(HERE.parents[2])
import fetch, rob  # noqa: E402

fetch.UA = 'catalog-facts-check/1.0'
OUT = pathlib.Path('.work/sale/check'); OUT.mkdir(parents=True, exist_ok=True)
LIMIT = float(sys.argv[1]) if len(sys.argv) > 1 else 100
T0 = time.time(); left = lambda: LIMIT - (time.time() - T0)
ADDRESS = re.compile(r'https?://([^/]+)/((?:[a-z]{2}(?:[-_][a-z]{2})?/)?)(?:collections/[^/]+/)?products/([^/?#]+)', re.I)

raw = {}
for f in pathlib.Path('.work/sale/raw').glob('*.json'):
    d = json.loads(f.read_text()); raw[d['host']] = d['items']
todo = collections.defaultdict(dict)
for p in json.load(open('.work/items.json')):
    m = ADDRESS.match(p.get('src') or '')
    if not m or p.get('end'): continue
    v = raw.get(m[1], {}).get(m[2] + m[3]) or []
    if any(x[1] and x[2] and x[2] > x[1] and x[3] for x in v): todo[m[1]][m[2] + m[3]] = bool(p.get('p') and not p.get('fp') and not p.get('np')) and not m[2]


def ask(host, items):
    f = OUT / f'{host}.json'
    d = json.loads(f.read_text()) if f.exists() else {'host': host, 'items': {}, 'log': []}
    try: robots = fetch.get(f'https://{host}/robots.txt', 12)[2]
    except Exception: robots = ''
    n = 0
    for key, won in items.items():
        if key in d['items']: continue
        if left() < 3: break
        pre, _, handle = key.rpartition('/')
        path = f"{pre + '/' if pre else ''}products/{handle}.json{'?country=KR' if won else ''}"
        if robots and not rob.allowed(robots, f'https://{host}/{path}', 'catalog-facts-check')[0]: d['log'].append(f'robots.txt: {path}'); continue
        try:
            text = fetch.get(f'https://{host}/{path}', 20)[2]; x = json.loads(text)['product'] if text[:1] == '{' else None
            if x: d['items'][key] = [time.strftime('%Y-%m-%dT%H:%MZ', time.gmtime()), x.get('product_type') or '', [[v['title'], float(v['price'] or 0), float(v.get('compare_at_price') or 0), v.get('price_currency')] for v in x['variants']]]
            else: d['log'].append(f'no data: {path}')
            n += 1
        except Exception as e:
            d['log'].append(f'{path[:60]} {str(e)[:50]}')
            if re.search('403|429', str(e)): d['stop'] = str(e)[:40]; break
        time.sleep(.6)
    f.write_text(json.dumps(d, ensure_ascii=False)); return f'{host} {n} read, {len(d["items"])}/{len(items)}' + (f' STOP {d["stop"]}' if d.get('stop') else '')


q = queue.Queue(); [q.put(h) for h in sorted(todo, key=lambda h: -len(todo[h]))]
def work():
    while left() > 4:
        try: h = q.get_nowait()
        except queue.Empty: return
        try: print(ask(h, todo[h]), flush=True)
        except Exception as e: print(h, 'failed', str(e)[:80], flush=True)
T = [threading.Thread(target=work, daemon=True) for _ in range(32)]
[t.start() for t in T]; [t.join(max(1, left() + 25)) for t in T]
print(sum(map(len, todo.values())), 'items in', len(todo), 'shops;', q.qsize(), 'shops left')
