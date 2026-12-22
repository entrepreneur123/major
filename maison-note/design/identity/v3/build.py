#!/usr/bin/env python3
"""MAISON NOTE identity v3: builds the wordmark, the Latin + Korean lockup and the MN monogram
for three options (A, B, C) as outlines, from OFL fonts, with hand spacing and custom details.

    python3 build.py --fonts <folder from fetch_fonts.py> [--install A]

Writes out/<option>/{wordmark,lockup,monogram,icon_foreground}.svg and out/options.json.
--install <option> also copies that option to web/img/mark/ (wordmark.svg, lockup.svg, monogram.svg)
and writes out/install.json, which tools/make_icons.cjs reads for the Android launcher icon.

Units: Latin cap height = 1000, baseline y = 0, y up (flipped to SVG y-down only when writing).
Needs: fonttools, skia-pathops (requirements.txt).
"""
import argparse
import json
import math
import os
import shutil
import sys

import pathops
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))  # maison-note/
UNION = pathops.PathOp.UNION
DIFF = pathops.PathOp.DIFFERENCE
INTER = pathops.PathOp.INTERSECTION

# ----------------------------------------------------------------------------- path helpers

def P():
    return pathops.Path()


def rect(x0, y0, x1, y1):
    p = P()
    p.moveTo(x0, y0); p.lineTo(x1, y0); p.lineTo(x1, y1); p.lineTo(x0, y1); p.close()
    return p


def poly(pts):
    p = P()
    p.moveTo(*pts[0])
    for q in pts[1:]:
        p.lineTo(*q)
    p.close()
    return p


def ellipse(cx, cy, rx, ry, n=4):
    """Ellipse from 4 cubic arcs (kappa)."""
    k = 0.5522847498
    p = P()
    p.moveTo(cx + rx, cy)
    p.cubicTo(cx + rx, cy + ry * k, cx + rx * k, cy + ry, cx, cy + ry)
    p.cubicTo(cx - rx * k, cy + ry, cx - rx, cy + ry * k, cx - rx, cy)
    p.cubicTo(cx - rx, cy - ry * k, cx - rx * k, cy - ry, cx, cy - ry)
    p.cubicTo(cx + rx * k, cy - ry, cx + rx, cy - ry * k, cx + rx, cy)
    p.close()
    return p


def U(*ps):
    out = P()
    for p in ps:
        out = pathops.op(out, p, UNION)
    return out


def D(a, *bs):
    for b in bs:
        a = pathops.op(a, b, DIFF)
    return a


def I(a, b):
    return pathops.op(a, b, INTER)


def T(p, dx=0.0, dy=0.0, sx=1.0, sy=None):
    sy = sx if sy is None else sy
    return p.transform(sx, 0, 0, sy, dx, dy)


def bounds(p):
    return p.bounds  # (xmin, ymin, xmax, ymax)


def embolden(p, w):
    """Grow the outline by w/2 on every side (mitred). Adds the same absolute amount to hairlines
    and stems, so it lowers contrast: used to keep hairlines alive at app-header size."""
    if w <= 0:
        return p
    s = pathops.Path(p)
    s.stroke(w, pathops.LineCap.BUTT_CAP, pathops.LineJoin.MITER_JOIN, 3.0)
    return U(p, s)


def thin(p, w):
    """Shrink the outline by w/2 on every side."""
    if w <= 0:
        return p
    s = pathops.Path(p)
    s.stroke(w, pathops.LineCap.BUTT_CAP, pathops.LineJoin.MITER_JOIN, 3.0)
    return D(p, s)


def to_d(p, nd=1):
    def ntos(v):
        s = ('%.*f' % (nd, v)).rstrip('0').rstrip('.')
        return '0' if s in ('-0', '') else s
    pen = SVGPathPen(None, ntos=ntos)
    p.draw(pen)
    return pen.getCommands()


# ----------------------------------------------------------------------------- fonts

class Font:
    """One instance of a (variable) font, normalised so that the cap height of H = 1000 units
    (or, for Hangul, so that the ink height of the reference syllable = 1000)."""
    cache = {}

    def __init__(self, folder, file, loc=None, ref='H'):
        path = os.path.join(ARGS.fonts, folder, file)
        if not os.path.exists(path):
            sys.exit(f'missing font {path}: run fetch_fonts.py first')
        tt = TTFont(path)
        if loc and 'fvar' in tt:
            tt = instantiateVariableFont(tt, loc)
        self.tt = tt
        self.gs = tt.getGlyphSet()
        self.cmap = tt.getBestCmap()
        self.scale = 1.0
        r = self.raw(ref)
        x0, y0, x1, y1 = bounds(r[0])
        self.scale = 1000.0 / (y1 - (0 if ref == 'H' else y0))
        self.base = 0 if ref == 'H' else y0

    def raw(self, ch):
        name = self.cmap[ord(ch)]
        g = self.gs[name]
        p = P()
        pen = TransformPen(p.getPen(), (self.scale, 0, 0, self.scale, 0, -getattr(self, 'base', 0) * self.scale))
        g.draw(pen)
        p = pathops.simplify(p)
        return p, g.width * self.scale

    def glyph(self, ch):
        p, adv = self.raw(ch)
        return Glyph(ch, p, adv)

    @classmethod
    def get(cls, key, folder, file, loc=None, ref='H'):
        k = (key, folder, file, json.dumps(loc, sort_keys=True), ref)
        if k not in cls.cache:
            cls.cache[k] = Font(folder, file, loc, ref)
        return cls.cache[k]


class Glyph:
    def __init__(self, ch, path, adv):
        self.ch, self.path, self.adv = ch, path, adv

    @property
    def lsb(self):
        return bounds(self.path)[0]

    @property
    def rsb(self):
        return self.adv - bounds(self.path)[2]

    def copy(self, path=None, adv=None):
        return Glyph(self.ch, self.path if path is None else path, self.adv if adv is None else adv)


def setline(glyphs, tracking=0.0, kern=None, space=None):
    """Lay out glyphs left to right. kern: {'AB': units} added between A and B. A ' ' glyph uses
    `space` as its whole advance. Returns list of (glyph, x) and the total path."""
    kern = kern or {}
    x = 0.0
    placed = []
    prev = None
    for g in glyphs:
        if g.ch == ' ':
            x += space - tracking  # the space replaces one tracking step
            prev = ' '
            continue
        if prev and prev != ' ':
            x += kern.get(prev + g.ch, 0.0)
        elif prev == ' ':
            pass
        placed.append((g, x))
        x += g.adv + tracking
        prev = g.ch
    return placed


def assemble(placed):
    return U(*[T(g.path, x) for g, x in placed])


def normalise(p, pad=0.0):
    """Move a path so its ink box starts at (pad, pad) in SVG coordinates (y down)."""
    x0, y0, x1, y1 = bounds(p)
    q = p.transform(1, 0, 0, -1, -x0 + pad, y1 + pad)
    return q, (x1 - x0 + 2 * pad, y1 - y0 + 2 * pad)


TITLES = {'wordmark': 'MAISON NOTE', 'lockup': 'MAISON NOTE 메종 노트', 'monogram': 'MN'}


def write_svg(path, p, pad=0.0, title='MAISON NOTE', fill='#111111', box=None, nd=1):
    if box is None:
        q, (w, h) = normalise(p, pad)
        w, h = math.ceil(w), math.ceil(h)
    else:
        q, (w, h) = p, box
    d = to_d(q, nd)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" role="img" aria-label="{title}">'
           f'<path fill="{fill}" d="{d}"/></svg>\n')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w') as f:
        f.write(svg)
    return w, h


# ----------------------------------------------------------------------------- stroke tools

def hsmear(p, d, rv=1.0):
    """Drag the outline sideways: Minkowski sum with a flat ellipse d wide and 2*rv tall, done as a
    round-joined stroke in a space squashed horizontally by k (a circle pen there is a flat
    ellipse here). Vertical strokes gain d, horizontal strokes only 2*rv: raises contrast and
    gives round shapes vertical stress, like a broad pen held flat."""
    if d <= 0:
        return p
    k = (d / 2) / rv
    q = p.transform(1 / k, 0, 0, 1, 0, 0)
    s = pathops.Path(q)
    s.stroke(2 * rv, pathops.LineCap.BUTT_CAP, pathops.LineJoin.ROUND_JOIN, 4.0)
    s.convertConicsToQuads()
    return U(q, s).transform(k, 0, 0, 1, 0, 0)


def contrast(p, w):
    """Make horizontals and the thin sides of curves w thinner while stems keep their weight."""
    return hsmear(thin(p, w), w)


def raise_vertex(p, v, foot=70.0, serif=40.0, flat=80.0):
    """Redraw the middle of a Didone M so its vertex sits at height v instead of on the baseline.
    Stems, serifs and the top junctions are the font's; the two diagonals are rebuilt as straight
    strokes with the font's own edge angles at the top and the same stroke widths, meeting in a
    flat-bottomed vertex `flat` wide."""
    f = Flat(p)
    def spans(y):
        xs = f.xs('h', y)
        return [(xs[i], xs[i + 1]) for i in range(0, len(xs) - 1, 2)]
    s5 = spans(500)
    xl, xr = s5[0][1] + 0.5, s5[-1][0] - 0.5                     # inner edges of the stems
    a6, a8 = spans(600), spans(800)
    thick6, thin6, thick8, thin8 = a6[1], a6[2], a8[1], a8[2]
    def line(p6, p8):                                           # x(y) through two measured points
        return lambda y: p6 + (p8 - p6) * (y - 600) / 200
    tl, tr = line(thick6[0], thick8[0]), line(thick6[1], thick8[1])
    nl, nr = line(thin6[0], thin8[0]), line(thin6[1], thin8[1])
    top = 1000.0
    wk, wn = tr(top) - tl(top), nr(top) - nl(top)                # horizontal widths at the top
    xc = (tl(0) + nr(0)) / 2                                     # keep the vertex where it was
    v0, v1 = xc - flat / 2, xc + flat / 2
    outer = poly([(tl(top), top), (nr(top), top), (v1, v), (v0, v)])
    # inner counter: right edge of the thick stroke and left edge of the thin one, parallel to
    # their outer edges, meeting at the crotch
    def edge(xa, ya, xb, yb, dx):
        return (xa + dx, ya), (xb + dx, yb)
    (k1, k2) = edge(tl(top), top, v0, v, wk)
    (n1, n2) = edge(nr(top), top, v1, v, -wn)
    def inter(p1, p2, p3, p4):
        x1, y1 = p1; x2, y2 = p2; x3, y3 = p3; x4, y4 = p4
        d = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
        t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / d
        return x1 + t * (x2 - x1), y1 + t * (y2 - y1)
    crotch = inter(k1, k2, n1, n2)
    notch = poly([(k1[0], top + 50), (n1[0], top + 50), (n1[0], top), crotch, (k1[0], top)])
    vee = D(outer, notch)
    region = poly([(xl, foot), (xl, top - serif), (xr, top - serif), (xr, foot), (xc + 150, foot),
                   (xc + 150, -80), (xc - 150, -80), (xc - 150, foot)])
    return U(D(p, region), vee)


class Flat:
    """Polyline approximation of a path, for measuring stroke thickness."""
    def __init__(self, p):
        from fontTools.pens.basePen import BasePen

        polys = []

        class Pen(BasePen):
            def _moveTo(s, a):
                s.cur = [a]; polys.append(s.cur)

            def _lineTo(s, a):
                s.cur.append(a)

            def _curveToOne(s, a, b, c):
                p0 = s.cur[-1]
                for i in range(1, 13):
                    t = i / 12; m = 1 - t
                    s.cur.append((m**3*p0[0] + 3*m*m*t*a[0] + 3*m*t*t*b[0] + t**3*c[0],
                                  m**3*p0[1] + 3*m*m*t*a[1] + 3*m*t*t*b[1] + t**3*c[1]))

            def _qCurveToOne(s, a, b):
                p0 = s.cur[-1]
                for i in range(1, 9):
                    t = i / 8; m = 1 - t
                    s.cur.append((m*m*p0[0] + 2*m*t*a[0] + t*t*b[0], m*m*p0[1] + 2*m*t*a[1] + t*t*b[1]))

            def _closePath(s):
                pass

        p.draw(Pen(None))
        self.polys = polys

    def xs(self, axis, c):
        out = []
        for poly in self.polys:
            n = len(poly)
            for i in range(n):
                a, b = poly[i], poly[(i + 1) % n]
                j, k = (1, 0) if axis == 'h' else (0, 1)
                if (a[j] <= c < b[j]) or (b[j] <= c < a[j]):
                    out.append(a[k] + (c - a[j]) * (b[k] - a[k]) / (b[j] - a[j]))
        return sorted(out)

    def runs(self, axis, c):
        xs = []
        for poly in self.polys:
            n = len(poly)
            for i in range(n):
                a, b = poly[i], poly[(i + 1) % n]
                j, k = (1, 0) if axis == 'h' else (0, 1)
                if (a[j] <= c < b[j]) or (b[j] <= c < a[j]):
                    xs.append(a[k] + (c - a[j]) * (b[k] - a[k]) / (b[j] - a[j]))
        xs.sort()
        return [xs[i + 1] - xs[i] for i in range(0, len(xs) - 1, 2)]


def spans(p, y):
    """Ink spans [(x0, x1), ...] of a path along the horizontal line at height y."""
    xs = Flat(p).xs('h', y)
    return [(xs[i], xs[i + 1]) for i in range(0, len(xs) - 1, 2)]


def zigzag_mn(m, n):
    """M and N sharing one stem: the M loses its right stem, and the N's thin left stem takes its
    place, standing on the top end of the M's thin right diagonal."""
    xr = spans(m, 500)[-1][0]                 # left edge of the M's right stem
    diag = [s for s in spans(m, 950) if s[1] < xr - 1][-1]   # thin diagonal near the top
    nl = spans(n, 500)[0][0]                  # left edge of the N's left stem
    return U(D(m, rect(xr - 0.5, -100, xr + 600, 1100)), T(n, diag[0] - nl))


def stroke_range(p, samples=120):
    """(thinnest, thickest) stroke in the outline: shortest/longest scanline runs, both directions.
    Runs under 3 units (tangents at curve extremes and serif tips) are ignored."""
    f = Flat(p)
    x0, y0, x1, y1 = bounds(p)
    rs = []
    for i in range(1, samples):
        rs += f.runs('h', y0 + (y1 - y0) * i / samples)
    nv = max(samples, int((x1 - x0) / (y1 - y0) * samples))
    for i in range(1, nv):
        rs += f.runs('v', x0 + (x1 - x0) * i / nv)
    rs = sorted(r for r in rs if r > 3)
    # thinnest = 2nd percentile, to skip the odd grazing cut at a serif corner
    return rs[int(len(rs) * 0.02)], rs[-1]


# ----------------------------------------------------------------------------- optical spacing

def profile(p, n=100, top=1000.0):
    """Left and right ink edge of a glyph on n scanlines across the cap band (None = no ink)."""
    f = Flat(p)
    L, R = [], []
    for i in range(n):
        y = top * (i + 0.5) / n
        xs = f.xs('h', y)
        L.append(xs[0] if xs else None)
        R.append(xs[-1] if xs else None)
    return L, R


def gap_area(Ra, Lb, d, depth):
    """Mean white between a glyph (right edge Ra) and the next one placed d units further right
    (left edge Lb), each scanline capped at (narrowest gap + depth): the area method of optical
    spacing (deep holes like the inside of a T or an A count only up to `depth`)."""
    gaps = [d + lb - ra for ra, lb in zip(Ra, Lb) if ra is not None and lb is not None]
    gmin = min(gaps) if gaps else d
    cap = gmin + depth
    total = 0.0
    for ra, lb in zip(Ra, Lb):
        total += cap if ra is None or lb is None else min(d + lb - ra, cap)
    return total / len(Ra)


def optical_offsets(glyphs, target, depth, extra=None):
    """x positions so that every adjacent pair has the same gap area (`target`), plus manual
    corrections `extra` {'AB': units}. Glyph ' ' is a fixed advance handled by the caller."""
    extra = extra or {}
    prof = [profile(g.path) if g.ch != ' ' else None for g in glyphs]
    xs = [0.0]
    for i in range(1, len(glyphs)):
        a, b = glyphs[i - 1], glyphs[i]
        if b.ch == ' ' or a.ch == ' ':
            xs.append(None)
            continue
        Ra, Lb = prof[i - 1][1], prof[i][0]
        lo, hi = -2000.0, 4000.0
        for _ in range(50):
            mid = (lo + hi) / 2
            if gap_area(Ra, Lb, mid, depth) < target:
                lo = mid
            else:
                hi = mid
        xs.append((lo + hi) / 2 + extra.get(a.ch + b.ch, 0.0))
    return xs


def setline_optical(glyphs, target, depth, space, extra=None):
    """Lay out with optical_offsets. The word space is also set by area: `space` is the gap area
    wanted between the last letter of a word and the first of the next."""
    offs = optical_offsets(glyphs, target, depth, extra)
    placed = []
    for i, g in enumerate(glyphs):
        if g.ch == ' ':
            continue
        if not placed:
            x = 0.0
        elif glyphs[i - 1].ch == ' ':
            pg, px = placed[-1]
            Ra, Lb = profile(pg.path)[1], profile(g.path)[0]
            lo, hi = -2000.0, 6000.0
            for _ in range(50):
                mid = (lo + hi) / 2
                if gap_area(Ra, Lb, mid, depth) < space:
                    lo = mid
                else:
                    hi = mid
            x = px + (lo + hi) / 2
        else:
            x = placed[-1][1] + offs[i]
        placed.append((g, x))
    return placed


# ----------------------------------------------------------------------------- Hangul

def hangul(font, text, tracking=0.0, space=300.0, kern=None, sx=1.0):
    """Set Hangul from `font` (normalised so the ink height of 노 = 1000), optionally narrowed by sx."""
    gl = []
    for ch in text:
        if ch == ' ':
            gl.append(Glyph(' ', P(), 0))
        else:
            g = font.glyph(ch)
            gl.append(g.copy(path=T(g.path, 0, 0, sx, 1), adv=g.adv * sx))
    return assemble(setline(gl, tracking=tracking, kern=kern, space=space))


def stack(top, bottom, scale_bottom, gap):
    """Centre `bottom` (scaled) under `top`; gap = distance from top's baseline (0) to bottom's top."""
    tx0, _, tx1, _ = bounds(top)
    b = T(bottom, 0, 0, scale_bottom)
    bx0, by0, bx1, by1 = bounds(b)
    dx = (tx0 + tx1) / 2 - (bx0 + bx1) / 2
    dy = -gap - by1
    return U(top, T(b, dx, dy))


# ----------------------------------------------------------------------------- options
# Each option returns the outlines (cap height 1000) and notes for the README/board.

def didone_O(w, stem, hair, over=13, lsb=60, rsb=60, h=1000):
    rx, ry = w / 2, h / 2 + over
    cx, cy = lsb + rx, h / 2
    o = D(ellipse(cx, cy, rx, ry), ellipse(cx, cy, rx - stem, ry - hair))
    return Glyph('O', o, lsb + w + rsb)


# Spacing per option: (gap area target, word space at the narrowest point, manual corrections).
SP = {
    'A': (400, 720, {}),
    'B': (420, 780, {}),
    'C': (330, 620, {}),
}


def option_a():
    """A. Didone (Bodoni Moda)."""
    f = Font.get('a', 'bodonimoda', 'BodoniModa[opsz,wght].ttf', {'opsz': 18, 'wght': 440})
    g = {c: f.glyph(c) for c in 'MAISONTE'}
    # O redrawn as a near-circle (Bodoni's is an upright oval): outer 1000 wide, sides 150, hairlines 18
    g['O'] = didone_O(1000, 150, 18, over=13, lsb=55, rsb=55)
    g[' '] = Glyph(' ', P(), 0)
    placed = setline_optical([g[c] for c in 'MAISON NOTE'], target=SP['A'][0], depth=200, space=SP['A'][1],
                             extra=SP['A'][2])
    # TE ligature: the bar of the T runs on and becomes the top arm of the E.
    (tg, tx), (eg, _) = placed[-2], placed[-1]
    ex = tx + 512 + 560 - 153          # E stem 560 units right of the T stem
    placed[-1] = (eg, ex)
    t_path = D(T(tg.path, tx), rect(tx + 560, 500, tx + 1000, 983.5))   # drop T's right serif
    e_path = D(T(eg.path, ex), rect(ex, 800, ex + 152, 1001))           # drop E's top-left serif
    bar = rect(tx + 800, 984, ex + 160, 1000)
    wm = U(assemble(placed[:-2]), t_path, e_path, bar)
    wm = embolden(wm, 15)

    # Korean: Hahmlet Thin-ish, dragged sideways so stems match the Latin and horizontals stay fine.
    k = Font.get('ak', 'hahmlet', 'Hahmlet[wght].ttf', {'wght': 250}, ref='노')
    ko = hangul(k, '메종 노트', tracking=90, space=380)
    ko = hsmear(ko, 40)
    lock = stack(wm, ko, 0.52, 500)

    # Monogram: M and N share one thin stem: | \ / | \ |
    m, n = f.glyph('M'), f.glyph('N')
    mono = embolden(zigzag_mn(m.path, n.path), 15)
    return {'wordmark': wm, 'lockup': lock, 'monogram': mono}


def option_b():
    """B. Glyphic (Marcellus), contrast raised."""
    f = Font.get('b', 'marcellus', 'Marcellus-Regular.ttf', None)
    g = {c: f.glyph(c) for c in 'MAISONTE'}
    g[' '] = Glyph(' ', P(), 0)
    placed = setline_optical([g[c] for c in 'MAISON NOTE'], target=SP['B'][0], depth=200, space=SP['B'][1],
                             extra=SP['B'][2])
    wm = contrast(assemble(placed), 34)
    k = Font.get('bk', 'notoserifkr', 'NotoSerifKR[wght].ttf', {'wght': 450}, ref='노')
    ko = hangul(k, '메종 노트', tracking=110, space=400)
    lock = stack(wm, ko, 0.5, 500)
    m, n = f.glyph('M'), f.glyph('N')
    # Monogram: the splayed right leg of the M set hard against the left stem of the N: the feet almost
    # touch (40 units apart) and the two strokes open into a V upwards.
    nx = 1222 - 95 + ((1396 - 1222) - (218 - 95)) / 2 + 175
    mono = contrast(U(m.path, T(n.path, nx)), 34)
    return {'wordmark': wm, 'lockup': lock, 'monogram': mono}


def option_c():
    """C. Tall Didone (Noto Serif Display, condensed)."""
    f = Font.get('c', 'notoserifdisplay', 'NotoSerifDisplay[wdth,wght].ttf', {'wdth': 70, 'wght': 420})
    g = {c: f.glyph(c) for c in 'MAISONTE'}
    g['M'] = g['M'].copy(path=raise_vertex(g['M'].path, 280))
    g[' '] = Glyph(' ', P(), 0)
    placed = setline_optical([g[c] for c in 'MAISON NOTE'], target=SP['C'][0], depth=200, space=SP['C'][1],
                             extra=SP['C'][2])
    wm = embolden(assemble(placed), 16)
    k = Font.get('ck', 'hahmlet', 'Hahmlet[wght].ttf', {'wght': 250}, ref='노')
    ko = hangul(k, '메종 노트', tracking=70, space=330, sx=0.86)
    ko = hsmear(ko, 36)
    lock = stack(wm, ko, 0.5, 500)
    # Monogram: the lifted-vertex M and the N share one stem.
    n = f.glyph('N')
    mono = embolden(zigzag_mn(g['M'].path, n.path), 16)
    return {'wordmark': wm, 'lockup': lock, 'monogram': mono}


OPTIONS = {'A': option_a, 'B': option_b, 'C': option_c}


# ----------------------------------------------------------------------------- output

ICON_BOX = (50.0, 28.0)   # mark fits in this box (dp) on the 108dp adaptive-icon canvas


def icon_foreground(mono):
    """The monogram centred on the 108x108 adaptive-icon canvas (transparent), y down."""
    x0, y0, x1, y1 = bounds(mono)
    w, h = x1 - x0, y1 - y0
    s = min(ICON_BOX[0] / w, ICON_BOX[1] / h)
    # optical centre: the mark sits 0.5dp above the geometric centre
    return mono.transform(s, 0, 0, -s, 54 - (x0 + w / 2) * s, 53.5 + (y0 + h / 2) * s), s


def main():
    global ARGS
    ap = argparse.ArgumentParser()
    ap.add_argument('--fonts', default=os.environ.get('MN_FONT_DIR'), required=os.environ.get('MN_FONT_DIR') is None)
    ap.add_argument('--only', default='ABC')
    ap.add_argument('--install', default=None, help='option letter to copy to web/img/mark/')
    ARGS = ap.parse_args()
    out = os.path.join(HERE, 'out')
    meta = {}
    mpath = os.path.join(out, 'options.json')
    if os.path.exists(mpath):
        meta = json.load(open(mpath))
    for k in ARGS.only:
        res = OPTIONS[k]()
        m = {}
        for name, p in res.items():
            w, h = write_svg(os.path.join(out, k, f'{name}.svg'), p, title=TITLES[name])
            lo, hi = stroke_range(p)
            m[name] = {'w': round(w, 1), 'h': round(h, 1), 'thinnest': round(lo, 1), 'thickest': round(hi, 1)}
        ic, s = icon_foreground(res['monogram'])
        write_svg(os.path.join(out, k, 'icon_foreground.svg'), ic, title='MN', box=(108, 108), nd=2)
        m['icon_scale'] = round(s, 5)
        meta[k] = m
        print(k, json.dumps(m))
    with open(mpath, 'w') as f:
        json.dump(meta, f, indent=1)
    if ARGS.install:
        k = ARGS.install
        dst = os.path.join(ROOT, 'web', 'img', 'mark')
        os.makedirs(dst, exist_ok=True)
        for name in ('wordmark', 'lockup', 'monogram'):
            shutil.copyfile(os.path.join(out, k, f'{name}.svg'), os.path.join(dst, f'{name}.svg'))
        with open(os.path.join(out, 'install.json'), 'w') as f:
            json.dump({'option': k, 'icon_foreground': f'design/identity/v3/out/{k}/icon_foreground.svg'}, f, indent=1)
        print('installed option', k, 'to', dst)


if __name__ == '__main__':
    main()
