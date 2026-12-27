"""해적: powder. A muzzle flash thrown forward, the smoke rolls over it, and sparks spit out of the smoke."""
from brush import *
import _kegs

TINT = (0, 106, 112)


# --- powder ------------------------------------------------------------------------------------------------

def billow(p, way, w, fill=INK, lw=5.0, cut=None, tear=0.0, wild=.55):
    """Powder smoke on its way: it rolls along `way` and swells (w = widths along it, px). Lumps of very different sizes
    run together, a big one beside three small ones, never a row of them; `cut` = the colour of the few curls cut into the
    big ones, as in wood, all of them lit from the same upper left; tear > 0: the end it comes from is ragged and dry."""
    R = p.rng.uniform
    c = curve(way, 60)
    px = np.linspace(0, 1, len(w))
    L = float(np.hypot(*np.diff(c, axis=0).T).sum())
    B = []
    at = R(0, .1) * L
    side = 1 if R(0, 1) < .5 else -1
    while at <= L:
        u = at / max(L, 1e-6)
        i = min(58, int(u * 59))
        t = c[i + 1] - c[i]
        t = t / max(np.hypot(*t), 1e-6)
        n = np.array((-t[1], t[0]))
        r = float(np.interp(u, px, w)) / 2
        big = r * R(.56, .82)
        q = c[i] + n * side * (r - big) * R(.7, 1.1)
        B.append((q[0], q[1], big, 2))
        # what bulges out of it on the other side: middling and small, and not everywhere
        for k in range(int(R(1, 2.2 + r / 28))):
            s = r * R(.24, .32 + wild * .5)
            z = c[i] - n * side * ((r - s * .8) * R(.5, 1.12)) + t * r * R(-.9, .9)
            B.append((z[0], z[1], s, 1))
        side = -side if R(0, 1) < .72 else side
        at += r * R(.5, 1.15)
    g = max(lw, 0)
    if g > 0:
        for x, y, r, _ in B:
            p.blot((x + g * .3, y + g * .4), r + g, INK, .12, R(.84, 1), R(0, 3))
    for x, y, r, _ in B:
        p.blot((x, y), r, fill, .12, R(.84, 1), R(0, 3))
    p.stroke(way, np.interp(.5, px, w) * .8, fill, .3, .3, .05)
    if tear > 0:
        t = c[6] - c[0]
        a = math.atan2(-t[1], -t[0])
        for i in range(5):
            z = (c[2][0] + R(-.5, .5) * w[0] * math.sin(a), c[2][1] + R(-.5, .5) * w[0] * math.cos(a))
            p.dash(a + R(-.3, .3), 0, tear * R(.4, 1), w[0] * R(.08, .2), INK, z, .05, .95)
    if cut is not None:
        G = sorted([q for q in B if q[2] > 9], key=lambda q: -q[2])
        done = []
        for x, y, r, _ in G:
            if len(done) >= 2 + len(B) // 7 or any(math.hypot(x - a, y - b) < (r + e) * .8 for a, b, e in done):
                continue
            done.append((x, y, r))
            a = R(165, 205)
            p.stroke(ring_pts((x, y), r * R(.62, .8), a, a + R(80, 150)), max(3.2, r * R(.12, .2)), cut, R(.3, .5), R(.6, .8), .12, n=44)
            if r > 24 and len(done) == 1:
                a = R(190, 230)
                p.stroke(ring_pts((x + r * .1, y + r * .12), r * .4, a, a + R(70, 120)), max(3.0, r * .1), cut, .4, .7, .12, n=36)
    return B


def tongues(p, q, ang, ln, w, spec, fill=COL, lw=5.0, core=None):
    """Powder burning: out of one root at q it is thrown along `ang` in tongues of very unequal length and weight, each
    one stroke of the brush that swells and runs out to nothing. spec = [(angle off the way, length 0..1, weight 0..1, bend)]."""
    R = p.rng.uniform
    T = []
    for a, l, k, b in spec:
        a += ang
        m = polar(q, a - b * .5, ln * l * .5)
        T.append(([q, polar(q, a - b * .3, ln * l * .22), m, polar(q, a, ln * l)], w * k, l))
    pr = [(0, .4), (.1, .66), (.3, 1), (.46, .92), (.62, .6), (.8, .26), (1, 0)]
    if lw > 0:
        for P, ww, l in T:
            e = np.array(P[-1]) - np.array(P[-2])
            e = e / max(np.hypot(*e), 1e-6) * lw * 2.6
            P2 = P[:-1] + [(P[-1][0] + e[0], P[-1][1] + e[1])]
            p.stroke([(x + lw * .25, y + lw * .35) for x, y in P2], ww + 2.1 * lw, INK, press=pr, rough=.05)
    for P, ww, l in T:
        p.stroke(P, ww, fill, press=pr, rough=.09)
    if core is not None:
        for P, ww, l in T:
            if l > .5:
                q0 = polar(q, ang, w * .1)
                p.stroke([q0, polar(q0, math.atan2(P[2][1] - q0[1], P[2][0] - q0[0]), ln * l * .3), polar(P[2], math.atan2(P[3][1] - P[2][1], P[3][0] - P[2][0]), ln * l * .14)], ww * .46, core, press=pr, rough=.12)


def wall(p, c, half, h, n, fan=48.0, lw=8.0, tilt=0.0, core=True):
    """Fire that stands on the floor from c[0] - half to c[0] + half: n licks of the brush side by side, run together below,
    every one another height, leaning out to the sides; the tallest is never the middle one."""
    R = p.rng.uniform
    T = []
    top = R(.2, .55) * (1 if R(0, 1) < .5 else -1)
    for i in range(n):
        k = -1 + 2 * (i + R(.2, .8)) / n
        l = h * (1 - .62 * min(1.0, abs(k - top))) * R(.72, 1.12)
        a = math.radians(-90 + k * fan + tilt + R(-9, 9))
        q = (c[0] + k * half * .8, c[1] + R(-4, 4))
        b = R(-.34, .34)
        T.append(([q, polar(q, a - b, l * .4), polar(q, a, l)], half * R(.42, .74), a, l))
    pr = [(0, .8), (.2, 1), (.45, .8), (.7, .38), (1, 0)]
    for P, w, a, l in T:
        e = polar(P[2], a, lw * 2.2)
        p.stroke([(P[0][0] + lw * .3, P[0][1] + lw * .4), (P[1][0] + lw * .3, P[1][1]), e], w + 2 * lw, INK, press=pr, rough=.08, n=50)
    for P, w, a, l in T:
        p.stroke(P, w, COL, press=pr, rough=.12, n=50)
    if core:
        # white heat: low, one broad lump of it and two licks, not one under every tongue
        q = (c[0] + top * half * .3, c[1] - h * .1)
        p.blot(q, half * .5, WHT, .2, min(.62, h * .3 / half))
        for k, l in ((top * .55, .56), (-top * .5, .34)):
            z = (c[0] + k * half * .8, c[1] - h * .08)
            t = math.radians(-90 + k * fan * .8 + tilt)
            p.stroke([z, polar(z, t + R(-.2, .2), h * l * .5), polar(z, t, h * l)], half * .42, WHT, press=[(0, .8), (.3, 1), (.6, .56), (1, 0)], rough=.14, n=44)


def scraps(p, c, n, a0, a1, r0, r1, big=8.0, acc=3):
    """What it throws about: torn bits, not dots."""
    R = p.rng.uniform
    for i in range(n):
        q = polar(c, R(a0, a1), R(r0, r1))
        t = R(0, TAU)
        s = big * R(.4, 1)
        p.poly([(q[0] + math.cos(t + k) * s * m, q[1] + math.sin(t + k) * s * m) for k, m in ((0, 1.3), (1.5, .55), (2.7, 1.0), (4.4, .6))], COL if acc and i % acc == 1 else INK)


def hit(f, v):
    """powder goes off on him: fire torn into tongues, all one way · the smoke rolls over it and is shoved on · it tears in two · scraps"""
    p = Page(360, 320, 40 * v + f, (150, 160))
    x, y = p.c
    s = 1 if v else -1
    if f == 0:
        tongues(p, (x - 62, y + 2), 0, 244, 66, [(-.86, .5, .6, .5), (-.36, .82, .9, -.24), (.03, 1.0, 1.0, .16), (.42, .6, .8, -.4), (.92, .42, .5, .6)] if v == 0 else
                [(-.98, .4, .5, -.5), (-.5, .62, .8, .4), (-.12, 1.0, 1.0, -.14), (.26, .78, .9, .3), (.74, .56, .7, -.4)], COL, 7, WHT)
        p.dash(2.5, 74, 124, 18, INK)
        p.dash(-2.86, 78, 108, 12, INK)
    elif f in (1, 2):
        g = f - 1
        u = -s if g else s
        tongues(p, (x - 52, y - u * 18), -u * .12, 226 - 20 * g, 60, [(-u * .5, .7, .8, .3), (-u * .08, 1.0, 1.0, -.2 * u), (u * .3, .74, .8, -.3)], COL, 6.5, WHT)
        way = [(x - 62, y - u * 8), (x - 26, y + u * 30), (x + 34, y + u * 50), (x + 88, y + u * 40)]
        billow(p, way, [20, 66, 100, 76 + 10 * g], INK, 0, cut=WHT, tear=30)
        for a in (-u * .5, u * .02):
            p.dash(a, 140, p.rng.uniform(172, 200), 12, INK, tail=.9)
        scraps(p, p.c, 4, -.9, .9, 126, 170, 9)
    elif f == 3:
        billow(p, [(x + 12, y + s * 34), (x + 62, y + s * 56), (x + 116, y + s * 44)], [18, 70, 44], INK, 0, cut=WHT, tear=36)
        billow(p, [(x - 34, y - s * 40), (x + 2, y - s * 66)], [14, 40], INK, 0, cut=WHT, tear=26)
        p.stroke([(x + 60, y - s * 26), (x + 112, y - s * 34), (x + 162, y - s * 18)], 16, COL, .3, .7, .1, dry=.7)
        scraps(p, p.c, 6, -.8, .8, 120, 180, 9)
    else:
        billow(p, [(x + 104, y + s * 44), (x + 138, y + s * 60)], [12, 30], INK, 0, cut=WHT, tear=26)
        p.stroke([(x + 2, y - s * 60), (x + 24, y - s * 84), (x + 50, y - s * 76)], 9, INK, .4, .6, .1, dry=.6)
        p.stroke([(x + 60, y - s * 34), (x + 96, y - s * 48), (x + 132, y - s * 36)], 8, INK, .4, .6, .1, dry=.6)
        scraps(p, p.c, 4, -1, 1, 120, 170, 6)
    return p


# --- his things --------------------------------------------------------------------------------------------

def plank(p, q, t, l, w, fill, lw=4.6, bent=.16):
    """A stave of the keg, or half of one: sawn off at one end, broken in long splinters at the other, bent, a line of grain."""
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    R = p.rng.uniform
    m = 1 if R(0, 1) < .5 else -1

    def z(a, b):
        s = bent * (.25 - a * a) * l
        return (q[0] + d[0] * l * a + n[0] * (w * b * m + s), q[1] + d[1] * l * a + n[1] * (w * b * m + s))
    P = [z(-.5, -.42), z(-.2, -.52), z(.12, -.5), z(.62 + R(-.04, .1), -.46), z(.24, -.16), z(.42 + R(-.05, .05), .02), z(.1, .16), z(.26, .5), z(-.2, .52), z(-.47, .4)]
    p.poly_ink(P, fill, lw)
    p.stroke([z(-.36, .04), z(-.1, -.04), z(.12, -.08)], 3.4, INK, .2, .6, n=30)


def bone(p, a, b, w, lw):
    """A crossbone: a shaft with two knobs at each end."""
    t = math.atan2(b[1] - a[1], b[0] - a[0])
    ends = []
    for q, s in ((a, -1), (b, 1)):
        for k in (-1, 1):
            ends.append((q[0] + math.cos(t) * s * w * .2 - math.sin(t) * k * w * .55, q[1] + math.sin(t) * s * w * .2 + math.cos(t) * k * w * .55))
    for col, g in ((INK, lw), (WHT, 0)):
        p.stroke([a, b], w + 2 * g, col, .02, .02, .03)
        for q in ends:
            p.blot(q, w * .62 + g, col, .05)


# --- the cutlass ------------------------------------------------------------------------------------------

def swing(f, v):
    """a short fat blade, hacked: a thick black chop with a notched back · torn by powder · grains fly off · the last"""
    p = Page(384, 100, 100 + 40 * v + f)
    L, m = 384, 50
    R = p.rng.uniform
    way = [(3, m + 6), (L * .5, m), (L - 3, m + 2)]
    if f == 0:
        pr = [(0, .02), (.2, .12), (.42, .42), (.62, .88), (.76, 1), (.87, .8), (.95, .4), (1, 0)]
        p.stroke(way, 90, INK, press=pr, rough=.06, one=.7)
        p.stroke([(L * .22, m + 1), (L * .55, m - 5), (L * .93, m - 2)], 46, WHT, press=pr, rough=.05, one=.7)
        p.stroke([(L * .3, m + 13), (L * .58, m + 15), (L * .84, m + 10)], 14, COL, .6, .4, .1)
    elif f == 1:
        pr = [(0, .02), (.2, .12), (.5, .68), (.74, 1), (.87, .8), (.95, .38), (1, 0)]
        p.stroke(way, 86, INK, press=pr, rough=.09, one=.7)
        p.stroke([(L * .36, m - 6), (L * .62, m - 11), (L * .95, m - 6)], 26, COL, press=pr, rough=.1, one=.5)
        for i in range(8):
            y = m + R(2, 36)
            x0 = L * R(.02, .56)
            p.stroke([(x0, y), (x0 + L * R(.16, .4), y + R(-4, 4))], R(3, 8), OFF, .4, .5, n=40)
        for i in range(5):
            p.blot((L * R(.1, .6), m + R(26, 44)), R(2.4, 5), INK, .2)
    elif f == 2:
        for i, (y, w) in enumerate(((-28, 20), (-10, 11), (14, 13))):
            x0, x1 = L * R(.3, .5), L * R(.88, .98)
            p.stroke([(x0, m + y * .8 + 4), ((x0 + x1) / 2, m + y), (x1, m + y * .74)], w, COL if i == 1 else INK, .75, .22, .1, dry=.6)
        for i in range(12):
            x = L * R(.12, .96)
            p.blot((x, m + R(-14, 42)), R(2.2, 6.4), COL if i % 4 == 1 else INK, .2)
    else:
        p.stroke([(L * .62, m - 26), (L * .96, m - 20)], 9, INK, .75, .25, .1, dry=.5)
        for i in range(10):
            p.blot((L * R(.3, .98), m + R(-24, 44)), R(2, 4.6), COL if i % 3 == 1 else INK, .2)
    return p


# --- the pistol ------------------------------------------------------------------------------------------

def muzzle(f, v):
    """the pistol goes off: a long tongue of fire and two short ones · the smoke is shoved after it · it rolls on, black, and
    lets go of the barrel · what is left of it"""
    p = Page(330, 220, 300 + 40 * v + f, (56, 116), 80)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        tongues(p, (x - 2, y), 0, 196, 40, [(-.42, .44, .7, .4), (-.03, 1.0, 1.0, .1), (.3, .62, .8, -.3)], COL, 6, WHT)
        p.dash(-1.32, 18, 62, 15, INK, bend=.14)
        p.dash(1.6, 16, 44, 11, INK)
    elif f == 1:
        tongues(p, (x + 30, y + 6), .08, 190, 36, [(-.2, .7, .8, .2), (.06, 1.0, 1.0, -.1), (.42, .5, .6, -.3)], COL, 5.5, WHT)
        billow(p, [(x + 8, y - 2), (x + 48, y - 20), (x + 104, y - 34)], [18, 56, 50], INK, 0, cut=WHT, tear=16)
        p.dash(-.12, 178, 226, 11, INK, tail=.9)
        p.dash(.26, 196, 226, 9, INK, tail=.9)
    elif f == 2:
        billow(p, [(x + 34, y - 16), (x + 86, y - 26), (x + 146, y - 6), (x + 186, y - 14)], [14, 58, 74, 48], INK, 0, cut=WHT, tear=30)
        p.stroke([(x + 60, y + 26), (x + 120, y + 34), (x + 186, y + 22)], 13, COL, .3, .7, .1, dry=.7)
        scraps(p, p.c, 5, -.3, .4, 200, 250, 8)
    else:
        billow(p, [(x + 128, y - 40), (x + 170, y - 34)], [12, 36], INK, 0, cut=WHT, tear=24)
        p.stroke([(x + 44, y - 26), (x + 74, y - 44), (x + 104, y - 34)], 9, INK, .4, .6, .1, dry=.6)
        p.stroke([(x + 120, y + 12), (x + 160, y + 20), (x + 206, y + 6)], 7, INK, .4, .6, .1, dry=.6)
    return p


def shot(f, v):
    """the ball's way: black iron at the head, the paper scorched behind it · the smoke of it rolls up, fattest where it hit · dry rags of it"""
    p = Page(384, 64, 420 + 40 * v + f)
    L, m = 384, 32
    R = p.rng.uniform
    if f == 0:
        p.stroke([(2, m), (L * .5, m), (L - 20, m)], 34, INK, press=[(0, .04), (.4, .26), (.8, .7), (.95, 1), (1, .8)], rough=.1)
        p.stroke([(L * .3, m), (L * .6, m), (L - 34, m)], 19, WHT, press=[(0, .04), (.5, .5), (.9, 1), (1, .6)], rough=.1)
        p.blot((L - 24, m), 21, INK, .05)
        p.blot((L - 30, m - 6), 5, WHT, .1)
    elif f == 1:
        billow(p, [(L * .3, m + 2), (L * .56, m - 3), (L * .78, m + 3), (L - 30, m - 1)], [10, 26, 34, 44], INK, 0, cut=WHT)
        p.stroke([(2, m + 2), (L * .22, m - 2), (L * .5, m + 3)], 11, INK, .6, .4, .1, dry=.8)
        p.stroke([(L * .4, m + 18), (L * .64, m + 22), (L * .9, m + 17)], 7, COL, .3, .6, .1, dry=.6)
    else:
        for x0, x1, w, d in ((.3, .52, 8, -8), (.46, .74, 13, 5), (.7, .95, 11, -5)):
            p.stroke([(L * x0, m + d), (L * (x0 + x1) / 2, m + d + R(-9, -3)), (L * x1, m + d + R(-2, 4))], w, INK, .4, .6, .12, dry=.8, n=50)
    return p


def spark(f, v):
    """the match: a small ragged flame that is blown about, and grains that jump off it (three that go round)"""
    p = Page(132, 132, 540 + 40 * v + f, None, 40)
    x, y = p.c
    R = p.rng.uniform
    a = (-1.9, -1.2, -1.62)[f]
    tongues(p, (x, y + 20), a, (46, 40, 52)[f], 21, [(-.34, .62, .7, .4), (.08, 1.0, 1.0, (-.3, .3, -.2)[f]), (.62, .5, .6, -.5)], (COL, WHT, COL)[f], 4.4, WHT if f != 1 else None)
    for i in range(3):
        b = a + R(-1.1, 1.1)
        p.dash(b, 40, R(48, 58), 7, COL if i == 1 else INK, tail=.9)
    return p



# --- the keg -------------------------------------------------------------------------------------------------

def blast(f, v):
    """a keg of powder: fire tears it open, low and to every side but down · black smoke heaves up out of the fire · it topples
    over, the fire is choked · it parts into three unequal clouds · rags of it"""
    p = Page(440, 410, 700 + 40 * v + f, (220, 225), 130)
    x, y = p.c
    R = p.rng.uniform
    s = -1 if v else 1
    if f == 0:
        # the shell of smoke is still shut on one side; on the other the fire is already through it
        billow(p, [(x - 96 * s, y + 40), (x - 66 * s, y - 6), (x - 8 * s, y - 34), (x + 50 * s, y - 14)], [60, 112, 128, 80], INK, 0, wild=.8, cut=WHT)
        wall(p, (x + 12 * s, y + 56), 82, 166, 8, 52, 9, 10 * s)
        for a, l in ((-1.57 - .5 * s, 186), (-1.57 + .85 * s, 200), (-1.57 - 1.36 * s, 176)):
            p.dash(a, 152, l, 17, INK, tail=.9)
        scraps(p, (x, y), 5, -3, 0, 130, 176, 13)
    elif f == 1:
        billow(p, [(x - 30 * s, y + 20), (x - 34 * s, y - 40), (x + 4 * s, y - 104)], [110, 158, 132], INK, 0, cut=WHT, wild=.7)
        billow(p, [(x + 58 * s, y + 6), (x + 104 * s, y - 30)], [76, 84], INK, 0, cut=WHT)
        wall(p, (x + 6 * s, y + 62), 104, 98, 9, 66, 8, 8 * s)
        for a in (-2.4, -.62, -.1):
            p.dash(a + R(-.1, .1), 158, R(178, 200), 15, INK, tail=.9)
        scraps(p, (x, y), 6, -3, 0, 140, 180, 13)
    elif f == 2:
        billow(p, [(x - 14 * s, y + 40), (x - 34 * s, y - 30), (x + 8 * s, y - 112), (x + 76 * s, y - 116)], [60, 116, 150, 92], INK, 0, cut=WHT, wild=.7)
        billow(p, [(x - 66 * s, y + 30), (x - 122 * s, y + 8)], [50, 74], INK, 0, cut=WHT)
        billow(p, [(x + 50 * s, y + 34), (x + 116 * s, y + 24)], [44, 58], WHT, 6, cut=INK)
        wall(p, (x - 16 * s, y + 66), 54, 62, 5, 50, 6.5)
        scraps(p, (x, y), 8, -3.1, 0, 140, 184, 13)
    elif f == 3:
        billow(p, [(x + 4 * s, y - 84), (x + 50 * s, y - 128), (x + 112 * s, y - 116)], [50, 104, 62], INK, 0, cut=WHT, tear=44)
        billow(p, [(x - 86 * s, y - 14), (x - 128 * s, y - 44)], [30, 66], INK, 0, cut=WHT, tear=30)
        billow(p, [(x + 84 * s, y + 30), (x + 132 * s, y + 16)], [22, 48], WHT, 5.5, cut=INK)
        p.stroke([(x - 40 * s, y + 56), (x + 6 * s, y + 48), (x + 58 * s, y + 58)], 18, COL, .4, .5, .1, dry=.9)
        p.stroke([(x - 66 * s, y - 66), (x - 58 * s, y - 106), (x - 24 * s, y - 132)], 15, INK, .4, .6, .1, dry=.9)
        scraps(p, (x, y), 7, -3.2, .3, 110, 180, 11)
    else:
        billow(p, [(x + 96 * s, y - 128), (x + 136 * s, y - 138)], [16, 44], INK, 0, cut=WHT, tear=30)
        p.stroke([(x - 132 * s, y - 40), (x - 146 * s, y - 72), (x - 118 * s, y - 92)], 12, INK, .4, .6, .1, dry=.8)
        p.stroke([(x - 10 * s, y - 138), (x + 24 * s, y - 158), (x + 62 * s, y - 146)], 11, INK, .4, .6, .1, dry=.8)
        p.stroke([(x + 92 * s, y + 26), (x + 124 * s, y + 14), (x + 152 * s, y + 22)], 9, INK, .4, .6, .1, dry=.8)
        scraps(p, (x, y), 5, -3.2, .3, 110, 170, 8)
    return p



def staves(f, v):
    """what the keg was: long splinters of its staves, a bent end of its iron hoop · they tumble · the last of them. They fly
    off to the sides and up, never in a wheel: two close together, one alone, one far and low"""
    p = Page(460, 370, 900 + f, (230, 210), 130)
    c = p.c
    R = p.rng.uniform
    r = (92, 140, 164)[f]
    k = (1.0, .94, .7)[f]
    for i, (a, l, w, far) in enumerate(((-2.9, 64, 15, 1.06), (-2.24, 44, 12, .84), (-.92, 74, 16, 1.0), (-.6, 40, 11, .8), (-.08, 58, 14, 1.12))):
        if f == 2 and i in (1, 3):
            continue
        t = a + (.12, .9, 2.0)[f] * (1 if i % 2 else -1) + R(-.2, .2)
        plank(p, polar(c, a, r * far), t, l * k, w * k, COL if i == 2 else WHT, 4.6)
    if f < 2:
        q = polar(c, -1.8, r * 1.08)
        p.stroke([(q[0] - 24, q[1] + 8 + 6 * f), (q[0] - 4, q[1] - 12), (q[0] + 22, q[1] - 6), (q[0] + 28, q[1] + 12 - 8 * f)], 9, INK, .08, .3, .08)
    return p



def mark(f, v):
    """X marks the spot, as on his map: short dabs of a loaded brush, some run together and some left out, in a line that does
    not quite come round; and a cross, one stroke heavy and one quick (three that go round)"""
    p = Page(316, 316, 1000 + f, None, 140)
    c = p.c
    R = p.rng.uniform
    for a, ln, w, r in ((-14, 27, 15, 134), (24, 9, 11, 128), (45, 34, 14, 131), (91, 12, 13, 137), (118, 22, 16, 133), (152, 16, 10, 127), (187, 38, 15, 132), (240, 10, 14, 137), (262, 30, 12, 130), (309, 18, 16, 133)):
        a += R(-3, 3)
        ln += R(-3, 3)
        q = [(c[0] + math.cos(math.radians(d)) * (r + e), c[1] + math.sin(math.radians(d)) * (r + e))
             for d, e in zip(np.linspace(a, a + ln, 4), (R(-3, 3), 0, R(-2, 2), R(-5, 5)))]
        p.stroke(q, w, COL, .2, .45, .13, dry=.3, n=40)
    p.stroke([(c[0] - 27 + R(-2, 2), c[1] - 21), (c[0] - 4, c[1] - 3 + R(-2, 2)), (c[0] + 24, c[1] + 24 + R(-2, 2))], 17, COL, .1, .5, .12, dry=.4)
    p.stroke([(c[0] + 21, c[1] - 27 + R(-2, 2)), (c[0] + 3 + R(-2, 2), c[1] + 2), (c[0] - 23, c[1] + 19)], 11, COL, .1, .7, .12, dry=.5)
    return p



def skull(f, v):
    """the smoke of it: a black cloud heaves up · it has a face: holes torn into the smoke, and it laughs · it is torn away sideways"""
    p = Page(250, 260, 1100 + f, (125, 135), 100)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        billow(p, [(x - 6, y + 62), (x - 14, y + 10), (x + 6, y - 34)], [50, 96, 116], INK, 0, cut=WHT, tear=0)
        for a in (-2.4, -.8):
            p.dash(a, 84, 112, 15, INK, tail=.9)
    elif f in (1, 2):
        g = f - 1
        o = 4 + 13 * g
        # the head of it: one heavy mass, lumps only on top, the rags of it hanging off behind the jaw
        p.blot((x, y - 22), 66, INK, .05, .94)
        for a, l, r in ((-1.9, 50, 32), (-1.1, 48, 36), (-2.7, 50, 22), (-.3, 54, 18), (-1.5, 66, 17)):
            p.blot(polar((x, y - 20), a + .07 * g, l), r, INK, .1)
        p.poly(curve([(x - 40, y + 10), (x - 37, y + 44), (x - 12, y + 51), (x + 18, y + 50), (x + 38, y + 40), (x + 42, y + 8)], 40), INK)
        p.poly(curve([(x - 33, y + 50 + o), (x - 28, y + 76 + o), (x + 2, y + 84 + o), (x + 28, y + 74 + o), (x + 34, y + 47 + o), (x + 4, y + 56 + o), (x - 33, y + 50 + o)], 50), INK)
        for a, l0, l1, w in ((2.75, 56, 112, 20), (2.4, 66, 104, 13), (.3, 60, 108, 17), (.75, 70, 100, 11)):
            p.dash(a + .1 * g, l0, l1 + R(-6, 6), w, INK, (x, y), .1, .9, .5, .2)
        # what is torn out of it: two crooked eyes, a nose, teeth
        p.poly(curve([(x - 43, y - 12), (x - 34, y - 27 + 3 * g), (x - 10, y - 15), (x - 12, y + 4), (x - 30, y + 6), (x - 43, y - 12)], 40), WHT)
        p.poly(curve([(x + 45, y - 16), (x + 32, y - 33 + 3 * g), (x + 9, y - 16), (x + 13, y + 4), (x + 34, y + 3), (x + 45, y - 16)], 40), WHT)
        p.blot((x - 25, y - 7), 5.5, COL if g else INK, .1)
        p.blot((x + 27, y - 10), 6.5, COL if g else INK, .1)
        p.poly([(x + 1, y + 6), (x + 9, y + 22), (x + 1, y + 18), (x - 6, y + 23)], WHT)
        for k, h in ((-24, 12), (-11, 15), (3, 15), (17, 12)):
            p.poly([(x + k - 5, y + 33), (x + k + 5, y + 32 + R(-1, 1)), (x + k + 4, y + 33 + h), (x + k - 4, y + 32 + h)], WHT)
        for k, h in ((-16, 10), (-1, 12), (14, 10)):
            p.poly([(x + k - 5, y + 70 + o), (x + k + 4, y + 71 + o), (x + k + 4, y + 70 - h + o), (x + k - 4, y + 69 - h + o)], WHT)
        p.stroke(ring_pts((x - 14, y - 52), 26, 190, 285), 6, WHT, .4, .7, .1)
    else:
        billow(p, [(x - 40, y - 30), (x + 10, y - 66), (x + 74, y - 62)], [24, 74, 40], INK, 0, cut=WHT, tear=50)
        billow(p, [(x - 78, y + 18), (x - 54, y + 40)], [14, 34], INK, 0, cut=WHT, tear=30)
        p.stroke([(x - 10, y + 44), (x + 34, y + 36), (x + 82, y + 46)], 12, INK, .4, .6, .1, dry=.9)
    return p



# --- the sea --------------------------------------------------------------------------------------------------

def crest(p, x, y, h, fill=COL, lw=6.0, way=1):
    """One breaking wave that runs to +x (way -1: to -x): a hollow face, a lip that curls over, foam on its back. (x, y) = its foot."""
    P = curve([(x - h * 1.5, y), (x - h * .9, y - h * .32), (x - h * .34, y - h * .8), (x + h * .12, y - h * 1.02), (x + h * .5, y - h * .86),
               (x + h * .64, y - h * .5), (x + h * .4, y - h * .3)], 50)
    Q = curve([(x + h * .4, y - h * .3), (x + h * .42, y - h * .52), (x + h * .2, y - h * .64), (x - h * .02, y - h * .46), (x + h * .04, y - h * .16), (x + h * .34, y)], 40)
    A = np.vstack([P, Q])
    A[:, 0] = x + (A[:, 0] - x) * way
    A[2:-2] += np.c_[noise1(p.rng, len(A), 5), noise1(p.rng, len(A), 4)][2:-2] * h * .034       # by hand, not by compass
    p.shape(A, fill, lw)
    p.stroke([(x - h * .82 * way, y - h * .22), (x - h * .4 * way, y - h * .6), (x + h * .04 * way, y - h * .84), (x + h * .36 * way, y - h * .76)], h * .15, WHT, .4, .5, .14, dry=.5)
    if h > 40:
        p.stroke([(x - h * .5 * way, y - h * .1), (x - h * .12 * way, y - h * .36), (x + h * .02 * way, y - h * .6)], h * .09, INK, .3, .7, .14, dry=.6)


def wave(f, v):
    """the ground turned to sea: it rears up · it breaks, far on · the foam runs out · drops"""
    p = Page(384, 130, 1200 + f)
    L = 384
    y = 118
    R = p.rng.uniform
    if f == 0:
        p.stroke([(6, y), (L * .3, y - 4), (L * .52, y - 1)], 10, INK, .5, .3, .1, dry=.4)
        crest(p, L * .24, y - 2, 46, WHT, 5.5)
        crest(p, L * .48, y - 2, 74)
        for i in range(4):
            p.blot((L * .6 + R(0, 40), y - R(60, 104)), R(3, 6), INK, .2)
    elif f == 1:
        p.stroke([(L * .1, y), (L * .4, y - 4), (L * .8, y - 1)], 9, INK, .5, .3, .1, dry=.5)
        crest(p, L * .34, y - 2, 40, WHT, 5)
        crest(p, L * .58, y - 2, 64, COL, 5.5)
        crest(p, L * .81, y - 2, 92)
        for i in range(5):
            p.blot((L * .8 + R(-30, 62), y - R(86, 110)), R(3, 6.5), COL if i == 2 else INK, .2)
    elif f == 2:
        p.stroke([(L * .3, y), (L * .6, y - 5), (L * .97, y - 1)], 9, INK, .4, .4, .1, dry=.6)
        billow(p, [(L * .5, y - 12), (L * .68, y - 22), (L * .84, y - 26), (L * .93, y - 10)], [16, 42, 60, 26], WHT, 5, cut=INK, wild=.8)
        for i in range(6):
            a = -.3 - R(0, 2)
            p.drop((L * .84 + math.cos(a) * R(30, 48), y - 26 + math.sin(a) * R(44, 78)), a, 13, 8, COL if i % 3 == 1 else INK)
    else:
        for x, w in ((.62, 40), (.8, 54), (.95, 24)):
            p.stroke([(L * x - w * .5, y - R(2, 8)), (L * x, y - R(6, 12)), (min(L - 6, L * x + w * .5), y - R(0, 5))], 7, INK, .4, .6, .1, dry=.4)
        for i in range(5):
            p.blot((L * R(.6, .96), y - R(16, 50)), R(2.4, 4.4), COL if i % 2 else INK, .2)
    return p


def start(f, v):
    """he casts off: a wave gets up behind his heel, away from him · it falls apart in drops of every size · specks (on the
    ground, by the back foot)"""
    p = Page(200, 140, 1300 + 40 * v + f, (160, 104), 50)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        p.stroke([(x + 10, y + 4), (x - 40, y + 6), (x - 124, y + 3)], 9, INK, .3, .6, .1, dry=.5)
        crest(p, x - 62, y + 3, 56, COL, 4.8, -1)
        p.drop((x - 122, y - 52), 3.6, 12, 9, COL, INK, 3)
        p.drop((x - 74, y - 76), 4.3, 8, 6, INK)
    elif f == 1:
        crest(p, x - 100, y + 4, 26, COL, 4.4, -1)
        for a, r, l, w in ((2.5, 118, 20, 11), (2.12, 92, 16, 9), (2.74, 144, 13, 7), (2.34, 84, 8, 5)):
            p.drop(polar((x, y), -a, r), -a, l, w, COL, INK, 3.2)
        p.stroke([(x - 10, y + 3), (x - 44, y + 6), (x - 84, y + 2)], 8, INK, .3, .6, .1, dry=.6)
    else:
        for i in range(5):
            p.blot((x - R(54, 140), y - R(-2, 34)), R(2.4, 5.2), COL if i % 2 else INK, .25, R(.6, 1), R(0, 3))
        p.stroke([(x - 50, y + 4), (x - 84, y + 1), (x - 122, y + 4)], 6, INK, .4, .5, .1, dry=.6)
    return p


def stop(f, v):
    """he stops and the water does not: a bow wave shoved ahead of his heel · it breaks · it runs out flat"""
    p = Page(220, 150, 1400 + 40 * v + f, (80, 116), 50)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        p.stroke([(x - 62, y + 2), (x - 10, y + 4), (x + 30, y)], 10, INK, .7, .2, .1, dry=.3)
        crest(p, x + 50, y + 1, 48, COL, 4.8)
    elif f == 1:
        crest(p, x + 78, y + 1, 34, COL, 4.4)
        billow(p, [(x + 14, y - 5), (x + 40, y - 10)], [12, 26], WHT, 4)
        for a, r in ((-.5, 126), (-.86, 112), (-1.2, 88)):
            p.drop(polar((x, y), a + R(-.05, .05), r), a, 14, 8, COL if a == -.86 else INK)
    else:
        for a, b, d in ((-16, 34, 3), (30, 84, -2), (72, 118, 4)):
            p.stroke([(x + a, y + d), ((2 * x + a + b) / 2, y + d - 6), (x + b, y + d)], 6.5, INK, .4, .6, .1, dry=.4)
        p.blot((x + 96, y - 22), 4, COL, .2)
        p.blot((x + 64, y - 30), 3, INK, .2)
    return p


def ship(f, v):
    """the ghost ship, all torn lines: hull, three masts, sails with holes in them (two drawings that go round)"""
    p = Page(400, 290, 1500 + f, (200, 180), 170)
    x, y = p.c
    R = p.rng.uniform
    j = lambda q: (q[0] + R(-2, 2), q[1] + R(-2, 2))
    # hull: the deck, the belly, the bowsprit, two planks
    p.stroke([j((x - 158, y + 8)), j((x - 60, y + 22)), j((x + 60, y + 18)), j((x + 150, y - 8))], 11, INK, .1, .3, .08)
    p.stroke([j((x - 156, y + 10)), j((x - 134, y + 54)), j((x - 30, y + 78)), j((x + 76, y + 66)), j((x + 148, y - 4))], 14, INK, .12, .4, .1, dry=.4)
    p.stroke([j((x + 138, y - 2)), j((x + 188, y - 30))], 9, INK, .1, .5)
    p.stroke([j((x - 118, y + 36)), j((x - 20, y + 52)), j((x + 66, y + 44))], 6, COL, .3, .5, .1, dry=.8)
    for i in range(5):
        q = (x - 98 + 42 * i, y + 38 + 5 * math.sin(i * 1.2))
        p.blot(q, 6.4, INK, .15)
    for i, (mx, h, w) in enumerate(((-96, 122, 33), (-6, 156, 42), (86, 116, 31))):
        b = (x + mx, y + 18)
        t = (x + mx + 5, y - h - 6)
        p.stroke([b, t], 7.5, INK, .1, .4)
        for k, (u0, u1) in enumerate(((.26, .62), (.66, .93))):
            ww = w * (1 if k == 0 else .72)
            y0, y1 = y - h * u1, y - h * u0
            sx = x + mx + 3
            S = curve([(sx - ww, y0), (sx + ww * .9, y0 - 3)], 12).tolist() + curve([(sx + ww * .9, y0 - 3), (sx + ww * 1.5, (y0 + y1) / 2), (sx + ww * 1.05, y1)], 14).tolist()
            # the foot is torn
            for q in np.linspace(1.0, -1.0, 8)[1:]:
                S.append((sx + ww * q * 1.02, y1 + (R(4, 15) if int(q * 7) % 2 else R(-9, 0))))
            S += curve([(sx - ww * 1.02, y1), (sx - ww * .62, (y0 + y1) / 2), (sx - ww, y0)], 12).tolist()
            p.shape(S, OFF, 4.8)
            for g in (.22, .5, .78):
                yy = y0 + (y1 - y0) * g
                p.stroke([(sx - ww * .5, yy), (sx + ww * .3, yy + 3), (sx + ww * R(.9, 1.1), yy + 1)], R(5, 9), COL, .5, .4, .12, dry=.9)
    # the flag: black, and it flies ahead of the wind
    fx, fy = x + 2, y - 158
    w = (4, -4)[f]
    p.poly_ink([(fx, fy), (fx + 16, fy - 4 + w), (fx + 32, fy + 1 - w), (fx + 46, fy - 5), (fx + 38, fy + 5), (fx + 47, fy + 12), (fx + 30, fy + 15 - w), (fx + 15, fy + 11 + w), (fx, fy + 16)], INK, 2)
    return p


class Kept:
    """A page that is kept smaller than it was drawn: big soft drawings do not need every px (the shader pulls the edge tight)."""

    def __init__(s, p, q):
        s.p, s.q, s.w, s.h, s.r, s.c = p, q, int(p.w * q), int(p.h * q), p.r * q, (p.c[0] * q, p.c[1] * q)

    def done(s, k=1.0):
        return s.p.done(k * s.q)


def at(q, fn):
    return lambda f, v: Kept(fn(f, v), q)


BOOK = {
    "hit": (at(0.8, hit), 5, 2, False),
    "swing": (at(0.62, swing), 4, 2, True),
    "muzzle": (at(0.8, muzzle), 4, 1, False),
    "shot": (at(0.8, shot), 3, 1, True),
    "spark": (spark, 3, 1, False),
    "blast": (at(0.6, blast), 5, 2, False),
    "staves": (at(0.66, staves), 3, 1, False),
    "mark": (at(0.66, mark), 3, 1, False),
    "skull": (at(0.72, skull), 4, 1, False),
    "wave": (at(0.64, wave), 4, 1, True),
    "start": (at(0.72, start), 3, 1, False),
    "stop": (at(0.7, stop), 3, 1, False),
    "ship": (at(0.5, ship), 2, 1, False),
    **{k: (at(0.8, v[0]),) + v[1:] for k, v in _kegs.BOOK.items()},       # what he throws
}
