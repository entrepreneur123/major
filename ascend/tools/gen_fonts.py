#!/usr/bin/env python3
"""The game's two hands: assets/fonts/Hand-Title.ttf (big words and numbers) and Hand-Text.ttf (everything else).

  pip install fonttools
  python3 tools/gen_fonts.py TITLE.ttf TEXT.ttf        (the untouched files from Google Fonts)

Both are open fonts (SIL OFL 1.1, assets/fonts/OFL-*.txt), made fit for the layout: a Hangul syllable is as tall and stands as high as
it did in Pretendard, whose numbers UiKit.BASE and every page were laid out with, so the lettering can change and no line moves.
What a font has no drawing for but the game writes is taken from the other one, or from a sign that looks like it."""
import sys
from fontTools import subset
from fontTools.misc.transform import Transform
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont

UPEM = 2048
ASC, DESC = 1950, 494                    # Pretendard's line
TOP, FOOT = 1610, -165                   # ... and where its syllables begin and end (measured: give its file as the fourth argument)
PUNCT = " !\"#%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~·×–—…‹›→“”‘’•"
LIKE = {"‹": "<", "›": ">", "–": "-", "—": "-", "·": ".", "×": "x", "•": ".", "“": '"', "”": '"', "‘": "'", "’": "'"}


def box(font, ch):
    gs, cm = font.getGlyphSet(), font.getBestCmap()
    if ord(ch) not in cm:
        return None
    b = BoundsPen(gs)
    gs[cm[ord(ch)]].draw(b)
    return b.bounds


def mean_box(font, chars="한글을때린다공격바람"):
    bs = [box(font, c) for c in chars]
    return sum(b[1] for b in bs) / len(bs), sum(b[3] for b in bs) / len(bs)


def draw(font, ch, tr):
    """glyph `ch` of `font`, moved by `tr`, as a TrueType glyph"""
    gs = font.getGlyphSet()
    rec = DecomposingRecordingPen(gs)
    gs[font.getBestCmap()[ord(ch)]].draw(rec)
    pen = TTGlyphPen(None)
    rec.replay(TransformPen(pen, tr))
    return pen.glyph()


def fit_of(font, target, grow):
    lo, hi = mean_box(font)
    k = (target[1] - target[0]) / (hi - lo) * grow
    mid = (target[0] + target[1]) / 2
    return k, mid - (lo + hi) / 2 * k


def gap(ch, tight):
    """how much closer the next letter comes, in units: the text hand was written wide, with a hole after every letter"""
    if not tight or not ch:
        return 0
    if ch == " ":
        return -400
    if "가" <= ch <= "힣" or "ㄱ" <= ch <= "ㅣ":
        return -150
    if ch.isdigit():
        return -150
    return -80 if ch.isalpha() else -110


# signs that are pressed into the line: {sign: (across, up, the foot)}. The brush's 4 has a tail as long as itself, which fell onto the words below.
PRESSED = {"Hand-Title": {"4": (0.92, 0.80, -110)}}


# what is added to a drawing, in the units of the finished font: {font: {sign: outline}}. The brush's 1 is one bare slanted stroke and read as
# "/" where it stands alone (스테이지 1): it gets the short stroke a hand begins it with.
ADDED = {"Hand-Title": {"1": [(212, 1168), (196, 1204), (204, 1262), (252, 1296), (330, 1330), (404, 1384), (470, 1446), (540, 1532), (640, 1540), (700, 1470),
                              (650, 1390), (560, 1322), (486, 1262), (404, 1212), (330, 1190), (268, 1158)]}}


def build(src, other, out, name, target, grow=1.0, tight=False):
    font = TTFont(src)
    have = [c for c in PUNCT if ord(c) in font.getBestCmap()]
    hangul = [chr(c) for c in range(0xAC00, 0xD7A4) if c in font.getBestCmap()] + [chr(c) for c in range(0x3131, 0x3164) if c in font.getBestCmap()]
    opt = subset.Options(hinting=False, layout_features=[], name_IDs=["*"], notdef_outline=True, glyph_names=False, drop_tables=["GPOS", "GSUB", "GDEF", "kern", "vhea", "vmtx", "DSIG", "VDMX", "hdmx", "LTSH", "gasp", "MERG", "meta", "PCLT", "BASE"])
    sub = subset.Subsetter(opt)
    sub.populate(unicodes=[ord(c) for c in have + hangul])
    k, dy = fit_of(font, target, grow)
    full = TTFont(src)
    sub.subset(font)
    glyf, hmtx, cmap = font["glyf"], font["hmtx"], font.getBestCmap()
    gs = font.getGlyphSet()
    new = {}
    says = {g: chr(c) for c, g in cmap.items()}
    for g in font.getGlyphOrder():
        track = gap(says.get(g, ""), tight)
        rec = DecomposingRecordingPen(gs)
        gs[g].draw(rec)
        pen = TTGlyphPen(None)
        kx, ky, up = k, k, dy
        press = PRESSED.get(out.rsplit("/", 1)[-1].split(".")[0], {}).get(says.get(g, ""))
        if press:
            b = BoundsPen(gs)
            gs[g].draw(b)
            kx, ky = k * press[0], k * press[1]
            up = press[2] - b.bounds[1] * ky
        rec.replay(TransformPen(pen, Transform(kx, 0, 0, ky, track / 2, up)))
        more = ADDED.get(out.rsplit("/", 1)[-1].split(".")[0], {}).get(says.get(g, ""))
        if more:                          # (a closed curve through the middles of its sides, turned the way the font's own outlines are)
            mid = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(more, more[1:] + more[:1])]
            pen.moveTo(mid[-1])
            for p, m in zip(more, mid):
                pen.qCurveTo(p, m)
            pen.closePath()
        new[g] = (pen.glyph(), int(round(hmtx[g][0] * kx + track)))
    for g, (gl, w) in new.items():
        glyf[g] = gl
        gl.recalcBounds(glyf)
        hmtx[g] = (w, getattr(gl, "xMin", 0) or 0)
    # ---- what it has no drawing for
    order = font.getGlyphOrder()
    for c in PUNCT:
        if ord(c) in cmap:
            continue
        o = TTFont(other)
        if ord(c) in o.getBestCmap():
            k2, dy2 = fit_of(o, target, grow)
            gl = draw(o, c, Transform(k2, 0, 0, k2, 0, dy2))
            w = o["hmtx"][o.getBestCmap()[ord(c)]][0] * k2
            how = "from the other font"
        elif c in LIKE and ord(LIKE[c]) in full.getBestCmap():
            tr, a = Transform(k, 0, 0, k, 0, dy), full["hmtx"][full.getBestCmap()[ord(LIKE[c])]][0] * k
            if c in "–—":
                m = 1.5 if c == "–" else 2.0
                tr, a = Transform(k * m, 0, 0, k, 0, dy), a * m
            elif c in "·•":
                b = box(full, ".")
                tr = Transform(k, 0, 0, k, 0, (target[0] + target[1]) / 2 - (b[1] + b[3]) / 2 * k)
            elif c == "×":
                b = box(full, "x")
                tr = Transform(k, 0, 0, k, 0, (target[0] + target[1]) / 2 * .92 - (b[1] + b[3]) / 2 * k)
            gl, w, how = draw(full, LIKE[c], tr), a, "like " + LIKE[c]
        elif c == "…":
            a = full["hmtx"][full.getBestCmap()[ord(".")]][0] * k
            gs2 = full.getGlyphSet()
            pen = TTGlyphPen(None)
            for i in range(3):
                rec = DecomposingRecordingPen(gs2)
                gs2[full.getBestCmap()[ord(".")]].draw(rec)
                rec.replay(TransformPen(pen, Transform(k, 0, 0, k, i * a, dy)))
            gl, w, how = pen.glyph(), a * 3, "three dots"
        else:
            print("  !! no drawing for", c)
            continue
        g = "uni%04X" % ord(c)
        order.append(g)
        glyf.glyphs[g] = gl
        gl.recalcBounds(glyf)
        hmtx.metrics[g] = (int(round(w)), getattr(gl, "xMin", 0) or 0)
        for t in font["cmap"].tables:
            if t.isUnicode():
                t.cmap[ord(c)] = g
        print("  %s %s" % (c, how))
    font.setGlyphOrder(order)
    glyf.glyphOrder = order
    font["head"].unitsPerEm = UPEM
    font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = ASC, -DESC, 0
    o2 = font["OS/2"]
    o2.sTypoAscender, o2.sTypoDescender, o2.sTypoLineGap, o2.usWinAscent, o2.usWinDescent = ASC, -DESC, 0, ASC, DESC
    n = font["name"]
    for i, v in ((1, name), (3, name + " for the game"), (4, name), (6, name.replace(" ", ""))):
        n.setName(v, i, 3, 1, 0x409)
    font.save(out)
    print(out, len(order), "glyphs, k %.3f dy %.0f" % (k, dy))


if __name__ == "__main__":
    title, text, outdir = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else "assets/fonts")
    t = (float(TOP), float(FOOT))
    if len(sys.argv) > 4:                 # Pretendard itself: its syllables say how tall and how high
        p = TTFont(sys.argv[4])
        lo, hi = mean_box(p)
        print("Pretendard's syllables: %.0f .. %.0f" % (lo, hi))
    else:
        lo, hi = FOOT, TOP
    build(title, text, outdir + "/Hand-Title.ttf", "Ascend Hand Title", (lo, hi), 1.18)
    build(text, title, outdir + "/Hand-Text.ttf", "Ascend Hand Text", (lo, hi), 1.04, True)
