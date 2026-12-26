"""마법사: plain magic curls. It is one loaded stroke that winds up round itself, opens, and tears where it is thinnest;
no two arms of it are ever alike. (His elements have their own books: mage_fire, mage_ice, mage_bolt.)"""
from brush import *

TINT = (162, 28, 175)


def curl(c, a, r0, r1, turns, n=30, sq=1.0, ease=.85):
    """A way that winds round c from the angle a, from radius r0 to r1."""
    return [(c[0] + math.cos(a + turns * TAU * t) * (r0 + (r1 - r0) * t ** ease),
             c[1] + math.sin(a + turns * TAU * t) * (r0 + (r1 - r0) * t ** ease) * sq) for t in np.linspace(0, 1, n)]


def loaded(p, pts, w, col=COL, lw=6.0, head=.3, tail=.55, dry=0.0, tines=0, core=0.0):
    """A stroke of colour in its ink: the ink is the first pass of the brush, the colour the second, a little inside it."""
    p.stroke(pts, w + 2 * lw, INK, head * .8, tail, .07, dry, tines, n=130)
    q = curve(pts, 60)
    k = max(2, int(len(q) * .04))
    p.stroke(q[k:-max(2, int(len(q) * .1))], w, col, head, tail * 1.1, .06, dry * .5, 0, n=120)
    if core:
        m = len(q)
        p.stroke(q[int(m * .12):int(m * .6)], w * core, WHT, .4, .7, .06, .2, n=70)


def hit(f, v):
    p = Page(300, 300, 40 * v + f)
    a = v * 2.2
    c = p.c
    if f == 0:
        loaded(p, curl(c, a, 5, 56, .9), 20, COL, 7)
        p.blot(c, 9, WHT, .2)
    elif f in (1, 2):
        g = f - 1
        b = a + g * .8
        loaded(p, curl(c, b, 14, 112 + 6 * g, .92), 27 - 7 * g, COL, 7, .32, .6, .3 + .4 * g, 3)
        loaded(p, curl(c, b + 3.6, 22, 78 + 8 * g, .52), 15 - 3 * g, COL, 5.5, .4, .6, .3, 2)
        p.stroke(curl(c, b + 2.1, 86, 122, .16), 12, INK, .3, .7, .08, .6, 2)
        p.blot(c, 15 - 5 * g, INK, .16)
        p.blot(c, 8 - 3 * g, WHT, .16)
    elif f == 3:
        p.stroke(curl(c, a + 1.9, 96, 122, .24), 21, INK, .35, .6, .07, .8, 3)
        p.stroke(curl(c, a + 1.96, 97, 118, .19), 9, COL, .35, .6, .07, .3)
        p.stroke(curl(c, a + 4.1, 92, 98, .13), 13, COL, .35, .6, .07, .7, 2)
        p.stroke(curl(c, a + 5.2, 60, 74, .2), 10, INK, .35, .6, .07, .5)
        p.stroke(curl(c, a + 3.0, 40, 50, .16), 6, INK, .35, .6, .07, .5)
    else:
        for k, (b, r, l, w) in enumerate(((2.9, 124, .09, 11), (4.7, 108, .05, 8), (6.0, 92, .06, 7), (1.4, 116, .03, 7))):
            p.stroke(curl(c, a + b, r, r + 6, l), w, COL if k == 1 else INK, .35, .6, .07, .6)
    return p


def orb(f, v):
    """In the air: a knot of it that spins as it flies, and the dry strokes the air pulls off it."""
    p = Page(270, 150, 60 + f, (190, 75), 50)
    c = p.c
    x, y = c
    a = -2.0 * f + .5
    T = [((-168, 9, 3), (-120, 26, 8), (-104, -30, 5)), ((-140, -22, 7), (-176, 3, 4), (-96, 34, 5)), ((-160, 20, 5), (-128, -14, 8), (-88, -38, 4))][f]
    for i, (l, o, w) in enumerate(T):
        p.stroke([(x + l, y + o * 1.15), (x + l * .55, y + o), (x - 16, y + o * .8)], w * 2.6, COL if i == 1 else INK, .7, .3, .08, .5, 0, n=90)
    loaded(p, curl(c, a, 7, 56, .86), 27, COL, 7.5, .34, .5, .15)
    loaded(p, curl(c, a + 3.5, 16, 42, .4), 13, WHT, 5.5, .4, .5)
    p.blot(c, 11, INK, .16)
    return p


def cast(f, v):
    """Leaving the staff: a whip of it cracks forward and comes apart."""
    p = Page(300, 260, 80 + 9 * v + f, (110, 130))
    c = p.c
    s = -1 if v else 1
    m = lambda x, y: (c[0] + x, c[1] + y * s)
    if f == 0:
        loaded(p, curl(c, 1.2 * s, 6, 62, -.8 * s), 22, WHT, 8)
    elif f == 1:
        loaded(p, [m(-34, 52), m(-58, 0), m(-20, -58), m(56, -62), m(120, -18), m(164, -34)], 26, COL, 7, .4, .5, .4, 3)
        loaded(p, [m(-8, 26), m(18, 46), m(66, 40), m(98, 62)], 13, COL, 5, .4, .6, .3, 2)
        p.stroke([m(40, -96), m(84, -92), m(118, -74)], 10, INK, .3, .7, .08, .6, 2)
    else:
        p.stroke([m(4, -78), m(58, -86), m(104, -62)], 19, INK, .4, .6, .08, .8, 3)
        p.stroke([m(118, -34), m(152, -28), m(178, -46)], 12, COL, .4, .6, .08, .6, 2)
        p.stroke([m(72, 48), m(98, 58), m(124, 84)], 9, INK, .4, .6, .08, .6)
    return p


RING_HAND = [(0, .05), (.05, .5), (.15, .86), (.24, .42), (.285, .04), (.33, .3), (.45, .74), (.56, 1), (.67, .5), (.715, .05), (.76, .28),
             (.9, .6), (1.04, .95), (1.2, .7), (1.36, .8), (1.6, 1), (1.8, .9), (1.96, .55)]


def ring(f, v):
    """Where it will come down: he winds it up on the floor with ONE long stroke, from the rim inwards. It is never closed:
    twice the brush leaves the floor on its way round, and its eye lies off the middle. The first time round keeps to the
    true reach (140); then it falls in on itself to a heavy hook."""
    p = Page(330, 330, 120 + f, r=140)
    c = p.c
    tm = (.27, .7, 1.04, 1.45, 1.96)[f]
    at = lambda t: polar((c[0] + 10 * max(0.0, t - .7), c[1] + 13 * max(0.0, t - .7)), -2.05 + t * TAU,
                         139 - 6 * min(t, .82) - 78 * max(0.0, t - .82) ** .9 + 6 * math.sin(5.3 * t + .4) + 3 * math.sin(13.7 * t + 2))
    ts = np.linspace(0, tm, int(56 * tm) + 14)
    way = [at(t) for t in ts]
    # how hard it presses goes with the place, not with the drawing: what is written stays as it was written
    pr = [(t / tm, w) for t, w in RING_HAND if t < tm * .93]
    pr += [(.96, .9 if f < 4 else .5), (1, .02)]
    p.stroke(way, 16, INK, rough=.15, dry=.5, press=pr, n=70 + 100 * f, one=.45)
    for t0, t1, w in ((.05, .23, 7), (.38, .67, 9), (.84, 1.3, 8), (1.32, 1.93, 9)):
        t1 = min(t1, tm - .03)
        if t1 - t0 > .08:
            p.stroke([at(t) for t in np.linspace(t0, t1, 26)], w, COL, .35, .4, .12, .3, n=90)
    if f == 4:
        p.stroke([at(t) for t in np.linspace(1.48, 1.84, 16)], 3, WHT, .5, .5, .08, .2)
    # where the brush left the floor, hairs of it go on
    for t0, r0 in ((.255, 9), (.69, -8)):
        if tm > t0 + .12:
            q = [at(t) for t in np.linspace(t0, t0 + .1, 8)]
            p.stroke([(x + (x - c[0]) / 140 * r0, y + (y - c[1]) / 140 * r0) for x, y in q], 5, INK, .3, .6, .1, .7)
    return p


def blast(f, v):
    """It comes down: a rope of it out of the sky, wound up where it lands, thrown open, torn to rags."""
    p = Page(390, 420, 160 + f, (191, 246), 140)
    c = p.c
    m = lambda x, y: (c[0] + x, c[1] + y)
    if f == 0:
        p.stroke([m(40, -228), m(26, -150), m(10, -84), m(0, 2)], 70, INK, .85, .12, .09, .0)
        p.stroke([m(38, -214), m(25, -146), m(10, -84), m(2, -10)], 40, COL, .85, .16, .09, .0)
        p.stroke([m(27, -156), m(14, -92), m(6, -44)], 12, WHT, .4, .6, .08, .3)
        p.stroke([m(-28, -186), m(-30, -128), m(-40, -78)], 13, INK, .5, .5, .08, .8, 2)
        loaded(p, curl(c, 2.5, 8, 92, -.8, sq=.6), 25, COL, 9, .3, .5, .2, 2)
        p.blot(c, 19, WHT, .2, .7)
    elif f in (1, 2):
        g = f - 1
        b = 2.4 + g * .75
        loaded(p, curl(c, b, 26, 160, .84, sq=.86), 46 - 14 * g, COL, 10, .36, .55, .3 + .4 * g, 4, .3)
        loaded(p, curl(c, b + 2.7, 36, 132, .55, sq=.86), 32 - 8 * g, COL, 9, .4, .55, .3 + .3 * g, 3)
        loaded(p, curl(c, b + 4.5, 52, 116 + 14 * g, .34, sq=.86), 19 - 3 * g, WHT if not g else COL, 7, .4, .6, .3, 2)
        if not g:
            p.stroke([m(26, -214), m(14, -172), m(16, -126)], 17, INK, .6, .4, .08, .7, 3)
        p.blot(c, 30 - 12 * g, INK, .16, .86)
        p.blot(c, 19 - 9 * g, WHT, .16, .86)
        p.stroke(curl(c, b + 1.5, 142, 172, .13, sq=.86), 17, INK, .3, .7, .08, .7, 3)
    elif f == 3:
        for k, (a, r, l, w) in enumerate(((.5, 146, .2, 27), (2.7, 158, .13, 20), (4.3, 132, .17, 24), (5.6, 164, .07, 14))):
            p.stroke(curl(c, a, r, r + 14, l, sq=.88), w, INK, .35, .6, .08, .9, 4)
            if k != 1:
                p.stroke(curl(c, a + .08, r, r + 10, l * .7, sq=.88), w * .42, COL, .35, .6, .08, .3)
        p.stroke(curl(c, 1.4, 70, 92, .24, sq=.88), 13, COL, .35, .6, .08, .7, 2)
        p.stroke(curl(c, 3.6, 62, 80, .16, sq=.88), 9, INK, .35, .6, .08, .6)
    else:
        for k, (a, r, l, w) in enumerate(((1.1, 166, .08, 14), (3.2, 160, .05, 11), (4.9, 150, .06, 12), (6.1, 172, .03, 9), (2.2, 106, .05, 8))):
            p.stroke(curl(c, a, r, r + 8, l, sq=.88), w, COL if k in (1, 4) else INK, .35, .6, .08, .7, 2)
    return p


def rise(f, v):
    """The floor answers his staff: a breaker rolls up on one side of it, a small one on the other."""
    p = Page(330, 250, 200 + f, (150, 200))
    c = p.c
    m = lambda x, y: (c[0] + x, c[1] + y)
    if f == 0:
        loaded(p, [m(-46, 2), m(6, 8), m(56, 2)] + curl(m(60, -20), 1.4, 22, 12, -.5, 9), 17, WHT, 7, .4, .5)
        p.stroke([m(-20, -6), m(-46, -10), m(-60, -26)], 13, INK, .3, .6, .08, .4)
    elif f in (1, 2):
        g = f - 1
        R = 62 + 9 * g
        loaded(p, [m(-34, 4), m(20, 12), m(64, 2)] + curl(m(66 + 6 * g, -R + 2), 1.35, R, 15, -(.8 + .1 * g), 22, .96), 34 - 9 * g, COL, 9, .3, .5, .2 + .4 * g, 3, .3 if not g else 0)
        loaded(p, [m(-22, 4), m(-56, 8)] + curl(m(-74, -30 - 5 * g), 1.2, 38 + 5 * g, 10, .74, 16), 19 - 5 * g, COL, 7, .3, .5, .2 + .3 * g, 2)
        p.stroke([m(12, -58 - 22 * g), m(4, -98 - 22 * g), m(18, -138 - 22 * g)], 13, INK, .4, .6, .08, .6, 2)
        p.stroke([m(-104, 18), m(-20, 24), m(112 + 16 * g, 16)], 9, INK, .4, .5, .08, .8, 2)
    elif f == 3:
        p.stroke(curl(m(76, -72), .5, 76, 62, -.34), 20, INK, .35, .6, .08, .9, 4)
        p.stroke(curl(m(76, -72), .35, 73, 64, -.24), 8, COL, .35, .6, .08, .4)
        p.stroke(curl(m(78, -72), 3.6, 36, 22, -.4), 10, COL, .35, .6, .08, .6)
        p.stroke(curl(m(-78, -40), 2.9, 46, 38, .28), 12, INK, .35, .6, .08, .8, 2)
        p.stroke([m(30, 14), m(76, 14), m(112, 6)], 9, INK, .4, .6, .08, .8, 2)
    else:
        p.stroke(curl(m(80, -80), -.6, 88, 84, -.12), 12, INK, .35, .6, .08, .8, 2)
        p.stroke(curl(m(80, -80), 3.6, 60, 54, .1), 8, COL, .35, .6, .08, .7)
        p.stroke(curl(m(-84, -48), 3.9, 52, 50, .1), 8, INK, .35, .6, .08, .7)
    return p


def start(f, v):
    """His feet hardly touch the floor: one curl of it stays where they were."""
    p = Page(190, 110, 230 + 5 * v + f, (150, 88), 50)
    c = p.c
    if f == 0:
        p.stroke([(c[0] + 6, c[1] + 6), (c[0] - 30, c[1] + 8), (c[0] - 56, c[1] - 8)], 12, INK, .3, .6, .08, .4, 2)
    elif f == 1:
        q = (c[0] - 76, c[1] - 22)
        p.stroke([(c[0] - 4, c[1] + 6), (c[0] - 46, c[1] + 8)] + curl(q, 1.1, 27, 7, .95, 14), 12, INK, .3, .6, .08, .3)
        p.stroke([(c[0] - 14, c[1] - 12), (c[0] - 40, c[1] - 14)], 6, INK, .3, .7, .08, .6)
    else:
        q = (c[0] - 98, c[1] - 30)
        p.stroke(curl(q, .4, 26, 12, .55, 14), 8, INK, .35, .6, .08, .8, 2)
    return p


def stop(f, v):
    """He drifts to a stand: the air he brought along rolls on past him."""
    p = Page(210, 120, 250 + 5 * v + f, (70, 96), 50)
    c = p.c
    if f == 0:
        p.stroke([(c[0] - 30, c[1] + 6), (c[0] + 14, c[1] + 8), (c[0] + 52, c[1] - 2)], 12, INK, .4, .5, .08, .4, 2)
    elif f == 1:
        q = (c[0] + 66, c[1] - 22)
        p.stroke([(c[0] - 26, c[1] + 6), (c[0] + 26, c[1] + 9)] + curl(q, 1.6, 29, 8, -.9, 14), 13, INK, .3, .6, .08, .3)
        p.stroke([(c[0] + 4, c[1] - 10), (c[0] + 30, c[1] - 12)], 6, INK, .5, .5, .08, .6)
    else:
        q = (c[0] + 96, c[1] - 32)
        p.stroke(curl(q, 2.4, 29, 15, -.6, 14), 9, INK, .35, .6, .08, .8, 2)
        p.stroke([(c[0] + 34, c[1] + 6), (c[0] + 62, c[1] + 4)], 6, INK, .5, .5, .08, .7)
    return p


def small(k, fn):
    """The same drawing kept k times as big: for what is large in the game and needs no fine hairs."""
    def go(f, v):
        p = fn(f, v)
        done = p.done
        def shrunk(q=1.0):
            p.c, p.r = (p.c[0] * k, p.c[1] * k), p.r * k
            return done(q * k)
        p.done = shrunk
        return p
    return go


BOOK = {"hit": (small(.94, hit), 5, 2, False), "orb": (orb, 3, 1, False), "cast": (cast, 3, 2, False), "ring": (small(.85, ring), 5, 1, False),
        "blast": (small(.78, blast), 5, 1, False), "rise": (small(.9, rise), 5, 1, False), "start": (start, 3, 1, False), "stop": (stop, 3, 1, False)}
