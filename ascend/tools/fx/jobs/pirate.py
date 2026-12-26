"""해적: powder. A muzzle flash thrown forward, the smoke rolls over it, and sparks spit out of the smoke."""
from brush import *

TINT = (0, 106, 112)


def hit(f, v):
    p = Page(360, 320, 40 * v + f, (150, 160))
    x, y = p.c
    if f == 0:
        p.flare((x + 4, y), 92, 9, WHT, .54, 7, lean=.3)
        p.flare((x + 10, y), 48, 7, COL, .6, 0, None, lean=.3)
    elif f == 1:
        p.cloud((x - 16, y), 92, 9, WHT, 6.5)
        p.flare((x + 14, y), 84, 9, COL, .56, 6, lean=.5)
        p.flare((x + 16, y), 40, 7, WHT, .6, 0, None, lean=.4)
        for i in range(4):
            p.dash(p.rng.uniform(-.7, .7), 128, p.rng.uniform(150, 176), 10, INK, tail=.9)
    elif f == 2:
        p.cloud((x - 6, y - 4), 102, 9, WHT, 6.5)
        p.flare((x + 20, y + 4), 56, 8, COL, .6, 6, lean=.5)
        for i in range(5):
            p.dash(p.rng.uniform(-.8, .8), 130, p.rng.uniform(150, 180), 9, INK, tail=.9)
    elif f == 3:
        p.cloud((x - 52, y - 44), 46, 7, WHT, 6)
        p.cloud((x + 46, y - 52), 40, 7, WHT, 6)
        p.cloud((x + 6, y + 48), 50, 7, COL if v else WHT, 6)
        for i in range(4):
            a = p.rng.uniform(-.9, .9)
            p.drop(polar(p.c, a, p.rng.uniform(140, 170)), a, 16, 8, COL if i % 2 else INK)
    else:
        for a, l, r in ((-2.4, 96, 22), (-.75, 112, 18), (1.2, 98, 24), (.2, 132, 14)):
            p.cloud(polar(p.c, a + .2 * v, l), r, 6, WHT, 5, curls=False)
    return p




# --- his things --------------------------------------------------------------------------------------------

def plank(p, q, t, l, w, fill, lw=4.6, bent=.12):
    """A stave of the keg: broad in the belly, bent, one end broken off in teeth."""
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    R = p.rng.uniform
    P = []
    for a, b in ((-.5, -.34), (-.2, -.5), (.16, -.5), (.44, -.36), (.6, -.1 + R(-.15, .15)), (.42, .02), (.56, .3), (.2, .48), (-.2, .5), (-.5, .34)):
        s = bent * (.25 - a * a) * l
        P.append((q[0] + d[0] * l * a + n[0] * (w * b + s), q[1] + d[1] * l * a + n[1] * (w * b + s)))
    p.poly_ink(P, fill, lw)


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
    """the pistol goes off: a tongue of fire · smoke rolls over it · a smoke ring thrown ahead, the ball of smoke behind · wisps"""
    p = Page(330, 220, 300 + 40 * v + f, (56, 116), 80)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        p.flare((x + 44, y), 60, 7, WHT, .5, 7, lean=1.3, rot=.1 + .3 * v, rough=.18)
        p.flare((x + 48, y), 32, 6, COL, .54, 0, None, lean=1.3, rot=.2)
        p.dash(-1.25, 16, 58, 15, INK)
        p.dash(1.3, 16, 50, 13, INK)
    elif f == 1:
        p.cloud((x + 52, y - 8), 50, 7, WHT, 6)
        p.flare((x + 74, y + 2), 42, 7, COL, .56, 5.5, lean=1.1, rot=.2)
        p.flare((x + 74, y + 2), 18, 6, WHT, .6, 0, None, lean=1)
        for a in (-.42, .06, .4):
            p.dash(a + R(-.06, .06), 158, R(188, 216), 10, INK, tail=.9)
    elif f == 2:
        # a smoke ring, seen half from the side, rolls on ahead: fat above, thin below
        q = (x + 158, y - 8)
        W = [(q[0] + math.cos(t) * 21, q[1] + math.sin(t) * 38) for t in np.linspace(-2.2, 3.7, 24)]
        p.stroke(W, 34, INK, press=[(0, .5), (.2, 1), (.5, .62), (.8, .8), (1, .36)], rough=.16)
        p.stroke(W, 21, WHT, press=[(0, .4), (.2, 1), (.5, .5), (.8, .7), (1, .1)], rough=.16)
        p.cloud((x + 56, y - 16), 42, 7, WHT, 5.6)
        p.cloud((x + 102, y + 14), 18, 5, WHT, 4.6, curls=False)
        for i in range(3):
            a = R(-.3, .4)
            p.drop(polar((x, y), a, R(210, 244)), a, 16, 7, COL if i == 1 else INK)
    else:
        p.stroke(ring_pts((x + 58, y - 34), 22, 120, 380), 7, INK, .4, .6, dry=.4)
        p.stroke(ring_pts((x + 98, y - 14), 12, 200, 420), 5.5, INK, .4, .6)
        p.stroke([(x + 176, y - 44), (x + 190, y - 12), (x + 178, y + 22)], 8, INK, .4, .6, dry=.5)
    return p


def shot(f, v):
    """the ball's way: black iron at the head, fire behind it · the smoke of it, rolled into beads · the beads drift apart"""
    p = Page(384, 64, 420 + 40 * v + f)
    L, m = 384, 32
    R = p.rng.uniform
    if f == 0:
        p.stroke([(2, m), (L * .5, m), (L - 20, m)], 34, INK, press=[(0, .04), (.4, .26), (.8, .7), (.95, 1), (1, .8)], rough=.1)
        p.stroke([(L * .3, m), (L * .6, m), (L - 34, m)], 19, WHT, press=[(0, .04), (.5, .5), (.9, 1), (1, .6)], rough=.1)
        p.blot((L - 24, m), 21, INK, .05)
        p.blot((L - 30, m - 6), 5, WHT, .1)
    elif f == 1:
        B = []
        x = 26.0
        while x < L - 34:
            r = (4 + 15 * (x / L)) * R(.66, 1.2)
            B.append((x, m + R(-7, 7), r))
            x += r * R(.9, 1.7) + (R(10, 22) if R(0, 1) < .22 else 0)
        for q in B:
            p.blot((q[0] + 1, q[1] + 2), q[2] + 5, INK, .16, R(.7, 1))
        for i, q in enumerate(B):
            p.blot(q[:2], q[2], WHT, .16, R(.7, 1))
        for q in B[1::3]:
            p.stroke(ring_pts((q[0] + 2, q[1] + 1), q[2] * .55, 200, 380), 3.6, COL, .4, .6, n=30)
        p.stroke([(2, m + 2), (L * .3, m - 2), (L * .5, m + 3)], 6, INK, .5, .5, .1, dry=.5)
    else:
        for x, r, a in ((L * .3, 9, 20), (L * .5, 13, 200), (L * .7, 15, 40), (L * .88, 10, 190)):
            p.stroke(ring_pts((x + R(-10, 10), m + R(-6, 6)), r, a, a + R(170, 230)), R(5, 7.5), INK, .4, .6, .1, dry=.4, n=50)
    return p


def spark(f, v):
    """powder caught: a spitting little star, never the same twice (three that go round)"""
    p = Page(120, 120, 540 + 40 * v + f, None, 40)
    c = p.c
    R = p.rng.uniform
    p.flare(c, 31, (5, 6, 5)[f], WHT if f != 1 else COL, .42, 4.6, rough=.34, bend=.2)
    p.blot(c, 7, COL if f != 1 else WHT, .1)
    for i in range(3 + f % 2):
        a = -1.57 + R(-1.5, 1.5)
        p.dash(a, 40, R(48, 56), 6, COL if i == 1 else INK, tail=.9)
    return p


# --- the keg -------------------------------------------------------------------------------------------------

def blast(f, v):
    """a keg of powder: a white flash · black smoke bursts out of it with fire inside · it rolls up, lit from below · it parts · scraps"""
    p = Page(410, 400, 700 + 40 * v + f, (205, 215), 130)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        p.flare((x, y), 122, 10, WHT, .5, 8, rough=.3, rot=.3 * v)
        p.flare((x, y), 66, 8, COL, .54, 0, None, rough=.3)
    elif f == 1:
        p.flare((x, y + 4), 156, 13, INK, .7, 0, None, rough=.2, bend=.2)
        p.cloud((x, y - 6), 112, 9, INK, 4, .9, False)
        p.flare((x, y + 6), 104, 11, COL, .62, 0, None, rough=.26, bend=.16)
        p.flare((x + 4, y + 10), 62, 9, WHT, .6, 0, None, rough=.26)
    elif f == 2:
        for a, l, r, c in ((-2.5, 88, 50, INK), (-.6, 92, 54, INK), (2.6, 92, 44, WHT), (.45, 96, 46, WHT), (-1.55, 76, 62, WHT)):
            p.cloud(polar((x, y), a + R(-.1, .1), l), r, 8, c, 6.5, curls=c != INK)
        p.flare((x, y + 16), 72, 9, COL, .6, 6.5, rough=.26)
        p.flare((x + 2, y + 18), 38, 7, WHT, .6, 0, None, rough=.26)
        for i in range(7):
            a = TAU * (i + R(-.3, .3)) / 7
            p.dash(a, 146, R(158, 174), 12, INK, tail=.9)
    elif f == 3:
        for i, (a, l, r) in enumerate(((-2.5, 118, 36), (-2.1, 116, 26), (-1.45, 116, 46), (-1.0, 122, 30), (-.3, 122, 34), (.62, 116, 22), (.86, 100, 28), (2.45, 120, 24), (2.75, 118, 33))):
            q = polar((x, y), a + R(-.06, .06), l)
            p.cloud(q, r, 6, (WHT, INK, WHT, INK, COL, WHT, WHT, INK, WHT)[i], 6, R(.78, .96), curls=i in (0, 2, 4, 8))
        for a0 in (190, 20):
            p.stroke(ring_pts((x, y + 10), 50, a0, a0 + R(80, 120)), 12, INK, .4, .6, dry=.8)
    else:
        for a, l, r in ((-2.3, 136, 20), (-1.25, 146, 25), (-.25, 142, 16)):
            p.cloud(polar((x, y), a + .2 * v, l), r, 6, WHT, 5, .8, curls=r > 22)
        for a, l, r in ((2.6, 136, 17), (-1.75, 128, 14), (.5, 132, 12)):
            d = R(150, 260)
            p.stroke(ring_pts(polar((x, y), a + .2 * v, l), r, d, d + 210), 6, INK, .4, .6, .1, dry=.4, n=40)
        for i in range(4):
            a = R(.2, 3)
            p.blot(polar((x, y), a, R(110, 150)), R(3, 6), INK, .2)
    return p


def staves(f, v):
    """what the keg was: its staves and its iron hoop jump out of the fire · tumble · the last of them"""
    p = Page(380, 350, 900 + f, (190, 200), 130)
    c = p.c
    R = p.rng.uniform
    r = (92, 138, 160)[f]
    k = (1.0, .92, .66)[f]
    for i, (a, l) in enumerate(((-2.75, 54), (-2.05, 62), (-1.2, 58), (-.45, 64), (.25, 46))):
        if f == 2 and i in (1, 4):
            continue
        t = a + (.2, 1.1, 2.3)[f] * (1 if i % 2 else -1) + R(-.2, .2)
        plank(p, polar(c, a, r * R(.86, 1.06) * (.94 if i == 2 else 1)), t, l * k, 21 * k, COL if i % 3 == 1 else WHT, 5)
    # the hoop: bent iron, a broken ring
    q = polar(c, -1.62, r * 1.02)
    if f < 2:
        p.stroke([(q[0] + math.cos(t) * 26, q[1] + math.sin(t) * (13 + 8 * f)) for t in np.linspace(.6 + f, 5.6 + f, 16)], 8, INK, .1, .1, .06)
    if f == 0:
        for i in range(6):
            a = -.3 - 2.6 * (i + R(-.2, .2)) / 5
            p.dash(a, 44, 72, 10, INK, tail=.9)
    return p


def mark(f, v):
    """X marks the spot: a ring slapped down with a loaded brush in five uneven strokes, and a cross, as on his map (three
    that go round)"""
    p = Page(300, 300, 1000 + f, None, 140)
    c = p.c
    R = p.rng.uniform
    for a, ln, w in ((-12, 66, 13), (72, 31, 9), (122, 78, 14), (221, 24, 8), (262, 62, 12)):
        a += R(-6, 6) + 5 * f
        ln += R(-7, 7)
        r0, r1 = R(128, 135), R(128, 135)
        q = [(c[0] + math.cos(math.radians(d)) * r, c[1] + math.sin(math.radians(d)) * r)
             for d, r in zip(np.linspace(a, a + ln, 7), np.linspace(r0, r1, 7))]
        p.stroke(q, w, COL, .12, .6, .1, dry=.45)
    for t in (.72, 2.42):
        t += R(-.06, .06)
        a, b = polar(c, t + math.pi, 25), polar(c, t, 27)
        p.stroke([a, ((a[0] + b[0]) / 2 + R(-3, 3), (a[1] + b[1]) / 2 + R(-3, 3)), b], 13, COL, .12, .5, .1, dry=.3)
    return p


def skull(f, v):
    """the smoke of it: a black ball · it has a face, and bones under it · it is torn away sideways"""
    p = Page(250, 260, 1100 + f, (125, 135), 100)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        p.cloud((x, y), 66, 7, INK, 4, .95, False)
        for a in (-2.4, -1.57, -.7):
            p.dash(a, 74, 98, 14, INK, tail=.9)
    elif f in (1, 2):
        g = f - 1
        b = 3 * g
        bone(p, (x - 88, y + 40 - b), (x + 84, y + 84 + 2 * b), 17, 5.5)
        bone(p, (x + 88, y + 34 + b), (x - 80, y + 90 - b), 16, 5.5)
        # the skull, of smoke: lumps round the crown, a jaw
        crown = ((-1.57, 58, 48), (-2.3, 44, 42), (-.84, 44, 42), (-2.95, 34, 34), (-.2, 34, 34))
        for col, gr in ((INK, 6.5), (WHT, 0)):
            p.blot((x + (1.6 if gr else 0), y - 14 + (2 if gr else 0)), 58 + gr, col, .03)
            for a, l, r in crown:
                q = polar((x, y - 6), a + .05 * g, l)
                p.blot((q[0] + (1.6 if gr else 0), q[1] + (2 if gr else 0)), r + gr, col, .05)
            p.shape([(x - 31, y + 14), (x + 31, y + 14), (x + 28, y + 42), (x + 9, y + 45), (x - 9, y + 43), (x - 27, y + 41)], col, gr, INK if gr else None)
        # it laughs: the jaw is thrown open
        o = 5 + 13 * g
        p.shape([(x - 24, y + 47 + o), (x - 8, y + 45 + o), (x + 10, y + 46 + o), (x + 25, y + 48 + o), (x + 21, y + 63 + o), (x + 2, y + 67 + o), (x - 19, y + 63 + o)], WHT, 5.5)
        p.blot((x - 25, y - 7), 16, INK, .16, 1.2, .3)
        p.blot((x + 25, y - 9), 19, INK, .16, 1.1, -.25)
        if g:
            p.blot((x + 26, y - 8), 6, COL, .1)
            p.blot((x - 24, y - 6), 5.5, COL, .1)
        p.poly([(x, y + 12), (x + 9, y + 29), (x, y + 25), (x - 9, y + 29)], INK)
        for k in (-14, -1, 12):
            p.stroke([(x + k, y + 28), (x + k + R(-1, 1), y + 43)], 5, INK, .1, .3)
            p.stroke([(x + k + 3, y + 48 + o), (x + k + 3, y + 57 + o)], 4.4, INK, .1, .4)
    else:
        for a, l, r in ((-2.5, 88, 25), (-1.5, 92, 32), (-.55, 88, 22), (.3, 84, 15), (2.8, 88, 17)):
            p.cloud(polar((x, y), a, l), r, 6, WHT, 5, curls=r > 24)
    return p


# --- the sea --------------------------------------------------------------------------------------------------

def crest(p, x, y, h, fill=COL, lw=6.0):
    """One breaking wave that runs to +x: a hollow face, a lip that curls over, foam on its back. (x, y) = its foot."""
    P = curve([(x - h * 1.5, y), (x - h * .9, y - h * .32), (x - h * .34, y - h * .8), (x + h * .12, y - h * 1.02), (x + h * .5, y - h * .86),
               (x + h * .64, y - h * .5), (x + h * .4, y - h * .3)], 50)
    Q = curve([(x + h * .4, y - h * .3), (x + h * .42, y - h * .52), (x + h * .2, y - h * .64), (x - h * .02, y - h * .46), (x + h * .04, y - h * .16), (x + h * .34, y)], 40)
    p.shape(np.vstack([P, Q]), fill, lw)
    p.stroke([(x - h * .82, y - h * .22), (x - h * .4, y - h * .6), (x + h * .04, y - h * .84), (x + h * .36, y - h * .76)], h * .12, WHT, .4, .5)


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
        for x, r in ((.56, 15), (.7, 22), (.85, 29), (.94, 13)):
            p.cloud((L * x, y - r * .9), r, 6, WHT, 5, .85, r > 20)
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
    """he casts off: his heel throws up a splash of water behind him · drops · specks (on the ground, by the back foot)"""
    p = Page(200, 140, 1300 + 40 * v + f, (160, 104), 50)
    x, y = p.c
    R = p.rng.uniform
    if f == 0:
        p.shape(curve([(x + 2, y + 5), (x - 14, y - 6), (x - 24, y - 24), (x - 28, y - 52), (x - 38, y - 26), (x - 50, y - 32), (x - 74, y - 58), (x - 66, y - 30), (x - 74, y - 20),
                       (x - 116, y - 22), (x - 82, y - 4), (x - 50, y + 6)], 80), COL, 4.6)
        p.stroke([(x - 14, y + 1), (x - 34, y - 12), (x - 58, y - 34)], 6, WHT, .4, .7)
        p.drop((x - 92, y - 52), 3.7, 11, 8, COL, INK, 3)
    elif f == 1:
        for a, r, w in ((2.55, 104, 12), (2.9, 118, 9), (2.2, 90, 8), (3.05, 84, 8)):
            a += R(-.06, .06)
            p.drop(polar((x, y), -a, r), -a, 17, w, COL, INK, 3.4)
        p.stroke([(x - 14, y + 3), (x - 44, y + 5), (x - 78, y + 1)], 7, INK, .3, .6, .1, dry=.5)
    else:
        for i in range(5):
            p.blot((x - R(54, 140), y - R(-2, 34)), R(2.4, 4.6), COL if i % 2 else INK, .2)
        p.stroke([(x - 40, y + 4), (x - 84, y + 3)], 5, INK, .4, .5, .1, dry=.6)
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
        p.cloud((x + 34, y - 9), 14, 5, WHT, 4.2, .8, False)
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
}
