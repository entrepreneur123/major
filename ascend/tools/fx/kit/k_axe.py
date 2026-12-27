"""집행자: his things are a hood that shows only his face and one axe that is too big for him. What the axe meets gives way: the
floor flies up in pieces, the slimes fall over like trees."""
from kitbase import *
from cards_b import _page as wide, _fit as fitted
from cards_c import _man as joints


# --- his things ---------------------------------------------------------------------------------------------------------

def axe(p, x, y, k=1.0, deg=0.0, ln=100, two=False, fill=WHT, edge=COL, lw=LW, m=1, w=11.0, broad=1.0):
    """His axe, the eye of its head at (x, y). deg = 0: the handle hangs down (ln long), the edge looks to the right (m = -1: to the
    left); deg = 90: the edge looks down, the handle goes to the left. edge = the colour of what is ground of it (None: only a line);
    broad = how much longer that edge is than it should be. Gives back where a hand holds it: grip(way down the handle)."""
    T = lambda q, s=1: at(p, [(a * m * s, b if abs(b) < 25 else b * broad) for a, b in q], x, y, deg, k)
    p.stroke(at(p, [(0, -21), (1.5, ln * .5 / k), (0, ln / k)], x, y, deg, k), w, INK, press=[(0, .95), (.4, .9), (1, 1.1)], rough=.03)
    for q in ((0, -21), (0, ln / k)):
        p.blot(at(p, [q], x, y, deg, k)[0], w * .52, INK, .05, n=30)
    for s in ((-1, 1) if two else (1,)):
        o = [(-9, -15), (10, -15), (27, -21), (45, -40), (56, -16), (58, 10), (49, 42), (28, 21), (10, 15), (-9, 15)]
        p.shape(sm(T(o, s), 10, (0, 1, 3, 6, 8, 9)), fill, lw)
        if edge is not None:
            p.poly(sm(T([(45, -40), (56, -16), (58, 10), (49, 42), (43, 31), (47, 9), (46, -12), (39, -31)], s), 10, (0, 3, 4, 7)), edge)
        else:
            p.stroke(T([(38, -26), (45, -8), (46, 10), (41, 28)], s), 4.6 * k ** .5, INK, .3, .3, n=40)
    if two:
        p.shape(sm(T([(-10, -15), (10, -15), (10, 15), (-10, 15)]), 8, (0, 1, 2, 3)), fill, 0, None)
    p.stroke(T([(0, -21), (0, -9), (0, 2)]), w * .8, INK, .1, .7, n=24)
    r = math.radians(deg)
    return lambda d: (x - math.sin(r) * d, y + math.cos(r) * d)


def hood(p, x, y, k=1.0, deg=0.0, face="angry", m=1, lw=LW, tail=0.0):
    """His head in the hood (over the head of a man k tall), the middle of the head at (x, y), looking to the right (m = -1: to the
    left); the tip of the hood hangs back, tail = how much further it flies out behind him."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    t = tail
    p.shape(sm(T([(22, -14), (26, 1), (20, 15), (6, 21), (-9, 17), (-14, 0), (-7, -16), (8, -21)]), 10), WHT, lw)
    p.shape(sm(T([(28, -10), (28, -24), (15, -38), (-6, -43), (-26, -44 + t * .1), (-47 - t, -37 + t * .2), (-34 - t * .3, -24 + t * .1), (-29, -8), (-29, 12), (-37, 27),
                  (-14, 31), (8, 27), (0, 19), (-11, 11), (-13, -4), (-5, -15), (10, -15)]), 10, (0, 5, 9, 11)), COL, lw)
    p.stroke(T([(-22, -34), (-6, -34), (8, -28)]), 6 * k ** .5, WHT, .3, .5, n=40)
    p.stroke(T([(-22, -4), (-22, 9), (-26, 20)]), 4.6 * k ** .5, WHT, .3, .5, n=30)
    e = lambda a, b: T([(a, b)])[0]
    for ex, s in ((3, 1), (16, -1)):
        if face == "angry":
            p.stroke([e(ex - 5 * s, -7), e(ex + 5 * s, -3)], 4.8 * k ** .7, INK, .3, .3, n=14)
            p.blot(e(ex, 3), 3.4 * k, INK, .1)
        elif face == "eyes":
            p.blot(e(ex, 1), 3.6 * k, INK, .1)
        elif face == "calm":
            p.stroke([e(ex - 5.5, 0), e(ex, 3.5), e(ex + 5.5, 0)], 4.8 * k ** .7, INK, .3, .3, n=14)


def him(p, k, face="angry", deg=0.0, m=1, tail=0.0, **q):
    """The whole of him by his joints in page points, the hood on."""
    joints(p, k, None, **q)
    hood(p, *q["head"], k, deg, face, m, tail=tail)


def slab(p, x, y, k=1.0, deg=0.0):
    """A piece of the floor, thrown up."""
    p.poly_ink(at(p, [(-24, -6), (-4, -15), (24, -10), (16, 10), (-12, 14)], x, y, deg, k), WHT, 7)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_slam(f, v):
    """내려찍기: the axe comes over in one great arc and bites into the floor."""
    p = page(601)
    swoosh(p, -14, 12, 81, 182, 346, 52, dry=.25)
    slab(p, -62, 50, .9, -28)
    slab(p, 68, 34, .8, 66)
    axe(p, 16, -4, 1.42, 104, 106, lw=8.5, w=16)
    p.stroke(at(p, [(-66, 76), (-22, 72), (8, 86), (34, 71), (72, 74)]), 15, INK, .3, .3, .1, n=60)
    return p


def ic_slam_awake(f, v):
    """Two blades, and it comes round from both sides."""
    p = page(602)
    swoosh(p, 0, 0, 76, 160, 326, 44, dry=.25)
    swoosh(p, 0, 0, 76, -20, 146, 44, dry=.25)
    axe(p, 6, -6, 1.36, 45, 96, True, lw=8.5, w=16, edge=None)
    return p


def ic_sub(f, v):
    """Handed down: an axe that fell from the sky, its edge in the floor."""
    p = page(603)
    pow_(p, 6, -2, 76, 11, COL, .72, 8, rot=.1, heart=None)
    axe(p, 8, -10, 1.45, 140, 94, lw=8.5, w=16, edge=None)
    slab(p, -62, 58, .85, 20)
    slab(p, 44, 70, .85, -30)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def early(f, v):
    """빠른 처형: he needs no axe for that: one finger, and it goes down like a felled tree."""
    p = wide(611)
    p.stroke(at(p, [(4, 101), (60, 98), (124, 102)]), 15, COL, .3, .3, .1, n=60)
    g = axe(p, -78, -44, 1.1, -52, 66, w=11, m=-1)
    him(p, 1.35, "calm", head=(-26, -54), neck=(-34, -24), hip=(-40, 34), el1=(-4, -14), ha1=(25, -14), el2=(-58, 16), ha2=g(62), kn1=(-26, 66), ft1=(-22, 98), kn2=(-52, 66), ft2=(-62, 98))
    foe(p, 50, 72, 1.66, deg=25, eyes="wide", lw=8)
    hit(p, 21, -34, 262, 13, 7)
    hit(p, 14, 4, 140, 12, 7)
    return p


def refund(f, v):
    """다시 찍을 힘: on the back of the last one he sits and grinds the axe for the next."""
    p = wide(612)
    foe(p, -64, 98, .95, kx=1.35, eyes="out", look=(-34, 4))
    p.stroke(at(p, [(46, 50), (20, 98)]), 9, INK, .1, .1, n=30)
    p.stroke(at(p, [(46, 50), (78, 98)]), 9, INK, .1, .1, n=30)
    g = axe(p, 44, -44, .95, 80, 92, w=10)
    p.blot(pt(p, 48, 54), 54, INK, .03)
    p.blot(pt(p, 46, 52), 46, COL, .03)
    p.stroke(at(p, ring_pts((46, 52), 34, 190, 262)), 7, WHT, .3, .5, n=40)
    p.blot(pt(p, 46, 52), 12, INK, .06)
    p.blot(pt(p, 45, 51), 5.5, WHT, .06)
    him(p, 1.1, "calm", 6, head=(-58, -52), neck=(-62, -26), hip=(-66, 32), el1=(-34, -6), ha1=g(46), el2=(-52, -4), ha2=g(76), kn1=(-26, 40), ft1=(-22, 94), kn2=(-34, 52), ft2=(-46, 96))
    for a, l in ((-4, 22), (-36, 17)):
        hit(p, 104 if a > -9 else 98, 2 if a > -9 else -14, a, l, 8)
    return p


def ring(f, v):
    """퍼지는 도끼질: the one in the middle got it, and the wave of it throws up its neighbours."""
    p = wide(613)
    for s, h in ((-1, 0), (1, 34)):
        p.stroke(at(p, [(s * 10, 94), (s * 62, 92), (s * 98, 62 + h * .6), (s * 100, 22 + h), (s * 76, 8 + h), (s * 64, 26 + h)]), 38, COL,
                 press=[(0, .3), (.45, 1), (.8, .7), (1, .2)], line=INK, lw=6.5, dry=.25, n=110)
    form(p, [(-60, 97), (-64, 80), (-44, 66), (0, 62), (44, 65), (64, 80), (60, 97), (0, 100)], WHT, 8)
    eye(p, -24, 82, 9, "out")
    eye(p, 20, 81, 9, "out")
    axe(p, -12, -20, 1.36, -122, 96, m=-1, lw=8.5, w=13)
    foe(p, -84, -10, 1.0, deg=-30, eyes="wide", lw=8)
    foe(p, 88, 22, 1.0, deg=26, kx=-1, eyes="wide", lw=8)
    return p


def elite(f, v):
    """정예도 처형: a crown does not help: the axe goes right through it, down to the skin."""
    p = wide(614)
    form(p, [(-88, 97), (-97, 84), (-96, 48), (-80, 14), (-50, -8), (-14, -12), (0, -4), (14, -12), (50, -9), (80, 14), (96, 50), (97, 84), (88, 97), (0, 99)], WHT, 8.5)
    for s, x, y, d in ((-1, -26, -18, -13), (1, 30, -16, 17)):          # the crown, in two
        T = lambda q: at(p, [(a * s, b) for a, b in q], x, y, d)
        p.poly_ink(T([(-8, 2), (0, -30), (10, -48), (24, -22), (42, -60), (52, -20), (74, -44), (66, 6), (30, 10)]), COL, 7)
        p.stroke(T([(0, -10), (30, -5), (66, -10)]), 5, WHT, .2, .2, n=40)
        for q in ((42, -62), (75, -47)):
            p.blot(T([q])[0], 9, INK, .05)
            p.blot(T([q])[0], 4.2, WHT, .05)
    axe(p, 0, -62, .98, -97, 98, m=-1, lw=8, w=13)
    eye(p, -34, 38, 20, "wide", .7, -.9)
    eye(p, 34, 36, 20, "wide", -.7, -.9)
    ln(p, [(-14, 78), (2, 70), (18, 79)], 7.5)
    return p


def rush_(f, v):
    """처형하고 달리기: he is off so fast that his legs are one wheel."""
    p = wide(615)
    foe(p, -78, 97, .9, deg=-16, eyes="out", look=(-14, 0))
    axe(p, -22, -78, .9, -58, 74, w=10, m=-1)
    for a in (28, 98, 170, 238, 308):
        q = [polar((28, 56), math.radians(a + d), r) for d, r in ((-16, 34), (0, 54), (24, 57))]
        limb(p, q, 9.5)
    him(p, 1.2, "angry", 14, tail=30, head=(58, -48), neck=(42, -20), hip=(28, 24), el1=(66, 2), ha1=(92, -10), el2=(24, -16), ha2=(38, -36), kn1=(30, 32), ft1=(32, 40), kn2=(26, 32), ft2=(26, 40))
    swoosh(p, 28, 56, 28, 140, 490, 34, dry=.35, lw=6.5)
    rush(p, [(-104, -4), (-64, -8), (-24, -4)], 10)
    rush(p, [(-96, 22), (-62, 20), (-26, 24)], 12, COL)
    return p


def wide_(f, v):
    """넓게 내려찍기: the blade is as wide as the page, there is room under it for all of them."""
    p = wide(616)
    for x, e in ((-70, "out"), (2, "out"), (74, "out")):
        foe(p, x, 97, .78, kx=1.22, eyes=e)
    g = axe(p, 4, -22, 1.12, 100, 110, lw=8.5, w=12, broad=2.3)
    him(p, .8, "angry", -30, head=(-52, -78), neck=(-68, -68), hip=(-100, -84), el1=(-58, -48), ha1=g(70), el2=(-80, -48), ha2=g(94), kn1=(-116, -100), ft1=(-134, -88), kn2=(-120, -80), ft2=(-138, -68))
    return p


def guard(f, v):
    """버티며 찍기: they shove at him from both sides with all they have, and the axe goes up."""
    p = wide(617)
    g = axe(p, 70, -84, 1.15, 94, 142, lw=8, w=12)
    him(p, 1.22, "calm", head=(-4, -20), neck=(-4, 8), hip=(-4, 54), el1=(50, -18), ha1=g(40), el2=(-66, -20), ha2=g(112), kn1=(18, 74), ft1=(20, 98), kn2=(-26, 74), ft2=(-28, 98))
    for x, s in ((-82, 1), (76, -1)):
        foe(p, x, 97, 1.12, deg=26 * s, kx=s, eyes="none")
        c, d = math.cos(math.radians(26)), math.sin(math.radians(26))
        for a, b in ((-6, -34), (13, -34)):
            a, b = a * 1.12, b * 1.12
            eye(p, x + s * (a * c - b * d), 97 + a * d + b * c, 7.5, "squint", s if a < 0 else -s)
    sweat(p, -92, 0, 235, 11)
    sweat(p, 100, 4, 305, 10)
    return p


def weak(f, v):
    """약해진 적 노리기: half melted already it waves a white flag, and he bends down to it."""
    p = wide(618)
    hood(p, -34, -26, 2.15, 20, "angry", lw=9)
    p.shape(sm(at(p, [(96, -52), (72, -42), (44, -52), (40, -14), (70, -4), (100, -12)]), 8, (0, 2, 3, 5)), WHT, 7)
    p.stroke(at(p, [(106, 68), (100, 0), (95, -58)]), 8, INK, .05, .05, n=40)
    form(p, [(-22, 97), (-26, 82), (0, 78), (14, 62), (20, 34), (40, 18), (64, 26), (76, 52), (84, 76), (110, 82), (108, 96), (50, 99)], WHT, 8)
    for x, y, r in ((36, 52, 9), (58, 53, 10)):
        eye(p, x, y, r, "wide", -.8, -.8)
    ln(p, [(36, 78), (46, 72), (58, 79)], 6.5)
    limb(p, [(74, 66), (90, 68), (104, 54)], 8)
    sweat(p, 2, 46, 215, 9)
    return p


def line(f, v):
    """처형 (handed down): one clean line, and the two halves of it look at each other."""
    p = wide(621)
    p.stroke(at(p, [(32, -126), (22, -50), (11, 34), (2, 112)]), 36, COL, press=[(0, .1), (.25, .7), (.6, 1), (.85, .5), (1, .05)], line=INK, lw=6.5, dry=.3, n=90)
    for s, x, y, d in ((-1, -34, 98, -9), (1, 48, 94, 11)):
        T = lambda q: at(p, q, x, y, d)
        if s < 0:
            o = [(0, 4), (-72, 5), (-76, -10), (-70, -52), (-52, -104), (-20, -136), (12, -142)]
            p.shape(sm(T([(12, -142), (30, -130), (18, -4), (0, 4)]), 8, (0, 1, 2, 3)), COL, 8)
        else:
            o = [(12, -142), (38, -134), (62, -106), (78, -50), (86, -8), (80, 5), (0, 4)]
        p.shape(sm(T(o), 10, (0, 6) if s > 0 else (0, 6)), WHT, 8.5)
        q = T([(-24, -72) if s < 0 else (42, -72)])[0]
        eye(p, q[0] - p.c[0], q[1] - p.c[1], 15, "wide", -s, .2)
    ln(p, [(-62, 60), (-48, 53), (-34, 58)], 7)
    ln(p, [(52, 58), (64, 52), (76, 60)], 7)
    return p


def fall(f, v):
    """떨어지는 도끼 (handed down): against this kind of weather no umbrella helps."""
    p = wide(622)
    p.stroke(at(p, [(138, -136), (106, -106), (74, -66), (54, -36)]), 60, COL, press=[(0, .1), (.35, .6), (.75, 1), (1, 1)], line=INK, lw=6.5, dry=.35, rough=.04, n=90)
    axe(p, 44, -52, 1.36, 124, 96, lw=9, w=15)
    foe(p, -68, 136, .92, eyes="wide", look=(-10, 0))
    p.stroke(at(p, [(-20, 116), (-36, 70)]), 7.5, INK, .1, .1, n=30)
    limb(p, [(-42, 114), (-22, 108)], 8)
    p.shape(sm(at(p, [(-62, -4), (-52, -28), (-26, -42), (0, -46), (26, -41), (52, -28), (62, -4), (42, -10), (22, -2), (0, -9), (-22, -2), (-42, -10)], -42, 70, -12, .92), 9, (0, 6, 8, 10)), COL, 7.5)
    p.stroke(at(p, [(-34, -26), (-18, -33), (-2, -34)], -42, 70, -12, .92), 6, WHT, .3, .5, n=30)
    return p


def slam(f, v):
    """내려찍기 (handed down): whoever has it now comes flying, the axe still far behind his back."""
    p = wide(623)
    p.stroke(at(p, [(-116, 112), (-108, 66), (-74, 34), (-22, 26)]), 42, COL, press=[(0, .1), (.6, 1), (1, .6)], line=INK, lw=6, dry=.3, n=90)
    g = axe(p, -58, -46, 1.45, -118, 86, lw=8.5, w=12)
    joints(p, 1.35, None, head=(52, -68), neck=(36, -38), hip=(8, 2), el1=(12, -48), ha1=g(80), el2=(2, -38), ha2=g(58), kn1=(50, -2), ft1=(50, 34), kn2=(14, 36), ft2=(-20, 40))
    head(p, 52, -68, 27, "angry", 5)
    foe(p, 14, 122, .9, eyes="wide")
    foe(p, 86, 122, 1.0, deg=8, kx=-1, eyes="wide")
    return p


TINT = (58, 47, 107)
BOOK = {
    "ic_axe_slam": flat(ic_slam),
    "ic_axe_slam_awake": flat(ic_slam_awake),
    "ic_sub_axe": flat(ic_sub),
    "t_early": flat(fitted(early)),
    "t_refund": flat(fitted(refund)),
    "t_ring": flat(fitted(ring)),
    "t_elite": flat(fitted(elite)),
    "t_rush": flat(fitted(rush_)),
    "t_wide": flat(fitted(wide_)),
    "t_guard": flat(fitted(guard)),
    "t_weak": flat(fitted(weak)),
    "l_line": flat(fitted(line)),
    "l_fall": flat(fitted(fall)),
    "l_slam": flat(fitted(slam)),
}
