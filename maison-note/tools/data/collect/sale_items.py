#!/usr/bin/env python3
"""Which items of the catalogue are reduced TODAY in the brand's own online shop, and to what price.

  node tools/data/info.mjs items .work/items.json            the items of the app, with the address of their page
  python3 -I tools/data/collect/sale_items.py [seconds]      ask the shops -> .work/sale/raw/<host>.json

Only shops the brands run themselves, and only their public product list (products.json): price, price before the
reduction, sizes in stock. robots.txt is respected, one request at a time a shop, and a shop that answers 403 or 429
is left alone. An item is found by its address, never by its name. Nothing is written into the app here: sale_pick.py
decides what may be shown.
"""
import collections, json, os, pathlib, queue, re, sys, threading, time
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
os.chdir(HERE.parents[2])
import fetch, rob  # noqa: E402

fetch.UA = 'catalog-facts-check/1.0'
RAW = pathlib.Path('.work/sale/raw'); RAW.mkdir(parents=True, exist_ok=True)
LIMIT = float(sys.argv[1]) if len(sys.argv) > 1 else 540
T0 = time.time()
left = lambda: LIMIT - (time.time() - T0)
FEW = 5       # up to so many items: ask for each one; more: read the shop's list
PAGES = 40
ADDRESS = re.compile(r'https?://([^/]+)/((?:[a-z]{2}(?:[-_][a-z]{2})?/)?)(?:collections/[^/]+/)?products/([^/?#]+)', re.I)


def shops():
    by = collections.defaultdict(lambda: collections.defaultdict(set))
    for p in json.load(open('.work/items.json')):
        m = ADDRESS.match(p.get('src') or '')
        if m: by[m[1]][m[2]].add(m[3])
    return by


def variant(v, cents):
    n = lambda x: None if x in (None, '') else float(x) / (100 if cents else 1)
    return [v.get('title') or '', n(v.get('price')), n(v.get('compare_at_price')), bool(v.get('available'))]


def ask(host, markets):
    out = {'host': host, 'at': time.strftime('%Y-%m-%dT%H:%MZ', time.gmtime()), 'items': {}, 'cur': {}, 'log': []}
    try: robots = fetch.get(f'https://{host}/robots.txt', 12)[2]
    except Exception as e:
        if re.search('403|429', str(e)): out['log'].append(f'robots {e}'); return out
        robots = ''
    may = lambda path: not robots or rob.allowed(robots, f'https://{host}/{path}', 'catalog-facts-check')[0]

    def get(path):
        if not may(path): out['log'].append(f'robots.txt: {path[:60]}'); return None
        try:
            text = fetch.get(f'https://{host}/{path}', 25)[2]
            return json.loads(text) if text[:1] in '{[' else None
        except Exception as e:
            out['log'].append(f'{path[:50]} {str(e)[:50]}')
            if re.search('403|429', str(e)): raise PermissionError(host)
            return None
        finally: time.sleep(.8)

    try:
        for pre, handles in markets.items():
            want = set(handles)
            if len(want) > FEW:
                for n in range(1, PAGES + 1):
                    if left() < 5: out['log'].append('time'); out['cut'] = 1; return out
                    d = get(f'{pre}products.json?limit=250&page={n}')
                    rows = (d or {}).get('products') or []
                    for x in rows:
                        if x['handle'] in want:
                            out['items'][pre + x['handle']] = [variant(v, False) for v in x['variants']]; want.discard(x['handle'])
                    if not rows or not want or len(rows) < 30: break  # some shops cap a page below 250
                out['log'].append(f'{pre} {len(handles) - len(want)} of {len(handles)} in {n} pages')
            else:
                for h in sorted(want):
                    if left() < 5: out['cut'] = 1; return out
                    d = get(f'{pre}products/{h}.js')
                    if d and d.get('variants'): out['items'][pre + h] = [variant(v, True) for v in d['variants']]
            if any(b and a and b > a for vs in out['items'].values() for _, a, b, _ in vs):  # a reduction somewhere: in which money?
                if left() > 5:
                    c = get(f'{pre}cart.js')
                    out['cur'][pre] = (c or {}).get('currency')
    except PermissionError: out['stop'] = 1
    return out


def main():
    by = shops(); q = queue.Queue()
    for h in sorted(by, key=lambda h: -sum(map(len, by[h].values()))):
        f = RAW / f'{h}.json'
        if f.exists() and '--again' not in sys.argv and time.time() - f.stat().st_mtime < 20 * 3600: continue
        q.put(h)
    total = q.qsize(); done = []

    def work():
        while left() > 8:
            try: h = q.get_nowait()
            except queue.Empty: return
            try: r = ask(h, by[h])
            except Exception as e: r = {'host': h, 'items': {}, 'cur': {}, 'log': [f'broke: {e}']}
            if not r.get('cut'): (RAW / f'{h}.json').write_text(json.dumps(r, ensure_ascii=False))
            low = sum(any(b and a and b > a for _, a, b, _ in vs) for vs in r['items'].values()); done.append(h)
            print(f'{h:38}{len(r["items"]):5} read {low:5} reduced  {r["cur"]} {"" if r["items"] else r["log"][-1:]}', flush=True)
    threads = [threading.Thread(target=work, daemon=True) for _ in range(24)]
    for t in threads: t.start()
    for t in threads: t.join(max(1, left() + 30))
    print(f'{len(done)} of {total} shops asked, {q.qsize()} left')


if __name__ == '__main__': main()
