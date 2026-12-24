#!/usr/bin/env python3
"""Reduced items on the sale pages of the houses' own Korean sites (list price and price today, both in won).

  python3 -I tools/data/collect/sale_houses.py [seconds]     read -> .work/sale/pages/<house>/, .work/sale/house/<house>.json
  python3 -I tools/data/collect/sale_houses.py parse         work the saved pages through once more, without asking the sites

Reads list pages only, never a page for invited customers ("private sale"), one request at a time a site, and only
addresses robots.txt allows: where paging is closed to robots, the kinds under the sale are read instead.
"""
import collections, html, json, os, pathlib, re, sys, threading, time, urllib.parse as up
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
os.chdir(HERE.parents[2])
import fetch, rob  # noqa: E402

fetch.UA = 'catalog-facts-check/1.0'
OUT = pathlib.Path('.work/sale/house'); OUT.mkdir(parents=True, exist_ok=True)
PAGES = pathlib.Path('.work/sale/pages')
AGAIN = sys.argv[1:] == ['parse']
LIMIT = 55 if AGAIN else float(sys.argv[1]) if len(sys.argv) > 1 else 55
T0 = time.time()
left = lambda: LIMIT - (time.time() - T0)
KIDS = re.compile(r'키즈|아동|유아|베이비|kids|child|baby|girl|boy|junior', re.I)
TWO = r'content="(\d+)(?:\.\d+)?"'
SF = re.compile(r'<(?:p|span) class="strike-through list[^"]*">.{0,200}?' + TWO + r'.{0,700}?class="sales[^"]*">.{0,260}?(?:content="|₩\s*)([\d,]+)', re.S)
SF2 = re.compile(r'<span class="sales">\s*<span class="value"[^>]*' + TWO + r'.{0,400}?strike-through list.{0,120}?' + TWO, re.S)
WON = r'₩\s*([\d,]+)'
# house: first pages, addresses that belong to the sale, page n of a list (or None), price pair, item address with its number
HOUSES = {
    'marni': (['https://www.marni.com/ko-kr/세일/여성/', 'https://www.marni.com/ko-kr/세일/남성/'], r'^https://www\.marni\.com/ko-kr/세일/(여성|남성)/[^?]*$', '?start={s}&sz=24', 24, SF2, r'href="([^"]*?-([A-Z0-9]{12,})\.html)"', True),
    'jil-sander': (['https://www.jilsander.com/ko-kr/세일/세일/세일-여성', 'https://www.jilsander.com/ko-kr/세일/세일/세일-남성'], r'^$', '?start={s}&sz=40', 40, SF, r'href="([^"]*?/([A-Z0-9]{12,})\.html)"', False),
    'versace': (['https://www.versace.com/kr/ko/세일/'], r'^https://www\.versace\.com/kr/ko/세일/[^?]*/$', None, 0, SF, r'href="([^"]*?/([A-Z0-9]{5,}[-_][A-Z0-9_-]+)\.html)"', False),
    'chloe': (['https://www.chloe.com/ko-kr/c/public-sales/public-ready-to-wear', 'https://www.chloe.com/ko-kr/c/public-sales/public-accessories', 'https://www.chloe.com/ko-kr/c/public-sales/public-shoes'], r'^https://www\.chloe\.com/ko-kr/c/public-sales/[^?]*$', '?page={n}&start=0&sz=48', 48, SF, r'href="([^"]*?/([A-Z0-9]{10,})\.html)"', False),
    'valentino': (['https://www.valentino.com/ko-kr/women/woman-sale', 'https://www.valentino.com/ko-kr/men/man-sale'], r'^https://www\.valentino\.com/ko-kr/(women/woman|men/man)-sale[^?]*$', None, 0, re.compile(r'data-price-sku="[^"]+"\s+data-full-price="KRW ([\d,]+)"\s+data-private-price="KRW ([\d,]+)"'), r'href="([^"]*?product-[^"]*?-([A-Z0-9]{8,}_[A-Z0-9]+))"', False),
    'max-mara': (['https://kr.maxmara.com/sale'], r'^https://kr\.maxmara\.com/sale/[^?]*$', None, 0, re.compile(r'prices__full --sale">\s*' + WON + r'\s*</span>\s*<span class="prices__discount">\s*' + WON), r'href="(/p-(\d{10,})[^"]*)"', False),
    'stella-mccartney': (['https://www.stellamccartney.com/kr/ko/세일/여성/', 'https://www.stellamccartney.com/kr/ko/세일/남성/'], r'^https://www\.stellamccartney\.com/kr/ko/세일/(여성|남성)/[^?]+$', None, 0, SF, r'href="([^"]*?-([A-Z0-9]{12,})\.html)"', False),
    'acne-studios': (['https://www.acnestudios.com/kr/ko/sale/woman/', 'https://www.acnestudios.com/kr/ko/sale/man/'], r'^https://www\.acnestudios\.com/kr/ko/sale/(woman|man)/[^?]*$', None, 0, re.compile(r'할인 가격: ' + WON + r', 원래 가격: ' + WON), r'href="([^"?]*?/([A-Z0-9]{5,}-[A-Z0-9]{3,})\.html)[^"]*"', True),
}
clean = lambda s: re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', s))).strip()
num = lambda s: int(s.replace(',', ''))
quote = lambda u: up.quote(up.unquote(u), safe='/:?=&-._~')


def extra(house, part, code, text):
    """What only one house's list tells about an item: English name, wearer, colour, kind, pictures."""
    one = lambda p, t=part: (re.findall(p, t) or [''])[-1]
    o = {}
    if house == 'valentino':
        o = {'n': one(r'data-canonical-url="([^"]*)"'), 'g': one(r'data-gender="([^"]*)"'), 'color': one(r'data-color-description="([^"]*)"'), 'kind': one(r'data-category="([^"]*)"')}
        o['im'] = re.findall(r'data-src="(https://valentino-cdn[^"]+)"', part)[:2]
    elif house == 'versace':
        plain = html.unescape(part)
        o = {'n': one(r'"item_name":"([^"]*)"', plain), 'kind': one(r'"product_category":"([^"]*)"', plain)}
        o['im'] = ['https://www.versace.com/dw/image/v2/BGWN_PRD' + x + '?sw=850&q=85&strip=true' for x in dict.fromkeys(re.findall(r'"(/on/demandware[^"]*?/original/90_' + re.escape(code) + r'_[^"]+\.jpg)"', text))][:3]
    elif house == 'max-mara':
        o = {'k': one(r'data-label-add="Move to Wishlist ([^"]*)"'), 'line': clean(one(r'product-custom-labels\s*">\s*<span>([^<]*)<'))}
    return {k: ([html.unescape(x) for x in v] if isinstance(v, list) else html.unescape(v)) for k, v in o.items() if v}


def tiles(house, text, base, price, address, sale_first):
    at = 0
    for m in price.finditer(text):
        part = text[at:m.end()]; at = m.end()
        a, b = num(m[1]), num(m[2]); was, now = (b, a) if sale_first else (a, b)
        links = re.findall(address, part)
        if not links or now >= was: continue
        href, code = links[-1]
        names = [clean(x) for x in re.findall(r'href="' + re.escape(href) + r'[^"]*"[^>]*>(.*?)</a>', part, re.S)] + re.findall(r'cardCollection__product-name-text">([^<]+)<', part)[-1:]
        names = [x for x in names if re.search('[가-힣A-Za-z]{2}', x) and len(x) < 90]
        color = re.findall(r'현재 색상:\s*([^<]+)<', part) or re.findall(r'data-color="([^"]+)"', part)
        pics = [html.unescape(x) for x in re.findall(r'(?:src|data-src|srcset|data-srcset)="(https://[^"\s]+)', part) if not re.search(r'swatch|\.svg|/SW-', x, re.I)]
        stem = code.split('_')[0].split('-')[0][:9]
        pics = [x for x in pics if stem in x] or []
        yield {'code': code, 'u': up.urljoin(base, html.unescape(href)), 'k': html.unescape(names[-1]) if names else '', 'was': was, 'now': now, 'color': clean(color[-1]) if color else '', 'im': list(dict.fromkeys(pics))[:3], **extra(house, part, code, text)}


def keep(name, got, u, where, text):
    _, _, _, _, price, address, sale_first = HOUSES[name]
    for t in tiles(name, text, where, price, address, sale_first):
        o = got.setdefault(t['code'], {**t, 'in': []}); path = up.unquote(up.urlparse(u).path)
        if path not in o['in']: o['in'].append(path)
        for k, v in t.items():
            if v and not o.get(k): o[k] = v


def save(name, got, done, at, note=''):
    (OUT / f'{name}.json').write_text(json.dumps({'at': at, 'done': done, 'rows': list(got.values())}, ensure_ascii=False))
    print(f'{name:18}{len(got):5} items, no name {sum(not x["k"] for x in got.values())}, no picture {sum(not x["im"] for x in got.values())} {note}', flush=True)


def parse(name):
    got = {}; pages = sorted((PAGES / name).glob('*.html')); at = ''
    for f in pages:
        head, text = f.read_text().split('\n', 1); at, u, where = head.split('\t'); keep(name, got, u, where, text)
    save(name, got, True, at, f'{len(pages)} saved pages')


def house(name):
    (PAGES / name).mkdir(parents=True, exist_ok=True)
    for f in (PAGES / name).glob('*.html'): f.unlink()
    first, more, paging, size, price, address, sale_first = HOUSES[name]
    host = up.urlparse(first[0]).netloc; got = {}; log = []; seen = set(); q = collections.deque((u, 0) for u in first)
    try: robots = fetch.get(f'https://{host}/robots.txt', 12)[2]
    except Exception as e: print(name, 'robots', e); return
    n = 0
    while q and left() > 3 and n < 60:
        u, page = q.popleft(); full = quote(u + (paging.format(s=page * size, n=page + 1) if page else ''))
        if full in seen: continue
        seen.add(full)
        if not rob.allowed(robots, full, 'catalog-facts-check')[0]: log.append(f'robots.txt: {up.unquote(full)[-60:]}'); continue
        try: _, where, text = fetch.get(full, 30)
        except Exception as e:
            log.append(f'{up.unquote(full)[-60:]} {str(e)[:40]}')
            if re.search('403|429', str(e)): break
            continue
        n += 1; before = len(got); now = time.strftime('%Y-%m-%dT%H:%MZ', time.gmtime())
        (PAGES / name / f'{n:02}.html').write_text(f'{now}\t{u}\t{where}\n{text}')
        keep(name, got, u, where, text)
        if paging and page < 25 and len(got) > before: q.append((u, page + 1))
        for x in re.findall(r'href=["\']?([^"\'\s>]+)', text):
            x = up.unquote(up.urljoin(where, html.unescape(x))).split('#')[0]
            if re.match(more, x) and not KIDS.search(x) and x not in first: q.append((x, 0))
        time.sleep(1.2)
    save(name, got, not q, time.strftime('%Y-%m-%dT%H:%MZ', time.gmtime()), f'{n} pages, left {len(q)} {log[:3]}')


if __name__ == '__main__':
    T = [threading.Thread(target=parse if AGAIN else house, args=(h,), daemon=True) for h in HOUSES]
    for t in T: t.start()
    for t in T: t.join(max(1, left() + 32))
