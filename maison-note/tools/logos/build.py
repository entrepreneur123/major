#!/usr/bin/env python3
"""Builds web/img/brand/<id>.svg|png (+ <id>-wm.*) and tools/photos/credits-logos.json.

Run:  python3 -I build.py DL_DIR WORK_DIR                    (the first set, list L below)
      python3 -I build.py DL_DIR WORK_DIR ENTRIES.json       (a later set, see entries-v4.json:
        {"logos": [[id, name, folder, options], ...], "none": [[id, name, tried, reason], ...]};
        only those brands are built and their records are merged into the existing credits file)
  DL_DIR   folder with one sub-folder per download made by tools/photos/commons.py get
           (image.svg or image.png + meta.json); treated as untrusted input.
  WORK_DIR scratch folder for sanitised / intermediate files.
Steps per logo
  SVG: sanitize.py (allow-list) -> drop shapes for variants (by shape centre y, in source units)
       -> measure.cjs (Chromium render) -> viewBox = ink box + 2 % of ink height, no width/height.
  PNG: (Commons served only a PNG rendering) crop to ink (alpha, or non-white when opaque),
       keep transparency; wordmark variant = selected horizontal ink bands.
"""
import json, os, re, subprocess, sys
from lxml import etree
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT = os.path.join(ROOT, 'web', 'img', 'brand')
CREDITS = os.path.join(ROOT, 'tools', 'photos', 'credits-logos.json')
SVGNS = 'http://www.w3.org/2000/svg'
SHAPES = {'path', 'rect', 'circle', 'ellipse', 'line', 'polyline', 'polygon', 'use'}
MARGIN = 0.02  # of ink height, each side
PNG_MAX_H = 256

# id, name, dl folder, options
#   main_keep / wm_keep: (lo, hi) keep only shapes whose bbox centre y is in [lo, hi] (source units)
#   wm_src: other dl folder holding the wordmark-only file
#   wm_bands: (start, stop) slice of horizontal ink bands for a PNG wordmark variant
#   main_bands: the same for the main file (drops a tagline that is not part of the brand name)
#   main_box / wm_box: [x0, y0, x1, y1] as fractions of the source canvas; only that part is shown
#                      (same numbers work for an SVG and for its PNG rendering)
#   main_erase / wm_erase: list of such boxes; whatever has its centre (SVG shapes) or lies (PNG
#                      pixels) inside one of them is removed, e.g. a small line set under an arched name
#   ink: '#rrggbb' for a one-colour raster on an opaque white ground: becomes that colour with alpha
L = [
    ('hermes', 'Hermès', 'hermes', {'notes': 'Wordmark only (HERMÈS, used since the 1930s). The carriage (Duc attelé) emblem is not available under PD/CC0: en.wikipedia "Hermès.svg" is a local non-free file; Commons "Hermes Logo.png" (2026 upload, claimed CC0 by a third party, raster) was not used because the licence claim for the drawn emblem is doubtful.'}),
    ('chanel', 'Chanel', 'chanel', {'notes': 'CHANEL wordmark. The interlocking-CC logo is only a local non-free file on en.wikipedia.'}),
    ('louis-vuitton', 'Louis Vuitton', 'louis-vuitton', {'notes': 'LOUIS VUITTON wordmark (Futura-style). Monogram version exists on Commons separately (not used).'}),
    ('dior', 'Dior', 'dior', {'notes': 'DIOR uppercase wordmark, Commons "Dior Logo 2022.svg" (the older mixed-case "Dior Logo.svg" was not used).'}),
    ('celine', 'Celine', 'celine', {'notes': 'CELINE without accent (2018 form).'}),
    ('saint-laurent', 'Saint Laurent', 'saint-laurent', {'notes': 'SAINT LAURENT wordmark (Commons 2022 file), not the YSL monogram.'}),
    ('goyard', 'Goyard', 'goyard', {'wm_keep': (79, 95), 'notes': 'Full logo stacks the G emblem, GOYARD and the tagline MALLETIER DEPUIS 1853 / PARIS; the -wm variant keeps only GOYARD (the tagline is unreadable at small sizes).'}),
    ('cartier', 'Cartier', 'cartier', {'notes': 'Cartier script wordmark.'}),
    ('van-cleef', 'Van Cleef & Arpels', 'van-cleef', {'notes': 'Van Cleef & Arpels wordmark; file colour is #191919 (near-black).'}),
    ('boucheron', 'Boucheron', 'boucheron', {'wm_keep': (0, 120), 'notes': 'Full logo has the tagline PARIS DEPUIS 1858 under BOUCHERON; the -wm variant drops the tagline (tagline, not an emblem).'}),
    ('maison-margiela', 'Maison Margiela', 'maison-margiela', {'wm_keep': (-1, 60), 'notes': 'Full logo has PARIS under the name; the -wm variant drops PARIS. Commons file has no date; the WP infobox also uses it.'}),
    ('gucci', 'Gucci', 'gucci', {'notes': 'GUCCI wordmark; file colour #231f20 (near-black).'}),
    ('prada', 'Prada', 'prada', {'notes': 'PRADA wordmark only (no MILANO line, no crest).'}),
    ('miu-miu', 'Miu Miu', 'miu-miu', {'notes': 'miu miu wordmark (in use since 1993).'}),
    ('bottega-veneta', 'Bottega Veneta', 'bottega-veneta', {'notes': 'Serif BOTTEGA VENETA wordmark. The Commons file is coloured #2d2a08 (very dark olive), kept as is; the brand usually shows it in black. Commons file has no date.'}),
    ('fendi', 'Fendi', 'fendi', {'wm_keep': (120, 260), 'notes': 'Full logo stacks the FF emblem above FENDI; -wm keeps FENDI only. File colour #231f20.'}),
    ('brunello-cucinelli', 'Brunello Cucinelli', 'brunello-cucinelli', {'notes': 'Commons has only a PNG (PD-textlogo, 2026 upload); delivered as PNG cropped to ink. Source PNG is 960x58 px, so it is sharp up to about 29 px tall at 2x.'}),
    ('max-mara', 'Max Mara', 'max-mara', {'notes': 'MaxMara wordmark.'}),
    ('bulgari', 'Bulgari', 'bulgari', {'notes': 'BVLGARI wordmark.'}),
    ('moncler', 'Moncler', 'moncler', {'main_keep': (-1, 60), 'notes': 'Derived from Commons "Logo Moncler Group.svg" by removing the small word GROUP under MONCLER (the fashion brand uses MONCLER alone). The Moncler bell/rooster badge is not included.'}),
    ('loewe', 'Loewe', 'loewe', {'notes': 'LOEWE wordmark introduced 2014 (M/M Paris).'}),
    ('burberry', 'Burberry', 'burberry', {'notes': '2023 serif BURBERRY wordmark (Commons "Logo Burberry 01.svg", CC0). The Equestrian Knight is on Commons only as separate PNG renders of older lockups (1901 Prorsum / Established 1856), so it is not combined here.'}),
    ('montblanc', 'Montblanc', 'montblanc', {'outdated': 'possibly', 'notes': 'Commons only gave a PNG rendering of "Montblanc logo.svg" (SVG source refused twice). It shows the stacked MONT / BLANC wordmark with the snowcap emblem (2011 upload). The brand also uses a single-line MONTBLANC wordmark today; not verified which is current, so treat as possibly outdated. No -wm variant (emblem sits beside the text).'}),
    ('rolex', 'Rolex', 'rolex-crown', {'wm_src': 'rolex', 'notes': 'Full logo (crown over ROLEX) exists on Commons only as PNG ("Logo da Rolex.png", PD-textlogo); the -wm variant is the SVG "Rolex wordmark logo.svg" (green ROLEX).'}),
    ('tiffany', 'Tiffany & Co.', 'tiffany', {'notes': 'Tiffany & Co. wordmark, modified 2024 version (Commons licence: PD shape).'}),
    ('the-row', 'The Row', 'the-row', {'notes': 'THE ROW wordmark. Commons file has no date.'}),
    ('omega', 'Omega', 'omega', {'wm_keep': (70, 140), 'notes': 'Red Ω over OMEGA; -wm keeps OMEGA only.'}),
    ('patek-philippe', 'Patek Philippe', 'patek-philippe', {'wm_keep': (-1, 18), 'notes': 'Commons "Patek Philippe wordmark.svg" (PATEK PHILIPPE / GENEVE); the Calatrava cross is not included, and the letterforms of this community drawing may differ slightly from the official logotype. -wm drops GENEVE.'}),
    ('audemars-piguet', 'Audemars Piguet', 'audemars-piguet', {'wm_bands': (1, 2), 'notes': 'PNG rendering of Commons "Logo Audemars Piguet.svg" (AP monogram, AUDEMARS PIGUET, tagline). Source PNG is greyscale on white; converted to black with alpha. -wm keeps the AUDEMARS PIGUET line only.'}),
    ('jaeger-lecoultre', 'Jaeger-LeCoultre', 'jaeger-lecoultre', {'wm_bands': (1, None), 'notes': 'Commons has only a PNG (PD-textlogo, 2024 upload). -wm drops the emblem above the wordmark.'}),
    ('iwc', 'IWC Schaffhausen', 'iwc', {'wm_keep': (-1, 45), 'notes': 'IWC / SCHAFFHAUSEN; -wm keeps IWC only. Commons date 2008.'}),
    ('panerai', 'Panerai', 'panerai', {'notes': 'PANERAI wordmark (Commons dates it 1980s).'}),
    ('tudor', 'Tudor', 'tudor', {'wm_bands': (-1, None), 'notes': 'PNG rendering of Commons "Tudor (Uhrenmarke) logo.svg": red shield over TUDOR; -wm keeps TUDOR.'}),
    ('vacheron-constantin', 'Vacheron Constantin', 'vacheron-constantin', {'wm_keep': (80, 140), 'notes': 'Maltese cross over VACHERON CONSTANTIN, gold #978555 as in the Commons file (2009). A black 2008 version also exists on Commons. -wm drops the cross.'}),
    ('grand-seiko', 'Grand Seiko', 'grand-seiko', {'wm_bands': (-1, None), 'notes': 'PNG rendering of Commons "Grand Seiko Logo.svg" (GS over Grand Seiko, post-2017 form); -wm keeps "Grand Seiko".'}),
    ('chopard', 'Chopard', 'chopard', {'wm_keep': (-1, 165), 'notes': 'Chopard script with GENÈVE; -wm keeps the script only.'}),
    ('piaget', 'Piaget', 'piaget', {'notes': 'PIAGET wordmark.'}),
    ('chaumet', 'Chaumet', 'chaumet-logo', {'wm_src': 'chaumet', 'notes': 'Both files are PNG renderings (SVG source refused): full logo = tiara emblem over CHAUMET PARIS ("Chaumet - logo (France).svg"); -wm = "Chaumet - wordmark (France).svg" (CHAUMET / PARIS). Navy colour as in the files.'}),
    ('mikimoto', 'Mikimoto', 'mikimoto', {'notes': 'PNG rendering of Commons "Mikimoto logo.svg" (MIKIMOTO wordmark, dated 1966 on Commons).'}),
    ('pomellato', 'Pomellato', 'pomellato', {'notes': 'PNG rendering of Commons "Pomellato logo.svg" (script, dated 1967).'}),
    ('ferragamo', 'Ferragamo', 'ferragamo', {'notes': 'FERRAGAMO wordmark of the 2022 rebrand (Commons title misspelt "Fergamo").'}),
    ('tods', "Tod's", 'tods', {'notes': "TOD'S wordmark (Commons 'Tods.svg', described as Tod's Group logo)."}),
    ('jimmy-choo', 'Jimmy Choo', 'jimmy-choo', {'notes': 'JIMMY CHOO wordmark.'}),
    ('balenciaga', 'Balenciaga', 'balenciaga', {'notes': 'BALENCIAGA 2017 wordmark.'}),
    ('valentino', 'Valentino', 'valentino', {'wm_keep': (5000, 10000), 'notes': 'V-in-oval emblem over VALENTINO (Commons 2018 file); -wm keeps VALENTINO only.'}),
    ('givenchy', 'Givenchy', 'givenchy', {'notes': 'PNG rendering of Commons "Givenchy - wordmark (France, 2003).svg". Wide-tracked GIVENCHY; not verified against any later revision.'}),
    ('alexander-mcqueen', 'Alexander McQueen', 'alexander-mcqueen', {'notes': 'McQUEEN wordmark of the 2024 rebrand.'}),
    ('mulberry', 'Mulberry', 'mulberry', {'notes': 'PNG rendering of Commons "Mulberry logo.svg" (Mulberry wordmark, tree emblem not included).'}),
    ('rimowa', 'Rimowa', 'rimowa', {'notes': 'RIMOWA wordmark (2018).'}),
    ('st-dupont', 'S.T. Dupont', 'st-dupont', {'notes': 'Commons has only a PNG (PD-textlogo): S.T. Dupont script with PARIS.'}),
    ('berluti', 'Berluti', 'berluti', {'notes': 'PNG rendering of Commons "Berluti logo (2018).svg".'}),
    ('zegna', 'Zegna', 'zegna', {'notes': 'ZEGNA wordmark (2021 rebrand from Ermenegildo Zegna).'}),
]

NONE = [
    ('loro-piana', 'Loro Piana', ['en.wikipedia "Loro Piana logo.svg" (local non-free, not on Commons)', 'Commons "Loro Piana logo.png" (CC BY-SA 4.0: not PD/CC0)'], 'only a non-free file and a CC BY-SA raster'),
    ('khaite', 'Khaite', ['en.wikipedia "Khaite" (no logo file)', 'Commons "Category:Khaite" (does not exist)'], 'no logo file on Commons or en.wikipedia'),
    ('thom-browne', 'Thom Browne', ['en.wikipedia "Thom Browne" (designer article, no logo)', 'Commons "Category:Thom Browne" (no logo files)', 'Commons "SVG logos of fashion companies in the United States" (not listed)'], 'no logo file on Commons'),
    ('delvaux', 'Delvaux', ['en.wikipedia "Delvaux logo.svg" (local non-free, not on Commons)', 'Commons "Logo-delvaux.jpg" (CC BY-SA 3.0, 200x100 jpg)'], 'only a non-free file and a small CC BY-SA raster'),
    ('breitling', 'Breitling', ['Commons "Logo Breitling 2018 1884 P.png" (CC BY-SA 4.0)', 'Commons "Breitling Full Logo.png" (CC BY-SA 4.0)'], 'Commons files are CC BY-SA, not PD/CC0'),
    ('christian-louboutin', 'Christian Louboutin', ['en.wikipedia "Christian Louboutin logo.svg" (local non-free, not on Commons)', 'Commons "Category:Christian Louboutin" (no logo files)'], 'only a non-free file'),
    ('manolo-blahnik', 'Manolo Blahnik', ['en.wikipedia "Manolo Blahnik" (no logo file)', 'Commons "Category:Manolo Blahnik" (no logo files)'], 'no logo file found'),
    ('roger-vivier', 'Roger Vivier', ['en.wikipedia "Roger Vivier" (no logo file)', 'Commons "Category:Roger Vivier" (no logo files)'], 'no logo file found'),
    ('messika', 'Messika', ['en.wikipedia "Messika" (no article)', 'Commons "Category:Messika" (does not exist)'], 'no logo file found'),
    ('moynat', 'Moynat', ['en.wikipedia "Moynat logo.png" (local non-free, not on Commons)', 'Commons "Category:Moynat" (only "LogoTrainOriginalWeb.jpg", not checked as a brand wordmark)'], 'only a non-free file'),
]


def local(t):
    return t.split('}', 1)[1] if isinstance(t, str) and '}' in t else t


def shape_elems(root):
    out = []
    for el in root.iter():
        if not isinstance(el.tag, str) or local(el.tag) not in SHAPES:
            continue
        if any(local(a.tag) in ('defs', 'clipPath', 'mask') for a in el.iterancestors()):
            continue
        out.append(el)
    return out


def measure(files, tag):
    outj = os.path.join(WORK, 'measure-%s.json' % tag)
    subprocess.run(['node', os.path.join(HERE, 'measure.cjs'), outj] + files, check=True, cwd=HERE,
                   stdout=subprocess.DEVNULL)
    return json.load(open(outj))


NAMED = {'black': '#000000', 'white': '#ffffff', 'red': '#ff0000', 'none': None}


def norm(c):
    c = (c or '').strip().lower()
    if c in NAMED:
        return NAMED[c]
    m = re.fullmatch(r'#([0-9a-f]{3})', c)
    if m:
        return '#' + ''.join(x * 2 for x in m.group(1))
    if re.fullmatch(r'#[0-9a-f]{6}', c):
        return c
    m = re.fullmatch(r'rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)', c)
    if m:
        return '#%02x%02x%02x' % tuple(int(x) for x in m.groups())
    return c


def svg_colors(root):
    ids = {e.get('id'): e for e in root.iter() if isinstance(e.tag, str) and e.get('id')}
    cols = []

    def inherited(el, attr, default):
        for e in [el] + list(el.iterancestors()):
            if e.get(attr) is not None:
                return e.get(attr)
        return default

    for el in shape_elems(root):
        if inherited(el, 'display', '') == 'none':
            continue
        for attr, default in (('fill', 'black'), ('stroke', 'none')):
            v = inherited(el, attr, default)
            if attr == 'stroke' and (_num(inherited(el, 'stroke-width', '1')) == 0 or
                                     _num(inherited(el, 'stroke-opacity', '1')) == 0):
                continue  # invisible stroke
            if attr == 'fill' and _num(inherited(el, 'fill-opacity', '1')) == 0:
                continue
            if v.strip().lower() == 'currentcolor':
                v = inherited(el, 'color', 'black')
            m = re.match(r'url\(#([^)]+)\)', v.strip())
            vals = [v]
            if m and m.group(1) in ids:
                vals = [s.get('stop-color', 'black') for s in ids[m.group(1)].iter() if local(s.tag) == 'stop']
            for x in vals:
                n = norm(x)
                if n and n not in cols:
                    cols.append(n)
    return cols


def _num(s):
    m = re.match(r'\s*(-?[0-9.]+)', s or '')
    return float(m.group(1)) if m else None


def effective_viewbox(root):
    """When width/height and viewBox have different aspect ratios, the published rendering shows
    more (meet) or less (slice) than the viewBox. Replace the viewBox by the area actually shown
    and drop width/height, so measuring and the final file match what the source displayed."""
    vb = [float(v) for v in re.split(r'[\s,]+', root.get('viewBox', '').strip()) if v]
    w, h = root.get('width', ''), root.get('height', '')
    unit = lambda s: re.sub(r'^[\s0-9.eE+-]+', '', s)
    if len(vb) != 4 or not _num(w) or not _num(h) or '%' in w + h or unit(w) != unit(h):
        return
    par = (root.get('preserveAspectRatio') or 'xMidYMid meet').split()
    if par[0] == 'none':
        return
    ar = _num(w) / _num(h)
    vx, vy, vw, vh = vb
    if abs(ar - vw / vh) / (vw / vh) < 0.002:
        return
    slice_ = len(par) > 1 and par[1] == 'slice'
    if (ar > vw / vh) != slice_:   # widen horizontally
        nw = vh * ar
        k = {'xMin': 0, 'xMid': 0.5, 'xMax': 1}[par[0][:4]]
        vx, vw = vx - (nw - vw) * k, nw
    else:                          # extend vertically
        nh = vw / ar
        k = {'YMin': 0, 'YMid': 0.5, 'YMax': 1}[par[0][4:]]
        vy, vh = vy - (nh - vh) * k, nh
    root.set('viewBox', '%g %g %g %g' % (vx, vy, vw, vh))
    for a in ('width', 'height', 'preserveAspectRatio'):
        root.attrib.pop(a, None)


def build_svg(entry_id, src_svg, keep, dst_name, box=None, erase=None):
    """Returns (pre-file path, removed count)."""
    root = etree.parse(src_svg, etree.XMLParser(resolve_entities=False, no_network=True)).getroot()
    removed = 0
    effective_viewbox(root)
    if keep:
        m = SRC_MEASURE[src_svg]
        els = shape_elems(root)
        assert len(els) == len(m['shapes']), (entry_id, len(els), len(m['shapes']))
        for el, s in zip(els, m['shapes']):
            cy = s['y'] + s['h'] / 2
            if not (keep[0] <= cy <= keep[1]):
                el.getparent().remove(el)
                removed += 1
    if erase:
        x, y, w, h = [float(v) for v in re.split(r'[\s,]+', root.get('viewBox').strip())]
        els = shape_elems(root)
        shp = SRC_MEASURE[src_svg]['shapes']
        assert len(els) == len(shp), (entry_id, len(els), len(shp))
        for el, s in zip(els, shp):
            cx, cy = (s['x'] + s['w'] / 2 - x) / w, (s['y'] + s['h'] / 2 - y) / h
            if any(e[0] <= cx <= e[2] and e[1] <= cy <= e[3] for e in erase):
                el.getparent().remove(el)
                removed += 1
        if not removed:
            raise SystemExit('%s: nothing erased (letters are one path?)' % entry_id)
    if box:  # drop shapes fully outside the box, then narrow the viewBox to it
        x, y, w, h = [float(v) for v in re.split(r'[\s,]+', root.get('viewBox').strip())]
        bx, by, bX, bY = x + box[0] * w, y + box[1] * h, x + box[2] * w, y + box[3] * h
        els = shape_elems(root)
        shp = SRC_MEASURE[src_svg]['shapes']
        assert len(els) == len(shp), (entry_id, len(els), len(shp))
        for el, s in zip(els, shp):
            if s['x'] >= bX or s['y'] >= bY or s['x'] + s['w'] <= bx or s['y'] + s['h'] <= by:
                el.getparent().remove(el)
                removed += 1
        root.set('viewBox', '%g %g %g %g' % (bx, by, bX - bx, bY - by))
        for a in ('width', 'height', 'preserveAspectRatio'):
            root.attrib.pop(a, None)
    pre = os.path.join(WORK, dst_name + '.pre.svg')
    open(pre, 'w').write(etree.tostring(root, encoding='unicode'))
    return pre, removed


def finalize_svg(pre, m, dst):
    root = etree.parse(pre, etree.XMLParser(resolve_entities=False, no_network=True)).getroot()
    x, y, w, h = m['ink']
    pad = MARGIN * h
    vb = [x - pad, y - pad, w + 2 * pad, h + 2 * pad]
    for a in ('width', 'height', 'x', 'y', 'preserveAspectRatio', 'version', 'id'):
        if a in root.attrib:
            del root.attrib[a]
    root.set('viewBox', ' '.join(('%.3f' % v).rstrip('0').rstrip('.') for v in vb))
    txt = etree.tostring(root, encoding='unicode')
    open(dst, 'w').write(txt + '\n')
    return {'aspect': round(vb[2] / vb[3], 4), 'colors': svg_colors(root), 'bytes': len(txt)}


def png_rgba(path, ink=None):
    im = Image.open(path)
    note = ''
    if ink:  # one-colour logo on opaque white: darkness relative to the ink colour becomes alpha
        g = im.convert('RGBA')
        flat = Image.new('RGBA', g.size, (255, 255, 255, 255))
        flat.alpha_composite(g)
        g = flat.convert('L')
        rgb = tuple(int(ink[i:i + 2], 16) for i in (1, 3, 5))
        lum = Image.new('RGB', (1, 1), rgb).convert('L').getpixel((0, 0))
        k = 255 / max(1, 250 - lum)  # 250: JPEG noise in the white ground stays fully transparent
        a = g.point(lambda v: max(0, min(255, round((250 - v) * k))))
        out = Image.merge('RGBA', tuple(Image.new('L', g.size, c) for c in rgb) + (a,))
        return out, 'one-colour raster on white converted to %s with alpha' % ink
    if im.mode == 'L':
        g = im
        if min(g.get_flattened_data()) < 128 and _bg_white(g):
            a = g.point(lambda v: 255 - v)
            im = Image.merge('RGBA', (Image.new('L', g.size, 0),) * 3 + (a,))
            note = 'greyscale-on-white source converted to black with alpha'
    im = im.convert('RGBA')
    return im, note


def _bg_white(g):
    w, h = g.size
    return all(g.getpixel(p) > 245 for p in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)])


def ink_mask(im):
    a = im.getchannel('A')
    if a.getextrema()[0] < 250:  # has transparency
        return a.point(lambda v: 255 if v > 12 else 0)
    rgb = im.convert('RGB')
    return Image.eval(rgb.convert('L'), lambda v: 255 if v < 245 else 0)


def bands(mask):
    w, h = mask.size
    px = mask.load()
    rows = [any(px[x, y] for x in range(0, w)) for y in range(h)]
    out, start = [], None
    for y, r in enumerate(rows + [False]):
        if r and start is None:
            start = y
        if not r and start is not None:
            out.append([start, y])
            start = None
    # merge bands separated by gaps under 1 % of image height (accents, underlines close by)
    merged = []
    for b in out:
        if merged and b[0] - merged[-1][1] < max(2, 0.01 * h):
            merged[-1][1] = b[1]
        else:
            merged.append(b)
    return merged


def raster(dl, folder):
    """Downloaded raster of a folder (PNG, or JPEG/WebP when Commons has nothing better)."""
    for ext in ('png', 'jpg', 'jpeg', 'webp'):
        p = os.path.join(dl, folder, 'image.' + ext)
        if os.path.exists(p):
            return p
    raise SystemExit('no image in %s' % folder)


def finalize_png(src, dst, band_slice=None, ink=None, box=None, erase=None):
    im, note = png_rgba(src, ink)
    for e in erase or []:
        W, H = im.size
        im.paste((255, 255, 255, 0), (round(e[0] * W), round(e[1] * H), round(e[2] * W), round(e[3] * H)))
    if box:
        W, H = im.size
        im = im.crop((round(box[0] * W), round(box[1] * H), round(box[2] * W), round(box[3] * H)))
    mask = ink_mask(im)
    if band_slice:
        bs = bands(mask)
        sel = bs[slice(*band_slice)]
        y0, y1 = sel[0][0], sel[-1][1]
        sub = Image.new('L', mask.size, 0)
        sub.paste(mask.crop((0, y0, mask.size[0], y1)), (0, y0))
        mask = sub
        note = (note + '; ' if note else '') + 'bands %s of %s kept' % (band_slice, [tuple(b) for b in bs])
    bb = mask.getbbox()
    pad = max(1, round(MARGIN * (bb[3] - bb[1])))
    box = (max(0, bb[0] - pad), max(0, bb[1] - pad), min(im.size[0], bb[2] + pad), min(im.size[1], bb[3] + pad))
    out = im.crop(box)
    if band_slice:  # blank anything outside the kept bands but inside the box
        mk = mask.crop(box)
        a = out.getchannel('A')
        from PIL import ImageChops
        out.putalpha(ImageChops.multiply(a, mk.point(lambda v: 255 if v else 0)) if a.getextrema()[0] < 250 else a)
    if out.size[1] > PNG_MAX_H:  # app shows logos at 14-64 px; 256 px keeps 4x headroom
        out = out.resize((round(out.size[0] * PNG_MAX_H / out.size[1]), PNG_MAX_H), Image.LANCZOS)
    out.save(dst, optimize=True)
    # colours: opaque pixels quantised, share > 3 %
    px = [p for p in out.get_flattened_data() if p[3] > 200]
    cnt = {}
    for r, g, b, _ in px:
        k = (r // 16 * 16 + 8, g // 16 * 16 + 8, b // 16 * 16 + 8)
        cnt[k] = cnt.get(k, 0) + 1
    tot = sum(cnt.values()) or 1
    cols, cols_rgb = [], []
    for k, n in sorted(cnt.items(), key=lambda kv: -kv[1]):
        if n / tot < 0.03:
            break
        # report the mean real colour of that bucket
        sel = [p for p in px if (p[0] // 16 * 16 + 8, p[1] // 16 * 16 + 8, p[2] // 16 * 16 + 8) == k]
        c = tuple(round(sum(p[i] for p in sel) / len(sel)) for i in range(3))
        # buckets split one ink colour across a boundary: skip colours close to one already listed
        if any(sum((a - b) ** 2 for a, b in zip(c, d)) ** 0.5 < 32 for d in cols_rgb):
            continue
        cols_rgb.append(c)
        cols.append('#%02x%02x%02x' % c)
    if _opaque_bg(out):
        note = (note + '; ' if note else '') + 'opaque white background kept (source had no transparency)'
        cols = [c for c in cols if c not in ('#ffffff', '#fefefe', '#fdfdfd')]
    return {'aspect': round(out.size[0] / out.size[1], 4), 'colors': cols, 'px': list(out.size), 'note': note}


def _opaque_bg(im):
    return im.getchannel('A').getextrema()[0] >= 250


def main():
    global WORK, SRC_MEASURE, L, NONE
    dl, WORK = sys.argv[1], sys.argv[2]
    merge = len(sys.argv) > 3
    if merge:
        ent = json.load(open(sys.argv[3]))
        L, NONE = [tuple(e) for e in ent['logos']], [tuple(e) for e in ent['none']]
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(WORK, exist_ok=True)
    # 1. sanitise every SVG used
    san = {}
    for folder in sorted({e[2] for e in L} | {e[3]['wm_src'] for e in L if 'wm_src' in e[3]}):
        src = os.path.join(dl, folder, 'image.svg')
        if os.path.exists(src):
            dst = os.path.join(WORK, folder + '.san.svg')
            r = subprocess.run([sys.executable, '-I', os.path.join(HERE, 'sanitize.py'), src, dst],
                               capture_output=True, text=True)
            if r.returncode:
                raise SystemExit(r.stderr or r.stdout)
            san[folder] = (dst, json.loads(r.stdout))
    SRC_MEASURE = measure([v[0] for v in san.values()], 'src')
    # 2. variants
    jobs = []  # (entry, variant, kind, src, keep/bands, dst)
    for eid, name, folder, o in L:
        for var in ('main', 'wm'):
            f = folder
            keep = o.get('main_keep') if var == 'main' else o.get('wm_keep')
            bsl = o.get('wm_bands') if var == 'wm' else o.get('main_bands')
            box = o.get('main_box') if var == 'main' else o.get('wm_box')
            erase = o.get('main_erase') if var == 'main' else o.get('wm_erase')
            if var == 'wm':
                if 'wm_src' in o:
                    f = o['wm_src']
                elif not keep and not bsl and not box and not erase:
                    continue
            stem = eid + ('-wm' if var == 'wm' else '')
            if f in san:
                jobs.append((eid, var, 'svg', san[f][0], keep, stem, f, box, erase))
            else:
                jobs.append((eid, var, 'png', raster(dl, f), bsl, stem, f, box, erase))
    pres = {}
    for j in jobs:
        if j[2] == 'svg':
            pres[j[5]] = build_svg(j[0], j[3], j[4], j[5], j[7], j[8])
    mm = measure([p[0] for p in pres.values()], 'pre')
    results = {}
    for eid, var, kind, src, sel, stem, folder, box, erase in jobs:
        for ext in ('svg', 'png'):  # remove stale output of the other format
            p = os.path.join(OUT, stem + '.' + ext)
            if os.path.exists(p) and ext != kind:
                os.remove(p)
        dst = os.path.join(OUT, stem + '.' + kind)
        if kind == 'svg':
            pre, removed = pres[stem]
            r = finalize_svg(pre, mm[pre], dst)
            r['removed_shapes'] = removed
            r['sanitize'] = san[folder][1]
        else:
            r = finalize_png(src, dst, sel, dict((e[0], e[3]) for e in L)[eid].get('ink'), box, erase)
        r.update(kind=kind, file=os.path.relpath(dst, os.path.join(ROOT, 'web')), folder=folder)
        results[(eid, var)] = r
        print('%-24s %-4s %-3s aspect=%-7s colors=%s %s' % (stem, var, kind, r['aspect'], r['colors'], r.get('note', '') or ''))
    # 3. credits
    credits = []
    for eid, name, folder, o in L:
        meta = json.load(open(os.path.join(dl, folder, 'meta.json')))
        main = results[(eid, 'main')]
        wm = results.get((eid, 'wm'))
        cats = meta.get('categories', [])
        rec = {
            'id': eid, 'name': name,
            'file': main['file'], 'format': main['kind'],
            'page': meta['page'], 'source_title': meta['title'],
            'license': meta['license_used'] + (' (%s)' % ', '.join(c[9:] for c in cats if c in ('Category:PD textlogo', 'Category:PD shape', 'Category:CC-PD-Mark', 'Category:PD US expired'))) if any(c in cats for c in ('Category:PD textlogo', 'Category:PD shape', 'Category:CC-PD-Mark', 'Category:PD US expired')) else meta['license_used'],
            'trademark_notice': bool(meta.get('trademark_notice')),
            'trademark_template': 'Category:With trademark' in cats,
            'colors': main['colors'], 'aspect': main['aspect'],
            'has_wordmark_variant': bool(wm),
            'wordmark_file': wm['file'] if wm else None,
            'wordmark_format': wm['kind'] if wm else None,
            'wordmark_colors': wm['colors'] if wm else None,
            'wordmark_aspect': wm['aspect'] if wm else None,
            'outdated': o.get('outdated', False),
            'notes': o['notes'] + ((' ' + main['note'] + '.') if main.get('note') else ''),
            'downloaded_from': meta.get('downloaded_from'),
        }
        if wm and wm['folder'] != folder:
            wmeta = json.load(open(os.path.join(dl, wm['folder'], 'meta.json')))
            rec['wordmark_source'] = {'page': wmeta['page'], 'source_title': wmeta['title'],
                                      'license': wmeta['license_used'],
                                      'trademark_notice': bool(wmeta.get('trademark_notice'))}
        credits.append(rec)
    for eid, name, tried, reason in NONE:
        credits.append({'id': eid, 'name': name, 'file': None, 'tried': tried, 'reason': reason})
    if merge:  # keep records of other brands in place, replace or append the ones built now
        old = json.load(open(CREDITS))
        new = {c['id']: c for c in credits}
        credits = [new.pop(c['id'], c) for c in old] + [c for c in credits if c['id'] in new]
    json.dump(credits, open(CREDITS, 'w'), ensure_ascii=False, indent=1)
    print('credits', len(credits), CREDITS)


if __name__ == '__main__':
    main()
