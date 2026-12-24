# What the official shops and sale pages said (sale_items.py, sale_check.py, sale_houses.py) -> tools/data/info/reduced.jsonl
#   python3 -I tools/data/collect/sale_pick.py [--why] [--fix]
# One line an item: { id, at, was, now, cur, u?, z? }. `was` is the price before the reduction, `now` the price of today,
# `u` the sale page's own address when it is not the item's, `z` the sizes still in stock.
# An item gets in only when all of this holds:
#   - same product by address or product number, never by name;
#   - read twice (sale_check.py), the second time with the currency named, and both times reduced;
#   - the price before the reduction is the list price we had already checked (won, or the foreign price in our record);
#   - in stock when we asked, and 10 to 95 per cent off;
#   - the shop belongs to the brand (no shop that sells many brands).
# --fix: list prices are put right in tools/data/catalog/zzzsale.patches.jsonl; build the catalogue, dump the items, run this again:
#   - items whose recorded list price is in truth the reduced price (the page strikes a higher one);
#   - items without a list price, with one from abroad although the Korean shop names one, or with one that has moved a
#     little since (shops that work out won from dollars): the price struck through, read now, takes its place.
import json, re, glob, sys, os, collections, statistics
from urllib.parse import unquote
W = '.work/sale/'; WHY = '--why' in sys.argv
L = json.load(open('.work/items.json')); norm = lambda s: re.sub(r'[^A-Z0-9]', '', (s or '').upper())
A = re.compile(r'https?://([^/]+)/((?:[a-z]{2}(?:[-_][a-z]{2})?/)?)(?:collections/[^/]+/)?products/([^/?#]+)', re.I)
MANY = {'www.fashioneyewear.com', 'fashioneyewear.com', 'twentytwentyone.com', 'www.twentytwentyone.com'}
why = collections.defaultdict(collections.Counter); out = {}
def known(p):
    """(amount, currency) of the list price in our record, or None."""
    if p.get('fp'): return p['fp'][0], p['fp'][1]
    return (p['p'], 'KRW') if p.get('p') and not p.get('np') else None
same = lambda a, b: abs(a - b) <= max(.006 * b, .51)  # shops round to whole units
fix = {}
def wrong(p, k, was, now, cur, at):
    if not k or was / now < 1.05 or not same(now, k[0]): return
    d = dict(p=round(was if cur == 'KRW' else p['p'] * was / k[0], -3 if cur != 'KRW' else 0), pAt=at.replace('-', '.') + ' 확인')
    d['p'] = int(d['p'])
    if cur != 'KRW': d['fp'] = [int(was) if was == int(was) else was, cur]
    fix[p['id']] = {**fix.get(p['id'], {}), **d}
RATE = {}  # won for one unit, as the catalogue works it out: the middle of the items that have both
for c in ('USD', 'EUR', 'GBP'): RATE[c] = statistics.median(p['p'] / p['fp'][0] for p in L if p.get('fp') and p['fp'][1] == c and p['p'] > 1e6)
WHERE = {'KRW': '브랜드 공식 온라인 스토어의 한국 가격', 'USD': '브랜드 공식 온라인 스토어의 미국 가격', 'EUR': '브랜드 공식 온라인 스토어의 유럽 가격', 'GBP': '브랜드 공식 온라인 스토어의 영국 가격'}
def renew(p, at, was, cur, u, house):
    if cur == 'KRW' and p.get('p') == was and not p.get('fp') and not p.get('np'): return
    if cur != 'KRW' and not p.get('np'): return
    d = dict(p=int(was) if cur == 'KRW' else int(round(was * RATE[cur], -3)), pAt=at.replace('-', '.') + ' 확인')
    if p.get('np'): d['np'] = None
    if cur != 'KRW': d['fp'] = [int(was) if was == int(was) else was, cur]
    elif p.get('fp'): d['fp'] = None
    if p.get('np') or p.get('fp'): d['pSrc'] = '브랜드 공식 한국 사이트 가격' if house else WHERE[cur]
    if u and p.get('fp'): d['src'] = u  # the Korean page of the same product number
    fix[p['id']] = {**fix.get(p['id'], {}), **d}
def put(p, at, was, now, cur, u=None, z=None, house=False, part=False):
    off = 1 - now / was
    if off < .095 or off > .95: why['off'][p['b']] += 1; return
    renew(p, at, was, cur, u, house)
    r = dict(id=p['id'], at=at, was=was, now=now, cur=cur)
    if u: r['u'] = u
    if z: r['z'] = z
    if part: r['part'] = 1  # other colours or sizes of the same page are not reduced (or less)
    out[p['id']] = r

# ---- brands' own shops: their public product data
R = {}
for f in glob.glob(W + 'raw/*.json'):
    d = json.load(open(f)); R[d['host']] = d
rows = []
for p in L:
    m = A.match(p.get('src') or '')
    if m and m[1] in R and m[1] not in MANY and not p.get('end'): rows.append((p, m[1], m[2], R[m[1]]['items'].get(m[2] + m[3])))
C = {}  # the second reading (sale_check.py): it names the currency of every price
for f in glob.glob(W + 'check/*.json'):
    d = json.load(open(f)); C[d['host']] = d['items']
SIZE = re.compile(r'^(?:(?:IT|FR|EU|EUR|UK|US|JP|KR)[ .]?)?(?:\d{1,3}(?:[.,]\d)?(?:[/-]\d{1,3})?|\d{0,2}X{0,3}[SML]|X{0,4}[SL]|XS/S|S/M|M/L|L/XL|[SML]/[SML])(?:[ .]?(?:IT|FR|EU|UK|US))?$', re.I)
def sizes(v):
    """Sizes still in stock, only when the shop names them as sizes."""
    got = []
    for t in v:
        s = [x.strip() for x in re.split(r'\s*/\s+|\s+/\s*', t) if SIZE.match(x.strip())]
        if len(s) != 1: return None
        if s[0] not in got: got.append(s[0])
    return got if len(v) else None
for p, h, pre, v in rows:
    if not v: continue
    red = [x for x in v if x[1] and x[2] and x[2] > x[1]]
    if not red: continue
    stock = {x[0] for x in red if x[3]}
    if not stock: why['reduced, sold out'][p['b']] += 1; continue
    again = C.get(h, {}).get(pre + A.match(p['src'])[3])
    if not again: why['no second reading'][p['b']] += 1; continue
    if p.get('np') == 2: why['price on request'][p['b']] += 1; continue
    k = known(p); live = [x for x in again[2] if x[0] in stock and x[2] > x[1] > 0]
    if not live: why['the second reading shows no reduction'][p['b']] += 1; continue
    cur = live[0][3]
    if k and cur != k[1]: why[f'asked for {k[1]}, answered in {cur}'][p['b']] += 1; continue
    first = {x[0]: x[1] for x in red}
    if not pre and '?' not in h and cur != 'KRW' and any(abs(first[x[0]] - x[1]) > .01 for x in live): why['two readings differ'][p['b']] += 1; continue
    ok = [x for x in live if same(x[2], k[0])] if k else live
    if not ok:
        near = min(live, key=lambda x: abs(x[2] / k[0] - 1)); why['list price differs a little' if abs(near[2] / k[0] - 1) < .03 else 'list price differs'][p['b']] += 1
        if WHY: print('   ', p['id'], k, near)
        wrong(p, k, near[2], near[1], cur, again[0][:10])
        continue
    now = min(x[1] for x in ok); best = [x for x in ok if x[1] == now]; was = max(x[2] for x in best)
    put(p, again[0][:10], was, now, cur, z=sizes([x[0] for x in best]) if len(v) > 1 else None, part=any(x[3] and x[1] and x[1] > min(first[y[0]] for y in best) * 1.001 for x in v))

# ---- houses: the sale pages of their Korean sites, by product number
by = collections.defaultdict(list)
for p in L:
    if not p.get('end'): by[p['b']].append((norm(unquote(re.split(r'[?#]', p.get('src') or '')[0]).removesuffix('.html')), p))
new = []
for f in sorted(glob.glob(W + 'house/*.json')):
    b = os.path.basename(f)[:-5]; d = json.load(open(f))
    for r in d['rows']:
        c = norm(r['code']); m = [p for k, p in by[b] if (c in k if b == 'max-mara' else k.endswith(c))]
        if not r['now'] or r['now'] >= r['was']: why['no reduction'][b] += 1; continue
        if not m: new.append({**r, 'b': b, 'at': d['at'][:10]}); continue
        for p in m:
            k = known(p)
            if k and k[1] == 'KRW' and not same(r['was'], k[0]): why['list price differs'][b] += 1; wrong(p, k, r['was'], r['now'], 'KRW', d['at'][:10]); continue
            put(p, d['at'][:10], r['was'], r['now'], 'KRW', u=r['u'] if r['u'] != p['src'] else None, house=True)
# ---- items known by a price from abroad: their page on the Korean site (kr_price.py)
f = '.work/kr/found.json'; of = {p['id']: p for p in L}
def number(u):  # the product numbers in an address
    u = unquote(u or '').split('?')[0].rstrip('/').rsplit('/', 1)[-1]
    return re.findall(r'(?<![A-Za-z0-9])(?=[A-Z0-9]*\d)[A-Z0-9]{7,}(?![a-z])', u.upper() if u.isupper() or '.html' in u else u)
moved = []
for i, r in (json.load(open(f)) if os.path.exists(f) else {}).items():
    p = of.get(i)
    if not p or p.get('end') or i in out: continue
    if r and r['u'] != p['src']:  # the item's link has gone to another model since: that page's price is not this item's
        x, y = number(r['u']), number(p['src'])
        if x and y and not any(a[:9] == b[:9] for a in x for b in y): moved.append(i); continue
    if r is None:  # gone in Korea and where we had read it: not a list price we can stand by
        if p.get('fp') and (p.get('spec') or p.get('mt') or p.get('cl')): fix[i] = dict(p=0, np=1, pAt=None, pSrc=None, fp=None)  # an item needs one fact besides its name
        continue
    u = r['u'] if r['u'] != p['src'] else None; k = known(p)
    if r['now'] < r['was']: put(p, r['at'], r['was'], r['now'], r['cur'], u=u, house=True)
    if r['cur'] == 'KRW': renew(p, r['at'], r['was'], 'KRW', u, True)
    elif k and k[1] == r['cur'] and not same(r['was'], k[0]): fix[i] = dict(p=int(round(r['was'] * RATE[r['cur']], -3)), pAt=r['at'].replace('-', '.') + ' 확인', fp=[r['was'], r['cur']])
if '--fix' in sys.argv:
    f = 'tools/data/catalog/zzzsale.patches.jsonl'; have = {x['id']: x for x in map(json.loads, open(f))} if os.path.exists(f) else {}
    for i, d in fix.items(): have[i] = {'id': i, 'patch': {**have.get(i, {}).get('patch', {}), **d}}
    with open(f, 'w') as o:
        for i in sorted(have): o.write(json.dumps(have[i], ensure_ascii=False) + '\n')
    print(len(fix), 'list prices put right')
json.dump(new, open(W + 'new.json', 'w'), ensure_ascii=False)
with open('tools/data/info/reduced.jsonl', 'w') as f:
    for r in sorted(out.values(), key=lambda x: x['id']): f.write(json.dumps(r, ensure_ascii=False) + '\n')
b_of = {p['id']: p['b'] for p in L}
print(len(out), 'items', len({b_of[i] for i in out}), 'brands;', collections.Counter(r['cur'] for r in out.values()), 'sizes', sum('z' in r for r in out.values()), '; sale rows not in our list:', len(new))
for k, c in why.items(): print(f'  {k}: {sum(c.values())}', c.most_common(14 if WHY else 4))
if moved: print('  read on another page than the item has now:', len(moved), moved[:8])
