"""집행자: a log splits. The head comes down across the way of the blow, wide and black, and splinters jump out of the split."""
from brush import *

TINT = (58, 47, 107)
STRIP_L, STRIP_H = 384, 96


def small(p, q):
    """Kept at q of its size: a drawing that is never seen large needs no more."""
    d = p.done
    p.c = (p.c[0] * q, p.c[1] * q)
    p.r *= q
    p.done = lambda k=1.0: d(k * q)
    return p


def sliver(p, q, t, l, w, fill, lw=4.4):
    """A torn splinter of wood: long, one end snapped off in teeth, the other run out to a point."""
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    R = p.rng.uniform
    P = [(-.5, -.5), (-.1, -.62), (.3, -.34), (.62, -.06 + R(-.2, .2)), (.24, .3), (-.12, .42), (-.44, .5), (-.3, .2), (-.62, .12), (-.36, -.12), (-.7, -.3)]
    p.poly_ink([(q[0] + d[0] * l * a + n[0] * w * b, q[1] + d[1] * l * a + n[1] * w * b) for a, b in P], fill, lw)


def billet(p, o, ang, side, l, w, lw=6.0, bark=COL, grain=True):
    """One half of a log that has just been split, lying along `ang` from its narrow end o: bark on its outer side, white
    torn wood on the inner one, its far end pulled out in splinters. side = -1 the upper half, 1 the lower one."""
    R = p.rng.uniform
    d = (math.cos(ang), math.sin(ang))
    n = (-d[1] * side, d[0] * side)

    def at(u, z):
        return (o[0] + d[0] * l * u + n[0] * w * z, o[1] + d[1] * l * u + n[1] * w * z)
    # the tear runs with the grain: long and straight, then a deep step, one long splinter that stands out
    tear = [(-.02, .1), (.16, .02), (.2, .24), (.44, .12), (.5, -.2 + R(-.08, .08)), (.56, .2), (.8, .06), (.84, .22)]
    end = [(1.0 + R(.0, .08), .04), (.9, .3), (1.05 + R(.0, .1), .46), (.92, .6), (.98 + R(-.03, .06), .84)]
    out = [(.8, 1.0), (.45, 1.04), (.16, .84), (-.03, .5)]
    p.poly_ink([at(*k) for k in tear + end + out], WHT, lw)
    p.poly([at(.02, .46), at(.2, .66 + R(-.04, .04)), at(.42, .72), at(.6, .62), at(.9, .74), at(.97, .84)] + [at(*k) for k in out], bark)
    if grain:
        p.stroke([at(.1, .34), at(.34, .4)], lw * .8, INK, .4, .6, .12, n=24)
        p.stroke([at(.62, .34), at(.86, .42)], lw * .7, INK, .5, .5, .12, n=24)


def hit(f, v):
    """a log splits (the blow goes along +x): the wedge of the head is in · the wood opens before it, a long half and a
    short one, whoever is hit stands in the gap · wider, chips to both sides · the halves tumble · splinters"""
    p = Page(400, 420, 40 * v + f, (160, 210))
    x, y = p.c
    m = -1 if v else 1
    R = p.rng.uniform
    if f == 0:
        p.stroke([(x - 104, y + 4 * m), (x - 20, y), (x + 78, y - 3 * m)], 96, INK, press=[(0, .7), (.12, 1), (.45, .7), (.8, .3), (1, .04)], rough=.07)
        p.stroke([(x - 88, y + 4 * m), (x - 20, y), (x + 40, y - 2 * m)], 56, WHT, press=[(0, .6), (.14, 1), (.5, .7), (.85, .25), (1, .03)], rough=.08)
        for a, r0, r1, w in ((-1.15, 58, 104, 21), (1.3, 56, 88, 15)):
            p.dash(a * m, r0, r1, w, INK, head=.1, tail=.88)
    elif f in (1, 2):
        g = f - 1
        t = .24 + .2 * g
        billet(p, (x - 78 + 4 * g, y - (15 + 9 * g) * m), -t * m, -m, 214, 58 - 5 * g, 7, COL)
        billet(p, (x - 60 + 4 * g, y + (17 + 10 * g) * m), (t + .1) * m, m, 158, 52 - 5 * g, 7, INK)
        #     what the wedge throws out to both sides, never two alike
        for i, (a, r, l, w, c) in enumerate(((-1.62, 138, 46, 16, WHT), (1.2, 142, 36, 13, COL), (-2.25, 130, 28, 11, INK), (2.4, 116, 24, 10, WHT))):
            if g or i < 3:
                sliver(p, polar((x, y), a * m, r + 22 * g), a * m + R(-.35, .35) + .5 * g, l, w, c, 4.6)
        p.dash(.02 * m, 86 + 26 * g, 160 + 24 * g, 17 - 6 * g, INK, head=.12, tail=.85, dry=.3 + .5 * g)
    elif f == 3:
        billet(p, (x + 40, y - 78 * m), -.85 * m, -m, 108, 40, 6, COL)
        billet(p, (x + 64, y + 62 * m), 1.05 * m, m, 84, 36, 6, INK, False)
        for a, r, l, w, c in ((-.2, 160, 44, 15, WHT), (.3, 186, 30, 11, INK), (-1.9, 142, 40, 14, COL), (2.0, 132, 32, 12, WHT), (2.9, 118, 22, 9, INK)):
            sliver(p, polar((x, y), a * m, r), a * m + R(-1, 1), l, w, c, 4.4)
    else:
        for a, r, l, w, c in ((-.98, 172, 44, 15, COL), (.9, 158, 34, 13, WHT), (-.18, 200, 26, 9, WHT), (-1.95, 162, 24, 9, INK), (2.1, 150, 20, 8, WHT)):
            sliver(p, polar((x, y), a * m, r), a * m + R(-1.3, 1.3), l, w, c, 3.8)
    return p


def heap(p, blobs, lw=6.0, curls=()):
    """Dust that rolls: one pull of a wide brush over every lump, thick where it sets off from the floor, torn where it
    runs out; the paper is the dust. Never a closed bubble."""
    for x, y, r in blobs:
        k = p.rng.uniform(.9, 1.1)
        way = [(x - r * 1.05, y + r * .62), (x - r * .86 * k, y - r * .3), (x - r * .1, y - r * .86 * k), (x + r * .78, y - r * .46), (x + r * 1.12, y + r * .3)]
        p.poly([tuple(q) for q in curve(way, 24)] + [(x + r * .8, y + r * .62)], WHT)
        p.stroke(way, lw * 2.3, INK, press=[(0, .25), (.14, .9), (.42, 1), (.72, .6), (1, .1)], rough=.16, dry=.6, tines=2, tail=.5, n=50)
    for i, a0, a1 in curls:
        x, y, r = blobs[i]
        p.stroke([(x - r * .4, y + r * .3), (x - r * .1, y - r * .22), (x + r * .42, y - r * .1)], lw * 1.1, INK, .3, .6, .12, dry=.5, n=30)


# --- the blade's way ------------------------------------------------------------------------------------------

def swing(f, v):
    """The way of a heavy head: a slab as broad as the blade, blunt in front, torn behind · it splits along the grain
    into three boards · the boards break · the last splinters. Its outer edge (up) stays clean."""
    p = Page(STRIP_L, STRIP_H, 1300 + 100 * v + f)
    L, m = STRIP_L, STRIP_H / 2
    R = p.rng.uniform
    if f == 0:
        # blunt: the head of the axe is as wide as its way
        pr = [(0, .04), (.1, .22), (.34, .6), (.62, .9), (.86, 1), (.95, .88), (1, .3)]
        k = v % 2
        p.stroke([(6, m + 6), (L * .5, m), (L * .93, m)], 86, INK, press=pr, rough=.07, one=.75, dry=0)
        # the front of it is broken: boards of different length stick out
        for y, x1, w in (((-27, .985, 24), (-3, .955, 26), (22, .99, 21)), ((-24, .955, 28), (4, .99, 24), (27, .945, 18)))[k]:
            p.stroke([(L * .74, m + y), (L * .86, m + y - 1), (L * x1, m + y + 2)], w, INK, press=[(0, .6), (.5, 1), (.86, .86), (1, .2)], rough=.1)
        p.stroke([(L * .22, m - 4), (L * .6, m - 6 + 5 * k), (L * .93, m - 5 + 5 * k)], 50, COL, press=pr, rough=.1, one=.5)
        p.stroke([(L * .46, m - 13), (L * .72, m - 15), (L * .9, m - 13)], 13, WHT, .6, .2, .12)
        for y, x0, x1, w in ((22, .02, .3, 8), (30, .12, .44, 6), (-2, .0, .2, 6)):
            p.stroke([(L * x0, m + y), (L * x1, m + y - 5)], w, INK, .8, .2, .1)
    elif f == 1:
        for y0, y1, x0, x1, w, c in ((-24, -27, .16, .985, 27, INK), (4, 1, .3, .95, 25, COL), (31, 27, .08, .9, 17, INK)):
            q = [(L * x0, m + y0 + R(-3, 3)), (L * (x0 + x1) / 2, m + (y0 + y1) / 2 - 2), (L * x1, m + y1)]
            p.stroke(q, w, c, press=[(0, .05), (.2, .4), (.6, .9), (.93, 1), (1, .55)], rough=.12, dry=.2, line=INK if c == COL else None, lw=5)
        for i in range(5):
            x0 = R(.2, .6)
            p.stroke([(L * x0, m - 24 + R(-7, 7)), (L * (x0 + R(.14, .3)), m - 25 + R(-6, 6))], R(2.4, 5), OFF, .4, .5, n=40)
    elif f == 2:
        for i, (x, y, l, w, c) in enumerate(((.8, -28, 104, 22, INK), (.5, -23, 70, 13, INK), (.7, 3, 84, 25, COL), (.4, 13, 54, 13, WHT), (.6, 32, 58, 13, INK), (.88, 22, 44, 14, WHT))):
            sliver(p, (L * x, m + y), R(-.1, .1), l, w, c, 4.6)
    else:
        for x, y, l, w, c in ((.88, -27, 46, 13, INK), (.66, -8, 38, 13, COL), (.8, 22, 30, 10, WHT)):
            sliver(p, (L * x, m + y), R(-.3, .3), l, w, c, 4)
    return p


# --- the floor ----------------------------------------------------------------------------------------------------

def _slab(p, a, r0, r1, half, lift, lw=5.5, fill=WHT, side=INK):
    """A plate of the floor that has come loose, seen from above: it tips up towards the middle, its broken edge black."""
    R = p.rng.uniform
    c = p.c
    q = [polar(c, a - half * R(.7, 1.0), r0 * R(.94, 1.1)), polar(c, a + half * R(.5, 1.0), r0 * R(.9, 1.12)), polar(c, a + half * R(.8, 1.1), r1 * R(.84, .97)),
         polar(c, a + half * R(-.1, .3), r1 * R(1.0, 1.08)), polar(c, a - half * R(.7, 1.05), r1 * R(.84, 1.0))]
    n = (math.cos(a) * lift, math.sin(a) * lift)
    under = [(x - n[0], y - n[1]) for x, y in q]
    p.poly_ink(under, side, lw)
    p.poly_ink(q, fill, lw)
    # a scratch along the grain
    m0, m1 = polar(c, a - half * .2, r0 * .6 + r1 * .4), polar(c, a + half * .12, r0 * .2 + r1 * .8)
    p.stroke([m0, m1], lw * .9, INK, .3, .6, n=24)


def _board(p, c, a, l, w, lift, t, fill, lw=5.5, ends=(0, 0)):
    """A floor board broken out of its place: long, one end snapped in teeth, tipped up so that its edge shows black.
    a = where it lies from the middle, t = the way it runs."""
    R = p.rng.uniform
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    P = [(-.5, -.5), (.34, -.5 + R(-.06, .06)), (.44, -.2), (.33, -.05), (.52, .16), (.38, .5), (-.46, .46 + R(-.06, .06)), (-.54, .12), (-.42, -.04)]
    q = [(c[0] + d[0] * l * u + n[0] * w * z, c[1] + d[1] * l * u + n[1] * w * z) for u, z in P]
    p.poly_ink([(x, y + lift) for x, y in q], INK, lw)
    p.poly_ink(q, fill, lw)
    p.stroke([(c[0] - d[0] * l * .3, c[1] - d[1] * l * .3 - 1), (c[0] + d[0] * l * .16, c[1] + d[1] * l * .16 + 1)], lw * .8, INK, .3, .6, n=24)


def slam(f, v):
    """The floor under the axe (the blow came along +x): a cleft bites open · the boards on both sides of it jump up,
    a long one ahead, next to nothing behind him · they are thrown · rubble · crumbs."""
    p = Page(440, 420, 2000 + 100 * v + f, (190, 210), 140)
    x, y = p.c
    R = p.rng.uniform
    m = -1 if v else 1

    def cleft(k, w):
        p.stroke([(x - 74 * k, y + 10 * m), (x - 24, y - 8 * m), (x + 24, y + 10 * m), (x + 118 * k, y - 10 * m)], w, INK, .3, .5, .22)
        p.stroke([(x + 4, y), (x + 40, y - 38 * m), (x + 92 * k, y - 60 * m)], w * .55, INK, .1, .85, .22)
        p.stroke([(x - 14, y), (x + 4, y + 40 * m), (x + 40 * k, y + 78 * m)], w * .6, INK, .1, .85, .22)
        p.stroke([(x - 20, y), (x - 50, y - 40 * m)], w * .4, INK, .1, .85, .22)
    #    where (x, y)   length width lift  the way it runs   fill
    B = ((92, -34, 118, 40, 17, -.24, WHT), (74, 40, 92, 36, 15, .42, COL), (-2, 66, 70, 30, 13, 1.02, WHT), (4, -74, 82, 28, 12, -1.0, WHT), (-74, 26, 46, 22, 8, 2.7, COL), (142, 6, 44, 24, 11, .1, WHT))
    if f == 0:
        cleft(1.0, 34)
        # the first two boards already jump
        _board(p, (x + 84, y - 30 * m), 0, 96, 32, 9, -.24 * m, WHT)
        _board(p, (x + 62, y + 38 * m), 0, 66, 27, 7, .42 * m, COL)
        for a, r0, r1, w in ((.06, 120, 162, 16), (1.25, 62, 104, 16), (-1.2, 66, 100, 13)):
            p.dash(a * m, r0, r1, w, INK, head=.1, tail=.9)
    elif f == 1:
        cleft(1.0, 28)
        for u, z, l, w, h, t, c in B[:5]:
            _board(p, (x + u, y + z * m), 0, l, w, h, t * m, c)
    elif f == 2:
        cleft(.7, 15)
        for i, (u, z, l, w, h, t, c) in enumerate(B):
            k = 1.3 if u > 60 else 1.36
            _board(p, (x + u * k, y + z * k * m - 6), 0, l * .8, w * .9, h * 1.35, (t + (.5 if i % 2 else -.42)) * m, c)
        for a, r0, r1 in ((.14, 92, 126), (-1.0, 120, 146), (1.0, 118, 150)):
            p.dash(a * m, r0, r1, 11, INK, tail=.85)
    elif f == 3:
        for i, (a, r, l, w) in enumerate(((-.36, 172, 52, 22), (.34, 164, 40, 24), (-.92, 150, 34, 16), (1.02, 150, 38, 17), (-1.6, 138, 22, 14), (1.75, 126, 20, 12), (2.8, 112, 18, 11), (.02, 122, 20, 14))):
            _board(p, polar((x, y), a * m, r), 0, l, w, 9, a * m + R(-1.2, 1.2), COL if i % 3 == 1 else WHT, 4.8)
        p.stroke([(x - 30, y), (x + 24, y + 5), (x + 74, y - 6)], 11, INK, .4, .6, .2, dry=.8)
    else:
        for i, (a, r, s) in enumerate(((-.42, 190, 10), (.3, 184, 13), (-.98, 168, 11), (1.1, 166, 8), (-1.7, 150, 8), (2.5, 130, 6))):
            q = polar((x, y), a * m, r)
            g = [polar(q, a + j * TAU / 4 + R(-.5, .5), s * R(.6, 1.2)) for j in range(4)]
            p.poly_ink(g, WHT if i % 2 else INK, 3.6)
    return p


def heave(f, v):
    """What the blow throws up, seen from the side (the floor is the middle of the page): it squirts out under the
    blade · a big roll of it ahead, a small one behind · they roll over and tear · rags."""
    p = Page(420, 250, 2600 + 100 * v + f, (180, 196), 120)
    x, y = p.c
    R = p.rng.uniform

    def bit(q, s, c):
        g = [polar(q, j * TAU / 4 + R(-.5, .5), s * R(.6, 1.25)) for j in range(4)]
        p.poly_ink(g, c, 4.2)
    if f == 0:
        for a, r0, r1, w in ((-.2, 22, 156, 34), (-.66, 20, 122, 22), (-1.2, 20, 74, 12), (3.38, 22, 112, 24), (3.9, 20, 72, 13)):
            p.dash(a, r0, r1, w, INK, head=.12, tail=.88)
        p.dash(-.2, 40, 132, 19, WHT, head=.25, tail=.75)
        p.dash(3.38, 38, 96, 12, WHT, head=.25, tail=.75)
        p.dash(-.66, 40, 100, 10, COL, head=.25, tail=.75)
    elif f == 1:
        # earth and splinters stand up like a fountain that leans ahead: heavy near the blade, no two alike
        for a, r0, r1, w, c in ((-.3, 58, 196, 40, INK), (-.62, 48, 176, 27, INK), (-1.0, 40, 138, 33, INK), (-1.5, 34, 92, 17, INK), (3.32, 46, 140, 29, INK), (3.84, 40, 104, 19, INK)):
            p.dash(a, r0, r1, w, c, head=.3, tail=.7, dry=.5, bend=.09 if a > -1.6 and a < 1 else -.09)
        for a, r0, r1, w in ((-.31, 84, 160, 20), (-1.0, 58, 108, 15), (3.33, 62, 112, 13)):
            p.dash(a, r0, r1, w, WHT, head=.3, tail=.7, dry=.3, bend=.09 if a < 1 else -.09)
        p.dash(-.63, 68, 138, 12, COL, head=.3, tail=.7, bend=.09)
        sliver(p, (x + 84, y - 132), -1.0, 46, 17, WHT, 4.6)
        bit((x + 26, y - 120), 14, COL)
        bit((x - 62, y - 92), 9, INK)
    elif f == 2:
        # it hangs, dry, and the clods come down first
        for a, r0, r1, w in ((-.34, 132, 212, 25), (-.7, 122, 186, 17), (-1.12, 100, 146, 19), (3.36, 98, 154, 18), (3.9, 84, 116, 11)):
            p.dash(a, r0, r1, w, INK, head=.4, tail=.6, dry=1, bend=.14 if a < 1 else -.14)
        sliver(p, (x + 118, y - 126), .2, 40, 15, WHT, 4.4)
        sliver(p, (x - 84, y - 76), 2.2, 28, 11, COL, 4.2)
        bit((x + 52, y - 148), 12, COL)
        bit((x + 150, y - 34), 11, INK)
        bit((x - 40, y - 112), 7, INK)
    else:
        for a, r0, r1, w in ((-.3, 196, 232, 11), (-.8, 172, 200, 8), (3.4, 150, 176, 8)):
            p.dash(a, r0, r1, w, INK, head=.4, tail=.6, dry=1, bend=.14 if a < 1 else -.14)
        sliver(p, (x + 142, y - 92), 1.1, 28, 11, WHT, 4)
        bit((x + 70, y - 92), 9, COL)
        bit((x + 166, y - 12), 8, INK)
        bit((x - 100, y - 20), 7, INK)
    return p


# --- 처형, the awakening ----------------------------------------------------------------------------------------------

def execute(f, v):
    """The last blow, straight down through the body: the wedge · the split runs all the way and both halves start to
    lean · they fall apart, each with its torn edge · splinters."""
    p = Page(300, 400, 3000 + 100 * v + f, (150, 200), 130)
    x, y = p.c
    m = -1 if v else 1
    R = p.rng.uniform
    if f == 0:
        p.stroke([(x + 22 * m, y - 178), (x + 8 * m, y - 40), (x - 10 * m, y + 150)], 104, INK, press=[(0, .7), (.12, 1), (.5, .72), (.82, .34), (1, .04)], rough=.05)
        p.stroke([(x + 20 * m, y - 160), (x + 7 * m, y - 40), (x - 6 * m, y + 104)], 58, WHT, press=[(0, .5), (.14, 1), (.55, .7), (.85, .3), (1, .03)], rough=.06)
        p.stroke([(x + 21 * m, y - 150), (x + 11 * m, y - 60), (x + 4 * m, y + 26)], 17, COL, .2, .8)
    elif f in (1, 2):
        g = f - 1
        # the tear follows the grain: long straight runs, two or three deep steps, one splinter that stands out
        tear = ((-1, 7), (-.56, 1), (-.52, 17), (-.06, 10), (.02, -13), (.13, 15), (.6, 7), (.64, 19), (1, 14))
        for side in (-1, 1):
            big = side == m
            tall = 156 if big else 128
            o = (11 + 27 * g) * side
            t = (.05 + .17 * g) * side
            dy = 0 if big else 14 + 16 * g
            ct, st = math.cos(t), math.sin(t)

            def at(u, z):
                a, b = o + side * z, u * tall
                return (x + a * ct - b * st, y + dy + a * st + b * ct)
            P = [at(u, z if big else 15 - z * .8) for u, z in tear]
            k = 1 - .16 * g
            out = [at(.9, 40 * k), at(.3, 53 * k), at(-.34, 50 * k), at(-.86, 34 * k), at(-1.06, 20)]
            p.poly_ink(P + out, WHT, 7)
            p.poly([at(-.98, 24), at(-.4, 27), at(.2, 24 + 4 * g), at(.7, 28), at(.96, 26)] + out[:4], COL if big else INK)
            if big:
                p.stroke([at(-.5, 38 * k), at(-.05, 40 * k)], 5.5, INK, .5, .5, .1)
        for a, r0, r1, w in ((-.5, 84, 128, 17), (3.5, 80, 116, 13), (2.62, 86, 104, 10)):
            p.dash(a if m > 0 else math.pi - a, r0 + 12 * g, r1 + 12 * g, w - 3 * g, INK, tail=.85, dry=.4 * g)
    else:
        for i, (a, r, l) in enumerate(((-1.15, 128, 46), (-.3, 104, 30), (.62, 112, 40), (-2.1, 126, 38), (2.75, 104, 34), (3.5, 116, 24))):
            sliver(p, polar((x, y), a, r), a + R(-.6, .6), l, l * .32 + 3, (COL, WHT, INK)[i % 3], 4.4)
    return p


def wake(f, v):
    """The second blade breaks out of the wood: a knot bulges and cracks · it bursts up and out, boards of every length
    on top of each other, a stump stays below · they are thrown · splinters turn over · the last."""
    p = Page(420, 380, 3400 + 100 * v + f, (206, 270), 140)
    c = p.c
    R = p.rng.uniform
    #     the way, how far, length, width, fill: from the back to the front one
    B = ((-2.72, 112, 96, 30, INK), (-.36, 118, 104, 34, WHT), (-2.12, 150, 150, 44, COL), (-1.86, 128, 88, 22, WHT), (-.86, 142, 132, 36, INK), (-1.32, 168, 188, 52, WHT))
    if f == 0:
        p.stroke([(c[0] - 62, c[1] + 26), (c[0] - 34, c[1] - 42), (c[0] + 28, c[1] - 52), (c[0] + 60, c[1] + 22)], 46, INK, .3, .3, .2)
        for a, r, w in ((-1.36, 142, 40), (-2.2, 104, 28), (-.7, 96, 24), (.12, 84, 17), (3.0, 88, 18)):
            p.dash(a, 26, r, w, INK, head=.05, tail=.95)
        p.stroke([(c[0] - 6, c[1] + 6), (c[0] + 7, c[1] - 30), (c[0] - 3, c[1] - 84)], 15, WHT, .3, .7, .2)
    elif f in (1, 2):
        g = f - 1
        #     boards out of the split trunk, their broken ends up: long ones and stumps, one over the other
        for a, r0, l, w, col, side in ((-2.5, 30, 104, 40, INK, -1), (-.3, 44, 104, 40, COL, 1), (-.74, 34, 164, 50, INK, 1), (-1.84, 26, 140, 54, COL, -1), (-1.3, 22, 224, 64, COL, 1)):
            a += (.13 if a > -1.5 else -.15) * g
            billet(p, polar(c, a, r0 + 30 * g), a, side, l * (1 - .14 * g), w * (1 - .1 * g), 6.4, col, l > 130)
        # the trunk it came out of: a low black tear across the foot of them
        p.stroke([(c[0] - 92 + 24 * g, c[1] + 20), (c[0] - 20, c[1] + 6), (c[0] + 46, c[1] + 14), (c[0] + 104 - 26 * g, c[1] + 4)], 38 - 18 * g, INK, .3, .5, .2, dry=.4 + .5 * g, tines=3)
        if not g:
            p.stroke([(c[0] - 34, c[1] + 12), (c[0] + 22, c[1] + 8)], 8, COL, .4, .5, .2)
        if g:
            for a, r0, r1 in ((-1.62, 66, 104), (-.5, 60, 92), (-2.5, 60, 88)):
                p.dash(a, r0, r1, 13, INK, tail=.85, dry=.5)
    elif f == 3:
        for i, (a, r, l, w, col) in enumerate(B):
            sliver(p, polar(c, a + R(-.1, .1), r * 1.34 if r < 160 else r * 1.24), a + R(-1.2, 1.2), l * .36, w * .5, col, 4.8)
    else:
        for i, (a, r, l, w, col) in enumerate(B[1:5]):
            sliver(p, polar(c, a + R(-.12, .12), r * 1.4), a + R(-1.4, 1.4), l * .2, w * .34, (INK, WHT)[i % 2], 3.6)
    return p


def chunk(f, v):
    """One piece of what he broke, flying: a wedge of floor · a splinter · a plate on its edge · a stump."""
    p = Page(136, 130, 3800 + f, None, 40)
    c = p.c
    if f == 0:
        g = [(-37, 4), (-24, -17), (-3, -11), (9, -21), (36, -15), (25, -2), (33, 9), (4, 17), (-9, 9), (-26, 15)]
        p.poly_ink([(c[0] + a, c[1] + b + 9) for a, b in g], INK, 5)
        p.poly_ink([(c[0] + a, c[1] + b) for a, b in g], WHT, 5)
        p.stroke([(c[0] - 14, c[1] - 6), (c[0] + 16, c[1] + 2)], 5, INK, .3, .6, n=24)
    elif f == 1:
        sliver(p, c, .3, 76, 26, COL, 5)
    elif f == 2:
        g = [(-36, -4), (-18, -14), (30, -10), (37, 2), (10, 12), (-28, 9)]
        p.poly_ink([(c[0] + a, c[1] + b + 7) for a, b in g], INK, 5)
        p.poly_ink([(c[0] + a, c[1] + b) for a, b in g], COL, 5)
    else:
        sliver(p, c, -.5, 58, 36, WHT, 5)
    return p


# --- his feet, a miss, his breath -----------------------------------------------------------------------------------------

def start(f, v):
    """He leans into it and the heel tears a piece out of the floor: a short deep gouge, the chunk behind it · it turns
    over · it lies there."""
    p = Page(240, 150, 4000 + 100 * v + f, (176, 102), 50)
    x, y = p.c
    R = p.rng.uniform

    def rock(q, s, a, fill):
        g = [(q[0] + s * k * 1.2 * math.cos(a + t), q[1] + s * k * .86 * math.sin(a + t)) for t, k in ((0, 1.15), (.9 + R(-.2, .2), .8), (2.3, 1.05), (3.3 + R(-.2, .2), .66), (4.5, .95))]
        p.poly_ink([(b, c + s * .36) for b, c in g], INK, 4)
        p.poly_ink(g, fill, 4)
    if f == 0:
        p.stroke([(x + 8, y + 5), (x - 18, y + 9), (x - 58, y + 3)], 25, INK, .12, .6, .2)
        rock((x - 60, y - 20), 17, .3, WHT)
        p.dash(math.pi + .8, 30, 62, 11, INK, tail=.85)
        p.dash(math.pi + .12, 70, 108, 12, INK, tail=.85)
    elif f == 1:
        p.stroke([(x - 6, y + 7), (x - 48, y + 5)], 13, INK, .2, .7, .2, dry=.7)
        rock((x - 100, y - 32), 15, 1.4, WHT)
        rock((x - 66, y - 44), 8, .2, COL)
        heap(p, ((x - 36, y - 11, 16), (x - 14, y - 4, 10)), 4.6)
    else:
        rock((x - 128, y - 4), 12, 2.3, WHT)
        rock((x - 98, y - 4), 6, .4, INK)
        p.stroke([(x - 78, y - 1), (x - 58, y - 9), (x - 34, y - 2)], 8, INK, .3, .7, .16, dry=.8, tines=2)
    return p


def stop(f, v):
    """Two heels ploughed into the floor (still pushed to +x): two broad furrows that end in a heap, and the floor
    breaks up in front · the heap tips over · rubble."""
    p = Page(300, 176, 4200 + 100 * v + f, (138, 120), 50)
    x, y = p.c
    R = p.rng.uniform

    def rock(q, s, a, fill):
        g = [(q[0] + s * k * 1.2 * math.cos(a + t), q[1] + s * k * .86 * math.sin(a + t)) for t, k in ((0, 1.15), (.9 + R(-.2, .2), .8), (2.3, 1.05), (3.3 + R(-.2, .2), .66), (4.5, .95))]
        p.poly_ink([(b, c + s * .36) for b, c in g], INK, 4.2)
        p.poly_ink(g, fill, 4.2)
    if f == 0:
        p.stroke([(x - 126, y), (x - 50, y + 3), (x + 18, y)], 25, INK, .8, .06, .16, dry=.3)
        p.stroke([(x - 84, y + 25), (x - 24, y + 28), (x + 34, y + 23)], 20, INK, .8, .06, .16, dry=.3)
        p.stroke([(x - 70, y + 1), (x - 4, y + 1)], 6, WHT, .5, .3, .2)
        rock((x + 38, y - 10), 21, .2, WHT)
        rock((x + 60, y + 16), 15, .8, COL)
        p.dash(-.62, 46, 92, 15, INK, tail=.85)
        p.dash(-.16, 66, 118, 14, INK, tail=.85)
    elif f == 1:
        p.stroke([(x - 88, y + 2), (x + 8, y + 2)], 13, INK, .7, .1, .2, dry=.7)
        p.stroke([(x - 50, y + 26), (x + 22, y + 25)], 10, INK, .7, .1, .2, dry=.7)
        heap(p, ((x + 30, y - 17, 25), (x + 2, y - 6, 14)), 5)
        rock((x + 74, y - 40), 17, 1.2, WHT)
        rock((x + 98, y - 4), 14, .3, COL)
        rock((x + 108, y - 50), 7, .3, INK)
    else:
        p.stroke([(x - 48, y + 2), (x - 2, y + 2)], 6, INK, .7, .1, .2, dry=.8)
        rock((x + 112, y - 8), 12, 2.2, WHT)
        rock((x + 134, y + 10), 9, .3, COL)
        p.stroke([(x + 40, y - 2), (x + 66, y - 13), (x + 96, y - 3)], 9, INK, .3, .7, .16, dry=.8, tines=2)
    return p


def miss(f, v):
    """Something went past his hood by a hair: one broad torn stroke over him, and what it shaved off."""
    p = Page(320, 270, 4400 + 100 * v + f, None, 80)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 124, y - 52), (x - 10, y - 76), (x + 116, y - 58)], 30, INK, .75, .15, .12, dry=.5, tines=3)
        p.stroke([(x - 70, y - 60), (x + 20, y - 76), (x + 96, y - 62)], 10, COL, .6, .3, .1)
        sliver(p, (x + 60, y + 78), .15, 58, 17, INK, 4)
    elif f == 1:
        p.stroke([(x - 6, y - 78), (x + 84, y - 68)], 13, INK, .7, .2, .16, dry=.9)
        sliver(p, (x + 110, y - 80), -.3, 46, 15, WHT, 4.4)
        sliver(p, (x + 96, y + 84), .5, 34, 12, COL, 4)
    else:
        sliver(p, (x + 128, y - 86), .5, 26, 10, WHT, 3.8)
        sliver(p, (x + 116, y + 92), 1.1, 18, 8, INK, 3)
    return p


def breath(f, v):
    """The breath out of the hood, one puff of it: just out · fat · torn."""
    p = Page(120, 110, 4600 + f, None, 40)
    c = p.c
    if f == 0:
        heap(p, ((c[0] - 6, c[1], 21), (c[0] + 16, c[1] + 4, 13)), 6)
    elif f == 1:
        heap(p, ((c[0] - 6, c[1] - 4, 26), (c[0] + 21, c[1] + 6, 16), (c[0] - 27, c[1] + 10, 12)), 6, ((0, 170, 340),))
    else:
        p.stroke(ring_pts((c[0] - 4, c[1]), 26, 150, 400), 8, INK, .4, .6, dry=.5)
        p.stroke(ring_pts((c[0] + 28, c[1] - 12), 10, 170, 380), 6, INK, .4, .6)
    return p


BOOK = {                                             # name: (drawing, frames, hands, strip?)
    "hit": (lambda f, v: small(hit(f, v), .76), 5, 2, False),
    "swing": (swing, 4, 2, True),
    "slam": (lambda f, v: small(slam(f, v), .62), 5, 2, False),
    "heave": (lambda f, v: small(heave(f, v), .64), 4, 1, False),
    "execute": (lambda f, v: small(execute(f, v), .6), 4, 2, False),
    "wake": (lambda f, v: small(wake(f, v), .62), 5, 1, False),
    "chunk": (lambda f, v: small(chunk(f, v), .7), 4, 1, False),
    "start": (lambda f, v: small(start(f, v), .85), 3, 1, False),
    "stop": (lambda f, v: small(stop(f, v), .85), 3, 1, False),
    "miss": (lambda f, v: small(miss(f, v), .8), 3, 1, False),
    "breath": (lambda f, v: small(breath(f, v), .6), 3, 1, False),
}
