#!/usr/bin/env python3
"""Polite, read-only helper for finding licence-checked photos on Wikimedia Commons.

Why this exists: the Commons API answers 429 from this network, so this tool reads the ordinary
public pages instead (robots.txt allows /wiki/ pages for every user agent; /w/ and Special: pages
are not used). Every request goes through one cross-process lock with a minimum gap per host, so
several workers running at once still make at most one Commons page request every few seconds.

Commands (run with python3 -I so nothing is imported from the current directory):
  commons.py cat  "Category:Rolex Submariner"        -> files and subcategories (first page only)
  commons.py info "File:Example.jpg"                  -> licence, author, source, size, flags (JSON)
  commons.py get  "File:Example.jpg" OUTDIR [WIDTH]   -> info + downloads a 960px thumbnail into OUTDIR
                                                         (OUTDIR must not exist yet: new empty dir)
  commons.py wp   "Birkin bag"                       -> File: links in that English Wikipedia article
  commons.py met-search "Hermes"                      -> The Met collection object ids (with images)
  commons.py met-info 12345                           -> Met object; ok only if isPublicDomain (CC0)
  commons.py met-get  12345 OUTDIR                    -> downloads a CC0 Met image into OUTDIR
Licence policy (decide with `ok` in the info output):
  accepted: CC0, public domain marks, CC BY 1.0-4.0, CC BY-SA 1.0-4.0 (any port)
  rejected: anything NC or ND, GFDL-only, no machine-readable licence, deletion/copyvio notices
"""
import fcntl, html, json, os, re, sys, time, urllib.parse, urllib.request

UA = 'MaisonNotePrototype/0.1 (research script; low volume)'
WORK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../.work')
os.makedirs(WORK, exist_ok=True)
LOCK = os.path.join(WORK, 'commons.lock')
GAP = {'commons.wikimedia.org': 2.0, 'en.wikipedia.org': 2.0, 'upload.wikimedia.org': 5.0, 'thumb.wikimedia.org': 2.0,
       'collectionapi.metmuseum.org': 1.0, 'images.metmuseum.org': 2.0}
# Wikimedia only serves these thumbnail widths to direct requests (mediawiki.org: Common thumbnail sizes).
STEPS = [120, 250, 330, 500, 960, 1280, 1920]
BASE = 'https://commons.wikimedia.org/wiki/'


def _wait(host):
    """Serialise requests to one host across processes: at most one per GAP seconds."""
    gap = GAP.get(host, 2.5)
    os.makedirs(os.path.dirname(LOCK), exist_ok=True)
    with open(LOCK + '.' + host, 'a+') as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        f.seek(0)
        try:
            last = float(f.read().strip() or 0)
        except ValueError:
            last = 0
        now = time.time()
        if now - last < gap:
            time.sleep(gap - (now - last))
        f.seek(0); f.truncate(); f.write(str(time.time())); f.flush()
        fcntl.flock(f, fcntl.LOCK_UN)


def fetch(url, binary=False, tries=4):
    host = urllib.parse.urlsplit(url).hostname
    delay = 60
    for i in range(tries):
        _wait(host)
        req = urllib.request.Request(url, headers={'User-Agent': UA})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                data = r.read()
                return data if binary else data.decode('utf-8', 'replace')
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            if e.code in (429, 503) and i < tries - 1:
                ra = e.headers.get('Retry-After')
                time.sleep(int(ra) if ra and ra.isdigit() else delay)
                delay *= 2
                continue
            raise
    return None


def page_url(title):
    return BASE + urllib.parse.quote(title.replace(' ', '_'), safe=':/()\',!&')


def strip(s):
    s = re.sub(r'<(script|style)[^>]*>.*?</\1>', '', s, flags=re.S)
    s = re.sub(r'<br\s*/?>', ' ', s)
    s = re.sub(r'<[^>]+>', '', s)
    return re.sub(r'\s+', ' ', html.unescape(s)).strip()


def cat(title):
    h = fetch(page_url(title))
    if h is None:
        return {'title': title, 'missing': True}
    sub = []
    m = re.search(r'id="mw-subcategories"(.*?)(id="mw-pages"|id="mw-category-media"|class="printfooter")', h, re.S)
    if m:
        sub = sorted(set(urllib.parse.unquote(x).replace('_', ' ') for x in re.findall(r'href="/wiki/(Category:[^"#?]+)"', m.group(1))))
    files = []
    for x in re.findall(r'href="/wiki/(File:[^"#?]+)"', h):
        t = urllib.parse.unquote(html.unescape(x)).replace('_', ' ')
        if t not in files:
            files.append(t)
    more = 'filefrom=' in h
    return {'title': title, 'subcats': sub, 'files': files, 'more_files_not_listed': more}


LIC_OK = re.compile(r'^(CC0|CC0 1\.0|Public domain|PD|CC BY(-SA)? [1-4]\.0[^,]*|CC BY(-SA)? 2\.5[^,]*)$', re.I)
BAD_MARKS = [
    ('deletion', r'nominated for deletion|deletion request|speedy deletion|will be deleted'),
    ('copyvio', r'copyright violation|copyvio'),
    ('no_permission', r'no permission|no source'),
    ('fop', r'freedom of panorama'),
]


def _field(h, fid):
    m = re.search(r'id="%s"[^>]*>.*?</t[dh]>\s*<td[^>]*>(.*?)</td>' % fid, h, re.S)
    return strip(m.group(1))[:300] if m else ''


def info(title):
    if not title.startswith('File:'):
        title = 'File:' + title
    h = fetch(page_url(title))
    if h is None:
        return {'title': title, 'missing': True, 'ok': False, 'why': 'page not found'}
    h = h.replace('&#95;', '_')
    lic = [strip(x) for x in re.findall(r'class="licensetpl_short"[^>]*>(.*?)</span>', h, re.S)]
    links = sorted(set(re.findall(r'class="licensetpl_link"[^>]*>(.*?)</span>', h, re.S)))
    attr = [strip(x) for x in re.findall(r'class="licensetpl_attr"[^>]*>(.*?)</span>', h, re.S)]
    orig = re.search(r'class="fullImageLink"[^>]*>\s*<a href="([^"]+)"', h)
    orig = html.unescape(orig.group(1)).split('?')[0] if orig else ''
    if orig.startswith('//'):
        orig = 'https:' + orig
    # the ORIGINAL size sits in <span class="fileInfo">(W × H pixels, ...); the first "pixels" on
    # the page is only the preview size
    size = (re.search(r'class="fileInfo">\(([\d,]+) (?:&#215;|×) ([\d,]+) pixels', h)
            or re.search(r'([\d,]+) (?:&#215;|×) ([\d,]+) pixels', h))
    w = hgt = 0
    if size:
        g = [x for x in size.groups() if x]
        w, hgt = int(g[0].replace(',', '')), int(g[1].replace(',', ''))
    cats = [urllib.parse.unquote(x).replace('_', ' ') for x in re.findall(r'href="/wiki/(Category:[^"#?]+)"', h.split('id="mw-normal-catlinks"')[-1][:20000])] if 'mw-normal-catlinks' in h else []
    low = h.lower()
    flags = [name for name, rx in BAD_MARKS if re.search(rx, low)]
    personality = 'personality rights' in low
    trademark = 'trademark' in low
    uniq = []
    for x in lic:
        if x and x not in uniq:
            uniq.append(x)
    good = [x for x in uniq if LIC_OK.match(x) and not re.search(r'\bNC\b|\bND\b|non-?commercial|no ?deriv', x, re.I)]
    bad_lic = [x for x in uniq if re.search(r'\bNC\b|\bND\b|non-?commercial|no ?deriv', x, re.I)]
    why = []
    if not uniq:
        why.append('no machine-readable licence')
    if uniq and not good:
        why.append('licence not in accepted list: %s' % ', '.join(uniq))
    if flags:
        why.append('flags: %s' % ', '.join(flags))
    if not orig:
        why.append('no original file link')
    out = {
        'title': title,
        'page': page_url(title),
        'original': orig,
        'width': w, 'height': hgt,
        'licenses': uniq,
        'license_used': good[0] if good else '',
        'license_urls': links,
        'attribution_required_text': attr[0] if attr else '',
        'author': _field(h, 'fileinfotpl_aut'),
        'source': _field(h, 'fileinfotpl_src'),
        'date': _field(h, 'fileinfotpl_date'),
        'description': _field(h, 'fileinfotpl_desc'),
        'categories': cats[:30],
        'personality_rights_notice': personality,
        'trademark_notice': trademark,
        'flags': flags,
        'also_offered_licences_rejected': bad_lic,
        'ok': not why,
        'why': '; '.join(why),
    }
    return out


def wp(title):
    """File links used in an English Wikipedia article (they may be Commons files or local
    non-free files: always run `info` on Commons; non-free local files come back 'page not found')."""
    h = fetch('https://en.wikipedia.org/wiki/' + urllib.parse.quote(title.replace(' ', '_'), safe=':/()\',!&'))
    if h is None:
        return {'title': title, 'missing': True}
    out = []
    for x in re.findall(r'href="(?:https://en\.wikipedia\.org)?/wiki/(File:[^"#?]+)"', h):
        t = urllib.parse.unquote(html.unescape(x)).replace('_', ' ')
        if t not in out:
            out.append(t)
    cats = sorted(set(urllib.parse.unquote(x).replace('_', ' ') for x in re.findall(r'commons\.wikimedia\.org/wiki/(Category:[^"#?]+)', h)))
    return {'title': title, 'files': out, 'commons_categories': cats}


MET = 'https://collectionapi.metmuseum.org/public/collection/v1'


def met_search(q):
    d = json.loads(fetch(MET + '.1/search?hasImages=true&limit=40&q=' + urllib.parse.quote(q)) or '{}')
    return d


def met_obj(oid):
    d = json.loads(fetch('%s/objects/%s' % (MET, oid)) or '{}')
    keep = ['objectID', 'title', 'isPublicDomain', 'primaryImage', 'primaryImageSmall', 'artistDisplayName',
            'objectDate', 'culture', 'medium', 'classification', 'department', 'creditLine', 'objectURL']
    r = {k: d.get(k) for k in keep}
    r['ok'] = bool(d.get('isPublicDomain')) and bool(d.get('primaryImage'))
    r['license_used'] = 'CC0 1.0 (The Met Open Access)' if r['ok'] else ''
    return r


def met_get(oid, outdir):
    if os.path.exists(outdir):
        raise SystemExit('OUTDIR must be a new directory: %s' % outdir)
    meta = met_obj(oid)
    os.makedirs(outdir)
    if meta['ok']:
        data = fetch(meta['primaryImage'], binary=True)
        fn = os.path.join(outdir, 'image' + (os.path.splitext(meta['primaryImage'])[1].lower() or '.jpg'))
        with open(fn, 'wb') as f:
            f.write(data or b'')
        meta['downloaded'] = fn
        meta['bytes'] = len(data or b'')
    with open(os.path.join(outdir, 'meta.json'), 'w') as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    return meta


def thumb_url(orig, width):
    """upload.wikimedia.org/wikipedia/commons/a/ab/Name.jpg -> .../thumb/a/ab/Name.jpg/{w}px-Name.jpg"""
    m = re.match(r'(https://upload\.wikimedia\.org/wikipedia/commons/)([0-9a-f]/[0-9a-f]{2}/)([^/]+)$', orig)
    if not m:
        return orig
    name = m.group(3)
    ext = name.rsplit('.', 1)[-1].lower()
    t = '%sthumb/%s%s/%dpx-%s' % (m.group(1).replace('upload.', 'thumb.'), m.group(2), name, width, name)
    if ext in ('svg',):
        t += '.png'
    if ext in ('tif', 'tiff'):
        t = '%sthumb/%s%s/lossy-page1-%dpx-%s.jpg' % (m.group(1).replace('upload.', 'thumb.'), m.group(2), name, width, name)
    return t


def get(title, outdir, width=960):
    if os.path.exists(outdir):
        raise SystemExit('OUTDIR must be a new directory: %s' % outdir)
    meta = info(title)
    os.makedirs(outdir)
    with open(os.path.join(outdir, 'meta.json'), 'w') as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    if not meta.get('original'):
        return meta
    width = next((x for x in STEPS if x >= width), STEPS[-1])
    data = None
    if meta['original'].lower().endswith('.svg'):
        # vector logos: try the SVG source once (upload.wikimedia.org is often rate-limited from
        # this network); otherwise take the 1280 px PNG rendering from the thumbnail host.
        url = meta['original']
        try:
            data = fetch(url, binary=True, tries=1)
        except Exception:
            data = None
        if not data:
            url = thumb_url(meta['original'], 1280)
            data = fetch(url, binary=True)
    else:
        # raster photos: always a standard-size thumbnail from thumb.wikimedia.org (the host
        # Wikipedia pages embed); smaller originals are served at their own size by that host too.
        w0 = meta.get('width') or 0
        if w0 and w0 <= width:  # the host cannot upscale: take the largest standard size below
            width = max([x for x in STEPS if x < w0] or [STEPS[0]])
        url = thumb_url(meta['original'], width)
        data = fetch(url, binary=True)
    ext = os.path.splitext(urllib.parse.urlsplit(url).path)[1].lower() or '.bin'
    fn = os.path.join(outdir, 'image' + ext)
    with open(fn, 'wb') as f:
        f.write(data or b'')
    meta['downloaded'] = fn
    meta['downloaded_from'] = url
    meta['bytes'] = len(data or b'')
    with open(os.path.join(outdir, 'meta.json'), 'w') as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    return meta


if __name__ == '__main__':
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    cmd, arg = sys.argv[1], sys.argv[2]
    if cmd == 'cat':
        r = cat(arg)
    elif cmd == 'info':
        r = info(arg)
    elif cmd == 'wp':
        r = wp(arg)
    elif cmd == 'met-search':
        r = met_search(arg)
    elif cmd == 'met-info':
        r = met_obj(arg)
    elif cmd == 'met-get':
        r = met_get(arg, sys.argv[3])
    elif cmd == 'get':
        r = get(arg, sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 960)
    else:
        raise SystemExit(__doc__)
    print(json.dumps(r, ensure_ascii=False, indent=1))
