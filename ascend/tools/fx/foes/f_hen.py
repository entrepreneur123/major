"""꼬꼬댁: the hen from upstairs. A fresh perm instead of a comb, an apron, one wing on her hip. Her legs are the game's;
a body here ends 10 px above the floor, except where she sits."""
from foebase import *
import foebase

Z = .9                                             # it was sketched larger


def small(q):
    return dict(q, x=q.get("x", 0) * Z, y=q.get("y", 0) * Z, k=q.get("k", 1) * Z)


def form(p, pts, fill=WHT, lw=LINE, sharp=(), **q):
    foebase.form(p, pts, fill, lw, sharp, **small(q))


def ln(p, pts, w, head=.1, tail=.2, **q):
    foebase.ln(p, pts, w * .95, head=head, tail=tail, **small(q))


def perm(p, x, y, deg=0.0, r=17.0):
    """A cloud of curls behind her head, no two alike; three of them are drawn inside."""
    o, cut, a = [], [], -200.0
    for w, h in ((58, 1.0), (47, 1.1), (54, 1.0), (44, 1.12), (56, 1.02), (51, 1.06), (50, .98)):
        cut.append(len(o))
        o.append((math.cos(math.radians(a)) * r * .84, math.sin(math.radians(a)) * r * .76))
        for u in (.2, .5, .8):
            c = math.radians(a + w * u)
            q = r * h * (1.07 if u == .5 else .99)
            o.append((math.cos(c) * q, math.sin(c) * q * .92))
        a += w
    form(p, o, GRY, 3.3, tuple(cut), x=x, y=y, deg=deg)
    for cx, cy, t in ((-9, -1, -30), (-2, -9, 20), (8, -7, 70)):
        ca, sa = math.cos(math.radians(t + deg)), math.sin(math.radians(t + deg))
        c = [(-3.6, 1.6), (-2.6, -2.8), (2.2, -3.0), (3.0, 1.0), (-.4, 1.8)]
        ln(p, [(x + cx + u * ca - v * sa, y + cy + u * sa + v * ca) for u, v in c], 2.3)


def beak(p, x, y, deg=0.0):
    form(p, [(0, 2), (6, 3), (6.5, 11), (0, 12)], GRY, 2.5, (), x=x, y=y, deg=deg)
    form(p, [(-1, -5), (7, -3), (13, 3), (5, 3.6), (-1, 4)], WHT, 2.9, (0, 2, 4), x=x, y=y, deg=deg)


def tail(p, x=0.0, y=0.0, deg=0.0):
    form(p, [(-14, -20), (-34, -34), (-44, -52), (-34, -51), (-35, -62), (-24, -56), (-19, -64), (-8, -42)], WHT, 3.4, (2, 3, 4, 5, 6), x=x, y=y, deg=deg)


def hip(p, x=0.0, y=0.0, deg=0.0):
    """Her wing, set on her hip like an arm: the elbow sticks out behind, three feathers lie on her waist."""
    form(p, [(4, -46), (-9, -47), (-24, -37), (-27, -29), (-18, -23), (-4, -19), (6, -17), (4, -23), (10, -25), (4, -29), (7, -34), (-5, -34), (3, -39)], GRY, 3.2,
         (6, 7, 8, 9, 10, 11), x=x, y=y, deg=deg)


def apron(p, edge, hem):
    """One line down from her neck and a frill round her belly."""
    ln(p, edge + [hem[0]], 2.7)
    for a, b in zip(hem, hem[1:]):
        ln(p, [a, (a[0] * .8 + b[0] * .2 - .3, a[1] * .8 + b[1] * .2 + 4), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75 + 4.6), b], 2.7, tail=.1)


def stand(f, v):
    p = pg(98, 96, 31 + v, 2)
    j = [0, 1.0][v]
    tail(p, 0, j)
    perm(p, 3, -80 + j * .5)
    form(p, [(25, -57), (30, -46), (35, -30 + j), (29, -14), (10, -9.5), (-12, -10), (-27, -18), (-28, -32 - j), (-16, -46), (-2, -55), (0, -65), (6, -74), (17, -76), (26, -70), (28, -62)])
    apron(p, [(14, -51), (13, -40)], [(10, -20), (17, -18.5), (24.5, -19), (33.5, -22)])
    hip(p, -5, 1)
    beak(p, 27, -65, 8)
    return p


def sit(f, v):
    """She sits down on it and bears down: neck gone, cheeks full, tail up."""
    p = pg(108, 84, 41, 12)
    tail(p, 2, 6, 6)
    perm(p, 5, -66, -4)
    form(p, [(27, -39), (37, -31), (43, -16), (36, -3), (14, 1), (-14, 1), (-34, -4), (-38, -18), (-26, -34), (-8, -42), (-2, -52), (6, -60), (18, -60), (28, -53), (31, -45)])
    apron(p, [(15, -37), (15, -26)], [(14, -9), (22, -7.5), (31, -8), (41, -12)])
    hip(p, -7, 13, -4)
    beak(p, 29, -49, 4)
    return p


def back(f, v):
    """The peck, drawn back: she rears up, beak in the air."""
    p = pg(104, 100, 51, 2)
    tail(p, 1, 0, -8)
    perm(p, -14, -80, -14)
    form(p, [(15, -57), (28, -48), (36, -33), (31, -16), (12, -9.5), (-10, -10), (-25, -18), (-28, -32), (-21, -46), (-16, -57), (-17, -67), (-9, -76), (2, -78), (12, -72), (14, -63)])
    apron(p, [(12, -51), (14, -40)], [(13, -20), (20, -19), (27.5, -19.6), (35.5, -23.5)])
    hip(p, -4, 1, 6)
    beak(p, 11, -68, -22)
    return p


def peck(f, v):
    """And down: all of her goes behind it."""
    p = pg(124, 74, 61, 2)
    tail(p, -4, 6, 20)
    perm(p, 38, -47, 40, 16.5)
    form(p, [(36, -17), (26, -11), (8, -9.5), (-12, -12), (-24, -24), (-22, -39), (-8, -49), (10, -50), (26, -45), (40, -46), (52, -42), (58, -32), (55, -21), (45, -15)])
    apron(p, [(15, -46), (14, -36)], [(8, -19), (15, -16), (22, -15.5), (28, -16)])
    hip(p, -7, -2, 14)
    beak(p, 54, -23, 44)
    return p


BOOK = {"hen": (stand, 1, 2, False), "hen_sit": (sit, 1, 1, False), "hen_back": (back, 1, 1, False), "hen_peck": (peck, 1, 1, False)}
