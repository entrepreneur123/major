"""야구선수: wood on leather. A round white flash where it is hit, one long straight line the way it leaves, and the
dirt of the infield under his feet. Blunt and heavy: nothing here comes to a point the way a blade does."""
from brush import *
from mage import small

TINT = (29, 79, 145)
SW, SH = 400, 96                                  # a swing: the way runs left -> right, its outer edge is up


def flash(p, c, r, w, a0, a1, sq=1.0, rough=.05, fill=WHT):
    """Round and white, and round it ONE stroke of the brush from a0 to a1 (degrees): it starts loaded where the wood
    was, thins, and its end runs past its beginning. a1 - a0 < 360 leaves it open."""
    n = 60
    a = np.linspace(0, TAU, n, endpoint=False)
    t = p.rng.uniform(0, 6)
    k = 1 + .035 * np.sin(2 * a + t) + .02 * np.sin(5 * a + 2 * t)
    p.poly(np.c_[c[0] + np.cos(a) * r * k, c[1] + np.sin(a) * r * k * sq], fill)
    u = np.linspace(0, 1, 26)
    q = np.radians(a0 + (a1 - a0) * u)
    k = (1 + .035 * np.sin(2 * q + t) + .02 * np.sin(5 * q + 2 * t)) * (1 + .07 * (u - .5))
    p.stroke(np.c_[c[0] + np.cos(q) * r * k, c[1] + np.sin(q) * r * k * sq], w, INK, rough=rough, press=[(0, .1), (.07, .8), (.3, 1), (.62, .5), (.88, .34), (1, .05)], n=150)


def splint(p, a, r0, r1, w, col=INK, dry=0.0):
    """A straight blunt stroke thrown out: a stick, not a petal."""
    c = p.c
    p.stroke([polar(c, a, r0), polar(c, a, (r0 + r1) / 2), polar(c, a, r1)], w, col, press=[(0, .1), (.3, .5), (.72, 1), (.9, .86), (1, .16)], rough=.09, dry=dry, n=40)


def clod(p, at, r, rot=0.0, lw=0.0, col=INK):
    """A bit of dirt: a lump with corners."""
    m = int(p.rng.integers(5, 8))
    A = np.sort(np.linspace(0, TAU, m, endpoint=False) + p.rng.uniform(-.34, .34, m)) + rot
    P = [(at[0] + math.cos(q) * r * k, at[1] + math.sin(q) * r * k * .82) for q, k in zip(A, p.rng.uniform(.68, 1.2, m))]
    p.poly(P, col) if not lw else p.poly_ink(P, col, lw)


def line_out(p, a, r0, r1, w, f):
    """THE LINE: where the body goes. Fat where the bat was, dry where it is going."""
    c = p.c
    q = lambda r, o=0: (c[0] + math.cos(a) * r - math.sin(a) * o, c[1] + math.sin(a) * r + math.cos(a) * o)
    if f == 1:
        p.stroke([q(r0), q((r0 + r1) / 2, 2), q(r1)], w, INK, .16, .66, .05, .25, 3)
        p.stroke([q(r0 + 6, -w * .05), q((r0 + r1) / 2, 0), q(r1 - 26, -1)], w * .6, COL, .16, .7, .05, .1)
        p.stroke([q(r0 + 10, -w * .13), q(r0 + (r1 - r0) * .5, -w * .08)], w * .2, WHT, .3, .6, .05)
    elif f == 2:
        p.stroke([q(r0), q((r0 + r1) / 2, -2), q(r1)], w, INK, .3, .6, .06, .85, 4)
        p.stroke([q(r0 + 22, w * .02), q(r0 + (r1 - r0) * .66, -2)], w * .42, COL, .4, .6, .06, .5)
    else:
        for o, x0, x1, k, col in ((-.34, .0, .7, .24, INK), (.02, .22, 1.0, .3, INK), (.36, .1, .6, .17, COL)):
            p.stroke([q(r0 + (r1 - r0) * x0, w * o), q(r0 + (r1 - r0) * x1, w * o * .8)], w * k, col, .5, .5, .08, .8)


def rim(p, c, r, a0, a1, w, col=INK, dry=0.0, ti=0, sq=1.0):
    """A piece of the flash's edge: fat in its middle, gone at both ends. Never the whole way round."""
    u = np.linspace(0, 1, 16)
    q = np.radians(a0 + (a1 - a0) * u)
    k = r * (1 + .05 * np.sin(u * 5 + p.rng.uniform(0, 6)))
    p.stroke(np.c_[c[0] + np.cos(q) * k, c[1] + np.sin(q) * k * sq], w, col, press=[(0, .04), (.2, .5), (.46, 1), (.72, .66), (1, .05)], rough=.09, dry=dry, tines=ti)


def hit(f, v):
    p = Page(420, 270, 40 * v + f, (118, 135))
    c = p.c
    s = -1 if v else 1
    at = lambda a, r: polar(c, a, r)
    if f == 0:
        p.blot(c, 60, WHT, .05)
        # flat against the wood: the edge is fat where the bat is, and already breaks open the way he will fly
        rim(p, (c[0] + 8, c[1]), 66, 118 * s, 236 * s, 36)
        rim(p, (c[0] + 8, c[1]), 60, 136 * s, 222 * s, 15, COL)
        line_out(p, .05 * s, 8, 132, 50, 1)
        clod(p, at(-.85 * s, 82), 8, 1)
    elif f == 1:
        line_out(p, .04 * s, 20, 292, 62, 1)
        p.blot((c[0] - 4, c[1]), 70, WHT, .06)
        p.stroke([at(.04 * s, 10), at(.04 * s, 50), at(.04 * s, 104)], 32, WHT, .3, .6, .06)
        rim(p, (c[0] + 6, c[1]), 88, 134 * s, 224 * s, 38, INK, .2, 0)
        rim(p, c, 84, -98 * s, -54 * s, 21, INK, .3)
        rim(p, c, 82, 58 * s, 92 * s, 15, INK, .3)
        rim(p, (c[0] + 6, c[1]), 78, 148 * s, 214 * s, 16, COL, .2)
        splint(p, 1.8 * s, 104, 126, 12)
    elif f == 2:
        line_out(p, -.02 * s, 84, 282, 48, 2)
        # what is left of the flash flies off its back
        rim(p, (c[0] - 10, c[1]), 82, 146 * s, 214 * s, 25, INK, .8, 2)
        rim(p, c, 102, -112 * s, -80 * s, 15, INK, .8)
        rim(p, c, 100, 84 * s, 108 * s, 9, COL, .5)
        clod(p, at(1.5 * s, 114), 9, 1)
        clod(p, at(-1.2 * s, 126), 7, 2)
        clod(p, at(2.5 * s, 122), 6, 3)
    elif f == 3:
        line_out(p, .02 * s, 146, 290, 46, 3)
        rim(p, (c[0] - 10, c[1]), 92, 160 * s, 196 * s, 10, INK, .9)
        clod(p, at(1.3 * s, 124), 6, 1)
        clod(p, at(-1.0 * s, 122), 5, 2)
    else:
        p.stroke([at(-.05 * s, 226), at(-.03 * s, 262)], 9, INK, .5, .5, .08, .7)
        p.stroke([at(.05 * s, 250), at(.045 * s, 288)], 6, COL, .5, .5, .08, .7)
        clod(p, at(.12 * s, 214), 5, 1)
    return p


def swing(f, v):
    """The bat goes round: blunt at the head and as fat as the barrel, wind torn off its handle side."""
    p = Page(SW, SH, 100 + 20 * v + f, (SW / 2, SH / 2), SH / 2)
    L, m = SW, SH / 2
    b = (3, -3)[v]
    if f == 0:
        pr = [(0, .04), (.2, .2), (.5, .62), (.72, .97), (.88, 1), (.95, .86), (.98, .6), (1, .1)]
        p.stroke([(4, m + b), (L * .5, m), (L - 5, m)], 86, INK, press=pr, rough=.05, one=.8)
        p.stroke([(L * .16, m + 1), (L * .5, m - 2), (L * .965, m - 1)], 62, COL, press=pr, rough=.05, one=.8)
        p.stroke([(L * .62, m - 8), (L * .8, m - 10), (L * .945, m - 9)], 26, WHT, press=[(0, 0), (.3, .5), (.8, 1), (1, .1)], rough=.06)
        for i in range(4):
            x = L * p.rng.uniform(.12, .4)
            p.stroke([(x, m + p.rng.uniform(8, 24)), (x + L * p.rng.uniform(.18, .34), m + p.rng.uniform(16, 28))], p.rng.uniform(2.4, 5), OFF, .4, .5, n=40)
    elif f == 1:
        pr = [(0, .02), (.3, .3), (.62, .82), (.86, 1), (.95, .84), (.98, .58), (1, .1)]
        p.stroke([(L * .1, m + b), (L * .56, m), (L - 5, m)], 82, INK, press=pr, rough=.08, one=.8)
        p.stroke([(L * .3, m - 10), (L * .62, m - 12), (L * .95, m - 9)], 34, COL, press=pr, rough=.08, one=.6)
        for i in range(10):
            y = m + p.rng.uniform(0, 36)
            x0 = L * p.rng.uniform(.14, .62)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.16, .36), y + p.rng.uniform(-3, 3))], p.rng.uniform(3, 7.5), OFF, .4, .5, n=40)
    elif f == 2:
        for y, x0, x1, w, col in ((-33, .3, .97, 13, INK), (-15, .5, .99, 19, COL), (4, .38, .93, 15, INK), (19, .56, .97, 8, INK), (34, .46, .8, 10, INK)):
            p.stroke([(L * x0, m + y * .86 + b), (L * (x0 + x1) / 2, m + y), (L * x1, m + y * .9)], w, col, .7, .2, .08, .55)
    else:
        for y, x0, x1, w, col in ((-32, .66, .97, 9, INK), (-10, .74, .99, 11, COL), (18, .64, .88, 7, INK)):
            p.stroke([(L * x0, m + y), (L * x1, m + y * .85)], w, col, .7, .25, .08, .7)
    return p


def big(f, v):
    """The home run's: the whole barrel at once, white-hot in the middle, and it tears the air behind it to strips."""
    p = Page(520, 150, 160 + f, (260, 75), 75)
    L, m = 520, 75
    if f == 0:
        pr = [(0, .06), (.18, .34), (.45, .8), (.68, 1), (.9, 1), (.96, .84), (.985, .6), (1, .1)]
        p.stroke([(4, m + 8), (L * .5, m), (L - 7, m)], 138, INK, press=pr, rough=.05, one=.8)
        p.stroke([(L * .14, m + 4), (L * .5, m - 3), (L * .968, m - 2)], 102, COL, press=pr, rough=.05, one=.8)
        p.stroke([(L * .36, m - 6), (L * .64, m - 12), (L * .95, m - 12)], 54, WHT, press=[(0, 0), (.3, .4), (.8, 1), (1, .1)], rough=.06)
        for y0, y1, x, l, w in ((34, 50, .06, .34, 7), (44, 58, .3, .3, 5), (22, 26, .02, .22, 5)):
            p.stroke([(L * x, m + y0), (L * (x + l), m + y1)], w, OFF, .4, .5, n=40)
    elif f == 1:
        pr = [(0, .04), (.3, .4), (.6, .88), (.88, 1), (.955, .84), (.985, .58), (1, .1)]
        p.stroke([(L * .1, m + 4), (L * .56, m), (L - 7, m)], 134, INK, press=pr, rough=.08, one=.8)
        p.stroke([(L * .26, m - 16), (L * .6, m - 20), (L * .96, m - 14)], 58, COL, press=pr, rough=.08, one=.6)
        p.stroke([(L * .7, m - 26), (L * .94, m - 24)], 15, WHT, .5, .3, .06)
        for i in range(13):
            y = m + p.rng.uniform(-2, 58)
            x0 = L * p.rng.uniform(.1, .62)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.16, .4), y + p.rng.uniform(-5, 5))], p.rng.uniform(4, 11), OFF, .4, .5, n=40)
    elif f == 2:
        for y, x0, x1, w, col in ((-54, .24, .95, 18, INK), (-31, .44, .99, 27, COL), (-4, .34, .95, 22, INK), (16, .6, .98, 10, INK), (34, .3, .84, 15, INK), (56, .5, .76, 11, COL)):
            p.stroke([(L * x0, m + y * .84 + 3), (L * (x0 + x1) / 2, m + y), (L * x1, m + y * .92)], w, col, .7, .2, .08, .6, 2)
    else:
        for y, x0, x1, w, col in ((-50, .62, .95, 11, INK), (-22, .72, .99, 14, COL), (14, .58, .9, 10, INK), (44, .54, .74, 8, INK)):
            p.stroke([(L * x0, m + y), (L * x1, m + y * .88)], w, col, .7, .25, .08, .75, 2)
    return p


def tail(f, v):
    """Behind a ball that has been hit: three drawings that take turns."""
    p = Page(260, 60, 200 + f, (130, 30), 30)
    m = 30
    p.stroke([(4, m + (0, 3, -3)[f]), (130, m + (2, -2, 1)[f]), (256, m)], 40, INK, press=[(0, .02), (.3, .3), (.7, .74), (.94, 1), (1, .8)], rough=.07, dry=0)
    p.stroke([(50 + 14 * f, m), (150, m), (252, m)], 26, COL, press=[(0, .02), (.4, .5), (.94, 1), (1, .8)], rough=.07)
    for y, x0, x1, w in (((-12, 20, 120, 5), (10, 60, 160, 6), (2, 6, 80, 4)), ((9, 10, 110, 6), (-8, 70, 150, 4), (0, 30, 90, 5)), ((-5, 16, 130, 6), (13, 50, 130, 4), (6, 4, 70, 4)))[f]:
        p.stroke([(x0, m + y), (x1, m + y * .8)], w, OFF, .4, .5, n=40)
    return p


def shot(f, v):
    """A stone batted back where it came from: a lump that tumbles, the wind tearing at its back. dir = where it flies."""
    p = Page(222, 138, 210 + f, (156, 69), 50)
    c = p.c
    for y, x0, w in (((-24, -116, 15), (4, -134, 21), (27, -92, 11)), ((-18, -132, 19), (14, -108, 13), (30, -84, 8)), ((-28, -90, 11), (-4, -128, 17), (22, -118, 16)))[f]:
        p.stroke([(c[0] + x0, c[1] + y * 1.25), (c[0] - 46, c[1] + y * 1.1), (c[0] + 6, c[1] + y * .8)], w, INK, .75, .2, .08, .3)
    a = (.3, 2.3, 4.2)[f]
    P = [(c[0] + math.cos(a + q) * 44 * k, c[1] + math.sin(a + q) * 44 * k) for q, k in ((0, 1.08), (.9, .98), (1.7, 1.1), (2.7, .92), (3.6, 1.06), (4.5, .94), (5.4, 1.02))]
    p.shape(P, COL, 9)
    p.stroke(ring_pts(c, 24, 196, 282, 1.0, 6), 13, WHT, .4, .5, .06)
    q = polar(c, a + 1.3, 20)
    p.stroke([q, polar(c, a + 1.7, 32)], 7, INK, .4, .5, .06)
    return p


def crack(f, v):
    """The ball leaves the bat: it is flat for an instant, and the crack of it stands out in front (dir) in three thick
    strokes, a long one and two that do not match."""
    p = Page(330, 250, 220 + 20 * v + f, (96, 125))
    c = p.c
    s = -1 if v else 1
    if f == 0:
        # a baseball, pressed flat: thin the way it goes, bulging out above and below, its seam bent
        q = np.linspace(0, TAU, 20, endpoint=False)
        P = np.c_[c[0] + np.cos(q) * 25 * (1 + .12 * np.cos(q)), c[1] + np.sin(q) * 46 * (1 + .05 * np.sin(3 * q))]
        p.shape(P, WHT, 10)
        p.stroke([(c[0] + 7, c[1] - 33), (c[0] - 4, c[1] - 12), (c[0] - 4, c[1] + 12), (c[0] + 8, c[1] + 33)], 9, COL, .5, .6, .05)
        p.stroke([(c[0] - 20, c[1] - 62 * s), (c[0] - 4, c[1] - 84 * s), (c[0] - 12, c[1] - 104 * s)], 17, INK, .3, .5, .07, .3)
        p.stroke([(c[0] - 18, c[1] + 60 * s), (c[0] - 8, c[1] + 80 * s)], 12, INK, .3, .5, .07, .3)
    elif f == 1:
        for a, r0, r1, w in ((.05, 56, 206, 42), (-.66, 54, 146, 34), (.86, 50, 112, 27)):
            splint(p, a * s, r0, r1, w, INK, .2)
        for a, r0, r1, w in ((.05, 70, 170, 20), (-.66, 66, 118, 15)):
            splint(p, a * s, r0, r1, w, COL)
        p.stroke(ring_pts((c[0] - 6, c[1]), 44, 118 * s, 248 * s, 1.15, 9), 22, INK, .35, .5, .07, .3)
        p.blot((c[0] + 12, c[1]), 30, WHT, .12, 1.25)
    elif f == 2:
        for a, r0, r1, w in ((.06, 130, 222, 27), (-.68, 112, 170, 21), (.9, 92, 128, 15)):
            splint(p, a * s, r0, r1, w, INK, .85)
        splint(p, .02 * s, 146, 196, 9, COL, .4)
        p.stroke(ring_pts((c[0] - 14, c[1]), 54, 150 * s, 216 * s, 1.1, 6), 9, INK, .4, .5, .08, .8)
    else:
        for a, r0, r1, w in ((.07, 186, 222, 11), (-.7, 160, 182, 9)):
            splint(p, a * s, r0, r1, w, INK, .9)
        splint(p, .95 * s, 120, 134, 7, COL, .6)
    return p


def coil(f, v):
    """He is wound up as far as he goes: the air hangs behind the bat's end in hooks. dir = where the end points."""
    p = Page(200, 180, 270 + f, (100, 90), 60)
    c = p.c
    k = (0, .5, 1)[f]
    for r, a0, a1, w, col in ((44, -150, 10, 16, INK), (68, -128, -18, 11, INK), (56, 28, 96, 9, COL))[:3 if f < 2 else 2]:
        t = 52 * k
        p.stroke(ring_pts(c, r * (1 + .16 * k), a0 + t * 1.5, a1 + t, 1.0, 10), w * (1 - .3 * k), col, .7, .2, .07, .2 + .6 * k, 2 if f else 0)
    return p


def dust(f, v):
    """The infield jumps up: dirt thrown out low on both sides, most of it the way he swung (x), and a lot of small
    stuff in it. (0, 0) = the floor."""
    p = Page(436, 236, 290 + f, (190, 194), 100)
    c = p.c
    at = lambda x, y: (c[0] + x, c[1] + y)
    up = lambda x0, y0, x1, y1, x2, y2, w, d=.3, t=3, col=INK: p.stroke([at(x0, y0), at(x1, y1), at(x2, y2)], w, col, .2, .7, .1, d, t)
    if f == 0:
        up(-14, 6, 34, 3, 78, -26, 25)
        up(8, 5, 34, -10, 46, -44, 14)
        up(10, 7, -34, 4, -64, -22, 16)
    elif f == 1:
        up(14, 6, 88, 3, 160, -44, 25, .6)
        up(10, 3, 58, -18, 92, -82, 16, .6)
        up(-10, 6, -62, 2, -112, -36, 18, .6)
        up(2, 2, 8, -26, 0, -62, 8, .6, 0, COL)
        for x, y, r in ((112, -66, 9), (150, -86, 7), (176, -58, 5), (56, -104, 7), (84, -118, 4.4), (-74, -66, 7), (-112, -62, 5), (-40, -84, 5), (24, -92, 4), (128, -30, 5)):
            clod(p, at(x, y), r, x)
    elif f == 2:
        up(92, 5, 146, -2, 190, -40, 13, .95, 2)
        up(84, -52, 104, -84, 112, -116, 8, .9, 2)
        up(-72, 4, -110, -4, -140, -34, 10, .95, 2)
        for x, y, r in ((146, -104, 8), (188, -98, 6), (206, -62, 4), (66, -146, 6), (98, -152, 4), (-96, -94, 6), (-150, -72, 4.4), (-48, -122, 4.4), (22, -128, 3.6), (156, -60, 4.6)):
            clod(p, at(x, y), r, x + 1)
    elif f == 3:
        for x, y, r in ((166, -112, 6.4), (208, -92, 4.6), (72, -154, 5), (-112, -92, 5), (-168, -52, 4), (170, -46, 4), (-56, -126, 3.4)):
            clod(p, at(x, y), r, x + 2)
        up(140, 5, 170, 4, 198, -4, 7, .9, 0)
        up(-104, 5, -124, 4, -146, -2, 6, .9, 0)
    else:
        for x, y, r in ((182, -80, 5), (216, -44, 3.6), (-124, -56, 4), (80, -118, 4)):
            clod(p, at(x, y), r, x + 3)
    return p


def start(f, v):
    """The spikes dig in: dirt goes up behind him in a spray."""
    p = Page(230, 140, 310 + f, (180, 116), 50)
    c = p.c
    at = lambda x, y: (c[0] + x, c[1] + y)
    if f == 0:
        p.stroke([at(4, 6), at(-30, -2), at(-66, -26)], 20, INK, .2, .7, .08, .3, 3)
        p.stroke([at(0, 7), at(-34, 6), at(-62, 0)], 11, INK, .2, .7, .08, .3, 2)
    elif f == 1:
        p.stroke([at(-22, 2), at(-64, -18), at(-112, -52)], 13, INK, .4, .6, .1, .7, 3)
        p.stroke([at(-18, 7), at(-60, 2), at(-100, -10)], 9, INK, .4, .6, .1, .7, 2)
        for x, y, r in ((-88, -62, 7), (-54, -44, 6), (-126, -28, 6), (-118, -76, 4.5), (-38, -26, 4)):
            clod(p, at(x, y), r, x)
    else:
        for x, y, r in ((-112, -78, 6), (-76, -66, 4.6), (-146, -40, 5), (-148, -86, 3.6), (-92, -20, 4)):
            clod(p, at(x, y), r, x)
        p.stroke([at(-66, 7), at(-92, 5)], 6, INK, .5, .5, .1, .7)
    return p


def stop(f, v):
    """He slides the last step in: the dirt he pushes before him stands up like a bow wave and falls over."""
    p = Page(280, 150, 330 + f, (86, 124), 50)
    c = p.c
    at = lambda x, y: (c[0] + x, c[1] + y)
    if f == 0:
        p.stroke([at(-58, 7), at(-10, 8), at(38, 2), at(62, -20)], 20, INK, .5, .3, .08, .3, 2)
        clod(p, at(64, -42), 6, 1)
    elif f == 1:
        p.stroke([at(-66, 8), at(-10, 9), at(50, 5), at(92, -22), at(100, -56)], 23, INK, press=[(0, .1), (.35, .44), (.72, 1), (.9, .6), (1, .1)], rough=.09)
        p.stroke([at(30, 1), at(66, -10), at(84, -34)], 9, OFF, .4, .5, .06)
        for x, y, r in ((112, -76, 7), (82, -74, 5.5), (128, -46, 6), (60, -52, 4.6)):
            clod(p, at(x, y), r, x)
        p.stroke([at(-72, -4), at(-28, -3)], 6, INK, .5, .5, .1, .7)
    else:
        p.stroke([at(24, 8), at(80, 4), at(120, -8)], 11, INK, .5, .5, .1, .8, 3)
        for x, y, r in ((142, -50, 6), (106, -66, 4.6), (160, -22, 5), (128, -84, 3.6), (76, -30, 4)):
            clod(p, at(x, y), r, x)
    return p


BOOK = {"hit": (hit, 5, 2, False), "swing": (small(.92, swing), 4, 2, True), "big": (small(.85, big), 4, 1, True), "tail": (tail, 3, 1, True),
        "shot": (small(.7, shot), 3, 1, False), "crack": (small(.85, crack), 4, 2, False), "coil": (coil, 3, 1, False), "dust": (dust, 5, 1, False),
        "start": (start, 3, 1, False), "stop": (stop, 3, 1, False)}
