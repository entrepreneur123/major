# List price of the same product (same product number) on the house's own site in Korea, the USA, France and Japan.
#   node tools/data/info.mjs items .work/items.json
#   python3 -I tools/data/collect/countries.py .work/items.json <seconds> [brand,brand]
#   python3 -I tools/data/collect/countries.py pick .work/items.json      what passes the checks -> tools/data/info/countries.jsonl
# Reads only houses whose robots.txt allows the page and whose pages state the price as structured data; a few well-known
# models a house, one request at a time per site, stops at 403/429. Writes .work/cp/<brand>.json:
# { id: { KR: [amount, address, day, higher amounts next to it (a crossed-out list price), title], US: ... } }
import html, json, os, re, sys, threading, time
from urllib.parse import urlparse, unquote
ROOT = os.path.dirname(os.path.abspath(__file__)) + '/../../..'; os.chdir(ROOT); sys.path.insert(0, os.path.abspath('tools/data/collect')); os.makedirs('.work/pg', exist_ok=True)
import fetch
def rules():  # rob.py expects the working copy next to it
    sys.path.insert(0, os.path.abspath('.work')); import rob; return rob
rob = rules(); fetch.UA = 'catalog-facts-check/1.0'
CUR = {'KR': 'KRW', 'US': 'USD', 'FR': 'EUR', 'JP': 'JPY'}
last = lambda u: unquote(urlparse(u).path.rstrip('/').split('/')[-1])
def loc(host, codes):  # one site, the country in the path
    return lambda path, code: {k: f'https://{host}/{v}/{path}' for k, v in codes.items()}
LL = {'KR': 'ko-kr', 'US': 'en-us', 'FR': 'fr-fr', 'JP': 'ja-jp'}; SL = {'KR': 'kr/ko', 'US': 'us/en', 'FR': 'fr/fr', 'JP': 'jp/ja'}; RL = {'KR': 'kr-ko', 'US': 'us-en', 'FR': 'fr-fr', 'JP': 'jp-ja'}
# brand: (pattern of the address -> path after the country and the product number, addresses by country)
H = {
 'burberry': (r'burberry\.com/([^?#]*-p(\d{8}))', lambda p, c: {k: f'https://{h}.burberry.com/{p}' for k, h in {'KR': 'kr', 'US': 'us', 'FR': 'fr', 'JP': 'jp'}.items()}),
 'bottega-veneta': (r'bottegaveneta\.com/[a-z-]+/(?:[^?#]*-)?(([0-9A-Z]{10,18}))\.html', lambda p, c: {k: f'https://www.bottegaveneta.com/{v}/x-{c}.html' for k, v in LL.items()}),
 'balenciaga': (r'balenciaga\.com/[a-z-]+/(?:[^?#]*-)?(([0-9A-Z]{10,18}))\.html', lambda p, c: {k: f'https://www.balenciaga.com/{v}/x-{c}.html' for k, v in LL.items()}),
 'chloe': (r'chloe\.com/[a-z-]+/(p/[^?#]*/([0-9A-Z]+)\.html)', loc('www.chloe.com', LL)),
 'valentino': (r'valentino\.com/[a-z-]+/(product-[^?#]*?([0-9A-Z]{8}[0-9A-Z]*_[0-9A-Z]{3}))', loc('www.valentino.com', LL)),
 'prada': (r'prada\.com/[a-z]+/[a-z]+/(p/[^?#]*?/([0-9A-Z_]{12,}))', loc('www.prada.com', SL)),
 'miu-miu': (r'miumiu\.com/[a-z]+/[a-z]+/(p/[^?#]*?/([0-9A-Z_]{12,}))', loc('www.miumiu.com', SL)),
 'van-cleef': (r'vancleefarpels\.com/[a-z]+/[a-z]+/(collections/[^?#]*?/(vca[0-9a-z]+)---[^?#]*\.html)', loc('www.vancleefarpels.com', SL)),
 'piaget': (r'piaget\.com/[a-z-]+/([^?#]*-(g[0-9a-z]{6,9}))', loc('www.piaget.com', RL)),
 'cartier': (r'cartier\.com/[a-z-]+/([^?#]*?((?:CR)?[A-Z]{1,5}\d{6,10})\.html)', lambda p, c: {k: f'https://www.cartier.com/{v}/{p}' for k, v in LL.items()}),
 'tiffany': (r'tiffany\.[a-z.]+/([^?#]*-(\d{4,9})\.html)', lambda p, c: {k: f'https://www.tiffany.{v}/{p}' for k, v in {'KR': 'kr', 'US': 'com', 'FR': 'fr'}.items()}),
 'breitling': (r'breitling\.com/[a-z-]+/(watches/[^?#]*/([A-Z0-9]{8,20})/?)', loc('www.breitling.com', {'KR': 'kr-ko', 'US': 'us-en', 'FR': 'fr-fr', 'JP': 'jp-ja'})),
 'moncler': (r'moncler\.com/[a-z-]+/([^?#]*-([A-Z0-9]{12,20})\.html)', loc('www.moncler.com', LL)),
 'max-mara': (r'maxmara\.com/(p-(\d{10,16})[^?#]*)', lambda p, c: {k: f'https://{h}.maxmara.com/{p}' for k, h in {'KR': 'kr', 'US': 'us', 'FR': 'fr'}.items()}),
 'dolce-gabbana': (r'dolcegabbana\.com/[a-z-]+/([^?#]*?([A-Z0-9]{12,20})\.html)', loc('www.dolcegabbana.com', LL)),
 'stella-mccartney': (r'stellamccartney\.com/[a-z]+/[a-z]+/([^?#]*?([A-Z0-9]{12,20})\.html)', loc('www.stellamccartney.com', SL)),
 'maison-margiela': (r'maisonmargiela\.com/[a-z-]+/(?:[^?#]*-)?(([A-Z0-9]{14,24}))\.html', lambda p, c: {k: f'https://www.maisonmargiela.com/{v}/x-{c}.html' for k, v in LL.items()}),
 'etro': (r'etro\.com/[a-z-]+/([^?#]*?([A-Z0-9]{14,24})\.html)', loc('www.etro.com', RL)),
 'acne-studios': (r'acnestudios\.com/[a-z]+/[a-z]+/([^?#]*/([A-Z0-9]{6}-[A-Z0-9]{3})\.html)', loc('www.acnestudios.com', {'KR': 'kr/en', 'US': 'us/en', 'FR': 'fr/en', 'JP': 'jp/en'})),
}
PER = 24
def pick(P, b):
    L = [p for p in P if p['b'] == b and not p.get('end') and p.get('src')]; L.sort(key=lambda p: (bool(p.get('fx')), -(p.get('es') or 0)))
    out, seen, kinds = [], set(), {}
    for p in L:
        m = re.search(H[b][0], unquote(p['src']) if b not in ('cartier',) else p['src'])
        if not m or m[2] in seen or (p.get('fx') and kinds.get(p['s'], 0) >= 5): continue
        seen.add(m[2]); kinds[p['s']] = kinds.get(p['s'], 0) + 1; out.append((p['id'], m[1], m[2]))
        if len(out) == PER: break
    return out
def num(a):
    a = str(a).replace(',', '').strip()
    try: return float(a)  # "1.445E7" too
    except ValueError: a = re.sub(r'[^\d.]', '', a); return float(a) if re.fullmatch(r'\d+(\.\d+)?', a) else 0
def price(t, cur):
    f = fetch.facts(t).get('price') or []
    v = [num(a) for a, c, _ in f if c == cur and num(a)]
    return v[0] if v and len(set(v)) == 1 else None  # several sizes at several prices: not one list price
HREF = {'KR': 'ko-kr', 'US': 'en-us', 'FR': 'fr-fr', 'JP': 'ja-jp'}
def alternates(t):
    o = {}
    for m in re.finditer(r'<link[^>]+hreflang=["\']([A-Za-z-]+)["\'][^>]*>', t):
        u = re.search(r'href=["\']([^"\']+)', m[0]); k = next((k for k, v in HREF.items() if v == m[1].lower()), None)
        if u and k: o.setdefault(k, html.unescape(u[1]))
    return o
def marked_down(t, v):
    """A higher amount next to the price: a crossed-out list price, so what we read is a sale price."""
    n = f'{v:.2f}'.split('.'); i = n[0]; g = r'[ .,\u202f\xa0\u2019]?'.join(re.findall(r'\d{1,3}(?=(?:\d{3})*$)', i)); x = re.sub(r'(?s)<(script|style)\b.*?</\1>', ' ', t); x = html.unescape(re.sub(r'<[^>]+>', ' ', x)); x = re.sub(r'\s+', ' ', x)
    up = set()
    for m in re.finditer(r'(?<![\d.,])' + g + r'(?:[.,]\d\d)?(?!\d)', x):
        for a in re.finditer(r'(?:[₩€$¥£]|KRW|EUR|USD|JPY)\s?(\d[\d ., \u202f\xa0]*\d)|(\d[\d ., \u202f\xa0]*\d)\s?(?:[₩€$¥£원円]|KRW|EUR|USD|JPY)', x[max(0, m.start() - 70):m.end() + 70]):
            d = re.sub(r'[.,]\d\d$', '', (a[1] or a[2]).strip()); d = int(re.sub(r'\D', '', d) or 0)
            if v * 1.04 < d < v * 4: up.add(d)
    for m in re.finditer(r'(?i)(?:strike\w*|was|old|crossed|original|list|full|regular)[-_ ]?price\w*["\'\s:>=\\{]*(?:"?(?:value|amount|sales?)"?\s*:\s*)?"?[₩€$¥£]?(\d[\d.,]*)', t):
        d = float(re.sub(r'[.,](?=\d{3})', '', m[1]).replace(',', '.').rstrip('.') or 0) if re.sub(r'[.,](?=\d{3})', '', m[1]).count('.') < 2 else 0
        if v * 1.04 < d < v * 4: up.add(int(d))
    return sorted(up)[:4]
def work(b, L, end):
    from urllib.parse import quote
    f = f'.work/cp/{b}.json'; O = json.load(open(f)) if os.path.exists(f) else {}; rb = {}; bad = set(); n = 0
    for i, path, code in L:
        alt = {}
        for k, u in H[b][1](path, code).items():
            u = alt.get(k, u)
            if time.time() > end: break
            if k in bad or k in O.get(i, {}): continue
            u = quote(u, safe=':/?&=%#+,;'); h = urlparse(u).netloc
            if h not in rb:
                try: rb[h] = fetch.get(f'https://{h}/robots.txt', 12)[2]
                except Exception as e: rb[h] = '' if '404' in str(e) else None
            if rb[h] is None or not rob.allowed(rb[h], u, 'catalog-facts-check')[0]: bad.add(k); print(b, k, 'robots', flush=True); continue
            try: _, g, t = fetch.get(u, 20)
            except Exception as e:
                if re.search('403|429|timed out', str(e)): bad.add(k); print(b, k, 'stop', str(e)[:50], flush=True)
                O.setdefault(i, {})[k] = [None, str(e)[:40], '']; time.sleep(1.5); continue
            n += 1; ok = code.lower() in unquote(g).lower(); v = price(t, CUR[k]) if ok else None
            if ok: alt = alt or alternates(t)
            O.setdefault(i, {})[k] = [v, g if ok else 'other page: ' + g[:120], time.strftime('%Y.%m.%d', time.gmtime()), marked_down(t, v) if v else [], fetch.facts(t)['title'][:90] if ok else '']
            time.sleep(1.6)
        json.dump(O, open(f, 'w'), ensure_ascii=False)
    full = sum(1 for x in O.values() if sum(1 for y in x.values() if y[0]) > 1); print(b, 'read', n, 'items', len(O), 'with two prices or more', full, 'stopped', sorted(bad), flush=True)
def choose(items):
    """Keeps a house only if its prices are list prices: none that stands next to a higher amount, none far from what the
    same house asks elsewhere in the same country (another size or a sale), Korea as the price our own record has."""
    from statistics import median
    I = {p['id']: p for p in json.load(open(items))}; R = json.load(open('tools/data/info/rates.json'))['eur']; out = []; say = {}
    won = lambda a, k: a / R[CUR[k]] * R['KRW']
    for f in sorted(os.listdir('.work/cp')):
        b = f[:-5]; O = json.load(open('.work/cp/' + f)); L = {}
        for i, x in O.items():
            v = {k: a for k, a in x.items() if a[0] and not a[3]}; p = I.get(i)
            if not p or 'KR' not in v or len(v) < 2: continue
            if not p.get('fp') and p.get('p') and abs(v['KR'][0] / p['p'] - 1) > .005: continue
            L[i] = v
        mid = {k: median([won(v[k][0], k) / v['KR'][0] for v in L.values() if k in v] or [0]) for k in ('US', 'FR', 'JP')}
        hint = sum(1 for x in O.values() for a in x.values() if a[0] and a[3]) / max(1, sum(1 for x in O.values() for a in x.values() if a[0])); n = 0
        if hint > .4 or any(0 < m < .6 for m in mid.values()): say[b] = f'left out: {hint:.0%} on sale, middle {mid}'; continue
        for i, v in L.items():
            w = {k: a for k, a in v.items() if k == 'KR' or abs(won(a[0], k) / v['KR'][0] / mid[k] - 1) <= .2}
            if len(w) > 1: n += 1; out.append({'id': i, 'at': w['KR'][2], 'p': {k: [int(a[0]) if a[0] == int(a[0]) else a[0], a[1]] for k, a in w.items()}})
        say[b] = f'{n} of {len(O)}, middle ' + ', '.join(f'{k} {m:.2f}' for k, m in mid.items() if m)
    with open('tools/data/info/countries.jsonl', 'w') as h: h.write('\n'.join(json.dumps(x, ensure_ascii=False) for x in out) + '\n')
    [print(b, x) for b, x in say.items()]; print(len(out), 'items')
if __name__ == '__main__' and sys.argv[1] == 'pick': choose(sys.argv[2])
elif __name__ == '__main__':
    os.makedirs('.work/cp', exist_ok=True); P = json.load(open(sys.argv[1])); end = time.time() + float(sys.argv[2]); only = sys.argv[3].split(',') if len(sys.argv) > 3 else list(H)
    T = [threading.Thread(target=work, args=(b, pick(P, b), end), daemon=True) for b in only]; [t.start() for t in T]; [t.join(max(1, end + 30 - time.time())) for t in T]
