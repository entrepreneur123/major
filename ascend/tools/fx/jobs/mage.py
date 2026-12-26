"""마법사와 세 갈래(불, 얼음, 번개): plain magic curls round itself; fire licks; ice stands in splinters; lightning forks."""
from brush import *

TINT = (162, 28, 175)


def _spiral(p, turns, r0, r1, a0, w, col, dry=0.0, head=.3, tail=.6):
    n = 26
    pts = []
    for i in range(n):
        t = i / (n - 1)
        pts.append(polar(p.c, a0 + turns * TAU * t, r0 + (r1 - r0) * t ** .85))
    p.stroke(pts, w, col, head, tail, .06, dry, 2 if dry else 0, n=130)


def hit(f, v):
    p = Page(300, 300, 40 * v + f)
    a = v * 2.2
    if f == 0:
        _spiral(p, .9, 4, 58, a, 34, INK)
        _spiral(p, .82, 6, 52, a + .1, 17, COL)
    elif f in (1, 2):
        g = f - 1
        for k in range(2):
            b = a + k * math.pi + g * .7
            _spiral(p, .8, 16, 104 + 10 * g, b, 38 - 8 * g, INK, .2 + .4 * g, .35, .55)
            _spiral(p, .7, 22, 96 + 10 * g, b + .12, 20 - 7 * g, COL, 0, .4, .5)
        p.blot(p.c, 17 - 6 * g, INK, .1)
        p.blot(p.c, 10 - 4 * g, WHT, .1)
    elif f == 3:
        for k in range(3):
            b = a + k * TAU / 3 + 1.2
            p.stroke(ring_pts(p.c, 100, math.degrees(b), math.degrees(b) + 70), 20, INK if k else COL, .35, .6, dry=.8, tines=2)
            p.stroke(ring_pts(p.c, 60, math.degrees(b) + 60, math.degrees(b) + 120), 11, INK, .35, .6, dry=.5)
    else:
        for k in range(4):
            b = math.degrees(a) + k * 90 + 100
            p.stroke(ring_pts(p.c, 118, b, b + 26), 10, INK if k % 2 else COL, .35, .6, dry=.6)
    return p


def _tongue(p, a, l, w, fill, lw=6.0, base=8, c=None):
    """One lick of flame: fat at its root, its tip whipped to one side."""
    c = c or p.c
    s = 1 if p.rng.random() < .5 else -1
    n = (-math.sin(a), math.cos(a))
    d = (math.cos(a), math.sin(a))

    def q(t, o):
        return (c[0] + d[0] * (base + l * t) + n[0] * o * s, c[1] + d[1] * (base + l * t) + n[1] * o * s)
    side = curve([q(0, -w * .5), q(.3, -w * .62), q(.62, -w * .22), q(.86, w * .06), q(1.0, w * .42)], 30)
    back = curve([q(1.0, w * .42), q(.76, w * .38), q(.5, w * .46), q(.22, w * .66), q(0, w * .5)], 30)
    p.shape(np.vstack([side, back]), fill, lw)


def hit_fire(f, v):
    p = Page(350, 340, 200 + 40 * v + f, (138, 170))
    c = p.c
    A = [(-1.25, .72), (-.62, .94), (-.02, 1.3), (.58, .98), (1.2, .74), (2.5, .5), (-2.5, .5)]
    if f == 0:
        p.flare(c, 58, 7, COL, .66, 7, lean=.5, bend=.3)
        p.flare(c, 28, 6, WHT, .66, 0, None, lean=.5, bend=.3)
    elif f in (1, 2):
        g = f - 1
        for a, k in sorted(A, key=lambda q: q[1]):
            _tongue(p, a + p.rng.uniform(-.14, .14), (92 + 8 * g) * k, 46, COL, 7, 14)
        p.blot(c, 46, COL, .1)
        for a, k in A[:5]:
            _tongue(p, a + p.rng.uniform(-.1, .1), 44 * k, 20, WHT, 0.01, 10)
        p.blot(c, 24, WHT, .1)
    elif f == 3:
        for a, k in A:
            _tongue(p, a + p.rng.uniform(-.2, .2), 54 * k, 27, COL if k > .6 else WHT, 5.5, 66 * k + 10)
    else:
        for a, k in A[:5]:
            b = a + p.rng.uniform(-.2, .2)
            _tongue(p, b, 24, 13, COL, 4.6, 118 * k + 8)
            p.drop(polar(c, b + .24, 100 * k + 12), b, 9, 7, INK)
    return p


def hit_ice(f, v):
    p = Page(350, 300, 400 + 40 * v + f, (130, 150))
    c = p.c

    def shard(a, r0, l, w, col, lw=6.0):
        d = np.array([math.cos(a), math.sin(a)])
        n = np.array([-d[1], d[0]])
        b = np.array(c) + d * r0
        k = p.rng.uniform(.26, .42)

        def q(g):
            return [b - d * g, b + d * l * k + n * (w / 2 + g), b + d * (l + g * 2.6), b + d * l * (k + .13) - n * (w / 2 + g)]
        p.poly(q(lw), INK)
        p.poly(np.array(q(lw)) + (lw * .3, lw * .4), INK)
        p.poly(q(0), col)
        m = b + d * l * k
        p.poly([b + d * 3, m + n * w * .08, b + d * l * .9, m - n * w * .34], WHT if col == COL else COL)
    S = [(2.5, 50, 26), (-2.6, 54, 26), (-1.2, 80, 32), (1.05, 84, 32), (-.62, 116, 38), (.48, 112, 36), (-.06, 158, 48)]
    S = [(a + p.rng.uniform(-.09, .09) + (.05 if v else 0), l, w) for a, l, w in S]
    if f == 0:
        [shard(a, 0, l * .58, w * 1.15, WHT) for a, l, w in S]
    elif f in (1, 2):
        [shard(a, 2 + 8 * (f - 1), l * (1 if f == 1 else 1.04), w, COL) for a, l, w in S]
        if f == 1:
            p.flare(c, 26, 6, WHT, .5, 5)
    elif f == 3:
        for a, l, w in S:
            shard(a + p.rng.uniform(-.12, .12), l * .5, l * .55, w * .64, COL, 5)
        for i in range(5):
            a = p.rng.uniform(-1, 1)
            p.dash(a, 30, p.rng.uniform(44, 60), 7, INK)
    else:
        for a, l, w in S[2:]:
            shard(a + p.rng.uniform(-.2, .2), l * .98 + 8, l * .22, w * .4, WHT, 4.4)
    return p


def hit_bolt(f, v):
    p = Page(360, 320, 600 + 40 * v + f, (140, 160))
    c = p.c

    def fork(a, l, w, r0=0.0, side=1, g=0.0):
        """A lightning flash with its hard steps: it leans over, jumps back, leans over again, and ends in a point."""
        d = np.array([math.cos(a), math.sin(a)])
        n = np.array([-d[1], d[0]]) * side
        o = np.array(c) + d * r0
        P = [(0, -.5), (.44, -1.05), (.37, -.2), (.72, -.62), (.66, .02), (1.0, .2), (.52, .72), (.58, .2), (.2, .86), (.27, .3), (0, .5)]
        q = np.array([o + d * t * l + n * k * w for t, k in P])
        if g:
            p._fat(q, g, INK)
            p._fat(q + np.array((g * .3, g * .4)), g * .9, INK)
        return q
    A = [(-.05, 168), (-.8, 112), (.74, 116), (-1.75, 78), (1.8, 80), (2.9, 66)]
    A = [(a + p.rng.uniform(-.14, .14), l * p.rng.uniform(.92, 1.06), 40 if i == 0 else 27, 1 if (i + v + f) % 2 else -1) for i, (a, l) in enumerate(A)]
    if f == 0:
        p.flare(c, 60, 7, INK, .38, 0, None, lean=.6, bend=0)
        p.flare(c, 40, 7, WHT, .38, 0, None, lean=.6, bend=0)
    elif f in (1, 2):
        Q = [fork(a, l, w, 6, sd, 6) for a, l, w, sd in A]
        for i, q in enumerate(Q):
            p.poly(q, WHT if (i % 2 == 0) == (f == 2) else COL)
        p.flare(c, 30, 7, WHT, .45, 6, bend=0)
    elif f == 3:
        for i, (a, l, w, sd) in enumerate(A):
            p.poly(fork(a + .1, l * .52, w * .52, l * .5, -sd, 4.6 if i % 2 == 0 else 0), COL if i % 2 == 0 else INK)
    else:
        for i, (a, l, w, sd) in enumerate(A[:5]):
            p.poly(fork(a - .1, l * .26, w * .3, l * .88, sd), INK if i % 2 == 0 else COL)
    return p


BOOK = {"hit": (hit, 5, 2, False), "hit_fire": (hit_fire, 5, 2, False), "hit_ice": (hit_ice, 5, 2, False), "hit_bolt": (hit_bolt, 5, 2, False)}
