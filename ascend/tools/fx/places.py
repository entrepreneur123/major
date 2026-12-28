"""THE PLACES of the lands, each drawn twice: the whole place in colour for the home screen, where the hero stands in it, and its
rim for the fight, pale, at the edge of the screen only. See arena.py for the hand."""
from arena import *

HOME = (-540, -960, 540, 300)              # the sheet of a home scene, px from the hero's mark: 9:22 phones to 3:4 tablets


# --- 1: the alley ------------------------------------------------------------------------------------------

SKY1 = (253, 241, 219)
ROAD1 = (246, 236, 220)
SHADE1 = (232, 219, 201)
BRICK = (236, 193, 158)
BRICK_D = (214, 162, 124)
PLASTER = (250, 240, 222)
PLASTER_D = (236, 221, 198)
SAGE = (222, 234, 224)
BUTTER = (249, 230, 192)
BUTTER_D = (240, 215, 170)
LEAF = (178, 209, 158)
MINT = (156, 205, 188)
MINT_D = (122, 178, 160)
SHUTTER = (205, 217, 222)
SHUTTER_D = (178, 194, 202)
GLASS = (196, 225, 231)
TILE = (150, 170, 178)
MUSTARD = (249, 205, 112)
SIGN = (92, 142, 176)
CONCRETE = (222, 216, 206)
CONCRETE_D = (199, 191, 179)
WHITE = (255, 253, 248)


def word(s, quad, strokes, w, col):
    """Strokes in a unit square laid into a quad (corners: top left, top right, bottom right, bottom left)."""
    a, b, c, d = (np.array(q, float) for q in quad)
    for st in strokes:
        pts = []
        for u, v in st:
            pts.append(tuple((a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v))
        s.pen(pts, w, col, press=[(0, .8), (.2, 1), (.8, .95), (1, .7)], wob=.4)


def alley(seed=11):
    s = Sheet(HOME, seed, SKY1)
    V = View(14, -235)
    L, R = -400, 400
    far, mid, near = (176, 164, 156), (128, 116, 112), BLACK

    # one cloud, and in front of it the hill at the end of the alley: houses standing on each other's shoulders, pale
    s.ink, s.lw = far, 3.2
    hill = [((-232, -486), 150, 130, 0), ((-112, -532), 112, 110, 1), ((8, -500), 136, 92, 2), ((132, -556), 124, 130, 1), ((240, -506), 140, 120, 0),
            ((-178, -392), 128, 120, 1), ((-66, -424), 126, 110, 0), ((50, -402), 112, 104, 2), ((158, -434), 126, 130, 0)]
    walls = [(251, 230, 205), (248, 220, 190), (238, 234, 218)]
    s.soft([(-196, -560), (-150, -622), (-84, -622), (-40, -684), (44, -694), (92, -640), (160, -640), (206, -580), (230, -520), (0, -500), (-190, -510)], WHITE, 0)
    for (x, y), w, h, k in hill:
        t = s.rng.uniform(-3, 3)
        s.block([(x - w / 2, y + h), (x - w / 2 + t, y), (x + w / 2 + t, y + s.rng.uniform(-4, 4)), (x + w / 2, y + h)], walls[k], skip=(3,))
        if k == 0:
            s.block([(x - w / 2 - 10 + t, y + 3), (x - w * .22, y - 32), (x + w * .24, y - 33), (x + w / 2 + 9 + t, y + 3)], (226, 212, 196))
        elif k == 1:
            s.block([(x - w / 2 - 5 + t, y + 4), (x - w / 2 - 5 + t, y - 8), (x + w / 2 + 5 + t, y - 9), (x + w / 2 + 5 + t, y + 4)], (242, 226, 204))
        s.block([(x - 15, y + 60), (x - 14, y + 32), (x + 12, y + 31), (x + 12, y + 59)], (228, 234, 230), 2.8)
    # a water tank on one of the roofs: every such hill has one
    s.soft([(-134, -541), (-134, -572), (-112, -579), (-90, -572), (-90, -541), (-112, -537)], (190, 217, 226), 3.0)
    s.pen([(-133, -564), (-112, -559), (-91, -564)], 2.6)

    # the stairs
    s.ink, s.lw = mid, 3.8
    z = 3.3
    x0, x1, y0 = V.at(-330, 0, z)[0], V.at(330, 0, z)[0], V.at(0, 0, z)[1]
    s.tint([(x0 - 60, y0 + 4), (x0 - 60, y0 - 176), (x1 + 60, y0 - 176), (x1 + 60, y0 + 4)], (243, 229, 209))
    n = 8
    cx = (x0 + x1) / 2
    for i in range(n):
        u, v = i / n, (i + 1) / n
        k0, k1 = 1 - .34 * u, 1 - .34 * v
        a0, a1 = cx + (x0 - cx) * k0, cx + (x1 - cx) * k0
        ya, yb = y0 - 150 * u ** .92, y0 - 150 * v ** .92
        ym = ya - (ya - yb) * .55
        s.tint([(a0, ya), (a0, yb + 4), (a1, yb + 4), (a1, ya)], (253, 245, 231))
        s.tint([(a0, ya), (a0, ym), (a1, ym), (a1, ya)], (234, 219, 199))
        s.pen([(a0, ym), (a1, ym)], 3.0, press=SIDES[i % 4])
    s.side((x0, y0), (cx + (x0 - cx) * .66, y0 - 150))
    s.side((x1, y0), (cx + (x1 - cx) * .66, y0 - 150))
    # its rail
    s.pen([(x1 + 4, y0 - 56), (cx + (x1 - cx) * .68, y0 - 192)], 4.4)
    for u in (0.02, .5, .98):
        k = 1 - .34 * u
        s.pen([(cx + (x1 - cx) * k + 2, y0 - 150 * u), (cx + (x1 - cx) * k + 2, y0 - 56 - 137 * u)], 3.6)

    # the road, and the shadow of the shop on it
    s.tint([V.at(L, 0, 3.3), V.at(R, 0, 3.3), (560, V.at(R, 0, .72)[1]), (560, 320), (-560, 320), (-560, V.at(L, 0, .72)[1])], ROAD1, 0)
    s.tint([V.at(R, 0, 3.3), V.at(R - 210, 0, 3.3), V.at(R - 190, 0, 1.9), V.at(R - 250, 0, 1.86), V.at(R - 200, 0, .98), (560, 150), (560, -40)], SHADE1)
    s.wash([V.at(R - 196, 0, 1.5), V.at(R - 206, 0, 1.22), V.at(R - 208, 0, .98)], 26, SHADE1, .7, 4)

    # left, far: a plaster house of two floors
    s.ink, s.lw = near, 5.0
    s.block(V.quad(L, 1.78, 3.3, 0, -850), SAGE, skip=())
    s.block([V.at(L - 20, -850, 1.72), V.at(L - 20, -905, 1.72), V.at(L + 24, -905, 3.36), V.at(L + 24, -850, 3.36)], WHITE)
    s.block(V.quad(L, 2.06, 2.62, -520, -720), GLASS, 4.6)
    s.pen([V.at(L, -520, 2.32), V.at(L, -720, 2.32)], 4)
    s.block(V.quad(L + 26, 1.98, 2.72, -496, -520), WHITE, 4)
    s.block(V.quad(L, 2.62, 2.98, 0, -300), (206, 172, 140), 4)

    # left, near: the garden wall with its steel gate, and what grows over it
    s.lw = 7.0
    bush = [V.at(L - 60, -430, 1.78), (-206, -424), (-222, -474), (-262, -494), (-300, -470), (-338, -508), (-396, -498), (-430, -536), (-520, -530), (-580, -430), (-400, -330)]
    s.soft(bush, LEAF, 6.4)
    for x, y in ((-256, -448), (-340, -466), (-306, -430), (-420, -470), (-392, -430)):
        s.pen([(x - 17, y + 4), (x - 4, y - 11), (x + 11, y - 2)], 6, press=SWELL)
    s.block(V.quad(L, .7, 1.78, 0, -430), BRICK, skip=())
    bricks(s, V, L, [(1.6, 1.76, 1), (1.54, 1.72, 2), (1.6, 1.77, 6), (1.56, 1.7, 7), (.84, 1.08, 2), (.84, 1.02, 3), (.84, 1.06, 6), (.8, .98, 7)], 9, 430)
    s.block([V.at(L - 26, -430, .68), V.at(L - 26, -472, .68), V.at(L + 22, -472, 1.82), V.at(L + 22, -430, 1.82)], CONCRETE)
    # the gate: two steel leaves in a frame
    z0, z1, zm = 1.12, 1.52, 1.3
    s.block(V.quad(L + 6, z0, z1, 0, -384), MINT, 7)
    s.pen([V.at(L + 6, -2, zm), V.at(L + 6, -382, zm)], 6.4, press=SIDES[0])
    for za, zb in ((z0 + .03, zm - .025), (zm + .025, z1 - .03)):
        for ya, yb in ((-36, -162), (-206, -350)):
            s.block(V.quad(L + 6, za, zb, ya, yb), MINT_D, 4.8)
    for z in (zm - .03, zm + .03):
        x, y = V.at(L + 6, -184, z)
        s.soft([(x - 5, y - 8), (x + 5, y - 8), (x + 5, y + 8), (x - 5, y + 8)], MUSTARD, 4)

    # right, far: a low house under a tiled roof
    s.lw = 5.0
    s.block(V.quad(R, 2.0, 3.3, 0, -400), PLASTER)
    s.block([V.at(R - 40, -388, 1.94), V.at(R + 90, -560, 2.0), V.at(R + 90, -560, 3.3), V.at(R - 40, -388, 3.4)], TILE)
    for z in (2.2, 2.44, 2.72, 3.02):
        s.pen([V.at(R - 40, -388, z), V.at(R + 90, -560, z)], 4, press=QUICK)
    s.block(V.quad(R, 2.36, 2.8, 0, -290), (206, 172, 140), 4.4)

    # right, near: the corner shop, its shutter down
    s.lw = 7.0
    s.block(V.quad(R, .68, 1.98, 0, -1000), BUTTER)
    s.block([V.at(R + 20, -1000, .66), V.at(R + 20, -1062, .66), V.at(R - 26, -1062, 2.04), V.at(R - 26, -1000, 2.04)], WHITE)
    s.block(V.quad(R, 1.28, 1.72, -660, -880), GLASS, 6)
    s.pen([V.at(R, -660, 1.48), V.at(R, -880, 1.48)], 5.4)
    s.block(V.quad(R - 24, 1.24, 1.78, -634, -660), WHITE, 5)
    # shutter
    s.block(V.quad(R, .8, 1.76, 0, -372), SHUTTER, 6.4)
    s.tint(V.quad(R, .8, 1.75, -296, -370), SHUTTER_D)
    for i, y in enumerate(range(-37, -371, -37)):
        s.pen([V.at(R, y, .8), V.at(R, y, 1.755)], 4.4, press=SIDES[i % 4])
    x, y = V.at(R, -20, 1.36)
    s.pen([(x - 13, y - 5), (x + 14, y + 4)], 8)
    # the sign over it
    s.block([V.at(R - 20, -450, .84), V.at(R - 20, -590, .84), V.at(R - 20, -590, 1.86), V.at(R - 20, -450, 1.86)], SIGN, 6.6)
    A = lambda z0, z1: [V.at(R - 20, -572, z0), V.at(R - 20, -572, z1), V.at(R - 20, -468, z1), V.at(R - 20, -468, z0)]
    word(s, A(1.76, 1.5), [[(.5, .06), (.36, .26), (.12, .46)], [(.48, .14), (.64, .3), (.88, .44)], [(.04, .62), (.96, .6)], [(.34, .62), (.32, .98)], [(.66, .62), (.68, .98)]], 8, WHITE)
    word(s, A(1.45, 1.2), [[(.04, .16), (.6, .14)], [(.2, .16), (.22, .72)], [(.44, .16), (.42, .72)], [(.02, .8), (.62, .74)], [(.64, .46), (.86, .46)], [(.88, .04), (.88, 1)]], 9, WHITE)
    awning(s, V, R)

    # the pole, and the washing that hangs from it to the shop
    s.lw = 7.0
    pole(s, V)
    washing(s)

    # the road's own marks: the drain cover, a crack
    s.ink = (104, 92, 84)
    cover(s, -204, -18, 66)
    crack = (186, 170, 152)
    s.pen([(118, 6), (186, -10), (234, -1), (298, -16)], 4.6, crack, press=QUICK)
    s.pen([(186, -10), (212, -26)], 3.4, crack, press=QUICK)
    return s


def bricks(s, V, X, rows, n, top):
    """A few bricks here and there: the eye lays the rest of the wall itself. rows = (z from, z to, which course from the floor)"""
    h = top / n
    for z0, z1, k in rows:
        y0, y1 = -h * k, -h * (k + 1)
        s.pen([V.at(X, y1, z0), V.at(X, y1, z1)], 3.8, (128, 84, 62))
        s.pen([V.at(X, y0, z0 + .02), V.at(X, y0, z1 - .01)], 3.8, (128, 84, 62))
        m = max(1, int((z1 - z0) / .09))
        for i in range(m + 1):
            z = z0 + (z1 - z0) * (i + .25) / (m + .4)
            s.pen([V.at(X, y0, z), V.at(X, y1, z)], 3.6, (128, 84, 62), wob=.3)


def awning(s, V, R):
    z0, z1, n = .84, 1.84, 8
    top = lambda z: V.at(R - 4, -440, z)
    low = lambda z: V.at(R - 84, -366, z)
    zs = [z0 + (z1 - z0) * (i / n) ** 1.0 for i in range(n + 1)]
    for i in range(n):
        c = MUSTARD if i % 2 else WHITE
        a, b = low(zs[i]), low(zs[i + 1])
        s.tint([top(zs[i]), a, b, top(zs[i + 1])], c, 0)
        d = 44 / ((zs[i] + zs[i + 1]) / 2)
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + d)
        lip = [a, (a[0] * .76 + m[0] * .24, a[1] * .36 + m[1] * .64), m, (b[0] * .76 + m[0] * .24, b[1] * .36 + m[1] * .64), b]
        s.flat([tuple(p) for p in curve(lip, 40)], c)
        s.pen(lip, 5.6, press=EVEN, wob=0)
        if i:
            s.pen([top(zs[i]), a], 4.4)
    s.side(top(z0), top(z1), 6)
    s.side(low(z0), low(z1), 5.4)
    s.side(low(z1), top(z1), 6)
    s.side(low(z0), top(z0), 6)


def pole(s, V):
    z = 1.5
    x, y = V.at(-330, 0, z)
    t = V.at(-322, -1030, z)
    w0, w1 = 15, 11
    body = [(x - w0, y), (t[0] - w1, t[1]), (t[0] + w1, t[1]), (x + w0, y)]
    # its wires first: away over our heads to the left, and down the street
    for dy, end in ((0, -905), (26, -868), (54, -838)):
        s.pen([(t[0] - 40, t[1] + 22 + dy), (t[0] - 160, t[1] - 4 + dy), (-580, end)], 4, press=SIDES[1], wob=0)
    s.block(body, CONCRETE, 6, skip=(3,))
    s.tint([(x + 1, y - 2), (t[0] + 2, t[1] + 3), (t[0] + w1 - 2, t[1] + 3), (x + w0 - 3, y - 2)], CONCRETE_D)
    # arms, the pot
    for dy, l in ((26, 52), (58, 42)):
        s.block([(t[0] - l, t[1] + dy + 5), (t[0] - l, t[1] + dy - 5), (t[0] + l, t[1] + dy - 7), (t[0] + l, t[1] + dy + 3)], (176, 150, 128), 4.6)
        for k in (-.86, .8):
            s.soft([(t[0] + l * k - 5, t[1] + dy - 6), (t[0] + l * k - 4, t[1] + dy - 18), (t[0] + l * k + 4, t[1] + dy - 18), (t[0] + l * k + 5, t[1] + dy - 6)], WHITE, 3.6)
    s.soft([(t[0] + 12, t[1] + 92), (t[0] + 18, t[1] + 86), (t[0] + 44, t[1] + 86), (t[0] + 48, t[1] + 94), (t[0] + 48, t[1] + 150), (t[0] + 40, t[1] + 158), (t[0] + 18, t[1] + 158), (t[0] + 12, t[1] + 148)], SHUTTER, 5)
    s.pen([(t[0] + 14, t[1] + 108), (t[0] + 46, t[1] + 107)], 3.8)
    # a paper that was stuck on it, and the yellow band everybody drives into
    s.block([(x - 15, y - 118), (x - 14, y - 164), (x + 12, y - 165), (x + 14, y - 119)], WHITE, 4.4)
    s.pen([(x - 8, y - 148), (x + 6, y - 149)], 3)
    s.pen([(x - 8, y - 136), (x + 3, y - 137)], 3)


def washing(s):
    a, m, b = (-222, -668), (30, -616), (268, -676)
    way = curve([a, (-100, -632), m, (160, -630), b], 200)
    s.pen([tuple(p) for p in way[::12]] + [b], 3.8, press=EVEN, wob=0)

    def on(x):
        i = int(np.argmin(abs(way[:, 0] - x)))
        return float(way[i, 1])

    def peg(x):
        y = on(x)
        s.pen([(x, y - 9), (x + 1, y + 9)], 6, press=EVEN)
    # a towel, a shirt, a sock and its brother
    y0, y1 = on(-138), on(-66)
    s.block([(-138, y0), (-66, y1), (-62, y1 + 92), (-100, y1 + 98), (-141, y0 + 90)], MUSTARD, 5.4)
    s.pen([(-139, y0 + 68), (-100, y1 + 76), (-64, y1 + 72)], 4.4)
    x = 26
    y = on(x)
    shirt = [(x - 34, y - 1), (x - 66, y + 26), (x - 50, y + 48), (x - 34, y + 36), (x - 36, y + 108), (x + 38, y + 110), (x + 36, y + 38), (x + 54, y + 48), (x + 68, y + 24), (x + 36, y + 1)]
    s.block(shirt, WHITE, 5.4, skip=(9,))
    s.pen([(x - 34, y), (x - 14, y + 1), (x, y + 16), (x + 16, y + 1), (x + 36, y + 1)], 5)
    s.pen([(x - 34, y + 60), (x + 36, y + 62)], 6.4, SIGN)
    s.pen([(x - 35, y + 78), (x + 37, y + 80)], 6.4, SIGN)
    for x, t in ((124, -4), (164, 5)):
        y = on(x)
        s.soft([(x - 11, y), (x + 11, y - 1), (x + 12 + t, y + 40), (x + 30 + t, y + 52), (x + 28 + t, y + 66), (x + 4 + t, y + 66), (x - 10 + t, y + 48)], MINT, 5, n=200)
        s.pen([(x - 10, y + 13), (x + 12, y + 12)], 4)
    for x in (-134, -70, -4, 58, 124, 164):
        peg(x)


def cover(s, x, y, r):
    ring = lambda k, n=14: [(x + math.cos(a) * r * k, y + math.sin(a) * r * k * .27) for a in np.linspace(0, TAU, n, endpoint=False)]
    s.soft(ring(1), CONCRETE_D, 5)
    s.soft(ring(.84), CONCRETE, 3.6)
    for k in (-.44, 0, .44):
        l = math.sqrt(max(0, .7 - k * k))
        s.pen([(x - r * l, y + r * .27 * k * 1.5), (x + r * l, y + r * .27 * k * 1.5)], 3.6, press=EVEN)
    s.pen([(x, y - r * .19), (x + 1, y + r * .19)], 3.4)


# --- 2: the zoo, the morning after ---------------------------------------------------------------------------

SKY2 = (224, 242, 243)
ROAD2 = (250, 242, 216)
SHADE2 = (236, 226, 192)
GRASS = (190, 219, 158)
GRASS_D = (160, 197, 132)
TREE = (166, 208, 160)
TREE_D = (134, 184, 136)
TREE_FAR = (205, 230, 206)
WOOD = (222, 184, 132)
WOOD_D = (192, 150, 102)
STONE = (240, 218, 184)
STONE_D = (217, 190, 150)
STEEL = (206, 218, 222)
INSIDE = (188, 206, 206)
INSIDE_D = (166, 186, 188)

# an elephant from the side, px over the ground, walking to the left with its trunk up
ELEPHANT = ((78, 0), (80, -34), (84, -62), (94, -86), (90, -112), (72, -134), (40, -146), (4, -146), (-22, -138), (-34, -150), (-56, -156), (-78, -146), (-92, -124), (-102, -104), (-112, -108),
            (-116, -128), (-112, -150), (-124, -160), (-136, -146), (-136, -112), (-126, -84), (-108, -72), (-92, -74), (-80, -70), (-66, -56), (-64, -30), (-64, 0), (-30, 0), (-28, -30), (-20, -42),
            (14, -44), (38, -42), (44, -28), (46, 0))


def leaves(s, pts, col, w, marks=(), d=1.0):
    s.soft(pts, col, w)
    for x, y in marks:
        s.pen([(x - 19 * d, y + 3 * d), (x - 5 * d, y - 12 * d), (x + 13 * d, y - 1 * d)], w * .95, press=SWELL)


def tuft(s, x, y, k, col=GRASS):
    for dx, h in ((-13, 17), (-3, 27), (8, 20)):
        s.pen([(x + dx * k, y), (x + dx * 1.3 * k, y - h * k)], 7 * k, col, [(0, 1), (.4, .8), (1, .1)], wob=.4)


def zoo(seed=23):
    s = Sheet(HOME, seed, SKY2)
    V = View(-8, -235)
    L, R = -404, 404
    far, mid, near = (158, 176, 164), (112, 122, 112), BLACK

    # behind everything: a cloud, and the wood round the zoo
    s.soft([(60, -560), (96, -626), (160, -632), (206, -700), (296, -706), (340, -650), (420, -640), (450, -560), (300, -530)], (255, 255, 255), 0)
    s.ink, s.lw = far, 3.4
    leaves(s, [(-330, -150), (-320, -420), (-268, -470), (-214, -446), (-170, -506), (-104, -500), (-70, -452), (-14, -470), (36, -520), (104, -500), (128, -450), (184, -470), (240, -440), (300, -380), (300, -150)], TREE_FAR, 3.4,
           ((-190, -440), (-120, -462), (40, -470), (110, -430), (176, -420)), .8)

    # the gate at the end: two posts, the board across them, one leaf of it off its hinge
    s.ink, s.lw = mid, 4.0
    y0 = V.at(0, 0, 3.3)[1]
    s.tint([(-92, y0 + 3), (-92, y0 - 150), (78, y0 - 150), (78, y0 + 3)], (238, 246, 238))
    for x in (-104, 86):
        s.block([(x - 15, y0 + 2), (x - 14, y0 - 212), (x + 13, y0 - 212), (x + 14, y0 + 2)], STONE)
        s.block([(x - 20, y0 - 212), (x - 18, y0 - 228), (x + 17, y0 - 228), (x + 19, y0 - 212)], STONE_D)
    arch = lambda k, n=9: [(-9 + math.cos(a) * 108 * k, y0 - 168 + math.sin(a) * 104 * k) for a in np.linspace(math.pi * 1.06, math.pi * 1.94, n)]
    top, low = [tuple(p) for p in curve(arch(1.14), 40)], [tuple(p) for p in curve(arch(.68), 40)]
    s.tint(top + low[::-1], WOOD, 0, (1, 1))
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
        q = [(m[0] + ex[0] * u * g - ey[0] * v * g, m[1] + ex[1] * u * g - ey[1] * v * g) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        word(s, q, st, 5.0, (92, 66, 44))
    leaf = lambda o, x, y, t: [(x + math.cos(t) * u * o - math.sin(t) * v, y + math.sin(t) * u * o + math.cos(t) * v) for u, v in ((0, 0), (0, -132), (72, -118), (72, 0))]
    for o, x, y, t in ((1, -88, y0, 0.0), (-1, 74, y0 + 10, .2)):
        q = leaf(o, x, y, t)
        for i in range(4):
            s.side(q[i], q[(i + 1) % 4], 4.2)
        for u in (.25, .5, .75):
            a = [q[0][i] + (q[3][i] - q[0][i]) * u for i in (0, 1)]
            b = [q[1][i] + (q[2][i] - q[1][i]) * u for i in (0, 1)]
            s.pen([a, b], 3.2)

    # the ground
    s.tint([V.at(L, 0, 3.3), V.at(R, 0, 3.3), (560, V.at(R, 0, 3.3)[1]), (560, 320), (-560, 320), (-560, V.at(L, 0, .72)[1])], ROAD2, 0)
    s.tint([V.at(L, 0, 3.3), V.at(L + 150, 0, 3.3), V.at(L + 120, 0, 2.2), V.at(L + 170, 0, 1.7), V.at(L + 130, 0, 1.0), (-560, 130), (-560, -20)], SHADE2)

    # right: a tree, and in front of it the elephant house. This is the way he left it
    s.ink, s.lw = near, 5.4
    s.block([(272, -300), (266, -500), (300, -500), (310, -300)], WOOD_D, 5.4)
    leaves(s, [(176, -470), (140, -516), (158, -574), (204, -588), (206, -640), (258, -684), (314, -670), (356, -716), (424, -710), (456, -664), (520, -676), (590, -620), (600, -470), (520, -410), (440, -436), (372, -404), (300, -430), (236, -418)], TREE, 6.4,
           ((222, -520), (300, -610), (276, -490), (384, -640), (404, -520), (340, -556), (470, -590)))
    s.lw = 7.0
    x0, y1, top = 134, -96, -368
    s.block([(x0 + 2, y1 - 1), (x0, top), (104, -334), (104, -132)], STONE_D, 5.4)
    s.tint([(104, -132), (x0, y1), (600, y1 + 8), (600, y1 + 66), (x0 + 60, y1 + 44), (112, y1 + 4)], SHADE2)
    s.block([(x0, y1), (x0 - 2, top), (600, top - 16), (600, y1 + 8)], STONE, skip=(2,))
    seams(s, ((168, 236, 1), (360, 450, 2), (330, 420, 3), (470, 560, 5), (150, 214, 6), (440, 540, 6)), 7, y1, -top + y1)
    s.block([(x0 - 40, top + 4), (x0 - 36, top - 30), (600, top - 50), (600, top - 12)], WHITE, skip=(2,))
    c = 262
    ring = lambda dx, dy: [tuple(p) for p in curve([(c + x * 1.08 + dx, y1 + 1 + y * 1.16 + dy) for x, y in ELEPHANT], 260)]
    hole, back = ring(0, 0), ring(15, -5)
    clip = Image.new("L", s.im.size, 0)
    ImageDraw.Draw(clip).polygon(s._px(hole), fill=255)
    was = s.im.copy()
    s.flat(hole, STONE_D)
    s.flat(back, SKY2)
    s.flat([(100, -60), (100, -132), (190, -146), (250, -138), (330, -152), (420, -140), (420, -60)], GRASS)
    s.pen(back[::5], 5, press=[(0, 1), (1, 1)], wob=0)
    s.im = Image.composite(s.im, was, clip)
    s.d = ImageDraw.Draw(s.im)
    s.pen(hole[::3], 7.4, press=[(0, .8), (.2, 1.15), (.45, .85), (.7, 1.2), (.9, .9), (1, 1.1)], wob=0)
    # what it left of the wall
    for x, y, r, a in ((178, -62, 19, .3), (214, -44, 27, -.25), (330, -58, 16, .9), (280, -36, 14, .5)):
        rubble(s, x, y, r, a)

    # left, far: a hedge
    s.lw = 5.0
    leaves(s, [(-214, -118), (-216, -210), (-186, -244), (-160, -226), (-138, -240), (-112, -214), (-104, -160), (-108, -150)], TREE, 4.8, ((-176, -206), (-138, -196), (-156, -160)), .7)

    # left, near: the big cage and the bars somebody bent
    s.lw = 7.0
    leaves(s, [(-330, -560), (-300, -640), (-346, -700), (-410, -704), (-440, -780), (-540, -800), (-620, -700), (-620, -500), (-420, -480)], TREE_D, 6.4, ((-370, -610), (-440, -690), (-480, -600)))
    cage(s, V, L, .72, 1.92, -640, (.8, .9, 1.0, 1.1, 1.2), (1.31, 1.7), (1.82,), 6.4)

    # the signpost
    s.lw = 6.0
    post(s, -166, -92)

    # grass at the feet of the walls, and the tracks: all of them lead away
    for x, y, k in ((-262, -96, .9), (-330, -56, 1.1), (-206, -124, .7), (392, -60, 1.0), (118, -100, .7)):
        tuft(s, x, y, k, GRASS_D)
    way = curve([(-346, 6), (-250, -2), (-160, -30), (-96, -74), (-56, -128)], 100)      # (none under a line that is read: title_screen.gd)
    for i, k in enumerate(range(4, 97, 15)):
        d = way[k + 2] - way[k - 2]
        a = math.atan2(d[1], d[0])
        side = 1 if i % 2 else -1
        track(s, way[k][0] - math.sin(a) * 24 * side, way[k][1] + math.cos(a) * 13 * side, a, 1 + way[k][1] / 420)
    return s


def track(s, x, y, a, k):
    """A big paw in the sand, on its way along a: the ball, and four toes in front of it. The ground lies down, so it is flat."""
    ca, sa = math.cos(a), math.sin(a)
    at = lambda u, v: (x + (u * ca - v * sa) * k, y + (u * sa + v * ca) * .46 * k)
    s.soft([at(-17, 0), at(-13, -15), at(3, -17), at(13, -7), at(13, 7), at(3, 17), at(-13, 15)], SHADE2, 0)
    for u, v in ((13, -21), (24, -8), (24, 8), (13, 21)):
        s.soft([at(u - 6, v), at(u, v - 5), at(u + 7, v), at(u, v + 5)], SHADE2, 0)


def rubble(s, x, y, r, a):
    q = [(x + math.cos(a + t) * r * k, y - r * .35 + math.sin(a + t) * r * k * .62) for t, k in ((0, 1.1), (1.1, .9), (2.0, 1.0), (3.1, 1.15), (4.2, .85), (5.2, 1.0))]
    s.block(q, STONE, 5.6)
    m = (x - r * .1, y - r * .42)
    s.pen([q[4], m, q[1]], 4.2)


def seams(s, rows, n, y, h, col=(170, 134, 94)):
    """A few of the stones a wall is laid of. rows = (from, to, which course from the ground)"""
    h /= n
    for x0, x1, k in rows:
        for v in (0, 1):
            s.pen([(x0 - 6 * v, y - h * (k + v)), (x1 + 8 * v, y - h * (k + v) - 2)], 4.6, col, press=SIDES[(k + v) % 4])
        for u in (.24, .82):
            s.pen([(x0 + (x1 - x0) * u, y - h * k), (x0 + (x1 - x0) * u + 1, y - h * (k + 1))], 4.4, col, wob=.3)


def cage(s, V, X, z0, z1, top, front, gap, rear, w):
    """A cage along the side X: a stone foot, bars, a roof. The bars left and right of gap were pushed apart."""
    foot = -64
    s.tint(V.quad(X, z0, z1, foot, top), INSIDE, 0)
    s.tint([V.at(X, foot, z0), V.at(X, foot - 150, z0), V.at(X, foot - 110, z1), V.at(X, foot, z1)], INSIDE_D)
    # the apes' tyre on its rope
    z = (gap[0] + gap[1]) / 2 + .02
    c = V.at(X - 30, -290, z)
    s.pen([V.at(X - 30, top, z), (c[0] + 2, c[1] - 30)], 5)
    oval = lambda k: [(c[0] + math.cos(t) * 21 * k, c[1] + math.sin(t) * 33 * k) for t in np.linspace(0, TAU, 10, endpoint=False)]
    s.soft(oval(1), (126, 130, 136), 5.6)
    s.soft(oval(.46), INSIDE, 4.6)

    def bar(z, bow=0.0, lean=0.0):
        k = w * 1.9 / z
        y = lambda u: foot + (top - foot) * u
        pts = [V.at(X, y(0), z), V.at(X + 6, y(.2), z + bow * .42), V.at(X + 10, y(.48), z + bow), V.at(X + 6, y(.76), z + bow * .5 + lean), V.at(X, y(1), z + lean)]
        s.pen(pts, k + 7.0, s.ink, [(0, 1), (.4, .94), (.7, 1.04), (1, 1)], wob=0, rough=.05)
        s.pen(pts, k - 1.4, STEEL, [(0, 1), (.5, .92), (1, 1)], wob=0, rough=.05)
    rail = foot + (top - foot) * .72
    s.pen([V.at(X, rail, z0), V.at(X, rail, gap[0] - .05)], w * 1.5)
    for z in front:
        bar(z)
    for z in rear:
        bar(z)
    bar(gap[0] + .04, -.1)
    bar(gap[0] + .1, -.13)
    bar(gap[1] - .06, .1)
    s.block([V.at(X + 12, 0, z0 - .02), V.at(X + 12, foot, z0 - .02), V.at(X + 12, foot, z1 + .03), V.at(X + 12, 0, z1 + .03)], STONE)
    s.block([V.at(X - 20, top, z0 - .03), V.at(X - 20, top - 62, z0 - .03), V.at(X + 26, top - 62, z1 + .05), V.at(X + 26, top, z1 + .05)], WOOD)
    q = V.at(X, 0, z1)
    s.block([V.at(X, foot, z1 - .035), V.at(X, top, z1 - .035), V.at(X, top, z1 + .02), V.at(X, foot, z1 + .02)], WOOD_D, w * .9)


def post(s, x, y):
    """The signpost: three boards that point three ways, one of them by its last nail."""
    s.block([(x - 8, y), (x - 7, y - 330), (x + 7, y - 332), (x + 9, y)], WOOD_D)
    for cy, dr, t, l in ((-296, 1, -.05, 62), (-226, -1, .04, 60), (-150, 1, .62, 58)):
        c = (x + (4 if t < .3 else 12), y + cy + (0 if t < .3 else 14))
        q = [(-l, -21), (l * .72, -23), (l * 1.06, 0), (l * .72, 22), (-l, 21)]
        ca, sa = math.cos(t), math.sin(t)
        q = [(c[0] + (u * dr) * ca - v * sa, c[1] + (u * dr) * sa + v * ca) for u, v in q]
        s.block(q, WOOD, 5.4)
        g = lambda u, v: (c[0] + u * dr * ca - v * sa, c[1] + u * dr * sa + v * ca)
        ink = (110, 78, 48)
        if cy == -296:       # a paw
            s.soft([g(-9, 6), g(-3, -1), g(4, -1), g(10, 6), g(6, 12), g(0, 10), g(-6, 12)], ink, 0)
            for u, v in ((-13, -3), (-5, -10), (5, -10), (13, -3)):
                s.soft([g(u - 3.4, v), g(u, v - 4.4), g(u + 3.4, v), g(u, v + 4.4)], ink, 0)
        elif cy == -226:     # a banana, for the apes
            s.pen([g(-18, -8), g(-8, 7), g(10, 9), g(20, -3)], 12, ink, [(0, .3), (.3, .9), (.7, 1), (1, .2)], wob=0)
        else:                # a fish
            s.pen([g(-20, 0), g(-2, -1), g(16, 0)], 18, ink, [(0, .1), (.4, 1), (.8, .5), (1, .2)], wob=0)
            s.pen([g(14, 0), g(24, -9)], 7, ink, [(0, .4), (1, 1)], wob=0)
            s.pen([g(14, 0), g(24, 8)], 7, ink, [(0, .4), (1, 1)], wob=0)
        s.pen([g(-3 if t < .3 else -44, -14 if t < .3 else -12), g(-2 if t < .3 else -43, -13 if t < .3 else -11)], 6, press=[(0, 1), (1, 1)], wob=0)


# --- the lands that are not made yet: one gate for all of them ---------------------------------------------

G_SKY = (240, 241, 244)
G_ROAD = (230, 231, 235)
G_SHADE = (214, 216, 222)
G_WALL = (222, 224, 229)
G_WALL_D = (201, 204, 211)
G_DOOR = (188, 192, 201)
G_DOOR_D = (168, 172, 182)
G_LINE = (74, 76, 84)
G_IRON = (150, 154, 164)
G_LOCK = (246, 246, 248)


def shut(seed=37):
    """A gate three men high, chained. Nobody knows what is behind it, so nothing of it is to be seen: greys, and one light over the wall."""
    s = Sheet(HOME, seed, G_SKY)
    s.ink, s.lw = G_LINE, 7.0
    foot, top, w = -96, -640, 236
    s.soft([(-440, -560), (-350, -668), (-210, -682), (-110, -764), (60, -770), (150, -700), (310, -694), (410, -600), (470, -520), (0, -460), (-450, -500)], (250, 250, 252), 0)
    # the wall left and right
    for d in (-1, 1):
        x = d * (w + 66)
        s.block([(x, foot), (x, top + 110), (d * 600, top + 118), (d * 600, foot + 4)], G_WALL, skip=(2,))
        s.block([(x, top + 114), (x, top + 68), (d * 600, top + 74), (d * 600, top + 120)], G_WALL_D, skip=(2,))
        for x0, x1, y in ((330, 430, -210), (372, 500, -262), (400, 520, -440), (340, 440, -388)):
            for v in (0, 52):
                s.pen([(d * x0, y - v), (d * x1, y - v - 2)], 5, G_WALL_D)
            s.pen([(d * (x0 + 30), y), (d * (x0 + 30), y - 52)], 5, G_WALL_D)
            s.pen([(d * (x1 - 16), y), (d * (x1 - 16), y - 52)], 5, G_WALL_D)
    # the road, and what the wall throws on it
    s.tint([(-560, foot), (560, foot), (560, 320), (-560, 320)], G_ROAD, 0)
    s.tint([(-560, foot), (560, foot), (560, foot + 40), (300, foot + 34), (180, foot + 46), (-170, foot + 42), (-320, foot + 34), (-560, foot + 44)], G_SHADE)
    # two leaves, each of five boards and two irons
    for d in (-1, 1):
        s.block([(d * 3, foot), (d * 3, top + 34), (d * w * .5, top + 8), (d * w, top + 60), (d * w, foot)], G_DOOR)
        s.tint([(d * (w - 40), foot - 4), (d * (w - 40), top + 48), (d * (w - 5), top + 66), (d * (w - 5), foot - 4)], G_DOOR_D)
        for k in (.2, .4, .6, .8):
            y = top + 34 - 24 * math.sin(k * math.pi)
            s.pen([(d * w * k, foot - 6), (d * w * k, y + 14)], 4.6, G_DOOR_D if k == .8 else (128, 132, 142), press=SIDES[int(k * 5) % 4])
        for y in (-176, -548):
            s.block([(d * 14, y - 5), (d * 14, y - 40), (d * (w - 4), y - 44), (d * (w - 4), y - 2)], G_IRON, 6)
            for k in (.2, .5, .8):
                c = (d * w * k, y - 22)
                s.soft([(c[0] - 6, c[1]), (c[0], c[1] - 6), (c[0] + 6, c[1]), (c[0], c[1] + 6)], G_LOCK, 3.6)
    # the posts that hold them
    for d in (-1, 1):
        x = d * (w + 38)
        s.block([(x - 40, foot + 8), (x - 38, top - 14), (x + 38, top - 14), (x + 40, foot + 8)], G_WALL, 7.4)
        s.tint([(x + 8, foot + 2), (x + 8, top - 6), (x + 34, top - 6), (x + 35, foot + 2)], G_WALL_D)
        s.block([(x - 54, top - 12), (x - 50, top - 46), (x + 50, top - 46), (x + 54, top - 12)], G_WALL_D, 7.4)
        s.soft([(x - 30, top - 48), (x - 32, top - 84), (x, top - 108), (x + 32, top - 84), (x + 30, top - 48)], G_WALL, 7)
    # the chain: over both leaves, and the lock where it meets
    m = (0, -468)
    for a, b in (((-w + 6, -512), m), ((w - 6, -508), m), ((-w + 6, -350), m), ((w - 6, -354), m)):
        links(s, a, b)
    x, y = m
    s.pen([(x - 28, y - 4), (x - 29, y - 46), (x - 16, y - 68), (x + 16, y - 68), (x + 29, y - 46), (x + 28, y - 4)], 23, G_LINE, [(0, 1), (1, 1)], wob=0)
    s.pen([(x - 28, y - 2), (x - 29, y - 46), (x - 16, y - 68), (x + 16, y - 68), (x + 29, y - 46), (x + 28, y - 2)], 10, G_LOCK, [(0, 1), (1, 1)], wob=0)
    s.block([(x - 58, y + 74), (x - 60, y - 14), (x + 60, y - 16), (x + 58, y + 74)], G_LOCK, 8)
    s.soft([(x - 11, y + 18), (x, y + 6), (x + 11, y + 18), (x + 5, y + 30), (x + 8, y + 52), (x - 8, y + 52), (x - 5, y + 30)], G_LINE, 0)
    # grass at its feet: nobody has opened it in a long time
    for x, k in ((-210, 1.2), (-150, .9), (196, 1.2), (238, .9), (404, 1.1), (-420, 1.1), (30, .8)):
        tuft(s, x, foot + 6, k, G_IRON)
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
            s.pen(e, 15, G_LINE, [(0, 1), (1, 1)], wob=0)
            s.pen(e, 5, G_LOCK, [(0, 1), (1, 1)], wob=0)
        else:
            r = [(c[0] + u[0] * p - u[1] * q, c[1] + u[1] * p + u[0] * q) for p, q in ((-19, 0), (-13, -10), (0, -11), (13, -10), (19, 0), (13, 10), (0, 11), (-13, 10))]
            s.soft(r, None, 13, G_LINE, press=[(0, 1), (1, 1)])
            s.soft(r, None, 4.4, G_LOCK, press=[(0, 1), (1, 1)])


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
LINE1, FILL1 = (246, 237, 225), (253, 249, 242)
LINE2, FILL2 = (226, 244, 223), (243, 250, 240)


def pale(line, fill, seed, box):
    s = Sheet(box, seed)
    s.ink, s.lw = line, 4.2
    return s, fill, mix(fill, line, .45)


def alley_top():
    s, a, b = pale(LINE1, FILL1, 5, TOP)
    w, W = 3.4, (255, 255, 255)
    # the hill, and the stairs up to it
    for x, y, wd in ((-52, -78, 62), (4, -88, 58), (58, -76, 56)):
        s.block([(x - wd / 2, -40), (x - wd / 2, y), (x + wd / 2, y - 1), (x + wd / 2, -40)], W, w * .8, skip=(3,))
        s.block([(x - wd / 2 - 5, y + 2), (x - wd * .2, y - 15), (x + wd * .22, y - 16), (x + wd / 2 + 5, y + 1)], a, w * .8)
        s.block([(x - 6, y + 24), (x - 6, y + 12), (x + 6, y + 12), (x + 6, y + 24)], b, w * .7)
    s.tint([(-62, 0), (-46, -47), (46, -47), (62, 0)], W)
    for i in range(5):
        y, k = -9.4 * i, 60 - 3.2 * i
        s.tint([(-k, y), (-k, y - 4.6), (k, y - 4.6), (k, y)], a)
        s.pen([(-k, y - 4.6), (k, y - 4.6)], w * .85, press=SIDES[i % 4])
    s.side((-62, 0), (-46, -48), w)
    s.side((62, 0), (46, -48), w)
    # left: the garden wall, its gate, what grows over it
    s.soft([(-470, -44), (-440, -66), (-412, -60), (-384, -76), (-350, -62), (-318, -70), (-284, -52), (-270, -40)], a, w)
    s.block([(-520, 0), (-520, -44), (-84, -45), (-84, 0)], a, w, skip=(0,))
    s.block([(-530, -43), (-530, -51), (-80, -52), (-79, -44)], W, w)
    for x0, y in ((-292, -20), (-276, -8), (-152, -24), (-440, -22), (-424, -10), (-134, -12)):
        s.pen([(x0, y), (x0 + 26, y)], 2.6)
        s.pen([(x0, y - 11), (x0 + 26, y - 11)], 2.6)
        s.pen([(x0 + 5, y), (x0 + 5, y - 11)], 2.6)
        s.pen([(x0 + 22, y), (x0 + 22, y - 11)], 2.6)
    s.block([(-232, 0), (-232, -60), (-182, -60), (-182, 0)], b, w * 1.1)
    s.pen([(-207, 0), (-207, -59)], w)
    for x in (-226, -201):
        for y in (-7, -34):
            s.block([(x, y), (x, y - 20), (x + 13, y - 20), (x + 13, y)], W, w * .75)
    # right: the shop, its shutter down
    s.block([(86, 0), (86, -140), (560, -140), (560, 0)], W, w, skip=(2,))
    s.block([(112, 0), (112, -34), (238, -34), (238, 0)], a, w)
    for i in range(4):
        s.pen([(113, -7 - 7 * i), (237, -7.4 - 7 * i)], w * .8, press=SIDES[i % 4])
    n = 8
    for i in range(n):
        x0, x1 = 100 + i * 19, 119 + i * 19
        lip = [(x0, -31), (x0 + 4, -24.5), (x0 + 9.5, -22), (x1 - 4, -24.5), (x1, -31)]
        q = [(x0 + (176 - x0) * .08, -49), (x1 + (176 - x1) * .08, -49)]
        s.flat([q[0]] + [tuple(p) for p in curve(lip, 24)] + [q[1]], b if i % 2 else W)
        s.pen(lip, w * .85, wob=0)
        s.pen([q[0], (x0, -31)], w * .75)
    s.side((252, -31), (246, -49), w * .85)
    s.side((106, -50), (247, -50), w)
    s.block([(100, -55), (100, -76), (252, -77), (252, -55)], b, w)
    s.block([(270, 0), (270, -46), (300, -46), (300, 0)], b, w)
    s.block([(330, -26), (330, -54), (372, -54), (372, -26)], a, w)
    # the pole, and the washing from it to the shop
    s.block([(-106, 2), (-104, -330), (-96, -330), (-94, 2)], W, w)
    way = curve([(-96, -66), (-40, -54), (20, -52), (86, -62)], 100)
    s.pen([tuple(p) for p in way[::10]] + [tuple(way[-1])], w * .75, wob=0)
    for x, k in ((-62, 0), (-6, 1), (46, 2)):
        y = float(way[int(np.argmin(abs(way[:, 0] - x))), 1])
        if k == 1:
            s.block([(x - 9, y), (x - 20, y + 9), (x - 14, y + 15), (x - 9, y + 11), (x - 10, y + 32), (x + 11, y + 32), (x + 10, y + 11), (x + 15, y + 15), (x + 21, y + 8), (x + 10, y)], W, w * .85)
        else:
            s.block([(x - 10, y), (x - 10, y + 26 - 5 * k), (x + 10, y + 27 - 5 * k), (x + 10, y)], b, w * .85)
    s.pen([(-560, -1), (-62, 0)], 4.4, press=SIDES[2])
    s.pen([(62, 0), (560, -1)], 4.4, press=SIDES[0])
    return s


def alley_side(right):
    s, a, b = pale(LINE1, FILL1, 8 + right, SIDE)
    # a gutter of long stones, and where the rain goes
    s.tint([(-30, -20), (15, -20), (15, 1300), (-30, 1300)], a)
    s.pen([(15, -20), (14, 500), (16, 800), (15, 1290)], 4, press=[(0, 1), (.3, .8), (.7, 1.1), (1, 1)], wob=0)
    y = -20
    while y < 1290:
        y += float(s.rng.uniform(96, 150))
        s.pen([(-24, y), (15, y + 1)], 3.6)
    for y in (300, 720) if right else (520, 1080):
        s.block([(-30, y), (15, y), (15, y + 40), (-30, y + 40)], (255, 255, 255), 3.6)
        for i in range(1, 5):
            s.pen([(-20, y + 8 * i), (11, y + 8 * i)], 3.4)
    return s


def alley_mark(right):
    s, a, b = pale(LINE1, FILL1, 14 + right, MARK)
    if right:
        s.pen([(-96, 20), (-40, 4), (0, 14), (70, -8)], 5, press=QUICK)
        s.pen([(-40, 4), (-18, -14)], 3.6, press=QUICK)
        return s
    ring = lambda k: [(math.cos(t) * 74 * k, math.sin(t) * 33 * k) for t in np.linspace(0, TAU, 14, endpoint=False)]
    s.soft(ring(1), a, 4.6)
    s.soft(ring(.82), (255, 255, 255), 3.6)
    for k in (-.45, 0, .45):
        l = math.sqrt(.62 - k * k)
        s.pen([(-74 * l, 33 * k * 1.4), (74 * l, 33 * k * 1.4)], 3.4)
    s.pen([(0, -24), (1, 24)], 3.4)
    return s


def zoo_top():
    s, a, b = pale(LINE2, FILL2, 6, TOP)
    w, W = 3.4, (255, 255, 255)
    # the wood behind all of it
    s.soft([(-150, -30), (-156, -84), (-120, -104), (-84, -92), (-50, -116), (10, -120), (44, -98), (90, -108), (134, -80), (130, -30)], a, w * .85)
    s.soft([(250, -40), (246, -74), (280, -100), (320, -88), (356, -112), (410, -104), (470, -80), (480, -40)], a, w * .85)
    # the gate
    s.flat([(-52, 0), (-52, -48), (52, -48), (52, 0)], W)
    for x in (-58, 58):
        s.block([(x - 8, 0), (x - 7, -48), (x + 7, -48), (x + 8, 0)], a, w)
    arc = lambda rx, ry: [tuple(p) for p in curve([(math.cos(t) * rx, -44 + math.sin(t) * ry) for t in np.linspace(math.pi * 1.03, math.pi * 1.97, 9)], 40)]
    top, low = arc(72, 28), arc(47, 14)
    s.flat(top + low[::-1], b)
    s.pen(top[::4] + [top[-1]], w, press=SIDES[0], wob=0)
    s.pen(low[::4] + [low[-1]], w, press=SIDES[2], wob=0)
    s.side(top[0], low[0], w)
    s.side(top[-1], low[-1], w)
    s.soft([(-7, -58), (-2, -63), (3, -63), (8, -58), (4, -54), (-3, -54)], W, 0)
    for x, y in ((-9, -64), (-3, -68), (4, -68), (10, -64)):
        s.soft([(x - 2.4, y), (x, y - 3), (x + 2.4, y), (x, y + 3)], W, 0)
    for q in ([(-48, -2), (-48, -36), (-14, -32), (-14, -2)], [(47, -1), (51, -35), (19, -40), (13, -6)]):
        for i in range(4):
            s.side(q[i], q[(i + 1) % 4], w * .85)
        for u in (.33, .66):
            s.pen([(q[0][0] + (q[3][0] - q[0][0]) * u, q[0][1] + (q[3][1] - q[0][1]) * u), (q[1][0] + (q[2][0] - q[1][0]) * u, q[1][1] + (q[2][1] - q[1][1]) * u)], w * .7)
    # left: the cage, and the bars somebody bent
    s.tint([(-560, -8), (-560, -54), (-96, -54), (-96, -8)], a, 0)
    for x in list(range(-452, -232, 17)) + list(range(-170, -96, 17)):
        s.pen([(x, -8), (x, -54)], w)
    for x, bow in ((-226, -15), (-214, -19), (-190, 19), (-178, 14)):
        s.pen([(x, -8), (x + bow * .8, -22), (x + bow, -32), (x + bow * .5, -45), (x, -54)], w, wob=0)
    s.block([(-560, 0), (-560, -9), (-92, -9), (-92, 0)], W, w)
    s.block([(-570, -53), (-570, -66), (-86, -67), (-88, -54)], b, w)
    # right: the elephant house
    s.block([(84, 0), (84, -58), (560, -59), (560, 0)], a, w, skip=(2,))
    s.block([(77, -57), (77, -67), (560, -68), (560, -58)], W, w, skip=(2,))
    hole = [tuple(p) for p in curve([(182 + x * .32, 1 + y * .32) for x, y in ELEPHANT], 200)]
    s.flat(hole, W)
    s.pen(hole[::3], 4.0, press=[(0, 1), (.3, .8), (.7, 1.1), (1, 1)], wob=0)
    for x0, y in ((240, -34), (254, -22), (104, -38), (350, -20)):
        s.pen([(x0, y), (x0 + 26, y)], 2.6)
        s.pen([(x0, y - 11), (x0 + 26, y - 11)], 2.6)
        s.pen([(x0 + 5, y), (x0 + 5, y - 11)], 2.6)
        s.pen([(x0 + 21, y), (x0 + 21, y - 11)], 2.6)
    s.pen([(-560, -1), (-66, 0)], 4.4, press=SIDES[2])
    s.pen([(66, 0), (560, -1)], 4.4, press=SIDES[0])
    return s


def zoo_side(right):
    s, a, b = pale(LINE2, FILL2, 30 + right, SIDE)
    # a strip of grass; what is left of a fence stands in it on the right
    edge = [(-30, -30)]
    y = -30.0
    while y < 1290:
        edge.append((float(s.rng.uniform(9, 17)), y))
        y += float(s.rng.uniform(56, 92))
    edge += [(14, 1300), (-30, 1300)]
    s.flat([(-30, -30)] + [tuple(p) for p in curve(edge[1:-1], 300)] + [(-30, 1300)], a)
    s.pen(edge[1:-1], 4, press=[(0, 1), (.3, .8), (.7, 1.1), (1, 1)], wob=0)
    for y in (120, 330, 560, 700, 960, 1130):
        y += float(s.rng.uniform(-30, 30))
        for dy, l in ((-9, 13), (0, 19), (9, 14)):
            s.pen([(1, y + dy), (l, y + dy * 1.5)], 6, s.ink, [(0, 1), (.4, .8), (1, .1)], wob=.3)
    return s


def zoo_mark(right):
    s, a, b = pale(LINE2, FILL2, 40 + right, MARK)
    ink = (243, 241, 228)
    pts = ((-64, 40, -.5), (-6, 34, -.5), (28, -6, -.6), (78, -26, -.6)) if not right else ((-70, -16, .4), (-22, -26, .4), (14, 14, .5), (66, 14, .5))
    for x, y, t in pts:
        ca, sa = math.cos(t), math.sin(t)
        at = lambda u, v: (x + u * ca - v * sa, y + (u * sa + v * ca) * .7)
        s.soft([at(-13, 0), at(-9, -12), at(4, -13), at(11, -5), at(11, 5), at(4, 13), at(-9, 12)], ink, 0)
        for u, v in ((11, -17), (20, -6), (20, 6), (11, 17)):
            s.soft([at(u - 5, v), at(u, v - 4), at(u + 5, v), at(u, v + 4)], ink, 0)
    return s


GROUNDS = {1: (alley_top, alley_side, alley_mark), 2: (zoo_top, zoo_side, zoo_mark)}
HOMES = {1: alley, 2: zoo, 0: shut}
