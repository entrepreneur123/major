"""권투선수: a padded fist. Everything he does is soft, broad and blunt: leather that is squashed flat, bulges out over its
own edge and splits a seam; short shoves of a loaded brush, chopped off in front and never sharp."""
from brush import *

TINT = (77, 124, 15)
SHOVE = [(0, .1), (.22, .52), (.6, .9), (.93, 1), (1, .8)]          # thin where it comes from, broad and blunt where it ends


def small(p, q):
    """Kept at q of its size: a drawing that is never seen large needs no more."""
    d = p.done
    p.c = (p.c[0] * q, p.c[1] * q)
    p.r *= q
    p.done = lambda k=1.0: d(k * q)
    return p


def soft(pts, n=110):
    """A closed line through the points without a corner in it: something stuffed."""
    P = np.asarray(pts, float)
    k = len(P)
    o = []
    for i in range(k):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % k], P[(i + 2) % k]
        t = np.linspace(0, 1, max(4, n // k), endpoint=False)[:, None]
        o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(o)


def shove(p, a, b, w, col=INK, dry=0.0, bow=0.0, line=None):
    """A short stroke from a to b, blunt at b."""
    m = ((a[0] + b[0]) / 2 - (b[1] - a[1]) * bow, (a[1] + b[1]) / 2 + (b[0] - a[0]) * bow)
    p.stroke([a, m, b], w, col, press=SHOVE, rough=.09, dry=0, line=line, lw=5, n=50)
    if dry > 0:                                                       # its tail was dry: the paper shows between the hairs
        for _ in range(int(2 + w * dry * .22)):
            z = p.rng.uniform(-.42, .42) * w
            u0, u1 = p.rng.uniform(-.1, .25), p.rng.uniform(.4, .8)
            n = (-(b[1] - a[1]), b[0] - a[0])
            l = math.hypot(*n) or 1
            q = [(a[0] + (b[0] - a[0]) * u + n[0] / l * z, a[1] + (b[1] - a[1]) * u + n[1] / l * z) for u in (u0, (u0 + u1) / 2, u1)]
            p.stroke(q, p.rng.uniform(2.4, 5.2), OFF, .3, .5, n=30)


def stitches(p, pts, n, l, w, col=INK, skip=()):
    """Thread across a seam: short and uneven, one or two are missing."""
    c = curve(pts, 60)
    for i in range(n):
        if i in skip:
            continue
        k = int(59 * (i + .5 + p.rng.uniform(-.16, .16)) / n)
        t = c[min(59, k + 1)] - c[max(0, k - 1)]
        t = t / max(1e-6, np.hypot(*t))
        m = np.array([-t[1], t[0]]) * l * p.rng.uniform(.75, 1.2) / 2 + t * l * p.rng.uniform(.0, .3)
        p.stroke([c[k] - m, c[k] + m], w, col, .3, .4, n=16)


def tear(p, end, a, w, deep, n=5):
    """The end of a broad stroke is hair: n tongues of paper are cut into it. end = its middle, a = the way it was going."""
    d, m = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    z = -.56
    while z < .56:
        k = p.rng.uniform(.06, .2)
        l = deep * p.rng.choice((.25, .6, 1.0, 1.5)) * p.rng.uniform(.8, 1.2)
        q = [(12, z), (12, z + k), (-l * .5, z + k * .8), (-l, z + k * p.rng.uniform(.3, .7)), (-l * .4, z + k * .15)]
        p.poly([(end[0] + d[0] * u + m[0] * v * w, end[1] + d[1] * u + m[1] * v * w) for u, v in q], OFF)
        z += k + p.rng.uniform(.03, .24)


def dab(p, a, b, w, fill=COL, lw=7.0, deep=0.0, n=4, bow=0.0, shine=True, thin=.55, fat=0.0, hair=0):
    """One dab of a broad soft brush from a to b: round-shouldered and blunt where it was set down hard (b), its hair apart
    where it came from. fat = how much it wells out right behind its front."""
    d = np.array(b, float) - np.array(a, float)
    L = float(np.hypot(*d))
    d /= L
    m = np.array([-d[1], d[0]])
    if m[1] < 0:
        m = -m
    R = p.rng.uniform
    c = curve([a, ((a[0] + b[0]) / 2 + m[0] * bow * L, (a[1] + b[1]) / 2 + m[1] * bow * L), b], 48)
    u = np.linspace(0, 1, 48)
    hw = np.interp(u, [0, .25, .62, .86, 1], [thin, .8, .96, 1 + fat, .9 + fat]) * w / 2
    up = hw * (1 + .05 * noise1(p.rng, 48, 9))
    dn = hw * (1 + .05 * noise1(p.rng, 48, 9))
    f = (d * w * R(.05, .12), d * w * R(.0, .08))
    P = list(c - m * up[:, None]) + [c[-1] - m * hw[-1] * .5 + f[0], c[-1] + m * hw[-1] * .5 + f[1]] + list((c + m * dn[:, None])[::-1])
    # the contour is laid with the same pull: heavy round the front and below, thin along the back of it, gone at its tail
    e = lw * np.interp(u, [0, .3, .75, 1], [.12, .55, 1, 1])
    k = P[48:50]
    o = list(c - m * (up + e * .8)[:, None]) + [k[0] + d * lw - m * lw * .5, k[1] + d * lw * 1.25 + m * lw * .5] + list((c + m * (dn + e * 1.5)[:, None])[::-1])
    p._fat(o, lw * .18, INK)
    p.poly(P, fill)
    if hair:                                                                    # it was not wet all through: long thin lanes of paper in it
        for _ in range(hair):
            i0 = int(R(0, .4) * 47)
            i1 = min(46, i0 + int(R(.25, .6) * 47))
            z = R(-.8, .8)
            q = c[i0:i1] + m * (hw[i0:i1] * z)[:, None]
            if len(q) > 5:
                p.stroke([q[0], q[len(q) // 2], q[-1]], w * R(.05, .1), OFF, .2, .6, .1, n=40)
    if shine:
        q = [c[int(47 * k)] - m * hw[int(47 * k)] * .42 for k in (R(.3, .4), .6, R(.76, .86))]
        p.stroke(q, w * .17, WHT if fill == COL else COL, .4, .5, .1, n=30)
    if deep:
        o = c[0] - d * lw * 2.2
        e = m * (w * .8 + 2 * lw)
        p.poly([o - e, o + e, c[0] + d * lw * R(.4, 1.6) + e, c[0] + d * lw * R(-.4, .8) - e], OFF)      # (open behind: no line closes it)
        tear(p, c[0] - d * lw, math.atan2(-d[1], -d[0]), w * thin * 1.5 + 2 * lw, deep, n)
    return c


# --- a blow lands ------------------------------------------------------------------------------------------------

def flat(p, c, k, sq, m, fill=COL, cuff=WHT, lw=7.5, a=0.0):
    """A glove that has just run into something, looking to +x: its front is a wall, what was in it wells out over the edge
    above and below, the wrist is pushed into it. k = half its height, sq = how deep it still is, m = -1: thumb below."""
    ca, sa = math.cos(a), math.sin(a)
    R = p.rng.uniform

    def at(*P):
        o = []
        for x, y in P:
            x, y = (x * sq + R(-.012, .012)) * k, (y + R(-.012, .012)) * m * k
            o.append((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca))
        return o
    p.shape(at((-1.0, -.38), (-1.52, -.46), (-1.62, .04), (-1.5, .43), (-.96, .4)), cuff, lw * .9)
    p.stroke(at((-1.3, -.38), (-1.38, .02), (-1.28, .38)), lw * .7, INK, .3, .4, n=24)
    # the body of it: two unequal bulges, dead straight in front
    top = curve(at((-1.12, -.1), (-1.06, -.44), (-.62, -.82), (.1, -1.0), (.72, -.94), (.98, -.72)), 40)
    front = curve(at((.98, -.72), (1.0, -.3), (.97, .3), (1.0, .66)), 14)
    low = curve(at((1.0, .66), (.82, .92), (.24, .96), (-.5, .76), (-1.02, .42), (-1.12, -.1)), 40)
    o = np.vstack([top, front, low])
    p._fat(o + np.array([lw * .5, lw * .5]), lw, INK)
    p.shape(o, fill, lw)
    if fill == WHT:                                    # its shade: one broad band that follows the lower bulge up to the wall
        p.stroke(at((-.96, .1), (-.66, .46), (.04, .74), (.72, .72), (.86, .4)), k * .3, COL, press=[(0, .3), (.4, .9), (.75, 1), (1, .35)], rough=.1, n=60)
    # the thumb lies across it, squeezed as flat as the rest
    p.shape(soft(at((-.56, -.5), (-.34, -.86), (.3, -1.06), (.8, -.94), (.88, -.7), (.5, -.54), (.0, -.5))), fill, lw * .9)
    lit, dark = (WHT, INK) if fill == COL else (COL, INK)
    p.stroke(at((-.22, -.76), (.16, -.88), (.52, -.86)), lw * 1.2, lit, .4, .5, n=20)
    if fill == COL:
        p.stroke(at((-.7, .34), (-.3, .6), (.2, .72)), lw * 1.6, lit, .4, .5, n=20)
    # folds where it is pressed together
    for y, x0, x1 in ((-.24, .12, .8), (.1, -.2, .82), (.44, .3, .82)):
        p.stroke(at((x0, y), ((x0 + x1) / 2, y + .05), (x1, y)), lw * .95, dark, .7, .15, n=24)


def hit(f, v):
    """The padded fist itself, as large as it feels: it runs into him and is squashed flat · as flat as it gets, leather
    welling out above and below, three short shoves driven on past it · it springs back round, the shoves go on, drier ·
    their rags · scraps."""
    p = Page(330, 320, 40 * v + f, (150, 160))
    x, y = p.c
    s = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * s)

    def P(*k):
        return [q(*i) for i in k]
    if f == 0:
        for b, l, w in ((-34, 52, 13), (6, 66, 18), (40, 38, 11)):
            shove(p, q(-62 - l, b * .8), q(-56, b), w, INK, .8)
        flat(p, q(2, 0), 62, .76, s, WHT, COL, a=-.05 * s)
    elif f == 1:
        for (a0, b0, a1, b1, w) in ((66, -78, 116, -118, 23), (76, -16, 146, -26, 30), (66, 78, 88, 104, 15)):
            shove(p, q(a0, b0), q(a1, b1), w, INK, .35)
        dab(p, q(16, -108), q(34, -140), 17, WHT, 5.4, 0, shine=False)
        dab(p, q(8, 112), q(18, 136), 14, COL, 5, 0, shine=False)
        flat(p, q(-6, 0), 88, .6, s, WHT, COL, a=-.03 * s)
    elif f == 2:
        for (a0, b0, a1, b1, w) in ((88, -96, 136, -132, 15), (92, -20, 164, -32, 20), (82, 92, 102, 116, 10)):
            shove(p, q(a0, b0), q(a1, b1), w, INK, 1.0)
        dab(p, q(22, -116), q(38, -140), 14, WHT, 5, 8, shine=False)
        dab(p, q(16, 118), q(26, 138), 11, COL, 4.6, 0, shine=False)
        _glove(p, q(-34, 2), 58, .1 * s, WHT, COL, 6.6, squash=1.12, down=v == 1)
        for b, l, w in ((-20, 40, 12), (20, 52, 14)):
            shove(p, q(34 + l, b * 1.5), q(34, b * 1.3), w, INK, 1.0)
    elif f == 3:
        dab(p, q(34, -112), q(74, -134), 21, COL, 5.5, 14, shine=False)
        dab(p, q(66, -40), q(118, -48), 25, COL, 5.5, 20, shine=False)
        dab(p, q(58, 36), q(86, 42), 16, WHT, 5, 8, shine=False)
        dab(p, q(56, 92), q(92, 112), 14, COL, 5, 12, shine=False)
        shove(p, q(136, -12), q(170, -14), 16, INK, 1.0)
        shove(p, q(122, -92), q(144, -102), 11, INK, .8)
        p.stroke(P((-44, 8), (-72, 12)), 9, INK, .1, .9, n=20)
    else:
        dab(p, q(92, -130), q(106, -136), 11, COL, 4.4, 0, shine=False)
        dab(p, q(116, -54), q(130, -56), 10, COL, 4.4, 0, shine=False)
        p.stroke(P((112, 42), (130, 44)), 9, INK, .4, .5, n=18)
        p.stroke(P((78, 108), (90, 116)), 8, INK, .4, .5, n=18)
    return p


# --- his feet: rubber soles on boards, always two ----------------------------------------------------------------------

def start(f, v):
    """Both soles shove off at once: two flat dabs thrown back, the one over the other, and gone."""
    p = Page(212, 132, 300 + 100 * v + f, (140, 92), 68)
    x, y = p.c
    m = 1 if v == 0 else .8
    if f == 0:
        dab(p, (x + 30, y - 2), (x - 10, y - 10 * m), 20, COL, 5, 10, 3, shine=False)
        shove(p, (x + 40, y + 6), (x - 22, y + 4), 14, INK, .5)
    elif f == 1:
        dab(p, (x + 6, y - 6), (x - 44, y - 26 * m), 21, COL, 5, 22, 4, bow=.06)
        dab(p, (x - 18, y - 36 * m), (x - 38, y - 60 * m), 12, WHT, 4.4, 6, 2, shine=False)
        shove(p, (x + 4, y + 6), (x - 66, y + 2), 14, INK, .9)
    else:
        dab(p, (x - 54, y - 30 * m), (x - 78, y - 44 * m), 15, COL, 4.6, 12, 3, shine=False)
        shove(p, (x - 66, y + 1), (x - 98, y - 3), 9, INK, .8)
        p.stroke([(x - 48, y - 68 * m), (x - 56, y - 76 * m)], 7, INK, .3, .6, n=16)
    return p


def stop(f, v):
    """Both feet come down flat: two skids side by side, one longer than the other, and what they push up before them."""
    p = Page(222, 142, 500 + 100 * v + f, (80, 96), 68)
    x, y = p.c
    m = 1 if v == 0 else 1.2
    if f == 0:
        shove(p, (x - 34, y - 8), (x + 20, y - 9), 12, INK, .3)
        shove(p, (x - 22, y + 9), (x + 44, y + 8), 17, INK, .4)
        dab(p, (x + 48, y + 4), (x + 62, y - 22 * m), 21, COL, 5, 0, shine=False)
    elif f == 1:
        shove(p, (x - 16, y - 8), (x + 26, y - 9), 11, INK, .9)
        shove(p, (x + 2, y + 9), (x + 56, y + 8), 15, INK, .9)
        dab(p, (x + 58, y - 2), (x + 72, y - 50 * m), 24, COL, 5.4, 14, 4, bow=-.06)
        dab(p, (x + 82, y + 2), (x + 112, y - 18), 17, WHT, 5, 8, 3, shine=False)
    else:
        dab(p, (x + 76, y - 42 * m), (x + 84, y - 66 * m), 15, COL, 4.6, 10, 3, shine=False)
        shove(p, (x + 106, y - 12), (x + 124, y - 20), 10, INK)
        p.stroke([(x + 14, y + 9), (x + 42, y + 8)], 9, INK, .3, .6, dry=1, n=30)
    return p


def miss(f, v):
    """He slipped it: what went by runs over his bent back in two broad pulls that part and close again behind him."""
    p = Page(250, 170, 700 + 100 * v + f, (118, 92), 78)
    x, y = p.c
    s = 1 if v == 0 else -1

    def P(*k):
        return [(x + a, y + b * s) for a, b in k]
    if f == 0:
        p.stroke(P((-104, -8), (-50, -34), (4, -52), (44, -44)), 25, INK, press=SHOVE, rough=.08, n=60)
        p.stroke(P((-70, -20), (-30, -40), (8, -51), (36, -46)), 9, WHT, press=SHOVE, n=50)
        p.stroke(P((-84, 22), (-40, 40), (-4, 44)), 13, COL, press=SHOVE, rough=.08, n=50)
    elif f == 1:
        p.stroke(P((-52, -40), (0, -60), (56, -50), (100, -20)), 22, INK, press=SHOVE, rough=.1, dry=.7, n=60)
        p.stroke(P((-10, -58), (44, -53), (88, -26)), 8, WHT, press=SHOVE, n=50)
        p.stroke(P((-30, 46), (24, 52), (74, 32)), 13, COL, press=SHOVE, rough=.1, line=INK, lw=4, n=50)
    else:
        p.stroke(P((56, -50), (92, -30), (116, -4)), 13, INK, press=SHOVE, dry=1, n=40)
        p.stroke(P((62, 38), (92, 22)), 11, COL, press=SHOVE, line=INK, lw=3.6, n=30)
        p.stroke(P((20, -66), (36, -64)), 7, INK, .3, .6, n=16)
    return p


# --- the way of a blow -------------------------------------------------------------------------------------------------

def jab(f, v):
    """The straight way of a fist, laid from the shoulder to the glove: leather-coloured, broad and blunt in front, its hair
    apart behind · it opens into two pulls · the last of it, close behind the glove."""
    p = Page(250, 78, 900 + 100 * v + f)
    L, m = 250, 39 + (3 if v else -3)
    if f == 0:
        dab(p, (24, m + 2), (L - 24, m), 50, COL, 6.5, 84, 6, thin=.5, shine=False, hair=6)
        p.stroke([(76, m - 11), (140, m - 13), (212, m - 12)], 9, WHT, .3, .5, .1, dry=.4, n=50)
        p.stroke([(110, m + 15), (170, m + 15), (222, m + 13)], 6, INK, .5, .3, .1, n=40)
    elif f == 1:
        dab(p, (92, m - 14), (L - 20, m - 13), 22, COL, 5.4, 50, 4, thin=.4, hair=3)
        dab(p, (58, m + 15), (L - 34, m + 14), 18, WHT, 5, 36, 3, thin=.5, shine=False)
        p.stroke([(20, m - 6), (70, m - 5)], 6, INK, .2, .7, n=24)
    else:
        dab(p, (164, m - 12), (L - 24, m - 13), 14, COL, 4.6, 20, 3, shine=False)
        shove(p, (116, m + 14), (196, m + 13), 11, INK, .9)
    return p


def swing(f, v):
    """The way round of a hook or an uppercut: one heavy padded pull with a round shoulder in front, a thin one inside it ·
    dry, they part · rags · the front of it."""
    p = Page(330, 92, 1100 + 100 * v + f)
    L, m = 330, 46
    y1, y2 = (m - 9, m + 26) if v == 0 else (m + 8, m - 27)
    if f == 0:
        dab(p, (30, y1), (L - 30, y1), 52, COL, 7, 110, 6, thin=.3, fat=.06, shine=False, hair=7)
        p.stroke([(120, y1 - 12), (200, y1 - 14), (286, y1 - 13)], 10, WHT, .4, .4, .1, dry=.3, n=50)
        p.stroke([(158, y1 + 13), (220, y1 + 14), (290, y1 + 11)], 6.5, INK, .5, .3, .1, n=40)
        shove(p, (96, y2), (226, y2), 15, INK, .8)
    elif f == 1:
        dab(p, (92, y1 - 2), (L - 20, y1 - 3), 37, COL, 6.5, 96, 6, thin=.25, hair=6)
        dab(p, (150, y2 - 1), (258, y2), 15, WHT, 5, 26, 3, thin=.4, shine=False)
    elif f == 2:
        dab(p, (196, y1 - 9), (L - 18, y1 - 11), 21, COL, 5.6, 56, 4, thin=.3, shine=False, hair=3)
        shove(p, (168, y1 + 13), (292, y1 + 12), 13, INK, 1.0)
        shove(p, (222, y2 + 1), (262, y2), 9, INK, .6)
    else:
        dab(p, (270, y1 - 10), (L - 16, y1 - 12), 13, COL, 4.8, 12, 3, shine=False)
        shove(p, (252, y1 + 12), (296, y1 + 11), 8, INK, .9)
    return p


def straight(f, v):
    """The last straight: four fingers' breadth of brush driven through at once and stopped dead · the four of them part,
    each as far as it can · dry · rags."""
    p = Page(380, 138, 1400 + f)
    L, m = 380, 68
    if f == 0:
        dab(p, (40, m + 4), (L - 26, m), 106, COL, 9.5, 170, 9, thin=.36, shine=False, hair=9)
        for y, x0, w in ((-24, 190, 9), (3, 150, 10), (29, 210, 8)):
            p.stroke([(x0, m + y * .8), (290, m + y), (L - 34, m + y)], w, INK, .6, .1, .08, n=40)
        p.stroke([(150, m - 34), (230, m - 38), (320, m - 38)], 11, WHT, .3, .5, .1, dry=.4, n=40)
        p.stroke([(220, m + 16), (280, m + 15), (326, m + 15)], 7, WHT, .3, .5, .1, n=40)
    elif f == 1:
        for y, x0, x1, w, c in ((43, 196, 326, 19, COL), (-41, 150, 344, 26, COL), (16, 120, 352, 25, WHT), (-12, 70, 366, 30, COL)):
            dab(p, (x0, m + y * .86), (x1, m + y), w, c, 6.5, 70, 4, thin=.4, hair=3)
    elif f == 2:
        for y, x0, x1, w, c in ((44, 266, 330, 13, COL), (-43, 236, 350, 18, COL), (17, 262, 356, 16, WHT)):
            dab(p, (x0, m + y), (x1, m + y), w, c, 5.6, 50, 3, thin=.4, shine=False, hair=2)
        shove(p, (180, m - 11), (366, m - 13), 19, INK, 1.0)
        shove(p, (120, m + 30), (200, m + 32), 10, INK, 1.0)
    else:
        dab(p, (310, m - 44), (352, m - 46), 13, COL, 5, 14, 3, shine=False)
        shove(p, (290, m - 12), (366, m - 13), 11, INK, 1.0)
        dab(p, (322, m + 18), (352, m + 18), 10, WHT, 4.6, 8, 2, shine=False)
    return p


# --- gloves -----------------------------------------------------------------------------------------------------------

def _glove(p, c, k, a, fill=COL, cuff=WHT, lw=7.0, squash=1.0, down=False):
    """A boxing glove, k px from its middle to its knuckles, looking along a: side on, the thumb on top (or below: down)."""
    m = -1 if down else 1
    ca, sa = math.cos(a), math.sin(a)
    R = p.rng.uniform

    def at(*P):
        return [(c[0] + (x * squash * ca - m * y * sa) * k, c[1] + (x * squash * sa + m * y * ca) * k) for x, y in ((x + R(-.03, .03), y + R(-.03, .03)) for x, y in P)]
    p.shape(at((-.5, -.42), (-1.12, -.5), (-1.2, .1), (-1.08, .5), (-.46, .44)), cuff, lw * .92)
    p.stroke(at((-.82, -.4), (-.86, 0), (-.8, .42)), lw * .7, INK, .3, .4, n=24)
    p.shape(soft(at((-.62, -.4), (-.2, -.74), (.42, -.74), (.92, -.42), (1.04, .1), (.82, .58), (.24, .76), (-.36, .66), (-.68, .28))), fill, lw)
    p.shape(soft(at((-.42, -.52), (-.24, -.86), (.2, -.98), (.66, -.86), (.8, -.6), (.56, -.42), (.1, -.36))), fill, lw * .9)
    p.stroke(at((-.2, -.66), (.1, -.76), (.36, -.74)), lw * .9, WHT if fill == COL else COL, .4, .5, n=20)
    p.stroke(at((.62, -.36), (.8, -.02), (.7, .34)), lw * .85, INK, .4, .5, n=24)
    p.stroke(at((-.3, .3), (-.02, .48), (.24, .5)), lw * 1.2, WHT if fill == COL else COL, .4, .5, n=20)


def fist(f, v):
    """A glove of the shower, seen three ways: they come so fast that no two look alike."""
    p = Page(154, 118, 1700 + f, (98, 59), 40)
    c = p.c
    shove(p, (c[0] - 82, c[1] + (6, -8, 2)[f]), (c[0] - 26, c[1] + (3, -4, 1)[f]), (24, 20, 27)[f], INK, .9)
    if f == 0:
        _glove(p, c, 36, -.06, WHT, COL, 5.6, squash=1.12)
    elif f == 1:
        _glove(p, c, 36, .12, WHT, COL, 5.6, squash=.9, down=True)
    else:
        _glove(p, c, 35, .22, COL, WHT, 5.6, squash=.94)
    return p


def fly(f, v):
    """The great glove on its way by itself, three drawings that take turns: it pumps, and drags its own colour behind."""
    p = Page(270, 176, 1800 + f, (188, 90), 60)
    x, y = p.c
    k = (1.12, .98, 1.05)[f]
    for i, (dy, l, w) in enumerate((((-34, 78, 17), (4, 150, 26), (36, 96, 15)), ((-30, 110, 15), (-2, 122, 28), (38, 66, 18)), ((-38, 92, 18), (8, 138, 22), (30, 118, 14)))[f]):
        if i == 1:
            dab(p, (x - l, y + dy), (x - 44, y + dy * .6), w, WHT, 5.6, 40, 4, thin=.5, shine=False)
        else:
            shove(p, (x - l, y + dy), (x - 34, y + dy * .8), w, INK, .9)
    _glove(p, (x, y), 56, (-.05, .05, 0)[f], COL, WHT, 8, squash=k)
    return p


def full(f, v):
    """Now the gloves are warm: three fat little dabs jump off the knuckles (up = +y back, drawn to +x)."""
    p = Page(140, 136, 1900 + f, (40, 68), 40)
    x, y = p.c
    k = (0, 12, 26)[f]
    w = (13, 12, 8)[f]
    for a, r, l, c in ((-.86, 26, 20, COL), (.02, 32, 30, WHT), (.8, 25, 15, COL)):
        p0, p1 = polar((x, y), a, r + k), polar((x, y), a, r + k + l * (1, 1, .5)[f])
        dab(p, p0, p1, w * (1.1 if c == WHT else .9), c, 4.4, 0 if f == 0 else 8, 2, shine=False)
    return p


def torn(p, c, k, a, front, lw=7.0):
    """One half of a glove that was torn across: the front one is the knuckles and the thumb, the other one still has its
    cuff. The torn side is a ragged line, and the padding hangs out of it."""
    ca, sa = math.cos(a), math.sin(a)
    R = p.rng.uniform

    def at(*P):
        return [(c[0] + (x * ca - y * sa) * k, c[1] + (x * sa + y * ca) * k) for x, y in ((x + R(-.02, .02), y + R(-.02, .02)) for x, y in P)]

    def wad(*P):
        p.shape(soft(at(*P)), WHT, lw * .75)
    if front:
        wad((-.02, -.5), (.24, -.66), (.42, -.36), (.3, -.02), (.42, .3), (.16, .62), (-.12, .44), (.0, .1), (-.2, -.16))
        o = list(curve(at((.2, -.72), (.62, -.7), (.94, -.36), (1.04, .1), (.82, .58), (.26, .76)), 40)) + at((.42, .46), (.12, .3), (.36, .08), (.1, -.14), (.4, -.36))
        p.shape(o, COL, lw)
        p.shape(soft(at((.0, -.5), (.06, -.84), (.42, -.98), (.78, -.84), (.86, -.58), (.56, -.42), (.24, -.36))), COL, lw * .9)
        p.stroke(at((.2, -.7), (.44, -.8), (.64, -.72)), lw * .9, WHT, .4, .5, n=20)
        p.stroke(at((.76, -.26), (.86, .06), (.72, .36)), lw * 1.3, WHT, .4, .5, n=20)
    else:
        wad((-.2, -.5), (.1, -.6), (.34, -.34), (.2, -.06), (.4, .22), (.14, .56), (-.2, .5))
        p.shape(at((-.5, -.42), (-1.12, -.5), (-1.2, .1), (-1.08, .5), (-.46, .44)), WHT, lw * .92)
        p.stroke(at((-.84, -.4), (-.88, 0), (-.82, .42)), lw * .7, INK, .3, .4, n=24)
        o = list(curve(at((.02, .72), (-.36, .66), (-.68, .28), (-.66, -.34), (-.24, -.74), (.1, -.76)), 40)) + at((-.06, -.48), (.2, -.3), (-.08, -.06), (.16, .16), (-.12, .4))
        p.shape(o, COL, lw)
        p.stroke(at((-.46, -.34), (-.28, -.54), (-.08, -.6)), lw * 1.2, WHT, .4, .5, n=20)


def tuft(p, c, r, a, lw=5.0):
    """A bit of the padding: pulled out, thin at one end."""
    ca, sa = math.cos(a), math.sin(a)
    p.shape(soft([(c[0] + (x * ca - y * sa) * r, c[1] + (x * sa + y * ca) * r) for x, y in ((-1.3, .24), (-.62, -.5), (-.1, -.3), (.36, -.76), (1.0, -.3), (.7, .1), (.86, .56), (.1, .5), (-.4, .72))]), WHT, lw)


def burst(f, v):
    """The old skin of the gloves cannot hold him any more: it bulges and the seam gapes · it is off, in two halves,
    its padding with them · they turn over · scraps."""
    p = Page(300, 300, 2000 + f)
    x, y = p.c
    if f == 0:
        _glove(p, (x - 6, y + 6), 70, -.22, lw=8.5, squash=.94)
        for q, w in (([(x - 14, y - 88), (x + 4, y - 56), (x - 12, y - 28), (x + 8, y + 2), (x - 4, y + 28)], 19), ([(x + 74, y + 26), (x + 40, y + 22), (x + 14, y + 30)], 13)):
            p.stroke(q, w + 13, INK, .05, .9, .16, n=50)
            p.stroke(q, w, WHT, .05, .8, .16, n=50)
        shove(p, (x + 62, y - 62), (x + 92, y - 92), 17, INK, .3)
        shove(p, (x - 70, y + 40), (x - 104, y + 58), 14, INK, .3)
    elif f < 3:
        g = f - 1
        torn(p, (x + 30 + 34 * g, y - 42 - 25 * g), 66 - 8 * g, -.62 - .85 * g, True, 7.5 - g)
        torn(p, (x - 34 - 32 * g, y + 34 + 30 * g), 62 - 8 * g, -.2 - .8 * g, False, 7.5 - g)
        tuft(p, (x - 48 - 26 * g, y - 62 - 18 * g), 17 - 2 * g, 3.7 + .8 * g)
        tuft(p, (x + 62 + 30 * g, y + 46 + 22 * g), 20 - 3 * g, .5 + .9 * g)
        for a, r0, r1, w in ((-1.75, 76, 122, 17), (.12, 84, 128, 14), (1.45, 72, 104, 12)):
            shove(p, polar((x, y), a, r0 + 20 * g), polar((x, y), a, r1 + 14 * g), w - 5 * g, INK, .4 + .5 * g)
    else:
        torn(p, (x - 96, y + 92), 30, -1.9, False, 5)
        tuft(p, (x + 108, y + 78), 12, 2.4, 4.6)
        tuft(p, (x - 86, y - 84), 9, 5.0, 4.4)
        dab(p, (x + 82, y - 96), (x + 98, y - 112), 13, COL, 4.6, 0, shine=False)
        shove(p, polar((x, y), -1.75, 118), polar((x, y), -1.75, 138), 8, INK, .8)
    return p


def rope(f, v):
    """The ring's rope, thrown out along the floor: twisted from three · slack, it kicks · it frays · ends of it."""
    p = Page(470, 60, 2200 + f)
    L, m = 470, 30
    if f < 2:
        A = (3, 9)[f]
        X = np.linspace(-6, L + 6, 26)
        q = [(a, m + A * math.sin(a / L * TAU * (2, 3)[f]) + p.rng.uniform(-1, 1)) for a in X]
        w = (27, 21)[f]
        flat = [(0, 1), (1, 1)]
        p.stroke([(a, b + 2) for a, b in q], w + 13, INK, press=flat, rough=.04, n=200)
        p.stroke(q, w, COL, press=flat, rough=.05, n=200)
        a = 4
        i = 0
        while a < L - 10:                                                        # its strands lie across it, aslant and never even
            b = m + A * math.sin(a / L * TAU * (2, 3)[f])
            s = p.rng.uniform(12, 17)
            p.stroke([(a - s * .5, b + w * .5), (a, b + p.rng.uniform(-2, 2)), (a + s * .6, b - w * .5)], 5.4, INK, .3, .3, n=16)
            if i % 3 == 1:
                p.stroke([(a + 5, b + w * .28), (a + 14, b - w * .2)], 6, WHT, .4, .4, n=14)
            a += p.rng.uniform(19, 31)
            i += 1
    elif f == 2:
        for a, b, dy in ((0, 96, 2), (128, 214, -7), (238, 356, 5), (392, L, -3)):
            dab(p, (a + 10, m + dy), (b - 10, m - dy), 14, COL, 5, 22, 3, thin=.8, shine=False)
        for a in (110, 222, 370):
            p.stroke([(a - 4, m - 14), (a + 12, m - 19)], 5, INK, .3, .6, n=14)
    else:
        for a, dy, c in ((40, 4, COL), (176, -8, WHT), (300, 6, COL), (420, -4, COL)):
            dab(p, (a, m + dy), (a + 24, m + dy * .4), 9, c, 4.4, 6, 2, shine=False)
    return p


BOOK = {
    "hit": (lambda f, v: small(hit(f, v), .68), 5, 2, False),
    "start": (lambda f, v: small(start(f, v), .66), 3, 2, False),
    "stop": (lambda f, v: small(stop(f, v), .66), 3, 2, False),
    "miss": (lambda f, v: small(miss(f, v), .66), 3, 2, False),
    "jab": (jab, 3, 2, True),
    "swing": (swing, 4, 2, True),
    "straight": (straight, 4, 1, True),
    "fist": (fist, 3, 1, False),
    "fly": (fly, 3, 1, False),
    "full": (full, 3, 1, False),
    "burst": (lambda f, v: small(burst(f, v), .7), 4, 1, False),
    "rope": (rope, 4, 1, True),
}
