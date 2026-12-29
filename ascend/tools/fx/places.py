"""THE PLACES of the lands, each drawn twice: the whole place for the home screen, where the hero stands in it, and its rim for the
fight, pale, at the edge of the screen only. See arena.py for the hand.

INK ON WHITE, no colour at all, like a panel of a comic. What is near is drawn with a heavy black line, what is far with a thin grey one;
a place has one or two things that are solid black (a sign, a gate, the dark of a cage) and nothing else that asks to be looked at.
Behind the hero, from his head down, there is next to nothing: he is black lines himself."""
from arena import *

HOME = (-540, -960, 540, 300)              # the sheet of a home scene, px from the hero's mark: 9:22 phones to 3:4 tablets
WHITE = (255, 255, 255)
FAR = (186, 186, 186)                      # the line of what stands at the end of the street
MID = (128, 128, 128)                      # ... of what stands half way


def word(s, quad, strokes, w, col):
    """Strokes in a unit square laid into a quad (corners: top left, top right, bottom right, bottom left)."""
    a, b, c, d = (np.array(q, float) for q in quad)
    for st in strokes:
        pts = []
        for u, v in st:
            pts.append(tuple((a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v))
        s.pen(pts, w, col, press=[(0, .8), (.2, 1), (.8, .95), (1, .7)], wob=.4)


def leaves(s, pts, w, marks=(), d=1.0):
    s.soft(pts, WHITE, w)
    for x, y in marks:
        s.pen([(x - 19 * d, y + 3 * d), (x - 5 * d, y - 12 * d), (x + 13 * d, y - 1 * d)], w * .95, press=SWELL)


def tuft(s, x, y, k, col=None):
    for dx, h in ((-13, 17), (-3, 27), (8, 20)):
        s.pen([(x + dx * k, y), (x + dx * 1.3 * k, y - h * k)], 7 * k, col, [(0, 1), (.4, .8), (1, .1)], wob=.4)


# --- 1: the alley ------------------------------------------------------------------------------------------

def alley(seed=11):
    s = Sheet(HOME, seed, WHITE)
    V = View(14, -235)
    L, R = -400, 400

    # the hill at the end of the alley: roofs on each other's shoulders
    s.ink, s.lw = FAR, 3.2
    hill = (((-150, -500), 150, 0), ((132, -520), 140, 1), ((-4, -470), 150, 0), ((-120, -396), 120, 1), ((104, -400), 150, 0))
    for (x, y), w, k in hill:
        t = s.rng.uniform(-3, 3)
        s.block([(x - w / 2, y + 150), (x - w / 2 + t, y), (x + w / 2 + t, y), (x + w / 2, y + 150)], WHITE, skip=(1, 3))
        if k == 0:
            s.block([(x - w / 2 - 12 + t, y + 3), (x - w * .22, y - 36), (x + w * .24, y - 37), (x + w / 2 + 11 + t, y + 3)], WHITE)
        else:
            s.block([(x - w / 2 - 6 + t, y + 5), (x - w / 2 - 6 + t, y - 9), (x + w / 2 + 6 + t, y - 10), (x + w / 2 + 6 + t, y + 5)], WHITE)
        s.block([(x - 15, y + 58), (x - 14, y + 30), (x + 12, y + 29), (x + 12, y + 57)], WHITE, 2.8)

    # the stairs up to it
    s.lw = 3.6
    z = 3.3
    x0, x1, y0 = V.at(-330, 0, z)[0], V.at(330, 0, z)[0], V.at(0, 0, z)[1]
    cx = (x0 + x1) / 2
    s.tint([(x0, y0), (cx + (x0 - cx) * .66, y0 - 150), (cx + (x1 - cx) * .66, y0 - 150), (x1, y0)], WHITE)
    for i in range(6):
        k, y = 1 - .34 * i / 5, y0 - 150 * (i / 5) ** .92
        s.pen([(cx + (x0 - cx) * k, y), (cx + (x1 - cx) * k, y)], 3.2, press=SIDES[i % 4])
    s.side((x0, y0), (cx + (x0 - cx) * .66, y0 - 150))
    s.side((x1, y0), (cx + (x1 - cx) * .66, y0 - 150))

    # left, far: a house of two floors (its near corner is behind the pole)
    s.ink, s.lw = BLACK, 5.0
    s.block(V.quad(L, 1.9, 3.3, 0, -850), WHITE)
    s.block([V.at(L - 20, -850, 1.89), V.at(L - 20, -905, 1.89), V.at(L + 24, -905, 3.36), V.at(L + 24, -850, 3.36)], WHITE)
    s.block(V.quad(L, 2.06, 2.62, -520, -720), WHITE, 4.6)
    s.pen([V.at(L, -520, 2.32), V.at(L, -720, 2.32)], 4)

    # left, near: the garden wall with its steel gate, and what grows over it
    s.lw = 7.0
    leaves(s, [V.at(L - 60, -430, 1.78), (-206, -424), (-222, -474), (-262, -494), (-300, -470), (-338, -508), (-396, -498), (-430, -536), (-520, -530), (-580, -430), (-400, -330)], 6.4,
           ((-262, -452), (-344, -468), (-420, -482)))
    s.block(V.quad(L, .7, 1.78, 0, -430), WHITE)
    bricks(s, V, L, [(.86, 1.06, 2), (.82, 1.0, 3)], 9, 430)
    s.block([V.at(L - 26, -430, .68), V.at(L - 26, -472, .68), V.at(L + 22, -472, 1.82), V.at(L + 22, -430, 1.82)], WHITE)
    # the gate: two black leaves
    z0, z1, zm = 1.12, 1.52, 1.3
    s.block(V.quad(L + 6, z0, z1, 0, -384), BLACK, 7)
    s.pen([V.at(L + 6, -8, zm), V.at(L + 6, -376, zm)], 4.4, WHITE, press=EVEN)
    for za, zb in ((z0 + .035, zm - .03), (zm + .03, z1 - .035)):
        for ya, yb in ((-36, -162), (-206, -350)):
            q = V.quad(L + 6, za, zb, ya, yb)
            for i in range(4):
                s.pen([q[i], q[(i + 1) % 4]], 3.2, WHITE, press=EVEN, wob=.5)

    # right, far: a low house
    s.lw = 5.0
    s.block(V.quad(R, 2.0, 3.3, 0, -400), WHITE)
    s.block([V.at(R - 40, -388, 1.94), V.at(R + 90, -560, 2.0), V.at(R + 90, -560, 3.3), V.at(R - 40, -388, 3.4)], WHITE)
    for z in (2.3, 2.76):
        s.pen([V.at(R - 40, -388, z), V.at(R + 90, -560, z)], 4, press=QUICK)

    # right, near: the corner shop, its shutter down
    s.lw = 7.0
    s.block(V.quad(R, .68, 1.98, 0, -1000), WHITE)
    s.block([V.at(R + 20, -1000, .66), V.at(R + 20, -1062, .66), V.at(R - 26, -1062, 2.04), V.at(R - 26, -1000, 2.04)], WHITE)
    s.block(V.quad(R, 1.28, 1.72, -660, -880), WHITE, 6)
    s.pen([V.at(R, -660, 1.48), V.at(R, -880, 1.48)], 5.4)
    s.block(V.quad(R - 24, 1.24, 1.78, -634, -660), WHITE, 5)
    s.block(V.quad(R, .8, 1.76, 0, -372), WHITE, 6.4)
    for i, y in enumerate(range(-62, -310, -62)):
        s.pen([V.at(R, y, .8), V.at(R, y, 1.755)], 4.4, press=SIDES[i % 4])
    x, y = V.at(R, -26, 1.36)
    s.pen([(x - 13, y - 5), (x + 14, y + 4)], 8)
    # the sign over it
    s.block([V.at(R - 20, -450, .84), V.at(R - 20, -590, .84), V.at(R - 20, -590, 1.86), V.at(R - 20, -450, 1.86)], BLACK, 6.6)
    A = lambda z0, z1: [V.at(R - 20, -572, z0), V.at(R - 20, -572, z1), V.at(R - 20, -468, z1), V.at(R - 20, -468, z0)]
    word(s, A(1.76, 1.5), [[(.5, .06), (.36, .26), (.12, .46)], [(.48, .14), (.64, .3), (.88, .44)], [(.04, .62), (.96, .6)], [(.34, .62), (.32, .98)], [(.66, .62), (.68, .98)]], 8, WHITE)
    word(s, A(1.45, 1.2), [[(.04, .16), (.6, .14)], [(.2, .16), (.22, .72)], [(.44, .16), (.42, .72)], [(.02, .8), (.62, .74)], [(.64, .46), (.86, .46)], [(.88, .04), (.88, 1)]], 9, WHITE)
    awning(s, V, R)

    pole(s, V)
    washing(s)
    return s


def bricks(s, V, X, rows, n, top):
    """A few bricks here and there: the eye lays the rest of the wall itself. rows = (z from, z to, which course from the floor)"""
    h = top / n
    for z0, z1, k in rows:
        y0, y1 = -h * k, -h * (k + 1)
        s.pen([V.at(X, y1, z0), V.at(X, y1, z1)], 4)
        s.pen([V.at(X, y0, z0 + .02), V.at(X, y0, z1 - .01)], 4)
        m = max(1, int((z1 - z0) / .09))
        for i in range(m + 1):
            z = z0 + (z1 - z0) * (i + .25) / (m + .4)
            s.pen([V.at(X, y0, z), V.at(X, y1, z)], 3.8, wob=.3)


def awning(s, V, R):
    z0, z1, n = .84, 1.84, 8
    top = lambda z: V.at(R - 4, -440, z)
    low = lambda z: V.at(R - 84, -366, z)
    zs = [z0 + (z1 - z0) * (i / n) for i in range(n + 1)]
    for i in range(n):
        c = BLACK if i % 2 else WHITE
        a, b = low(zs[i]), low(zs[i + 1])
        s.tint([top(zs[i]), a, b, top(zs[i + 1])], c, 0)
        d = 44 / ((zs[i] + zs[i + 1]) / 2)
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + d)
        lip = [a, (a[0] * .76 + m[0] * .24, a[1] * .36 + m[1] * .64), m, (b[0] * .76 + m[0] * .24, b[1] * .36 + m[1] * .64), b]
        s.flat([tuple(p) for p in curve(lip, 40)], c)
        s.pen(lip, 5.6, press=EVEN, wob=0)
    s.side(top(z0), top(z1), 6)
    s.side(low(z1), top(z1), 6)
    s.side(low(z0), top(z0), 6)


def pole(s, V):
    z = 1.5
    x, y = V.at(-330, 0, z)
    t = V.at(-322, -1030, z)
    w0, w1 = 15, 11
    s.lw = 7.0
    # its wires first: away over our heads
    for dy, end in ((0, -905), (32, -862)):
        s.pen([(t[0] - 40, t[1] + 22 + dy), (t[0] - 160, t[1] - 4 + dy), (-580, end)], 4, press=SIDES[1], wob=0)
    s.block([(x - w0, y), (t[0] - w1, t[1]), (t[0] + w1, t[1]), (x + w0, y)], WHITE, 6, skip=(3,))
    s.block([(t[0] - 54, t[1] + 33), (t[0] - 54, t[1] + 21), (t[0] + 54, t[1] + 19), (t[0] + 54, t[1] + 31)], WHITE, 4.8)
    for k in (-.86, .8):
        s.soft([(t[0] + 54 * k - 5, t[1] + 20), (t[0] + 54 * k - 4, t[1] + 7), (t[0] + 54 * k + 4, t[1] + 7), (t[0] + 54 * k + 5, t[1] + 20)], WHITE, 3.8)
    s.soft([(t[0] + 12, t[1] + 82), (t[0] + 18, t[1] + 76), (t[0] + 44, t[1] + 76), (t[0] + 48, t[1] + 84), (t[0] + 48, t[1] + 140), (t[0] + 40, t[1] + 148), (t[0] + 18, t[1] + 148), (t[0] + 12, t[1] + 138)], BLACK, 5)


def washing(s):
    a, m, b = (-222, -668), (30, -616), (268, -676)
    way = curve([a, (-100, -632), m, (160, -630), b], 200)
    s.pen([tuple(p) for p in way[::12]] + [b], 3.8, press=EVEN, wob=0)

    def on(x):
        return float(way[int(np.argmin(abs(way[:, 0] - x))), 1])

    # a towel and a shirt
    y0, y1 = on(-128), on(-56)
    s.block([(-128, y0), (-56, y1), (-52, y1 + 92), (-90, y1 + 98), (-131, y0 + 90)], WHITE, 5.4)
    s.pen([(-129, y0 + 68), (-90, y1 + 76), (-54, y1 + 72)], 9)
    x = 72
    y = on(x)
    s.block([(x - 34, y - 1), (x - 66, y + 26), (x - 50, y + 48), (x - 34, y + 36), (x - 36, y + 108), (x + 38, y + 110), (x + 36, y + 38), (x + 54, y + 48), (x + 68, y + 24), (x + 36, y + 1)], WHITE, 5.4, skip=(9,))
    s.pen([(x - 34, y), (x - 14, y + 1), (x, y + 16), (x + 16, y + 1), (x + 36, y + 1)], 5)
    s.pen([(x - 34, y + 62), (x + 36, y + 64)], 9)
    s.pen([(x - 35, y + 82), (x + 37, y + 84)], 9)
    for x in (-124, -60, 42, 104):
        s.pen([(x, on(x) - 9), (x + 1, on(x) + 9)], 6, press=EVEN)


# --- 2: the zoo, the morning after ---------------------------------------------------------------------------

# an elephant from the side, px over the ground, walking to the left with its trunk up
ELEPHANT = ((78, 0), (80, -34), (84, -62), (94, -86), (90, -112), (72, -134), (40, -146), (4, -146), (-22, -138), (-34, -150), (-56, -156), (-78, -146), (-92, -124), (-102, -104), (-112, -108),
            (-116, -128), (-112, -150), (-124, -160), (-136, -146), (-136, -112), (-126, -84), (-108, -72), (-92, -74), (-80, -70), (-66, -56), (-64, -30), (-64, 0), (-30, 0), (-28, -30), (-20, -42),
            (14, -44), (38, -42), (44, -28), (46, 0))


def zoo(seed=23):
    s = Sheet(HOME, seed, WHITE)
    V = View(-8, -235)
    L, R = -404, 404

    # behind everything: the wood round the zoo
    s.ink, s.lw = FAR, 3.4
    leaves(s, [(-330, -150), (-320, -420), (-268, -470), (-214, -446), (-170, -506), (-104, -500), (-70, -452), (-14, -470), (36, -520), (104, -500), (128, -450), (184, -470), (240, -440), (300, -380), (300, -150)], 3.4,
           ((-120, -462), (70, -470)), .8)
    s.tint([(-560, V.at(0, 0, 3.3)[1]), (560, V.at(0, 0, 3.3)[1]), (560, 100), (-560, 100)], WHITE, 0)

    # the gate at the end: two posts, the board across them, one leaf of it off its hinge
    s.ink, s.lw = MID, 4.0
    y0 = V.at(0, 0, 3.3)[1]
    s.tint([(-92, y0 + 3), (-92, y0 - 240), (78, y0 - 240), (78, y0 + 3)], WHITE)
    for x in (-104, 86):
        s.block([(x - 15, y0 + 2), (x - 14, y0 - 212), (x + 13, y0 - 212), (x + 14, y0 + 2)], WHITE)
    arch = lambda k, n=9: [(-9 + math.cos(a) * 108 * k, y0 - 168 + math.sin(a) * 104 * k) for a in np.linspace(math.pi * 1.06, math.pi * 1.94, n)]
    top, low = [tuple(p) for p in curve(arch(1.14), 40)], [tuple(p) for p in curve(arch(.68), 40)]
    s.tint(top + low[::-1], WHITE, 0)
    s.pen(top[::4] + [top[-1]], 4.4, press=SIDES[0], wob=0)
    s.pen(low[::4] + [low[-1]], 4.0, press=SIDES[2], wob=0)
    s.side(top[0], low[0], 4)
    s.side(top[-1], low[-1], 4)
    ZOO = (   # 동 물 원
        [[(.86, .08), (.18, .06), (.16, .34), (.88, .34)], [(.5, .36), (.5, .52)], [(.04, .54), (.96, .54)], [(.5, .66), (.26, .72), (.24, .92), (.5, .99), (.76, .92), (.74, .72), (.5, .66)]],
        [[(.2, .06), (.8, .06), (.8, .34), (.2, .34), (.2, .06)], [(.04, .46), (.96, .46)], [(.5, .48), (.5, .62)], [(.2, .68), (.8, .68), (.8, .82), (.22, .83), (.22, .99), (.84, .98)]],
        [[(.36, .04), (.14, .12), (.14, .3), (.36, .38), (.58, .3), (.58, .12), (.36, .04)], [(.02, .5), (.68, .48)], [(.36, .5), (.36, .68)], [(.66, .32), (.84, .32)], [(.88, .02), (.88, .72)], [(.18, .74), (.18, .98), (.9, .97)]])
    for i, st in enumerate(ZOO):
        a = math.pi * (1.5 + (i - 1) * .205)
        m = (-9 + math.cos(a) * 98, y0 - 168 + math.sin(a) * 94)
        ex, ey = (-math.sin(a), math.cos(a)), (math.cos(a), math.sin(a))
        g = 21
        word(s, [(m[0] + ex[0] * u * g - ey[0] * v * g, m[1] + ex[1] * u * g - ey[1] * v * g) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))], st, 5.0, BLACK)
    leaf = lambda o, x, y, t: [(x + math.cos(t) * u * o - math.sin(t) * v, y + math.sin(t) * u * o + math.cos(t) * v) for u, v in ((0, 0), (0, -132), (72, -118), (72, 0))]
    for o, x, y, t in ((1, -88, y0, 0.0), (-1, 74, y0 + 10, .2)):
        q = leaf(o, x, y, t)
        for i in range(4):
            s.side(q[i], q[(i + 1) % 4], 4.0)
        for u in (.33, .66):
            s.pen([[q[0][i] + (q[3][i] - q[0][i]) * u for i in (0, 1)], [q[1][i] + (q[2][i] - q[1][i]) * u for i in (0, 1)]], 3.2)

    # right: a tree, and in front of it the elephant house. This is the way he left it
    s.ink, s.lw = BLACK, 5.4
    s.block([(272, -300), (266, -500), (300, -500), (310, -300)], WHITE, 5.4)
    leaves(s, [(176, -470), (140, -516), (158, -574), (204, -588), (206, -640), (258, -684), (314, -670), (356, -716), (424, -710), (456, -664), (520, -676), (590, -620), (600, -470), (520, -410), (440, -436), (372, -404), (300, -430), (236, -418)], 6.4,
           ((226, -520), (306, -606), (404, -524), (430, -646)))
    s.lw = 7.0
    x0, y1, top = 134, -96, -368
    s.block([(x0 + 2, y1 - 1), (x0, top), (104, -334), (104, -132)], WHITE, 5.4)
    s.block([(x0, y1), (x0 - 2, top), (600, top - 16), (600, y1 + 8)], WHITE, skip=(2,))
    seams(s, ((160, 232, 5), (426, 520, 5), (456, 550, 1)), 7, y1, -top + y1)
    s.block([(x0 - 40, top + 4), (x0 - 36, top - 30), (600, top - 50), (600, top - 12)], WHITE, skip=(2,))
    hole = [tuple(p) for p in curve([(262 + x * 1.08, y1 + 1 + y * 1.16) for x, y in ELEPHANT], 260)]
    s.flat(hole, BLACK)
    s.pen(hole[::3], 6.4, press=[(0, .8), (.2, 1.15), (.45, .85), (.7, 1.2), (.9, .9), (1, 1.1)], wob=0)
    # what it left of the wall
    for x, y, r, a in ((186, -56, 19, .3), (226, -38, 27, -.25), (338, -52, 16, .9)):
        rubble(s, x, y, r, a)

    # left, near: the big cage and the bars somebody bent
    leaves(s, [(-330, -560), (-300, -640), (-346, -700), (-410, -704), (-440, -780), (-540, -800), (-620, -700), (-620, -500), (-420, -480)], 6.4, ((-368, -640), (-440, -716)))
    cage(s, V, L, .72, 1.92, -640, (.8, .92, 1.05, 1.18), (1.31, 1.7), (1.83,), 6.4)

    # the signpost
    s.lw = 6.0
    post(s, -166, -92)

    # grass at the feet of the walls, and the tracks: all of them lead away
    for x, y, k in ((-322, -58, 1.1), (404, -66, 1.0)):
        tuft(s, x, y, k)
    way = curve([(-346, 6), (-250, -2), (-160, -30), (-96, -74), (-56, -128)], 100)      # (none under a line that is read: title_screen.gd)
    for i, k in enumerate(range(12, 97, 20)):
        d = way[k + 2] - way[k - 2]
        a = math.atan2(d[1], d[0])
        side = 1 if i % 2 else -1
        track(s, way[k][0] - math.sin(a) * 24 * side, way[k][1] + math.cos(a) * 13 * side, a, 1 + way[k][1] / 420)
    return s


def track(s, x, y, a, k):
    """A big paw in the sand, on its way along a: the ball, and four toes in front of it. The ground lies down, so it is flat."""
    ca, sa = math.cos(a), math.sin(a)
    at = lambda u, v: (x + (u * ca - v * sa) * k, y + (u * sa + v * ca) * .46 * k)
    s.soft([at(-17, 0), at(-13, -15), at(3, -17), at(13, -7), at(13, 7), at(3, 17), at(-13, 15)], FAR, 0)
    for u, v in ((13, -21), (24, -8), (24, 8), (13, 21)):
        s.soft([at(u - 6, v), at(u, v - 5), at(u + 7, v), at(u, v + 5)], FAR, 0)


def rubble(s, x, y, r, a):
    q = [(x + math.cos(a + t) * r * k, y - r * .35 + math.sin(a + t) * r * k * .62) for t, k in ((0, 1.1), (1.1, .9), (2.0, 1.0), (3.1, 1.15), (4.2, .85), (5.2, 1.0))]
    s.block(q, WHITE, 5.6)
    s.pen([q[4], (x - r * .1, y - r * .42), q[1]], 4.2)


def seams(s, rows, n, y, h):
    """A few of the stones a wall is laid of. rows = (from, to, which course from the ground)"""
    h /= n
    for x0, x1, k in rows:
        for v in (0, 1):
            s.pen([(x0 - 6 * v, y - h * (k + v)), (x1 + 8 * v, y - h * (k + v) - 2)], 4.6, press=SIDES[(k + v) % 4])
        for u in (.24, .82):
            s.pen([(x0 + (x1 - x0) * u, y - h * k), (x0 + (x1 - x0) * u + 1, y - h * (k + 1))], 4.4, wob=.3)


def cage(s, V, X, z0, z1, top, front, gap, rear, w):
    """A cage along the side X: a stone foot, the dark in it, white bars, a roof. The bars left and right of gap were pushed apart."""
    foot = -64
    s.tint(V.quad(X, z0, z1, foot, top), BLACK, 0)

    def bar(z, bow=0.0, lean=0.0):
        y = lambda u: foot + (top - foot) * u
        pts = [V.at(X, y(0), z), V.at(X + 6, y(.2), z + bow * .42), V.at(X + 10, y(.48), z + bow), V.at(X + 6, y(.76), z + bow * .5 + lean), V.at(X, y(1), z + lean)]
        s.pen(pts, w * 1.9 / z, WHITE, [(0, 1), (.4, .84), (.7, 1.06), (1, .9)], wob=0, rough=.05)
    for z in front + rear:
        bar(z)
    bar(gap[0] + .04, -.1)
    bar(gap[0] + .1, -.13)
    bar(gap[1] - .06, .1)
    s.block([V.at(X + 12, 0, z0 - .02), V.at(X + 12, foot, z0 - .02), V.at(X + 12, foot, z1 + .03), V.at(X + 12, 0, z1 + .03)], WHITE)
    s.block([V.at(X - 20, top, z0 - .03), V.at(X - 20, top - 62, z0 - .03), V.at(X + 26, top - 62, z1 + .05), V.at(X + 26, top, z1 + .05)], WHITE)
    s.block([V.at(X, foot, z1 - .035), V.at(X, top, z1 - .035), V.at(X, top, z1 + .02), V.at(X, foot, z1 + .02)], WHITE, w * .9)


def post(s, x, y):
    """The signpost: three boards that point three ways, one of them by its last nail."""
    s.block([(x - 8, y), (x - 7, y - 330), (x + 7, y - 332), (x + 9, y)], WHITE)
    for cy, dr, t, l in ((-296, 1, -.05, 62), (-226, -1, .04, 60), (-150, 1, .62, 58)):
        c = (x + (4 if t < .3 else 12), y + cy + (0 if t < .3 else 14))
        q = [(-l, -21), (l * .72, -23), (l * 1.06, 0), (l * .72, 22), (-l, 21)]
        ca, sa = math.cos(t), math.sin(t)
        s.block([(c[0] + (u * dr) * ca - v * sa, c[1] + (u * dr) * sa + v * ca) for u, v in q], WHITE, 5.4)
        g = lambda u, v: (c[0] + u * dr * ca - v * sa, c[1] + u * dr * sa + v * ca)
        if cy == -296:       # a paw
            s.soft([g(-9, 6), g(-3, -1), g(4, -1), g(10, 6), g(6, 12), g(0, 10), g(-6, 12)], BLACK, 0)
            for u, v in ((-13, -3), (-5, -10), (5, -10), (13, -3)):
                s.soft([g(u - 3.4, v), g(u, v - 4.4), g(u + 3.4, v), g(u, v + 4.4)], BLACK, 0)
        elif cy == -226:     # a banana, for the apes
            s.pen([g(-18, -8), g(-8, 7), g(10, 9), g(20, -3)], 12, press=[(0, .3), (.3, .9), (.7, 1), (1, .2)], wob=0)
        else:                # a fish
            s.pen([g(-20, 0), g(-2, -1), g(16, 0)], 18, press=[(0, .1), (.4, 1), (.8, .5), (1, .2)], wob=0)
            s.pen([g(14, 0), g(24, -9)], 7, press=[(0, .4), (1, 1)], wob=0)
            s.pen([g(14, 0), g(24, 8)], 7, press=[(0, .4), (1, 1)], wob=0)


# --- the lands that are not made yet: one gate for all of them ---------------------------------------------

def shut(seed=37):
    """A gate three men high, chained. Nobody knows what is behind it, so nothing of it is to be seen."""
    s = Sheet(HOME, seed, WHITE)
    s.lw = 7.0
    foot, top, w = -96, -640, 236
    # the wall left and right
    for d in (-1, 1):
        x = d * (w + 66)
        s.block([(x, foot), (x, top + 110), (d * 600, top + 118), (d * 600, foot + 4)], WHITE, skip=(2,))
        s.block([(x, top + 114), (x, top + 68), (d * 600, top + 74), (d * 600, top + 120)], WHITE, skip=(2,))
        for x0, x1, y in ((372, 500, -262), (330, 430, -410)):
            for v in (0, 52):
                s.pen([(d * x0, y - v), (d * x1, y - v - 2)], 5)
            for x2 in (x0 + 30, x1 - 16):
                s.pen([(d * x2, y), (d * x2, y - 52)], 5)
    # two leaves, each of a few boards and two irons
    for d in (-1, 1):
        s.block([(d * 3, foot), (d * 3, top + 34), (d * w * .5, top + 8), (d * w, top + 60), (d * w, foot)], WHITE)
        for k in (.25, .5, .75):
            s.pen([(d * w * k, foot - 6), (d * w * k, top + 48 - 24 * math.sin(k * math.pi))], 4.6, press=SIDES[int(k * 4) % 4])
        for y in (-176, -548):
            s.block([(d * 14, y - 5), (d * 14, y - 40), (d * (w - 4), y - 44), (d * (w - 4), y - 2)], BLACK, 6)
            for k in (.2, .5, .8):
                c = (d * w * k, y - 22)
                s.soft([(c[0] - 6, c[1]), (c[0], c[1] - 6), (c[0] + 6, c[1]), (c[0], c[1] + 6)], WHITE, 0)
    # the posts that hold them
    for d in (-1, 1):
        x = d * (w + 38)
        s.block([(x - 40, foot + 8), (x - 38, top - 14), (x + 38, top - 14), (x + 40, foot + 8)], WHITE, 7.4)
        s.block([(x - 54, top - 12), (x - 50, top - 46), (x + 50, top - 46), (x + 54, top - 12)], WHITE, 7.4)
        s.soft([(x - 30, top - 48), (x - 32, top - 84), (x, top - 108), (x + 32, top - 84), (x + 30, top - 48)], WHITE, 7)
    # the chain: over both leaves, and the lock where it meets
    m = (0, -468)
    for a, b in (((-w + 6, -512), m), ((w - 6, -508), m), ((-w + 6, -350), m), ((w - 6, -354), m)):
        links(s, a, b)
    x, y = m
    s.pen([(x - 28, y - 4), (x - 29, y - 46), (x - 16, y - 68), (x + 16, y - 68), (x + 29, y - 46), (x + 28, y - 4)], 23, BLACK, [(0, 1), (1, 1)], wob=0)
    s.pen([(x - 28, y - 2), (x - 29, y - 46), (x - 16, y - 68), (x + 16, y - 68), (x + 29, y - 46), (x + 28, y - 2)], 10, WHITE, [(0, 1), (1, 1)], wob=0)
    s.block([(x - 58, y + 74), (x - 60, y - 14), (x + 60, y - 16), (x + 58, y + 74)], WHITE, 8)
    s.soft([(x - 11, y + 18), (x, y + 6), (x + 11, y + 18), (x + 5, y + 30), (x + 8, y + 52), (x - 8, y + 52), (x - 5, y + 30)], BLACK, 0)
    # grass at its feet: nobody has opened it in a long time
    for x, k in ((-196, 1.2), (216, 1.1), (404, 1.0)):
        tuft(s, x, foot + 6, k)
    return s


def links(s, a, b):
    d = (b[0] - a[0], b[1] - a[1])
    l = math.hypot(*d)
    n = max(2, round(l / 33))
    u = (d[0] / l, d[1] / l)
    for i in range(n):
        k = (i + .5) / n
        sag = 9 * math.sin(k * math.pi)
        c = (a[0] + d[0] * k, a[1] + d[1] * k + sag)
        if i % 2:
            e = [(c[0] - u[0] * 15, c[1] - u[1] * 15), (c[0] + u[0] * 15, c[1] + u[1] * 15)]
            s.pen(e, 15, BLACK, [(0, 1), (1, 1)], wob=0)
            s.pen(e, 5, WHITE, [(0, 1), (1, 1)], wob=0)
        else:
            r = [(c[0] + u[0] * p - u[1] * q, c[1] + u[1] * p + u[0] * q) for p, q in ((-19, 0), (-13, -10), (0, -11), (13, -10), (19, 0), (13, 10), (0, 11), (-13, 10))]
            s.soft(r, None, 13, BLACK, press=[(0, 1), (1, 1)])
            s.soft(r, None, 4.4, WHITE, press=[(0, 1), (1, 1)])


# --- the same places under a fight -------------------------------------------------------------------------
# Only their rim, and so pale that nothing which matters loses by it (../../src/test/arena_check.gd measures it):
#   top    what stands at the far end, its foot on y = 0: nobody's feet get higher than that (world px, x from the middle). The
#          plate of the HUD lies over all but the lowest 62 px of it, so what one knows the place by is within them; phones show
#          300 px to each side
#   side   the foot of the walls left and right, x from the edge of the screen inward. Feet stay 26 px off the edge, so it is
#          never wider than 22, and it is a kerb, not a wall: one does stand right beside it
#   mark   a thing that lies on the floor in the two lower corners

TOP = (-460, -330, 460, 8)
SIDE = (-20, 0, 36, 1260)
MARK = (-110, -80, 110, 80)
RIM = (222, 222, 222)                      # its line; what is black on the home screen is SOLID here
SOLID = (238, 238, 238)


def pale(seed, box):
    s = Sheet(box, seed)
    s.ink, s.lw = RIM, 4.2
    return s


def alley_top():
    s = pale(5, TOP)
    w = 3.4
    # the hill, and the stairs up to it
    for x, y, wd in ((-46, -78, 66), (40, -84, 66)):
        s.block([(x - wd / 2, -40), (x - wd / 2, y), (x + wd / 2, y - 1), (x + wd / 2, -40)], WHITE, w * .8, skip=(3,))
        s.block([(x - wd / 2 - 5, y + 2), (x - wd * .2, y - 15), (x + wd * .22, y - 16), (x + wd / 2 + 5, y + 1)], WHITE, w * .8)
    s.tint([(-62, 0), (-46, -47), (46, -47), (62, 0)], WHITE)
    for i in range(5):
        y, k = -11.6 * i, 61 - 3.8 * i
        s.pen([(-k, y), (k, y)], w * .85, press=SIDES[i % 4])
    s.side((-62, 0), (-46, -48), w)
    s.side((62, 0), (46, -48), w)
    # left: the garden wall, its gate, what grows over it
    s.soft([(-470, -44), (-440, -66), (-412, -60), (-384, -76), (-350, -62), (-318, -70), (-284, -52), (-270, -40)], WHITE, w)
    s.block([(-520, 0), (-520, -44), (-84, -45), (-84, 0)], WHITE, w, skip=(0,))
    s.block([(-530, -43), (-530, -51), (-80, -52), (-79, -44)], WHITE, w)
    s.block([(-232, 0), (-232, -60), (-182, -60), (-182, 0)], SOLID, w * 1.1)
    s.pen([(-207, 0), (-207, -59)], w, WHITE)
    # right: the shop, its shutter down
    s.block([(86, 0), (86, -140), (560, -140), (560, 0)], WHITE, w, skip=(2,))
    s.block([(112, 0), (112, -34), (238, -34), (238, 0)], WHITE, w)
    for i in range(2):
        s.pen([(113, -8 - 9 * i), (237, -8.4 - 9 * i)], w * .8, press=SIDES[i % 4])
    for i in range(8):
        x0, x1 = 100 + i * 19, 119 + i * 19
        lip = [(x0, -31), (x0 + 4, -24.5), (x0 + 9.5, -22), (x1 - 4, -24.5), (x1, -31)]
        q = [(x0 + (176 - x0) * .08, -49), (x1 + (176 - x1) * .08, -49)]
        s.flat([q[0]] + [tuple(p) for p in curve(lip, 24)] + [q[1]], SOLID if i % 2 else WHITE)
        s.pen(lip, w * .85, wob=0)
    s.side((252, -31), (246, -49), w * .85)
    s.side((100, -31), (106, -49), w * .85)
    s.side((106, -50), (247, -50), w)
    s.block([(100, -55), (100, -76), (252, -77), (252, -55)], SOLID, w)
    # the pole, and the washing from it to the shop
    s.block([(-106, 2), (-104, -330), (-96, -330), (-94, 2)], WHITE, w)
    way = curve([(-96, -66), (-40, -54), (20, -52), (86, -62)], 100)
    s.pen([tuple(p) for p in way[::10]] + [tuple(way[-1])], w * .75, wob=0)
    on = lambda x: float(way[int(np.argmin(abs(way[:, 0] - x))), 1])
    x, y = -44, on(-44)
    s.block([(x - 11, y), (x - 11, y + 28), (x + 11, y + 29), (x + 11, y)], WHITE, w * .85)
    x, y = 20, on(20)
    s.block([(x - 9, y), (x - 20, y + 9), (x - 14, y + 15), (x - 9, y + 11), (x - 10, y + 32), (x + 11, y + 32), (x + 10, y + 11), (x + 15, y + 15), (x + 21, y + 8), (x + 10, y)], WHITE, w * .85)
    s.pen([(-560, -1), (-62, 0)], 4.4, press=SIDES[2])
    s.pen([(62, 0), (560, -1)], 4.4, press=SIDES[0])
    return s


def alley_side(right):
    s = pale(8 + right, SIDE)
    # a gutter of long stones, and where the rain goes
    s.tint([(-30, -20), (15, -20), (15, 1300), (-30, 1300)], WHITE)
    s.pen([(15, -20), (14, 500), (16, 800), (15, 1290)], 4, press=[(0, 1), (.3, .8), (.7, 1.1), (1, 1)], wob=0)
    y = -20
    while y < 1290:
        y += float(s.rng.uniform(150, 230))
        s.pen([(-24, y), (15, y + 1)], 3.6)
    for y in (300, 720) if right else (520, 1080):
        s.block([(-30, y), (15, y), (15, y + 40), (-30, y + 40)], WHITE, 3.6)
        for i in range(1, 4):
            s.pen([(-20, y + 10 * i), (11, y + 10 * i)], 3.4)
    return s


def alley_mark(right):
    s = pale(14 + right, MARK)
    if right:
        s.pen([(-96, 20), (-40, 4), (0, 14), (70, -8)], 5, press=QUICK)
        s.pen([(-40, 4), (-18, -14)], 3.6, press=QUICK)
        return s
    ring = lambda k: [(math.cos(t) * 74 * k, math.sin(t) * 33 * k) for t in np.linspace(0, TAU, 14, endpoint=False)]
    s.soft(ring(1), WHITE, 4.6)
    s.soft(ring(.82), WHITE, 3.6)
    for k in (-.45, 0, .45):
        l = math.sqrt(.62 - k * k)
        s.pen([(-74 * l, 33 * k * 1.4), (74 * l, 33 * k * 1.4)], 3.4)
    return s


def zoo_top():
    s = pale(6, TOP)
    w = 3.4
    # the tree behind the wall
    s.soft([(250, -40), (246, -74), (280, -100), (320, -88), (356, -112), (410, -104), (470, -80), (480, -40)], WHITE, w)
    # the gate
    for x in (-58, 58):
        s.block([(x - 8, 0), (x - 7, -48), (x + 7, -48), (x + 8, 0)], WHITE, w)
    arc = lambda rx, ry: [tuple(p) for p in curve([(math.cos(t) * rx, -44 + math.sin(t) * ry) for t in np.linspace(math.pi * 1.03, math.pi * 1.97, 9)], 40)]
    top, low = arc(72, 28), arc(47, 14)
    s.flat(top + low[::-1], SOLID)
    s.pen(top[::4] + [top[-1]], w, press=SIDES[0], wob=0)
    s.pen(low[::4] + [low[-1]], w, press=SIDES[2], wob=0)
    s.side(top[0], low[0], w)
    s.side(top[-1], low[-1], w)
    s.soft([(-7, -58), (-2, -63), (3, -63), (8, -58), (4, -54), (-3, -54)], WHITE, 0)
    for x, y in ((-9, -64), (-3, -68), (4, -68), (10, -64)):
        s.soft([(x - 2.4, y), (x, y - 3), (x + 2.4, y), (x, y + 3)], WHITE, 0)
    for q in ([(-48, -2), (-48, -36), (-14, -32), (-14, -2)], [(47, -1), (51, -35), (19, -40), (13, -6)]):
        for i in range(4):
            s.side(q[i], q[(i + 1) % 4], w * .85)
        m = [((q[a][0] + q[b][0]) / 2, (q[a][1] + q[b][1]) / 2) for a, b in ((0, 3), (1, 2))]
        s.pen(m, w * .7)
    # left: the cage, the dark in it, and the bars somebody bent
    s.tint([(-560, -8), (-560, -54), (-96, -54), (-96, -8)], SOLID, 0)
    for x in list(range(-452, -232, 24)) + list(range(-164, -96, 24)):
        s.pen([(x, -8), (x, -54)], w * 1.5, WHITE)
    for x, bow in ((-226, -19), (-186, 19)):
        s.pen([(x, -8), (x + bow * .8, -22), (x + bow, -32), (x + bow * .5, -45), (x, -54)], w * 1.5, WHITE, wob=0)
    s.block([(-560, 0), (-560, -9), (-92, -9), (-92, 0)], WHITE, w)
    s.block([(-570, -53), (-570, -66), (-86, -67), (-88, -54)], WHITE, w)
    # right: the elephant house
    s.block([(84, 0), (84, -58), (560, -59), (560, 0)], WHITE, w, skip=(2,))
    s.block([(77, -57), (77, -67), (560, -68), (560, -58)], WHITE, w, skip=(2,))
    hole = [tuple(p) for p in curve([(182 + x * .32, 1 + y * .32) for x, y in ELEPHANT], 200)]
    s.flat(hole, RIM)
    s.pen([(-560, -1), (-66, 0)], 4.4, press=SIDES[2])
    s.pen([(66, 0), (560, -1)], 4.4, press=SIDES[0])
    return s


def zoo_side(right):
    s = pale(30 + right, SIDE)
    # the edge of the grass, and a tuft here and there
    edge = []
    y = -30.0
    while y < 1290:
        edge.append((float(s.rng.uniform(9, 15)), y))
        y += float(s.rng.uniform(70, 110))
    edge.append((13, 1296))
    s.pen(edge, 4, press=[(0, 1), (.3, .8), (.7, 1.1), (1, 1)], wob=0)
    for y in (120, 410, 700, 990):
        y += float(s.rng.uniform(-40, 40))
        for dy, l in ((-9, 13), (0, 19), (9, 14)):
            s.pen([(1, y + dy), (l, y + dy * 1.5)], 6, s.ink, [(0, 1), (.4, .8), (1, .1)], wob=.3)
    return s


def zoo_mark(right):
    s = pale(40 + right, MARK)
    pts = ((-64, 40, -.5), (-6, 34, -.5), (28, -6, -.6), (78, -26, -.6)) if not right else ((-70, -16, .4), (-22, -26, .4), (14, 14, .5), (66, 14, .5))
    for x, y, t in pts:
        ca, sa = math.cos(t), math.sin(t)
        at = lambda u, v: (x + u * ca - v * sa, y + (u * sa + v * ca) * .7)
        s.soft([at(-13, 0), at(-9, -12), at(4, -13), at(11, -5), at(11, 5), at(4, 13), at(-9, 12)], SOLID, 0)
        for u, v in ((11, -17), (20, -6), (20, 6), (11, 17)):
            s.soft([at(u - 5, v), at(u, v - 4), at(u + 5, v), at(u, v + 4)], SOLID, 0)
    return s


GROUNDS = {1: (alley_top, alley_side, alley_mark), 2: (zoo_top, zoo_side, zoo_mark)}
HOMES = {1: alley, 2: zoo, 0: shut}
