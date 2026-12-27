"""해적: his things are the three-cornered hat, the powder keg on a burning fuse, a pistol, an anchor and the guns of his ship.
What is COL is wood and fire; what is black is iron, smoke and his hat."""
from kitbase import *
from cards_c import _fit, _sheet
from cards_d import _fig as fig
from toys_cards import union


def scene(fn):
    """A card: drawn on a wide sheet, then laid into the middle of its page, smaller only if it would touch the edge."""
    return flat(lambda f, v: _fit(fn(f, v), room=216.0))


def badge(fn, r=108.0):
    """A button: the same, but what counts is the circle round it."""
    def g(f, v):
        p = fn(f, v)
        y, x = np.nonzero(np.asarray(p.im).max(2)[::SS, ::SS])
        c = np.array([(x.min() + x.max()) / 2, (y.min() + y.max()) / 2])
        for i in range(400):                            # the middle of the smallest circle that holds it
            d = np.hypot(x - c[0], y - c[1])
            j = d.argmax()
            c += (np.array([x[j], y[j]]) - c) / (i + 2)
        k = min(1.0, r / np.hypot(x - c[0], y - c[1]).max())
        w = round(MID / k * SS)
        a, b = (round(q * SS) for q in c)
        q = page(1)
        q.im.paste(p.im.crop((a - w, b - w, a + w, b + w)).resize(q.im.size, Image.LANCZOS))
        return q
    return flat(g)


# --- his things ---------------------------------------------------------------------------------------------------------

def tricorn(p, x, y, k=1.0, deg=0.0):
    """His hat, the middle of its lower edge at (x, y), about 104 k px wide: black, a white braid, a white button."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-52, -28), (-28, -25), (-17, -39), (0, -44), (17, -39), (28, -25), (52, -29), (39, -8), (20, 3), (0, 6), (-20, 3), (-39, -8)]), 10, (0, 6)), INK, 4)
    p.stroke(T([(-34, -16), (-15, -6), (0, -4), (15, -6), (34, -17)]), 6 * k ** .5, WHT, .3, .3, n=40)
    p.blot(T([(1, -24)])[0], 6.4 * k, WHT, .1)


def fire(p, x, y, k=1.0, deg=0.0, lw=LW):
    """A flame, its root at (x, y), licking up (deg turns it), about 50 k px wide and 74 k px high."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(0, 10), (-17, 5), (-25, -9), (-21, -25), (-28, -44), (-11, -34), (-5, -46), (6, -68), (7, -46), (13, -35), (26, -47), (21, -26), (25, -9), (16, 6)]), 9, (4, 7, 10)), COL, lw)
    p.poly(sm(T([(0, 4), (-10, 0), (-13, -11), (-7, -24), (2, -39), (6, -23), (12, -12), (9, 0)]), 9, (4,)), WHT)


def keg(p, x, y, k=1.0, deg=0.0, lw=LW):
    """The keg, its middle at (x, y), 100 k px wide and 126 k px high, seen a little from above."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-35, -54), (-47, -26), (-51, 2), (-47, 30), (-36, 56), (-17, 63), (0, 65), (17, 63), (36, 56), (47, 30), (51, 2), (47, -26), (35, -54)]), 8, (0, 4, 8, 12)), COL, lw)
    for s in (-1, 1):
        p.stroke(T([(s * 14, -42), (s * 18, 4), (s * 14, 61)]), 4.6 * k ** .5, INK, .1, .1, n=40)
    for y0, w in ((-29, 47), (29, 48)):
        p.shape(sm(T([(-w, y0 - 6), (-w * .5, y0 + 2), (0, y0 + 4), (w * .5, y0 + 2), (w, y0 - 6), (w, y0 + 7), (w * .5, y0 + 15), (0, y0 + 17), (-w * .5, y0 + 15), (-w, y0 + 7)]), 8, (0, 4, 5, 9)), WHT, lw * .62)
    p.shape(sm(T([(-36, -54), (-22, -62), (0, -65), (22, -62), (36, -54), (22, -46), (0, -43), (-22, -46)]), 8), WHT, lw * .8)


def fuse(p, pts, k=1.0, deg=0.0, w=8.0, lw=LW):
    """A cord out of the lid, burning at its end (page points); k, deg = its flame."""
    p.stroke(at(p, pts), w, INK, .02, .02, n=60)
    fire(p, *pts[-1], k, deg, lw)


def jet(p, x, y, k=1.0, deg=0.0, lw=LW, flip=1):
    """The flash out of a gun: its root at (x, y), thrown to the right (deg turns it), about 128 k px long and 110 k px high."""
    o = [(-4, -10), (18, -24), (34, -56), (50, -32), (98, -46), (84, -18), (130, -2), (84, 13), (108, 40), (58, 29), (42, 56), (24, 25), (-4, 10)]
    T = lambda q: at(p, [(a, b * flip) for a, b in q], x, y, deg, k)
    p.shape(sm(T(o), 8, (2, 4, 6, 8, 10)), COL, lw)
    p.poly(sm(T([(4, -7), (22, -13), (44, -30), (48, -16), (78, -22), (68, -7), (98, -1), (66, 6), (74, 19), (46, 14), (34, 26), (22, 12), (4, 7)]), 8, (2, 4, 6, 8, 10)), WHT)


def smoke(p, *blobs, fill=INK, curl=WHT, lw=LW):
    """Powder smoke, blobs = (x, y, r): lumps run together inside one contour, a curl cut into the big ones."""
    if fill is not INK:
        for x, y, r in blobs:
            p.blot(pt(p, x + lw * .25, y + lw * .35), r + lw * .9, INK, .05)
    for x, y, r in blobs:
        p.blot(pt(p, x, y), r, fill, .05)
    for x, y, r in blobs:
        if r > 13:
            p.stroke(ring_pts(pt(p, x, y), r * .64, 175, 290), max(5, r * .2), curl, .4, .6, n=40)


def cannon(p, x, y, k=1.0, deg=0.0, wheel=True, lw=8.0):
    """A ship's cannon on its wheel, the middle of its mouth at (x, y), 124 k px long."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-126, 0), (-118, -9), (-110, -4), (-104, -24), (-84, -30), (-40, -25), (-8, -20), (-8, 20), (-40, 25), (-84, 30), (-104, 24), (-110, 4), (-118, 9)]), 8, (7, 8)), INK, 3)
    p.stroke(T([(-94, -14), (-76, -19), (-34, -14)]), 8 * k ** .5, WHT, .3, .4, n=30)
    p.shape(sm(T([(-14, -27), (6, -28), (6, 28), (-14, 27)]), 6, (0, 1, 2, 3)), WHT, lw)
    if wheel:
        c = T([(-74, 30)])[0]
        p.blot((c[0] + 2, c[1] + 3), 33 * k + lw, INK, .03)
        p.blot(c, 33 * k, COL, .03)
        p.blot(c, 21 * k, INK, .03)
        p.blot(c, 21 * k - 4, WHT, .03)
        for a in (20, 80, 140):
            q = ring_pts(c, 20 * k, a, a + 180, 1, 2)
            p.stroke(q, 6, INK, .02, .02, n=20)
        p.blot(c, 7 * k, INK, .08)


def barrel(p, x, y, k=1.0, deg=0.0, lw=LW):
    """The keg on its side and nearly end on: the middle of its lid at (x, y), the rest of it lies to the right, 112 k px long."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(0, -46), (28, -58), (56, -60), (84, -53), (104, -40), (114, -18), (117, 0), (114, 18), (104, 40), (84, 53), (56, 60), (28, 58), (0, 46)]), 8, (0, 12)), COL, lw)
    for y0 in (-20, 20):
        p.stroke(T([(18, y0 * .9), (60, y0 * 1.25), (110, y0 * .9)]), 4.6 * k ** .5, INK, .1, .1, n=40)
    for x0, h, b in ((24, 56, 26), (76, 55, 28)):
        p.shape(sm(T([(x0, -h), (x0 + b * .8, -h * .5), (x0 + b, 0), (x0 + b * .8, h * .5), (x0, h), (x0 + 13, h), (x0 + b * .8 + 13, h * .5), (x0 + b + 13, 0), (x0 + b * .8 + 13, -h * .5), (x0 + 13, -h)]), 8, (0, 4, 5, 9)), WHT, lw * .62)
    p.shape(sm(T([(30, 0), (22, -32), (0, -47), (-22, -32), (-30, 0), (-22, 32), (0, 47), (22, 32)]), 8), WHT, lw)
    for a, b in ((-10, 41), (12, 40)):
        p.stroke(T([(a, -b), (a, b)]), 4.6 * k ** .5, INK, .1, .1, n=30)


def anchor(p, x, y, k=1.0, deg=0.0, lw=LW):
    """The anchor, the middle of its ring at (x, y), standing on its arms, 132 k px wide and 150 k px high."""
    a = math.radians(deg)
    T = lambda *q: [(x + (u * math.cos(a) - v * math.sin(a)) * k, y + (u * math.sin(a) + v * math.cos(a)) * k) for u, v in q]
    F = [(0, 1), (.5, 1), (1, 1)]
    union(p, [(T(*ring_pts((0, 0), 25, -90, 270, 1, 13)), 11 * k, F), (T((-34, 32), (0, 30), (34, 32)), 17 * k, F), (T((0, 30), (0, 80), (0, 124)), 20 * k, F),
              (T((-54, 82), (-40, 112), (0, 128), (40, 112), (54, 82)), 19 * k, F)], COL, lw)
    for s in (-1, 1):
        p.poly_ink(at(p, T((s * 56, 54), (s * 76, 92), (s * 34, 88))), COL, lw * .8)
    p.stroke(at(p, T((-4, 44), (-4, 70), (-4, 92))), 6 * k ** .5, WHT, .3, .5, n=30)


def pistol(p, x, y, k=1.0, deg=0.0, lw=LW):
    """His pistol, held at (x, y), its barrel to the right, the mouth of it at (78 k, -14 k)."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.stroke(T([(4, 14), (12, 24), (24, 20), (24, 8)]), 5.5 * k ** .5, INK, .05, .05, n=40)
    p.shape(sm(T([(-20, -20), (4, -23), (56, -22), (57, -8), (30, -4), (14, 4), (4, 12), (0, 30), (-4, 44), (-14, 50), (-28, 44), (-28, 32), (-18, 12), (-20, -4)]), 9, (2, 3)), COL, lw)
    p.shape(sm(T([(-8, -26), (66, -24), (66, -8), (-8, -9)]), 8, (0, 1, 2, 3)), WHT, lw * .85)
    p.shape(sm(T([(64, -29), (77, -30), (78, -2), (64, -3)]), 6, (0, 1, 2, 3)), WHT, lw * .85)
    p.stroke(T([(-6, -24), (-14, -38), (-26, -42)]), 9 * k ** .5, INK, .05, .2, n=30)
    p.stroke(T([(-12, 18), (-18, 32), (-18, 38)]), 6 * k ** .5, WHT, .3, .4, n=30)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_keg(f, v):
    """화약통 폭파: the keg is on its way, its fuse nearly gone."""
    p = _sheet(601)
    keg(p, -14, 26, 1.12, -15, lw=8.5)
    fuse(p, [(-32, -38), (-40, -62), (-22, -76), (4, -58), (12, -42)], 1.2, 44, 9, 8.5)
    return p


def ic_broadside(f, v):
    """유령선 일제 포격: the guns of the ship, all at once."""
    p = _sheet(602)
    for x, y, k, j, s in ((-20, -52, .76, .74, -1), (8, 8, .98, .78, 1)):
        jet(p, x, y, j, -20, 8, s)
        cannon(p, x, y, k, -20, k > .8)
    return p


def ic_sub(f, v):
    """Handed down: the keg comes tumbling, lid first."""
    p = _sheet(603)
    swoosh(p, -2, 2, 86, -62, 118, 26)
    barrel(p, -28, 20, .92, -42, lw=8.5)
    fuse(p, [(-26, 22), (-42, 38), (-60, 18)], 1.05, -14, 9, 8.5)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def twin_keg(f, v):
    """화약통 두 개: he kicks one keg with each leg."""
    p = _sheet(611)
    fig(p, (0, -40), (0, -12), (0, 36), ((-28, -20), (-46, -54)), ((28, -24), (50, -50)), ((-28, 20), (-56, 36)), ((28, 16), (58, 24)), 23, 9.5, "angry")
    tricorn(p, 0, -53, .92, 3)
    for s, y, d in ((-1, 40, -14), (1, 26, 16)):
        keg(p, s * 83, y, .54, d, lw=7)
        q = [(x - p.c[0], y - p.c[1]) for x, y in at(p, [(0, -30), (0, -44), (-s * 10, -50)], s * 83, y, d)]
        fuse(p, q, .64, -s * 6, 6.5, 6)
    p.stroke(at(p, [(-46, 97), (0, 94), (50, 97)]), 9, INK, .5, .5, n=40)
    return p


def ball(p, x, y, r=17.0, seam=0.0):
    """An iron ball; seam = how wide the paper round it."""
    if seam:
        p.blot(pt(p, x, y), r + seam, WHT, .05)
    p.blot(pt(p, x, y), r, INK, .05)
    ln(p, [(x - r * .5, y - r * .1), (x - r * .36, y - r * .52), (x + r * .06, y - r * .64)], 5.5, WHT)


def double_shot(f, v):
    """두 발 쏘기: the first ball sits in his head, there comes the second."""
    p = _sheet(612)
    limb(p, [(-101, 52), (-101, 10), (-84, -38)], 11.5)
    jet(p, 6, -30, .62, 36)
    pistol(p, -58, -62, .94, 37)
    p.blot(pt(p, -84, -42), 8.5, INK, .06)
    form(p, [(2, 95), (0, 76), (8, 56), (20, 46), (34, 50), (46, 64), (62, 68), (77, 58), (82, 42), (92, 42), (99, 58), (101, 76), (98, 95), (50, 97)], WHT, 8)
    eye(p, 24, 74, 9, "squint", 1)
    eye(p, 80, 78, 9, "squint", -1)
    ln(p, [(41, 88), (50, 83), (60, 88)], 6.5)
    ball(p, 61, 45, 18)
    ball(p, 25, -12, 17, 4.5)
    hit(p, 24, 32, 215, 16)
    hit(p, 88, 26, -48, 18)
    return p


def strong_powder(f, v):
    """센 화약: what sticks to this one burns like pepper."""
    p = _sheet(613)
    jet(p, 2, 0, 1.12, -34, 8)
    form(p, [(-92, 95), (-98, 66), (-94, 24), (-78, -20), (-50, -46), (-20, -40), (4, -20), (-14, 0), (2, 24), (18, 28), (24, 58), (30, 95), (-34, 97)], WHT, 8, (6, 7, 9))
    for x, y, r, q, a in ((-60, 62, 19, .7, .4), (-14, 52, 14, .7, -.4), (-80, 22, 9, .9, 0), (-22, 80, 8, .8, .3), (-54, 28, 5, 1, 0), (-32, 34, 4, .8, 0), (4, 76, 5, 1, 0), (-34, 62, 4, 1, 0)):
        p.blot(pt(p, x, y), r, INK, .3, q, a)
    eye(p, -58, -28, 12, "wide", .5, -.8)
    eye(p, -28, -26, 13, "wide", .6, -.8)
    for x, y, r in ((52, 34, 5), (66, 58, 6.5), (48, 76, 5), (78, 86, 7)):
        p.blot(pt(p, x, y), r, INK, .25)
    return p


def wide_pop(f, v):
    """더 큰 폭발: the one that fell goes up as a mushroom cloud."""
    p = _sheet(614)
    form(p, [(-40, 92), (-22, 74), (-15, 46), (-20, 6), (22, 6), (16, 46), (24, 74), (42, 92)], COL, LW, (0, 3, 4, 7))
    ln(p, [(-4, 60), (-7, 40), (-4, 22)], 7, WHT)
    smoke(p, (-30, 78, 17), (32, 80, 16), (-58, 84, 14), (60, 85, 13), (-84, 90, 8), (84, 91, 7), (0, 88, 14), fill=WHT, curl=INK)
    p.shape(sm(at(p, [(-46, 22), (-30, 13), (0, 10), (32, 13), (48, 22), (32, 32), (0, 35), (-30, 32)]), 8), WHT, LW)
    smoke(p, (-66, -22, 24), (66, -24, 23), (-40, -56, 28), (40, -58, 28), (0, -70, 27), (0, -26, 32), (-34, -12, 23), (34, -12, 22), fill=COL)
    for x in (-19, 19):
        for s in (1, -1):
            ln(p, [(x - 10, -34 - 10 * s), (x + 10, -34 + 10 * s)], 9, WHT, .1, .2)
    foe(p, -84, 48, .48, eyes="wide", deg=-38, lw=6)
    foe(p, 84, 52, .48, eyes="wide", deg=36, lw=6)
    return p


def steady(f, v):
    """버티며 쏘기: one hand for the pistol, one for the anchor he stands behind."""
    p = _sheet(615)
    limb(p, [(-61, -14), (-40, 14), (2, 6)], 9)
    anchor(p, 20, -2, .74, 5)
    p.blot(pt(p, 2, 6), 8.5, INK, .06)
    jet(p, 46, -62, .48, -4)
    fig(p, (-65, -46), (-62, -16), (-69, 34), None, ((-46, -8), (-26, -40)), ((-88, 62), (-98, 95)), ((-52, 62), (-50, 95)), 23, 9.5, "angry")
    tricorn(p, -66, -59, .84, -4)
    pistol(p, -18, -50, .84, -4)
    p.blot(pt(p, -26, -38), 7.5, INK, .06)
    for x, y, r, a in ((84, 0, 13, 0), (97, 52, 10, 60)):
        p.poly_ink(at(p, [(-r, r * .2), (-r * .7, -r * .7), (r * .1, -r * .6), (r * .7, -r * 1.1), (r * 1.2, r * .1), (r * .5, r * .5), (-r * .2, r)], x, y, a), INK, 2)
        hit(p, x - 22, y - 8, 200, 14, 7)
        hit(p, x - 20, y + 10, 160, 13, 7)
    return p


def rum(f, v):
    """터뜨리고 회복: he lies on somebody soft, holds the keg with his feet and drinks."""
    p = _sheet(616)
    form(p, [(-97, 92), (-99, 76), (-84, 66), (-40, 62), (20, 66), (66, 62), (92, 70), (99, 84), (95, 96), (30, 97), (-50, 97)])
    eye(p, 62, 80, 7, "out"); eye(p, 84, 81, 7, "out")
    limb(p, [(-8, 46), (12, 66), (28, 58)], 8.6)
    limb(p, [(34, 54), (54, 36), (36, 6)], 10)
    limb(p, [(34, 54), (76, 40), (74, 4)], 10)
    o = form(p, [(-12, 38), (10, 20), (38, 28), (48, 50), (36, 63), (8, 63), (-10, 54)])
    p.poly(o[26:66], COL)                               # one sees how much is in him already
    head(p, -38, 40, 24)
    tricorn(p, -61, 46, .86, -82)
    barrel(p, -14, -44, .94, -4)
    p.shape(sm(at(p, [(-46, -34), (-24, -36), (-24, -24), (-28, -14), (-38, -14), (-40, -24), (-47, -25)]), 7), INK, 2)
    p.stroke(at(p, [(-33, -16), (-37, 10), (-37, 36)]), 12, COL, .02, .02, line=INK, lw=5, n=40)
    return p


def bait_keg(f, v):
    """끌어오는 화약통: she makes eyes at them, and all of them come."""
    p = _sheet(617)
    foe(p, 56, -30, .7, eyes="shut", deg=-52, lw=7)
    keg(p, 0, 34, 1.0, 3)
    fuse(p, [(2, -20), (-4, -42), (-24, -52)], .76, -14)
    foe(p, -66, 93, 1.0, eyes="shut", deg=16)
    foe(p, 68, 92, .9, eyes="shut", deg=-18, kx=-1)
    return p


def blast_run(f, v):
    """터지면 빨라지기: a keg that burns at one end is a horse."""
    p = _sheet(618)
    jet(p, -28, 54, .8, 172, 8)
    limb(p, [(16, -2), (54, 10), (50, 42)], 9.5)
    barrel(p, -26, 52, .78, -10)
    limb(p, [(36, -32), (8, -46), (-14, -34)], 9)
    limb(p, [(36, -32), (12, -4)], 12)
    limb(p, [(12, -4), (42, 2), (24, 40)], 9.8)
    head(p, 52, -50, 23, "angry", 8)
    tricorn(p, 49, -63, .86, 6)
    limb(p, [(36, -32), (44, -8), (66, 4)], 9)
    for q, w in (([(-98, -44), (-66, -50), (-26, -48)], 11), ([(-90, -14), (-66, -18), (-32, -16)], 9), ([(-46, 98), (10, 96), (76, 98)], 9)):
        p.stroke(at(p, q), w, INK, .7, .25, n=40)
    return p


def yupok(f, v):
    """터지는 적: whoever falls is a bomb."""
    p = _sheet(619)
    foe(p, 78, 95, .72, eyes="wide", deg=14, look=(-16, 2))
    form(p, [(-92, 88), (-101, 52), (-90, 8), (-58, -18), (-22, -22), (14, -8), (38, 26), (40, 66), (30, 90), (-30, 97)], COL, 8.5)
    ln(p, [(-84, 44), (-78, 18), (-58, 0)], 12, WHT)
    for x in (-34, 8):
        for s in (1, -1):
            ln(p, [(x - 13, 36 - 13 * s), (x + 13, 36 + 13 * s)], 10, WHT, .1, .2)
    ln(p, [(-26, 72), (-12, 66), (2, 73)], 8, WHT)
    p.shape(sm(at(p, [(-46, -18), (-44, -34), (-14, -36), (-10, -20), (-28, -14)]), 7, (0, 1, 2, 3)), INK, 3)
    fuse(p, [(-29, -34), (-30, -58), (-6, -68), (18, -56)], .92, 28, 9, 8)
    return p


def palm(p, x, y, k=1.0, deg=0.0, m=1):
    """The print of a hand that was full of powder."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.poly(sm(T([(-15, -4), (0, -8), (14, -5), (16, 8), (6, 18), (-9, 16)]), 8), INK)
    for a, b, l, r in ((-11, -3, -110, 25), (-4, -5, -96, 30), (4, -5, -82, 30), (11, -3, -66, 25), (10, 8, -14, 23)):
        c, s = math.cos(math.radians(l)), math.sin(math.radians(l))
        p.stroke(T([(a, b), (a + c * r * .5, b + s * r * .5), (a + c * r, b + s * r)]), 8.4 * k, INK, .05, .1, .1, n=20)


def powder(f, v):
    """화약 묻히기: every slap leaves its powder; not many more and he goes off."""
    p = _sheet(620)
    form(p, [(-98, 94), (-100, 50), (-90, -2), (-66, -48), (-34, -64), (-4, -52), (12, -24), (4, 4), (20, 30), (42, 56), (52, 94), (-20, 97)], WHT, 8)
    pow_(p, 40, -12, 70, 12, COL, .64, 8, heart=None, rot=.3)
    eye(p, -72, -8, 9, "squint", 1)
    eye(p, -44, -14, 9, "squint", -1)
    palm(p, -64, 60, 1.15, -16)
    palm(p, -8, 76, 1.0, 16, -1)
    fist(p, 56, -8, .84, 184, sleeve=COL, mirror=True)
    for x, y, r in ((74, 58, 6), (62, 80, 5), (88, 76, 4)):
        p.blot(pt(p, x, y), r, INK, .2)
    return p


def l_keg(f, v):
    """화약통: whoever has it handed down has to lift it first."""
    p = _sheet(621)
    fig(p, (-4, 17), (-3, 42), (-5, 68), ((-36, 34), (-44, -8)), ((30, 36), (40, -6)), ((-32, 76), (-36, 97)), ((20, 80), (34, 97)), 21, 10, "eyes")
    keg(p, -6, -44, .84, 80)
    fuse(p, [(40, -36), (60, -30), (75, -44), (72, -56)], .76, -8)
    sweat(p, -64, 24, 200, 7)
    sweat(p, 60, 26, -16, 7)
    return p


TINT = (0, 106, 112)
BOOK = {
    "ic_pirate_keg": badge(ic_keg),
    "ic_pirate_broadside": badge(ic_broadside),
    "ic_sub_keg": badge(ic_sub),
    "t_twin_keg": scene(twin_keg),
    "t_double_shot": scene(double_shot),
    "t_strong_powder": scene(strong_powder),
    "t_wide_pop": scene(wide_pop),
    "t_steady": scene(steady),
    "t_rum": scene(rum),
    "t_bait_keg": scene(bait_keg),
    "t_blast_run": scene(blast_run),
    "l_yupok": scene(yupok),
    "l_powder": scene(powder),
    "l_keg": scene(l_keg),
}
