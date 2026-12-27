"""메딕: a cap, a syringe as long as he is, and round bottles full of something blue. He mends himself; what is in the bottles is
for the others."""
from kitbase import *
from cards_b import _within as within, _page as wide, _fit as fitted
from cards_c import _man as joints
from toys_cards import union


# --- his things ---------------------------------------------------------------------------------------------------------

def cap(p, x, y, k=1.0, deg=0.0, m=1, lw=LW):
    """His cap on the head of a man k tall, the middle of the head at (x, y); it sits a little to the back."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-21, -11), (-26, -24), (-18, -38), (0, -43), (20, -38), (28, -24), (22, -8), (11, -14), (0, -16), (-11, -15)]), 9, (0, 6)), WHT, lw)
    o = [(-4, -11), (4, -11), (4, -4), (11, -4), (11, 4), (4, 4), (4, 11), (-4, 11), (-4, 4), (-11, 4), (-11, -4), (-4, -4)]
    p.poly([(a + p.rng.uniform(-.5, .5), b) for a, b in T([(c * .84 - d * .08 + 2, d * .84 + c * .08 - 29) for c, d in o])], COL)


def syringe(p, x, y, k=1.0, deg=0.0, full=.6, lw=LW, needle=34):
    """His syringe, the middle of its barrel at (x, y), the needle to the right (deg turns it); full = how much is still in it."""
    T = lambda q: at(p, q, x, y, deg, k)
    a = 26 - 54 * full                                  # where the plunger stands
    p.stroke(T([(30, 0), (44 + needle * .5, 0), (44 + needle, 0)]), 6.0 * k ** .4, INK, press=[(0, 1), (.4, .8), (1, .35)], n=40)
    p.stroke(T([(a, 0), (-44 - (a + 28) * .9, 0)]), 6.5 * k ** .6, INK, .02, .02, n=30)
    p.stroke(T([(-44 - (a + 28) * .9, -13), (-44 - (a + 28) * .9, 13)]), 9 * k ** .6, INK, .1, .1, n=30)
    p.shape(sm(T([(28, -8), (42, -5), (42, 5), (28, 8)]), 6, (0, 1, 2, 3)), INK, 2)
    p.shape(sm(T([(-30, -14), (24, -15), (32, -8), (32, 8), (24, 15), (-30, 14)]), 8, (0, 5)), WHT, lw)
    p.poly(sm(T([(a, -13.5), (23, -14), (31, -7), (31, 7), (23, 14), (a, 13.5)]), 8, (0, 5)), COL)
    p.stroke(T([(a, -14), (a, 14)]), 8 * k ** .6, INK, .05, .05, n=20)
    p.stroke(T([(a + 9, -8), (18, -8)]), 5 * k ** .5, WHT, .3, .5, n=24)
    p.stroke(T([(-31, -22), (-31, 22)]), 9 * k ** .6, INK, .1, .1, n=30)


FLASK = [(-10, -64), (-10, -40), (-25, -29), (-37, -7), (-36, 16), (-22, 34), (0, 39), (22, 34), (36, 16), (37, -7), (25, -29), (10, -40), (10, -64)]


def bottle(p, x, y, k=1.0, deg=0.0, level=4, slosh=0.0, lw=LW, inside=None, cork=True):
    """A round bottle, the middle of its belly at (x, y), 74 k px wide, its cork at the top (deg turns it). The medicine in it stands
    `level` under the middle of the belly and swings by `slosh` degrees; inside() draws what swims in it."""
    T = lambda q: at(p, q, x, y, deg, k)
    o = sm(T(FLASK), 9, (0, 12))
    p.shape(o, WHT, lw)

    def fill():
        L = [(-80, 90), (-80, 2), (-40, -4), (-14, 4), (12, 4), (38, -4), (80, 2), (80, 90)]
        p.poly(sm(at(p, L, x, y + level * k, slosh, k), 8, (0, 1, 6, 7)), COL)
        if inside:
            inside()
    within(p, o, fill)
    p.stroke(T([(-26, 8), (-23, -10), (-14, -22)]), 7 * k ** .5, WHT, .3, .5, n=30)
    p.stroke(T([(23, 20), (13, 28)]), 6 * k ** .5, WHT, .3, .5, n=20)
    if cork:
        p.shape(sm(T([(-13, -58), (13, -58), (15, -76), (-15, -76)]), 6, (0, 1, 2, 3)), INK, lw * .6)


def splash(p, x, y, r, arms, lw=LW, heart=.5, drops=()):
    """A splash of medicine: thick arms run out of a wet middle, webbed where they part, a fat drop at the end of each; single drops
    have come off. arms = [(degrees, how far, how thick), ...] in turn; drops = [(degrees, how far, radius), ...]"""
    o = []
    for i, (a, l, w) in enumerate(arms):
        b = arms[(i + 1) % len(arms)][0] + (360 if i == len(arms) - 1 else 0)
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        for u, v in ((l * .74, -w * .34), (l * .92, -w * .5), (l, 0), (l * .92, w * .5), (l * .74, w * .34)):
            o.append((x + c * u - s * v, y + s * u + c * v))
        g = math.radians((a + b) / 2)
        o.append((x + math.cos(g) * r * heart, y + math.sin(g) * r * heart))
    p.shape(sm(at(p, o), 8), COL, lw)
    for a, l, w in drops:
        q = pt(p, x + math.cos(math.radians(a)) * l, y + math.sin(math.radians(a)) * l)
        p.blot((q[0] + lw * .2, q[1] + lw * .3), w + lw * .85, INK, .05)
        p.blot(q, w, COL, .06)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_bottle(f, v):
    """약병 던지기: a bottle on its way, blue air behind it."""
    p = page(701)
    p.stroke(at(p, [(-92, -10), (-74, 34), (-34, 48), (8, 24)]), 96, COL, press=[(0, .04), (.3, .42), (.75, 1), (1, .95)], line=INK, lw=7, dry=.35, n=110)
    bottle(p, 13, 11, 1.3, 32, 0, -20, 8.5)
    return p


def ic_bottle_awake(f, v):
    """Three at once."""
    p = page(702)
    for x, y, m in ((-46, -2, -14), (46, -2, 14), (0, -18, 0)):
        p.stroke(at(p, [(m * .3, 98), (m + x * .35, 60), (x * .92, y + 12)]), 62, COL, press=[(0, .12), (.5, .7), (1, 1)], line=INK, lw=6.5, dry=.3, n=80)
    bottle(p, -47, 5, .9, -26, 2, 16, 8)
    bottle(p, 47, 5, .9, 26, 2, -16, 8)
    bottle(p, 0, -8, 1.08, 2, 2, 7, 8.5)
    return p


def ic_sub(f, v):
    """Handed down: the bottle as it bursts."""
    p = page(703)
    splash(p, 0, 4, 90, [(-22, 90, 30), (20, 76, 20), (50, 90, 32), (92, 72, 24), (132, 90, 30), (168, 74, 18), (204, 94, 32), (250, 80, 22)], 8.5, .62, ((-46, 88, 6), (74, 86, 5)))
    p.poly_ink(at(p, [(-40, -10), (-24, 0), (-12, -20), (4, 2), (20, -18), (40, -8), (38, 18), (21, 37), (-2, 41), (-25, 35), (-39, 16)], -6, 30, -14, 1.1), WHT, 8)
    p.poly(at(p, [(-35, 10), (-10, 5), (12, 11), (37, 7), (33, 20), (18, 33), (-2, 37), (-23, 31), (-34, 16)], -6, 30, -14, 1.1), COL)
    T = lambda q: at(p, q, 16, -48, 34, 1.22)
    p.poly_ink(T([(-12, -16), (12, -16), (13, 4), (21, 16), (6, 11), (0, 24), (-9, 9), (-19, 15), (-13, 0)]), WHT, 7.5)
    p.shape(sm(T([(-14, -14), (14, -14), (16, -32), (-16, -32)]), 6, (0, 1, 2, 3)), INK, 4)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def wrap(p, pts, w, step=13.0, blue=(1,), lean=5, lw=6.5):
    """A limb in bandages: turn over turn across it; blue = which of three turns are blue ones."""
    c = curve(at(p, pts), 80)
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
    nr = np.c_[-t[:, 1], t[:, 0]] * w / 2
    e = [c[0] - t[0] * w * .16, c[-1] + t[-1] * w * .16]    # its ends are a little round
    o = np.vstack([c + nr, e[1][None], (c - nr)[::-1], e[0][None]])
    p.shape(o, WHT, lw)
    n = max(2, int(np.hypot(*np.diff(c, axis=0).T).sum() / step))
    cut = []
    for i in range(1, n):
        a, b = max(0, int(79 * i / n) - lean), min(79, int(79 * i / n) + lean)
        cut.append((c[a] + nr[a] * 1.1, c[b] - nr[b] * 1.1))

    def turns():
        for i in range(len(cut) - 1):
            if i % 3 in blue:
                p.poly([cut[i][0], cut[i][1], cut[i + 1][1], cut[i + 1][0]], COL)
        for a, b in cut:
            p.stroke([a, b], 4.6, INK, .02, .02, n=16)
    within(p, o, turns)


def more(f, v):
    """꼼꼼한 치료: he has bandaged himself down to the toes, and there is still some on the roll."""
    p = wide(711)
    wrap(p, [(-10, 38), (-20, 66), (-24, 98)], 28)
    wrap(p, [(14, 38), (24, 66), (28, 98)], 28)
    wrap(p, [(-18, -10), (-50, 10), (-84, 0)], 22)
    p.stroke(at(p, [(86, -30), (74, 26), (52, 56), (20, 62), (-20, 54)]), 15, WHT, press=[(0, 1), (1, 1)], line=INK, lw=6, n=70)
    wrap(p, [(2, -22), (2, 10), (2, 42)], 52, 15, (1,), 7)
    wrap(p, [(22, -8), (54, 0), (78, -28)], 22)
    p.shape(sm(at(p, [(-24, -17), (0, -21), (24, -17), (24, 17), (0, 21), (-24, 17)], 92, -40, 18), 8, (0, 2, 3, 5)), COL, 7)     # the roll
    c = pt(p, 118, -31)
    p.blot((c[0] + 1, c[1] + 2), 20, INK, .05, 1.0)
    p.blot(c, 13, WHT, .05)
    p.stroke(at(p, ring_pts((118, -31), 6, 0, 300)), 4.5, INK, .1, .3, n=30)
    o = sm(at(p, [(-40, 0), (-37, -24), (-20, -40), (4, -43), (28, -37), (42, -18), (43, 6), (32, 28), (10, 38), (-16, 36), (-34, 22)], 2, -60), 9)
    p.shape(o, WHT, 8)

    def turns():
        for a, b, c, w in (((-50, -84), (0, -78), (52, -92), 0), ((-50, -44), (0, -36), (54, -46), 18), ((-50, -26), (0, -20), (54, -34), 0)):
            if w:
                p.stroke(at(p, [a, b, c]), w, COL, press=[(0, 1), (1, 1)], n=40)
                p.stroke(at(p, [(a[0], a[1] - w * .5), (b[0], b[1] - w * .5), (c[0], c[1] - w * .5)]), 5, INK, .02, .02, n=40)
            p.stroke(at(p, [(a[0], a[1] + w * .5), (b[0], b[1] + w * .5), (c[0], c[1] + w * .5)]), 5, INK, .02, .02, n=40)
    within(p, o, turns)
    for x in (2, 26):
        p.stroke(at(p, [(x - 8, -60), (x, -68), (x + 8, -61)]), 6.5, INK, .3, .3, n=24)
    cap(p, 4, -62, 1.75, 6)
    return p


def fast(f, v):
    """빠른 치료: one jab into the seat, and he is up and well before he knows it."""
    p = wide(712)
    syringe(p, -46, 60, 1.9, -38, .8, 9)
    joints(p, 1.4, None, head=(52, -66), neck=(44, -38), hip=(24, 0), el1=(76, -32), ha1=(104, -58), el2=(14, -50), ha2=(-10, -80), kn1=(62, 10), ft1=(86, 44), kn2=(54, 30), ft2=(44, 66))
    head(p, 52, -66, 28, None)
    for x, y in ((48, -72), (66, -71)):
        p.blot(pt(p, x, y), 4.6, INK, .08, 1.3)
    p.blot(pt(p, 58, -54), 6, INK, .1, 1.3)
    cap(p, 66, -84, 1.35, 22)
    hit(p, 0, -8, 200, 18, 8)
    hit(p, 14, 40, 70, 16, 8)
    return p


def shove(f, v):
    """치료하고 밀치기: well again he has to stretch himself, and nobody keeps his place beside him."""
    p = wide(713)
    pow_(p, 2, -14, 112, 12, COL, .6, 7.5, rot=.12, heart=None)
    foe(p, -86, 96, 1.12, deg=-30, kx=-1, eyes="wide", lw=8)
    foe(p, 82, 92, 1.12, deg=30, eyes="wide", lw=8)
    joints(p, 1.45, None, head=(0, -50), neck=(0, -20), hip=(0, 40), el1=(36, -14), ha1=(74, 26), el2=(-34, -16), ha2=(-72, 28), kn1=(18, 68), ft1=(24, 104), kn2=(-18, 68), ft2=(-24, 104))
    for x in (-10, 12):
        p.stroke(at(p, [(x - 8, -52), (x, -57), (x + 8, -52)]), 6, INK, .3, .3, n=24)
    p.blot(pt(p, 1, -37), 7.5, INK, .08, 1.15)
    cap(p, 0, -50, 1.5, -5)
    return p


def hurry(f, v):
    """급한 손: he cannot wait for the first one to work: here comes the next."""
    p = wide(714)
    for x, y, d, k in ((-96, 46, 12, .78), (-78, -20, 46, .8), (-28, -58, 80, .8), (86, 60, 174, .8)):
        syringe(p, x, y, k, d, .7, 6.5, 24)
    foe(p, -10, 98, 1.62, eyes="none", lw=8.5)
    eye(p, -14, 50, 13, "squint", 1)
    eye(p, 26, 50, 13, "squint", -1)
    form(p, [(-4, 76), (8, 70), (20, 77), (8, 82)], INK, 3)
    syringe(p, 60, -46, 1.3, 134, .85, 8)
    fist(p, 90, -78, .86, 134)
    return p


def spread(f, v):
    """옮는 독: the one that is through leans on its neighbour, and that one turns blue already."""
    p = wide(715)
    o = sm(at(p, [(-37, 0), (-35, -22), (-26, -52), (-9, -69), (9, -69), (24, -53), (34, -24), (38, 0), (16, 5), (-14, 4)], 62, 98, 10, 1.75), 10, (0, 7))
    p.shape(o, WHT, 8.5)
    within(p, o, lambda: p.poly(sm(at(p, [(-60, -140), (58, -140), (50, -40), (66, -18), (50, 2), (72, 22), (54, 48), (66, 66), (40, 120), (-60, 120)]), 8), COL))
    eye(p, 78, 6, 13, "wide", -.9, .2)
    eye(p, 108, 10, 14, "wide", -.9, .2)
    ln(p, [(84, 44), (96, 38), (108, 47)], 7)
    foe(p, -44, 96, 1.65, COL, "none", 17, lw=8.5)
    for x, y in ((-26, 34), (6, 42)):
        eye(p, x, y, 9, "out")
    form(p, [(-24, 58), (-12, 56), (2, 62), (-4, 80), (-16, 80)], WHT, 5)
    return p


def last(f, v):
    """오래가는 독: it has been on the drip for so long that it has grown a beard."""
    p = wide(716)
    p.stroke(at(p, [(84, 98), (82, 0), (84, -104)]), 9, INK, .05, .05, n=60)
    p.stroke(at(p, [(84, -102), (66, -112), (50, -98)]), 8, INK, .05, .05, n=30)
    p.stroke(at(p, [(58, 100), (84, 92), (110, 100)]), 9, INK, .1, .1, n=30)
    form(p, [(26, -88), (72, -90), (80, -62), (76, -18), (52, -6), (26, -18), (20, -60)], COL, 8)
    p.stroke(at(p, [(34, -70), (32, -44), (36, -26)]), 8, WHT, .3, .5, n=30)
    p.stroke(at(p, [(52, -2), (56, 34), (34, 52), (8, 40)]), 7, INK, .02, .02, n=60)
    foe(p, -34, 98, 1.7, COL, "none", lw=8.5)
    p.shape(sm(at(p, [(-44, 40), (-8, 36), (26, 42), (34, 62), (24, 82), (34, 98), (62, 104), (92, 100), (112, 108), (122, 122), (96, 118), (62, 126), (22, 124), (-8, 110), (-30, 88), (-46, 62)]), 9, (9,)), WHT, 7)
    for q in ([(-26, 60), (-16, 84), (6, 104), (34, 112)], [(6, 60), (8, 80), (20, 98), (46, 108)]):
        ln(p, q, 5.5)
    p.shape(sm(at(p, [(-8, 38), (-24, 32), (-42, 38), (-56, 54), (-34, 56), (-10, 50), (14, 56), (38, 52), (24, 36), (6, 32)]), 8), WHT, 6.5)
    for x in (-24, 8):
        p.stroke(at(p, [(x - 11, 24), (x + 9, 26)]), 7, INK, .2, .2, n=20)
        p.shape(sm(at(p, [(-14, 3), (-10, -7), (4, -9), (14, -1), (2, 2)], x, 12), 8), WHT, 5)
    return p


def taint(f, v):
    """독 탄 약병: it boils over, and whoever is in it floats with his belly up."""
    p = wide(717)

    def swim():
        foe(p, 6, 86, 1.25, eyes="none", deg=-8, lw=8)
        eye(p, 4, 46, 8, "out")
        eye(p, 28, 43, 8, "out")
        ln(p, [(6, 66), (18, 61), (30, 65)], 6.5)
    bottle(p, 0, 40, 1.75, 4, -18, 5, 9, swim, False)
    form(p, [(-24, -62), (-34, -74), (-28, -92), (-10, -92), (0, -106), (18, -104), (24, -90), (38, -84), (40, -68), (30, -58), (32, -34), (24, -26), (16, -36), (14, -54), (-8, -56)], COL, 7.5)
    ln(p, [(-20, -78), (-12, -84), (-4, -80)], 6, WHT)
    for x, y, r in ((52, -92, 8), (-44, -98, 6), (36, -120, 5)):
        c = pt(p, x, y)
        p.blot((c[0] + 1, c[1] + 2), r + 6, INK, .06)
        p.blot(c, r, COL, .06)
    return p


def weak(f, v):
    """힘 빠지는 약: the bottle runs out over its head, and its strong arms are noodles."""
    p = wide(718)
    bottle(p, 6, -78, 1.0, 172, 16, 4, 8)
    for s, q in ((-1, [(-34, 40), (-62, 8), (-84, 22), (-74, 48), (-88, 62)]), (1, [(38, 38), (68, 12), (88, 30), (78, 50), (94, 64)])):
        union(p, [(q, 14, [(0, 1), (1, 1)])], WHT, 6.5)
        glove(p, q[-1][0] + s * 8, 92, .72, 180 - s * 16, side=s)
    foe(p, 0, 98, 1.6, eyes="none", lw=8.5)
    form(p, [(-34, 16), (-28, -8), (-8, -18), (18, -18), (36, -4), (44, 18), (38, 36), (30, 20), (20, 14), (12, 40), (2, 44), (-4, 18), (-14, 14), (-22, 30), (-32, 30)], COL, 7)
    for x in (-8, 26):
        p.stroke(at(p, [(x - 10, 56), (x + 8, 58)]), 7, INK, .2, .2, n=20)
        p.blot(pt(p, x, 62), 4.5, INK, .1)
    ln(p, [(-10, 84), (0, 78), (10, 84), (20, 78), (30, 84)], 7)
    return p


def care(f, v):
    """응급 치료 (handed down): to bed with him, a bag of ice on his head and a thermometer in his mouth."""
    p = wide(721)
    form(p, [(-98, 44), (-104, 4), (-92, -40), (-50, -34), (0, -42), (50, -34), (94, -40), (104, 2), (98, 44), (0, 50)], WHT, 8)
    ln(p, [(-86, -22), (-76, -12), (-70, 2)], 6)
    ln(p, [(86, -22), (78, -12), (72, 2)], 6)
    head(p, 0, 0, 52, None)
    for x in (-10, 24):
        p.stroke(at(p, [(x - 10, 4), (x, 10), (x + 10, 4)]), 7.5, INK, .25, .25, n=30)
    form(p, [(-50, -22), (-46, -50), (-24, -66), (-14, -80), (16, -80), (24, -66), (46, -52), (56, -24), (40, -14), (0, -20), (-36, -12)], COL, 8)
    form(p, [(-18, -80), (-26, -98), (-6, -92), (6, -102), (16, -92), (32, -98), (20, -78)], COL, 7)
    p.stroke(at(p, [(-16, -78), (2, -74), (20, -78)]), 8, INK, .1, .1, n=30)
    ln(p, [(-32, -36), (-24, -50), (-12, -56)], 7.5, WHT)
    p.shape(sm(at(p, [(-14, -5), (52, -6), (58, 0), (52, 6), (-14, 5)], 22, 29, -14), 7, (0, 4)), WHT, 6)
    ln(p, [(26, 28), (54, 21)], 6, COL)
    form(p, [(-112, 98), (-116, 66), (-98, 48), (-40, 42), (0, 46), (44, 41), (98, 48), (116, 66), (112, 98), (0, 101)], COL, 8.5)
    return p


def poison(f, v):
    """독 묻히기 (handed down): put on with a broad brush, right across the face."""
    p = wide(722)
    p.c = (128, 134)
    foe(p, -38, 98, 1.95, eyes="none", lw=8.5)
    eye(p, -46, 0, 13, "squint", 1)
    eye(p, -8, -2, 13, "squint", -1)
    runs = ((-72, 60, 36), (-24, 64, 26))
    for x, y, l in runs:
        union(p, [([(x, y), (x + 1, y + l * .6), (x, y + l)], 13, [(0, 1.3), (.5, .8), (1, 1.15)])], COL, 5.5)
    p.stroke(at(p, [(-112, 68), (-70, 44), (-10, 48), (46, 40)]), 50, COL, press=[(0, .25), (.2, .8), (.6, 1), (1, .9)], line=INK, lw=6.5, dry=.3, n=100)
    for x, y, l in runs:                                # where it runs down no line closes the stroke
        p.stroke(at(p, [(x, y - 6), (x + .5, y + l * .5)]), 14, COL, press=[(0, 1.2), (1, .8)], rough=.02, n=20)
    T = lambda q: at(p, q, 40, 58, 40)
    p.shape(sm(T([(-9, -60), (9, -60), (7, -140), (0, -146), (-7, -140)]), 7, (0, 1)), INK, 4)
    p.shape(sm(T([(-24, -36), (24, -36), (26, -12), (12, 4), (4, -2), (-6, 8), (-14, 0), (-28, 0)]), 8, (0, 1)), COL, 7.5)
    ln(p, [(48, 30), (44, 42)], 6, WHT)
    p.shape(sm(T([(-26, -36), (26, -36), (17, -64), (-17, -64)]), 7, (0, 1, 2, 3)), WHT, 7.5)
    fist(p, 108, -24, .8, 220, sleeve=WHT, mirror=True)
    return p


def throw(f, v):
    """약병 던지기 (handed down): he winds up like a pitcher, and the bottle is bigger than he is."""
    p = wide(723)
    bottle(p, -34, -42, 1.42, -60, 0, 20, 8.5)
    foe(p, -58, 102, .8, eyes="wide", look=(-4, -6))
    joints(p, 1.35, None, head=(60, -46), neck=(46, -18), hip=(30, 34), el1=(82, -22), ha1=(114, -36), el2=(18, -22), ha2=(-8, -10), kn1=(72, 24), ft1=(90, 58), kn2=(18, 68), ft2=(6, 98))
    head(p, 60, -46, 27, "angry", 5)
    return p


TINT = (10, 147, 201)
BOOK = {
    "ic_medic_bottle": flat(ic_bottle),
    "ic_medic_bottle_awake": flat(ic_bottle_awake),
    "ic_sub_medic_bottle": flat(ic_sub),
    "t_more": flat(fitted(more)),
    "t_fast": flat(fitted(fast)),
    "t_shove": flat(fitted(shove)),
    "t_hurry": flat(fitted(hurry)),
    "t_spread": flat(fitted(spread)),
    "t_last": flat(fitted(last)),
    "t_taint": flat(fitted(taint)),
    "t_weak": flat(fitted(weak)),
    "l_care": flat(fitted(care)),
    "l_poison": flat(fitted(poison)),
    "l_bottle": flat(fitted(throw)),
}
