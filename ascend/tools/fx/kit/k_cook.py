"""요리사: his things are a puffed white hat, a frying pan, the fire under it and an egg. Whoever comes near ends up as a dish."""
from kitbase import *
from cards_b import _fig as fig


# --- his things ---------------------------------------------------------------------------------------------------------

def toque(p, x, y, k=1.0, deg=0.0, lw=LW, tall=0.0):
    """His hat on a head whose middle is (x, y) and whose radius is 22 k; tall = how much further up its cloud sits."""
    T = lambda q: at(p, [(a, b - (tall if b < -40 else 0)) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-20, -24), (-23, -44), (-40, -52), (-41, -72), (-24, -80), (-14, -93), (6, -95), (18, -84), (36, -82), (44, -66), (36, -51), (24, -44), (21, -24)]), 10, (0, 12)), WHT, lw)
    p.stroke(T([(-9, -46), (-12, -58), (-8, -68)]), lw * .75, INK, .1, .6, n=30)
    p.stroke(T([(10, -46), (13, -56), (10, -64)]), lw * .75, INK, .1, .6, n=30)
    p.shape(sm(T([(-24, -26), (0, -22), (24, -26), (25, -9), (0, -4), (-25, -9)]), 8, (0, 2, 3, 5)), COL, lw)


def flame(p, x, y, k=1.0, deg=0.0, lw=LW, heart=WHT, m=1):
    """A tongue of fire, the middle of its foot at (x, y), about 60 k px wide and 100 k px high."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-18, 0), (-32, -18), (-28, -42), (-18, -58), (-16, -44), (-6, -62), (-8, -82), (0, -102), (8, -80), (22, -62), (24, -46), (32, -56), (34, -28), (20, 0)]), 9, (3, 7, 11)), COL, lw)
    if heart is not None:
        p.shape(sm(T([(-8, -4), (-15, -18), (-8, -34), (0, -52), (6, -34), (15, -24), (10, -4)]), 8, (3,)), heart, 0, None)


def blaze(p, x, y, k=1.0, deg=0.0, lw=LW, heart=False, m=1):
    """A whole fire, the middle of its foot at (x, y), about 130 k px wide and 120 k px high."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-34, 2), (-56, -16), (-62, -42), (-66, -68), (-50, -54), (-42, -62), (-44, -88), (-32, -104), (-24, -82), (-12, -88), (-8, -108), (4, -124), (14, -98), (26, -80), (38, -92), (44, -108),
                  (54, -84), (50, -62), (60, -56), (68, -66), (64, -34), (54, -12), (34, 2)]), 9, (3, 7, 11, 15, 19)), COL, lw)
    if heart:
        p.shape(sm(T([(-26, -4), (-38, -22), (-34, -42), (-24, -32), (-14, -52), (-2, -70), (10, -48), (22, -36), (34, -46), (36, -22), (24, -4)]), 8, (3, 6, 9)), WHT, 0, None)


def egg(p, x, y, k=1.0, deg=0.0, lw=LW, sq=1.0):
    """A fried egg, seen from above (sq < 1: from the side), 84 k px wide."""
    T = lambda q: at(p, [(a, b * sq) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-40, 4), (-34, -18), (-14, -20), (-2, -34), (20, -30), (26, -14), (42, -4), (36, 16), (18, 20), (6, 34), (-16, 28), (-22, 14)]), 9), WHT, lw)
    c = T([(2, -2)])[0]
    p.blot((c[0] + 1, c[1] + 1.4), 15.5 * k + lw * .7, INK, .04, sq, math.radians(deg))
    p.blot(c, 15.5 * k, COL, .04, sq, math.radians(deg))
    p.stroke(T([(-6, -4), (-2, -10), (4, -11)]), 5.5 * k ** .5, WHT, .3, .4, n=16)


def pan(p, x, y, k=1.0, deg=0.0, lw=LW, deep=0.0, m=1, handle=62.0, inside=None):
    """The pan from the side, seen a little from above: the middle of its rim at (x, y), 124 k px across, the handle to the
    left (m = -1: to the right); deep = how much deeper it is. inside() is drawn on its floor, before the front of the rim."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg * m, k)
    p.stroke(T([(-54, 4), (-60 - handle * .5, -3), (-60 - handle, -9)]), 17 * k ** .7, INK, press=[(0, .75), (.6, .9), (1, 1.15)], n=50)
    p.blot(T([(-60 - handle, -9)])[0], 9 * k ** .7, INK, .06)
    p.stroke(T([(-66 - handle * .35, -4), (-58 - handle * .8, -9)]), 5 * k ** .5, WHT, .3, .4, n=20)
    d = deep
    p.shape(sm(T([(-62, 0), (-55, 20 + d * .6), (-38, 32 + d), (0, 37 + d), (38, 32 + d), (55, 20 + d * .6), (62, 0), (0, 14)]), 10, (0, 6)), COL, lw)
    p.shape(sm(T([(-63, 0), (-46, -11), (0, -16), (46, -11), (63, 0), (46, 11), (0, 15), (-46, 11)]), 10), WHT, lw)
    p.shape(sm(T([(-51, 1), (-36, -6), (0, -10), (36, -6), (51, 1), (36, 7), (0, 10), (-36, 7)]), 10), INK, 0, None)
    if inside:
        inside()
    p.stroke(T([(-48, 21 + d * .5), (-34, 26 + d * .85), (-14, 29 + d)]), 6.5 * k ** .5, WHT, .3, .5, n=30)


def disc(p, x, y, r, fill, lw):
    """A round, by hand."""
    o = [(math.cos(t) * r * q, math.sin(t) * r * q) for t, q in zip(np.linspace(0, TAU, 11, endpoint=False), (1, 1.012, .99, 1, 1.015, .99, 1, .985, 1.01, 1, .99))]
    p.shape(sm(at(p, o, x, y), 8), fill, lw)


def pan_top(p, x, y, k=1.0, deg=0.0, lw=LW, floor=COL, rim=WHT, handle=60.0):
    """The pan seen from above, its middle at (x, y), 124 k px across, the handle along deg."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.stroke(T([(56, 0), (60 + handle * .5, 2), (60 + handle, 0)]), 20 * k ** .7, INK, press=[(0, .8), (.6, .9), (1, 1.1)], n=50)
    p.blot(T([(60 + handle, 0)])[0], 10 * k ** .7, INK, .06)
    p.stroke(T([(60 + handle * .35, -3), (60 + handle * .85, -4)]), 5 * k ** .5, WHT, .3, .4, n=20)
    disc(p, x, y, 62 * k, rim, lw)
    disc(p, x, y, 52 * k, floor, lw * .75)


def steam(p, x, y, k=1.0, m=1, lw=5.5, w=13):
    """One curl of heat going up from (x, y), 60 k px high."""
    p.stroke(at(p, [(x, y), (x + 9 * k * m, y - 14 * k), (x - 5 * k * m, y - 34 * k), (x + 6 * k * m, y - 60 * k)]), w * k, COL, line=INK, lw=lw, press=[(0, .5), (.35, 1), (.7, .8), (1, .1)], n=60)


def rock(p, x, y, k, deg):
    """A stone that has met the pan and goes off along deg."""
    o = [(math.cos(t) * 15 * q, math.sin(t) * 15 * q) for t, q in zip(np.linspace(0, TAU, 7, endpoint=False), (1, .85, 1.1, .9, 1.05, .8, 1.1))]
    p.poly_ink(at(p, o, x, y, deg, k), COL, 6)
    for d in (-34, 34):
        q = at(p, [(-22, d * .3)], x, y, deg, k)[0]
        hit(p, q[0] - p.c[0], q[1] - p.c[1], deg + 180 - d * .6, 13, 6)


def stare(p, x, y, k, deg, r=11.0, look=(0, 0), gap=22):
    """The startled eyes of a foe() that is turned by deg."""
    for e in (5, 5 + gap):
        q = at(p, [(e, -32)], x, y, deg, k)[0]
        eye(p, q[0] - p.c[0], q[1] - p.c[1], r, "wide", *look)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_toss(f, v):
    """볶기: one good heave of the pan, and over it goes."""
    p = page(701)
    swoosh(p, 2, -6, 61, 74, -132, 53)
    pan(p, 17, 50, .91, -9, 8.5, handle=33)
    foe(p, -8, -7, 1.2, eyes="none", deg=-44, lw=8.5)
    stare(p, -8, -7, 1.2, -44, 14, (.6, .9))
    return p


def ic_toss_awake(f, v):
    """The deep pan, and three of them go round and round."""
    p = page(702)
    swoosh(p, -7, -5, 69, 74, -78, 44)
    swoosh(p, -7, -5, 69, -100, -250, 44)
    pan(p, -1, 40, .96, 0, 8.5, 16, handle=24)
    for x, y, k, d, l in ((-40, 15, .8, -52, (.6, .8)), (31, 13, .8, 50, (-.6, .8)), (-7, -32, .9, -4, (0, 1))):
        foe(p, x, y, k, eyes="none", deg=d, lw=8)
        stare(p, x, y, k, d, 12 * k ** .5, l)
    return p


def ic_sub(f, v):
    """Handed down: one of them, sunny side up."""
    p = page(703)
    pan_top(p, 14, -14, 1.22, 138, 8.5, handle=32)
    T = lambda q: at(p, q, 15, -14, 0, .84)
    p.shape(sm(T([(-46, -12), (-40, -38), (-22, -42), (-6, -58), (18, -54), (30, -34), (50, -24), (48, 0), (58, 22), (42, 36), (22, 34), (8, 54), (-16, 52), (-26, 34), (-46, 30), (-52, 8)]), 9), WHT, 8)
    eye(p, 5, -26, 13, "wide", -.4, .4)
    eye(p, 31, -22, 15, "wide", .5, -.2)
    form(p, [(4, 1), (17, 3), (31, 2), (29, 16), (19, 24), (9, 17)], COL, 6)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def quick(f, v):
    """빨리 달구기: he gets down on his knees and blows."""
    p = page(711)
    pan(p, 42, -36, .8, 0, 7.5, m=-1, handle=8)
    egg(p, 38, -74, .72, -14, 6.5, .6)
    blaze(p, 46, 95, .8, 4, 7.5, True)
    fig(p, 1.15, None, head=(-50, 20), neck=(-66, 44), hip=(-90, 68), el1=(-52, 70), ha1=(-46, 95), kn1=(-72, 92), ft1=(-101, 97), el2=(-54, 68), ha2=(-46, 95), kn2=(-74, 92), ft2=(-101, 97))
    for col, g in ((INK, 0), (WHT, 8.5)):               # his cheek is one line with his head
        p.blot(pt(p, -50, 20), 31 - g, col, .03)
        p.blot(pt(p, -30, 34), 25 - g, col, .03)
    ln(p, [(-54, 18), (-46, 22), (-54, 27)], 5.5)
    ln(p, [(-26, 18), (-34, 22), (-27, 27)], 5.5)
    ln(p, [(-40, 38), (-33, 45), (-23, 46)], 5.5)
    p.blot(pt(p, -10, 33), 6, INK, .1)
    toque(p, -52, 9, .98, -10, 7)
    for q in ([(-3, 26), (10, 22)], [(-2, 36), (12, 40)]):
        ln(p, q, 7, INK, .3, .5)
    return p


def long(f, v):
    """오래 뜨거운 팬: he is long asleep, and the pan still will not let anybody stand still."""
    p = page(712)
    def dance():
        steam(p, 0, 46, 1.25, -1, 5, 11)
        steam(p, 92, 46, 1.25, 1, 5, 11)
        o = [(30, 50), (20, 32), (14, 4), (22, -28), (42, -44), (64, -38), (76, -14), (76, 16), (68, 34), (76, 46), (66, 56), (54, 42), (44, 38)]
        form(p, o, WHT, 7.5)
    pan(p, 46, 56, .95, 0, 7.5, m=-1, handle=-20, inside=dance)
    eye(p, 40, -8, 9, "squint", 1)
    eye(p, 63, -10, 9, "squint", -1)
    form(p, [(44, 10), (52, 7), (60, 10), (56, 21), (48, 21)], INK, 2)
    sweat(p, 76, -66, 318, 8, 5)
    sweat(p, 60, -84, 292, 6.5, 5)
    fig(p, 1.05, None, head=(-52, 26), neck=(-40, 50), hip=(-36, 92), el1=(-58, 72), ha1=(-68, 84), kn1=(-66, 91), ft1=(-98, 95), kn2=(-66, 92), ft2=(-98, 95), el2=(-56, 72), ha2=(-68, 84))
    limb(p, [(-98, 95), (-101, 82)], 8.5)
    p.blot(pt(p, -84, 44), 17, INK, .05)
    p.blot(pt(p, -85, 43), 11.5, WHT, .05)
    toque(p, -52, 31, .98, -13, 7)
    return p


def spread(f, v):
    """옮겨붙는 불: that one is done, so the fire goes over to the next, and the next."""
    p = page(713)
    flame(p, 74, 46, .48, 20, 6.5)
    foe(p, 76, 95, .74, eyes="none", lw=7)
    flame(p, 14, 32, .66, 14, 7)
    foe(p, 14, 95, .94, eyes="none", lw=7)
    flame(p, -58, 74, 1.34, 7, 7.5)
    form(p, [(-104, 95), (-102, 78), (-86, 66), (-60, 62), (-36, 66), (-20, 78), (-17, 95), (-60, 97)], sharp=(0, 6))
    eye(p, -70, 80, 7, "out")
    eye(p, -44, 80, 7, "out")
    for x, y, r in ((8, 66, 9.5), (31, 66, 9.5), (70, 72, 8), (89, 72, 8)):
        eye(p, x, y, r, "wide", -.1, -1)
    return p


def air(f, v):
    """띄워서 치기: up in the air there is nothing to hold on to."""
    p = page(714)
    swoosh(p, -48, 8, 92, 84, -22, 42)
    pan(p, 34, -44, .86, -118, 7.5, m=-1, handle=34)
    form(p, [(40, -20), (54, -34), (62, -56), (72, -70), (84, -62), (92, -40), (100, -8), (104, 20), (88, 26), (66, 18), (46, 2)], WHT, 7.5, (7,))
    eye(p, 72, -38, 10, "wide", .6, .8)
    eye(p, 63, -14, 11, "wide", .6, .8)
    fig(p, 1.15, "angry", head=(-46, 18), neck=(-34, 42), hip=(-40, 76), el1=(-14, 34), ha1=(-8, 22), el2=(-62, 54), ha2=(-84, 40), kn1=(-10, 74), ft1=(-22, 98), kn2=(-66, 84), ft2=(-88, 98))
    toque(p, -46, 16, 1.02, -14, 7)
    return p


def bonk(f, v):
    """무거운 팬: it came down so hard that the head is in the pan now, for good."""
    p = page(715)
    form(p, [(-58, 95), (-72, 84), (-58, 70), (-76, 56), (-58, 42), (-62, 20), (-12, 10), (38, 10), (80, 20), (76, 42), (92, 56), (76, 70), (90, 84), (76, 95), (8, 97)])
    for x, d in ((-58, 1), (76, -1)):
        for y in (56, 82):
            ln(p, [(x, y - 1), (x + d * 16, y + 3), (x + d * 26, y + 1)], 6.5, INK, .1, .6)
    eye(p, -8, 52, 14, "wide", .9, .9)
    eye(p, 28, 52, 14, "wide", -.9, .9)
    ln(p, [(-6, 82), (4, 76), (14, 83), (26, 77)], 6.5)
    T = lambda q: at(p, q, 16, 12, 7)
    p.stroke(T([(-66, -14), (-90, -26), (-122, -32)]), 17, INK, press=[(0, .7), (.6, .9), (1, 1.1)], n=50)
    p.blot(T([(-122, -32)])[0], 9, INK, .06)
    p.stroke(T([(-94, -29), (-116, -33)]), 5, WHT, .3, .4, n=20)
    p.shape(sm(T([(-76, 0), (-70, -30), (-62, -36), (-24, -37), (-18, -44), (-20, -66), (-12, -84), (6, -90), (22, -80), (26, -60), (24, -44), (30, -37), (62, -36), (70, -30), (76, 0), (0, 10)]), 8), COL, 8)
    p.shape(sm(T([(-82, 2), (-80, -10), (-40, -3), (0, 0), (40, -3), (80, -10), (82, 2), (44, 13), (0, 16), (-44, 13)]), 9), WHT, 7)
    p.stroke(T([(-8, -58), (-6, -70), (4, -77)]), 8, WHT, .3, .5, n=30)
    p.stroke(T([(-60, -18), (-54, -26), (-38, -27)]), 7, WHT, .3, .5, n=30)
    for q in ([(-22, -26), (-28, -14)], [(4, -28), (4, -14)], [(28, -26), (34, -14)]):
        p.stroke(T(q), 5.5, INK, .2, .6, n=20)
    return p


def guard(f, v):
    """팬 뒤에 숨기: nothing of him is to be seen. Nearly nothing."""
    p = page(716)
    for s in (-1, 1):
        limb(p, [(s * 22, 80), (s * 34, 97), (s * 50, 98)], 9)
    p.blot(pt(p, 1.5, -36), 27, INK, .035)
    p.blot(pt(p, 0, -38), 20.5, WHT, .035)
    for x in (-6, 9):
        p.blot(pt(p, x, -36), 4.6, INK, .1)
    toque(p, 0, -50, .92, 6, 7, -36)
    pan_top(p, 0, 42, .94, 16, 8, handle=38)
    ln(p, [(-36, 36), (-30, 16), (-14, 6)], 9, WHT)
    for s in (-1, 1):
        for d in (-58, -46, -34):
            A = math.radians(d)
            c, z = math.cos(A) * s, math.sin(A)
            ln(p, [(c * 66, 42 + z * 66), (c * 49, 42 + z * 49)], 8, INK, .2, .15)
    rock(p, -88, 16, 1.0, 200)
    rock(p, 78, -34, 1.0, -32)
    return p


def reach(f, v):
    """긴 손잡이: over the heads of the first two. They had been so sure it was for them."""
    p = page(717)
    form(p, [(26, 95), (20, 82), (30, 66), (24, 50), (36, 34), (74, 34), (88, 50), (82, 66), (93, 82), (88, 95), (56, 97)])
    eye(p, 43, 60, 11, "wide", .8, .8)
    eye(p, 70, 60, 11, "wide", -.8, .8)
    ln(p, [(46, 84), (56, 78), (67, 85)], 6.5)
    p.stroke(at(p, [(-48, 52), (-40, 8), (-20, -28), (2, -36), (26, -14)]), 15, INK, press=[(0, .6), (.5, .9), (1, 1.1)], n=90)
    T = lambda q: at(p, q, 54, 10, 9, .78)
    p.shape(sm(T([(-58, 2), (-55, -30), (-47, -40), (0, -44), (47, -40), (55, -30), (58, 2), (0, 12)]), 9), COL, 7.5)
    p.shape(sm(T([(-63, 6), (-60, -5), (-30, 2), (0, 5), (30, 2), (60, -5), (63, 6), (32, 16), (0, 19), (-32, 16)]), 9), WHT, 7)
    p.stroke(T([(-44, -18), (-39, -27), (-22, -31)]), 7, WHT, .3, .5, n=30)
    for q in ([(24, -44), (18, -58)], [(48, -40), (48, -56)], [(74, -34), (80, -48)]):
        ln(p, q, 8, INK, .3, .6)
    for x, y, k in ((-32, 95, .56), (0, 95, .74)):
        foe(p, x, y, k, eyes="none", lw=6.5)
        for e in (4, 25):
            eye(p, x + e * k, y - 34 * k, 8, "wide", .1, -1)
    man(p, -74, 97, .76, {"el1": (12, -58), "ha1": (28, -66), "el2": (-6, -54), "ha2": (20, -54), "kn1": (12, -22)}, None, lw=7)
    for x in (-75, -64):
        p.blot(pt(p, x, 25), 3.8, INK, .1)
    toque(p, -74, 17, .7, -6, 6.5)
    return p


def drag(f, v):
    """끌어 담기: all of them, thank you, in here."""
    p = page(718)
    for q, w in (([(100, 99), (60, 102), (6, 100)], 11), ([(58, 90), (20, 93), (-16, 92)], 9)):
        p.stroke(at(p, q), w, COL, .5, .1, .06, .4, n=80)
    fig(p, 1.05, None, head=(-50, -24), neck=(-68, -2), hip=(-90, 42), el1=(-40, 34), ha1=(-4, 8), el2=(-60, 32), ha2=(-24, 7), kn1=(-70, 60), ft1=(-66, 90), kn2=(-97, 68), ft2=(-102, 97))
    p.stroke(at(p, [(-36, 7), (24, 6), (88, 24)]), 11, COL, line=INK, lw=6, press=[(0, 1), (1, 1)], n=80)
    p.blot(pt(p, -36, 7), 9, INK, .06)
    for x, y in ((-24, 6), (-4, 5)):
        p.blot(pt(p, x, y), 8, INK, .08)
    form(p, [(68, 14), (96, 8), (101, 46), (105, 94), (76, 97), (74, 54)], COL, 7, (0, 1, 3, 4))
    for x, y, k, d in ((54, 93, .78, 6), (22, 91, .82, 13), (-14, 80, .76, 5)):
        foe(p, x, y, k, eyes="none", deg=d, lw=7)
        stare(p, x, y, k, d, 9.5, (-1, .3), 22)
    pan(p, -50, 74, .74, 0, 7.5, m=1, handle=-30)
    p.blot(pt(p, -47, -17), 3.8, INK, .1)
    p.blot(pt(p, -36, -17), 3.8, INK, .1)
    toque(p, -50, -27, .8, -10, 6.5)
    return p


def heat(f, v):
    """달군 팬: he sat down in it, and it was hot."""
    p = page(721)

    def sits():
        blaze(p, -18, 66, 1.2, 0, 7.5)
        foe(p, -18, 66, .98, eyes="none", deg=-4)
        stare(p, -18, 66, .98, -4, 11.5, (0, 1), 23)
        p.blot(at(p, [(-3, -12)], -18, 66, -4, .98)[0], 6, INK, .1, 1.2)
    pan(p, -18, 62, 1.05, 0, 7.5, m=-1, handle=16, inside=sits)
    return p


def smack(f, v):
    """팬으로 치기: from behind the pan one can see very well who is in front of it."""
    p = page(722)
    form(p, [(-46, -76), (-24, -98), (2, -92), (26, -102), (54, -86), (66, -64), (92, -46), (92, -14), (103, 14), (86, 40), (60, 50), (46, 72), (16, 68), (-10, 74), (-34, 56), (-58, 38), (-62, 8), (-80, -16), (-66, -44)])
    pan_top(p, 14, -14, 1.14, 137, 8, handle=30)
    o = sm(at(p, [(-37, 0), (-36, -24), (-27, -54), (-10, -70), (10, -70), (26, -54), (36, -26), (38, 0), (16, 6), (-14, 5)], 14, 19, -7, .98), 10, (0, 7))
    p.shape(o, COL, 7)
    p.stroke(at(p, [(-25, -14), (-22, -38), (-8, -56)], 14, 19, -7, .98), 7, WHT, .3, .5, n=30)
    for e in (-4, 18):
        for s in (1, -1):
            p.stroke(at(p, [(e - 7, -32 - 7 * s), (e + 7, -32 + 7 * s)], 14, 19, -7, .98), 6.5, WHT, .2, .3, n=16)
    p.stroke(at(p, [(-6, -10), (4, -15), (12, -9), (22, -14)], 14, 19, -7, .98), 6, WHT, .2, .3, n=30)
    limb(p, [(-100, 92), (-78, 78), (-54, 52)], 10)
    return p


def toss(f, v):
    """볶기: a cook does not look. A cook feels it."""
    p = page(723)
    swoosh(p, 40, -14, 54, 96, -168, 40)
    pan(p, 40, 62, .84, 0, 7.5, handle=6)
    for x, y, k, d in ((40, 42, .66, -28), (68, -10, .64, 40), (20, -58, .7, -150)):
        foe(p, x, y, k, eyes="none", deg=d, lw=7)
        stare(p, x, y, k, d, 8.5, (0, .8), 21)
    fig(p, 1.12, None, head=(-58, 16), neck=(-60, 40), hip=(-62, 70), el1=(-38, 54), ha1=(-17, 57), el2=(-86, 52), ha2=(-66, 66), kn1=(-52, 84), ft1=(-46, 98), kn2=(-74, 84), ft2=(-80, 98))
    for x in (-60, -46):
        ln(p, [(x - 5, 18), (x, 22), (x + 5, 18)], 5)
    toque(p, -58, 11, .98, -6, 7)
    return p


TINT = (91, 58, 41)
BOOK = {
    "ic_cook_toss": flat(ic_toss),
    "ic_cook_toss_awake": flat(ic_toss_awake),
    "ic_sub_toss": flat(ic_sub),
    "t_quick": flat(quick),
    "t_long": flat(long),
    "t_spread": flat(spread),
    "t_air": flat(air),
    "t_bonk": flat(bonk),
    "t_guard": flat(guard),
    "t_reach": flat(reach),
    "t_drag": flat(drag),
    "l_heat": flat(heat),
    "l_smack": flat(smack),
    "l_toss": flat(toss),
}
