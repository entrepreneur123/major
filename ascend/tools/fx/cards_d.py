"""Card pictures, part D: standing in the crowd, bracing, shoving, gum, the falling foot, water balloon, snowball, coins, the
three buttons, and the prisms finisher / frenzy / flash / charge. Every picture is one small scene (see cardbase.py)."""
from cardbase import *
from toys_cards import union

FLAT = [(0, .85), (.5, 1), (1, .88)]


def _q(p, *pts):
    return at(p, pts)


def _limb(p, pts, w, col=INK):
    """An arm or a leg through its joints, round at both ends."""
    q = at(p, pts)
    p.stroke(q, w, col, press=FLAT, n=60)
    for c in (q[0], q[-1]):
        p.blot(c, w * .46, col, .05, n=30)


def _fig(p, head, neck, hip, arm_far, arm_near, leg_far, leg_near, r=21, w=8.6, face=None, look=1, tilt=0, belly=None):
    """The stick man by his joints in page points. arm = (elbow, hand), leg = (knee, foot)."""
    if arm_far:
        _limb(p, [neck, *arm_far], w)
    _limb(p, [hip, *leg_far], w * 1.05)
    p.stroke(at(p, [head, neck, *( [belly] if belly else [] ), hip]), w * 1.3, INK, press=[(0, 1), (1, 1)], n=50)
    p.blot(at(p, [hip])[0], w * .62, INK, .05)
    _limb(p, [hip, *leg_near], w * 1.05)
    _head(p, head, r, w, face, look, tilt)
    if arm_near:
        _limb(p, [neck, *arm_near], w)


def _head(p, head, r, w=8.6, face=None, look=1, tilt=0):
    h = at(p, [head])[0]
    p.blot((h[0] + w * .18, h[1] + w * .27), r + w * .52, INK, .035)
    p.blot(h, r - w * .3, WHT, .035)
    k = r / 21
    e = lambda x, y: at(p, [(x * look * k, y * k)], head[0], head[1], tilt)[0]
    for x in (1, 11.5):
        if face == "eyes":
            p.blot(e(x, -1), 3.3 * k, INK, .1)
        elif face == "calm":
            p.stroke([e(x - 4.4, -2), e(x, 1.6), e(x + 4.4, -2)], 4.4 * k, INK, .3, .3, n=14)
        elif face == "angry":
            s = -1 if x > 5 else 1
            p.stroke([e(x - 5 * s, -8), e(x + 3 * s, -4)], 4.4 * k, INK, .3, .3, n=14)
            p.blot(e(x, 1), 3.0 * k, INK, .1)
        elif face == "yell":
            p.blot(e(x, -5), 3.3 * k, INK, .1)
    if face == "yell":
        p.blot(e(6, 7), 5.0 * k, INK, .1, 1.25)


def _eye(p, x, y, kind, k=1.0, deg=0):
    c = at(p, [(x, y)])[0]
    if kind == "open":
        p.blot(c, 5.2 * k, INK, .1)
    elif kind == "wide":
        p.blot(c, 9.8 * k, INK, .08)
        p.blot(c, 6.2 * k, WHT, .08)
        p.blot(c, 2.7 * k, INK, .08)
    elif kind == "out":
        for s in (1, -1):
            p.stroke(at(p, [(-6 * k, -6 * k * s), (6 * k, 6 * k * s)], x, y, deg), 5.2 * k ** .5, INK, .2, .3, n=16)
    elif kind in ("<", ">"):                            # squeezed shut
        m = 1 if kind == ">" else -1
        p.stroke(at(p, [(-5 * k * m, -6 * k), (5 * k * m, 0)], x, y, deg), 5.2 * k ** .5, INK, .2, .2, n=16)
        p.stroke(at(p, [(5 * k * m, 0), (-5 * k * m, 6 * k)], x, y, deg), 5.2 * k ** .5, INK, .2, .2, n=16)


def _goo(p, o, sharp=(), fill=WHT, lw=LW, shine=None):
    """A slime in whatever form it has just been forced into."""
    p.shape(sm(at(p, o), 10, sharp), fill, lw)
    if shine:
        p.stroke(at(p, shine), 5.5, INK, .4, .5, n=30)


def _finger(p, x, y, k=1.0, deg=0.0, m=1, sleeve=INK, lw=LW):
    """A hand with one finger out; the finger's tip at (x, y), it points down (deg turns it)."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-24, -94), (34, -96), (36, -118), (-25, -117)]), 6, (0, 1, 2, 3)), sleeve, lw)
    p.shape(sm(T([(0, 3), (10, -3), (12, -24), (13, -50), (24, -50), (38, -49), (45, -62), (43, -84), (32, -96), (2, -98), (-22, -94), (-29, -76), (-20, -56), (-12, -36), (-10, -4)]), 10, (3,)), WHT, lw)
    p.stroke(T([(26, -51), (28, -59), (27, -69)]), 6 * k ** .5, INK, .2, .5, n=26)
    p.stroke(T([(-20, -72), (-4, -74), (9, -68), (10, -57), (2, -52)]), 6 * k ** .5, INK, .3, .3, n=40)


def _plaster(p, x, y, deg, k=1.0, fill=COL, lw=5):
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-20, -7), (0, -8), (20, -7), (24, 0), (20, 8), (0, 7), (-20, 8), (-24, 0)]), 8), fill, lw)
    p.stroke(T([(-6, 0), (6, 0)]), 8 * k, WHT, .1, .1, n=14)


def _oval(x, y, rx, ry, a0=0, a1=360, n=14):
    """Points on a flat, slightly uneven oval, degrees."""
    out = []
    for i, a in enumerate(np.radians(np.linspace(a0, a1, n, endpoint=a1 - a0 < 360))):
        m = 1 + .025 * math.sin(i * 2.4 + 1)
        out.append((x + math.cos(a) * rx * m, y + math.sin(a) * ry * m))
    return out


def _mitt(p, x, y, deg, k=1.0, fill=COL, lw=6):
    """A small clenched hand, its knuckles to +x."""
    T = lambda *q: at(p, q, x, y, deg, k)
    p.shape(sm(T((-13, -8), (-2, -13), (10, -11), (15, -2), (13, 9), (2, 13), (-12, 9)), 8), fill, lw)
    p.stroke(T((13, -3), (5, -2)), 4.5, WHT if fill is COL else INK, .2, .3, n=14)
    p.stroke(T((12, 5), (4, 5)), 4.5, WHT if fill is COL else INK, .2, .3, n=14)


def _bigfist(p, x, y, k, deg, sleeve=COL, lw=9.5):
    """The fist of all fists: only the edge of its cuff still fits on the page."""
    T = lambda *q: at(p, q, x, y, deg, k)
    p.shape(sm(T((-46, -24), (-32, -26), (-31, 25), (-47, 24)), 6, (0, 1, 2, 3)), sleeve, lw)
    p.shape(sm(T((-34, -21), (-16, -32), (10, -35), (28, -32), (35, -21), (37, 0), (34, 22), (20, 32), (-8, 31), (-34, 22)), 10), WHT, lw)
    for yy in (-14, 2, 17):
        p.stroke(T((34, yy - 3), (22, yy), (13, yy + 1)), 8.5, INK, .2, .5, n=26)
    p.stroke(T((-20, -8), (-2, -7), (10, 1), (8, 13), (-4, 17), (-16, 13)), 8.5, INK, .3, .3, n=40)


def _page(seed, dx=0, dy=0):
    """The page with its middle shifted, for scenes that lie to one side."""
    p = page(seed)
    p.c = (MID + dx, MID + dy)
    return p


# --- the crowd -------------------------------------------------------------------------------------------

def crowd(f, v):
    p = _page(11, 0, -6)
    x0 = 0
    # arms up: help
    _limb(p, [(-22, -24), (-52, -36), (-68, -76)], 10.5)
    _limb(p, [(24, -24), (54, -38), (62, -78)], 10.5)
    p.shape(sm(at(p, _oval(x0, -26, 37, 14)), 6), WHT, 7)
    p.poly(sm(at(p, _oval(x0, -27, 29, 8)), 6), INK)
    _head(p, (x0 + 2, -58), 31, 9.5, "yell", 1, -5)
    B = [(-37, -26), (-22, -15), (0, -12), (22, -15), (37, -26), (46, 6), (48, 34), (44, 66), (36, 92), (16, 99), (-12, 100), (-34, 94), (-44, 68), (-49, 34), (-46, 4)]
    p.shape(sm(at(p, B, x0), 9, (0, 4)), COL, 8)
    p.stroke(at(p, [(-44, 16), (-18, 28), (10, 30), (44, 16)], x0), 9, WHT, .03, .03, n=60)
    p.stroke(at(p, [(-44, 66), (-16, 78), (12, 79), (43, 66)], x0), 9, WHT, .03, .03, n=60)
    p.stroke(at(p, [(-3, 38), (-2, 52), (-4, 68)], x0), 6, WHT, .2, .3, n=30)
    lip = _oval(x0, -26, 38, 15, 178, 2) + _oval(x0, -28, 31, 5, 2, 178)
    p.shape(at(p, lip), WHT, 6)
    foe(p, 62, 40, .74, deg=-24, kx=-1, eyes="wide", lw=7)
    foe(p, -66, 99, 1.0, deg=15, eyes="open")
    foe(p, 70, 100, .9, deg=-14, kx=-1, eyes="shut")
    return p


def brace(f, v):
    p = _page(12, -2, 1)
    w = 13
    R = lambda *q: [(x * .996 - y * .087 + 0, x * .087 + y * .996) for x, y in q]      # all of him leans a little
    for s in (1, -1):
        _limb(p, R((s * 12, 46), (s * 45, 58 + 3 * s), (s * 30, 98)), w)
    p.stroke(at(p, R((0, 0), (0, 52))), 26, INK, .02, .02, n=40)
    _head(p, R((-2, -40))[0], 46, w, None)
    for x, s in ((-14, 1), (13, -1)):
        q = R((x, -40))[0]
        p.blot(at(p, [q])[0], 5.8, INK, .1)
        p.stroke(at(p, R((x - 11 * s, -58), (x + 6 * s, -50))), 7, INK, .3, .3, n=16)
    W = 18
    for s in (-1, 1):
        t = R((s * 48, 40), (s * -4, -4), (s * -60, -52))
        _limb(p, R((s * 6, 18), (s * 48, 40)), w)
        if s == 1:                                      # the arm in front: paper between it and the other
            p.stroke(at(p, R((24, 20), (-4, -4), (-32, -28))), W + 11, WHT, .3, .3, .03, n=40)
        _limb(p, t, W)
        p.blot(at(p, [t[2]])[0], 13.5, INK, .07)
    _plaster(p, 14, -73, 26, 1.0)
    for a, b, c, t in (((107, -34), (96, -28), (82, -24), 12), ((108, 14), (92, 10), (66, 6), 15), ((98, 60), (88, 52), (76, 42), 10)):
        p.stroke(at(p, [a, b, c]), t, COL, .5, .25, n=30)
    return p


def rare(f, v):
    p = page(13)
    w = 10.5
    _fig(p, (-58, -72), (-56, -44), (-56, 40), None, ((-94, -26), (-84, 12)), ((-62, 68), (-84, 100)), ((-38, 70), (-34, 100)), 28, w, "calm", 1, -8)
    # the pillow, tied on
    o = [(-86, -50), (-52, -44), (-14, -44), (20, -62), (18, -38), (2, -20), (-6, 4), (4, 28), (22, 44), (28, 64), (-8, 52), (-48, 52), (-88, 60), (-80, 32), (-78, 4), (-80, -22)]
    p.shape(sm(at(p, o), 9, (0, 3, 9, 12)), WHT, 8.5)
    p.stroke(at(p, [(-58, -36), (-55, -22), (-56, -8)]), 9, COL, .1, .1, n=30)
    p.stroke(at(p, [(-28, -36), (-27, -22), (-31, -6)]), 9, COL, .1, .1, n=30)
    p.stroke(at(p, [(-56, 18), (-55, 32), (-58, 45)]), 9, COL, .1, .1, n=30)
    p.stroke(at(p, [(-30, 18), (-26, 32), (-24, 45)]), 9, COL, .1, .1, n=30)
    p.stroke(at(p, [(-79, 2), (-46, 8), (-7, 3)]), 9, INK, .05, .05, n=40)
    p.stroke(at(p, [(-44, 6), (-54, 18), (-50, 27)]), 7, INK, .1, .4, n=26)
    p.stroke(at(p, [(-44, 6), (-36, 18), (-38, 24)]), 7, INK, .1, .4, n=26)
    fist(p, 42, 0, .92, 188, sleeve=COL, mirror=True)
    for a, b, c in (((36, 50), (50, 56), (68, 54)), ((36, -50), (52, -58), (74, -54))):
        p.stroke(at(p, [a, b, c]), 9, INK, .3, .6, n=26)
    return p


def push(f, v):
    p = _page(14, 0, -1)
    w = 9.8
    foe(p, 62, 93, 1.04, deg=15, eyes="wide", look=(1, 0))
    _fig(p, (-32, -50), (-46, -24), (-72, 32), ((-22, -4), (-14, 22)), None, ((-90, 64), (-104, 98)), ((-38, 52), (-54, 98)), 24, w, "angry", 1, 14)
    # the broom, its stick held at the hip
    p.stroke(at(p, [(-92, 2), (-44, 17), (8, 38)]), 8, WHT, .02, .02, .04, line=INK, lw=5.5)
    T = lambda *q: at(p, q, 6, 40, 30)
    p.shape(sm(T((8, -27), (26, -36), (36, -28), (33, -11), (38, 4), (32, 18), (35, 33), (22, 36), (8, 27)), 8, (0, 1, 2, 4, 6, 7, 8)), COL, 7)
    for y in (-14, 1, 15):
        p.stroke(T((15, y), (28, y * 1.12)), 5, WHT, .2, .4, n=20)
    p.shape(sm(T((-5, -29), (9, -30), (10, 29), (-4, 30)), 7, (0, 1, 2, 3)), WHT, 6.5)
    p.blot(at(p, [(-15, 27)])[0], 8, INK, .06)
    _limb(p, [(-46, -24), (-74, -12), (-58, 10)], w)
    p.blot(at(p, [(-57, 13)])[0], 8, INK, .06)
    for a, b, c, t in (((-34, 102), (-6, 100), (26, 102), 10), ((-22, 84), (-10, 83), (4, 85), 8)):
        p.stroke(at(p, [a, b, c]), t, INK, .6, .2, n=40)
    return p


def recast(f, v):
    p = _page(15, 0, -3)
    for x, y, k, e, d in ((0, 100, .86, "shut", 2),):
        foe(p, x, y, k, eyes=e, deg=d)
    foe(p, -58, 100, .92, eyes="shut", deg=8)
    foe(p, 58, 101, .82, eyes="open", deg=-9, kx=-1)
    button(p, 2, 24, 1.55, 0, deg=-5, lw=8)
    for a, b, c in (((-98, 44), (-101, 58), (-99, 72)), ((99, 30), (102, 44), (100, 62))):
        p.stroke(at(p, [a, b, c]), 8, INK, .3, .6, n=26)
    return p


def killrun(f, v):
    p = _page(16, 2, -2)
    w = 10
    for a, b, c, t in (((-106, -40), (-78, -46), (-34, -44), 13), ((-92, -10), (-70, -14), (-36, -14), 11), ((-104, 18), (-90, 15), (-66, 16), 9)):
        p.stroke(at(p, [a, b, c]), t, COL, .7, .25, n=40)
    _goo(p, [(-94, 98), (-94, 78), (-84, 58), (-68, 50), (-54, 62), (-38, 62), (-22, 54), (-8, 68), (2, 84), (4, 99), (-24, 104), (-66, 103)], (0, 9), WHT, 8, [(-82, 84), (-78, 72), (-72, 65)])
    _eye(p, -46, 82, "out", 1.05)
    _eye(p, -22, 81, "out", 1.05)
    _fig(p, (40, -72), (28, -44), (6, 0), ((-10, -50), (-40, -68)), ((62, -28), (86, -54)), ((-20, 28), (-46, 58)), ((52, 4), (90, 34)), 24, w, "eyes", 1, 6)
    return p


def slow(f, v):
    p = _page(17, -1, -2)
    R = [(0, 1.7), (.3, .8), (.6, .6), (1, 1.7)]
    G = [([(-94, 97), (-66, 92), (-30, 98), (20, 97), (76, 100)], 20, [(0, .6), (.25, 1.1), (.6, .8), (1, .5)]),
         ([(0, 12), (-36, 46), (-82, 92)], 12, R),
         ([(20, 28), (-10, 62), (-46, 94)], 10, R),
         ([(42, 40), (24, 72), (-2, 97)], 11, R),
         ([(64, 52), (62, 78), (52, 99)], 10, R)]
    union(p, G, COL, 5.5)
    T = lambda *q: at(p, q, 34, 34, 29)
    p.shape(sm(T((-42, 2), (-39, -24), (-31, -66), (-16, -108), (4, -118), (23, -104), (34, -58), (40, -14), (42, 4), (16, 8), (-16, 7)), 10, (0, 8)), WHT, 8.5)
    p.stroke(T((-28, -36), (-22, -68), (-12, -92)), 5.5, INK, .4, .5, n=30)
    p.shape(sm(T((-46, -3), (-22, -8), (0, -3), (20, -9), (45, -2), (46, 10), (18, 17), (-14, 15), (-45, 12)), 8), COL, 5.5)
    p.stroke(T((-32, 3), (-22, 1), (-12, 3)), 5, WHT, .3, .5, n=26)
    for x, e in ((-7, ">"), (17, "<")):
        c = T((x, -62))[0]
        _eye(p, c[0] - p.c[0], c[1] - p.c[1], e, 1.4, 22)
    p.blot(T((5, -40))[0], 6.5, INK, .1, .8)
    for a, b, c in (((-34, -34), (-48, -26), (-58, -12)), ((-16, -66), (-32, -62), (-46, -52))):
        p.stroke(at(p, [a, b, c]), 8, INK, .3, .5, n=26)
    return p


def escape(f, v):
    p = _page(18, 0, 2)
    p.poly(sm(at(p, [(-106, 90), (-84, 78), (-44, 74), (-12, 78), (6, 89), (-12, 101), (-44, 105), (-86, 102)]), 8), COL)
    # the foot, toes and all
    o = [(-82, -106), (-26, -106), (-20, -74), (-2, -54), (28, -44), (46, -46), (60, -34), (57, -20), (46, -14), (45, -2), (32, 4), (26, 14), (12, 15), (4, 22), (-10, 20), (-34, 24), (-62, 34), (-86, 26), (-98, 4), (-94, -26), (-84, -60)]
    p.shape(sm(at(p, o, 0, -2), 9, (0, 1, 8, 10, 12)), WHT, 8.5)
    for q, t in (([(46, -16), (36, -18), (30, -24)], 6), ([(32, 2), (22, -2), (17, -9)], 6), ([(12, 13), (3, 8), (-1, 1)], 6), ([(50, -42), (56, -34), (52, -28)], 5), ([(-82, 4), (-76, 12), (-64, 15)], 6)):
        p.stroke(at(p, q), t, INK, .2, .45, n=26)
    _fig(p, (66, 26), (55, 48), (38, 72), ((34, 40), (16, 46)), ((78, 56), (103, 36)), ((16, 70), (2, 92)), ((66, 74), (74, 103)), 19, 9, "yell", 1, 6)
    return p


def prompt(f, v):
    p = _page(19, 2, -1)
    T = lambda *q: at(p, q, -8, 90)
    p.shape(sm(T((-66, -6), (-54, -18), (0, -22), (54, -18), (66, -6), (64, 7), (46, 13), (0, 15), (-48, 13), (-64, 7)), 9), WHT, 8)
    # the coil it sits on, still swinging
    for x, y, w, t in ((-6, 68, 26, 0), (-9, 57, 25, 2), (-8, 46, 25, 5), (-3, 36, 25, 8)):
        p.stroke(at(p, [(-w, 5), (-w * .5, 9), (w * .4, 5), (w, -4)], x, y, t), 8, INK, .15, .15, n=40)
    T = lambda *q: at(p, q, 2, 8, 11)
    p.shape(sm(T((-46, -26), (-32, -36), (0, -40), (32, -36), (46, -26), (44, 6), (28, 15), (0, 19), (-28, 15), (-45, 6)), 9), COL, 8)
    p.stroke(T((-43, -24), (-20, -14), (2, -12), (24, -14), (43, -24)), 5.5, WHT, .3, .3, n=50)
    _finger(p, 9, -17, .72, 15, 1)
    for a, b, c, t in (((-66, -8), (-76, 8), (-72, 28), 9), ((-88, 2), (-96, 14), (-93, 28), 8), ((66, 12), (72, 28), (62, 46), 9), ((86, 20), (90, 32), (84, 46), 8)):
        p.stroke(at(p, [a, b, c]), t, INK, .3, .5, n=26)
    return p


def steady(f, v):
    p = _page(20, -2, -1)
    # a little palm, all its leaves on one side
    F = [(0, .7), (.3, 1), (.7, .8), (1, .15)]
    leaf = lambda q, w=15: p.stroke(at(p, q), w, COL, line=INK, lw=5.5, press=F, rough=.03, n=50)
    leaf([(44, -10), (42, -34), (58, -54), (86, -66)])
    leaf([(48, -8), (62, 14), (64, 32), (74, 52)])
    p.stroke(at(p, [(26, 102), (23, 66), (30, 26), (50, -8)]), 14, WHT, .02, .02, .04, line=INK, lw=6, press=[(0, 1.25), (.5, .9), (1, .75)])
    for a, b in (((18, 76), (30, 77)), ((20, 54), (31, 57)), ((26, 32), (37, 37))):
        p.stroke(at(p, [a, b]), 5.5, INK, .2, .3, n=16)
    leaf([(48, -10), (64, -28), (84, -34), (107, -30)])
    leaf([(48, -8), (74, 4), (90, 16), (99, 38)])
    leaf([(46, -9), (72, -12), (92, -8), (109, 6)])
    for q, t in (([(-105, -84), (-88, -87), (-66, -84)], 10), ([(-106, -8), (-88, -11), (-72, -8)], 11), ([(-106, 26), (-90, 24), (-60, 27)], 9), ([(-4, -98), (30, -102), (76, -96)], 11)):
        p.stroke(at(p, q), t, INK, .6, .35, n=40)
    _fig(p, (-32, -62), (-32, -32), (-32, 28), None, None, ((-56, 60), (-68, 100)), ((-12, 60), (-2, 100)), 30, 13, "calm", 1, 0)
    _limb(p, [(-32, -30), (0, -4), (-42, 4)], 12)
    _limb(p, [(-32, -30), (-66, -2), (-18, -12)], 12)
    return p


def splash(f, v):
    p = _page(21, 1, -2)
    _goo(p, [(-4, 98), (-4, 74), (10, 48), (10, 22), (24, -2), (46, -8), (68, 4), (84, 32), (96, 64), (98, 98), (70, 104), (24, 103)], (0, 9), WHT, 8, [(76, 36), (85, 54), (88, 72)])
    _eye(p, 50, 50, "<", 1.3)
    _eye(p, 75, 52, "<", 1.3)
    # the water that is out already: one sheet over its face, thrown up in two crests
    o = [(-4, -36), (8, -58), (14, -76), (6, -92), (12, -104), (26, -101), (30, -88), (34, -64), (46, -58), (60, -66), (68, -80), (80, -88), (90, -80), (84, -66), (72, -54), (58, -32), (64, -20), (78, -16), (84, -6), (74, 2), (58, 4), (46, 24), (30, 32), (22, 46), (26, 60), (16, 68), (5, 60), (0, 46), (-10, 50), (-16, 64), (-22, 80), (-36, 84), (-42, 72), (-36, 58), (-24, 40)]
    p.shape(sm(at(p, o), 7), COL, 7)
    p.stroke(at(p, [(28, -72), (32, -46), (34, -16)]), 9, WHT, .4, .5, n=30)
    # the balloon, flat against it, its knot behind
    p.poly_ink(at(p, [(-90, -72), (-86, -98), (-101, -84), (-106, -66), (-94, -62)]), COL, 6.5)
    o = [(-92, -70), (-76, -76), (-46, -82), (-16, -68), (4, -42), (16, -12), (16, 16), (4, 36), (-20, 36), (-54, 22), (-80, -4), (-92, -34), (-96, -60)]
    p.shape(sm(at(p, o), 10), WHT, 8.5)
    p.poly(sm(at(p, [(-89, -26), (-64, -38), (-38, -24), (-12, -38), (6, -36), (15, -10), (15, 15), (4, 34), (-19, 34), (-53, 20), (-78, -5)]), 10, (0, 4)), COL)
    p.stroke(at(p, [(-76, -58), (-60, -65), (-42, -66)]), 7, INK, .35, .5, .06)
    p.stroke(at(p, [(-52, -2), (-36, 11), (-18, 15)]), 8, WHT, .35, .5, .06)
    for x, y, a, r, l in ((62, -96, -1.0, 8, 16), (93, -38, -.3, 7, 14), (-66, 60, 2.4, 11, 26), (-96, 34, 2.8, 7, 16)):
        tear(p, x, y, a, r, l, COL, 6)
    return p


def snow(f, v):
    p = _page(22, 0, 0)
    # two that did not get out of the way in time
    foe(p, 8, 2, .98, deg=-9, eyes="none", lw=8)
    _eye(p, 2, -44, "wide", 1.05)
    _eye(p, 24, -46, "wide", 1.05)
    foe(p, 42, 34, .9, deg=74, eyes="none", lw=8)
    _eye(p, 84, 22, "out", 1.0)
    _eye(p, 86, 42, "out", 1.0)
    c0 = (8, 40)
    n = 36
    a = np.linspace(0, TAU, n, endpoint=False)
    rr = 60 + 1.3 * np.cos(a * 5 + .6) + 1.2 * np.cos(a * 3 + 2)
    out = [(math.cos(t) * r, math.sin(t) * r) for t, r in zip(a, rr)]
    skin = sm(at(p, out, *c0), 5)
    p.shape(skin, WHT, 8.5)
    d = np.asarray(skin, float) - at(p, [c0])[0]
    g = np.degrees(np.arctan2(d[:, 1], d[:, 0]))
    k = [i for i in np.argsort(g) if -24 < g[i] < 116]
    th = [1 - .36 * max(0.0, math.sin(math.radians((g[i] + 24) / 140 * 180))) ** 1.2 for i in k]
    p.poly(np.vstack([d[k], (d[k] * np.array(th)[:, None])[::-1]]) + at(p, [c0])[0], COL)
    # the layers it was rolled up in, never a whole curl
    for r, a0, a1, t in ((43, 176, 262, 8), (27, 168, 236, 8), (43, 292, 318, 7)):
        p.stroke(at(p, ring_pts(c0, r, a0, a1)), t, INK, .4, .5, .05, n=50)
    _fig(p, (-70, -26), (-78, -2), (-90, 42), ((-60, -10), (-42, 0)), ((-72, 28), (-50, 34)), ((-96, 72), (-104, 100)), ((-66, 64), (-80, 100)), 22, 9.8, "angry", 1, 12)
    p.stroke(at(p, [(-62, 103), (-30, 101), (0, 103)]), 8, INK, .6, .3, n=40)
    return p


def _coin(p, x, y, r, deg, kx=.72, lw=6.5):
    a = np.linspace(0, TAU, 12, endpoint=False)
    rr = (1, .96, 1.02, .98, 1.03, .97, 1, .96, 1.02, .98, 1.01, .97)
    o = [(math.cos(t) * r * m, math.sin(t) * r * m) for t, m in zip(a, rr)]
    s = r * .36
    c, d = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    p.shape(sm(at(p, o, x + s * c, y + s * d, deg, 1, kx), 8), WHT, lw)
    p.shape(sm(at(p, o, x, y, deg, 1, kx), 8), COL, lw)
    h = r * .3
    p.poly(at(p, [(-h, -h), (h, -h * 1.1), (h * 1.1, h), (-h, h * .95)], x, y, deg, 1, kx), WHT)


def coins(f, v):
    p = _page(23, 2, -2)
    _goo(p, [(-104, 96), (-102, 70), (-86, 50), (-62, 44), (-40, 34), (-18, 42), (4, 62), (14, 82), (14, 98), (-20, 104), (-74, 103)], (0, 8), WHT, 8, [(-90, 82), (-84, 68), (-74, 60)])
    _eye(p, -44, 70, "out", 1.1, 10)
    _eye(p, -18, 74, "out", 1.1, 10)
    _coin(p, -76, 14, 21, -24, .8)
    _coin(p, -46, -34, 23, 30, .62)
    _coin(p, -88, -58, 17, 62, .7)
    _coin(p, 2, -78, 25, -16, .82)
    _fig(p, (52, -36), (50, -10), (52, 34), ((20, -30), (16, -62)), ((80, 2), (98, -20)), ((34, 58), (44, 90)), ((82, 46), (92, 78)), 24, 10, "eyes", -1, 0)
    return p


def three(f, v):
    p = _page(24, -3, -2)
    button(p, 40, 88, 1.16, .5, COL, 8.5, deg=-3)
    _finger(p, 38, 30, 1.08, -20, -1)
    button(p, -34, 92, .68, .55, WHT, 7, deg=2)
    button(p, -78, 98, .46, .55, WHT, 6, deg=-2)
    return p


# --- prisms ------------------------------------------------------------------------------------------------

def finisher(f, v):
    p = _page(25, 0, -2)
    _goo(p, [(-44, 98), (-44, 82), (-32, 68), (0, 56), (28, 36), (50, 20), (73, 24), (90, 46), (98, 72), (99, 98), (72, 104), (-6, 104)], (0, 9), WHT, 8.5)
    _bigfist(p, -26, -20, 1.62, 54)
    _eye(p, 38, 70, "wide", 1.2)
    _eye(p, 65, 66, "wide", 1.2)
    _plaster(p, 70, 38, 36, .9, COL, 4.5)
    _plaster(p, 77, 90, -24, .9, COL, 4.5)
    _plaster(p, 12, 88, 14, .9, COL, 4.5)
    return p


def frenzy(f, v):
    p = page(26)
    for x, e in ((-66, 0), (68, 2), (2, 1)):
        _goo(p, [(x - 38, 98), (x - 38, 84), (x - 26, 70), (x - 6, 66 + 4 * e), (x + 18, 67 + 4 * e), (x + 33, 78), (x + 37, 98), (x + 16, 103), (x - 18, 103)], (0, 6), WHT, 7.5)
        _eye(p, x + 2, 87, "out", .9)
        _eye(p, x + 21, 87, "out", .9)
    n = (6, -34)
    for el, ha, d in (((-8, -62), (-38, -84), -140), ((-28, -40), (-66, -54), 200), ((-28, -14), (-70, -8), 175), ((40, -62), (60, -90), -55), ((50, -38), (90, -52), -18), ((40, -10), (84, -4), 8)):
        _limb(p, [n, el, ha], 9.5)
        _mitt(p, ha[0], ha[1], d, 1.05)
    _fig(p, (16, -62), n, (-12, 14), None, None, ((-34, 34), (-66, 28)), ((26, 20), (18, 62)), 25, 10.5, "angry", 1, 8)
    return p


def flash(f, v):
    p = _page(27, 1, -2)
    # the lower half with its cut side up, the cut, the upper half
    _goo(p, [(-101, 98), (-98, 78), (-91, 65), (-64, 68), (-42, 77), (-36, 98), (-54, 103), (-82, 103)], (0, 2, 4, 5), WHT, 8)
    p.stroke(at(p, [(-103, 14), (-76, 44), (-28, 55), (30, 30)]), 25, COL, .7, .1, .05, n=80)
    T = lambda *q: at(p, q, -65, 14, -17)
    p.shape(sm(T((-37, 0), (-35, -30), (-24, -54), (-4, -64), (20, -55), (35, -29), (39, 2), (0, 5)), 10, (0, 6)), WHT, 8)
    p.stroke(T((-25, -24), (-20, -40), (-11, -50)), 5.5, INK, .4, .5, n=30)
    for x in (5, 27):
        c = T((x, -23))[0]
        _eye(p, c[0] - p.c[0], c[1] - p.c[1], "wide", 1.1)
    # low over his front knee, the blade still in the cut
    p.stroke(at(p, [(30, 24), (2, 38), (-44, 50)]), 9, WHT, .02, .7, .02, line=INK, lw=5, n=40)
    p.stroke(at(p, [(24, 14), (32, 33)]), 9, INK, .1, .1, n=20)
    _fig(p, (79, -28), (67, -2), (42, 52), ((48, 0), (32, 22)), ((88, 22), (101, 0)), ((24, 84), (-12, 100)), ((80, 54), (84, 98)), 24, 10.5, "angry", 1, 6)
    return p


def charge(f, v):
    p = _page(28, 0, -2)
    # the hose, the button it blows up
    p.stroke(at(p, [(-40, 93), (-24, 96), (-16, 78), (-12, 58), (0, 52), (8, 66), (6, 84), (20, 92)]), 7, WHT, .02, .02, .03, line=INK, lw=5, n=120)
    T = lambda *q: at(p, q, 58, 92)
    p.shape(sm(T((-46, -8), (-38, -18), (0, -22), (38, -18), (45, -8), (43, 5), (32, 10), (0, 13), (-34, 10), (-45, 5)), 9), WHT, 8)
    p.shape(sm(T((-34, -14), (-46, -36), (-49, -70), (-38, -92), (-4, -99), (32, -93), (44, -72), (43, -38), (32, -14), (0, -8)), 9), COL, 8.5)
    p.stroke(T((-43, -76), (-20, -63), (2, -60), (22, -63), (40, -77)), 5.5, WHT, .3, .3, n=50)
    p.stroke(T((-24, -84), (-10, -89), (4, -90)), 7, WHT, .35, .5)
    for a, b, c in (((14, -30), (22, -44), (36, -54)), ((92, -52), (100, -46), (105, -34))):
        p.stroke(at(p, [a, b, c]), 7.5, INK, .3, .5, n=26)
    # the bellows, the slime on it, the fist
    p.poly_ink(at(p, [(-104, 100), (-98, 88), (-105, 77), (-98, 66), (-42, 66), (-35, 77), (-42, 88), (-35, 100)]), WHT, 7)
    p.stroke(at(p, [(-96, 88), (-44, 88)]), 5.5, INK, .1, .1, n=30)
    p.stroke(at(p, [(-102, 77), (-38, 77)]), 5.5, INK, .1, .1, n=30)
    _goo(p, [(-106, 62), (-107, 46), (-96, 30), (-80, 24), (-58, 24), (-40, 32), (-31, 48), (-33, 62), (-54, 67), (-88, 67)], (0, 7), WHT, 7.5)
    fist(p, -62, -28, 1.0, 80, sleeve=INK)
    _eye(p, -64, 48, ">", 1.05)
    _eye(p, -44, 48, "<", 1.05)
    return p


def _fit(g):
    """The finished scene set in the middle of its page, a hair smaller where its line would run over the margin (108 px each way)."""
    def draw(f, v):
        p = g(f, v)
        x0, y0, x1, y1 = p.im.getbbox()
        k = min(1.0, 2 * 108 * SS / max(x1 - x0, y1 - y0))
        im = p.im.crop((x0, y0, x1, y1))
        if k < 1:
            im = im.resize((int((x1 - x0) * k), int((y1 - y0) * k)), Image.LANCZOS)
        p.im = Image.new("RGB", p.im.size, OFF)
        p.im.paste(im, ((p.im.width - im.width) // 2, (p.im.height - im.height) // 2))
        p.d = ImageDraw.Draw(p.im)
        return p
    draw.__name__, draw.__doc__ = g.__name__, g.__doc__
    return draw


_NAMES = (crowd, brace, rare, push, recast, killrun, slow, escape, prompt, steady, splash, snow, coins, three, finisher, frenzy, flash, charge)
BOOK = {g.__name__: (_fit(g), 1, 1, False) for g in _NAMES}
