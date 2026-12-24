# Pictures of the new sale items (.work/sale/pics.json from sale_new.py): each is opened once, small, and its ground is
# measured as in imgs3.py/pick5.py -> tools/photos/official.json ({id: [[address with {w}, how it is shown], …]}).
#   python3 -I tools/data/collect/sale_pics.py [seconds]    goes on where it stopped; --write when all are measured
# One request at a time per host; only addresses are kept.
import sys;sys.path.append('tools/data/collect');import closed # houses that do not want robots are not asked
import json, re, sys, io, time, threading, collections, urllib.request, urllib.parse, pathlib
from PIL import Image
import numpy as np
LIM = float(next((a for a in sys.argv[1:] if a[0] != '-'), 50)); T0 = time.time()
P = json.load(open('.work/sale/pics.json')); F = pathlib.Path('.work/sale/pics_seen.json'); R = json.loads(F.read_text()) if F.exists() else {}
def wide(u):
    if 'max' in u.split('/')[2] and u.endswith('.webp'): return ''
    u = re.sub(r'/std/\d+x0/', '/std/{w}x0/', u)
    return re.sub(r'([?&])sw=\d+(&sh=\d+)?', r'\1sw={w}', u)
def views(l):
    o = {}
    for u in l:
        w = wide(u)
        if w and not re.search(r'["\s<>]', w): o.setdefault(re.sub(r'[?].*', '', w), w)
    return list(o.values())[:3]
V = {i: views(l) for i, l in P.items()}
def look(b):
    im = Image.open(io.BytesIO(b)); im.load(); W, H = im.size
    a = im.convert('RGBA'); bg = Image.new('RGBA', a.size, (255, 255, 255, 255)); bg.alpha_composite(a); im = bg.convert('RGB')
    s = np.asarray(im.resize((60, 60))).astype(int); edge = np.concatenate([s[:3].reshape(-1, 3), s[-3:].reshape(-1, 3), s[:, :3].reshape(-1, 3), s[:, -3:].reshape(-1, 3)])
    m = np.median(edge, 0); d = np.abs(edge - m).max(1); e = np.concatenate([s[0], s[-1], s[:, 0], s[:, -1]]); h = '%02x%02x%02x' % tuple(int(x) for x in np.median(e, 0))
    return dict(w=W, h=H, uni=round(float((d < 14).mean()), 2), lum=round(float(m.mean())), sat=round(float(m.max() - m.min())), ink=round(float((np.abs(s - m).max(2) > 20).mean()), 3), e=h, kb=round(len(b) / 1024))
def fit(v):
    ar = v['w'] / v['h']; mn = min(int(v['e'][k:k + 2], 16) for k in (0, 2, 4))
    if v['uni'] >= .72 and v['lum'] >= 252 and v['sat'] <= 6: return 1
    if .65 <= ar <= .93: return 0
    if v['uni'] >= .55: return 1 if mn >= 250 else v['e']
    return 0
good = lambda v: v and 'err' not in v and .4 <= v['w'] / v['h'] <= 2.5 and v['ink'] > .004 and v['kb'] <= 1200
if '--write' not in sys.argv:
    by = collections.defaultdict(list); L = threading.Lock()
    for i, l in V.items():
        for u in l:
            if u not in R: by[u.split('/')[2]].append(u)
    def run(h, l):
        for u in l:
            if time.time() - T0 > LIM: return
            try:
                q = urllib.request.Request(urllib.parse.quote(u.replace('{w}', '300'), safe="%/:=&?~#+!$,;'@()*[]"), headers={'User-Agent': 'catalog-facts-check/1.0', 'Accept': 'image/webp,image/*;q=0.8'})
                r = look(urllib.request.urlopen(q, timeout=20).read(4_000_000))
            except urllib.error.HTTPError as x:
                r = {'err': x.code}
                if x.code in (403, 429): print(h, 'refused', x.code); return
            except Exception as x: r = {'err': str(x)[:60]}
            with L: R[u] = r
            time.sleep(.05)
    T = [threading.Thread(target=run, args=x) for x in by.items()]
    for t in T: t.start()
    for t in T: t.join()
    F.write_text(json.dumps(R)); left = sum(u not in R for l in V.values() for u in l)
    print(len(R), 'seen', left, 'left', collections.Counter(str(v['err']) for v in R.values() if 'err' in v)); sys.exit()
O = json.load(open('tools/photos/official.json')); mine = {json.loads(l)['id'] for l in open('tools/data/catalog/zsale.products.jsonl')}; n = 0; how = collections.Counter()
for i in mine:
    l = [[u, fit(R[u])] for u in V.get(i, []) if good(R.get(u))]
    if l: O[i] = l; n += 1; how[str(l[0][1])[:1] if l[0][1] in (0, 1) else 'ground'] += 1
    else: O.pop(i, None); how['none'] += 1
json.dump(O, open('tools/photos/official.json', 'w'), ensure_ascii=False, indent=0); print(n, 'items with pictures', how)
