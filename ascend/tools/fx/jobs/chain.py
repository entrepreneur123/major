"""사슬꾼: iron. A heavy link bursts on the body: two thick halves of it snap apart across the way of the blow. His swings leave the
print of the chain itself, and where the weight comes down the floor breaks up into slabs."""
from brush import *

TINT = (31, 94, 255)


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


def oval(p, a, b, n=26, wob=.05, flat=.72):
    """A link's outline round (0, 0), long along x: straight-ish sides, round ends, not one like the other."""
    k = p.rng.uniform(1 - wob, 1 + wob, 4)
    out = []
    for t in np.linspace(0, TAU, n, endpoint=False):
        x, y = math.cos(t), math.sin(t)
        x, y = math.copysign(abs(x) ** flat, x), math.copysign(abs(y) ** flat, y)
        q = k[0] if x > 0 else k[1]
        r = k[2] if y > 0 else k[3]
        out.append((x * a * q, y * b * r))
    return out


def link(p, c, ang, a, b, w, fill=COL, lw=5.0, glint=True):
    """A whole link: two half axes, w = how thick its iron is."""
    p.shape(turn(oval(p, a, b), c, ang), fill, lw)
    p.shape(turn(oval(p, a - w, max(b - w, 2.0)), c, ang), OFF, lw * .8, INK, (-.3, -.4))
    if glint:
        p.stroke(turn([(-a * .5, -b + w * .42), (0, -b + w * .36), (a * .34, -b + w * .44)], c, ang), w * .34, WHT, .4, .6, n=30)


def half(p, c, ang, a, b, w, fill=COL, lw=6.0, glint=True, open_=8):
    """Half a link, burst open: a bow of iron, its two ends torn off in teeth. The bow bulges towards -y."""
    R = p.rng.uniform
    t0, t1 = math.radians(180 + open_ + R(-6, 6)), math.radians(360 - open_ + R(-6, 6))
    T = np.linspace(t0, t1, 22)

    def at(t, d):
        x, y = math.cos(t), math.sin(t)
        return (math.copysign(abs(x) ** .74, x) * (a - d), math.copysign(abs(y) ** .8, y) * (b - d))
    outer = [at(t, 0) for t in T]
    inner = [at(t, w * (1 + .14 * math.sin(3 * t))) for t in T[::-1]]
    # the breaks: two teeth each
    e, i = outer[-1], inner[0]
    br1 = [(e[0] - w * .1, e[1] + w * .55), ((e[0] * .62 + i[0] * .38), e[1] + w * .1), ((e[0] * .3 + i[0] * .7), i[1] + w * .5)]
    e, i = outer[0], inner[-1]
    br0 = [((e[0] * .35 + i[0] * .65), i[1] + w * .36), ((e[0] * .6 + i[0] * .4), e[1] + w * .02), (e[0] + w * .06, e[1] + w * .5)]
    p.poly_ink(turn(outer + br1 + inner + br0, c, ang), fill, lw)
    if glint:
        p.stroke(turn([at(t, w * .36) for t in np.linspace(t0 + .5, t0 + 1.75, 7)], c, ang), w * .3, WHT, .3, .7, n=30)


def chip(p, q, a, k, fill, lw=4.0):
    """A splinter of iron: short, square on one side."""
    P = [(-.6, -.42), (.18, -.55), (.9, -.05), (.3, .46), (-.5, .3), (-.28, -.05)]
    p.poly_ink(turn([(x * k, y * k) for x, y in P], q, a), fill, lw)


def hit(f, v):
    """the link takes it · it bursts · the halves fly up and down · they tumble · crumbs"""
    p = Page(340, 372, 40 * v + f, (150, 186))
    x, y = p.c
    s = -1 if v else 1
    if f == 0:
        # the link takes it: jerked taut across the blow, still one piece, bent, and its two flanks have begun to tear
        p.stroke([(x - 96, y + 16 * s), (x - 44, y + 7 * s), (x - 8, y + 2 * s)], 34, INK, .55, .3, .12, dry=.35)
        for a, r0, r1, w in ((-.42, 52, 122, 17), (.16, 56, 98, 12), (.62, 50, 84, 10)):
            p.dash(a * s, r0, r1, w, INK, tail=.86, dry=.3, bend=.08 * s)
        link(p, (x + 6, y), 1.57 + .2 * s, 90, 52, 25, COL, 7)
        for dx, w in ((-46, 1), (52, -1)):                        # (a crack from either side, no two alike)
            q = (x + 4 + dx, y + (6 if dx < 0 else -14) * s)
            p.poly([(q[0] - 13 * w, q[1] - 13), (q[0] - 2 * w, q[1] - 3), (q[0] + 5 * w, q[1] - 9), (q[0] + 17 * w, q[1] + 3), (q[0] + 4 * w, q[1] + 3), (q[0] - 3 * w, q[1] + 11), (q[0] - 14 * w, q[1] + 7)], INK)
    elif f in (1, 2):
        g = f - 1
        d = 34 + 24 * g
        # what it burst with: a white tear between the halves, thrown forward
        p.stroke([(x - 62 + 20 * g, y + 6 * s), (x + 10, y - 3 * s), (x + 104 + 26 * g, y - 12 * s)], 40 - 14 * g, INK, .3, .7, .1, dry=.3 + .4 * g, tines=3)
        if g == 0:
            p.stroke([(x - 40, y + 4 * s), (x + 12, y - 2 * s), (x + 78, y - 8 * s)], 18, WHT, .3, .7)
        half(p, (x + 6 + 8 * g, y - d), (-.1 + .24 * g) * s + .06, 66, 60, 25 - 2 * g, COL, 7)
        half(p, (x + 2 + 14 * g, y + d + 4), math.pi + (.16 - .4 * g) * s, 60, 62, 25 - 2 * g, COL, 7, False)
        for a, r, k in ((-.34 * s, 118 + 26 * g, 15), (.5 * s, 94 + 26 * g, 11)):
            chip(p, polar((x, y), a, r), a + 1.2 * g + .4, k, INK if k > 12 else WHT)
    elif f == 3:
        half(p, (x + 34, y - 92), .72 * s, 50, 46, 17, COL, 5.5)
        half(p, (x + 40, y + 98), math.pi - .95 * s, 46, 46, 16, COL, 5.5, False)
        p.stroke([(x + 24, y + 8 * s), (x + 70, y - 2 * s), (x + 138, y - 14 * s)], 11, INK, .4, .7, dry=.9)
        chip(p, (x + 142, y - 52 * s), 1.9, 12, INK)
        chip(p, (x + 118, y + 54 * s), 2.7, 9, WHT)
    else:
        p.stroke(ring_pts((x + 56, y - 122), 24, -200 + 40 * v, -30), 11, INK, .3, .5, dry=.5)
        p.stroke(ring_pts((x + 62, y + 130), 22, 10, 170), 9, INK, .3, .5, dry=.5)
        chip(p, (x + 158, y - 66 * s), .7, 7, INK, 3)
        chip(p, (x + 134, y + 70 * s), 2.1, 6, INK, 3)
    return p


def print_(p, x, y, k, t=0.0, w=4.0):
    """The mark a length of chain leaves in wet paint: a link seen face on, one seen edge on, by turns, from x to the left."""
    for i in range(4):
        r = k * (1 - .17 * i)
        if i % 2 == 0:
            p.shape(turn(oval(p, r, r * .64, wob=.1), (x - r, y), t), OFF, w, INK)
            x -= r * 1.72
        else:
            p.stroke([(x + r * .2, y), (x - r * 1.5, y + 1)], r * .5, OFF, .15, .15, .05, n=30)
            x -= r * 1.3
        t = -t


def swing(f, v):
    """the smear of the weight: a loaded band the chain has been pressed into · dry, torn along the print · the links are left, and hairs"""
    p = Page(384, 88, 500 + 100 * v + f)
    R = p.rng.uniform
    m = 45
    if f == 0:
        p.stroke([(2, m - 4), (120, m), (250, m), (376, m - 2)], 80, INK, press=[(0, .05), (.22, .4), (.6, .86), (.88, 1), (.97, .84), (1, .3)], rough=.05, dry=.18, one=1)
        p.stroke([(46, m - 9), (180, m - 6), (300, m - 5), (366, m - 6)], 52, COL, press=[(0, .05), (.3, .5), (.75, .95), (.95, .85), (1, .2)], rough=.06, dry=.2, one=1)
        print_(p, 304, m - 2, 25, .06)
        p.stroke([(312, m - 23), (338, m - 22), (360, m - 13)], 8, WHT, .4, .6)
    elif f == 1:
        p.stroke([(6, m - 8), (150, m - 6), (290, m - 4), (376, m - 4)], 68, INK, press=[(0, .03), (.3, .34), (.72, .84), (.92, 1), (1, .3)], rough=.09, dry=.7, one=1)
        p.stroke([(110, m - 16), (220, m - 15), (350, m - 12)], 26, COL, press=[(0, .05), (.5, .8), (.9, 1), (1, .2)], rough=.1, dry=.5, one=1)
        print_(p, 330, m + 1, 25, -.09)
        for i in range(6):
            x0, yy = R(20, 170), m + R(-22, 18)
            p.stroke([(x0, yy), (x0 + R(60, 130), yy)], R(2.5, 5), OFF, .4, .5, n=30)
    else:
        for x, a, b_, t in ((330, 25, 15.5, .1), (240, 20, 12.5, -.18), (164, 15, 9, .24)):
            link(p, (x, m - 2), t, a, b_, 8, COL, 3.8, False)
        for x, a in ((286, 22), (204, 17)):
            p.stroke([(x - a, m + 1), (x + a, m - 3)], 9, INK, .2, .2, .06)
        p.stroke([(120, m - 31), (240, m - 29), (350, m - 25)], 7, INK, .5, .4, dry=.7)
        p.stroke([(40, m + 8), (110, m + 12), (190, m + 16)], 6, INK, .5, .5, dry=.7)
    return p


# (how a floor breaks: wedges, a long splinter, a corner, one with a bite out of it)
SLABS = (((-1, .3), (-.1, -1), (1.05, -.5), (.5, .62)),
         ((-1.1, -.2), (.2, -.86), (1.15, .1), (-.2, .5)),
         ((-.8, -.8), (.9, -.62), (.62, .1), (1.05, .66), (-.7, .74)),
         ((-1.05, .5), (-.75, -.7), (.1, -.42), (.55, -1.05), (.95, .55)))


def slab(p, q, a, l, w, fill=WHT, lw=5.0, up=.7):
    """A piece of the floor broken loose and tipped up: its top, and under it the thick broken edge, black."""
    R = p.rng.uniform
    P = SLABS[int(R(0, len(SLABS)))]
    m = 1 if R(0, 1) > .5 else -1
    top = turn([((x + R(-.09, .09)) * l * m, (y + R(-.12, .12)) * w) for x, y in P], q, a)
    h = w * up
    # its broken edge hangs under it, deep at one end, nothing at the other
    lo = sorted(top, key=lambda v: v[0])
    x0, x1 = lo[0], lo[-1]
    mid = max(top, key=lambda v: v[1])
    p.poly_ink([x0, x1, (x1[0] - w * .2, x1[1] + h * (1.0 if m > 0 else .3)), (mid[0] + w * .5, mid[1] + h * .8), (mid[0] - w * .3, mid[1] + h * 1.25), (x0[0] + w * .3, x0[1] + h * (.35 if m > 0 else 1.05))], COL if fill == WHT and l > 20 else INK, lw * .7)
    p.poly_ink(top, fill, lw)


SLAM_A = ((-2.86, 1.0), (-2.2, .74), (-1.45, .92), (-.72, .7), (-.12, 1.05), (.5, .8), (1.2, 1.0), (1.9, .72), (2.62, .95))


def crack(p, c, a, r0, r1, w, col=INK, sq=.82, fork=True):
    """A crack that runs out over the floor in straight breaks: wide where it starts, a point where it ends, one splinter off it."""
    R = p.rng.uniform
    U = [0, R(.22, .32), R(.45, .56), R(.7, .8), 1]
    s_ = 1 if R(0, 1) > .5 else -1
    j = min(1.0, 1.35 * (r1 - r0) / r1)                 # (a short piece of a crack is nearly straight: no little Z's lying about)
    O = [0, s_ * R(.09, .17) * j, -s_ * R(.03, .12) * j, s_ * R(.03, .1) * j, 0]
    C = [(c[0] + math.cos(a + o) * (r0 + (r1 - r0) * u), c[1] + math.sin(a + o) * (r0 + (r1 - r0) * u) * sq) for u, o in zip(U, O)]
    n = (-math.sin(a), math.cos(a) * sq)
    W = [w * .5 * k * R(.85, 1.15) for k in (1, .86, .55, .4, 0)]
    p.poly([(x + n[0] * k, y + n[1] * k) for (x, y), k in zip(C, W)] + [(x - n[0] * k, y - n[1] * k) for (x, y), k in list(zip(C, W))[::-1]], col)
    if fork:
        x, y = C[2]
        b = a - s_ * R(.5, .8)
        l = (r1 - r0) * R(.22, .34)
        p.poly([(x - n[0] * w * .24, y - n[1] * w * .24), (x + math.cos(b) * l, y + math.sin(b) * l * sq), (x + n[0] * w * .24, y + n[1] * w * .24)], col)


def whack(p, c, r, tilt):
    """the first drawing of anything heavy coming down: ink smacked out from under it with a full brush, torn at the ends, no two loads alike"""
    for a, k, w, t in ((-2.86, 1.0, .30, 3), (-2.2, .7, .22, 2), (-1.42, .92, .34, 3), (-.74, .66, .2, 2), (-.2, 1.08, .32, 3), (.62, .74, .24, 2), (1.5, .6, .3, 3), (2.42, .8, .22, 2)):
        a += tilt
        b = a + (.26 if k > .75 else -.2)
        q = [(c[0] + math.cos(e) * r * d, c[1] + math.sin(e) * r * d * .8) for e, d in ((a, .06), (a, .3 * k), ((a * 2 + b) / 3, .62 * k), (b, k * 1.06))]
        p.stroke(q, r * w, INK, press=[(0, .7), (.4, 1), (.75, .62), (1, .04)], rough=.08, dry=.32, tines=t)
    p.stroke([(c[0] - r * .34, c[1] + r * .1), (c[0] - r * .06, c[1] - r * .1), (c[0] + r * .36, c[1] - r * .02)], r * .26, WHT, .3, .6, .12, dry=.35, tines=2)


def slam(f, v):
    """the weight on the floor: struck · the floor gives, slabs stand up round it · they fall outward · dust lines · grit"""
    p = Page(348, 326, 700 + 100 * v + f, (174, 172))
    c = p.c
    R = p.rng.uniform
    tw = (.34 if v else 0)
    A = [(a + tw + R(-.08, .08), k) for a, k in SLAM_A]
    if f == 0:
        whack(p, c, 104, .5 * v)
    elif f == 1:
        for a, k in A:
            crack(p, c, a, 20, 140 * k, 24)
        for i, (a, k) in enumerate(A):
            if i in (0, 2, 3, 5, 7):
                b = a + .34
                slab(p, (c[0] + math.cos(b) * 84 * k, c[1] + math.sin(b) * 66 * k - 6), math.cos(b) * .5 + R(-.2, .2), 28 * k + 5, 15 * k + 3, WHT, 5, 1.0)
        p.flare(c, 58, 10, INK, .74, 0, None, 0, .22, .3 + v, sq=.78)
        p.stroke(ring_pts((c[0], c[1] - 2), 29, 165 + 30 * v, 275 + 30 * v, .76), 10, WHT, .3, .7)
    elif f == 2:
        for i, (a, k) in enumerate(A):
            crack(p, c, a, 48, 154 * k, 17, fork=i % 2 == 0)
        for i, (a, k) in enumerate(A):
            b = a + .3
            if i in (0, 2, 3, 5, 7):
                slab(p, (c[0] + math.cos(b) * 108 * k, c[1] + math.sin(b) * 88 * k - 16), math.cos(b) * .9 + R(-.4, .4), 22 * k + 4, 12 * k + 3, WHT, 4.6)
        # (the hole it leaves: one lip thrown up, the rest swept out)
        p.stroke([(c[0] - 44, c[1] + 12), (c[0] - 30, c[1] - 18), (c[0] + 6, c[1] - 30), (c[0] + 46, c[1] - 16 + 10 * v)], 22, INK, .5, .5, .12, dry=.6, tines=3)
        p.stroke([(c[0] - 18, c[1] + 26), (c[0] + 18, c[1] + 24), (c[0] + 50, c[1] + 12)], 12, INK, .3, .7, .12, dry=.8)
        p.stroke([(c[0] - 24, c[1] - 8), (c[0] + 4, c[1] - 18), (c[0] + 30, c[1] - 13)], 7, COL, .3, .6)
    elif f == 3:
        for a, k in A[::2] + A[1:2]:
            crack(p, c, a, 92, 156 * k, 10, fork=False)
        for i, (a, k) in enumerate(A):
            b = a + .26
            if i % 3 == 0:
                slab(p, (c[0] + math.cos(b) * 122 * k, c[1] + math.sin(b) * 104 * k - 4), b + R(-.8, .8), 16 * k, 9 * k, WHT, 4, .5)
        p.stroke(ring_pts((c[0] - 6, c[1]), 60, 200, 300, .74), 9, INK, .3, .6, dry=.9)
        p.stroke(ring_pts((c[0] + 4, c[1]), 66, 20, 96, .74), 7, INK, .3, .6, dry=.9)
    else:
        for i, (a, k) in enumerate(A):
            if i % 2:
                chip(p, (c[0] + math.cos(a) * 134 * k, c[1] + math.sin(a) * 112 * k), a + R(-1, 1), 8, INK, 2.6)
        crack(p, c, A[0][0], 104, 146, 6, fork=False)
        crack(p, c, A[4][0], 108, 150, 6, fork=False)
    return p


def crash(f, v):
    """the storm comes down: a black hole with the floor thrown up round it · the chain's links burst out over it · they fly · they tumble · lines · grit"""
    p = Page(430, 420, 900 + f, (215, 226))
    c = p.c
    R = p.rng.uniform
    # (where each goes, how far, how it lies: in clumps, some hardly get away: never one every so many degrees)
    L = ((-2.86, .78, .5), (-2.36, 1.06, -.7), (-1.22, 1.06, .2), (-.86, .7, 1.1), (-.12, .98, -.2), (.74, .72, .8), (1.3, .98, .1), (2.74, 1.02, -.5))
    if f == 0:
        whack(p, c, 150, -.16)
    elif f in (1, 2):
        g = f - 1
        for i, (a, k, t) in enumerate(L):
            crack(p, c, a + .36, 40 + 26 * g, (172 + 18 * g) * k, 34 - 11 * g)
        if g == 0:
            for a, k in ((-2.3, .9), (-.8, 1.0), (.62, .92), (2.2, .86)):
                slab(p, (c[0] + math.cos(a) * 96 * k, c[1] + math.sin(a) * 78 * k), math.cos(a) * .6, 38 * k, 20 * k, WHT, 5.4, 1.0)
            p.flare(c, 86, 11, INK, .76, 0, None, 0, .22, .5, sq=.8)
            p.stroke(ring_pts((c[0], c[1] - 2), 46, 160, 290, .76), 15, WHT, .3, .7)
            p.stroke(ring_pts((c[0], c[1] - 2), 44, 10, 70, .76), 9, WHT, .3, .7)
        else:
            p.stroke([(c[0] - 78, c[1] + 24), (c[0] - 52, c[1] - 22), (c[0] + 4, c[1] - 46), (c[0] + 70, c[1] - 34)], 32, INK, .5, .5, .12, dry=.7, tines=3)
            p.stroke([(c[0] - 34, c[1] + 44), (c[0] + 22, c[1] + 42), (c[0] + 76, c[1] + 16)], 20, INK, .3, .7, .12, dry=.8, tines=3)
            p.stroke([(c[0] - 40, c[1] - 6), (c[0] + 2, c[1] - 26), (c[0] + 46, c[1] - 22)], 9, WHT, .3, .6)
        for i, (a, k, t) in enumerate(L):
            q = (c[0] + math.cos(a) * (118 + 40 * g) * k, c[1] + math.sin(a) * (100 + 34 * g) * k)
            sz = (23, 30, 39, 18, 33, 17, 27, 21)[i]
            if i in (1, 5):
                half(p, q, a + t + .7 * g, sz + 2, sz, sz * .4, COL if g == 0 else WHT, 5, False)
            else:
                link(p, q, a + t + .6 * g, sz * 1.2, sz * .76, sz * .36, COL if i % 3 != 2 else WHT, 5.4)
    elif f == 3:
        for i, (a, k, t) in enumerate(L):
            if i % 3 != 1:
                crack(p, c, a + .36, 108, 188 * k, 13, fork=False)
            q = (c[0] + math.cos(a) * 176 * k, c[1] + math.sin(a) * 152 * k)
            sz = (15, 21, 27, 12, 23, 11, 19, 14)[i]
            if i % 2:
                half(p, q, a + t + 1.9, sz + 2, sz, sz * .4, COL, 4.4, False)
            else:
                link(p, q, a + t + 1.5, sz * 1.15, sz * (.5 if i % 4 else .74), sz * .3, WHT if i % 4 else COL, 4.4, False)
        p.stroke(ring_pts((c[0] - 8, c[1]), 84, 196, 292, .78), 14, INK, .3, .7, dry=.9)
        p.stroke(ring_pts((c[0] + 6, c[1]), 92, 24, 104, .78), 10, INK, .3, .7, dry=.9)
    elif f == 4:
        for i, (a, k, t) in enumerate(L):
            q = (c[0] + math.cos(a) * 190 * k, c[1] + math.sin(a) * 164 * k)
            if i % 2:
                chip(p, q, a + t, 11, INK, 3)
            else:
                p.stroke(ring_pts(q, 13, 60 * i, 60 * i + 190), 7, INK, .3, .5)
        crack(p, c, -2.4, 144, 190, 7, fork=False)
        crack(p, c, .62, 140, 186, 7, fork=False)
    else:
        for i in (0, 2, 4, 6):
            a, k, t = L[i]
            chip(p, (c[0] + math.cos(a) * 196 * k, c[1] + math.sin(a) * 170 * k), a + 2, 7, INK, 2.4)
    return p


def furrow(f, v):
    """the weight torn home over the floor: a gash with clods thrown up on both sides · the clods fall · a dry line"""
    p = Page(384, 88, 1200 + f)
    R = p.rng.uniform
    m = 46
    if f == 0:
        p.stroke([(4, m + 2), (90, m - 4), (200, m + 5), (300, m - 2), (374, m)], 40, INK, press=[(0, .14), (.12, .5), (.4, .62), (.8, 1), (.95, .9), (1, .2)], rough=.18)
        p.stroke([(60, m), (180, m + 4), (290, m - 1), (356, m)], 17, COL, press=[(0, .1), (.5, .6), (.9, 1), (1, .2)], rough=.16)
        for x, y, a, k in ((76, m - 25, -2.3, 11), (136, m + 27, 2.4, 9), (196, m - 25, -2.5, 14), (262, m + 28, 2.6, 13), (322, m - 27, -2.4, 12)):
            chip(p, (x, y), a, k, WHT, 3.8)
    elif f == 1:
        p.stroke([(20, m + 2), (110, m - 4), (210, m + 5), (310, m - 1), (366, m)], 25, INK, press=[(0, .1), (.3, .6), (.8, 1), (1, .2)], rough=.2, dry=.6)
        for x, y, a, k in ((60, m - 33, -1.3, 9), (122, m + 34, 1.4, 7), (178, m - 33, -1.0, 11), (246, m + 33, 1.6, 10), (306, m - 33, -1.6, 9)):
            chip(p, (x, y), a, k, WHT if k > 8 else INK, 3.4)
    else:
        p.stroke([(120, m), (210, m + 4), (330, m)], 9, INK, .4, .6, .2, dry=.9)
        for x, y in ((90, m - 30), (200, m + 30), (290, m - 28)):
            chip(p, (x, y), x, 6, INK, 2.4)
    return p


def tug(f, v):
    """something is dragged along by the chain: three links pulled straight, the last one bites · they slacken"""
    p = Page(384, 88, 1300 + f)
    m = 44
    if f == 0:
        p.stroke([(6, m + 3), (90, m), (170, m)], 15, INK, .5, .3, dry=.6)
        for x, a in ((196, 32), (258, 36)):
            link(p, (x, m), .04, a, 15, 8.5, COL, 4.4, False)
            p.stroke([(x - a - 16, m), (x - a + 14, m)], 8, INK, .2, .2)
        p.stroke([(284, m), (322, m - 2)], 10, INK, .2, .2)
        p.stroke([(316, m - 3), (340, m - 22), (366, m - 8), (358, m + 20), (328, m + 24)], 17, INK, .3, .62)
        p.poly([(322, m + 33), (326, m + 14), (344, m + 24)], INK)
    else:
        p.stroke([(40, m + 2), (120, m), (190, m + 3)], 8, INK, .5, .4, dry=.9)
        link(p, (240, m - 3), .22, 27, 13, 7, COL, 4, False)
        p.stroke(ring_pts((326, m), 20, 170, 330), 11, INK, .3, .6, dry=.5)
    return p


def links(f, v):
    """a length of chain flung out over the floor: small where it leaves him, the big links lead, seen face on and edge on by
    turns, no gap like the last · it bounces · it comes apart"""
    p = Page(384, 96, 1350 + 100 * v + f)
    m = 49
    # x, half length, tilt, face on?
    T = ((34, 20, .22, 1), (72, 19, -.3, 0), (112, 26, .16, 1), (160, 24, -.2, 0), (212, 33, .12, 1), (270, 27, .3, 0), (332, 42, -.1, 1))
    if v:
        T = ((26, 17, -.2, 0), (62, 22, .26, 1), (106, 22, .3, 0), (156, 29, -.18, 1), (212, 26, -.3, 0), (268, 36, .2, 1), (332, 34, -.16, 0))
    w = (0, 7, 15)[f]
    Q = []
    for i, (x, a, t, face) in enumerate(T):
        y = m + w * math.sin(i * 1.9 + 2.1 * v) + (4 if i % 2 else -3) * (f == 0)
        Q.append((x + (9 * math.sin(i * 2.7) if f == 2 else 0), y, a * (1 - .08 * f), t * (1, 1.8, 3.1)[f], face))
    for x, y, a, t, face in Q:
        if not face:                                        # edge on: one bar of iron with a light on it
            p.stroke(turn([(-a, 0), (0, 2), (a, -1)], (x, y), t), a * .5, INK, .16, .16, .06)
            if f < 2 and a > 22:
                p.stroke(turn([(-a * .5, -1), (a * .4, -1)], (x, y), t), a * .16, COL, .3, .3)
    for k, (x, y, a, t, face) in enumerate(Q):
        if face:
            if f == 2 and k == (4 if v == 0 else 3):
                half(p, (x, y + 6), t, a * .86, a * .74, a * .3, COL, 4.2, False)
            else:
                link(p, (x, y), t, a, a * .6, a * .3, COL, 4.6, f == 0)
    return p


def brace(f, v):
    """the chain runs round him (held, three drawings of it): it comes in from behind, small, swings through in front, big and
    slack, and goes in to his feet on the other side; it never closes"""
    p = Page(364, 214, 1400 + f, (182, 100))
    c = p.c
    n = 13

    def at(u):
        a = math.radians(-128 - 366 * u)
        k = 1.08 - .36 * u
        return (c[0] + math.cos(a) * 140 * k, c[1] + math.sin(a) * 62 * k + 7 * math.sin(u * 11), .62 + .5 * (.5 + .5 * math.sin(a)) + .16 * (1 - u))
    Q = []
    for i in range(n):
        u = (i + f * 2 / 3.0) / (n + .4)
        if u > 1:
            continue
        x, y, sz = at(u)
        x1, y1, _ = at(u + .02)
        Q.append((y, x, math.atan2(y1 - y, x1 - x), sz * min(1, u * 9 + .3, (1 - u) * 9 + .3), i))
    for y, x, t, sz, i in sorted(Q):
        if i % 2:
            p.stroke(turn([(-27 * sz, 0), (0, 2), (27 * sz, -1)], (x, y), t + .12), 14 * sz, INK, .14, .14, .06)
    for y, x, t, sz, i in sorted(Q):
        if i % 2 == 0:
            link(p, (x, y), t - .1 + .2 * (i % 4 == 0), 28 * sz, 16.5 * sz, 8 * sz, COL, 4.4 * sz ** .5, False)
    return p


def stop(f, v):
    """the weight comes to rest: it has ploughed up the floor in front of him · chips · grit"""
    p = Page(236, 130, 1500 + 100 * v + f, (92, 92), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 78, y + 4), (x - 10, y + 8), (x + 46, y + 2)], 15, INK, .75, .14, .14, dry=.2)
        for a, r0, r1, w in ((-.2, 52, 104, 13), (-.62, 46, 84, 11), (-1.15, 40, 62, 9)):
            p.dash(a + .05 * v, r0, r1, w, INK, tail=.85)
    elif f == 1:
        p.stroke([(x - 60, y + 5), (x + 4, y + 8), (x + 40, y + 4)], 8, INK, .5, .3, .16, dry=.7)
        for q, a, k in (((x + 62, y - 10), .3, 15), ((x + 92, y - 32), 1.4, 10), ((x + 44, y - 40), 2.2, 9), ((x + 112, y - 4), .8, 8)):
            chip(p, q, a + v, k, WHT if k > 9 else INK, 3.6)
    else:
        for q, a, k in (((x + 74, y + 2), 1.3, 9), ((x + 112, y - 14), .4, 6), ((x + 54, y - 20), 2.9, 5)):
            chip(p, q, a + v, k, INK, 2.4)
    return p


def start(f, v):
    """he tears the weight off the floor: the bed it lay in, and what comes up with it · chips · grit"""
    p = Page(230, 150, 1600 + 100 * v + f, (168, 104), 50)
    x, y = p.c
    k = 5 * v
    if f == 0:
        p.stroke([(x - 6, y + 5), (x - 56, y + 9), (x - 104, y + 1)], 21, INK, .5, .3, .14, dry=.35)
        for a, r0, r1, w in ((3.5, 62, 116, 12), (3.95, 50, 88, 10), (4.4, 40, 60, 8)):
            p.dash(a - .05 * v, r0, r1, w, INK, (x - 6, y), tail=.85)
    elif f == 1:
        p.stroke([(x - 20, y + 6), (x - 60, y + 9), (x - 94, y + 4)], 9, INK, .4, .4, .16, dry=.8)
        for q, a, r in (((x - 80, y - 22 - k), 2.6, 15), ((x - 112, y - 38), .8, 10), ((x - 52, y - 46 - k), 1.7, 9)):
            chip(p, q, a + v, r, WHT if r > 9 else INK, 3.6)
    else:
        for q, a, r in (((x - 96, y - 6), .3, 9), ((x - 128, y - 22), 2.0, 6), ((x - 62, y - 22), 1.1, 5)):
            chip(p, q, a + v, r, INK, 2.4)
    return p


BOOK = {
    "hit": (kept(hit, .72), 5, 2, False),
    "swing": (kept(swing, 0.75), 3, 1, True),
    "slam": (kept(slam, .66), 5, 2, False),
    "crash": (kept(crash, .54), 6, 1, False),
    "furrow": (kept(furrow, 0.75), 3, 1, True),
    "tug": (kept(tug, 0.55), 2, 1, True),
    "links": (kept(links, .7), 3, 2, True),
    "brace": (kept(brace, .62), 3, 1, False),
    "stop": (kept(stop, .8), 3, 2, False),
    "start": (kept(start, .72), 3, 2, False),
}
