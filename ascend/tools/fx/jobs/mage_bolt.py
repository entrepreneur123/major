"""번개의 마법사: lightning is never where it was. A hard crooked way, thick and thin without a rule, throwing off thin ones
that come to nothing; two drawings in a row never take the same way, and it is gone before it can be looked at."""
from brush import *
from mage import small

TINT = (29, 26, 204)


def saw(rng, a, b, n, amp, side=1, back=.3, even=.45):
    """A way from a to b in n slashes that all lean the same way, each beginning a little behind where the last one
    ended, on the other side of it: [(from, to), ...]. Long ones and short ones."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    m = np.array([-d[1], d[0]]) / max(1e-6, float(np.hypot(*d))) * side
    st = rng.uniform(even, 1.6, n)
    t = np.r_[0, np.cumsum(st) / st.sum()]
    out = []
    for i in range(n):
        lo = t[i] - (back * (t[i + 1] - t[i]) if i else 0)
        o0 = 0 if i == 0 else amp * rng.uniform(.55, 1.0)
        o1 = 0 if i == n - 1 else -amp * rng.uniform(.4, .95)
        out.append((a + d * lo + m * o0, a + d * t[i + 1] + m * o1))
    return out


def slashes(p, S, w, col, grow=0.0, off=(0, 0), seed=1, prof=(1, 1), skip=()):
    """Every slash a blade: a point, its full width at once, then thin and thinner to its end; hair-thin where it jumps back."""
    r = np.random.default_rng(seed)
    N = len(S)
    last = None
    for i, (a, b) in enumerate(S):
        a, b = np.array(a, float) + off, np.array(b, float) + off
        d = b - a
        L = max(1e-6, float(np.hypot(*d)))
        d /= L
        n = np.array([-d[1], d[0]])
        k = prof[0] + (prof[1] - prof[0]) * i / max(1, N - 1)
        g = w * k * r.uniform(.8, 1.2) * .5
        t0, t1, bow = r.uniform(.1, .2), r.uniform(.2, .34), r.uniform(-.04, .04) * L
        if i in skip:
            last = None
            continue
        if last is not None:
            j = a + d * L * .12
            q = j - last
            q = q / max(1e-6, float(np.hypot(*q)))
            z = np.array([-q[1], q[0]]) * (g * .3 + grow)
            p.poly([last + z, j + z * 1.4, j - z * 1.4, last - z], col)
        e = grow * 1.9
        p.poly([a - d * (e + g * .4), a + d * L * t0 + n * (g + grow), a + d * L * .62 + n * (g * .42 + grow * .92 + bow), b + d * e,
                a + d * L * .66 + n * (-g * .36 - grow * .92 + bow), a + d * L * t1 - n * (g * .84 + grow)], col)
        last = b - d * L * .1


def bolt(p, S, w, lw=5.5, body=COL, core=WHT, prof=(1, .6), skip=()):
    sd = int(p.rng.integers(1, 9999))
    slashes(p, S, w, INK, lw, (0, 0), sd, prof, skip)
    slashes(p, S, w, INK, lw * .8, (lw * .4, lw * .6), sd, prof, skip)
    slashes(p, S, w, body, 0, (0, 0), sd, prof, skip)
    if core is not None:
        slashes(p, S, w * .42, core, 0, (0, 0), sd, prof, skip)


def twig(p, at, a, L, w, col=INK, side=1, n=2):
    """A thin one that leaves the way there and comes to nothing."""
    e = (at[0] + math.cos(a) * L, at[1] + math.sin(a) * L)
    slashes(p, saw(p.rng, at, e, n, L * .13, side), w, col, 0, (0, 0), int(p.rng.integers(1, 999)), (1, .5))


def hit(f, v):
    """A short broken one through him, the way the blow goes; the next drawing takes another way."""
    p = Page(350, 300, 40 * v + f, (126, 152))
    c = p.c
    at = lambda a, r: polar(c, a, r)
    s = -1 if v else 1
    if f == 0:
        for a, l, w in ((-.1, 98, 30), (2.0 * s, 66, 22), (-2.2 * s, 58, 20)):
            bolt(p, saw(p.rng, at(a + math.pi, 12), at(a, l), 2, l * .15, s), w, 6, WHT, None)
    elif f in (1, 2):
        g = f - 1
        e = -s if g else s
        for a, l, w in ((-1.2 * e, 128 - 14 * g, 24), (.85 * e, 112 + 8 * g, 20), (2.4 * e, 76, 17)):
            S = saw(p.rng, at(a, 4), at(a + .1, l), 3 if l > 100 else 2, l * .12, -e)
            bolt(p, S, w * .8, 5, COL if not g else WHT, None)
        bolt(p, saw(p.rng, at(math.pi + .2 * e, 74), at(.05 * e, 200 - 12 * g), 4 - g, 30, e), 44 - 7 * g, 7, COL if not g else WHT, WHT if not g else COL)
    elif f == 3:
        bolt(p, saw(p.rng, at(-.12 * s, 74), at(.03, 190), 3, 20, s), 27, 5, COL, None, (1, .7), (1,))
        for a, r0, r1, w in ((-1.2, 64, 126, 16), (.9, 60, 116, 14), (2.5, 42, 80, 12)):
            slashes(p, saw(p.rng, at(a * s, r0), at(a * s + .1, r1), 2, 9, -s), w, INK)
    else:
        slashes(p, saw(p.rng, at(-.08 * s, 146), at(-.02, 196), 2, 9, s), 14, INK)
        slashes(p, saw(p.rng, at(-1.1 * s, 110), at(-1.05 * s, 142), 1, 6, s), 11, COL)
        slashes(p, saw(p.rng, at(.9 * s, 102), at(.86 * s, 128), 1, 6, s), 9, INK)
    return p


def zap(f, v):
    """From one body to the next (a strip): thick, then another way, then in pieces."""
    p = Page(420, 124, 100 + 20 * v + f, (210, 62), 50)
    y = 62
    s = 1 if (f + v) % 2 else -1
    if f < 2:
        S = saw(p.rng, (10, y), (408, y), 5 if f == 0 else 6, 32 if f == 0 else 27, s, .34)
        for i in ((1, 3) if f == 0 else (2,)):
            twig(p, S[i][1], .5 * -s if S[i][1][1] < y else -.5 * -s, 52, 13, INK, s)
        bolt(p, S, 31 if f == 0 else 21, 5.5, COL if f == 0 else WHT, WHT if f == 0 else None, (1, .8))
    elif f == 2:
        S = saw(p.rng, (12, y), (408, y), 7, 28, s, .3)
        slashes(p, S, 20, INK, 0, (0, 0), 4, (1, .8), (1, 4))
        slashes(p, S, 9, COL, 0, (0, 0), 4, (1, .8), (0, 1, 3, 4, 6))
    else:
        S = saw(p.rng, (36, y), (396, y), 7, 28, s, .3)
        slashes(p, S, 13, INK, 0, (0, 0), 4, (1, .8), (0, 2, 3, 5))
    return p


def sky(f, v):
    """Out of the sky (a strip, its head is where it lands)."""
    p = Page(560, 200, 160 + 20 * v + f, (280, 100), 50)
    y = 100
    s = 1 if (f + v) % 2 else -1
    if f < 2:
        S = saw(p.rng, (2, y), (552, y), 5 if f == 0 else 6, 50 if f == 0 else 44, s, .36)
        for i, L in ((1, 150), (3, 104)) if f == 0 else ((0, 96), (2, 156), (4, 80)):
            q = S[i][1]
            b = -.42 if q[1] < y else .42
            e = (q[0] + math.cos(b) * L, min(188, max(12, q[1] + math.sin(b) * L)))
            bolt(p, saw(p.rng, q, e, 3, 13, s), 17, 4.5, COL if f else WHT, None, (1, .5))
        bolt(p, S, 44 if f == 0 else 33, 8, COL if f == 0 else WHT, WHT if f == 0 else COL, (.75, 1.1))
    elif f == 2:
        S = saw(p.rng, (10, y), (550, y), 7, 46, s, .3)
        slashes(p, S, 29, INK, 0, (0, 0), 4, (.7, 1), (1, 4))
        slashes(p, S, 13, COL, 0, (0, 0), 4, (.7, 1), (0, 1, 3, 4))
    else:
        S = saw(p.rng, (60, y), (546, y), 8, 46, s, .3)
        slashes(p, S, 19, INK, 0, (0, 0), 4, (.7, 1), (0, 1, 3, 4, 6))
        slashes(p, S, 12, COL, 0, (0, 0), 5, (.7, 1), (0, 1, 2, 3, 5, 7))
    return p


def root(f, v):
    """Where it lands it runs out along the floor in roots (r = 1), never the same length."""
    p = Page(400, 320, 230 + 20 * v + f, r=140)
    c = p.c
    at = lambda a, r: (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r * .8)
    A = [(.12, 1.04, 36), (.98, .62, 22), (2.25, .84, 28), (3.08, 1.0, 33), (4.15, .56, 20), (5.4, .8, 26)]
    if f == 0:
        for a, l, w in A[::2] + A[3:4]:
            bolt(p, saw(p.rng, at(a, 0), at(a, 112 * l), 2, 17, 1), w, 7, WHT, None)
    elif f < 3:
        g = f - 1
        for i, (a, l, w) in enumerate(A):
            L = 146 * l * (1 if (i + g) % 2 == 0 else .72)
            o = (i + g) % 2 == 0
            bolt(p, saw(p.rng, at(a, 2), at(a + .08 * g, L), 3 if L > 90 else 2, 19, 1 if o else -1), w * (1 - .2 * g), 6, COL if o else WHT, WHT if o and w > 25 else None, (1, .55))
    else:
        for i, (a, l, w) in enumerate(A):
            slashes(p, saw(p.rng, at(a, 82 * l), at(a + .05, 156 * l), 2, 11, 1 if i % 2 else -1), w * .56, INK if i % 2 == 0 else COL)
    return p


def spark(f, v):
    """It will not stay on his staff: four drawings, each somewhere else."""
    p = Page(196, 196, 270 + f, r=50)
    c = p.c
    at = lambda a, r: polar(c, a, r)
    T = [((-1.3, 80, 21), (2.4, 58, 16), (.5, 46, 13)), ((.3, 80, 21), (-2.4, 62, 17), (1.9, 44, 13)), ((-2.0, 78, 21), (1.0, 64, 17), (-.4, 48, 13)), ((2.9, 78, 21), (-.7, 68, 17), (1.6, 52, 13))][f]
    for i, (a, l, w) in enumerate(T):
        bolt(p, saw(p.rng, at(a, -6), at(a, l), 3 if i == 0 else 2, l * .17, 1 if (i + f) % 2 else -1), w, 4.6, COL if i != 1 else WHT, WHT if i == 0 else None)
    return p


def edge(f, v):
    """The rim of the storm (a strip): it breaks out here, then there."""
    p = Page(420, 84, 300 + f, (210, 42), 50)
    x = 4 + 30 * f
    k = f
    while x < 370:
        L = min(p.rng.uniform(56, 150), 412 - x)
        S = saw(p.rng, (x, 42 + p.rng.uniform(-9, 9)), (x + L, 42 + p.rng.uniform(-9, 9)), 2 if L < 90 else 3, 17, 1 if (k + f) % 2 else -1)
        if k % 3 == 1:
            slashes(p, S, 13, INK, 0, (0, 0), k + 1)
        else:
            bolt(p, S, 16, 4, COL if k % 3 == 0 else WHT, None)
        x += L + p.rng.uniform(16, 64)
        k += 1
    return p


BOOK = {"hit": (hit, 5, 2, False), "zap": (small(.85, zap), 4, 2, True), "sky": (small(.72, sky), 4, 2, True), "root": (small(.8, root), 4, 1, False),
        "spark": (spark, 4, 1, False), "edge": (edge, 3, 1, True)}
