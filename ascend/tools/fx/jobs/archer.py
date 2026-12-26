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
        p.stroke([(x + 66, y - 62), (x + 122, y - 112), (x + 204, y - 118), (x + 262, y - 142), (x + 318, y - 176)], 28, INK, press=[(0, .1), (.5, 1), (1, 0)], rough=.1, dry=.8, tines=3)
        p.stroke([(x + 104, y + 44), (x + 164, y + 74), (x + 216, y + 120), (x + 240, y + 170)], 21, INK, press=[(0, .1), (.5, 1), (1, 0)], rough=.1, dry=.8, tines=2)
        feather(p, (x + 236, y - 92), .5, 72, 21, COL, 4.6, .2)
        feather(p, (x + 130, y + 132), -.5, 50, 14, WHT, 4.6, .2)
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
    """breath drawn in: the wind comes to him over the ground from behind, long and low, a feather in it · it climbs in front of
    him and turns over · one lock of it stands up · two flicks"""
    p = Page(370, 270, 600 + f, (200, 172))
    x, y = p.c
    W = [(0, 0), (.3, .45), (.68, 1), (.88, .6), (1, 0)]
    m = lambda q: [(x + a, y + b) for a, b in q]
    if f == 0:
        p.stroke(m([(-178, 14), (-110, 24), (-40, 16), (26, 24)]), 19, INK, press=W, rough=.1, dry=.8)
        p.stroke(m([(-150, -16), (-92, -8), (-34, -18), (4, -12)]), 12, INK, press=W, rough=.1, dry=.7)
        p.stroke(m([(-120, 46), (-52, 52), (10, 46)]), 9, COL, press=W, rough=.1, dry=.5)
        feather(p, (x - 134, y - 36), -.3, 40, 12, COL, 4)
    elif f == 1:
        p.stroke(m([(-132, 22), (-50, 34), (40, 30), (106, 2), (112, -44), (78, -62)]), 27, INK, press=W, rough=.09, dry=.6, tines=2)
        p.stroke(m([(-20, 27), (44, 22), (88, -2), (94, -30)]), 9, COL, press=W, rough=.09)
        p.stroke(m([(-110, -14), (-56, -6), (-8, -18)]), 11, INK, press=W, rough=.1, dry=.7)
        feather(p, (x - 34, y - 34), .28, 46, 14, COL, 4.6)
        feather(p, (x + 118, y + 26), -.9, 34, 10, WHT, 4.4)
    elif f == 2:
        p.stroke(m([(-24, 34), (48, 30), (82, -8), (62, -60), (16, -74), (4, -46)]), 21, INK, press=W, rough=.09, dry=.6, tines=2)
        p.stroke(m([(-76, 18), (-44, 8), (-34, -20)]), 11, INK, press=W, rough=.1, dry=.6)
        feather(p, (x + 20, y - 92), -1.15, 42, 12, COL, 4.4)
    else:
        p.stroke(m([(44, -36), (50, -70), (36, -102)]), 12, INK, press=W, rough=.1, dry=.6)
        p.stroke(m([(-28, -10), (-32, -40), (-20, -64)]), 8, COL, press=W, rough=.1)
        feather(p, (x - 4, y - 104), -.8, 34, 10, WHT, 4, .2)
    return p


def gust(f, v):
    """the other way: it goes off from him over the ground, a great breath of it to the one side, the rest scattered, every
    stroke bending its own way, feathers tumbling ahead · farther, torn · hairs and feathers · scraps"""
    p = Page(516, 330, 700 + f, (230, 184))
    x, y = p.c
    W = [(0, .05), (.22, .8), (.45, 1), (.75, .5), (1, 0)]
    m = lambda q: [(x + a, y + b) for a, b in q]
    if f == 0:
        for q, w, c in (([(26, 12), (84, 30), (150, 22), (186, -4)], 34, 1), ([(40, -8), (92, -14), (136, -34)], 17, 0), ([(-8, 30), (36, 56), (98, 62)], 20, 0), ([(-26, 16), (-70, 34), (-124, 34)], 17, 0), ([(-24, -14), (-58, -18), (-84, -38)], 11, 0)):
            p.stroke(m(q), w, INK, press=W, rough=.08, dry=.4)
            if c:
                p.stroke(m(q), w * .36, COL, press=W, rough=.08)
    elif f == 1:
        for q, w, c in (([(58, 22), (128, 42), (200, 24), (228, -24), (206, -52)], 30, 1), ([(72, -20), (130, -30), (180, -66)], 15, 0), ([(16, 54), (76, 88), (156, 90)], 18, 0), ([(-52, 30), (-112, 52), (-186, 44)], 17, 0), ([(-52, -26), (-100, -34), (-128, -62)], 11, 0)):
            p.stroke(m(q), w, INK, press=W, rough=.09, dry=.6, tines=2 if w > 20 else 0)
            if c:
                p.stroke(m(q[:4]), w * .34, COL, press=W, rough=.08)
        for dx, dy, a, l, w, c in ((112, -92, -.5, 52, 15, COL), (190, 62, .5, 44, 13, WHT), (-160, 6, -2.5, 46, 13, COL)):
            feather(p, (x + dx, y + dy), a, l, w, c, 4.4, .16)
    elif f == 2:
        for q, w in (([(150, 38), (206, 30), (238, -10), (222, -44)], 15), ([(134, -58), (176, -78), (200, -108)], 9), ([(74, 98), (136, 112), (190, 100)], 12), ([(-116, 58), (-160, 66), (-206, 54)], 11)):
            p.stroke(m(q), w, INK, press=W, rough=.1, dry=.9)
        for dx, dy, a, l, w, c in ((134, -112, .3, 46, 13, COL), (200, 60, 1.2, 38, 11, WHT), (-188, -6, -1.6, 40, 12, COL)):
            feather(p, (x + dx, y + dy), a, l, w, c, 4.1, .2)
    else:
        for q, w in (([(210, 26), (238, 4)], 7), ([(134, 108), (176, 106)], 6), ([(-168, 62), (-200, 56)], 6)):
            p.stroke(m(q), w, INK, .4, .6, .1, dry=.5)
        for dx, dy, a, l, w, c in ((150, -96, 1.2, 38, 10, COL), (-196, 14, -.7, 34, 9, COL)):
            feather(p, (x + dx, y + dy), a, l, w, c, 3.8, .26)
    return p


def land(f, v):
    """an arrow goes into the floor: a black spurt, leaning · the floor is split along its way and a long flake of it stands up,
    bits of the shaft are thrown to the other side · they come down · scraps"""
    p = Page(300, 246, 800 + 50 * v + f, (146, 170))
    x, y = p.c
    s = -1 if v else 1
    m = lambda q: [(x + a * s, y + b) for a, b in q]

    def splinter(dx, dy, a, l, w):
        """a broken bit of shaft: a stick, fat where it was torn off"""
        a = a if s > 0 else math.pi - a
        p.stroke(turn([(-l, 0), (0, l * .06), (l, 0)], (x + dx * s, y + dy), a), w, INK, press=[(0, .55), (.12, 1), (.6, .62), (1, .1)], rough=.12, n=40)
    if f == 0:
        p.stroke(m([(2, 10), (6, -26), (24, -62), (58, -92)]), 34, INK, press=[(0, .9), (.3, .8), (.7, .4), (1, 0)], rough=.12, dry=.3)
        p.stroke(m([(-10, 6), (-26, -18), (-54, -32)]), 20, INK, press=[(0, .8), (.4, .7), (1, 0)], rough=.12, dry=.2)
        p.stroke(m([(-78, 10), (-30, 9), (22, 12), (92, 4)]), 26, INK, press=[(0, 0), (.4, .8), (.6, 1), (1, 0)], rough=.14, dry=.3)
        p.stroke(m([(-8, 6), (14, -8), (24, -34)]), 8, WHT, .3, .6, .12)
    elif f == 1:
        # the split
        p.stroke(m([(-112, 16), (-58, 4), (-14, 11), (34, -1), (82, 10), (132, -4)]), 22, INK, press=[(0, 0), (.3, .5), (.5, 1), (.72, .5), (1, 0)], rough=.22)
        p.poly(m([(30, 0), (56, 26), (70, 48), (46, 30), (14, 8)]), INK)
        # the flake: a tongue of floor peeled up and curling back
        F = m([(-18, 6), (-36, -26), (-66, -52), (-104, -56), (-120, -40)])
        p.stroke(F, 44, WHT, press=[(0, 1), (.35, .82), (.7, .5), (1, 0)], rough=.1, line=INK, lw=5)
        p.stroke(m([(-34, 4), (-52, -24), (-78, -42), (-106, -48)]), 11, COL, press=[(0, 1), (.6, .7), (1, 0)], rough=.1)
        splinter(44, -70, -1.1, 30, 12)
        splinter(88, -44, -.5, 21, 10)
        splinter(16, -102, -1.5, 14, 7)
        p.stroke(m([(20, -8), (40, -26), (66, -34)]), 12, INK, .2, .8, .12, dry=.4)
    elif f == 2:
        p.stroke(m([(-94, 13), (-40, 6), (10, 11), (62, 3), (112, 7)]), 10, INK, press=[(0, 0), (.4, .8), (.6, 1), (1, 0)], rough=.2, dry=.6)
        p.stroke(m([(-52, 6), (-76, -10), (-108, -16), (-124, -4)]), 26, WHT, press=[(0, 1), (.4, .8), (.75, .5), (1, 0)], rough=.12, line=INK, lw=4.2)
        splinter(72, -94, .4, 24, 9)
        splinter(120, -36, .9, 17, 8)
        feather(p, (x + 6 * s, y - 72), -1.1 if s > 0 else -2.0, 46, 14, COL, 4.4)
    else:
        p.stroke(m([(-50, 11), (8, 12), (62, 7)]), 6, INK, .5, .5, .2, dry=.7)
        splinter(110, -8, .2, 13, 7)
        feather(p, (x + 20 * s, y - 60), .3 if s > 0 else 2.8, 38, 11, COL, 3.8, .24)
    return p


def steady(f, v):
    """his ground: he has set his feet: the front boot has pushed a long furrow, crooked, the back one has dug its heel in, a feather
    on either side that will not lie still. Two that take turns · the same, dry and without the feathers"""
    p = Page(306, 150, 900 + f, (152, 72))
    x, y = p.c
    k = 3 if f == 1 else 0
    m = lambda q: [(x + a, y + b) for a, b in q]
    A = m([(-62, 46 + k), (-6, 38 - k), (56, 44), (108, 26 + k), (126, 2)])
    B = m([(-34, -20), (-70, -14 + k), (-104, -26)])
    if f == 2:
        p.stroke(A, 9, COL, .5, .4, .1, dry=.7)
        p.stroke(B, 7, COL, .3, .6, .1, dry=.7)
        return p
    p.stroke(A, 19, INK, press=[(0, 0), (.25, .5), (.62, 1), (.84, .7), (1, 0)], rough=.12, dry=.4)
    p.stroke(A[1:4], 7, COL, .4, .5, .1)
    p.stroke(m([(20, 58 - k), (66, 56), (96, 46)]), 6, INK, .4, .6, .1, dry=.4)
    p.stroke(B, 15, INK, .24, .7, .12, dry=.4)
    feather(p, (x - 92, y + 28), -2.75 + .16 * f, 34, 12, COL, 4.4, .16 + .08 * f)
    feather(p, (x + 66, y - 26), -.42 - .2 * f, 27, 10, WHT, 4.2, .2 - .1 * f)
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
        # it is thrown past where it lay, and what it left behind it is still in the air: one bent line and its two shadows
        for q, w, c, d in (([(-18, -100), (22, -40), (30, 14), (-18, 100)], 12, INK, 0), ([(-16, -70), (1, -26), (4, 16), (-16, 66)], 8, COL, .4), ([(-22, -36), (-17, 4), (-24, 40)], 6, INK, .6)):
            p.stroke([(x + a, y + b * s) for a, b in q], w, c, .45, .45, .05, dry=d)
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
    "gust": (kept(gust, .62), 4, 1, False),
    "land": (kept(land, .62), 4, 2, False),
    "steady": (kept(steady, .7), 3, 1, False),
    "sight": (kept(sight, .6), 3, 1, True),
    "loose": (kept(loose, .7), 3, 2, False),
    "stop": (kept(stop, .7), 3, 2, False),
    "start": (kept(start, .66), 3, 2, False),
    "miss": (kept(miss, .6), 3, 2, False),
}
