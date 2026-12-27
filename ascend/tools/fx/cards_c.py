"""Card pictures, part C: when he hits harder (rest .. revenge) and when he is hit less (shell .. hold). Every one is a small
scene; all points are given on the page itself, (0, 0) = its middle, y downward."""
from cardbase import *
from toys_cards import union

_FLAT = [(0, .9), (.5, 1), (1, .94)]


# --- helpers ------------------------------------------------------------------------------------------------

def _sheet(seed):
    """A page with a wide margin round it: a scene may run over the edge here, _fit lays it into the real page."""
    return Page(300, 300, seed, (150, 150), 100)


def _fit(p, seed=1, room=214.0):
    """The scene in the middle of the real page, made smaller only if it would not fit."""
    l, t, r, b = p.im.convert("L").point(lambda c: 255 if c else 0).getbbox()
    k = min(1.0, room * SS / max(r - l, b - t))
    c = p.im.crop((l, t, r, b)).resize((round((r - l) * k), round((b - t) * k)), Image.LANCZOS)
    q = page(seed)
    q.im.paste(c, ((q.im.width - c.width) // 2, (q.im.height - c.height) // 2))
    return q


def _man(p, k, face=None, lw=LW, **pts):
    """man(), but with every joint given where it stands on the page."""
    man(p, 0, 0, k, {n: (x / k, y / k) for n, (x, y) in pts.items()}, face, lw)


def _limb(p, pts, w=8.6, halo=0.0):
    """An arm or a leg laid over something, round at its ends. halo = a white seam round it where it crosses the colour."""
    q = at(p, pts)
    if halo:
        p.stroke(q, w + 2 * halo, WHT, press=_FLAT, n=60)
    p.stroke(q, w, INK, press=_FLAT, n=60)
    for e in (q[0], q[-1]):
        p.blot(e, w * .46, INK, .05, n=30)


def _dots(p, *q, r=4.6):
    for c in at(p, q):
        p.blot(c, r, INK, .1)


def _shut(p, *q, w=8, d=5, lw=5.2):
    """Closed eyes: d > 0 hangs down (calm), d < 0 arches up (pleased)."""
    for x, y in q:
        p.stroke(at(p, [(x - w, y), (x, y + d), (x + w, y - .5)]), lw, INK, .3, .3, n=24)


def _coil(p, way, n, r, w=13.0, light=5.0, r1=None):
    """A steel spring wound along `way` (page points), n turns, r = half its thickness (r1 at its far end): the halves behind
    first, thin and dark, then the ones in front, thick, with a light on them."""
    m = 40 * n + 1
    c = curve(at(p, way), m)
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
    nr = np.c_[-t[:, 1], t[:, 0]]
    L = float(np.hypot(*np.diff(c, axis=0).T).sum())
    R = lambda u: r + ((r1 or r) - r) * u
    P = lambda u, side: c[min(m - 1, int(u * (m - 1)))] + nr[min(m - 1, int(u * (m - 1)))] * side * R(u)
    even = [(0, .94), (.5, 1), (1, .94)]
    for i in range(n):                                  # behind
        a, b = (i + .5) / n, (i + 1) / n
        p.stroke([P(a, .96), P((a + b) / 2, 0), P(b, -.96)], w * .6, INK, press=even, n=30)
    for i in range(n):                                  # in front: each turn a fat bent bar, round at its ends
        a, b = i / n, (i + .5) / n
        k = p.rng.uniform(.96, 1.06)
        bow = t[min(m - 1, int((a + b) / 2 * (m - 1)))] * L / n * .13
        q = [P(a, -k), P(a + (b - a) * .3, -.42) - bow, P(a + (b - a) * .7, .42) - bow, P(b, k)]
        p.stroke(q, w, INK, press=even, n=40)
        for e in (q[0], q[-1]):
            p.blot(e, w * .49, INK, .04, n=30)
        if light:
            p.stroke(curve(q, 40)[2:39:4], light, WHT, .12, .12, .03, n=40)


def _glove(p, x, y, k=1.0, deg=0.0, fill=COL, cuff=WHT, lw=LW, side=1):
    """A boxing glove, the fist up (deg turns it), its wrist at (0, 40 k), about 90 k px high. side = -1: the thumb on the right."""
    T = lambda q: at(p, [(a * side, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-24, 12), (-37, -8), (-37, -32), (-15, -48), (15, -49), (38, -34), (43, -8), (28, 15)]), 10), fill, lw)
    p.shape(sm(T([(-26, 12), (0, 16), (29, 11), (32, 37), (2, 42), (-28, 39)]), 8, (0, 2, 3, 5)), cuff, lw)
    p.shape(sm(T([(-26, 10), (-49, 1), (-54, -16), (-42, -27), (-29, -20), (-19, -8), (-2, -8), (6, 1), (-5, 12)]), 9), fill, lw * .85)
    if fill is not WHT:
        p.stroke(T([(-13, -34), (7, -38), (25, -26), (30, -10)]), 9 * k ** .5, WHT, .3, .55, .05, n=40)
        p.stroke(T([(-44, -12), (-35, -4), (-23, 1)]), 6.5 * k ** .5, WHT, .3, .5, .05, n=24)
    else:
        p.stroke(T([(-10, -36), (8, -39), (24, -29)]), 6 * k ** .5, INK, .3, .55, .05, n=40)


def _knuckles(p, x, y, k=1.0, deg=0.0, fill=WHT, lw=LW, side=1):
    """A bare cartoon fist on a stick arm, its knuckles to the right (deg turns it), about 52 k px across."""
    T = lambda q: at(p, [(a, b * side) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-24, 2), (-23, -13), (-10, -23), (8, -26), (22, -22), (27, -8), (28, 8), (22, 21), (4, 23), (-6, 27), (-18, 19)]), 9), fill, lw)
    for a, b in ((-12, 13), (0, 10), (11, 13)):
        p.stroke(T([(26, a), (b + 4, a + 1), (b - 3, a + 2)]), 5.2 * k ** .5, INK, .1, .5, n=20)
    p.stroke(T([(-12, 6), (-2, 6), (4, 12)]), 5.2 * k ** .5, INK, .3, .5, n=20)


def _dust(p, x, y, k=1.0, side=1, lw=6.5):
    """A lump of dust, thrown off to `side`."""
    o = [(-34, 9), (-14, 1), (-15, -14), (0, -22), (10, -17), (22, -21), (33, -9), (28, 2), (35, 11), (20, 17), (4, 13), (-12, 14)]
    p.shape(sm(at(p, [(a * side, b) for a, b in o], x, y, 0, k), 9, (0,)), WHT, lw)
    p.stroke(at(p, [(a * side, b) for a, b in ((-3, -6), (6, -9), (13, -3))], x, y, 0, k), 5, INK, .3, .6, n=24)


# --- when he hits harder ---------------------------------------------------------------------------------------

def rest(f, v):
    """He yawns and stretches one arm, the other one is a wound up spring with a glove on it."""
    p = _sheet(21)
    _coil(p, [(24, -10), (2, -2), (-30, 14)], 3, 18, 11.5, 4.4, 21)
    _glove(p, -58, 30, .98, -112, side=-1)
    _man(p, 1.45, None, 8, head=(34, -50), neck=(28, -16), hip=(36, 36), el2=(26, -12), ha2=(20, -8), el1=(80, -36), ha1=(86, -98),
         kn1=(62, 62), ft1=(60, 101), kn2=(18, 66), ft2=(8, 101))
    p.shape(sm(at(p, [(31, -48), (40, -56), (50, -49), (50, -34), (40, -27), (31, -35)]), 8), INK, 1)
    _shut(p, (21, -61), (43, -67), w=7, d=-5)
    p.stroke(at(p, [(-96, -28), (-84, -46), (-66, -54)]), 6, INK, .4, .5, n=30)
    return _fit(p)


def fifth(f, v):
    """An open hand, and its little finger wears a big boxing glove."""
    p = _sheet(22)
    w = 25
    X = lambda q: [(x - 6, y + 4) for x, y in q]
    p.shape(sm(at(p, X([(-46, 50), (12, 50), (10, 96), (-20, 99), (-44, 96)])), 8, (0, 1, 2, 4)), WHT, LW)
    union(p, [(X([(-20, 20), (-18, 34), (-17, 48)]), 78, [(0, .94), (.5, 1), (1, .84)]),
              (X([(-40, 4), (-60, -30), (-72, -60)]), w, _FLAT), (X([(-24, -4), (-34, -50), (-36, -90)]), w, _FLAT), (X([(-4, -2), (0, -44), (3, -80)]), w, _FLAT),
              (X([(12, 14), (34, 0), (50, -10)]), w * .9, _FLAT), (X([(-34, 46), (-62, 34), (-84, 8)]), w * 1.08, _FLAT)], WHT, LW)
    p.stroke(at(p, X([(-46, 32), (-22, 36), (-10, 58)])), 6.5, INK, .4, .6, n=30)
    p.stroke(at(p, X([(-38, 8), (-14, 8), (10, 20)])), 6.5, INK, .4, .6, n=30)
    _glove(p, 58, -28, 1.0, 42)
    return _fit(p)


def _plate(p, x, y, k, deg, fill=WHT):
    """One plate from the side: a thick rim, a belly, the ring it stands on."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-43, -7), (0, -9), (43, -7), (46, -1), (22, 7), (18, 11), (-17, 11), (-22, 7), (-46, -1)]), 8), fill, 6.4)


def streak(f, v):
    """He carries a swaying tower of plates on one hand, a cup on top; not one is broken."""
    p = _sheet(23)
    _man(p, 1.08, None, 7.5, head=(-66, 10), neck=(-52, 34), hip=(-48, 68), el1=(-20, 60), ha1=(12, 31), el2=(-80, 54), ha2=(-102, 38),
         kn1=(-14, 78), ft1=(-22, 103), kn2=(-74, 86), ft2=(-88, 103))
    _dots(p, (-60, -2), (-50, 2), r=3.8)
    for x, y, k, d in ((20, 15, 1.0, -3), (31, -5, .94, 5), (43, -25, .98, 10), (50, -46, .9, 2), (45, -66, .94, -10)):
        _plate(p, x, y, k, d)
    c = lambda q: at(p, q, 32, -87, -22)
    p.stroke(c([(17, -8), (32, -9), (30, 5), (13, 7)]), 6, INK, .05, .05, n=40)
    p.shape(sm(c([(-22, -17), (0, -14), (22, -17), (19, 2), (10, 13), (-10, 13), (-19, 2)]), 8, (0, 2)), COL, 6.4)
    p.stroke(at(p, [(98, -82), (105, -64), (102, -44)]), 6, INK, .4, .5, n=30)
    p.stroke(at(p, [(-18, -80), (-24, -64), (-19, -50)]), 6, INK, .4, .5, n=30)
    return _fit(p)


def after(f, v):
    """The big button is down, and a glove on a spring jumps out of its side."""
    p = _sheet(24)
    _coil(p, [(0, 76), (36, 66), (50, 36), (42, -4)], 5, 19, 11, 4.4)
    button(p, -44, 90, 1.05, .95, deg=-3)
    _glove(p, 32, -46, 1.24, -14, side=-1)
    for q in ([(-62, -20), (-52, -2), (-36, 12)], [(-52, -44), (-46, -32), (-38, -22)]):
        p.stroke(at(p, q), 7, INK, .3, .6, n=30)
    return _fit(p)


def long(f, v):
    """He has fought so long that his beard lies on the floor, and his fists are still up."""
    p = _sheet(25)
    _man(p, 1.4, None, 8, head=(-22, -62), neck=(-22, -30), hip=(-28, 38), el1=(22, -4), ha1=(36, -34), el2=(-66, -2), ha2=(-78, -32),
         kn1=(36, 46), ft1=(30, 88), kn2=(-62, 60), ft2=(-74, 101))
    _glove(p, 40, -54, .56, 12, side=-1, lw=6.5)
    _glove(p, -82, -52, .56, -10, lw=6.5)
    o = [(-50, -62), (-52, -34), (-46, 6), (-42, 44), (-30, 82), (0, 100), (44, 103), (82, 97), (103, 66), (80, 76), (52, 78), (20, 70), (-2, 40), (0, 0), (8, -36), (6, -64), (-4, -52), (-22, -48), (-40, -52)]
    p.shape(sm(at(p, o), 9, (0, 8, 15)), WHT, 7)
    p.stroke(at(p, [(-36, -30), (-32, 14), (-22, 60), (8, 86)]), 5.5, INK, .3, .6, n=60)
    p.stroke(at(p, [(-12, -28), (-16, 12), (-8, 52), (26, 85), (64, 90)]), 5.5, INK, .3, .6, n=60)
    p.shape(sm(at(p, [(-21, -53), (-32, -58), (-50, -52), (-58, -42), (-38, -42), (-21, -46), (-4, -42), (16, -42), (8, -53), (-10, -58)]), 8, (3, 7)), WHT, 5)
    _dots(p, (-32, -70), (-12, -71), r=4.2)
    p.stroke(at(p, [(-44, -76), (-34, -83), (-24, -80)]), 6.5, INK, .3, .3, n=20)
    p.stroke(at(p, [(-18, -81), (-8, -84), (2, -76)]), 6.5, INK, .3, .3, n=20)
    return _fit(p)


def combo(f, v):
    """A slime with the print of a fist in its face; the big button comes down on its head."""
    p = _sheet(26)
    o = [(-72, 98), (-72, 66), (-58, 22), (-34, -8), (0, -14), (34, -10), (56, 16), (70, 58), (74, 97), (30, 104), (-30, 103)]
    p.shape(sm(at(p, o), 10, (0, 8)), WHT, LW)
    # the print: a dent, flat, dark along its upper edge only
    for dx, dy, c in ((-4.5, -5, INK), (0, 0, COL)):
        union(p, [([(-34 + dx, 66 + dy), (0 + dx, 66 + dy)], 38, _FLAT)] + [([(x + dx, 58 + dy), (x + dx, y + dy)], 18, _FLAT) for x, y in ((-44, 42), (-25, 38), (-6, 38), (11, 43))], c, 0)
    for x in (-35, -15.5, 3.5):
        p.stroke(at(p, [(x, 32), (x, 46), (x + 1, 58)]), 5, WHT, .1, .4, n=20)
    p.stroke(at(p, [(-54, 70), (-30, 62), (-6, 64), (-2, 74)]), 5, WHT, .2, .4, n=30)
    for x, y in ((28, 32), (50, 36)):
        p.blot(at(p, [(x, y)])[0], 11.5, INK, .08)
        p.blot(at(p, [(x, y)])[0], 7.2, WHT, .08)
        p.blot(at(p, [(x - 1, y - 3)])[0], 3.4, INK, .08)
    p.stroke(at(p, [(22, 66), (30, 60), (38, 67), (47, 61), (55, 67)]), 6, INK, .2, .3, n=40)
    button(p, 6, -20, 1.06, .1, deg=13)
    for q in ([(-84, -8), (-70, -14), (-60, -22)], [(88, 6), (78, 2), (70, 4)], [(-78, -44), (-68, -42), (-60, -40)]):
        p.stroke(at(p, q[::-1]), 7, INK, .3, .6, n=20)
    return _fit(p)


def follow(f, v):
    """The big button is pressed and the hat jumps up out of it on a spring."""
    p = _sheet(27)
    _coil(p, [(-8, 42), (-20, 16), (-8, -12), (22, -44)], 5, 20, 11, 4.4)
    button(p, -6, 90, 1.3, .9)
    hat(p, 26, -42, .98, 18)
    p.stroke(at(p, [(-62, -30), (-70, -48), (-66, -66)]), 6.5, INK, .4, .5, n=30)
    p.stroke(at(p, [(-44, -40), (-50, -52), (-47, -62)]), 5.5, INK, .4, .5, n=30)
    return _fit(p)


def _shard(p, x, y, k, deg, o, sharp, fill=WHT, lw=LW):
    p.shape(sm(at(p, o, x, y, deg, k), 8, sharp), fill, lw)


def fresh(f, v):
    """A slime just out of its egg; the hat already drops on it."""
    p = _sheet(28)
    foe(p, -8, 78, 1.42, eyes="none", lw=LW, kx=.92)
    for x, y in ((-2, 26), (22, 26)):
        p.blot(at(p, [(x, y)])[0], 12.5, INK, .08)
        p.blot(at(p, [(x, y)])[0], 8, WHT, .08)
        p.blot(at(p, [(x + 1, y - 3.4)])[0], 3.6, INK, .08)
    o = [(-70, 48), (-52, 62), (-38, 42), (-20, 60), (-4, 44), (12, 62), (28, 44), (42, 60), (58, 42), (54, 76), (32, 99), (-6, 104), (-44, 98), (-66, 76)]
    p.shape(sm(at(p, o), 8, tuple(range(9))), WHT, LW)
    for x, y, r in ((-36, 80, 8), (-8, 88, 5), (24, 78, 7)):
        p.blot(at(p, [(x, y)])[0], r, COL, .14, .8)
    _shard(p, 84, 88, 1, 12, [(-20, 12), (-22, -6), (-8, -18), (10, -16), (20, -2), (12, 6), (6, -2), (-4, 10), (-10, 2)], tuple(range(4, 9)) + (0,), lw=6.5)
    hat(p, 4, -44, 1.06, -16)
    return _fit(p)


def dodge(f, v):
    """He bends over backwards, the boulder just misses his nose."""
    p = _sheet(29)
    R = lambda q: at(p, q, -44, -80, -12, .9)
    o = [(-54, 2), (-46, -32), (-18, -50), (18, -44), (46, -26), (52, 8), (34, 38), (2, 46), (-34, 36)]
    p.poly_ink(R(o), WHT, 7)
    p.poly(R([(52, 8), (34, 38), (2, 46), (-34, 36), (-10, 26), (18, 22), (34, 4)]), COL)
    p.stroke(R([(-18, -50), (-8, -26), (18, -14), (46, -26)]), 6, INK, .05, .05, n=40)
    p.stroke(R([(-8, -26), (-22, -8)]), 6, INK, .05, .7, n=20)
    for a, b, c in ((-104, 20, 60), (-82, 28, 96), (-58, 22, 56)):
        p.stroke(at(p, [(b, a), (c, a - 3)]), 7.5, INK, .2, .6, n=20)
    # knees far forward, the back hollow, both arms rowing
    _limb(p, [(-26, 18), (-36, 50), (-70, 66)], 9)
    _limb(p, [(30, 44), (58, 66), (34, 103)], 9.4)
    _limb(p, [(30, 44), (16, 26), (-6, 16), (-34, 18)], 12)
    _limb(p, [(30, 44), (86, 54), (76, 103)], 9.4)
    p.blot(at(p, [(-59, 13)])[0], 32.5, INK, .03)
    p.blot(at(p, [(-61, 11)])[0], 24.5, WHT, .03)
    _limb(p, [(-24, 16), (14, -14), (52, -20)], 9)
    _dots(p, (-72, 2), (-57, -2), r=4.6)
    return _fit(p)


def halt(f, v):
    """He brakes with both heels, the floor piles up before them."""
    p = _sheet(30)
    p.shape(sm(at(p, [(34, 101), (46, 76), (60, 54), (72, 62), (82, 46), (94, 66), (103, 88), (105, 101), (74, 104)]), 8, (0, 2, 4, 7)), COL, 7)
    p.stroke(at(p, [(70, 82), (80, 74), (90, 82)]), 6, WHT, .3, .5, n=20)
    p.stroke(at(p, [(84, 28), (90, 20)]), 9, INK, .3, .5, n=16)
    p.stroke(at(p, [(62, 34), (60, 24)]), 8, INK, .3, .5, n=16)
    _man(p, 1.38, None, 8, head=(-50, -54), neck=(-40, -22), hip=(-14, 32), el1=(-2, -34), ha1=(24, -66), el2=(-70, 4), ha2=(-98, -14),
         kn1=(22, 58), ft1=(52, 86), kn2=(4, 68), ft2=(30, 98))
    _dots(p, (-44, -56), (-30, -54), r=4.4)
    p.stroke(at(p, [(-104, 100), (-40, 98), (18, 102)]), 9, INK, .6, .1, .06, .4)
    _dust(p, -62, 72, 1.0, -1)
    return _fit(p)


def revenge(f, v):
    """The lump on his head has a plaster on it, he winds up, and the one who did it tiptoes away."""
    p = _sheet(31)
    # it goes on the tips of its feet, looking back
    _limb(p, [(56, 66), (57, 92), (45, 101)], 8.5)
    _limb(p, [(82, 70), (93, 92), (82, 103)], 8.5)
    foe(p, 70, 77, .84, kx=-1, deg=12, eyes="wide")
    # the lump first: it grows out of the head
    p.shape(sm(at(p, [(-25, -36), (-28, -58), (-29, -78), (-17, -95), (1, -97), (14, -83), (16, -62), (15, -36)]), 9, (0, 7)), WHT, 7)
    _man(p, 1.4, None, 8, head=(-6, -26), neck=(-16, 6), hip=(-26, 48), el1=(12, 30), ha1=(34, 12), el2=(-56, 18), ha2=(-76, -12),
         kn1=(4, 70), ft1=(4, 101), kn2=(-54, 74), ft2=(-72, 101))
    p.shape(sm(at(p, [(-24, -6), (-12, -8), (12, -8), (23, -6), (24, 6), (12, 8), (-12, 8), (-23, 6)], -7, -73, -24, .68), 6), COL, 4.6)
    p.stroke(at(p, [(-6, -36), (4, -31)]), 5.5, INK, .2, .2, n=16)
    p.stroke(at(p, [(21, -38), (12, -31)]), 5.5, INK, .2, .2, n=16)
    _dots(p, (1, -25), (15, -26), r=4.2)
    _knuckles(p, -78, -36, 1.05, -100)
    p.stroke(at(p, [(-102, 0), (-96, 18), (-84, 30)]), 6.5, INK, .4, .5, n=30)
    p.stroke(at(p, [(29, -86), (40, -94)]), 6.5, INK, .2, .6, n=16)
    p.stroke(at(p, [(32, -68), (46, -70)]), 6.5, INK, .2, .6, n=16)
    return _fit(p)


# --- when he is hit less ----------------------------------------------------------------------------------------

def shell(f, v):
    """He wears an egg: the lower half as trousers, the upper half as a cap."""
    p = _sheet(32)
    _man(p, 1.4, None, 8, head=(2, -34), neck=(0, -6), hip=(0, 44), el1=(56, 14), ha1=(84, -20), el2=(-62, 18), ha2=(-88, 42),
         kn1=(22, 84), ft1=(34, 102), kn2=(-20, 84), ft2=(-30, 103))
    o = [(-62, 10), (-44, 28), (-28, 8), (-10, 28), (6, 10), (24, 28), (40, 8), (60, 20), (54, 54), (32, 82), (0, 90), (-34, 82), (-56, 52)]
    p.shape(sm(at(p, o), 8, tuple(range(8))), WHT, LW)
    for x, y, r in ((-34, 50, 9), (2, 66, 7), (30, 48, 10)):
        p.blot(at(p, [(x, y)])[0], r, COL, .16, .8, .4)
    c = [(-38, -48), (-26, -60), (-14, -50), (0, -62), (12, -52), (26, -64), (38, -56), (31, -86), (10, -103), (-14, -100), (-34, -78)]
    p.shape(sm(at(p, c, 0, 0, -5), 8, tuple(range(7))), WHT, LW)
    p.blot(at(p, [(-14, -80)])[0], 7, COL, .16, .8)
    _dots(p, (4, -34), (19, -35), r=4.6)
    return _fit(p)


def _arrow(p, x, y, ang, ln):
    """An arrow that sticks at (x, y); what is seen of it runs off along ang for ln px, feathers at the end."""
    d = math.degrees(ang)
    T = lambda q: at(p, q, x, y, d)
    p.stroke(T([(0, 0), (ln * .5, 1), (ln, 0)]), 6.5, INK, .05, .05, n=30)
    p.shape(sm(T([(ln - 20, 0), (ln - 10, -11), (ln + 8, -12), (ln + 2, 0), (ln + 8, 11), (ln - 10, 11)]), 6, (0, 2, 3, 4)), COL, 5)
    return _fit(p)


def shots(f, v):
    """Behind the lid of a pot: four arrows stick in it."""
    p = _sheet(33)
    _man(p, 1.38, None, 8, head=(-42, -54), neck=(-52, -20), hip=(-58, 38), el1=(-34, 14), ha1=(-4, 10), el2=(-84, 12), ha2=(-60, 32),
         kn1=(-28, 64), ft1=(-26, 101), kn2=(-78, 70), ft2=(-94, 101))
    _dots(p, (-36, -64), (-22, -63), r=4.6)
    for x, y, a, l in ((10, -34, -.86, 76), (28, -20, -.4, 72), (28, 50, .36, 66), (8, 66, .74, 58)):
        _arrow(p, x, y, a, l)
    # the lid from the side: a rim, a belly, a knob
    p.stroke(at(p, [(40, 16), (56, 16)]), 13, INK, .05, .05, n=16)
    p.shape(sm(at(p, [(56, 0), (70, -4), (81, 6), (80, 24), (68, 34), (55, 30), (52, 15)]), 8), WHT, 7)
    p.shape(sm(at(p, [(-14, -56), (14, -44), (38, -16), (44, 16), (34, 50), (12, 74), (-8, 84)]), 9, (0, 6)), WHT, 8)
    p.shape(sm(at(p, [(-22, -62), (-8, -64), (-3, -16), (-1, 36), (0, 88), (-14, 91), (-18, 36), (-20, -16)]), 9, (0, 1, 4, 5)), WHT, 7)
    p.stroke(at(p, [(13, -26), (25, -4), (28, 18)]), 6, INK, .4, .5, n=30)
    return _fit(p)


def heavy(f, v):
    """A fat pillow over his head, an anvil sinks into it."""
    p = _sheet(34)
    _man(p, 1.22, None, 8, head=(-2, 32), neck=(-2, 62), hip=(-4, 82), el1=(50, 52), ha1=(58, 4), el2=(-56, 52), ha2=(-62, 4),
         kn1=(34, 80), ft1=(28, 103), kn2=(-42, 82), ft2=(-38, 103))
    _shut(p, (-10, 31), (8, 31), w=6, d=4)
    back = [(-110, -64), (-80, -66), (-30, -52), (10, -50), (50, -58), (84, -70), (110, -62), (102, -32), (106, 0), (78, 0), (40, 5), (-10, 8), (-60, 6), (-84, 2), (-109, 5), (-104, -30)]
    p.shape(sm(at(p, back), 9, (0, 6, 8, 14)), WHT, LW)
    a = [(-66, -34), (-34, -40), (44, -40), (46, -18), (20, -10), (16, 6), (34, 16), (36, 34), (-28, 34), (-26, 16), (-8, 6), (-12, -8), (-38, -16)]
    p.shape(sm(at(p, a, 6, -62, 6, .98), 7, (0, 2, 3, 7, 8)), COL, LW)
    p.stroke(at(p, [(-26, -31), (6, -31), (32, -31)], 6, -62, 6, .98), 7, WHT, .3, .5, n=30)
    front = [(-100, -56), (-66, -56), (-42, -36), (-4, -28), (34, -34), (60, -56), (100, -54), (97, -32), (98, -6), (78, -6), (40, -1), (-10, 2), (-60, 0), (-84, -4), (-100, -2), (-98, -30)]
    p.poly(sm(at(p, front), 9), WHT)
    p.stroke(at(p, [(-68, -52), (-52, -44), (-36, -32), (-4, -26), (32, -32), (50, -44), (64, -54)]), 7, INK, .3, .3, n=70)
    for q in ([(-98, -52), (-82, -36)], [(98, -50), (82, -36)], [(-97, -6), (-82, -18)], [(95, -10), (80, -20)]):
        p.stroke(at(p, q), 5.5, INK, .1, .6, n=16)
    return _fit(p)


def cover(f, v):
    """The dome of the big button is his turtle shell."""
    p = _sheet(35)
    for q in ([(-62, 52), (-80, 78), (-70, 103)], [(-36, 52), (-44, 80), (-30, 103)], [(4, 50), (14, 80), (0, 103)]):
        _limb(p, q, 10)
    _limb(p, [(84, 30), (104, 68), (96, 102)], 10)
    p.blot(at(p, [(54, 57)])[0], 38, INK, .03)
    p.blot(at(p, [(53, 56)])[0], 30, WHT, .03)
    _dots(p, (50, 62), (70, 60), r=5.2)
    button(p, -8, 34, 1.62, 0, deg=-10)
    # a stone that bounces off it
    p.shape(sm(at(p, [(-13, 5), (-11, -8), (2, -13), (13, -5), (12, 8), (-2, 12)], 60, -96), 8, (1, 4)), WHT, 6.5)
    p.stroke(at(p, [(24, -82), (30, -100)]), 7, INK, .2, .5, n=16)
    p.stroke(at(p, [(42, -70), (54, -74)]), 7, INK, .2, .5, n=16)
    return _fit(p)


def hold(f, v):
    """He hugs the big button and keeps the slime off it with his foot."""
    p = _sheet(36)
    o = [(36, 100), (36, 78), (54, 66), (50, 44), (62, 24), (80, 20), (96, 34), (106, 66), (110, 99), (76, 105), (50, 104)]
    p.shape(sm(at(p, o), 9, (0, 8)), WHT, LW)
    p.stroke(at(p, [(94, 72), (90, 52), (81, 38)]), 5.5, INK, .4, .5, n=30)
    for q in ([(56, 72), (66, 78), (56, 85)], [(90, 70), (80, 77), (90, 84)]):
        p.stroke(at(p, q), 5.5, INK, .1, .1, n=24)
    _man(p, 1.36, None, 8, head=(-14, -64), neck=(-16, -34), hip=(-10, 38), el1=(-16, -30), ha1=(-16, -26), el2=(-16, -30), ha2=(-16, -26),
         kn1=(22, 58), ft1=(50, 56), kn2=(-30, 70), ft2=(-28, 102))
    _shut(p, (-24, -64), (-3, -66), w=6.5)
    button(p, -26, 34, 1.16, 0, deg=-7)
    # both arms come round from behind and close on the front of it
    for a, b in (((-69, 6), (-36, 6)), ((17, -5), (-13, -7))):
        p.stroke(at(p, [a, b]), 17, WHT, press=[(0, 1), (1, 1)], n=30)
        p.blot(at(p, [b])[0], 8.4, WHT, .04)
    _limb(p, [(-70, -30), (-102, -10), (-88, 7), (-37, 6)], 9)
    _limb(p, [(18, -36), (50, -24), (40, -4), (-12, -7)], 9)
    return _fit(p)


BOOK = {n: (g, 1, 1, False) for n, g in (
    ("rest", rest), ("fifth", fifth), ("streak", streak), ("after", after), ("long", long), ("combo", combo), ("follow", follow), ("fresh", fresh),
    ("dodge", dodge), ("halt", halt), ("revenge", revenge), ("shell", shell), ("shots", shots), ("heavy", heavy), ("cover", cover), ("hold", hold))}
