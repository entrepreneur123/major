"""얼음의 마법사: ice stands. Splinters cut with straight strokes, one face white and one in colour, broken off at the foot;
they are there at once, stand there without a tremble, crack in black and fall into pieces."""
from brush import *
from mage import small

TINT = (61, 155, 217)


def splinter(p, at, a, l, w, lw=6.0, side=1, crack=0, face=COL, foot=True):
    """One splinter from its broken foot `at`, l long along a, w wide. No two edges are parallel."""
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]]) * side
    at = np.array(at, float)
    j = lambda k: p.rng.uniform(-k, k)
    q = lambda t, o: at + d * l * t + n * w * o
    tip = (1.0, -.06 + j(.08))
    s1, s2 = (.24 + j(.06), .52 + j(.06)), (.74 + j(.06), .24 + j(.04))
    s3, s4 = (.56 + j(.08), -.42 + j(.05)), (.13 + j(.04), -.5 + j(.05))
    b = [(0, -.34), (.07, -.06 + j(.06)), (-.03, .2), (.05, .42)] if foot else [(-.10, -.02 + j(.06))]
    out = [q(*k) for k in b + [s1, s2, tip, s3, s4]]
    m = q(.5, .02)
    big = [m + (o - m) * (1 + (lw * (2.4 if i == len(b) + 2 else 1.25)) / max(8.0, float(np.hypot(*(o - m))))) for i, o in enumerate(out)]
    p.poly(big, INK)
    p.poly([o + np.array((lw * .35, lw * .5)) for o in big], INK)
    p.poly(out, WHT)
    ridge = [q(.02, .02), q(.36 + j(.05), .1 + j(.05)), q(*tip)]
    p.poly([ridge[0], ridge[1], ridge[2], q(*s2), q(*s1), q(*b[-1])], face)
    p.stroke([q(.94, -.05), ridge[1], q(.2, .06)], max(2.4, lw * .55), INK, .1, .5, .05, 0, n=40)
    for i in range(crack):
        t = (.32, .62, .48)[i]
        zig(p, [q(t - .06, -.5), q(t + .05, -.18), q(t - .04, .06), q(t + .09, .3)], lw * .8)
    return tip


def zig(p, pts, w, col=INK, taper=.45):
    """A crack: straight pieces, each thick where it starts and thin where it stops."""
    for i in range(len(pts) - 1):
        a, b = np.array(pts[i], float), np.array(pts[i + 1], float)
        d = b - a
        L = max(1e-6, float(np.hypot(*d)))
        d /= L
        n = np.array([-d[1], d[0]])
        k = 1 - .55 * i / max(1, len(pts) - 1)
        g, h = w * k * p.rng.uniform(.42, .62), w * k * taper * p.rng.uniform(.4, .6)
        p.poly([a - d * g * .8 + n * g * .3, a + n * g, b + n * h, b + d * h * 1.6, b - n * h, a - n * g], col)


def chunk(p, at, r, rot, lw=5.0, fill=WHT):
    """A lump that has broken off: four or five straight edges."""
    m = int(p.rng.integers(3, 6))
    A = np.sort(np.linspace(0, TAU, m, endpoint=False) + p.rng.uniform(-.5, .5, m))
    ca, sa = math.cos(rot), math.sin(rot)
    P = []
    for a, k in zip(A, p.rng.uniform(.6, 1.2, m)):
        x, y = math.cos(a) * r * k * 1.4, math.sin(a) * r * k * .72        # splinters off: long one way, thin the other
        P.append((at[0] + x * ca - y * sa, at[1] + x * sa + y * ca))
    p.poly_ink(P, fill, lw)
    p.poly([P[0], P[1], at], COL if fill == WHT else WHT)


def hit(f, v):
    """Three splinters are through him at once and stand; then they crack off."""
    p = Page(350, 310, 40 * v + f, (122, 155))
    q = np.random.default_rng(900 + v)                # the same splinters in both standing drawings
    c = p.c
    s = -1 if v else 1
    S = [(-1.32 * s, 98, 36, 8), (.42 * s, 136, 38, 4), (-.3 * s, 186, 54, 0)]
    at = lambda a, r: polar(c, a, r)
    if f == 0:
        for a, l in ((-.2, 78), (.9, 48), (-1.4, 60), (2.7, 42), (-2.3, 30)):
            a = a * s
            zig(p, [c, at(a + .3, l * .4), at(a - .1, l * .72), at(a + .12, l)], 19)
        splinter(p, at(-.3 * s, -14), -.3 * s, 84, 38, 6, s)
    elif f in (1, 2):
        g = f - 1
        p.rng = q
        for a, l, w, r in S:
            splinter(p, at(a, r - 24), a, l + 6 * g, w, 7, s if a < 0 else -s, 2 * g if l > 150 else g)
        if not g:
            chunk(p, at(2.6 * s, 50), 18, .4, 5)
            chunk(p, at(-2.4 * s, 70), 11, 1.4, 4.4)
        else:
            chunk(p, at(2.7 * s, 76), 13, 1.0, 4.6)
            zig(p, [at(1.3 * s, 40), at(1.1 * s, 66), at(1.35 * s, 84), at(1.2 * s, 104)], 11)
    elif f == 3:
        splinter(p, at(-.36 * s, 82), -.5 * s, 100, 38, 6, s, 1)
        splinter(p, at(-1.3 * s, 66), -1.75 * s, 52, 27, 5.5, s)
        splinter(p, at(.46 * s, 78), .8 * s, 62, 25, 5, -s)
        chunk(p, at(.06, 34), 21, .7, 5)
        chunk(p, at(2.6, 84), 10, 2.0, 4)
    else:
        for a, r, k in ((-.4, 172, 14), (.62, 140, 10), (-1.35, 126, 12), (.12, 126, 7)):
            chunk(p, at(a * s, r), k, a * 3, 4.2)
    return p


def lance(f, v):
    """In the air: it does not bend and does not turn; only the light on it jumps and the cold it leaves."""
    p = Page(300, 110, 90 + f, (218, 55), 50)
    c = p.c
    x, y = c
    for i, (l, o, w) in enumerate([((-196, -9, 7), (-128, 24, 5)), ((-164, 12, 6), (-186, -20, 5)), ((-204, 4, 5), (-138, -26, 7))][f]):
        p.stroke([(x + l, y + o), (x + l * .6, y + o * .9), (x - 58, y + o * .7)], w * 2, COL if i else INK, .7, .3, .05, .5, 0, n=70)
    p.rng = np.random.default_rng(77)
    splinter(p, (x - 86, y), 0, 142, 40, 7, 1, 0, foot=True)
    t = (.62, .2, .4)[f]
    p.stroke([(x - 86 + 142 * t - 14, y - 13), (x - 86 + 142 * t + 14, y - 11)], 7, COL, .3, .4, .05, 0)
    p.rng = np.random.default_rng(300 + f)
    chunk(p, (x - 112 - 16 * f, y + (16, -14, 9)[f]), 8, f, 4)
    return p


def spikes(f, v):
    """Up out of the floor. (0, 0) = the floor where they stand."""
    p = Page(320, 330, 120 + 20 * v + f, (160, 290), 100)
    c = p.c
    s = -1 if v else 1
    at = lambda x, y: (c[0] + x * s, c[1] + y)
    up = lambda a: -math.pi / 2 + a * s
    A = [(-34, 0, -.46, 118, 40), (44, 2, .42, 92, 36), (4, 4, .06, 232, 62), (-66, 6, -.86, 58, 24)] if not v else \
        [(-30, 0, -.3, 156, 46), (36, 2, .3, 206, 56), (72, 6, .8, 70, 27), (-2, 8, .02, 96, 38)]
    if f == 0:
        for a, l in ((.1, 92), (2.9, 108), (.7, 52), (2.2, 60)):
            q = lambda r, o=0: (c[0] + math.cos(a + o) * r, c[1] + math.sin(a + o) * r * .36)
            zig(p, [c, q(l * .4, .3), q(l * .7, -.1), q(l, .1)], 17)
        for x, y, a, l, w in A[:3]:
            splinter(p, at(x, y), up(a), l * .36, w * .9, 6, s)
    elif f in (1, 2, 3):
        p.rng = np.random.default_rng(140 + v)
        for i, (x, y, a, l, w) in enumerate(A):
            splinter(p, at(x, y), up(a), l * (1.08 if f == 1 else 1), w, 7, s if i % 2 else -s, 0 if f < 3 else (2 if l > 150 else 1))
        p.rng = np.random.default_rng(160 + 5 * v + f)
        chunk(p, at(-82 - 5 * f, -4), 13, f, 4.6)
        chunk(p, at(92 + 4 * f, 0), 10, f + 1, 4.2)
        if f == 1:
            chunk(p, at(-58, -96), 9, 1, 4.2)
            chunk(p, at(74, -128), 8, 2, 4)
    else:
        for x, y, r in ((6, -168, 22), (-26, -88, 25), (30, -52, 29), (-54, -20, 19), (66, -96, 15), (4, -8, 24), (74, -8, 14), (-14, -218, 12)):
            chunk(p, at(x, y), r, x * .1, 5)
        zig(p, [at(-34, -132), at(-20, -118), at(-30, -104)], 8)
    return p


def shatter(f, v):
    """It goes: white for a moment, then lumps of every size, then grit."""
    p = Page(360, 340, 190 + 20 * v + f, (180, 178), 110)
    c = p.c
    A = [(-.3, 1.0, 34), (.55, .8, 24), (1.7, .62, 29), (2.6, 1.0, 21), (3.6, .84, 32), (4.5, .98, 26), (5.35, .7, 19), (1.15, 1.1, 13), (4.05, 1.14, 12)]
    A = [(a + v * 1.1, r, k) for a, r, k in A]
    at = lambda a, r: (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r * .92)
    if f == 0:
        p.poly_ink([at(a, r) for a, r in ((.02, 104), (.3, 58), (.72, 70), (1.2, 40), (1.62, 96), (2.0, 54), (2.75, 62), (3.02, 112), (3.3, 60), (3.9, 48), (4.35, 84), (4.6, 52), (5.2, 58), (5.62, 98), (5.8, 56))], WHT, 9)
        for a, l in ((.4, 118), (1.9, 104), (3.2, 126), (4.6, 98)):
            zig(p, [at(a, 14), at(a + .22, l * .5), at(a - .08, l * .76), at(a + .06, l)], 13)
    elif f < 3:
        for i, (a, r, k) in enumerate(A):
            d = (74, 116)[f - 1] * r
            if i in (0, 2, 5):
                q = at(a, d - k * .9)
                splinter(p, q, a + (.5 if i else -.3) * f, k * 2.3, k * 1.05, 5.5, 1 if i else -1)
            else:
                chunk(p, at(a, d), k * (1 if f == 1 else .82), a + f, 6 if k > 15 else 4.4)
            if f == 1 and i in (0, 3, 5):
                p.stroke([at(a + .16, d * .3), at(a + .13, d * .62)], 9, INK, .5, .5, .05, .4)
    else:
        for a, r, k in A[1:7]:
            chunk(p, at(a, 142 * r), max(7, k * .36), a * 2, 4)
    return p


def frost(f, v):
    """The floor freezes over: cracks run out from where the ice will stand, as far as it will reach (r = 1)."""
    p = Page(350, 350, 240, r=145)
    c = p.c
    far = (.3, .62, .92, 1.0, 1.0)[f] * 145
    B = [(-.5, 1.0, 0), (.28, .7, 0), (1.35, 1.0, 0), (1.9, .95, .34), (2.9, .82, 0), (3.6, 1.0, .2), (4.55, .9, 0), (5.35, .96, .42)]
    for k, (a, m, r0) in enumerate(B):
        L = 145 * m
        r = 8 + 145 * r0
        pts = [polar(c, a, r)]
        side = 1 if k % 2 else -1
        while r < L:
            r = min(L, r + p.rng.uniform(9, 31))
            side = -side
            pts.append(polar(c, a + side * p.rng.uniform(3, 11) / max(r, 26), r))
        cut = [q for q in pts if math.hypot(q[0] - c[0], q[1] - c[1]) <= far + 1]
        if len(cut) > 1:
            zig(p, cut, (10, 7, 9, 6, 9, 7, 10, 6)[k], COL, .45)
        near = [q for q in cut if math.hypot(q[0] - c[0], q[1] - c[1]) < (74, 0, 52, 0, 60, 0, 84, 0)[k]]
        if len(near) > 1:
            zig(p, near, (13, 0, 11, 0, 12, 0, 13, 0)[k], INK, .3)      # black where it is deepest, by the root only
        for i, q in enumerate(cut[1:-1]):
            if p.rng.random() < .55:
                b = a + (.75 if i % 2 else -.7)
                n = p.rng.uniform(14, 40)
                zig(p, [q, polar(q, b, n * .55), polar(q, b + (.3 if i % 2 else -.3), n)], 5.5, COL)
    if f >= 2:
        # the rim: straight pieces that break and overlap, here and there a point sticks out of it
        p.rng = np.random.default_rng(260 + min(f, 4))
        a = .1
        while a < TAU:
            s = p.rng.uniform(.16, .62)
            if a + s > TAU + .1:
                break
            r1, r2 = 145 + p.rng.uniform(-8, 4), 145 + p.rng.uniform(-8, 4)
            if s > .4:
                zig(p, [polar(c, a, r1), polar(c, a + s * p.rng.uniform(.4, .6), 145 + p.rng.uniform(4, 12)), polar(c, a + s, r2)], 9, COL, .6)
            else:
                zig(p, [polar(c, a, r1), polar(c, a + s, r2)], 6, COL, .6)
            if p.rng.random() < .4:
                zig(p, [polar(c, a + s, r2), polar(c, a + s + .05, 145 + p.rng.uniform(-34, -14))], 6, COL)
            a += s + p.rng.uniform(.02, .42)
    return p


def block(f, v):
    """The ice round a body that is frozen: x -1..1 its sides, y -1..1 its foot and head. Only the edges are drawn."""
    p = Page(250, 260, 280 + f, r=100)
    c = p.c
    at = lambda x, y: (c[0] + 100 * x, c[1] + 108 * y)
    O = [(-.78, 1.0), (-1.0, .34), (-.9, -.52), (-.42, -1.0), (.3, -.94), (.86, -.62), (1.0, .2), (.84, .98)]
    for i in range(len(O)):
        a, b = np.array(at(*O[i])), np.array(at(*O[(i + 1) % len(O)]))
        k = (.5, .8, .62, 1.0, .74, .55, .9, .3)[i]
        zig(p, [a, b], 17 * k + 5, INK, .8)
        zig(p, [a + (b - a) * .04, a + (b - a) * .9], 7 * k + 3, COL, .8)
    # corners cut flat, and the light on them
    p.poly_ink([at(-.86, -.5), at(-.42, -.94), at(-.36, -.62), at(-.66, -.36)], WHT, 5)
    p.poly([at(-.8, -.48), at(-.42, -.88), at(-.52, -.56)], COL)
    p.poly_ink([at(.92, .3), at(.8, .92), at(.5, .9), at(.68, .42)], WHT, 5)
    p.poly([at(.88, .36), at(.78, .88), at(.68, .5)], COL)
    for x0, y0, x1, y1 in ((.42, -.7, .62, -.3), (.56, -.76, .68, -.52), (-.72, .4, -.56, .78)):
        zig(p, [at(x0, y0), at(x1, y1)], 9, COL, .6)
    if f:
        zig(p, [at(.1, -.98), at(-.08, -.6), at(.12, -.34), at(-.14, .02), at(.02, .3)], 14)
        zig(p, [at(-.08, -.6), at(-.4, -.42), at(-.5, -.12)], 9)
        zig(p, [at(-.1, .02), at(.3, .2), at(.36, .56)], 10)
    return p


def cast(f, v):
    """Off the staff: a handful of splinters, no two of them the same way."""
    p = Page(270, 220, 310 + 9 * v + f, (66, 110), 100)
    c = p.c
    s = -1 if v else 1
    at = lambda x, y: (c[0] + x, c[1] + y * s)
    if f == 0:
        splinter(p, at(-24, 6), -.16 * s, 88, 38, 6, s)
        zig(p, [at(-6, -8), at(-14, -34), at(4, -52), at(-4, -66)], 13)
        zig(p, [at(-4, 14), at(14, 36), at(8, 52)], 10)
    elif f == 1:
        splinter(p, at(-2, 4), -.12 * s, 136, 38, 6.5, s)
        splinter(p, at(24, -40), -.78 * s, 54, 21, 5, s)
        splinter(p, at(34, 34), .34 * s, 66, 20, 5, -s)
    else:
        splinter(p, at(96, -10), -.3 * s, 62, 22, 5, s)
        chunk(p, at(64, -66), 12, .9, 4.4)
        chunk(p, at(84, 48), 9, 1.9, 4)
        zig(p, [at(24, 8), at(46, -2), at(66, 6)], 8)
    return p


BOOK = {"hit": (hit, 5, 2, False), "lance": (lance, 3, 1, False), "spikes": (small(.8, spikes), 5, 2, False), "shatter": (small(.75, shatter), 4, 1, False),
        "frost": (small(.75, frost), 5, 1, False), "block": (small(.8, block), 2, 1, False), "cast": (cast, 3, 2, False)}
