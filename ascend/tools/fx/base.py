"""The drawings every job shares: bursts, puffs, booms, dust, chips, and the strokes that are laid along a
path (swings, speed lines, cuts, trails, ring pieces). See brush.py for the hand, gen_fx.py for the book."""
from brush import *

STRIP_L, STRIP_H = 384, 88                          # a stroke page: the way runs left -> right, its outer edge is up


# --- a blow lands -----------------------------------------------------------------------------------------

def _drip(p, q, a, l, w, col=INK, lw=4.4):
    """a chip on its way along a: blunt in front, torn to a point behind"""
    n, d = (-math.sin(a), math.cos(a)), (math.cos(a), math.sin(a))
    o = [(q[0] + d[0] * l * t + n[0] * w * h, q[1] + d[1] * l * t + n[1] * w * h)
         for t, h in ((-.6, .06), (-.12, .4), (.3, .5), (.48, .1), (.36, -.42), (-.06, -.36))]
    if col == INK:
        p.poly(o, INK)
    else:
        p.poly_ink(o, col, lw)


SMACK = (   # the strokes of a blow going to +x: (angle, where it crosses, behind, beyond, width), the heavy one last
    ((-1.02, (10, 4), 74, 100, 25), (.62, (2, 12), 46, 88, 17), (-.1, (0, 0), 98, 154, 56)),
    ((1.12, (12, -2), 78, 92, 26), (-.52, (0, -10), 50, 104, 18), (.14, (0, 2), 94, 152, 53)),
    ((-1.34, (16, 0), 84, 82, 23), (.36, (-4, 14), 40, 112, 18), (-.3, (0, 0), 96, 152, 56)),
)


def burst(f, v):
    """A blow lands, going to +x: a slap of the brush · one heavy stroke drives through, two lighter ones cross it off
    the middle · the same strokes drawn anew, thinner, drier, further on · they tear off from behind · chips.
    Never a star: three strokes of very different weight that do not share a middle."""
    p = Page(320, 300, 100 * v + f, (146, 150))
    x, y = p.c
    R = p.rng.uniform

    def way(k, u, z=0.0, n=0.0):
        """a point on stroke k: u = -1 behind .. 1 beyond, z = across it"""
        a, o, r0, r1, _ = SMACK[v][k]
        a += n
        r = u * (r1 if u > 0 else r0)
        return (x + o[0] + math.cos(a) * r - math.sin(a) * z, y + o[1] + math.sin(a) * r + math.cos(a) * z)
    if f == 0:
        pr = [(0, .06), (.3, .5), (.6, 1), (.92, .95), (1, .6)]
        for z, u0, u1, t in ((-17, -.62, .46, 25), (16, -.86, .38, 24), (0, -.74, .58, 32)):
            p.stroke([way(2, u0, z + 5), way(2, 0, z - 3), way(2, u1, z * .8)], t, INK, press=pr, rough=.12)
        p.stroke([way(2, -.4, 2), way(2, 0, -3), way(2, .46)], 32, COL, press=pr, rough=.12)
        p.stroke([way(0, .28), way(0, .62)], 13, INK, .2, .8, .1)
    elif f in (1, 2):
        g = f - 1
        n = .05 * g
        for k in (0, 1):
            w = SMACK[v][k][4] - 5 * g
            p.stroke([way(k, -1, 0, n), way(k, 0, 6 - 9 * k, n), way(k, 1 + .05 * g, 0, n)], w, INK, press=[(0, .3), (.12, .8), (.5, 1), (.8, .7), (1, .2)], rough=.1, dry=.45 + .3 * g, tines=2 + g)
        w = SMACK[v][2][4] - 9 * g
        # three hairs of the brush run ahead of each other: the front is ragged, the tail is split
        for z, u0, u1, t, dry in ((-.3, -.74, .9, .5, .2), (.32, -.98, .8, .46, .55), (.02, -.86, 1.02, .62, .1)):
            p.stroke([way(2, u0 + .16 * g, 5 + z * w, n), way(2, 0, -4 + z * w, n), way(2, u1 + .04 * g, 2 + z * w * .8, n)], w * t, INK, press=[(0, .1), (.16, .6), (.42, .95), (.8, 1), (.96, .86), (1, .5)], rough=.11, dry=dry + .25 * g, tines=2)
        p.stroke([way(2, -.42 + .16 * g, -1, n), way(2, .1, -5, n), way(2, .82, 0, n)], w * (.58 - .06 * g), COL, press=[(0, .06), (.3, .6), (.6, 1), (.92, .92), (1, .6)], rough=.12, dry=.15 + .3 * g)
        p.stroke([way(2, -.02 + .1 * g, -.22 * w, n), way(2, .36, -.24 * w, n), way(2, .72, -.16 * w, n)], w * .15, WHT, .6, .3, .1)
        for i, (a, r) in enumerate(((.42, 118), (-.62, 126), (2.6, 84), (-2.5, 76))[:4 - g]):
            a += SMACK[v][2][0] + R(-.1, .1)
            _drip(p, polar((x, y), a, r + 8 * g), a, 22 - 3 * i, 13 - 2 * i, COL if i == 1 else INK)
    elif f == 3:
        p.stroke([way(2, .34, -12), way(2, .7, -13), way(2, 1.0, -8)], 15, COL, .2, .7, .1, dry=.9, tines=3)
        p.stroke([way(2, .4, 8), way(2, .74, 7), way(2, 1.06, 8)], 13, INK, .2, .75, .1, dry=.9, tines=2)
        p.stroke([way(0, .46), way(0, 1.1)], 14, INK, .25, .75, .1, dry=.8, tines=2)
        p.stroke([way(0, -.55), way(0, -1.06)], 12, INK, .25, .75, .1, dry=.8, tines=2)
        p.stroke([way(1, .56), way(1, 1.12)], 11, INK, .25, .75, .1, dry=.8)
        for i, (a, r) in enumerate(((.46, 134), (-.7, 138), (2.7, 98))):
            a += SMACK[v][2][0]
            _drip(p, polar((x, y), a, r), a + R(-.6, .6), 17 - 3 * i, 11 - 2 * i, COL if i == 1 else INK)
    else:
        q0, q1 = way(2, .82), way(2, 1.06)
        p.stroke([q0, q1], 9, INK, .3, .7, dry=.7)
        for i, (a, r) in enumerate(((.5, 144), (-.76, 144), (2.75, 108), (-.2, 126))):
            a += SMACK[v][2][0]
            _drip(p, polar((x, y), a, r), a + R(-1.2, 1.2), 12 - 1.6 * i, 8 - i, COL if i == 1 else INK, 3.6)
    return p


def fan(p, ways, fill=COL, lw=7.0, dry=.35, ink=.1, k=1.0):
    """a full brush smacked down and dragged off: strokes that run together where they start and are torn at the far end, ink under,
    then the colour, a little short of it. ways = (way, width)"""
    pr = [(0, .5), (.14, .94), (.36, 1), (.68, .72), (.9, .44), (1, .2)]
    for q, w in ways:
        p.stroke(q, w * k + 2 * lw, INK, press=pr, rough=.13, dry=ink, tines=3, one=.3)
    for q, w in ways:
        a, b, c = q
        e = (b[0] + (c[0] - b[0]) * .8, b[1] + (c[1] - b[1]) * .8)
        p.stroke((a, b, e), w * k * .92, fill, press=pr, rough=.15, dry=dry, tines=2)


FLOOR = (   # what a slap throws over the floor: (way, from, to, width, second colour?), in three unlike heaps with paper between
    ((-.5, 46, 150, 40, 1), (-.18, 62, 118, 22, 0), (-.86, 58, 108, 17, 0), (2.02, 48, 124, 30, 0), (2.4, 60, 146, 19, 1), (3.62, 50, 104, 26, 0)),
    ((.56, 46, 146, 38, 0), (.24, 60, 126, 20, 1), (2.72, 48, 150, 33, 1), (3.04, 64, 112, 18, 0), (2.36, 60, 102, 15, 0), (4.5, 50, 108, 28, 0)),
)


def bloom(f, v):
    """An area goes off, seen from above: the slap itself · the floor thrown out of it in three unlike heaps, slabs of it
    turning over · further, drier · hairs · crumbs. The middle stays paper: that is where the bodies stand."""
    p = Page(340, 340, 300 + 100 * v + f)
    c = p.c
    R = p.rng.uniform
    L = FLOOR[v]

    def out(a, r0, r1, w, fill, dry, bend=.16):
        q = [polar(c, a - bend, r0), polar(c, a - bend * .3, (r0 + r1) / 2), polar(c, a + bend * .4, r1)]
        pr = [(0, .22), (.16, .9), (.34, 1), (.66, .5), (1, .04)]
        if fill == COL:
            p.stroke(q, w + 12, INK, press=pr, rough=.12, dry=dry * .6, tines=2)
            p.stroke([polar(c, a - bend, r0 + 7), polar(c, a - bend * .3, (r0 + r1) / 2 - 4), polar(c, a + bend * .3, r1 - 16)], w - 3, COL, press=pr, rough=.12, dry=dry)
        else:
            p.stroke(q, w, INK, press=pr, rough=.13, dry=dry, tines=2)
    if f == 0:
        a = L[0][0]
        p.stroke([polar(c, a + 2.6, 74), polar(c, a + 1.4, 12), polar(c, a - .1, 96)], 62, INK, .2, .5, .14, dry=.3, tines=2)
        p.stroke([polar(c, a + 1.5, 62), polar(c, a - 1.3, 70)], 40, INK, .2, .6, .16, dry=.5)
        p.stroke([polar(c, a + 2.5, 52), polar(c, a + 1.4, 10), polar(c, a, 66)], 34, COL, .2, .6, .14, dry=.2)
        p.stroke([polar(c, a + 2.7, 34), polar(c, a - .4, 26)], 11, WHT, .2, .6, .2, dry=.4)
    elif f in (1, 2):
        g = f - 1
        for a, r0, r1, w, two in L:
            out(a + .05 * g, r0 + 22 * g, r1 + 8 * g, w * (1 - .34 * g), COL if two else INK, .3 + .5 * g)
        for i, (k, d, r, sz) in enumerate(((0, .3, 118, 40), (3, -.34, 112, 32), (5, .4, 96, 26))):
            q = polar(c, L[k][0] + d, r + 22 * g)
            bit(p, q, sz * (1 - .12 * g), L[k][0] + 1.1 * i + .9 * g, (SLAB, SHARD, SPLINT)[i], WHT if i != 1 else INK, 4.2, 6 if g == 0 else 3, flip=1 if i % 2 else -1, thin=.62)
        for k, d, r, sz in ((0, -.2, 156, 9), (4, .2, 150, 8), (5, -.3, 124, 11)):
            grit(p, polar(c, L[k][0] + d, min(r + 6 * g, 160)), sz, R(0, 3))
    elif f == 3:
        for i, (a, r0, r1, w, two) in enumerate(L):
            if i != 2:
                out(a + .1, (r0 + r1) * .62, min(r1 + 14, 160), w * .36, COL if two else INK, .9)
        for i, (k, d, r, sz) in enumerate(((0, .36, 148, 28), (3, -.4, 142, 20))):
            bit(p, polar(c, L[k][0] + d, r), sz, 2 + i, (SLAB, CORNER)[i], WHT, 4, 3, thin=.6)
        for k, d, r, sz in ((2, 0, 150, 9), (4, .26, 158, 7), (5, -.36, 142, 10)):
            grit(p, polar(c, L[k][0] + d, r), sz, R(0, 3))
    else:
        for i, (k, d) in enumerate(((0, .34), (3, -.44), (5, .1), (4, .3))):
            grit(p, polar(c, L[k][0] + d, 156 - 9 * i), (15, 11, 9, 7)[i], R(0, 3), WHT if i == 0 else INK)
        out(L[1][0] + .3, 136, 158, 6, INK, .9)
    return p


FIRE = (   # which way it bursts (deg, how far, how wide): three that run together into the big side, a stub behind, and one side stays open
    ((-22, 158, 96), (-56, 142, 58), (18, 132, 66), (74, 84, 30), (152, 112, 50), (190, 88, 24), (240, 66, 34)),
    ((206, 158, 94), (246, 134, 62), (168, 140, 58), (124, 78, 32), (22, 116, 48), (-14, 86, 26), (-66, 70, 36)),
)


def boom(f, v):
    """an explosion: a black slap with fire in it · smoke rolls out of it in dabs, a big heap one
    side and a small one the other, nothing in the middle but light · further, dry · what is left of them · scraps"""
    p = Page(410, 410, 500 + 100 * v + f)
    c = p.c
    m = 1 if v % 2 == 0 else -1
    F = FIRE[v % 2]
    P = lambda a, r: polar(c, math.radians(a), r)

    def tongue(a, r0, r1, bend=7):
        return (P(a - bend * m, r0), P(a - bend * .2 * m, (r0 + r1) * .52), P(a + bend * m, r1))
    if f == 0:
        fan(p, [((P(a + 180, 34), P(a, 20), P(a + 5, r * .74)), w) for a, r, w in (F[4], F[2], F[1], F[0])], INK, 4, .2)
        fan(p, [((P(F[0][0] + 180, 22), P(F[0][0], 14), P(F[0][0], 74)), 40), ((P(F[4][0], 8), P(F[4][0], 30), P(F[4][0], 56)), 22)], COL, 0, .2)
        p.stroke([P(F[0][0] + 170, 14), P(F[0][0], 12), P(F[0][0] - 6, 44)], 16, WHT, .3, .6, .2, dry=.4)
    elif f <= 2:
        # smoke that rolls out: dabs of a full brush, each turned over at its end, a heap of three with the fire in it on the big
        # side, a small heap behind, paper between them; the middle is empty, too bright to see. Then the same, further out and dry
        g, th, dr = ((1.0, 1.0, .16), (1.32, .74, .55))[f - 1]
        A = F[0][0]
        for a, r0, r1, w in ((-6, 16, 92, 46), (-40, 30, 78, 20), (150, 30, 84, 22)):
            p.stroke([P(A + a * m, r0 * (1 + 1.3 * (f - 1))), P(A + (a + 3) * m, (r0 + r1) * .5 * g), P(A + (a + 2) * m, r1 * g)], w * th, COL, press=[(0, .2), (.4, 1), (.8, .8), (1, .3)], rough=.2, dry=.35 + .3 * (f - 1), tines=3)
        for a, r, w, k, tone in ((-128, 118, 22, 1, INK), (186, 78, 30, 1, INK), (152, 112, 56, -1, COL), (-46, 104, 58, -1, COL), (-24, 70, 44, 1, INK), (34, 88, 50, 1, INK), (-6, 134, 92, 1, COL)):
            r = min(r * g, 178 - w * th * .3)
            q = [P(A + (a - 22 * k * 90 / r) * m, r * .74), P(A + (a - 7 * k) * m, r * 1.0), P(A + (a + 14 * k * 90 / r) * m, r * .98), P(A + (a + 27 * k * 90 / r) * m, r * .78)]
            pr = [(0, .3), (.3, .9), (.62, 1), (.88, .6), (1, .12)]
            p.stroke(q, w * th + 10, INK, press=pr, rough=.17, dry=dr, tines=3)
            if tone is COL:
                p.stroke([(x * .95 + c[0] * .05, y * .95 + c[1] * .05) for x, y in q], w * th * .66, COL, press=pr, rough=.18, dry=.2 + .25 * (f - 1), tines=2)
            p.stroke([P(A + (a - 14 * k * 90 / r) * m, r * .82), P(A + a * m, r * .97), P(A + (a + 13 * k * 90 / r) * m, r * .9)], w * th * .2, WHT, .3, .6, .2, dry=.5, tines=1)
        for i, (a, r, s0, form) in enumerate(((22, 172, 38, SLAB), (112, 146, 32, SHARD), (218, 160, 28, CORNER))):
            bit(p, P(A + a * m, min(r + 12 * (f - 1), 180)), s0 - 5 * (f - 1), a + 1.4 * (f - 1), form, WHT if i != 1 else INK, 5, 7 if i != 1 else 0, flip=m, thin=.7)
        for a, r, s0 in ((-76, 170, 12), (74, 156, 10), (250, 146, 13), (172, 168, 8)):
            grit(p, P(A + a * m, min(r + 12 * (f - 1), 184)), s0 - (f - 1), a)
    elif f == 3:
        for i, (a, r, w) in enumerate(F):
            if i in (3, 6):
                continue
            q = tongue(a + 8 * m, r * .72, min(r + 32, 180), 9)
            p.stroke(q, w * (.5 if i != 1 else .3), INK, press=[(0, .3), (.3, 1), (.7, .7), (1, .1)], rough=.16, dry=.75, tines=3)
            if i in (0, 4):
                p.stroke([P(a + 2 * m, r * .72), P(a + 6 * m, r * .86), P(a + 10 * m, r)], w * .2, COL, .2, .8, .2, dry=.5)
        for a, r, s0 in ((-8, 180, 26), (212, 178, 17)):
            bit(p, P(F[0][0] + a * m, r), s0, a + 2.4, SLAB, WHT, 4.4, 3, flip=m, thin=.6)
        grit(p, P(F[0][0] + 110 * m, 168), 14, 1)
    else:
        for i, w in ((0, 9), (4, 7), (2, 6)):
            a, r, _ = F[i]
            p.stroke(tongue(a + 12 * m, r + 12, min(r + 40, 184), 5), w, INK, .3, .7, .2, dry=.95)
        for a, r, s0 in ((-10, 182, 14), (110, 172, 11), (212, 182, 10), (60, 176, 8)):
            grit(p, P(F[0][0] + a * m, r), s0, a, WHT if a == -10 else INK)
    return p


def _turn(c, a, m=1):
    """Places a lump (x, y, r) round c: turned by a, m = -1: its mirror image."""
    ca, sa = math.cos(a), math.sin(a)
    return lambda x, y, r: (c[0] + x * ca - y * m * sa, c[1] + x * sa + y * m * ca, r)


def sheet(p, limbs, fill=WHT, lw=6.5, lean=(.3, .5)):
    """Something wet flung out: limbs = (way, width, pressure) that run together in ONE contour, heavier below."""
    for dx, dy in (lean, (0, 0)):
        for way, w, pr in limbs:
            p.stroke([(x + lw * dx, y + lw * dy) for x, y in way], w + 2 * lw, INK, press=pr, rough=.05)
    for way, w, pr in limbs:
        p.stroke(way, w, fill, press=pr, rough=.05)


ARM = [(0, .9), (.3, .72), (.55, .5), (.8, .84), (.93, .8), (1, .3)]          # a tongue of it: a neck, then a heavy head
GLOB = [(0, .04), (.3, .2), (.6, .62), (.84, 1), (.95, .8), (1, .34)]         # a drop on its way: drawn out behind, blunt in front


def glob(p, q, a, l, w, fill=WHT, lw=5.0, bend=0.0, shade=None):
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    way = [(q[0] - d[0] * l * .6, q[1] - d[1] * l * .6), (q[0] + n[0] * bend * l, q[1] + n[1] * bend * l), (q[0] + d[0] * l * .4, q[1] + d[1] * l * .4)]
    if fill == INK:
        p.stroke(way, w, INK, press=GLOB, rough=.05, n=44)
        return
    sheet(p, [(way, w, GLOB)], fill, lw)
    if shade is not None:
        p.stroke([(q[0] - d[0] * l * .2 - n[0] * w * .16, q[1] - n[1] * w * .16 - d[1] * l * .2), (q[0] + d[0] * l * .26 - n[0] * w * .24, q[1] + d[1] * l * .26 - n[1] * w * .24)], w * .2, shade, .3, .5, .08, n=30)


# pieces of something hard, as they broke: outside a clean edge, inside a torn one (unit, long side = 1)
SHELL = ((-.5, .12), (-.4, -.14), (-.16, -.36), (.14, -.42), (.46, -.24), (.33, -.1), (.42, .1), (.17, .04), (.12, .3), (-.06, .14), (-.24, .34), (-.3, .14))
SPLINT = ((-.5, .02), (-.18, -.17), (.3, -.13), (.5, .0), (.2, .05), (.25, .18), (-.12, .13))
CORNER = ((-.46, -.3), (.1, -.4), (.48, -.08), (.2, .06), (.25, .38), (-.2, .28), (-.1, .05))
SLAB = ((-.42, -.32), (.3, -.26), (.46, .2), (.14, .22), (.02, .4), (-.32, .14))
SHARD = ((-.5, -.02), (-.08, -.2), (.5, -.04), (.12, .05), (.06, .24), (-.2, .1))


def bit(p, q, s, a, form, fill=WHT, lw=5.5, deep=0.0, side=INK, band=None, crack=False, flip=1, thin=1.0):
    """One broken piece at q, s px long, turned by a: its thickness is a black side below it (deep px), band = a strip of
    colour along its clean edge, thin = seen from the side."""
    R = p.rng.uniform
    ca, sa = math.cos(a), math.sin(a)

    def at(u, z):
        X, Y = u * s, z * s * flip * thin
        return (q[0] + X * ca - Y * sa, q[1] + X * sa + Y * ca)
    o = [at(u + R(-.03, .03), z + R(-.03, .03)) for u, z in form]
    if deep:
        for t in np.linspace(1, .25, 4):
            p._fat([(x + deep * .5 * t, y + deep * t) for x, y in o], lw, INK)
        if side != INK:
            for t in np.linspace(1, .25, 6):
                p.poly([(x + deep * .5 * t, y + deep * t) for x, y in o], side)
    p.poly_ink(o, fill, lw)
    if band is not None:
        e = o[:max(3, len(o) // 2 - 1)]
        mx, my = q
        p.poly(e + [(x + (mx - x) * .42, y + (my - y) * .42) for x, y in e[::-1]], band)
    if crack:
        i = len(o) - 2
        x, y = o[i]
        p.stroke([(x, y), ((x + q[0]) / 2 + s * .05, (y + q[1]) / 2 + s * .04), (q[0] + (q[0] - x) * .2, q[1] + (q[1] - y) * .35)], lw * 1.1, INK, press=[(0, 1), (.6, .5), (1, .05)], rough=.1, n=30)


def _pop(v, f, k):
    """the page of a kill: the blow goes to +x, the body stood at c, radius 1 = 100 px"""
    p = Page(430, 400, k + 100 * v + f, (146, 200))
    x, y = p.c
    m = -1 if v % 2 else 1
    return p, m, (lambda u, z: (x + u, y + z * m))


LICK = [(0, .2), (.16, .74), (.38, 1), (.62, .7), (.82, .3), (1, .03)]       # a lick of it: fat where it leaves, run out to nothing


def pop_soft(f, v):
    """a wet body: a full brush smacked on the paper, the blow drives it on · it is torn along the blow in licks of very
    different length, colour in them, paper between · the licks leave the spot · heavy drops · the last of them"""
    p, m, T = _pop(v, f, 5600)
    k = v % 3
    R = p.rng.uniform
    #        where it leaves, where it bends, where it ends, how wide: a fat one, one that is flung wide, short ones
    L = (((-36, 4, 66, -20, 190, -30, 92), (-26, 26, 52, 58, 118, 104, 36), (-26, -24, 24, -72, 110, -118, 26), (-24, 26, -16, 74, 22, 120, 17), (10, -14, 84, -62, 172, -84, 17), (0, 14, 84, 26, 150, 48, 26)),
         ((-34, -8, 62, 20, 184, 40, 94), (-26, -28, 52, -70, 104, -120, 32), (-20, 24, 40, 70, 126, 108, 27), (-26, -20, -30, -72, -8, -118, 15), (10, 16, 90, 66, 158, 98, 17), (0, -16, 80, -28, 170, -36, 24)),
         ((-36, 0, 58, 12, 192, -4, 88), (-20, -24, 56, -50, 156, -88, 38), (-24, 24, 28, 68, 92, 124, 24), (-20, -28, 2, -86, 58, -124, 17), (6, 18, 80, 44, 164, 60, 19), (-34, 20, -48, 66, -34, 106, 13)))[k]
    W = [([T(a, b), T(c, d), T(e, g)], w, LICK) for a, b, c, d, e, g, w in L]
    if f == 0:
        for (a, b, c), w, pr in W:
            q = (a, ((a[0] + 2 * b[0]) / 3, (a[1] + 2 * b[1]) / 3), ((b[0] + c[0]) / 2, (b[1] + c[1]) / 2))
            p.stroke(q, w * 1.35, INK, press=[(0, .5), (.25, 1), (.6, .9), (1, .12)], rough=.12, dry=.12)
        p.blot(T(-4, 0), 50, INK, .16, .86)
        p.stroke([T(-22, -24), T(6, -30), T(44, -26)], 10, WHT, .3, .6, .25)
        for a, r0, r1, w in ((2.8, 70, 128, 17), (-2.66, 66, 104, 10), (3.36, 80, 134, 8)):
            p.dash(a * m, r0, r1, w, INK, head=.1, tail=.9, dry=.6)
    elif f == 1:
        # it is torn off the paper in licks, every one thin behind and heavy in front, none beside the other: a big one that drags the
        # rest along, two flung wide; what stays on the spot is dry
        HEAVY = [(0, .1), (.2, .32), (.45, .6), (.74, .96), (.86, 1), (.94, .74), (1, .16)]
        for u, z, l, w in ((-44, 0, 86, 34), (-30, -30, 60, 15), (-32, 28, 66, 17)):
            p.stroke([T(u, z), T(u + l * .5, z * 1.12), T(u + l, z * 1.3)], w, INK, press=[(0, .3), (.25, 1), (.7, .7), (1, .06)], rough=.2, dry=.55, tines=3)
        for i, u0, u1, w, fill in ((3, .1, .8, 1.5, INK), (4, .2, .8, 1.35, INK), (5, .1, .74, 1.3, WHT), (2, .08, .84, 1.3, WHT), (1, .08, .84, 1.12, COL), (0, .0, .86, .98, COL)):
            c = curve(W[i][0], 60)[int(60 * u0):int(60 * u1) + 1]
            sheet(p, [([tuple(q) for q in c[::6]], W[i][1] * w, HEAVY)], fill, 6.2 if i < 3 else 5, (.5, .9))
            if i == 0:
                p.stroke([tuple(q + (0, -13)) for q in c[16:44:6]], 16, WHT, .3, .5, .2, dry=.35, tines=1)
            elif i == 1:
                p.stroke([tuple(q + (-2, -5)) for q in c[22:44:6]], 8, WHT, .3, .5, .2, dry=.3)
        for (q, _, _), g, l, w, col in ((W[0], 20, 32, 17, WHT), (W[1], 16, 26, 14, INK), (W[4], 20, 22, 12, INK)):
            c = q[2]
            t = math.atan2(c[1] - q[1][1], c[0] - q[1][0])
            glob(p, polar(c, t + R(-.25, .25), g), t, l, w, col, 4.8)
    elif f == 2:
        def on(i, u0, u1, w, fill, lw=6.0, far=.2):
            c = curve(W[i][0], 60)[int(60 * u0):int(60 * u1) + 1]
            d = (c[-1] - c[0]) * far
            sheet(p, [([tuple(q + d) for q in c[::6]], W[i][1] * w, [(0, .03), (.35, .22), (.6, .5), (.82, 1), (.94, .8), (1, .3)])], fill, lw, (.5, .9))
            return c + d
        on(4, .3, 1, 1.0, INK, 1, .1)
        c = on(0, .24, 1, .56, COL, 6.4, .14)
        p.stroke([tuple(q + (0, -9)) for q in c[-20:-5:5]], 9, WHT, .3, .5, .2, dry=.3)
        on(1, .3, 1, .8, WHT, 5.6)
        on(2, .3, 1, .86, WHT, 5)
        on(5, .4, .96, .7, COL, 4.8)
        for i, r in ((0, 40), (1, 38), (2, 34)):
            a, b, e = W[i][0]
            t = math.atan2(e[1] - b[1], e[0] - b[0])
            glob(p, polar(e, t + (.5, -.4, .5)[i] * m, r + 12), t, 30, (17, 13, 13)[i], (INK, WHT, INK)[i], 4.6)
        for u, z, l, w in ((-30, 2, 60, 12), (-10, -18, 44, 7), (-8, 20, 40, 8)):
            p.stroke([T(u, z), T(u + l * .5, z - 2), T(u + l, z)], w, INK, .7, .3, .2, dry=.9)
    elif f == 3:
        e0, e1, e2 = W[0][0][2], W[1][0][2], W[2][0][2]
        t0, t1, t2 = (math.atan2(c[1] - b[1], c[0] - b[0]) for _, b, c in (W[0][0], W[1][0], W[2][0]))
        glob(p, polar(e0, t0, 14), t0, 72, 30, WHT, 5.6, .06)
        glob(p, polar(e0, t0 + .7 * m, 50), t0 + .3 * m, 30, 15, INK)
        glob(p, polar(e0, t0 - .9 * m, 46), t0 - .2 * m, 26, 14, COL, 4.4)
        glob(p, polar(e1, t1, 12), t1, 46, 23, COL, 5, -.08)
        glob(p, polar(e2, t2 + .5 * m, 6), t2 + .4 * m, 32, 16, WHT, 4.6)
        glob(p, T(26, 96), 1.4 * m, 24, 11, INK)
        p.stroke([T(70, -10), T(100, -18), T(132, -16)], 8, INK, .7, .3, .16, dry=.8)
    else:
        e0, e1, e2 = W[0][0][2], W[1][0][2], W[2][0][2]
        glob(p, (e0[0] + 34, e0[1] + 14 * m), .5 * m, 36, 18, WHT, 4.6)
        glob(p, (e0[0] + 58, e0[1] - 26 * m), .2 * m, 20, 11, INK)
        glob(p, (e1[0] + 22, e1[1] + 18), 1.1, 26, 14, COL, 4)
        glob(p, (e2[0] + 26, e2[1] + 6), .8, 20, 11, INK)
    return p


def pop_hard(f, v):
    """plates, bone, iron: the shell is driven in and cracks · it flies apart, one big piece, one middle, splinters ·
    they turn over in the air, one is seen from its edge · smaller, further · grit"""
    p, m, T = _pop(v, f, 5900)
    k = v % 3
    if f == 0:
        q = (((-52, -50), (-6, -66), (34, -44), (72, -14), (46, 4), (64, 40), (8, 62), (-40, 50), (-30, 14), (-58, -6)),
             ((-46, -58), (12, -52), (58, -58), (50, -16), (84, 8), (40, 26), (26, 64), (-34, 58), (-56, 22), (-36, -8)),
             ((-56, -34), (-16, -64), (44, -52), (40, -20), (78, -2), (62, 30), (20, 40), (4, 66), (-46, 44), (-40, 4)))[k]
        p.poly([T(*a) for a in q], INK)
        for way, w in (([T(-50, -16), T(-8, -2), T(22, 6), T(66, 0)], 10), ([T(6, 0), T(10, -30), T(32, -50)], 7), ([T(10, 4), T(0, 30), T(14, 60)], 8)):
            p.stroke(way, w, WHT, press=[(0, .1), (.4, 1), (.7, .6), (1, .1)], rough=.3)
        for a, r0, r1, w in ((-.32, 84, 134, 17), (.44, 80, 112, 12), (3.0, 60, 120, 14), (-2.76, 62, 96, 8)):
            p.dash(a * m, r0, r1, w, INK, head=.12, tail=.85, dry=.3)
    elif f == 1:
        p.stroke([T(-66, 6), T(-14, 4), T(40, -2)], 36, INK, press=[(0, .04), (.4, .5), (.8, 1), (1, .5)], rough=.16, dry=.7)
        bit(p, T(78, -46), 128, (.1 - .3 * k) * m, SHELL, WHT, 7, 9, band=COL, crack=True, flip=m)
        bit(p, T(74, 48), 92, (2.7 + .3 * k) * m, CORNER, WHT, 6.5, 8, crack=True, flip=m)
        bit(p, T(-8, -66), 58, (-1.0 + .4 * k) * m, SHARD, COL, 5.6, 6, flip=m)
        bit(p, T(150, 4), 74, .04 * m, SPLINT, INK, 2, flip=m)
        bit(p, T(-6, 70), 42, 2.0 * m, SHARD, WHT, 5, 5, flip=-m)
        bit(p, T(138, 86), 38, .7 * m, SHARD, INK, 2, flip=m)
        bit(p, T(-54, -34), 34, -2.5 * m, SPLINT, INK, 2, flip=m)
        p.dash(-.36 * m, 156, 204, 12, INK, tail=.85)
    elif f == 2:
        bit(p, T(132, -70), 112, (1.0 + .4 * k) * m, SHELL, WHT, 6.6, 8, band=COL, crack=True, flip=m)
        bit(p, T(122, 72), 84, (3.6 - .3 * k) * m, CORNER, WHT, 6, 9, flip=m, thin=.5)
        bit(p, T(18, -108), 50, .7 * m, SHARD, COL, 5.2, 6, flip=-m)
        bit(p, T(216, 14), 66, .6 * m, SPLINT, INK, 2, flip=m)
        bit(p, T(4, 104), 38, 3.1 * m, SHARD, WHT, 4.8, 5, flip=m)
        bit(p, T(184, 118), 34, 1.6 * m, SHARD, INK, 2, flip=m)
        bit(p, T(-72, -54), 30, -1.6 * m, SPLINT, INK, 2, flip=m)
        bit(p, T(224, -68), 32, -.8 * m, SHARD, WHT, 4.4, 4, flip=m)
        for way, w in (([T(6, 6), T(44, 2), T(84, 4)], 11), ([T(34, 24), T(58, 30), T(84, 42)], 7)):
            p.stroke(way, w, INK, .7, .3, .16, dry=.8)
    elif f == 3:
        bit(p, T(180, -78), 82, (2.1 + .4 * k) * m, SHELL, WHT, 5.8, 9, band=COL, flip=m, thin=.6)
        bit(p, T(156, 92), 60, (4.5 - .3 * k) * m, CORNER, WHT, 5.4, 7, flip=m)
        bit(p, T(252, 30), 46, 1.5 * m, SPLINT, INK, 2, flip=m)
        bit(p, T(32, -128), 34, 2.1 * m, SHARD, COL, 4.6, 4, flip=m)
        bit(p, T(214, 128), 26, 2.6 * m, SHARD, INK, 2, flip=m)
        bit(p, T(10, 128), 28, 1.0 * m, SHARD, INK, 2, flip=m)
    else:
        bit(p, T(218, -74), 48, (3.0 + .4 * k) * m, CORNER, WHT, 4.8, 5, flip=m)
        bit(p, T(182, 106), 32, .3 * m, SHARD, INK, 2, flip=m)
        bit(p, T(248, 46), 26, 2.6 * m, SHARD, COL, 4, 3, flip=m)
        bit(p, T(54, -134), 20, .4 * m, SPLINT, INK, 2, flip=m)
    return p


LUMP = ((-.5, .08), (-.46, -.2), (-.18, -.32), (-.06, -.22), (.2, -.36), (.5, -.22), (.42, .02), (.22, .07), (.27, .27), (-.06, .35), (-.2, .23), (-.42, .29))
HEEL = ((-.5, -.18), (-.12, -.27), (.05, -.13), (.46, -.25), (.5, .03), (.18, .1), (.1, .31), (-.2, .19), (-.44, .15))


def rock(p, q, s, a, m, form, fill=WHT, lw=7.5, deep=24, face=COL):
    """A heavy lump of him, torn out and not cut: a ragged edge, its shadow side laid on with one dry pull of the brush,
    colour dragged into the place where it broke"""
    R = p.rng.uniform
    ca, sa = math.cos(a), math.sin(a)

    def at(u, z):
        return (q[0] + (u * ca - z * m * sa) * s, q[1] + (u * sa + z * m * ca) * s)
    n = len(form)
    o = []
    for i in range(n):
        (u0, z0), (u1, z1) = form[i], form[(i + 1) % n]
        o.append(at(u0 + R(-.02, .02), z0 + R(-.02, .02)))
        k, e = R(.35, .65), .022
        o.append(at(u0 + (u1 - u0) * k + R(-e, e), z0 + (z1 - z0) * k + R(-e, e)))
    # the side that looks down lies in shadow: from one end of it to the other, heavy in the middle, torn at the end
    low = sorted(range(len(o)), key=lambda i: o[i][0])
    under = [o[i] for i in low if o[i][1] > q[1] - s * .04]
    if len(under) > 2:
        way = [(x, y + deep * .22) for x, y in under[::2] + [under[-1]]]
        p.stroke(way[::1 if m > 0 else -1], deep * 1.7, INK, press=[(0, .3), (.35, 1), (.7, .8), (1, .1)], rough=.22, dry=.5)
    p.poly_ink(o, fill, lw)
    g = R(-.5, .1)
    for z, l, w, col in ((-.13, .46, .13, face), (.02, .38, .1, face), (-.03, .5, .045, INK)):
        p.stroke([at(.36, z), at(.36 - l * .5, z + .05 + g * .06), at(.36 - l, z + .13 + g * .1)], w * s, col, press=[(0, .7), (.3, 1), (.7, .6), (1, .04)], rough=.18, dry=.45, n=40)


def pop_big(f, v):
    """a heavy one: a slab of ink as broad as he is, driven through him · he breaks in lumps, one of them half of him ·
    they roll over, heavy · they break again · rubble"""
    p, m, T = _pop(v, f, 6200)
    k = v % 2
    if f == 0:
        for way, w in (([T(-70, 6), T(10, -4), T(112, -10)], 112), ([T(-40, -44), T(30, -60), T(92, -70)], 40), ([T(-50, 42), T(10, 58), T(74, 62)], 48)):
            p.stroke(way, w, INK, press=[(0, .1), (.2, .6), (.5, 1), (.85, .9), (1, .45)], rough=.12, dry=.15)
        p.stroke([T(-20, -8), T(40, -16), T(92, -16)], 17, WHT, .4, .5, .16)
        for a, r0, r1, w in ((-.16, 122, 172, 20), (.5, 100, 140, 13), (2.95, 80, 136, 14)):
            p.dash(a * m, r0, r1, w, INK, head=.12, tail=.85, dry=.3)
    elif f == 1:
        p.stroke([T(-74, 4), T(0, 0), T(90, -8)], 54, INK, press=[(0, .04), (.4, .8), (.8, 1), (1, .3)], rough=.2, dry=.8, tines=3)
        rock(p, T(78, -58), 152, (-.16 - .3 * k) * m, m, LUMP)
        rock(p, T(56, 66), 108, (.5 + .4 * k) * m, m, HEEL, WHT, 7, 20, WHT)
        rock(p, T(164, 24), 66, (-.4 + .3 * k) * m, m, LUMP, COL, 6.5, 13, WHT)
        bit(p, T(-52, -54), 56, -.9 * m, SHARD, WHT, 6, 9, flip=m)
        bit(p, T(196, -58), 60, -.2 * m, SPLINT, INK, 2, flip=m)
        bit(p, T(-46, 62), 42, 2.4 * m, SHARD, INK, 2, flip=m)
        bit(p, T(142, 104), 40, .6 * m, SHARD, INK, 2, flip=m)
    elif f == 2:
        rock(p, T(128, -82), 132, (.36 - .3 * k) * m, m, LUMP, WHT, 7.2, 22)
        rock(p, T(100, 88), 94, (1.5 + .4 * k) * m, m, HEEL, WHT, 6.6, 17, WHT)
        rock(p, T(220, 26), 58, (.5 + .3 * k) * m, m, LUMP, COL, 6, 12, WHT)
        bit(p, T(-64, -92), 46, .5 * m, SHARD, WHT, 5.6, 7, flip=m)
        bit(p, T(240, -74), 50, .4 * m, SPLINT, INK, 2, flip=m)
        bit(p, T(-66, 90), 36, 3.2 * m, SHARD, INK, 2, flip=m)
        bit(p, T(188, 122), 36, 1.6 * m, SHARD, INK, 2, flip=m)
        for way, w in (([T(-20, 6), T(40, 0), T(110, 2)], 16), ([T(20, 20), T(70, 26), T(120, 22)], 9)):
            p.stroke(way, w, INK, .7, .3, .18, dry=.9)
    elif f == 3:
        rock(p, T(152, -108), 82, (1.0 - .3 * k) * m, m, HEEL, WHT, 6.4, 14)
        rock(p, T(222, -66), 54, 2.2 * m, m, LUMP, WHT, 5.8, 11, INK)
        rock(p, T(134, 110), 68, (2.5 + .3 * k) * m, m, LUMP, WHT, 6, 12, WHT)
        bit(p, T(254, 52), 42, 1.1 * m, SHARD, COL, 5, 7, flip=m)
        bit(p, T(-66, -122), 34, 1.6 * m, SHARD, INK, 2, flip=m)
        bit(p, T(216, 128), 32, 2.5 * m, SHARD, INK, 2, flip=m)
    else:
        bit(p, T(190, -118), 50, 2.4 * m, CORNER, WHT, 5.4, 8, flip=m)
        bit(p, T(168, 124), 40, .2 * m, SLAB, WHT, 5, 7, flip=m)
        bit(p, T(248, 72), 28, 2.4 * m, SHARD, COL, 4.4, 5, flip=m)
        bit(p, T(-40, -132), 22, .8 * m, SHARD, INK, 2, flip=m)
    return p


def pop_rag(f, v):
    """cloth and paper: the blow goes in and it folds round it · it is torn in long strips that stream on, turning over ·
    the strips curl and part · two of them, threads · a last scrap"""
    p, m, T = _pop(v, f, 6500)
    k = v % 2

    def strip(way, w, fill=WHT, lw=6.0, back=COL, tail=.12):
        """a strip that streams: it goes thin where it turns over, shows its other side after that, and runs out in a tear"""
        c = [T(*q) for q in way]
        q = [tuple(a) for a in curve(c, 60)]
        a, b = q[:34], q[30:]
        sheet(p, [(b[::6] + [b[-1]], w * .92, [(0, .16), (.35, .9), (.6, 1), (.85, .5), (1, .04)])], back, lw)
        sheet(p, [(a[::6] + [a[-1]], w, [(0, tail), (.25, .8), (.55, 1), (.85, .5), (1, .14)])], fill, lw)
    if f == 0:
        for way, w in (([T(-30, -64), T(22, -36), T(42, 2), T(20, 38), T(-34, 58)], 72), ([T(-10, -14), T(50, -10), T(112, -24)], 36), ([T(-20, 30), T(24, 50), T(80, 44)], 24)):
            p.stroke(way, w, INK, press=[(0, .2), (.3, .9), (.7, 1), (1, .1)], rough=.12, dry=.2)
        for a, r0, r1, w in ((2.9, 40, 116, 15), (-2.8, 56, 98, 8), (.2, 106, 146, 11)):
            p.dash(a * m, r0, r1, w, INK, head=.1, tail=.9, dry=.5)
    elif f == 1:
        strip([(-52, 34), (4, 44), (62, 80), (132, 58), (176, 78)], 34, WHT, 6, INK)
        strip([(-46, -48), (0, -86), (58, -78), (108, -112), (150, -100)], 30, COL, 5.6, WHT)
        strip([(-70, 2), (-4, -22), (64, 10), (138, -30), (216, -14)], 50, WHT, 6.8, COL)
        for q, a, s in ((T(232, -52), -.3, 34), (T(20, 104), 1.2, 30), (T(-62, -62), -2.4, 26)):
            bit(p, q, s, a * m, SHARD, INK, 2, flip=m)
    elif f == 2:
        strip([(74, -2), (112, -34), (164, 0), (206, -40), (250, -26)], 38, WHT, 6.2, COL)
        strip([(28, 74), (66, 98), (112, 76), (140, 104), (172, 98)], 26, INK, 5.4, WHT)
        strip([(24, -104), (58, -128), (98, -104), (134, -126)], 22, WHT, 5.2, COL)
        for way, w in (([T(-30, 6), T(14, 0), T(54, 6)], 12), ([T(-10, -20), T(12, -28), T(36, -26)], 7)):
            p.stroke(way, w, INK, .7, .3, .18, dry=.9)
        for q, a, s in ((T(256, 26), .5, 30), (T(4, 120), 2.2, 26), (T(206, 74), 1.0, 26)):
            bit(p, q, s, a * m, SHARD, INK, 2, flip=m)
    elif f == 3:
        strip([(142, -52), (172, -26), (208, -60), (240, -48)], 24, WHT, 5.4, COL)
        strip([(98, 100), (124, 120), (156, 96), (180, 108)], 18, WHT, 4.8, INK)
        p.stroke([T(74, -122), T(94, -134), T(112, -118), T(130, -128)], 10, COL, .4, .5, .1, line=INK, lw=3.6)
        for q, a, s in ((T(254, 14), 1.4, 26), (T(14, 124), .4, 24)):
            bit(p, q, s, a * m, SHARD, INK, 2, flip=m)
        p.stroke([T(84, 10), T(108, 2), T(134, 8)], 7, INK, .6, .4, .14, dry=.7)
    else:
        strip([(196, -40), (216, -22), (240, -44), (256, -36)], 16, WHT, 4.6, COL)
        p.stroke([T(134, 112), T(152, 124), T(170, 108)], 9, INK, .4, .5, .1)
        bit(p, T(110, -124), 20, 1.4 * m, SHARD, INK, 2, flip=m)
    return p


GRIT = ((-.5, -.1), (-.1, -.42), (.42, -.2), (.5, .24), (-.06, .4))


def grit(p, q, s, a=0.0, fill=INK):
    """a crumb of the floor"""
    bit(p, q, s, a, GRIT, fill, 1 if fill == INK else 3, thin=.8)


def lick(p, way, w, dry=.5, fill=INK, head=.16):
    """a flat tongue of dust and ink that shoots along the floor: it leaves the foot thick and is torn to hairs in front"""
    p.stroke(way, w, fill, press=[(0, .35), (head, 1), (.45, .8), (.75, .42), (1, .05)], rough=.14, dry=dry, tines=2, tail=.55, n=60)


def dust(f, v):
    """what a foot kicks up, thrown to +x along the floor: a low torn lick, a short one that lifts, grit ahead of them ·
    longer, drier, a scrap of paper in it · hairs and grit"""
    p = Page(196, 116, 900 + 100 * v + f, (42, 88), 50)
    x, y = p.c
    k = (1, .84, .92)[v % 3]
    up = (0, 7, -4)[v % 3]
    if f == 0:
        lick(p, [(x - 14, y + 3), (x + 24 * k, y - 3), (x + 74 * k, y - 8 - up)], 23, .3)
        lick(p, [(x - 6, y - 4), (x + 14, y - 20), (x + 44 * k, y - 42 - up)], 13, .4)
        grit(p, (x + 82 * k, y - 26), 11, .4)
        grit(p, (x + 58 * k, y - 50 - up * .5), 8, 1.2)
        grit(p, (x + 94 * k, y - 4), 7, .2)
    elif f == 1:
        lick(p, [(x + 6, y + 2), (x + 58 * k, y - 3), (x + 122 * k, y - 16 - up)], 17, .9)
        lick(p, [(x + 12, y - 12), (x + 40, y - 34), (x + 82 * k, y - 50 - up)], 10, .9)
        if v % 3 != 1:
            bit(p, (x + 96 * k, y - 40 - up), 28, -.5, SLAB, WHT, 3.6, 4, thin=.6)
        grit(p, (x + 122 * k, y - 38), 11, .9, WHT if v % 3 == 1 else INK)
        grit(p, (x + 84 * k, y - 70), 9, 2.0)
        grit(p, (x + 136 * k, y - 8), 8, .2)
        grit(p, (x + 58 * k, y - 60), 6, 1.0)
    else:
        for y0, x0, x1, w, l in ((0, 70, 134, 7, 12), (-8, 44, 96, 5, 10), (-32, 58, 92, 5, 14)):
            p.stroke([(x + x0 * k, y + y0), (x + (x0 + x1) * .5 * k, y + y0 - l * .5), (x + x1 * k, y + y0 - l - up)], w, INK, .5, .5, .2, dry=.9)
        grit(p, (x + 138 * k, y - 32), 10, 1.8)
        grit(p, (x + 112 * k, y - 58), 11, .5, WHT)
        grit(p, (x + 96 * k, y - 76), 6, 1.2)
    return p


def start(f, v):
    """the scuff a foot leaves when he sets off to +x: a wide torn lick thrown back · it breaks up, a scrap of the floor
    turns over in it · hairs and grit (drawn on the ground, by the back foot)"""
    p = Page(216, 136, 2200 + 100 * v + f, (172, 98), 50)
    x, y = p.c
    R = p.rng.uniform
    k = 1 if v == 0 else .88
    if f == 0:
        lick(p, [(x + 12, y + 3), (x - 36, y + 3), (x - 96 * k, y - 12)], 25, .5)
        lick(p, [(x, y - 5), (x - 22, y - 22), (x - 58 * k, y - 46)], 13, .5)
        grit(p, (x - 96, y - 32), 10, .5)
        grit(p, (x - 74, y - 54), 7, 1.1)
    elif f == 1:
        lick(p, [(x - 22, y + 3), (x - 74, y), (x - 144 * k, y - 18)], 17, .95)
        lick(p, [(x - 18, y - 12), (x - 50, y - 36), (x - 94 * k, y - 54)], 10, .9)
        bit(p, (x - 104 * k, y - 38), 28, 2.5 + v, SLAB, WHT, 3.6, 4, thin=.6)
        for a, b, c in ((-132, -40, 11), (-92, -76, 8), (-150, -6, 8), (-60, -58, 6)):
            grit(p, (x + a * k, y + b), c, R(0, 3))
    else:
        for y0, x0, x1, w, l in ((1, -84, -152, 8, 12), (-10, -52, -104, 5, 12), (-34, -72, -106, 5, 14)):
            p.stroke([(x + x0 * k, y + y0), (x + (x0 + x1) * .5 * k, y + y0 - l * .4), (x + x1 * k, y + y0 - l)], w, INK, .5, .5, .2, dry=.9)
        for a, b, c, g in ((-150, -38, 10, INK), (-122, -66, 11, WHT), (-88, -84, 7, INK)):
            grit(p, (x + a * k, y + b), c, R(0, 3), g)
    return p


def stop(f, v):
    """he digs his heel in, still pushed to +x: two drag lines and what they plough up, flat and torn · it is flung on, a
    scrap turns over in it · hairs and grit"""
    p = Page(246, 160, 2400 + 100 * v + f, (96, 116), 50)
    x, y = p.c
    R = p.rng.uniform
    k = 1 if v == 0 else .9
    if f == 0:
        p.stroke([(x - 88, y + 2), (x - 30, y + 4), (x + 16, y + 1)], 13, INK, .8, .12, .12, dry=.3)
        p.stroke([(x - 62, y + 15), (x - 10, y + 16), (x + 26, y + 11)], 8, INK, .8, .12, .12, dry=.3)
        lick(p, [(x + 10, y + 4), (x + 40, y - 6), (x + 88 * k, y - 22)], 21, .4)
        lick(p, [(x + 10, y - 6), (x + 28, y - 28), (x + 54 * k, y - 60)], 14, .4)
        grit(p, (x + 92, y - 42), 10, .5)
        grit(p, (x + 70, y - 70), 8, 1.4)
    elif f == 1:
        p.stroke([(x - 76, y + 3), (x - 20, y + 4), (x + 8, y + 3)], 7, INK, .6, .3, .16, dry=.8)
        lick(p, [(x + 22, y + 3), (x + 66, y - 4), (x + 118 * k, y - 26)], 16, .9)
        lick(p, [(x + 22, y - 16), (x + 48, y - 44), (x + 84 * k, y - 72)], 10, .9)
        bit(p, (x + 100 * k, y - 52), 28, -.7 + v, SLAB, WHT, 3.6, 4, thin=.6)
        for a, b, c in ((122, -48, 11), (92, -88, 8), (130, -10, 8), (58, -76, 6)):
            grit(p, (x + a * k, y + b), c, R(0, 3))
    else:
        for y0, x0, x1, w, l in ((-2, 78, 128, 7, 14), (-14, 48, 92, 5, 14), (-50, 62, 90, 5, 16)):
            p.stroke([(x + x0 * k, y + y0), (x + (x0 + x1) * .5 * k, y + y0 - l * .4), (x + x1 * k, y + y0 - l)], w, INK, .5, .5, .2, dry=.9)
        for a, b, c, g in ((130, -46, 10, INK), (108, -76, 11, WHT), (76, -94, 7, INK)):
            grit(p, (x + a * k, y + b), c, R(0, 3), g)
    return p


def miss(f, v):
    """something missed him by a hair: the way it went, two torn strokes that part round him · hairs · specks"""
    p = Page(260, 200, 2600 + 100 * v + f, None, 80)
    c = p.c
    if f == 0:
        p.stroke([(c[0] - 116, c[1] - 26), (c[0] - 10, c[1] - 62), (c[0] + 116, c[1] - 44)], 20, INK, .7, .3, .08, dry=.4)
        p.stroke([(c[0] - 104, c[1] + 34), (c[0], c[1] + 66), (c[0] + 104, c[1] + 48)], 14, INK, .7, .3, .08, dry=.4)
        p.stroke([(c[0] - 60, c[1] - 46), (c[0] + 20, c[1] - 62), (c[0] + 96, c[1] - 48)], 7, COL, .6, .4, .06)
    elif f == 1:
        for y, x0, x1, w in ((-66, -40, 120, 9), (-50, -96, 60, 6), (56, -20, 112, 8), (70, -70, 40, 5)):
            p.stroke([(c[0] + x0, c[1] + y * .7), (c[0] + (x0 + x1) / 2, c[1] + y), (c[0] + x1, c[1] + y * .8)], w, INK if w != 6 else COL, .7, .3, .1, dry=.5)
    else:
        for y, x0, x1, w in ((-62, 60, 124, 6), (54, 50, 112, 5)):
            p.stroke([(c[0] + x0, c[1] + y), (c[0] + x1, c[1] + y * .84)], w, INK, .7, .3, .1)
    return p


def chip(f, v):
    """splinters of what was hit, as they broke: a plate, a splint, a corner, a black sliver · and a heavy drop"""
    p = Page(92, 84, 1100 + f, None, 24)
    if f == 4:
        glob(p, (p.c[0] + 6, p.c[1]), 0, 58, 26, COL, 4.6, 0, WHT)
        return p
    if f == 3:
        bit(p, p.c, 58, 0, SPLINT, INK, 2.4)
    else:
        bit(p, p.c, (56, 60, 48)[f], 0, (SLAB, SPLINT, CORNER)[f], (WHT, COL, WHT)[f], 4.4, 4, thin=(.9, 1.3, 1)[f])
    return p


def small(p, q):
    """Kept at q of its size: a drawing that is never seen large needs no more."""
    d = p.done
    p.c = (p.c[0] * q, p.c[1] * q)
    p.r *= q
    p.done = lambda k=1.0: d(k * q)
    return p


PIP = (     # a small knock: (which way it goes, the stroke across it: angle, how far off the middle, length)
    (-.3, 1.15, 26, 74),
    (.35, -1.3, 20, 82),
    (-.05, -.95, -14, 70),
)


def pip(f, v):
    """A small knock, one tone (no light in it): a short slap of a ragged brush · it is pulled out, a second one
    across it, off the middle · only the hairs of it · crumbs. Never a star."""
    p = Page(370, 330, 4600 + 100 * v + f, (155, 165))
    c = p.c
    t, a2, off, l2 = PIP[v]

    def slap(u0, u1, w, dry=0.0, core=1.0, hairs=((-.3, .08, -.1, .5), (.32, -.1, -.22, .46), (.02, 0, 0, .62))):
        """hairs that do not begin or end together, and the colour that lies on them"""
        def at(u, z):
            return (c[0] + math.cos(t) * u - math.sin(t) * z, c[1] + math.sin(t) * u + math.cos(t) * z)
        n = u1 - u0
        for z, b, e, k in hairs:
            p.stroke([at(u0 + b * n, 6 + z * w), at((u0 + u1) / 2, z * w - 4), at(u1 + e * n, z * w * .8)], w * k, INK,
                     press=[(0, .12), (.18, .7), (.45, 1), (.82, .96), (1, .5)], rough=.13, dry=dry, tines=2)
        if core > 0:
            p.stroke([at(u0 + .24 * n, 0), at((u0 + u1) / 2, -4), at(u1 - .1 * n, 0)], w * .62 * core, COL,
                     press=[(0, .1), (.3, .7), (.6, 1), (.92, .9), (1, .55)], rough=.13, dry=dry)

    def across(w, dry, k=1.0):
        q = (c[0] + math.cos(t) * off, c[1] + math.sin(t) * off)
        p.stroke([polar(q, t + a2 + math.pi, l2 * .72 * k), q, polar(q, t + a2, l2 * k)], w, INK, press=[(0, .1), (.3, .8), (.55, 1), (.8, .6), (1, .06)], rough=.1, dry=dry, tines=2)
    if f == 0:
        slap(-62, 70, 66)
    elif f == 1:
        across(27, .3, 1.15)
        slap(-82, 128, 62, .15)
        for a, r in ((.62, 112), (-.8, 104)):
            _drip(p, polar(c, t + a, r), t + a, 22, 14)
    elif f == 2:
        slap(24, 146, 48, .8, .5, ((-.42, 0, -.06, .3), (.38, -.12, -.2, .26)))
        across(13, .8, 1.35)
    else:
        for i, (a, r) in enumerate(((-.12, 150), (.6, 128), (-.9, 122), (2.8, 88))):
            _drip(p, polar(c, t + a, r), t + a + p.rng.uniform(-.8, .8), 24 - 4 * i, 14 - 2 * i)
    return p


WAD = (     # dabs of a full brush set side by side to one mass, the way the wind goes: (way, width); one is half of it, none starts or ends with the next
    (([(-66, 26), (-8, -2), (66, -30)], 80), ([(-46, -20), (-6, -44), (40, -62)], 46), ([(-20, 58), (24, 40), (62, 14)], 50)),
    (([(-58, 40), (0, 26), (58, -2)], 70), ([(-66, -8), (-14, -26), (58, -46)], 60), ([(-6, -48), (20, -60), (44, -66)], 26)),
    (([(-46, 62), (-6, 6), (22, -66)], 76), ([(4, 58), (40, 22), (60, -26)], 56), ([(-62, 14), (-44, -22), (-22, -50)], 42)),
    (([(-68, -14), (-4, -20), (62, -44)], 62), ([(-40, 30), (12, 24), (70, 2)], 68), ([(-52, 58), (-14, 62), (28, 56)], 30)),
)


def lump(f, v):
    """one wad of smoke or fire in the colour it is given, for anything that puffs along (Fx.blob): three dabs of a full brush side by
    side, one of them half of it, pressed flat in the middle and torn at both ends; it ran dry where two of them meet"""
    p = Page(260, 250, 7200 + 100 * v + f)
    x, y = p.c
    pr = [(0, .16), (.1, .62), (.3, 1), (.62, .96), (.86, .6), (1, .14)]
    W = [([(x + a * 1.06, y + b * 1.06) for a, b in q], w * 1.04) for q, w in WAD[v]]
    ink = [(0, .34), (.1, .7), (.3, 1), (.62, .97), (.86, .7), (1, .3)]
    for q, w in W:
        p.stroke([(a + 2, b + 3) for a, b in q], w + 21, INK, press=ink, rough=.1, dry=.08, tines=3, one=.3)
    for q, w in W:
        p.stroke(q, w, COL, press=pr, rough=.13, dry=.22, tines=3)
    q, w = W[0]
    d = math.atan2(q[2][1] - q[0][1], q[2][0] - q[0][0])
    for o, l0, l1, w0 in ((.34, -.36, .3, 9), (-.12, .1, .46, 5)):
        c = (q[1][0] - math.sin(d) * w * o, q[1][1] + math.cos(d) * w * o)
        p.stroke([(c[0] + math.cos(d) * 130 * l0, c[1] + math.sin(d) * 130 * l0), (c[0], c[1] + 2), (c[0] + math.cos(d) * 130 * l1, c[1] + math.sin(d) * 130 * l1)], w0, INK, press=[(0, .1), (.4, 1), (1, .05)], rough=.2, dry=.7)
    return p


def bite(f, v):
    """a blow he took bites into the picture from its edge (x = 0): one flat tone, a rough brush laid on hard and torn
    off · it dries · it is only hairs"""
    p = Page(190, 170, 5000 + 100 * v + f, (12, 85), 100)
    x, y = p.c
    R = p.rng.uniform
    m = -1 if v else 1
    if f == 0:
        for dy, l, w, t in ((0, 150, 62, 3), (-26, 112, 34, 7), (27, 124, 36, -5)):
            p.stroke([(x - 8, y + dy * m), (x + l * .5, y + (dy + t) * m), (x + l, y + (dy * .7 + t) * m)], w, COL, press=[(0, 1), (.35, .92), (.7, .55), (1, .02)], rough=.14, dry=.5, tines=3)
    elif f == 1:
        for dy, l, w in ((-31, 88, 17), (-9, 128, 25), (13, 104, 19), (34, 112, 15)):
            p.stroke([(x - 8, y + dy * m), (x + l * .5, y + dy * m), (x + l, y + dy * .8 * m)], w, COL, press=[(0, 1), (.4, .8), (1, .02)], rough=.16, dry=.9, tines=3)
    else:
        for dy, l, w in ((-28, 56, 9), (-4, 84, 11), (20, 62, 8), (36, 70, 7)):
            p.stroke([(x - 8, y + dy * m), (x + l, y + dy * .85 * m)], w, COL, press=[(0, 1), (.5, .7), (1, .02)], rough=.16, dry=.9)
    return p


# --- strokes along a path ------------------------------------------------------------------------------

def swing(f, v):
    """the smear of a blade: loaded · dry inside · split into hairs · wisps. Its outer edge (up) stays clean."""
    p = Page(STRIP_L, STRIP_H, 1300 + 100 * v + f)
    L, m = STRIP_L, STRIP_H / 2
    way = [(3, m), (L * .5, m), (L - 3, m)]
    if f == 0:
        pr = [(0, .02), (.12, .16), (.4, .56), (.7, .95), (.86, 1), (.95, .74), (1, .1)]
        p.stroke(way, 78, INK, press=pr, rough=.05, one=.7)
        p.stroke([(L * .10, m - 1), (L * .5, m - 2), (L * .965, m - 1)], 56, COL, press=pr, rough=.05, one=.7)
        p.stroke([(L * .34, m + 4), (L * .6, m + 6), (L * .9, m + 5)], 17, WHT, .5, .4)
    elif f == 1:
        pr = [(0, .02), (.14, .2), (.5, .7), (.8, 1), (.93, .8), (1, .12)]
        p.stroke(way, 74, INK, press=pr, rough=.07, one=.7)
        p.stroke([(L * .2, m - 6), (L * .55, m - 9), (L * .95, m - 5)], 38, COL, press=pr, rough=.08, one=.5)
        for i in range(9):
            y = m + p.rng.uniform(4, 34)
            x0 = L * p.rng.uniform(.02, .5)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.2, .46), y + p.rng.uniform(-3, 3))], p.rng.uniform(2.4, 6), OFF, .4, .5, n=40)
    elif f == 2:
        for i, y in enumerate((-30, -19, -6, 9, 24)):
            x0, x1 = L * p.rng.uniform(.22, .5), L * p.rng.uniform(.86, .99)
            p.stroke([(x0, m + y * .8), ((x0 + x1) / 2, m + y), (x1, m + y * .74)], (17, 13, 15, 10, 8)[i], COL if i == 1 else INK, .75, .22, .08, dry=.5)
    else:
        for i, y in enumerate((-29, -10, 14)):
            x0, x1 = L * p.rng.uniform(.6, .74), L * p.rng.uniform(.9, .99)
            p.stroke([(x0, m + y), (x1, m + y * .8)], (10, 7, 6)[i], COL if i == 1 else INK, .75, .25, .08)
    return p


def streak(f, v):
    """one speed line, thin where it comes from and fat where it goes: 3 hands"""
    p = Page(256, 40, 1700 + f)
    m = 20
    w = (30, 27, 32)[f]
    b = (0, -3, 3)[f]
    p.stroke([(2, m), (128, m + b), (254, m)], w, INK, press=[(0, .06), (.35, .34), (.75, .86), (.92, 1), (.98, .62), (1, .2)], rough=.07)
    for i in range(3 + f):
        x0 = p.rng.uniform(6, 90)
        y = m + p.rng.uniform(-8, 8)
        p.stroke([(x0, y), (x0 + p.rng.uniform(46, 110), y + b * .5)], p.rng.uniform(1.6, 3), OFF, .4, .5, n=30)
    return p


def cut(f, v):
    """a blade's line: the flash · the wound · it closes"""
    p = Page(320, 60, 1800 + f)
    L, m = 320, 30
    if f == 0:
        p.stroke([(2, m + 3), (L * .5, m - 3), (L - 2, m + 2)], 50, INK, .5, .5, .05)
        p.stroke([(L * .08, m + 2), (L * .5, m - 3), (L * .92, m + 1)], 35, COL, .5, .5, .05)
        p.stroke([(L * .18, m + 1), (L * .5, m - 3), (L * .82, m + 1)], 17, WHT, .5, .5, .05)
    elif f == 1:
        p.stroke([(3, m + 2), (L * .5, m - 2), (L - 3, m + 2)], 32, INK, .4, .6, .08, dry=.4, tines=2)
        p.stroke([(L * .16, m), (L * .45, m - 3), (L * .74, m)], 13, COL, .5, .5, .06)
    else:
        p.stroke([(L * .3, m - 6), (L * .7, m - 8), (L * .98, m - 3)], 12, INK, .5, .5, .1, dry=.8)
        p.stroke([(L * .1, m + 9), (L * .4, m + 6), (L * .62, m + 8)], 7, COL, .5, .5, .1)
    return p


def lash(f, v):
    """a trail behind something thrown: loaded · dry"""
    p = Page(256, 56, 1900 + f)
    m = 28
    pr = [(0, .04), (.3, .3), (.7, .8), (.9, 1), (.97, .7), (1, .16)]
    if f == 0:
        p.stroke([(2, m), (128, m), (254, m)], 50, INK, press=pr, rough=.06)
        p.stroke([(34, m), (140, m), (244, m)], 32, COL, press=pr, rough=.06)
    else:
        p.stroke([(2, m), (128, m), (254, m)], 44, INK, press=pr, rough=.1)
        p.stroke([(70, m - 4), (150, m - 5), (240, m - 2)], 17, COL, press=pr, rough=.1)
        for i in range(7):
            x0 = p.rng.uniform(0, 130)
            y = m + p.rng.uniform(-16, 16)
            p.stroke([(x0, y), (x0 + p.rng.uniform(50, 120), y)], p.rng.uniform(2, 4), OFF, .4, .5, n=30)
    return p


def hoop(f, v):
    """a piece of a ring: loaded · dry, always one stroke with a head and a torn end"""
    p = Page(256, 44, 2000 + f)
    m = 22
    if f == 0:
        p.stroke([(2, m), (128, m), (254, m)], 36, INK, press=[(0, .03), (.3, .4), (.7, .9), (.88, 1), (.97, .7), (1, .2)], rough=.08)
    else:
        for y, x0, w in ((-10, 60, 13), (2, 20, 12), (12, 110, 9)):
            p.stroke([(x0, m + y), (180, m + y * .9), (252, m + y * .5)], w, INK, .7, .2, .1, dry=.5)
    return p


def thrust(f, v):
    """something is driven straight through: a long wedge that breaks out into the point, its flanks rough · split down
    the middle · torn lengths of it · the point flies on"""
    p = Page(STRIP_L, STRIP_H, 5200 + 100 * v + f)
    L, m = STRIP_L, STRIP_H / 2
    R = p.rng.uniform
    b = -3 if v else 3
    if f == 0:
        pr = [(0, .03), (.2, .2), (.5, .46), (.74, .84), (.84, 1), (.9, .8), (1, .02)]
        p.stroke([(3, m + b), (L * .5, m - b), (L - 3, m)], 82, INK, press=pr, rough=.09)
        p.stroke([(L * .3, m), (L * .6, m - b), (L * .955, m)], 50, COL, press=[(0, .03), (.4, .4), (.76, 1), (.86, .8), (1, .02)], rough=.09)
        p.stroke([(L * .58, m - 3), (L * .72, m - 5), (L * .9, m - 1)], 13, WHT, .5, .5)
        for y, x0, x1 in ((-19, .3, .6), (21, .4, .7), (13, .06, .3)):
            p.stroke([(L * x0, m + y), (L * x1, m + y * .8)], 6.5, INK, .6, .3, .1)
    elif f == 1:
        for s0, w, x0, c in ((-1, 27, .1, INK), (1, 23, .24, INK)):
            p.stroke([(L * x0, m + 5 * s0), (L * .6, m + 15 * s0), (L * .97, m + 3 * s0)], w, c, press=[(0, .04), (.3, .4), (.76, 1), (1, .04)], rough=.12, dry=.4)
        p.stroke([(L * .44, m), (L * .7, m + b), (L * .93, m)], 15, COL, press=[(0, .04), (.6, 1), (1, .04)], rough=.12)
    elif f == 2:
        for y, x0, x1, w, c in ((-20, .3, .58, 11, INK), (-13, .62, .92, 15, INK), (2, .5, .82, 12, COL), (15, .7, .97, 13, INK), (22, .4, .62, 8, INK)):
            p.stroke([(L * x0, m + y), (L * (x0 + x1) / 2, m + y + R(-3, 3)), (L * x1, m + y * .8)], w, c, .6, .35, .12, dry=.6)
    else:
        for y, x0, x1, w, c in ((-11, .8, .96, 10, INK), (6, .72, .86, 7, COL), (15, .86, .985, 8, INK)):
            p.stroke([(L * x0, m + y), (L * x1, m + y * .8)], w, c, .6, .4, .12)
    return p


def bolt(f, v):
    """a link of lightning, written with a full brush in one go: every leg a stroke of its own, one leaned on, the next only
    touched, a hair torn off at the corner · another way through the same air · it dries up from the corners · crumbs.
    (Links are laid end to end: they begin and end in the middle, thin.)"""
    p = Page(256, 128, 5600 + 100 * v + f)
    m = 64
    k = (f + v) % 3
    #    corners, and how hard each leg is pressed
    C = (((0, 0), (78, -30), (60, 12), (168, 38), (150, -12), (256, 0)), ((0, 0), (52, 32), (44, -8), (134, -40), (126, 16), (212, 30), (256, 0)), ((0, 0), (110, 40), (92, -4), (176, -34), (162, 8), (256, 0)))[k]
    B = ((26, 9, 33, 8, 22), (17, 8, 31, 9, 25, 10), (34, 8, 23, 7, 19))[k]
    q = [(x, m + y) for x, y in C]

    def leg(i, g, col, cut=0.0, dry=0.0, sh=(0, 0), k=1.0):
        a, b = q[i], q[i + 1]
        d = (b[0] - a[0], b[1] - a[1])
        o = 0 if i == 0 else .05
        e = 0 if i == len(B) - 1 else .06
        a, b = (a[0] - d[0] * (o - cut) + sh[0], a[1] - d[1] * (o - cut) + sh[1]), (b[0] + d[0] * (e - cut) + sh[0], b[1] + d[1] * (e - cut) + sh[1])
        mid = ((a[0] + b[0]) / 2 - d[1] * .05, (a[1] + b[1]) / 2 + d[0] * .05)
        pr = [(0, .42), (.2, 1), (.6, .62), (1, .22)] if i % 2 == 0 else [(0, .5), (.5, .8), (1, .6)]
        p.stroke((a, mid, b), B[i] * k + 2 * g, col, press=pr, rough=.1, dry=dry, n=60)
    if f < 2:
        for i in range(len(B)):
            leg(i, 5.4, INK, sh=(1, 1.6))
        h = 2 if k != 2 else 0                                         # torn off at the corner after the heavy leg
        x, y = q[h + 1]
        s0 = 1 if y > m else -1
        p.stroke([(x - 8, y - 5 * s0), (x + 20, y + 7 * s0), (x + 44, y + 13 * s0)], 14, INK, .1, .9, .16, dry=.7)
        p.stroke([(x - 30, y + 4 * s0), (x - 14, y + 13 * s0), (x + 4, y + 22 * s0)], 8, INK, .2, .8, .16, dry=.6)
        for i in range(len(B)):
            leg(i, 0, COL, k=.86)
        for i in range(0, len(B), 2):
            if B[i] > 20:
                a, b = q[i], q[i + 1]
                p.stroke([(a[0] * .84 + b[0] * .16, a[1] * .84 + b[1] * .16 - 2), (a[0] * .3 + b[0] * .7, a[1] * .3 + b[1] * .7 - 1)], B[i] * .3, WHT, .3, .6, .16, dry=.3)
    elif f == 2:
        for i in range(0, len(B), 2):
            leg(i, 4, INK, .16, .9, k=.7)
            if i != 2 * v:
                leg(i, -2, COL, .2, .5, k=.7)
    else:
        for i in range(0, len(B), 2):
            leg(i, 0, INK if i != 2 else COL, .32, .9, k=.42)
    return p


def wave(f, v):
    """a piece of the wave that runs out over the floor, outer edge up: a rolling lip, solid in front and torn behind ·
    it breaks: gaps, a second line after it · short rags · crumbs"""
    p = Page(STRIP_L, 72, 6000 + 100 * v + f)
    L, m = STRIP_L, 36
    R = p.rng.uniform
    o = ((0, 0), (.06, .5), (-.05, .9))[v]
    if f == 0:
        pr = [(0, .03), (.1, .3), (.26 + o[0], .78), (.42, .6), (.62 + o[0], 1), (.82, .7), (.94, .5), (1, .04)]
        p.stroke([(4, m + 4), (L * .3, m - 4), (L * .66, m + 2), (L - 4, m - 1)], 46, INK, press=pr, rough=.1, one=.7)
        p.stroke([(L * .2, m - 6), (L * .5, m - 7), (L * .84, m - 5)], 14, COL, .4, .5, .14)
        for i in range(4):
            x0 = R(.08, .74)
            p.stroke([(L * x0, m + R(17, 25)), (L * (x0 + R(.06, .13)), m + R(15, 24))], R(5, 8), INK, .5, .5, .12)
    elif f == 1:
        for x0, x1, y, w in ((.02, .3 + o[0], -5, 23), (.36 + o[0], .73, -9, 28), (.8, .98, -5, 18)):
            p.stroke([(L * x0, m + y + 4), (L * (x0 + x1) / 2, m + y - 2), (L * x1, m + y + 1)], w, INK, .14, .75, .16, dry=.7, tines=2)
        p.stroke([(L * (.42 + o[0]), m - 10), (L * .66, m - 11)], 9, COL, .4, .5, .14)
        for x0, x1, y in ((.14, .3, 15), (.48, .62, 17), (.66, .78, 12)):
            p.stroke([(L * (x0 + o[0]), m + y), (L * (x1 + o[0]), m + y - 2)], 7, INK, .15, .8, .14, dry=.6)
    elif f == 2:
        for x0, x1, y, w, c in ((.05, .17, -9, 12, INK), (.26, .36, -2, 9, INK), (.44, .63, -12, 15, INK), (.7, .77, -3, 9, COL), (.84, .96, -10, 12, INK)):
            p.stroke([(L * (x0 + o[0] * .5), m + y), (L * (x1 + o[0] * .5), m + y + R(-3, 3))], w, c, .12, .85, .18, dry=.9)
    else:
        for x0, l, y, w, c in ((.1, .04, -12, 8, INK), (.34, .055, -8, 8, INK), (.55, .035, -14, 9, COL), (.82, .05, -9, 8, INK)):
            p.stroke([(L * (x0 + o[0]), m + y), (L * (x0 + l + o[0]), m + y - 1)], w, c, .15, .8, .16)
    return p


def gush(f, v):
    """rushes in from the edge of the sheet: three tongues off one loaded brush, fat at the edge (left), none as long as the next"""
    p = Page(256, 84, 6300 + f)
    a = ((-13, 250, 22), (7, 168, 34), (25, 112, 13)) if f == 0 else (((-20, 122, 16), (0, 252, 31), (22, 188, 17)) if f == 1 else ((-22, 150, 14), (-5, 92, 24), (16, 246, 27)))
    for y, l, w in a:
        p.stroke([(1, 42 + y), (l * .5, 42 + y * .7 + (f - 1) * 3), (l, 42 + y * .3)], w, INK, press=[(0, 1), (.2, .94), (.5, .56), (.8, .24), (1, .03)], rough=.12, dry=.6, tines=2)
    return p


def shot(f, v):
    """what is thrown at you: a wet clot, never the same outline twice, ragged behind where the air tears at it (it flies to +x).
    Radius 1 = the ball that hits."""
    p = Page(132, 92, 6400 + f, (84, 46), 30)
    x, y = p.c
    T = ((-70, -11, -58, 8, -44, 17), (-60, -4, -74, 7, -40, -18), (-50, -16, -72, -2, -56, 14))[f]
    for g, col in ((5, WHT), (0, COL)):
        p.blot((x, y), 30 + g, col, .07, .97, .4 * f)
        for i in range(3):
            tx, ty = T[2 * i], T[2 * i + 1]
            p.stroke([(x + 4, y + ty * .5), (x + tx * .55, y + ty * .9), (x + tx, y + ty)], (34, 26, 17)[i] + 2 * g, col, press=[(0, 1), (.4, .72), (1, .04)], rough=.12, dry=.5 if g == 0 else 0)
    p.stroke([(x - 8, y - 15 + f), (x + 6, y - 17), (x + 16, y - 9)], 8, WHT, .3, .6, .14)
    p.stroke([(x - 14, y + 19), (x + 4, y + 22 + f), (x + 19, y + 14)], 7, INK, .3, .6, .16, dry=.4)
    return p


def daze(f, v):
    """it does not know where it is: a squiggle scribbled over the head without lifting the brush, wide at the top, to and fro and
    narrower down to the skull, every sweep pressed differently, and a crumb it shook loose"""
    p = Page(164, 124, 6500 + f, (82, 70), 50)
    x, y = p.c
    SWEEP = ((-38, -27, 46, -34), (-30, -12, 36, -19), (-13, 2, 27, -5), (-9, 13, 10, 9)), ((-47, -31, 34, -26), (-37, -17, 28, -10), (-24, -3, 17, 3), (-6, 11, 12, 13)), ((-35, -35, 41, -27), (-41, -20, 30, -14), (-19, -4, 31, 0), (-12, 12, 6, 11))
    q = []
    for a, b, c, d in SWEEP[f]:                                             # over to the right in a flat bow, back on a slant to where the next one starts
        q += [(x + a, y + b), (x + a + (c - a) * .5, y + (b + d) * .5 - 5), (x + c, y + d)]
    q.append((x + (3, -2, 5)[f], y + 24))
    P = [q[0]]
    for i in range(1, len(q) - 1):                                           # rounded at the turns
        A, B, C = q[i - 1], q[i], q[i + 1]
        k = .22 if i % 3 != 1 else .45
        P += [(B[0] + (A[0] - B[0]) * k, B[1] + (A[1] - B[1]) * k), (B[0] * .88 + (A[0] + C[0]) * .06, B[1] * .88 + (A[1] + C[1]) * .06), (B[0] + (C[0] - B[0]) * k, B[1] + (C[1] - B[1]) * k)]
    P.append(q[-1])
    for i in range(0, len(P) - 3, 4):
        e = P[i:i + 6]
        w = (12, 6, 10, 5, 9, 4, 8, 6)[(i // 4 + 3 * f) % 8]
        p.stroke(e, w, INK, press=[(0, .7), (.5, 1), (1, .6)] if i + 6 < len(P) else [(0, .8), (1, .05)], rough=.14, dry=.25, n=40)
    for dx, dy, s0 in (((-56, -12, 13), (-46, 4, 8)), ((52, -12, 13), (44, 6, 8)), ((-58, -34, 10), (52, 2, 13)))[f]:
        grit(p, (x + dx, y + dy), s0, f, INK)
    return p


def rank(f, v):
    """what the leader of a pack wears over the head: a crown slapped down with four touches of the brush"""
    p = Page(136, 124, 6600 + f, (68, 66), 34)
    x, y = p.c
    d = (0, 3, -3)[f]
    T = [([(x - 21, y + 20), (x - 27, y + 2), (x - 35 + d, y - 17)], 19), ([(x + 20, y + 20), (x + 25, y + 2), (x + 37 + d, y - 22)], 21), ([(x - 1, y + 20), (x - 1, y - 8), (x - 6 + d, y - 38)], 27)]
    band = [(x - 31, y + 19), (x, y + 24), (x + 31, y + 17 - d * .4)]
    pr = [(0, .8), (.3, 1), (.7, .6), (1, .08)]
    for q, w in T:
        p.stroke([(a + 1.5, b + 3) for a, b in q], w + 13, INK, press=pr, rough=.1)
    p.stroke([(a + 1.5, b + 4) for a, b in band], 29, INK, .1, .25, .1)
    for q, w in T:
        p.stroke(q, w, COL, press=pr, rough=.12, dry=.15)
    p.stroke(band, 15, COL, .1, .3, .12, dry=.3)
    p.stroke([(x - 7 + d * .4, y - 12), (x - 5, y + 12)], 6, WHT, .3, .6, .16)
    return p


def dab(f, v):
    """one count of something on a body: a dab of the brush, a short cut of it (second drawing)"""
    p = Page(84, 84, 6700 + 10 * v + f, None, 20)
    x, y = p.c
    t = (.5, -.4, .1, .9)[v]
    d = (math.cos(t) * 13, math.sin(t) * 13)
    if f == 0:
        p.stroke([(x - d[0], y - d[1]), (x + d[1] * .2, y - d[0] * .2), (x + d[0] * 1.3, y + d[1] * 1.3)], 33, INK, press=[(0, .5), (.25, 1), (.6, .8), (1, .2)], rough=.16, dry=.2)
    else:
        p.stroke([(x - 11 + v, y + 25), (x - 2, y + 2), (x + 13 - v, y - 25)], 17, INK, press=[(0, .3), (.25, 1), (.6, .7), (1, .1)], rough=.14, dry=.3)
    return p


KEEP = (.68, .68, .6, .5, .42)                      # a kill is over so fast that its last drawings may be small

# --- an enemy's red areas (src/game/telegraph.gd): painted in ONE tone each, so only their shapes count here ------------------

def rim(f, v):
    """the line round the area, once round: set down heavy, drawn thin, dry where it comes home. Its upper side is the true edge."""
    p = Page(620, 26, 2600 + f)
    pr = [[(0, .1), (.03, .8), (.16, 1), (.42, .62), (.66, .8), (.88, .5), (.97, .42), (1, .05)],
          [(0, .1), (.04, .9), (.24, .84), (.5, 1), (.72, .58), (.9, .62), (.98, .3), (1, .05)],
          [(0, .1), (.02, .7), (.12, .9), (.34, 1), (.58, .64), (.8, .74), (.93, .46), (1, .05)]][f]
    x = np.linspace(0, 1, 160)
    m = 3
    hw = np.interp(x, *zip(*pr))
    hw = np.convolve(np.pad(hw, m, mode="edge"), np.ones(2 * m + 1) / (2 * m + 1), "valid")
    top = 1.4 + 1.1 * (1 + noise1(p.rng, 160, 9)) * .6
    low = top + 19 * hw * (1 + .13 * noise1(p.rng, 160, 5) + .07 * noise1(p.rng, 160, 2))
    X = x * p.w
    p.poly(np.vstack([np.c_[X, top], np.c_[X, low][::-1]]), INK)
    for x0, l in ((.7, .2), (.78, .17), (.86, .1), (.3, .09), (.48, .07)):      # the hair of the brush lets paper through
        x0 += p.rng.uniform(-.03, .03)
        i = int(x0 * 159)
        y = top[i] + (low[i] - top[i]) * p.rng.uniform(.4, .75)
        p.stroke([(x0 * p.w, y), ((x0 + l) * p.w, y + p.rng.uniform(-1, 1))], 2.6, OFF, .4, .6, n=40)
    return p


def _gaps(p, n, x0, x1, y0, y1, l, w, col=OFF):
    """where the brush ran dry: thin slits along the way it went"""
    for i in range(n):
        x = p.rng.uniform(x0, x1)
        y = y0 + (y1 - y0) * ((i + p.rng.uniform(.1, .9)) / n)
        ln = p.rng.uniform(.5, 1) * l
        p.stroke([(x, y), (x + ln / 2, y + p.rng.uniform(-1.5, 1.5)), (x + ln, y)], p.rng.uniform(.5, 1) * w, col, .45, .55, n=40)


def tide(f, v):
    """the paint that runs outward until the blow falls: its upper side is the front, torn; below it goes to the middle."""
    p = Page(560, 132, 2620 + f)
    n = 220
    x = np.linspace(0, 1, n)
    y = 9 + 5 * noise1(p.rng, n, 11) + 3.4 * noise1(p.rng, n, 4)
    y = np.clip(y, 1.5, None)
    y[-12:] = np.linspace(y[-12], y[0], 12)
    p.poly(np.vstack([np.c_[x * p.w, y], [[p.w, p.h], [0, p.h]]]), COL)
    _gaps(p, 9, 0, p.w * .82, 13, 72, 120, 4.2)
    for i in range(9):                                  # hairs of the brush that ran ahead
        a = p.rng.uniform(.04, .84) * p.w
        p.stroke([(a, p.rng.uniform(3, 7)), (a + p.rng.uniform(26, 70), p.rng.uniform(2, 6))], 3.4, COL, .3, .6, n=30)
    return p


def gust(f, v):
    """the same down a lane: the whole width, its front torn into points that stay inside the lane's round end."""
    p = Page(420, 104, 2640 + f)
    n = 90
    k = 9
    h = p.h / 2
    end = lambda y: p.w - h + math.sqrt(max(h * h - (y - h) ** 2, 0))       # how far the lane goes at this height
    tips = [(end(p.h * (i + .5) / k) - p.rng.uniform(1, 26) * (i % 2 + .25), p.h * (i + .5) / k) for i in range(k)]
    root = [(end(p.h * i / k) - p.rng.uniform(42, 88), p.h * i / k) for i in range(1, k)]
    front = [(p.w * .74, 3)]
    for i in range(k):
        front.append(tips[i])
        if i < k - 1:
            front.append(root[i])
    front.append((p.w * .74, p.h - 3))
    x = np.linspace(0, .74, n)
    up = np.c_[x * p.w, 2.5 + 1.6 * (1 + noise1(p.rng, n, 6))]
    dn = np.c_[x * p.w, p.h - 2.5 - 1.6 * (1 + noise1(p.rng, n, 6))]
    p.poly(np.vstack([up, front, dn[::-1]]), COL)
    _gaps(p, 9, p.w * .1, p.w * .5, 12, p.h - 12, 150, 4)
    return p


def pen(f, v):
    """one short stroke of the pen: set down, drawn, lifted (a mark inside an area)"""
    p = Page(150, 26, 2660 + v)
    b = (3, -3, 0)[v]
    p.stroke([(4, 13 + b), (75, 13 - b), (146, 13 + b * .6)], 19, INK, press=[(0, .3), (.14, .95), (.4, 1), (.78, .55), (1, .06)], rough=.09, dry=.3 if v == 2 else .16)
    return p


def who(f, v):
    """whose area it is, painted on the floor: splashed slime · a target · a curse · the way it will run"""
    p = Page(150, 150, 2680 + v, r=66)
    x, y = p.c
    P = lambda *q: [(x + a, y + b) for a, b in q]
    if v == 0:                                          # it lands here: a splash with drops
        p.flare((x, y + 4), 52, 9, INK, .62, 0, None, rough=.2, rot=.3, sq=.8)
        for a, r, k in ((-150, 60, 7), (-62, 58, 9), (-20, 62, 6), (38, 58, 7), (150, 60, 8)):
            q = polar((x, y + 4), math.radians(a), r)
            p.blot((q[0], y + 4 + (q[1] - y - 4) * .85), k, INK, .14)
        p.stroke(P((-20, 2), (-4, -8), (14, -6)), 8, OFF, .3, .5, n=30)
    elif v == 1:                                        # a target drawn in one go
        p.stroke([(x + math.cos(t) * r * 1.02, y + math.sin(t) * r) for t, r in zip(np.radians(np.linspace(-120, 262, 26)), np.linspace(38, 35, 26))], 12, INK, .06, .2, .07, .2, n=140)
        for a in (0, 90, 180, 270):
            p.dash(math.radians(a + p.rng.uniform(-4, 4)), 22, 64, 13, INK, head=.2, tail=.6)
        p.blot((x, y), 7.5, INK, .12)
    elif v == 2:                                        # a crooked sun: an eye that is wide open
        for i in range(9):
            a = TAU * i / 9 + p.rng.uniform(-.08, .08)
            p.dash(a, 38, 62 + (i % 2) * 6, 13, INK, head=.15, tail=.7, bend=.12)
        p.stroke(P((-34, 3), (-18, -16), (2, -21), (22, -14), (35, 3), (18, 17), (-2, 21), (-20, 15), (-33, 2)), 9, INK, .05, .1, .06, n=120)
        p.blot((x, y), 11, INK, .1)
    else:                                               # a hoof's push: two strokes that meet
        p.stroke(P((-30, -44), (0, -26), (34, 0)), 21, INK, .2, .16, .07, .2)
        p.stroke(P((-34, 46), (-2, 26), (34, 1)), 21, INK, .2, .16, .07, .2)
    return p


def heal(f, v):
    """What mends him, on the floor, 1 = its radius: a fat heart, green, that will not keep quite still."""
    p = Page(76, 76, 900 + f, None, 27)
    x, y = p.c
    a, b = ((1, 1), (1.05, .95), (.96, 1.04))[f]
    o = [(x + u * 27 * a, y + w * 27 * b) for u, w in ((0, -.46), (.3, -.86), (.74, -.84), (1, -.42), (.9, .08), (.5, .54), (0, 1), (-.5, .54), (-.9, .08), (-1, -.42), (-.74, -.84), (-.3, -.86))]
    c = np.concatenate([curve(o[0:7], 40), curve(o[6:] + o[:1], 40)])
    p.poly_ink([tuple(q) for q in c], COL, 6)
    p.stroke([(x - 17 * a, y - 6 * b), (x - 15 * a, y - 14 * b), (x - 8 * a, y - 16 * b)], 6, WHT, .3, .4, n=20)
    return p


def shade(f, v):
    """The shadow of whatever is off the floor, 1 = half its width: a brush that was nearly dry, laid down flat a few times. One tone
    (Brush.shade gives it its colour and says how thin it is)."""
    p = Page(250, 110, 930, None, 108)
    x, y = p.c
    for dy, l, w, bow in ((-23, 70, 19, -3), (23, 74, 18, 3), (-11, 95, 25, -2), (12, 96, 24, 2), (0, 106, 27, 0)):
        s = 1 if dy >= 0 else -1
        p.stroke([(x - l * s, y + dy + bow * .4), (x - l * .3 * s, y + dy + bow), (x + l * .4 * s, y + dy + bow), (x + l * s, y + dy)], w, INK, press=[(0, .1), (.06, .62), (.16, .94), (.6, 1), (.88, .84), (.96, .5), (1, .1)], rough=.08, dry=.2, tail=.6, n=90)
    return p


BOOK = {                                             # name: (drawing, frames, hands, strip?)
    "burst": (burst, 5, 3, False),
    "bloom": (lambda f, v: small(bloom(f, v), .8), 5, 2, False),
    "boom": (lambda f, v: small(boom(f, v), .76), 5, 2, False),
    "popsoft": (lambda f, v: small(pop_soft(f, v), KEEP[f]), 5, 3, False),
    "pophard": (lambda f, v: small(pop_hard(f, v), KEEP[f]), 5, 3, False),
    "poprag": (lambda f, v: small(pop_rag(f, v), KEEP[f]), 5, 2, False),
    "popbig": (lambda f, v: small(pop_big(f, v), KEEP[f] + .1), 5, 2, False),
    "dust": (dust, 3, 3, False),
    "start": (start, 3, 2, False),
    "stop": (stop, 3, 2, False),
    "miss": (miss, 3, 2, False),
    "chip": (chip, 5, 1, False),
    "swing": (swing, 4, 2, True),
    "streak": (streak, 3, 1, True),
    "cut": (cut, 3, 1, True),
    "lash": (lash, 2, 1, True),
    "hoop": (hoop, 2, 1, True),
    "pip": (lambda f, v: small(pip(f, v), .5), 4, 3, False),
    "lump": (lambda f, v: small(lump(f, v), .5), 1, 4, False),
    "bite": (lambda f, v: small(bite(f, v), .8), 3, 2, False),
    "thrust": (thrust, 4, 2, True),
    "bolt": (bolt, 4, 3, True),
    "wave": (wave, 4, 3, True),
    "gush": (gush, 3, 1, True),
    "shot": (shot, 3, 1, False),
    "daze": (daze, 3, 1, False),
    "rank": (rank, 3, 1, False),
    "dab": (dab, 2, 4, False),
    "rim": (rim, 3, 1, True),
    "tide": (tide, 3, 1, True),
    "gust": (gust, 3, 1, True),
    "pen": (pen, 1, 3, True),
    "who": (who, 1, 4, False),
    "heal": (heal, 3, 1, False),
    "shade": (shade, 1, 1, False),
}
