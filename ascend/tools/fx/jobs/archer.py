"""궁수: arrows and feathers. What he hits is gone THROUGH: a needle stands out on the far side of the body. Everything
the air does round his shots, it does with feathers: the great arrow drags one behind it as long as a man."""
from brush import *

TINT = (10, 125, 60)


def kept(fn, k):
    """The same drawings, kept k times as large in the picture (for what the game never shows big)."""
    def g(f, v):
        p = fn(f, v)
        d = p.done
        p.done = lambda q=1.0: d(q * k)
        p.c, p.r = (p.c[0] * k, p.c[1] * k), p.r * k
        return p
    return g


def turn(pts, c, a):
    ca, sa = math.cos(a), math.sin(a)
    return [(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca) for x, y in pts]


def feather(p, q, a, l, w, fill=COL, lw=4.6, bend=.12, cuts=(.42, .74), low=.7, quill=True):
    """A feather, its foot at q, pointing along a: long and narrow, a bare quill, one side of the vane broader than the other,
    torn into locks where `cuts` says, the end blunt."""
    R = p.rng.uniform
    l, w = l * 1.42, w * .74

    def mid(u):
        return (u * l, -math.sin(u * math.pi) * bend * l)

    def vane(sg, wd, cut):
        out = []
        for u in np.linspace(.26, 1.0, 15):
            t = (u - .26) / .74
            k = min(1.0, (t / .22)) ** .7 * (1.0 if t < .7 else math.cos((t - .7) / .3 * 1.32) ** .8)
            x, y = mid(u)
            for c0 in cut:
                if abs(u - c0) < .0266:
                    X, Y = mid(u - .15)
                    out += [(x - .05 * l, y + sg * wd * k * 1.1), (X + .03 * l, Y + sg * wd * .1), (x + .02 * l, y + sg * wd * k * .84)]
                    break
            else:
                out.append((x, y + sg * wd * k * R(.94, 1.06)))
        return out
    top = vane(-1, w, cuts)
    bot = vane(1, w * low, (cuts[0] + .16,) if len(cuts) else ())
    p.stroke(turn([(-.02 * l, .03 * l), mid(.14), mid(.34)], q, a), lw * 1.5, INK, .2, .1, .03, n=30)
    p.poly_ink(turn([mid(.24)] + top + bot[::-1], q, a), fill, lw)
    if quill:
        p.stroke(turn([mid(.2), mid(.45), mid(.86)], q, a), lw * .9, INK, .1, .5, .03, n=40)


def head(p, q, a, l, w, fill=INK, lw=0.0):
    """An arrowhead, its point at q."""
    P = turn([(0, 0), (-l, -w), (-l * .72, -w * .1), (-l * .98, w * .92)], q, a)
    p.poly_ink(P, fill, lw) if lw else p.poly(P, fill)


def needle(p, pts, w, core=True):
    """What went through: thick where it comes out of the body, then nothing but a point."""
    p.stroke(pts, w, INK, press=[(0, .3), (.08, .82), (.22, 1), (.55, .62), (.85, .24), (1, 0)], rough=.05)
    if core:
        a, b = np.array(pts[0], float), np.array(pts[-1], float)
        p.stroke([tuple(a + (b - a) * .07), tuple(a + (b - a) * .7)], w * .46, COL, press=[(0, .3), (.25, 1), (.7, .6), (1, 0)], rough=.05)
        p.stroke([tuple(a + (b - a) * .1 + (0, -w * .1)), tuple(a + (b - a) * .42 + (0, -w * .07))], w * .13, WHT, .3, .6, n=30)


def hit(f, v):
    """the head bites · it is through, out on the far side, a V of strokes where it went in · longer, thinner, on its way · hairs and a feather · scraps"""
    p = Page(446, 276, 40 * v + f, (142, 138))
    x, y = p.c
    s = -1 if v else 1
    if f == 0:
        head(p, (x + 66, y - 4 * s), -.05 * s, 84, 31)
        head(p, (x + 44, y - 3 * s), -.05 * s, 40, 13, WHT)
        p.stroke([(x - 14, y - 7 * s), (x - 56, y - 26 * s)], 15, INK, .2, .7)
        p.stroke([(x - 16, y + 8 * s), (x - 48, y + 19 * s)], 11, INK, .2, .7)
    elif f == 1:
        needle(p, [(x - 8, y + 3 * s), (x + 96, y - 3 * s), (x + 268, y - 10 * s)], 47)
        # torn open where it came out: short teeth, thrown forward
        for a, r, w in ((-.95, 66, 19), (-.52, 84, 13), (.62, 78, 17), (1.12, 52, 13)):
            p.dash(a * s, 22, r, w, INK, (x + 12, y))
        # the V where it went in
        p.stroke([(x - 14, y - 6 * s), (x - 52, y - 27 * s), (x - 96, y - 62 * s)], 24, INK, .16, .8)
        p.stroke([(x - 18, y + 7 * s), (x - 56, y + 23 * s), (x - 84, y + 45 * s)], 17, INK, .16, .8)
        p.stroke([(x - 28, y - 13 * s), (x - 72, y - 41 * s)], 7, COL, .3, .6, n=30)
    elif f == 2:
        needle(p, [(x + 52, y + 1 * s), (x + 150, y - 6 * s), (x + 286, y - 12 * s)], 29)
        p.stroke([(x + 6, y + 9 * s), (x + 58, y + 14 * s), (x + 118, y + 13 * s)], 10, INK, .3, .6, dry=.7)
        for a, r0, r1, w in ((-.72, 62, 108, 12), (.74, 60, 118, 14), (1.3, 50, 78, 9)):
            p.dash(a * s, r0, r1, w, INK, (x + 10, y))
        p.stroke([(x - 44, y - 28 * s), (x - 78, y - 60 * s), (x - 112, y - 92 * s)], 15, INK, .3, .7, dry=.4)
        p.stroke([(x - 48, y + 22 * s), (x - 84, y + 44 * s), (x - 112, y + 66 * s)], 11, INK, .3, .7, dry=.4)
        feather(p, (x - 20, y - 30 * s), -2.0 * s if s > 0 else 2.0, 44, 13, COL, 4)
    elif f == 3:
        p.stroke([(x + 120, y - 5 * s), (x + 210, y - 11 * s), (x + 288, y - 14 * s)], 13, INK, .4, .6, dry=.9)
        p.stroke([(x + 90, y + 8 * s), (x + 170, y + 6 * s)], 6, INK, .4, .6)
        p.dash(-.66 * s, 122, 146, 9, INK, (x + 10, y))
        p.dash(.7 * s, 128, 158, 10, INK, (x + 10, y))
        p.stroke([(x - 92, y - 80 * s), (x - 124, y - 108 * s)], 8, INK, .3, .7)
        p.stroke([(x - 96, y + 54 * s), (x - 122, y + 74 * s)], 7, INK, .3, .7)
        feather(p, (x - 28, y - 62 * s), -.5 * s - (0 if s > 0 else .6), 50, 15, COL, 4, .2)
    else:
        p.stroke([(x + 210, y - 12 * s), (x + 276, y - 15 * s)], 6, INK, .4, .6, dry=.6)
        p.dash(.72 * s, 164, 178, 7, INK, (x + 10, y))
        feather(p, (x + 6, y - 74 * s), .5 * s, 36, 9, WHT, 3.4, .24, ())
    return p


def trail(f, v):
    """the air behind an arrow: one dry stroke, broken, and what the feathers tear off it. Three that take turns"""
    p = Page(384, 88, 200 + f)
    m = 44
    if f == 0:
        p.stroke([(70, m + 3), (200, m - 2), (378, m)], 34, INK, press=[(0, .05), (.35, .4), (.8, 1), (1, .7)], rough=.08, dry=.3)
        p.stroke([(180, m), (366, m)], 13, COL, press=[(0, .1), (.6, 1), (1, .6)], rough=.1)
        p.stroke([(8, m + 15), (92, m + 14)], 14, INK, .5, .5)
        p.stroke([(110, m - 21), (214, m - 22)], 12, INK, .5, .5)
    elif f == 1:
        p.stroke([(120, m - 2), (250, m + 3), (378, m)], 30, INK, press=[(0, .05), (.4, .7), (.8, 1), (1, .7)], rough=.1, dry=.6)
        p.stroke([(14, m - 6), (100, m - 9)], 19, INK, .5, .5, dry=.4)
        p.stroke([(150, m + 25), (262, m + 24)], 13, COL, .5, .5)
    else:
        p.stroke([(40, m + 2), (170, m + 4), (378, m)], 28, INK, press=[(0, .05), (.5, .5), (.82, 1), (1, .7)], rough=.1, dry=.8)
        p.stroke([(230, m - 23), (330, m - 24)], 14, COL, .5, .5)
        p.stroke([(60, m - 20), (128, m - 21)], 11, INK, .5, .5)
    return p


def wake(f, v):
    """the great arrow's: a feather as long as a man, its foot at the arrow, the vane torn by the wind. Three that take turns"""
    p = Page(384, 100, 300 + f)
    R = p.rng.uniform
    m = 50
    C = ((.2, .42, .66), (.3, .54, .8), (.16, .5, .72))[f]
    D = ((.3, .58), (.18, .44, .7), (.36, .62))[f]

    def side(sg, wd, cut):
        out = []
        for u in np.linspace(0, 1, 23):
            x = 378 - u * 372
            k = (math.sin(min(u / .2, 1) * math.pi / 2) ** .7) * (1 - u) ** .62
            for c0 in cut:
                if abs(u - c0) < .0228:
                    out += [(x + 9, m + sg * wd * k), (x + 40, m + sg * wd * k * .24), (x - 12, m + sg * wd * k * 1.12)]
                    break
            else:
                out.append((x, m + sg * wd * k * R(.94, 1.06)))
        return out
    a, b = side(-1, 38, C), side(1, 34, D)
    p.poly_ink(a + b[::-1], COL, 6.5)
    # the far end is in rags
    for i in range(5):
        x0, yy = R(8, 60), m + (-15, 13, -8, 19, 5)[i] + R(-2, 2)
        p.stroke([(x0 - 14, yy + (yy - m) * .3), (x0 + R(60, 120), yy)], R(5, 9), OFF, .1, .8, n=40)
    # the quill, and the white the wind opens beside it
    p.stroke([(372, m - 1), (240, m + 3), (110, m - 2), (16, m)], 11, INK, .05, .7, .05)
    p.stroke([(340, m - 13), (250, m - 11), (170, m - 8)], (10, 7, 9)[f], WHT, .3, .6)
    p.stroke([(300 - 30 * f, m + 16), (220 - 30 * f, m + 13)], 6, WHT, .3, .6, n=30)
    for i, (x, yy, l, w) in enumerate((((150, -40, 46, 9), (62, 33, 40, 8)), ((104, -37, 54, 9), (200, 41, 36, 8)), ((44, -30, 42, 8), (134, 40, 50, 9)))[f]):
        p.stroke([(x + l, m + yy), (x, m + yy + (3 if yy < 0 else -3))], w, INK if i else COL, .2, .7, n=30)
    for u in (.12, .34, .5):
        x = 378 - (u + .05 * f) * 372
        sg = -1 if (f + int(u * 10)) % 2 else 1
        p.stroke([(x, m + sg * 4), (x - 34, m + sg * 26)], 5, INK, .2, .6, n=30)
    return p


def through(f, v):
    """out of the next body, and the next: the needle with torn teeth at its foot · longer, dry · hairs"""
    p = Page(384, 100, 400 + f)
    m = 50
    if f == 0:
        needle(p, [(4, m + 1), (150, m - 2), (380, m)], 50)
        for y0, y1, x1, w in ((-6, -41, 66, 18), (7, 40, 84, 15), (-10, -34, 126, 10)):
            p.stroke([(20, m + y0), (x1, m + y1)], w, INK, .2, .8, n=40)
    elif f == 1:
        p.stroke([(70, m + 2), (210, m - 3), (380, m)], 27, INK, press=[(0, .1), (.2, 1), (.6, .6), (1, 0)], rough=.1, dry=.5)
        p.stroke([(110, m - 1), (230, m - 2)], 9, COL, .3, .6)
        p.stroke([(64, m - 34), (128, m - 44)], 10, INK, .3, .7)
        p.stroke([(84, m + 34), (164, m + 42)], 12, INK, .3, .7)
    else:
        p.stroke([(200, m), (374, m - 1)], 11, INK, .5, .5, dry=.8)
        p.stroke([(150, m - 24), (216, m - 28)], 8, COL, .4, .6)
        p.stroke([(140, m + 24), (190, m + 28)], 7, INK, .4, .6)
    return p


def burst(f, v):
    """the great arrow leaves: a black gape, open forward · the air parts above and below it in two big lips, feathers fly · they roll over · scraps · hairs"""
    p = Page(452, 392, 500 + f, (100, 196))
    x, y = p.c
    if f == 0:
        # five loads of ink thrown forward out of one spot, none as long as the next, all of them torn at the end
        p.stroke([(x - 2, y - 8), (x + 52, y - 34), (x + 90, y - 72), (x + 104, y - 118)], 46, INK, press=[(0, .3), (.3, 1), (.7, .6), (1, .05)], rough=.09, dry=.45, tines=3)
        p.stroke([(x + 2, y + 10), (x + 42, y + 34), (x + 62, y + 64), (x + 58, y + 98)], 37, INK, press=[(0, .3), (.35, 1), (.7, .55), (1, .05)], rough=.09, dry=.45, tines=2)
        p.stroke([(x + 24, y - 14), (x + 110, y - 38), (x + 202, y - 50)], 34, INK, press=[(0, .4), (.3, 1), (.7, .6), (1, 0)], rough=.09, dry=.35, tines=3)
        p.stroke([(x + 26, y + 16), (x + 92, y + 42), (x + 166, y + 58)], 28, INK, press=[(0, .4), (.3, 1), (.7, .6), (1, 0)], rough=.09, dry=.6, tines=2)
        p.stroke([(x - 30, y + 2), (x + 70, y - 4), (x + 160, y + 3), (x + 268, y + 7)], 70, INK, press=[(0, .1), (.18, .85), (.4, 1), (.7, .5), (1, 0)], rough=.07, dry=.5, tines=4)
        p.stroke([(x + 2, y + 1), (x + 74, y - 5), (x + 158, y + 1)], 27, WHT, press=[(0, .1), (.3, 1), (.65, .6), (1, 0)], rough=.1, dry=.3, tines=2)
        p.stroke([(x - 8, y - 24), (x - 30, y - 52)], 12, INK, .3, .6)
        p.stroke([(x - 16, y + 20), (x - 44, y + 34)], 10, INK, .3, .6)
    elif f == 1:
        p.stroke([(x + 4, y - 14), (x + 66, y - 42), (x + 128, y - 98), (x + 214, y - 120), (x + 286, y - 98)], 48, INK, press=[(0, .1), (.25, .6), (.6, 1), (.85, .6), (1, 0)], rough=.06, dry=.35, tines=3)
        p.stroke([(x + 60, y - 48), (x + 124, y - 98), (x + 206, y - 117)], 17, COL, press=[(0, 0), (.5, 1), (1, .1)], rough=.08)
        p.stroke([(x + 2, y + 16), (x + 74, y + 36), (x + 124, y + 76), (x + 188, y + 88)], 36, INK, press=[(0, .1), (.3, .7), (.6, 1), (1, 0)], rough=.06, dry=.35, tines=2)
        p.stroke([(x + 78, y + 40), (x + 124, y + 74)], 10, WHT, .3, .5, n=30)
        feather(p, (x + 168, y - 70), -.42, 84, 23, COL, 5)
        feather(p, (x + 150, y + 116), .62, 56, 16, WHT, 5)
        feather(p, (x + 236, y + 40), .16, 62, 17, COL, 5, -.12)
        p.dash(-1.9, 26, 78, 13, INK, (x, y))
        p.dash(2.1, 24, 62, 10, INK, (x, y))
    elif f == 2:
        p.stroke([(x + 74, y - 74), (x + 138, y - 134), (x + 226, y - 156), (x + 292, y - 124)], 28, INK, press=[(0, .1), (.5, 1), (1, 0)], rough=.1, dry=.8, tines=3)
        p.stroke([(x + 88, y + 62), (x + 146, y + 114), (x + 218, y + 118)], 21, INK, press=[(0, .1), (.5, 1), (1, 0)], rough=.1, dry=.8, tines=2)
        feather(p, (x + 236, y - 92), .5, 72, 21, COL, 4.6, .2)
        feather(p, (x + 196, y + 148), -.5, 50, 14, WHT, 4.6, .2)
        feather(p, (x + 270, y + 56), 1.1, 54, 15, COL, 4.6, -.2)
        feather(p, (x - 44, y - 84), -2.3, 40, 12, WHT, 4)
    elif f == 3:
        p.stroke([(x + 176, y - 164), (x + 244, y - 162), (x + 300, y - 132)], 10, INK, .4, .6, dry=.9)
        p.stroke([(x + 150, y + 132), (x + 210, y + 138)], 8, INK, .4, .6, dry=.9)
        feather(p, (x + 270, y - 84), 1.3, 56, 15, COL, 4.2, .24)
        feather(p, (x + 296, y + 86), 1.9, 42, 11, COL, 4.2, -.24)
    else:
        feather(p, (x + 284, y - 48), .4, 40, 9, WHT, 3.6, .3, ())
        p.stroke([(x + 240, y + 128), (x + 270, y + 140)], 6, INK, .4, .6)
    return p


def gather(f, v):
    """breath drawn in: the air comes round him from outside, feathers in it · nearer · close and black · shut"""
    p = Page(330, 214, 600 + f, (165, 107))
    c = p.c
    SQ = .56
    if f == 0:
        for a, r, l, w in ((-150, 150, 62, 13), (-28, 146, 48, 10), (74, 148, 70, 14)):
            p.stroke(ring_pts(c, r, a, a + l, SQ), w, INK, .5, .3, dry=.6)
        feather(p, polar((c[0], c[1]), 2.9, 138), -1.2, 40, 11, COL, 4)
    elif f == 1:
        for a, r, l, w in ((-118, 124, 96, 18), (12, 116, 58, 12), (112, 122, 84, 16)):
            P = [(c[0] + math.cos(math.radians(a + l * u)) * r * (1.12 - .2 * u), c[1] + math.sin(math.radians(a + l * u)) * r * SQ * (1.12 - .2 * u)) for u in np.linspace(0, 1, 7)]
            p.stroke(P, w, INK, .55, .2, dry=.2)
        feather(p, (c[0] - 118, c[1] - 26), -.9, 48, 14, COL, 4.6)
        feather(p, (c[0] + 96, c[1] + 44), 2.6, 42, 12, WHT, 4.6)
    elif f == 2:
        for a, r, l, w, k in ((-70, 94, 122, 23, COL), (80, 88, 66, 13, None), (170, 92, 88, 18, None)):
            P = [(c[0] + math.cos(math.radians(a + l * u)) * r * (1.16 - .3 * u), c[1] + math.sin(math.radians(a + l * u)) * r * SQ * (1.16 - .3 * u)) for u in np.linspace(0, 1, 7)]
            p.stroke(P, w, INK, .62, .1, .08, dry=.35, tines=3)
            if k:
                p.stroke(P[2:6], w * .36, k, .4, .4)
        feather(p, (c[0] - 60, c[1] - 26), .3, 38, 11, COL, 4.4)
    else:
        for a, r, l, w in ((-40, 58, 96, 14), (130, 54, 80, 11)):
            p.stroke(ring_pts(c, r, a, a + l, SQ), w, INK, .5, .3, dry=.4)
    return p


def gust(f, v):
    """the other way: it goes off from him over the ground, feathers with it · wide · it tears · scraps"""
    p = Page(430, 280, 700 + f, (215, 140))
    c = p.c
    SQ = .6
    F = ((-2.6, 1.0, .7), (-1.0, .86, -.4), (.3, 1.04, .3), (1.5, .8, 1.0), (2.4, .94, -.8))
    G = (((-158, 98, 122, 30), (-10, 92, 80, 19), (98, 96, 70, 24)), ((-140, 142, 96, 26), (-34, 138, 50, 15), (34, 146, 84, 22), (138, 140, 56, 16)), ((-128, 176, 66, 19), (-22, 172, 40, 12), (52, 180, 62, 17), (156, 170, 40, 12)))
    if f < 3:
        for i, (a, r, l, w) in enumerate(G[f]):
            P = [(c[0] + math.cos(math.radians(a + l * u)) * r * (.9 + .2 * u), c[1] + math.sin(math.radians(a + l * u)) * r * SQ * (.9 + .2 * u)) for u in np.linspace(0, 1, 7)]
            p.stroke(P, w, INK, .3, .6, .07, dry=.2 + .3 * f, tines=3 if f else 0)
            if f < 2 and i % 2 == 0:
                p.stroke(P[1:5], w * .36, COL, .3, .6)
    if f in (1, 2, 3):
        for i, (a, k, t) in enumerate(F):
            if f == 3 and i % 2:
                continue
            r = (0, 118, 160, 188)[f] * k
            feather(p, (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r * SQ), a + t + .8 * f, (0, 52, 46, 36)[f] * (.8 + .3 * k), (0, 15, 13, 9)[f], COL if i % 2 == 0 else WHT, 4.6 - .3 * f, .16)
    if f == 3:
        for a in (-100, -20, 70, 170):
            p.stroke(ring_pts(c, 196, a, a + 20, SQ), 8, INK, .4, .6, dry=.6)
    return p


def land(f, v):
    """an arrow comes down into the floor: a black splash · splinters stand up round it, the floor is split · they fall · scraps"""
    p = Page(270, 236, 800 + 50 * v + f, (135, 150))
    x, y = p.c
    s = -1 if v else 1
    if f == 0:
        p.blot((x, y + 3), 30, INK, .16, .5)
        for a, r, w in ((-1.95, 74, 22), (-1.2, 50, 16), (-.5, 66, 15), (-2.75, 58, 14)):
            p.dash(a if s > 0 else -math.pi - a, 6, r, w, INK, (x, y), .2, .75)
        p.stroke([(x - 12 * s, y + 3), (x + 14 * s, y + 1)], 11, WHT, .3, .5, n=30)
    elif f == 1:
        for a, r, w, k in ((-2.78, 84, 19, 1), (-2.0, 120, 33, 0), (-1.3, 66, 15, 1), (-.72, 138, 26, 0)):
            b = a if s > 0 else -math.pi - a
            p.dash(b, 18, r, w, INK, (x, y), .2, .75)
            if k == 0:
                p.dash(b, 34, r * .78, w * .34, COL, (x, y), .3, .6)
        p.blot((x, y + 2), 27, INK, .14, .56)
        for a, r, w in ((.16, 104, 16), (2.9, 116, 20)):
            p.dash(a if s > 0 else math.pi - a, 10, r, w, INK, (x, y + 4), .1, .9)
    elif f == 2:
        for a, r0, r1, w in ((-2.6, 78, 116, 12), (-2.0, 92, 136, 14), (-1.2, 96, 130, 11), (-.6, 88, 130, 13)):
            p.dash(a if s > 0 else -math.pi - a, r0, r1, w, INK, (x, y + 8), .3, .7)
        p.dash(.2 if s > 0 else math.pi - .2, 44, 118, 10, INK, (x, y + 4), .3, .7, .6)
        p.dash(2.9 if s > 0 else .24, 40, 120, 11, INK, (x, y + 4), .3, .7, .6)
        feather(p, (x - 8 * s, y - 62), -1.1, 50, 15, COL, 4.4)
    else:
        feather(p, (x + 10 * s, y - 54), .2, 40, 11, COL, 3.8, .24)
        p.stroke([(x + 74 * s, y + 12), (x + 112 * s, y + 16)], 6, INK, .4, .6)
        p.stroke([(x - 84 * s, y - 6), (x - 112 * s, y - 14)], 6, INK, .4, .6)
    return p


def steady(f, v):
    """his ground: one long scrape of the boot round the front, a short one behind him, a feather dropped on either side that
    will not lie still. Two that take turns · the same, dry and without the feathers"""
    p = Page(280, 150, 900 + f, (140, 78))
    c = p.c
    k = 5 if f == 1 else 0
    P = [(c[0] + math.cos(math.radians(a)) * r, c[1] + math.sin(math.radians(a)) * r * .42) for a, r in zip(np.linspace(6 + k, 128 - k, 8), np.linspace(112, 90, 8))]
    B = [(c[0] + math.cos(math.radians(a)) * r, c[1] + math.sin(math.radians(a)) * r * .42) for a, r in zip(np.linspace(206 - k, 276 + k, 6), np.linspace(88, 106, 6))]
    if f == 2:
        p.stroke(P, 9, COL, .5, .4, .1, dry=.7)
        p.stroke(B, 7, COL, .3, .6, .1, dry=.7)
        return p
    p.stroke(P, 17 - k * .5, INK, .5, .34, .1, dry=.25)
    p.stroke(P[1:6], 7, COL, .4, .5, .1)
    p.stroke(B, 11, INK, .24, .6, .1, dry=.4)
    feather(p, (c[0] - 82, c[1] + 24), -2.75 + .16 * f, 34, 12, COL, 4.4, .16 + .08 * f)
    feather(p, (c[0] + 74, c[1] - 26), -.42 - .2 * f, 27, 10, WHT, 4.2, .2 - .1 * f)
    return p


def sight(f, v):
    """one mark of the sight line: a short stroke with the ghost of an arrowhead. Three hands"""
    p = Page(120, 60, 1000 + f, None, 60)
    m = 30
    if f == 0:
        p.stroke([(6, m + 1), (60, m - 1), (114, m)], 19, COL, .2, .3, .1, dry=.2)
    elif f == 1:
        p.stroke([(12, m - 2), (60, m + 2), (108, m)], 16, COL, .3, .3, .14, dry=.5)
        p.stroke([(108, m), (84, m - 19)], 10, COL, .1, .6, n=20)
        p.stroke([(108, m), (88, m + 17)], 9, COL, .1, .6, n=20)
    else:
        p.stroke([(4, m), (52, m + 2)], 17, COL, .3, .3, .12)
        p.stroke([(68, m - 1), (112, m)], 15, COL, .3, .3, .12)
    return p


def loose(f, v):
    """the string: it sings, three lines where there was one, and two flicks off the ends of the bow · it is still, down drifts off"""
    p = Page(268, 270, 1100 + 50 * v + f, (110, 135))
    x, y = p.c
    s = -1 if v else 1
    if f == 0:
        # it sings: a wave runs up and down it
        p.stroke([(x - 16, y - 98), (x + 20, y - 52 * s), (x - 14, y), (x - 50, y + 50 * s), (x - 16, y + 98)] if s > 0 else [(x - 16, y - 98), (x - 50, y - 50), (x - 14, y), (x + 20, y + 52), (x - 16, y + 98)], 13, INK, .4, .4, .05)
        p.stroke([(x - 18, y - 84), (x - 42, y - 44 * s), (x - 10, y + 6), (x + 16, y + 50 * s), (x - 12, y + 80)] if s > 0 else [(x - 18, y - 84), (x + 16, y - 48), (x - 10, y - 6), (x - 42, y + 44), (x - 12, y + 80)], 7, COL, .5, .5, .05)
        p.stroke([(x + 4, y - 92 * s), (x + 48, y - 112 * s), (x + 108, y - 112 * s)], 21, INK, .2, .8)
        p.stroke([(x + 4, y + 92 * s), (x + 44, y + 106 * s), (x + 84, y + 104 * s)], 15, INK, .2, .8)
        p.stroke([(x + 24, y - 104 * s), (x + 74, y - 113 * s)], 6, COL, .3, .6, n=30)
    elif f == 1:
        p.stroke([(x - 14, y - 74), (x + 10, y), (x - 14, y + 74)], 6, INK, .5, .5, .05, dry=.5)
        p.stroke([(x + 62, y - 116 * s), (x + 128, y - 110 * s)], 11, INK, .3, .7, dry=.6)
        p.stroke([(x + 54, y + 110 * s), (x + 100, y + 104 * s)], 9, INK, .3, .7, dry=.6)
        feather(p, (x + 34, y + 58 * s), .5, 44, 13, COL, 4.2)
    else:
        feather(p, (x + 58, y + 64 * s), 1.3, 34, 9, COL, 3.6, .24, ())
        p.stroke([(x + 108, y - 110 * s), (x + 134, y - 106 * s)], 7, INK, .4, .6)
    return p


def stop(f, v):
    """one toe on the brake: a hooked scrape, and what it kicked up · dry · crumbs"""
    p = Page(230, 150, 1200 + 50 * v + f, (115, 96))
    x, y = p.c
    k = 1 + .1 * v
    if f == 0:
        p.stroke([(x - 92 * k, y + 10), (x - 20, y + 13), (x + 52, y + 2), (x + 76, y - 26 * k)], 25, INK, press=[(0, .05), (.4, .5), (.75, 1), (1, .1)], rough=.12, dry=.3)
        p.stroke([(x + 62, y - 34), (x + 84, y - 66 * k)], 13, INK, .3, .6)
        p.stroke([(x + 36, y - 22), (x + 44, y - 50 * k)], 10, INK, .3, .6)
    elif f == 1:
        p.stroke([(x - 70, y + 11), (x - 10, y + 13), (x + 50, y + 4)], 13, INK, press=[(0, .05), (.5, .7), (1, .3)], rough=.15, dry=.9)
        p.stroke([(x + 78, y - 58), (x + 90, y - 78)], 11, INK, .3, .5)
        p.stroke([(x + 48, y - 58), (x + 50, y - 74)], 8, INK, .3, .5)
    else:
        p.stroke([(x + 84, y - 40), (x + 88, y - 30)], 8, INK, .4, .4)
        p.stroke([(x - 30, y + 12), (x + 20, y + 12)], 5, INK, .5, .5, dry=.9)
    return p


def start(f, v):
    """off on his toes: two quick flicks behind him, one after the other, and a scrap of feather · dry · it drifts"""
    p = Page(220, 150, 1300 + 50 * v + f, (168, 104), 50)
    x, y = p.c
    k = 6 * v
    if f == 0:
        p.stroke([(x + 4, y + 4), (x - 24, y + 3), (x - 58, y - 14 - k)], 17, INK, press=[(0, .3), (.2, 1), (.6, .5), (1, 0)], rough=.1)
        p.stroke([(x - 62, y + 6), (x - 86, y + 3), (x - 116, y - 16 - k)], 12, INK, press=[(0, .3), (.2, 1), (.6, .5), (1, 0)], rough=.1)
    elif f == 1:
        p.stroke([(x - 26, y + 2), (x - 48, y - 8), (x - 72, y - 30 - k)], 9, INK, .3, .6, .1, dry=.6)
        p.stroke([(x - 88, y + 2), (x - 108, y - 6), (x - 126, y - 24 - k)], 7, INK, .3, .6, .1, dry=.6)
        feather(p, (x - 54, y - 34), -2.5 + .3 * v, 34, 12, COL, 4.2, .2)
    else:
        feather(p, (x - 74, y - 48), 2.9 + .4 * v, 28, 10, COL, 3.8, .3)
        p.stroke([(x - 112, y - 20), (x - 126, y - 32)], 5, INK, .4, .5)
    return p


def miss(f, v):
    """it went by: the air parts round him, and one feather is cut loose · it whirls · it falls behind"""
    p = Page(280, 250, 1400 + 50 * v + f, None, 80)
    x, y = p.c
    s = -1 if v else 1
    if f == 0:
        p.stroke([(x - 120, y - 20 * s), (x - 14, y - 66 * s), (x + 122, y - 40 * s)], 19, INK, .62, .34, .08, dry=.35)
        p.stroke([(x - 84, y + 46 * s), (x + 10, y + 64 * s), (x + 84, y + 54 * s)], 10, INK, .62, .34, .08, dry=.5)
        p.stroke([(x - 58, y - 45 * s), (x + 16, y - 63 * s), (x + 82, y - 52 * s)], 7, COL, .5, .4, .06)
    elif f == 1:
        p.stroke([(x - 30, y - 66 * s), (x + 50, y - 68 * s), (x + 128, y - 48 * s)], 9, INK, .6, .3, .1, dry=.7)
        p.stroke([(x + 4, y + 66 * s), (x + 90, y + 58 * s)], 6, INK, .6, .3, .1, dry=.5)
        feather(p, (x - 46, y - 58 * s), -.6 * s, 40, 13, COL, 4.4, .22)
    else:
        feather(p, (x - 72, y - 46 * s), 1.1 * s, 34, 11, COL, 4.0, .3)
        p.stroke([(x + 84, y - 60 * s), (x + 126, y - 50 * s)], 5, INK, .6, .3)
    return p


BOOK = {
    "hit": (kept(hit, .68), 5, 2, False),
    "trail": (kept(trail, .55), 3, 1, True),
    "wake": (kept(wake, .74), 3, 1, True),
    "through": (kept(through, .7), 3, 1, True),
    "burst": (kept(burst, .62), 5, 1, False),
    "gather": (kept(gather, .66), 4, 1, False),
    "gust": (kept(gust, .68), 4, 1, False),
    "land": (kept(land, .62), 4, 2, False),
    "steady": (kept(steady, .7), 3, 1, False),
    "sight": (kept(sight, .6), 3, 1, True),
    "loose": (kept(loose, .7), 3, 2, False),
    "stop": (kept(stop, .7), 3, 2, False),
    "start": (kept(start, .66), 3, 2, False),
    "miss": (kept(miss, .6), 3, 2, False),
}
