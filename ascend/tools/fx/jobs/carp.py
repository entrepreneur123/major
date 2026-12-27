"""목수: everything of his is something from a workshop. A blow of his drives a NAIL: the flat head, the shank that buckles,
the split it makes, and round it what falls off a bench: square-cut chips and curls of planed wood. His floor is made of
boards: they jump. Straight saw cuts and round curls, never a torn log (that is the woodcutter's)."""
from brush import *

TINT = (74, 79, 196)


def _rot(p, a, c=(0, 0)):
    ca, sa = math.cos(a), math.sin(a)
    return (c[0] + p[0] * ca - p[1] * sa, c[1] + p[0] * sa + p[1] * ca)


def _kept(k, fn):
    """Kept at k of its size: a drawing that is never seen large needs no more."""
    def g(f, v):
        p = fn(f, v)
        d = p.done
        p.c = (p.c[0] * k, p.c[1] * k)
        p.r *= k
        p.done = lambda q=1.0: d(q * k)
        return p
    return g


# --- the things ---------------------------------------------------------------------------------------------------------

def nail(p, c, L, a, w=15.0, lw=6.0, bent=0.0, head=2.5, fill=WHT):
    """A nail, its point ahead: a flat hammered head, two grooves under it, a square shank that may be buckled (bent =
    radians in the middle of it), a cut point. c = the middle of the shank."""
    def at(x, y, k=0.0):
        # everything past the middle is turned by the bend
        x *= L * .5
        if x > 0:
            return _rot(_rot((x, y), k), a, c)
        return _rot((x, y), a, c)
    h = w * .5
    P = [at(-1, -h), at(-.3, -h * .96), at(.0, -h), at(.35, -h * .96, bent), at(.68, -h * .9, bent), at(1.0, h * .3, bent), at(.62, h, bent), at(.3, h, bent), at(.0, h), at(-.4, h), at(-1, h)]
    p.shape(P, fill, lw)
    p.poly([at(-.96, h * .1), at(-.3, h * .2), at(.0, h * .15), at(.35, h * .2, bent), at(.8, h * .36, bent), at(.62, h, bent), at(.3, h, bent), at(.0, h), at(-.4, h), at(-.96, h)], COL)
    for x in (-.78, -.6):
        p.stroke([at(x, -h), at(x + .03, h)], lw * .7, INK, .1, .1, n=16)
    H = w * head * .5
    q = [at(-1.0, -H * .9), at(-.9, -H), at(-.86, H * .84), at(-1.0, H), at(-1.2, H * .8), at(-1.24, -H * .72)]
    p.shape(q, fill, lw)
    p.stroke([at(-1.12, -H * .5), at(-1.13, H * .5)], lw * 1.1, COL, .2, .3, n=16)


def board(p, c, L, W, a, lw=6.0, fill=WHT, side=COL, thick=.34, holes=1, chip=1, grain=2):
    """A sawn board: straight ends, one corner knocked off, its edge in shade along the lower side."""
    R = p.rng.uniform
    l, h = L * .5, W * .5
    t = W * thick
    o = [(-l, -h + R(-1, 1)), (l * R(-.2, .2), -h * R(.9, 1.0)), (l, -h * R(.86, 1.02)), (l * 1.01, h * .1), (l, h), (-l * R(.1, .3), h * R(.96, 1.04)), (-l * 1.01, h * R(.92, 1.04))]
    if chip:
        o[2:3] = [(l - W * R(.16, .3), -h), (l - W * .2, -h + W * .2), (l, -h + W * R(.26, .4))]
    q = [_rot(k, a, c) for k in o]
    # its lower edge, whichever side of it looks down
    s = 1 if math.cos(a) >= 0 else -1
    dn = [(-l * 1.01, h * s), (l * 1.0, h * s), (l * .99, (h + t) * s), (-l * 1.0, (h + t) * s)]
    e = [_rot(k, a, c) for k in dn]
    p._fat(e, lw, INK)
    p._fat(q, lw, INK)
    p.poly(e, side)
    p.poly(q, fill)
    p.stroke([_rot((-l, h * s), a, c), _rot((l, h * s), a, c)], lw * .7, INK, .06, .06, n=26)
    for i in range(grain):
        y = h * R(-.55, .5)
        x = R(-.7, -.1) * l
        p.stroke([_rot((x, y), a, c), _rot((x + l * .4, y + R(-2, 2)), a, c), _rot((x + l * R(.6, .9), y), a, c)], lw * .5, INK, .5, .5, n=20)
    if holes:
        p.poly([_rot((l * .74 + math.cos(k) * lw * .62, -h * .1 + math.sin(k) * lw * .62), a, c) for k in np.linspace(0, 5.3, 6)], INK)


def snapped(p, c, L, W, a, lw=7.0, fill=WHT, side=COL, m=1, thick=.32):
    """What is left of a board that was broken over something: sawn square at the far end, torn along the grain where it
    broke (at -x): long teeth and short ones."""
    R = p.rng.uniform
    l, h = L * .5, W * .5
    o = [(-l * .7, -h), (l * .1, -h * .94), (l - W * .22, -h), (l, -h + W * .24), (l * R(.97, 1.03), h), (-l * .1, h * R(.94, 1.04)), (-l * .92, h * .98),
         (-l * .56, h * .42), (-l * 1.22, h * .2), (-l * .6, -h * .2), (-l * .98, -h * .5)]
    o = [_rot((x, y * m), a, c) for x, y in o]
    s = 1 if math.cos(a) >= 0 else -1
    e = [_rot(k, a, c) for k in ((-l * (.92 if s * m > 0 else .7), h * s), (l * .99, h * s), (l * .97, (h + W * thick) * s), (-l * .62, (h + W * thick) * s))]
    p._fat(e, lw, INK)
    p._fat(o, lw, INK)
    p.poly(e, side)
    p.poly(o, fill)
    p.stroke([_rot((-l * .7, h * s), a, c), _rot((l, h * s), a, c)], lw * .7, INK, .1, .06, n=26)
    for x0, x1, y in ((-.5, .3, -.36), (-.36, .66, .3)):
        p.stroke([_rot((l * x0, h * y), a, c), _rot((l * (x0 + x1) * .5, h * (y + .1)), a, c), _rot((l * x1, h * y), a, c)], lw * .6, INK if fill == WHT else WHT, .5, .5, n=20)


def chip(p, c, r, a, fill=WHT, lw=5.0):
    """A square-cut chip: a block sawn off the end of something, seen on its corner: never a true square."""
    R = p.rng.uniform
    o = [_rot((x * r, y * r * .8), a, c) for x, y in ((-1, -.7 + R(-.1, .1)), (.8, -.9), (1.05, .6), (-.7, .85 + R(-.1, .1)))]
    if fill == INK:
        p.poly(o, INK)
        return
    p.shape(o, fill, lw)
    if r > 8:
        p.poly([_rot((x * r, y * r * .8), a, c) for x, y in ((.24, -.84), (.8, -.9), (1.05, .6), (.36, .7))], COL if fill == WHT else WHT)


def shaving(p, c, r, a, w=10.0, m=1, turns=1.3, tail=1.2, lw=5.0, fill=WHT, ragged=True):
    """A curl of planed wood: a flat ribbon of one width, cut square at both ends, that rolled itself up: loose, not
    round, its outer end standing off. a = where that end points, m = -1 rolled the other way."""
    n = 44
    turns = turns * .78 + .1
    pts = []
    for i in range(n):
        u = i / (n - 1)
        t = (1 - u) * turns * TAU
        k = r * (.42 + .62 * u)
        pts.append((-math.sin(t) * k * 1.22, k * math.cos(t) - r * 1.04))
    T = r * tail
    pts += [(T * .5, r * .02), (T * .95, r * .16)]
    q = [_rot((x, -y * m), a, c) for x, y in pts]
    w = w * .9
    pr = [(0, .92), (.5, 1), (1, .9)]
    d = lw * .3
    p.stroke([(x + d, y + d * 1.5) for x, y in q], w + 2 * lw, INK, press=pr, rough=.03, n=140)
    p.stroke(q, w + 2 * lw, INK, press=pr, rough=.03, n=140)
    # the ribbon stops a line's width short of its ends, so they are closed square
    k = max(2, int(len(q) * .05))
    p.stroke(q[k:-1] + [((q[-1][0] * .55 + q[-2][0] * .45), (q[-1][1] * .55 + q[-2][1] * .45))], w, fill, press=[(0, 1), (1, .95)], rough=.05, n=140)
    # inside the roll it lies in its own shade
    i0, i1 = int(n * .16), int(n * .62)
    p.stroke(q[i0:i1:3], w * .6, COL if fill == WHT else WHT, .2, .4, .08, n=60)


def sliver(p, c, a, r0, r1, w, fill=WHT, lw=6.0):
    """A long splinter torn off a board: thick and torn across where it broke, straight along the grain, a point ahead."""
    R = p.rng.uniform
    L = r1 - r0
    k = R(-.06, .06)
    o = [(0, -w * .5), (L * .12, -w * .2), (L * .02, w * .12), (L * .1, w * .5), (L * .55, w * R(.3, .4)), (L, w * k), (L * .6, -w * R(.34, .42))]
    q = [_rot((r0 + x_, y_), a, c) for x_, y_ in o]
    p.shape(q, fill, lw)
    p.stroke([_rot((r0 + L * .24, w * .06), a, c), _rot((r0 + L * .5, w * .02), a, c), _rot((r0 + L * .74, w * .02), a, c)], lw * .7, INK if fill == COL else COL, .3, .6, n=24)


def split(p, c, a, r0, r1, w, bend=0.0, col=INK):
    """A split running through wood: wide where it was driven open, a hair at its end, one kink in it."""
    k = p.rng.uniform(-.1, .1) + bend
    q = [polar(c, a, r0), polar(c, a + k, r0 + (r1 - r0) * .45), polar(c, a + k * .2, r0 + (r1 - r0) * .55), polar(c, a, r1)]
    p.stroke(q, w, col, press=[(0, 1), (.3, .7), (.5, .62), (.8, .3), (1, .03)], rough=.1)


# --- the blow -------------------------------------------------------------------------------------------------------------

def hit(f, v):
    """TOK. The nail stands on it · it is in up to the head and the board behind it has snapped over it, the long half
    thrown open, the short one hanging · the halves turn away from each other, the nail comes back out buckled · they
    tumble, one curl after them · bits."""
    p = Page(420, 380, 40 * v + f, (200, 190), 112)
    x, y = p.c
    m = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * m)
    if f == 0:
        nail(p, q(-22, 0), 96, .06 * m, 21, 7.5, 0, 2.7)
        for a, r0, r1, w in ((-1.3, 26, 84, 20), (1.75, 24, 58, 16), (.3, 44, 70, 13)):
            split(p, (x + 12, y), a * m, r0, r1, w)
    elif f == 1:
        snapped(p, q(58, -74), 142, 43, -.98 * m, 7.5, WHT, COL, m)
        snapped(p, q(24, 66), 92, 42, 1.36 * m, 7.5, COL, INK, -m)
        nail(p, q(-16, -2), 104, .08 * m, 24, 8, 0, 2.9)
        shaving(p, q(-62, 66), 21, 2.3 * m, 12, -m, 1.15, 1.2, 5.5)
        chip(p, q(98, 22), 16, .5 * m, WHT, 5.5)
        chip(p, q(-48, -70), 12, 1.0, COL, 5)
        chip(p, q(82, 84), 9, .2, INK)
    elif f == 2:
        snapped(p, q(104, -96), 124, 38, -.42 * m, 7, WHT, COL, m)
        snapped(p, q(48, 104), 82, 38, 2.2 * m, 7, COL, INK, -m)
        nail(p, q(-34, -14), 100, -.42 * m, 22, 7.5, .95 * m, 2.7)
        shaving(p, q(-92, 84), 19, 2.0 * m, 11, -m, .95, 1.5, 5.5)
        chip(p, q(136, 24), 15, 1.3 * m, WHT, 5.5)
        chip(p, q(-92, -80), 11, 2.0, COL, 5)
        chip(p, q(18, -128), 9, .4, INK)
    elif f == 3:
        snapped(p, q(136, -92), 74, 28, .5 * m, 5.6, WHT, COL, m)
        nail(p, q(-70, -86), 68, -1.9 * m, 15, 5.8, 1.0 * m, 2.7)
        shaving(p, q(-108, 98), 14, 1.2 * m, 9, -m, .9, 1.4, 4.8)
        for c, r, a, fl in (((152, 44), 12, 2.2, WHT), ((66, 128), 15, 2.9, COL), ((-10, -128), 8, .3, INK)):
            chip(p, q(*c), r, a * m, fl, 5)
    else:
        for c, r, a, fl in (((164, -56), 13, 1.2, WHT), ((156, 82), 9, 3.0, WHT), ((78, 138), 10, 1.7, COL), ((-116, 118), 8, .9, INK), ((-92, -104), 9, .6, WHT)):
            chip(p, q(*c), r, a * m, fl, 4.5)
    return p


# --- his feet ---------------------------------------------------------------------------------------------------------------

def start(f, v):
    """Off he goes: a curl off the floor, and the crumbs that lay round it."""
    p = Page(230, 170, 900 + 20 * v + f, (140, 114), 70)
    x, y = p.c
    if f == 0:
        shaving(p, (x - 34, y - 12), 14, 2.9, 9, -1 if v else 1, 1.0, 1.4, 4.4)
        chip(p, (x - 72, y + 4), 9, .4, COL, 4.2)
        p.stroke([(x - 40, y + 16), (x - 4, y + 19), (x + 28, y + 14)], 9, INK, .5, .3, dry=.3)
        chip(p, (x + 6, y + 2), 6, .7, INK)
    elif f == 1:
        shaving(p, (x - 66, y - 36), 13, 3.6, 8, -1 if v else 1, .9, 1.5, 4.2)
        chip(p, (x - 100, y - 12), 8, 1.4, COL, 4)
        chip(p, (x - 44, y - 6), 6, .3, INK)
        p.stroke([(x - 66, y + 14), (x - 36, y + 17), (x - 10, y + 14)], 6, INK, .5, .4, dry=.5)
    else:
        shaving(p, (x - 88, y - 28), 9, 4.4, 6, -1 if v else 1, .8, 1.4, 3.8)
        chip(p, (x - 112, y + 8), 6, 2.2, WHT, 3.8)
    return p


def stop(f, v):
    """He lands on both feet: the end of a floor board springs up under his toes · it rattles · it lies again, chips
    slide on."""
    p = Page(270, 200, 940 + 20 * v + f, (104, 130), 70)
    x, y = p.c
    if f == 0:
        board(p, (x + 24, y - 6), 92, 20, -.36, 5, WHT, COL, .4, 1, 1, 1)
        chip(p, (x + 82, y - 44), 8, .5, COL, 4)
        p.dash(-.1, 86, 116, 11, INK, (x, y + 6), .2, .8)
    elif f == 1:
        board(p, (x + 34, y + 2), 92, 20, -.14, 5, WHT, COL, .4, 1, 1, 1)
        chip(p, (x + 106, y - 38), 7, 1.4, COL, 4)
        chip(p, (x + 88, y - 12), 5, .3, INK)
    else:
        chip(p, (x + 126, y - 6), 7, 2.4, WHT, 4)
        chip(p, (x + 104, y + 8), 5, .8, INK)
        p.stroke([(x + 4, y + 12), (x + 40, y + 13), (x + 72, y + 10)], 7, INK, .3, .5, dry=.5)
    return p


def miss(f, v):
    """The blow that went past planed a curl off the air beside him."""
    p = Page(210, 180, 980 + 20 * v + f, (105, 90))
    x, y = p.c
    if f == 0:
        shaving(p, (x + 2, y - 8), 24, .2, 14, 1, 1.1, 1.7, 5.4)
    elif f == 1:
        shaving(p, (x + 26, y - 24), 19, -.5, 11, 1, .9, 1.7, 5)
        chip(p, (x - 14, y + 22), 8, .6, COL, 4.5)
    else:
        shaving(p, (x + 50, y - 36), 11, -1.2, 7, 1, .8, 1.5, 4.4)
        chip(p, (x - 6, y + 44), 6, 1.6, INK)
    return p


# --- his swings ------------------------------------------------------------------------------------------------------------

def tape(p, u0, u1, y, w, lw, sag=0.0, seed=0):
    """A stretch of his tape measure, lying along the swing: one width, cut square, the marks of the rule on its outer
    edge (a long one, some short ones, never quite even), its inner half in shade, the little hook at its loose end."""
    R = np.random.default_rng(seed)
    X = lambda u: 14 + 366 * u
    Y = lambda u: y + sag * math.sin((u - u0) / (u1 - u0) * 5.2) * (1 - (u - u0) / (u1 - u0))
    us = np.linspace(u0, u1, 60)
    h = w * .5
    up = [(X(u), Y(u) - h) for u in us]
    dn = [(X(u), Y(u) + h) for u in us]
    q = np.array(up + dn[::-1])
    # the hook: a bent tab, wider than the tape
    x0, k0 = X(u0), Y(u0)
    hook = np.array([(x0 - 9, k0 - h * 1.35), (x0 + 3, k0 - h * 1.3), (x0 + 4, k0 + h * 1.3), (x0 - 7, k0 + h * 1.38)])
    p._fat(q + np.array([0, lw * .45]), lw, INK)
    p._fat(q, lw, INK)
    p.poly(q, WHT)
    p.poly(np.array([(X(u), Y(u) + h * .28) for u in us] + dn[::-1]), COL)
    u = u0 + .045
    i = 0
    while u < u1 - .02:
        L = h * (1.12 if i % 4 == 0 else .62) * R.uniform(.9, 1.1)
        p.stroke([(X(u), Y(u) - h), (X(u) + R.uniform(-1, 1), Y(u) - h + L)], 6.0 if i % 4 == 0 else 4.2, INK, .05, .12, .04, n=14)
        u += .036 * R.uniform(.88, 1.12)
        i += 1
    p.shape(hook, WHT, lw * .9)


def down(f, v):
    """He swings with the tape still hooked to his belt: it whips out behind the hammer, and snaps back into its case."""
    p = Page(400, 124, 1200 + 20 * v + f, (200, 62))
    if f == 0:
        tape(p, .04, .985, 50, 40, 6.5, 0.0, 31 + v)
        p.stroke([(150, 92), (250, 88), (372, 86)], 8, INK, press=[(0, .1), (.6, .8), (1, .9)], rough=.1)
    elif f == 1:
        tape(p, .42, .985, 52, 35, 6.0, 9.0, 47 + v)
        p.stroke([(96, 46), (130, 44), (150, 45)], 6, INK, .5, .5, .1, dry=.5)
        chip(p, (84, 70), 8, .5, COL, 4)
    else:
        tape(p, .76, .97, 54, 28, 5.4, 7.0, 53 + v)
        chip(p, (232, 34), 8, 1.3, WHT, 4)
        chip(p, (176, 60), 6, .4, INK)
    return p


def side(f, v):
    """The wide blow planes one long shaving off everything in front of him: it runs flat behind the hammer, and its
    loose end is already rolling up."""
    p = Page(410, 130, 1300 + 20 * v + f, (205, 65))
    y0 = 74

    def ribbon(pts, w, lw, inner=.5):
        pr = [(0, .5), (.2, .8), (.6, 1), (1, .92)]
        p.stroke([(x + lw * .3, y + lw * .45) for x, y in pts], w + 2 * lw, INK, press=pr, rough=.04, n=200)
        p.stroke(pts, w + 2 * lw, INK, press=pr, rough=.04, n=200)
        p.stroke(pts, w, WHT, press=pr, rough=.05, n=200)
        p.stroke([(x, y + w * .26) for x, y in pts[-4:]], w * .4, COL, .5, .1, .08)
    if f == 0:
        r = 25
        roll = [(74 + math.sin(-t) * r * k, y0 - r - 2 + math.cos(t) * r * k) for t, k in ((5.9, .5), (5.0, .62), (4.0, .74), (3.0, .86), (2.0, .95), (1.0, 1.0), (.3, 1.0))]
        ribbon(roll + [(100, y0), (180, y0 - 4), (270, y0 - 8), (350, y0 - 7), (396, y0 - 2)], 21, 6.5)
        p.stroke([roll[0], roll[1], roll[2], roll[3]], 9, COL, .3, .3, .08)
        for a, b, h in ((150, 250, -7), (240, 360, -13)):
            p.stroke([(a, y0 + h), ((a + b) / 2, y0 + h - 2), (b, y0 + h)], 4.5, INK, .5, .5, .1)
    elif f == 1:
        r = 19
        roll = [(186 + math.sin(-t) * r * k, y0 - r - 10 + math.cos(t) * r * k) for t, k in ((5.6, .5), (4.6, .66), (3.6, .8), (2.6, .9), (1.5, 1.0), (.5, 1.0))]
        ribbon(roll + [(208, y0 - 11), (270, y0 - 14), (340, y0 - 13), (386, y0 - 7)], 16, 5.6)
        p.stroke(roll[:4], 7, COL, .3, .3, .08)
        chip(p, (120, y0 - 26), 8, .7, COL, 4)
        chip(p, (88, y0 - 4), 6, .2, INK)
        p.stroke([(130, y0 + 8), (190, y0 + 5), (240, y0 + 6)], 6, INK, .6, .5, .1, dry=.6)
    else:
        shaving(p, (300, y0 - 44), 15, .1, 9, 1, 1.1, 1.8, 4.6)
        chip(p, (210, y0 - 40), 7, 1.5, WHT, 4)
        chip(p, (152, y0 - 20), 6, .6, COL, 4)
    return p


# --- what he hits into the floor ----------------------------------------------------------------------------------------------

def deck(f, v):
    """The nail goes into the floor: it stands there · it is in, and the floor boards it went through jump up round it,
    each its own way · they turn over · they drop, the nail is thrown out · chips."""
    p = Page(400, 300, 1400 + 40 * v + f, (200, 210))
    x, y = p.c
    m = -1 if v else 1

    def q(a, b):
        return (x + a * m, y + b)

    def w(a):
        return a if m > 0 else math.pi - a
    if f == 0:
        nail(p, q(2, -54), 104, math.pi / 2 + .08 * m, 24, 8, 0, 2.8)
        for a, r1 in ((.5, 66), (2.3, 58), (-.12, 78), (3.3, 70)):
            split(p, q(2, 2), w(a), 12, r1, 17)
    elif f == 1:
        board(p, q(-70, -46), 118, 30, w(-2.18), 7, WHT, COL, .36, 1, 1, 2)
        board(p, q(58, -66), 134, 32, w(-1.0), 7, WHT, COL, .36, 1, 1, 2)
        board(p, q(-104, 6), 104, 27, w(-2.86), 6.5, COL, INK, .34, 0, 1, 1)
        board(p, q(104, 4), 112, 27, w(-.24), 6.5, WHT, INK, .34, 1, 1, 2)
        board(p, q(16, 26), 124, 28, w(.12), 6.5, WHT, COL, .4, 0, 1, 2)
        nail(p, q(0, -8), 44, math.pi / 2, 26, 7.5, 0, 2.6)
        chip(p, q(-8, -118), 11, .5, WHT, 5)
        chip(p, q(150, -66), 9, 1.1, COL, 4.8)
    elif f == 2:
        board(p, q(-92, -88), 102, 28, w(-1.5), 6.5, WHT, COL, .36, 1, 1, 2)
        board(p, q(74, -116), 114, 29, w(-.3), 6.5, WHT, COL, .36, 1, 1, 2)
        board(p, q(-138, -8), 84, 25, w(-2.4), 6, COL, INK, .34, 0, 1, 1)
        board(p, q(138, -24), 88, 25, w(-.8), 6, WHT, INK, .34, 1, 1, 1)
        nail(p, q(4, -46), 66, .5 * m - .4, 19, 6.5, .8, 2.6)
        chip(p, q(-24, -160), 11, 1.3, COL, 5)
        chip(p, q(26, 16), 9, .4, WHT, 5)
        chip(p, q(-44, 22), 7, 1.0, INK)
    elif f == 3:
        board(p, q(-122, -68), 72, 24, w(-.5), 6, WHT, COL, .36, 1, 1, 1)
        board(p, q(116, -88), 78, 24, w(.6), 6, WHT, COL, .36, 0, 1, 1)
        board(p, q(158, 4), 56, 20, w(-1.6), 5.5, COL, INK, .34, 0, 1, 0)
        nail(p, q(0, -98), 54, 2.6, 15, 5.6, .9, 2.6)
        chip(p, q(-162, 8), 11, .5, WHT, 5)
        chip(p, q(50, 10), 8, 1.8, COL, 4.8)
        chip(p, q(-54, -10), 7, .2, INK)
    else:
        for c, r, a, fl in (((-136, -22), 12, .7, WHT), ((132, -34), 13, 1.9, COL), ((168, 14), 9, .3, WHT), ((-26, -46), 9, 2.4, INK)):
            chip(p, q(*c), r, a, fl, 5)
    return p


def frame(f, v):
    """He knocks a frame together and it flies to pieces: seen from above, four boards nailed at the corners · too much:
    every corner springs, the nails jump out · the boards sail off, turning · pieces · chips."""
    p = Page(480, 460, 1500 + f, (240, 230), 116)
    x, y = p.c

    def q(a, b):
        return (x + a, y + b)
    if f == 0:
        board(p, q(0, -46), 128, 26, .04, 7, WHT, COL, .3, 1, 0, 1)
        board(p, q(-50, 0), 92, 25, 1.52, 7, WHT, COL, .3, 0, 0, 1)
        board(p, q(48, 4), 96, 25, 1.62, 7, WHT, COL, .3, 0, 0, 1)
        board(p, q(4, 46), 132, 27, -.05, 7, WHT, COL, .34, 1, 0, 1)
    elif f == 1:
        board(p, q(-8, -98), 172, 30, -.13, 7.5, WHT, COL, .32, 1, 1, 2)
        board(p, q(-108, 8), 146, 28, 1.36, 7.5, COL, INK, .3, 1, 1, 1)
        board(p, q(116, -6), 138, 28, 1.72, 7.5, WHT, COL, .3, 0, 1, 2)
        board(p, q(14, 98), 184, 31, .09, 7.5, WHT, COL, .36, 1, 1, 2)
        nail(p, q(-122, -116), 46, -2.3, 13, 5.4, 0, 2.6)
        nail(p, q(134, -104), 44, -.6, 13, 5.4, .5, 2.6)
        chip(p, q(-122, 106), 12, .5, WHT, 5)
        chip(p, q(136, 98), 10, 1.0, INK)
    elif f == 2:
        board(p, q(-34, -134), 144, 28, -.52, 7, WHT, COL, .32, 1, 1, 2)
        board(p, q(-148, 28), 116, 26, .86, 7, COL, INK, .3, 1, 1, 1)
        board(p, q(152, -28), 112, 26, 2.4, 7, WHT, COL, .3, 0, 1, 1)
        board(p, q(48, 132), 148, 28, .42, 7, WHT, COL, .36, 1, 1, 2)
        nail(p, q(-160, -108), 42, -3.4, 12, 5.2, 0, 2.6)
        chip(p, q(120, -128), 12, 1.4, COL, 5)
        chip(p, q(-84, 128), 11, 2.2, WHT, 5)
        chip(p, q(150, 92), 9, .3, INK)
    elif f == 3:
        board(p, q(-66, -148), 82, 24, -1.1, 6, WHT, COL, .32, 1, 1, 1)
        board(p, q(166, -58), 74, 23, 3.0, 6, WHT, COL, .3, 0, 1, 1)
        board(p, q(88, 142), 84, 24, .9, 6, WHT, COL, .36, 0, 1, 1)
        chip(p, q(-168, 42), 14, .4, COL, 5)
        chip(p, q(-112, 122), 10, 2.9, WHT, 5)
        chip(p, q(94, -140), 9, 1.4, INK)
    else:
        for c, r, a, fl in (((-86, -146), 12, .7, WHT), ((176, -76), 11, 1.9, COL), ((112, 138), 12, .3, WHT), ((-170, 62), 9, 2.4, INK)):
            chip(p, q(*c), r, a, fl, 5)
    return p


def tap(f, v):
    """One blow on what he is building: the corner of a board jumps, a nail sits, chips fly up and to one side."""
    p = Page(230, 190, 1600 + 20 * v + f, (115, 132), 70)
    x, y = p.c
    m = -1 if v else 1

    def q(a, b):
        return (x + a * m, y + b)
    if f == 0:
        for a, r1, w in ((-1.35, 60, 19), (-2.2, 50, 14), (-.5, 52, 15)):
            split(p, q(0, -6), a if m > 0 else math.pi - a, 16, r1, w)
        chip(p, q(12, -34), 11, .5, WHT, 5)
    elif f == 1:
        chip(p, q(30, -62), 13, 1.2, WHT, 5)
        chip(p, q(-38, -46), 10, .3, COL, 4.8)
        chip(p, q(62, -30), 8, .9, INK)
        shaving(p, q(-8, -72), 13, -1.2 if m > 0 else -1.9, 8, m, .9, 1.5, 4.6)
        split(p, q(0, -4), -2.6 if m > 0 else -.54, 26, 58, 11)
    else:
        chip(p, q(48, -76), 9, 2.2, WHT, 4.6)
        chip(p, q(-62, -52), 8, 1.2, COL, 4.4)
        chip(p, q(82, -24), 6, .4, INK)
    return p


def muzzle(f, v):
    """The launcher spits: the cap of the shot, square, and what is left of it."""
    p = Page(190, 170, 1700 + 20 * v + f, (60, 85), 60)
    x, y = p.c
    m = -1 if v else 1
    if f == 0:
        p.stroke([(x - 8, y), (x + 34, y - 3 * m), (x + 82, y)], 34, INK, press=[(0, .3), (.3, .9), (.55, .7), (1, .05)], rough=.12)
        p.stroke([(x + 2, y), (x + 26, y - 2 * m), (x + 50, y)], 15, WHT, .3, .6, .1)
        split(p, (x, y), -.8 * m, 14, 50, 15)
        split(p, (x, y), .66 * m, 14, 40, 13)
    elif f == 1:
        chip(p, (x + 34, y - 26 * m), 10, .7 * m, WHT, 4.8)
        chip(p, (x + 22, y + 24 * m), 8, 1.4, COL, 4.4)
        p.stroke([(x + 44, y), (x + 66, y - 1), (x + 90, y)], 9, INK, .4, .7, dry=.4)
    else:
        chip(p, (x + 44, y - 42 * m), 7, 1.6, WHT, 4.2)
        chip(p, (x + 26, y + 40 * m), 5, .3, INK)
    return p


def wreck(f, v):
    """A launcher goes to pieces, and they are its pieces: the hopper, a leg with its bolt, the barrel, boards, nails ·
    up and apart · they turn over · they come down · chips."""
    p = Page(480, 400, 1800 + f, (240, 250))
    x, y = p.c

    def q(a, b):
        return (x + a, y + b)

    def hopper(c, s, a, lw=6.5):
        o = [_rot((X * s, Y * s), a, c) for X, Y in ((-1, -.7), (1.0, -.76), (.42, .5), (.36, .86), (-.34, .84), (-.4, .46))]
        p.shape(o, WHT, lw)
        p.poly([_rot((X * s, Y * s), a, c) for X, Y in ((.3, -.7), (1.0, -.76), (.42, .5), (.2, .5))], COL)
        p.stroke([_rot((-1.06 * s, -.74 * s), a, c), _rot((0, -.68 * s), a, c), _rot((1.06 * s, -.8 * s), a, c)], s * .26, INK, .05, .05)

    def barrel(c, L, a, lw=6.5):
        o = [_rot((X * L, Y * L), a, c) for X, Y in ((-.5, -.17), (.42, -.19), (.42, -.27), (.58, -.26), (.57, .25), (.42, .27), (.42, .19), (-.5, .18))]
        p.shape(o, COL, lw)
        p.stroke([_rot((-.4 * L, -.06 * L), a, c), _rot((.0, -.08 * L), a, c), _rot((.34 * L, -.06 * L), a, c)], L * .1, WHT, .3, .4)
    if f == 0:
        hopper(q(0, -84), 36, .2)
        board(p, q(-34, -34), 92, 26, -1.2, 7, WHT, COL, .34, 1, 1, 1)
        board(p, q(36, -32), 92, 26, 1.1, 7, WHT, COL, .34, 1, 1, 1)
        for a, r1 in ((-.2, 104), (3.4, 96), (.6, 76)):
            split(p, q(0, -30), a, 50, r1, 18)
    elif f == 1:
        board(p, q(-108, -44), 118, 29, -2.5, 7, WHT, COL, .34, 1, 1, 2)
        board(p, q(98, -26), 128, 29, .34, 7, WHT, COL, .34, 1, 1, 2)
        board(p, q(-28, 14), 106, 26, -.08, 6.5, COL, INK, .34, 0, 1, 1)
        barrel(q(64, -110), 82, -.7)
        hopper(q(-46, -134), 40, -.5)
        nail(p, q(16, -170), 48, -1.3, 13, 5.4, 0, 2.6)
        nail(p, q(150, -92), 44, -.3, 13, 5.4, .4, 2.6)
        chip(p, q(-150, -112), 12, .4, WHT, 5)
    elif f == 2:
        board(p, q(-146, -60), 104, 27, -1.6, 6.5, WHT, COL, .34, 1, 1, 1)
        board(p, q(146, -30), 110, 27, 1.2, 6.5, WHT, COL, .34, 1, 1, 1)
        barrel(q(104, -138), 72, .5, 6)
        hopper(q(-70, -160), 34, -1.5, 6)
        nail(p, q(18, -196), 42, .2, 12, 5.2, 0, 2.6)
        chip(p, q(-24, 10), 12, 1.0, COL, 5)
        chip(p, q(38, 22), 9, .2, WHT, 5)
        chip(p, q(-90, 4), 8, .7, INK)
    elif f == 3:
        board(p, q(-168, -30), 66, 23, -.4, 6, WHT, COL, .34, 1, 1, 1)
        board(p, q(168, 0), 64, 22, 2.5, 6, COL, INK, .34, 0, 1, 0)
        hopper(q(-94, -96), 24, -2.6, 5.4)
        chip(p, q(120, -86), 14, 1.3, COL, 5.4)
        nail(p, q(24, -112), 34, 1.6, 11, 5, 0, 2.6)
        chip(p, q(-40, 20), 9, 2.0, WHT, 5)
    else:
        for c, r, a, fl in (((-170, 4), 11, .7, WHT), ((126, -24), 12, 1.9, COL), ((30, -36), 8, .3, INK), ((-84, -28), 10, 2.4, WHT)):
            chip(p, q(*c), r, a, fl, 5)
    return p


def ribbon(p, pts, w, lw=5.6, shade=((.0, .3),), twist=(.4,), fill=WHT):
    """A long shaving that is still on its way: one width, cut square at both ends, narrow where it turns over (twist);
    where it has its back to the light (shade = shares of its length) it is blue."""
    c = curve(pts, 150)
    L = float(np.hypot(*np.diff(c, axis=0).T).sum())
    k = max(1, round(150 * lw * .8 / L))
    q = [tuple(a) for a in c]
    u = np.linspace(0, 1, 31)
    m = 1 - sum(.62 * np.exp(-((u - t) / .055) ** 2) for t in twist)
    ink = [(float(a), float((w * b + 2 * lw) / (w + 2 * lw))) for a, b in zip(u, m)]
    inn = [(float(a), float(b)) for a, b in zip(u, m)]
    d = lw * .3
    p.stroke([(x + d, y + d * 1.5) for x, y in q], w + 2 * lw, INK, press=ink, rough=.02, n=150)
    p.stroke(q, w + 2 * lw, INK, press=ink, rough=.02, n=150)
    p.stroke(q[k:-k], w, fill, press=inn, rough=.03, n=150)
    for a, b in shade:
        i0, i1 = max(k, int(a * 150)), min(150 - k, int(b * 150))
        p.stroke(q[i0:i1:3], w * .62, COL, .25, .4, .08, n=70)


def plane(f, v):
    """The hammer grows as if it were carved out of the air: one long shaving runs off it, all the way round, and rolls
    up at its end · it tears in two · a last curl. The middle stays free: the hammer is there."""
    p = Page(420, 380, 1900 + f, (205, 190))
    x, y = p.c

    def q(*pts):
        return [(x + a, y + b) for a, b in pts]
    if f == 0:
        ribbon(p, q((-6, -84), (52, -70), (84, -18), (66, 44), (12, 74), (-40, 58), (-52, 18), (-26, -6), (0, 12)), 17, 5.6, ((.46, .96),), (.4,))
        chip(p, q((-62, -58))[0], 12, .5, COL, 5)
        chip(p, q((104, -66))[0], 9, 1.1, INK)
    elif f == 1:
        ribbon(p, q((-70, -132), (12, -146), (98, -104), (134, -14), (98, 82), (6, 124), (-92, 108), (-142, 46), (-120, -14), (-74, -10), (-72, 30), (-104, 36)), 22, 6, ((.27, .5), (.76, .95)), (.22, .56))
        chip(p, q((-128, -98))[0], 14, .4, COL, 5)
        chip(p, q((160, -96))[0], 12, 1.2, WHT, 5)
        chip(p, q((150, 92))[0], 10, .7, INK)
        chip(p, q((-52, 160))[0], 11, .2, WHT, 5)
    elif f == 2:
        ribbon(p, q((18, -168), (96, -146), (150, -82), (164, -6), (138, 34), (104, 14), (116, -16)), 20, 5.6, ((.52, .95),), (.42,))
        ribbon(p, q((52, 152), (-34, 160), (-118, 130), (-164, 68), (-150, 22), (-112, 34), (-122, 64)), 18, 5.4, ((.03, .26), (.66, .95)), (.34,))
        chip(p, q((-160, -110))[0], 13, .9, COL, 5)
        chip(p, q((-52, -152))[0], 9, .3, INK)
        chip(p, q((150, 118))[0], 12, .2, WHT, 5)
    else:
        shaving(p, q((158, -92))[0], 19, .6, 11, 1, 1.2, 1.5, 4.8)
        chip(p, q((-172, 96))[0], 11, .5, WHT, 4.6)
        chip(p, q((-150, -136))[0], 9, 1.2, COL, 4.6)
        chip(p, q((92, 162))[0], 8, .9, INK)
    return p


def deckrun(f, v):
    """The whole floor jumps, board after board, away from where the hammer came down: at the right end they stand on
    end, behind it they are falling back."""
    p = Page(440, 200, 2000 + f, (220, 130))
    y = 150

    def q(a, b):
        return (a, y + b)
    if f == 0:
        board(p, q(70, -2), 108, 25, -.04, 6.5, WHT, COL, .4, 1, 1, 2)
        board(p, q(170, -18), 112, 27, -.3, 6.5, WHT, COL, .4, 0, 1, 2)
        board(p, q(262, -44), 116, 29, -.78, 7, COL, INK, .36, 1, 1, 1)
        board(p, q(338, -66), 126, 30, -1.2, 7, WHT, COL, .36, 1, 1, 2)
        board(p, q(394, -14), 76, 26, -.2, 6.5, WHT, COL, .4, 0, 1, 1)
        nail(p, q(300, -120), 44, -1.2, 13, 5.4, 0, 2.6)
        chip(p, q(222, -88), 11, .6, WHT, 5)
    elif f == 1:
        board(p, q(166, 0), 102, 25, .05, 6.5, WHT, COL, .4, 1, 1, 2)
        board(p, q(262, -26), 108, 27, -.42, 6.5, WHT, COL, .4, 0, 1, 1)
        board(p, q(338, -72), 112, 28, -1.0, 7, WHT, COL, .36, 1, 1, 2)
        board(p, q(402, -40), 88, 26, -1.5, 6.5, COL, INK, .36, 0, 1, 1)
        nail(p, q(282, -126), 40, .2, 12, 5.2, .5, 2.6)
        chip(p, q(200, -74), 10, 1.4, COL, 5)
        chip(p, q(120, -32), 8, .5, INK)
    elif f == 2:
        board(p, q(276, 0), 88, 24, .04, 6, WHT, COL, .4, 1, 1, 1)
        board(p, q(360, -44), 88, 25, -.5, 6, WHT, COL, .4, 0, 1, 1)
        chip(p, q(404, -92), 13, .9, COL, 5.4)
        chip(p, q(310, -94), 11, 2.0, WHT, 5)
        chip(p, q(196, -24), 9, .6, WHT, 5)
        chip(p, q(140, -8), 7, .2, INK)
    else:
        for c, r, a, fl in (((398, -14), 12, .7, WHT), ((334, -40), 10, 1.9, COL), ((262, -10), 8, .3, INK)):
            chip(p, q(*c), r, a, fl, 5)
    return p


def blow(f, v):
    """A breath: two long lines of it, and the sawdust it takes along: crumbs, and one small curl."""
    p = Page(340, 230, 2100 + f, (90, 112))
    x, y = p.c
    if f == 0:
        p.stroke([(x - 30, y - 6), (x + 14, y - 14), (x + 66, y - 12)], 13, INK, .5, .5, .1)
        p.stroke([(x - 22, y + 14), (x + 12, y + 17), (x + 46, y + 26)], 9, INK, .5, .5, .1)
        for a, b, r, fl in ((26, -34, 9, COL), (58, 8, 11, WHT), (32, 40, 7, INK)):
            chip(p, (x + a, y + b), r, .4 + a, fl, 5.5)
    elif f == 1:
        p.stroke([(x + 26, y - 16), (x + 74, y - 22), (x + 128, y - 12)], 13, INK, .5, .5, .1)
        p.stroke([(x + 24, y + 24), (x + 62, y + 34), (x + 96, y + 32)], 8, INK, .5, .5, .1)
        shaving(p, (x + 104, y + 24), 17, .5, 10, 1, 1.0, 1.3, 5.5)
        for a, b, r, fl in ((70, -52, 9, COL), (138, -40, 10, WHT), (62, 62, 8, WHT), (146, 8, 7, INK)):
            chip(p, (x + a, y + b), r, .4 + a, fl, 5.5)
    else:
        shaving(p, (x + 164, y + 36), 12, 1.6, 8, 1, .9, 1.3, 5)
        for a, b, r, fl in ((116, -56, 7, COL), (186, -34, 8, WHT), (96, 72, 7, WHT), (196, 4, 6, INK)):
            chip(p, (x + a, y + b), r, 1.0 + a, fl, 5)
    return p


BOOK = {
    "hit": (_kept(.64, hit), 5, 2, False),
    "start": (_kept(.6, start), 3, 2, False),
    "stop": (_kept(.6, stop), 3, 2, False),
    "miss": (_kept(.6, miss), 3, 1, False),
    "down": (_kept(.8, down), 3, 1, True),
    "side": (_kept(.8, side), 3, 1, True),
    "deck": (_kept(.58, deck), 5, 2, False),
    "frame": (_kept(.62, frame), 5, 1, False),
    "tap": (_kept(.6, tap), 3, 2, False),
    "muzzle": (_kept(.5, muzzle), 3, 2, False),
    "wreck": (_kept(.6, wreck), 5, 1, False),
    "plane": (_kept(.6, plane), 4, 1, False),
    "blow": (_kept(.5, blow), 3, 1, False),
    "deckrun": (_kept(.7, deckrun), 4, 1, True),
}
