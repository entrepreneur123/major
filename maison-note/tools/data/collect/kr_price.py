#!/usr/bin/env python3
"""Items whose list price we only know from abroad: the page of the same product number on the house's Korean site.

  python3 -I tools/data/collect/kr_price.py [seconds]   read -> .work/kr/pages/<house>/<id>.html
  python3 -I tools/data/collect/kr_price.py parse       -> .work/kr/found.json, taken in by sale_pick.py --fix

A house's foreign site strikes no price through on every page, so a "list price" from there can be a reduced one. The
Korean page names both. When there is none, the item's own page is read again; when that is gone too the price is taken
out ("not checked") rather than shown as a list price. One request at a time a site, robots.txt respected.
"""
import html, json, os, pathlib, re, sys, threading, time, urllib.parse as up
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
os.chdir(HERE.parents[2])
import fetch, rob  # noqa: E402

fetch.UA = 'catalog-facts-check/1.0'
W = pathlib.Path('.work/kr'); PAGES = W / 'pages'; SEEN = W / 'seen.json'
LAND = r'/[a-z]{2}-[a-z]{2}/'
KR = {  # house: address of the Korean page of the same product number
    'valentino': lambda u: re.sub(r'(www\.valentino\.com)' + LAND, r'\1/ko-kr/', u) if 'www.valentino.com' in u else None,
    'max-mara': lambda u: re.sub(r'//[a-z]{2}\.maxmara', '//kr.maxmara', u) if 'maxmara.com/p-' in u else None,
    'chloe': lambda u: re.sub(r'(chloe\.com)' + LAND, r'\1/ko-kr/', u) if 'www.chloe.com' in u else None,
    'jil-sander': lambda u: re.sub(r'(jilsander\.com)' + LAND, r'\1/ko-kr/', u) if 'www.jilsander.com' in u else None,
}
CODE = {'valentino': r'-([A-Z0-9]{9}_[A-Z0-9]{3})$', 'max-mara': r'/p-(\d{10,})', 'chloe': r'/([A-Z0-9]{12,})\.html', 'jil-sander': r'/([A-Z0-9]{12,})\.html'}
code = lambda b, u: (re.findall(CODE[b], up.unquote(u).split('?')[0]) or [''])[0]
num = lambda s: float(s.replace(',', ''))
SIGN = {'₩': 'KRW', '$': 'USD', '€': 'EUR', '£': 'GBP'}


def price(b, t):
    """(before, now, currency) of the page's own item, or None."""
    if b == 'valentino':
        shown = re.findall(r'pdpProductInformation__priceValue"[^>]*data-currency="([A-Z]{3})" data-price="([\d.]+)"', t)
        pairs = {(num(r), num(f)) for f, r in re.findall(r'final_price\\x22:\{.{0,160}?value\\x22:([\d.]+)\},\\x22regular_price\\x22:\{.{0,160}?value\\x22:([\d.]+)', t)}
        pairs = {x for x in pairs if shown and x[1] == num(shown[0][1])}
        return (*pairs.pop(), shown[0][0]) if len(pairs) == 1 else None
    if b == 'max-mara':
        m = re.search(r'pdp__info__header__price">\s*<div class="prices[^>]*>\s*<span class="prices__full[^"]*">\s*(₩|\$|€|£)\s*([\d,.]+)</span>(?:\s*<span class="prices__discount[^"]*">\s*(?:₩|\$|€|£)\s*([\d,.]+)</span>)?', t)
        return (num(m[2]), num(m[3] or m[2]), SIGN[m[1]]) if m else None
    m = re.search(r'class="prices(?: [^"]*)?"\s*>', t)  # Chloé, Jil Sander: old price struck through, then the one of today
    box = t[m.end():m.end() + 1800] if m else ''; at = box.find('class="sales"')
    if at < 0: return None
    now = re.search(r'(₩|\$|€|£)\s*([\d,.]+)', box[at:at + 700]); old = re.search(r'strike-through list.*?content="([\d.]+)"', box[:at], re.S)
    said = re.search(r'"@type":\s*"Offer",\s*"priceCurrency":\s*"([A-Z]{3})",\s*"price":\s*"([\d.]+)"', t)
    if not now or (said and num(said[2]) != num(now[2])): return None  # the page's data and its text must agree
    return (num((old or now)[1 if old else 2]), num(now[2]), SIGN[now[1]])


def want():
    skip = {json.loads(x)['id'] for x in open('tools/data/info/reduced.jsonl')}
    q = {}
    for p in json.load(open('.work/items.json')):
        u = KR[p['b']](p['src'].split('?')[0]) if p['b'] in KR and p.get('fp') and p['id'] not in skip and not p.get('end') else None
        if u and code(p['b'], u): q.setdefault(p['b'], []).append((p['id'], u, p['src'].split('?')[0]))
    return q


def read(b, l, seen, end):
    robots = {}
    for i, *pages in l:
        for u in pages:
            key = i + (' own' if u == pages[1] else '')
            if key in seen:
                if seen[key] == 'ok': break
                continue
            if time.time() > end: return
            host = up.urlparse(u).netloc
            if host not in robots: robots[host] = fetch.get(f'https://{host}/robots.txt', 15)[2]
            full = up.quote(up.unquote(u), safe='/:?=&-._~()+,')
            if not rob.allowed(robots[host], full, 'catalog-facts-check')[0]: seen[key] = 'robots'; continue
            try: _, where, t = fetch.get(full, 25)
            except Exception as e:
                if re.search('403|429', str(e)): print(b, 'stop', e); return
                seen[key] = str(e)[:40]; time.sleep(.8); continue
            time.sleep(.8)
            if code(b, where) != code(b, u): seen[key] = 'sent elsewhere'; continue
            (PAGES / b).mkdir(parents=True, exist_ok=True)
            (PAGES / b / f'{i}.html').write_text(f'{time.strftime("%Y-%m-%d", time.gmtime())}\t{u}\n{t}'); seen[key] = 'ok'; break


def parse():
    out = json.loads((W / 'found.json').read_text()) if (W / 'found.json').exists() else {}  # what is put right leaves the list, its page stays
    q = want(); seen = json.loads(SEEN.read_text())
    for b, l in q.items():
        for i, kr, own in l:
            f = PAGES / b / f'{i}.html'
            if not f.exists():
                if i in seen and i + ' own' in seen and seen[i + ' own'] != 'robots': out[i] = None
                continue
            head, t = f.read_text().split('\n', 1); at, u = head.split('\t'); x = price(b, t)
            if x and x[0] >= x[1] > 0: out[i] = dict(at=at, was=x[0], now=x[1], cur=x[2], u=u)
            else: print('no price read', b, i, u)
    (W / 'found.json').write_text(json.dumps(out, ensure_ascii=False, indent=0))
    ok = [x for x in out.values() if x]
    print(len(ok), 'priced,', sum(x['cur'] == 'KRW' for x in ok), 'in won,', sum(x['now'] < x['was'] for x in ok), 'reduced;', sum(x is None for x in out.values()), 'gone')


if __name__ == '__main__':
    W.mkdir(parents=True, exist_ok=True)
    if sys.argv[1:] == ['parse']: parse(); sys.exit()
    limit = float(sys.argv[1]) if len(sys.argv) > 1 else 50; q = want()
    seen = json.loads(SEEN.read_text()) if SEEN.exists() else {}
    T = [threading.Thread(target=read, args=(b, l, seen, time.time() + limit - 5), daemon=True) for b, l in q.items()]
    for t in T: t.start()
    for t in T: t.join(limit + 25)
    SEEN.write_text(json.dumps(dict(seen)))
    print({b: f'{sum(seen.get(i) == "ok" or seen.get(i + " own") is not None for i, *_ in l)}/{len(l)}' for b, l in q.items()})
