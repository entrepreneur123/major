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


COMMAS = (   # an area: (begins at, sweep, radius there, radius at its end, width, second colour?)
    ((-30, 118, 74, 124, 42, 1), (98, 66, 86, 122, 23, 0), (176, 104, 78, 126, 34, 1), (290, 40, 92, 116, 17, 0)),
    ((150, 122, 74, 124, 42, 1), (284, 50, 90, 118, 19, 0), (346, 96, 80, 126, 32, 1), (92, 46, 86, 120, 24, 0)),
)


def bloom(f, v):
    """An area goes off, seen from above: two fat turns of the brush · thrown open: four commas of unequal weight, thick
    where they begin, torn where they fly out · wider, thinner, drawn anew · only their tails · chips."""
    p = Page(320, 320, 300 + 100 * v + f)
    c = p.c
    R = p.rng.uniform

    def comma(a0, sw, r0, r1, w, col, dry, line=True):
        q = [polar(c, math.radians(a0 + sw * i / 6), r0 + (r1 - r0) * (i / 6) ** 1.5) for i in range(7)]
        p.stroke(q, w, col, press=[(0, .3), (.12, .86), (.3, 1), (.58, .66), (.82, .3), (1, .03)], rough=.055, dry=dry, tines=0 if dry < .3 else 3, line=INK if line and col == COL else None, lw=6)
    ways = COMMAS[v]
    if f == 0:
        a = ways[0][0]
        comma(a + 176, 130, 40, 62, 27, INK, 0)
        comma(a, 168, 36, 66, 42, COL, 0)
    elif f in (1, 2):
        g = f - 1
        for a, sw, r0, r1, w, two in ways[::-1]:
            comma(a + 9 * g, sw, r0 + 13 * g, r1 + 12 * g, w * (1 - .27 * g), COL if two else INK, (.12 if two else .4) + .2 * g)
            if two:
                comma(a + 9 * g + 9, sw * .5, r0 + 13 * g - 4, r0 + 13 * g + 8, w * (.27 - .06 * g), WHT, 0, False)
        for i, k in enumerate((0, 2, 1)):
            a, sw, _, r1, _, _ = ways[k]
            a = math.radians(a + sw + 9 * g + 14)
            _drip(p, polar(c, a, r1 + 14 + 6 * g), a + 1.1, 24 - 5 * i, 14 - 3 * i, COL if i == 1 else INK)
    elif f == 3:
        for a, sw, r0, r1, w, two in ways:
            comma(a + sw * .5 + 16, sw * .56, (r0 + r1) / 2 + 18, r1 + 20, w * .46, COL if two else INK, .6)
            t = math.radians(a + sw + 34)
            _drip(p, polar(c, t, r1 + 16), t + R(.6, 1.4), 8 + w * .3, 5 + w * .2, INK)
    else:
        for i, (a, sw, r0, r1, w, two) in enumerate(ways):
            if i % 2 == 0:
                comma(a + sw + 10, 17, 132, 142, 9, INK, .6)
            t = math.radians(a + sw + 44)
            _drip(p, polar(c, t, r1 + 20), t + R(0, 3), 6 + w * .2, 4 + w * .14, COL if i == 2 else INK, 3.6)
    return p


def boom(f, v):
    """an explosion: flash · fire · smoke round the fire · the smoke parts · last puffs"""
    p = Page(340, 340, 500 + 100 * v + f)
    c = p.c
    T = _turn(c, (.2, -.7)[v % 2], 1 if v % 2 == 0 else -1)

    def thrown(rays, dry):
        for a, r0, r1, w in rays:
            q = [T(math.cos(a + b) * k, math.sin(a + b) * k, 0)[:2] for b, k in ((0, r0), (.08, (r0 + r1) / 2), (.03, r1))]
            p.stroke(q, w, INK, press=[(0, .8), (.35, 1), (.7, .5), (1, .05)], rough=.1, dry=dry)
    if f == 0:
        thrown(((-.5, 40, 158, 40), (-.95, 40, 122, 22), (2.75, 40, 128, 27), (.95, 40, 92, 15)), .3)
        billow(p, [T(-4, -8, 62), T(46, 26, 31), T(-52, 30, 24), T(40, -44, 17)], 7, (), COL)
        p.stroke([T(-30, 14, 0)[:2], T(-20, -26, 0)[:2], T(18, -36, 0)[:2]], 21, WHT, .2, .7, .08)
    elif f == 1:
        thrown(((-.42, 90, 168, 25), (-.72, 90, 148, 14), (2.9, 90, 150, 17), (1.75, 80, 132, 12)), .5)
        billow(p, [T(-8, -22, 78), T(62, 28, 47), T(-66, 44, 38), T(84, -34, 25), T(-10, 82, 27), T(-96, 10, 16)], 7, ((0, 170, 300), (1, -40, 90), (2, 80, 210)), COL)
        # the middle is too bright to see
        for x, y, r in ((0, -8, 40), (34, 14, 24), (-26, 22, 19)):
            p.blot(T(x, y, 0)[:2], r, WHT, .07)
    elif f == 2:
        T = _turn(c, (.3, -.9)[v % 2], 1 if v % 2 == 0 else -1)
        billow(p, [T(34, -26, 76), T(-44, -34, 58), T(-58, 36, 48), T(20, 56, 54), T(82, 32, 38), T(108, -46, 24)], 7, ((0, -60, 70), (1, 150, 290), (3, 30, 150), (2, 110, 240)))
        # what still burns inside
        billow(p, [T(2, -4, 33), T(32, 16, 19), T(-24, 22, 14)], 5.5, (), COL)
        p.stroke([T(-14, 6, 0)[:2], T(-8, -16, 0)[:2], T(12, -20, 0)[:2]], 10, WHT, .2, .7, .08)
        for a, r0, r1, w in ((-.75, 132, 164, 14), (-.42, 138, 156, 9), (1.5, 124, 152, 12), (2.7, 126, 148, 11), (3.5, 122, 138, 8)):
            p.dash(a + v, r0, r1, w, INK, tail=.9)
    elif f == 3:
        T = _turn(c, (.3, -.9)[v % 2], 1 if v % 2 == 0 else -1)
        billow(p, [T(72, -58, 50), T(116, -32, 30), T(56, -104, 24)], 6.5, ((0, 160, 330), (1, -40, 80)))
        billow(p, [T(-76, -40, 38), T(-108, -14, 24)], 6, ((0, 170, 330),), COL)
        billow(p, [T(-34, 84, 42), T(10, 104, 25), T(-74, 78, 18)], 6, ((0, 60, 210),))
        billow(p, [T(88, 56, 19), T(110, 44, 12), T(78, 76, 9)], 5.5, (), COL)
        for a, r0, r1, w in ((-.6, 144, 166, 10), (1.2, 136, 152, 8), (3.0, 140, 158, 9)):
            p.dash(a + v, r0, r1, w, INK, tail=.9)
    else:
        T = _turn(c, (.3, -.9)[v % 2], 1 if v % 2 == 0 else -1)
        billow(p, [T(104, -86, 20), T(127, -74, 12), T(84, -98, 9)], 5, ())
        billow(p, [T(-46, 118, 15), T(-26, 124, 10)], 5, ())
        for x, y, r, a0, a1 in ((-118, -56, 26, 150, 370), (112, 44, 17, 200, 400), (40, -132, 14, 170, 380)):
            q = T(x, y, r)
            p.stroke(ring_pts(q[:2], r, a0, a1), 6.5, INK, .4, .6, dry=.5)
    return p


def _turn(c, a, m=1):
    """Places a lump (x, y, r) round c: turned by a, m = -1: its mirror image."""
    ca, sa = math.cos(a), math.sin(a)
    return lambda x, y, r: (c[0] + x * ca - y * m * sa, c[1] + x * sa + y * m * ca, r)


def billow(p, lumps, lw=6.0, curls=(), fill=WHT):
    """Smoke: a few lumps of very different size run together in one contour, heavier below; curls = (lump, from, to)."""
    for x, y, r in lumps:
        p.blot((x + lw * .3, y + lw * .45), r + lw * .9, INK, .05, .94)
        p.blot((x, y), r + lw * .9, INK, .05, .94)
    for x, y, r in lumps:
        p.blot((x, y), r, fill, .05, .94)
    for i, a0, a1 in curls:
        x, y, r = lumps[i]
        p.stroke(ring_pts((x, y), r * .64, a0, a1, .94), lw, INK, .35, .7, n=40)


def puff(f, v):
    """a body bursts: it splashes out, further to one side · one rolling puff, big and small lumps · it parts: a big
    piece, a small one, open curls · the last curls"""
    p = Page(320, 320, 700 + 100 * v + f)
    c = p.c
    t = (-.4, .9, 2.4)[v % 3]
    m = (1, -1, 1)[v % 3]
    T = _turn(c, t, m)
    if f == 0:
        for x, y, r in ((6, 0, 56), (50, -24, 38), (-40, 26, 36), (26, 46, 30), (-34, -34, 26), (84, -8, 18)):
            p.blot(T(x, y, 0)[:2], r, INK, .12)
        for a, r0, r1, w in ((-.62, 50, 132, 34), (-.12, 60, 116, 22), (2.75, 40, 112, 30)):
            p.dash(t + a * m, r0, r1, w, INK, head=.1, tail=.9, bend=.12 * m)
        for a, r, k in ((-.34, 134, 8), (-.9, 124, 5), (2.3, 104, 7), (1.2, 98, 5)):
            p.blot(polar(c, t + a * m, r), k, INK, .2)
    elif f == 1:
        billow(p, [T(24, -14, 66), T(-46, -28, 46), T(-34, 42, 42), T(42, 54, 32), T(86, 18, 24), T(-88, 8, 20)], 6.5, ((0, -70, 60), (1, 150, 290), (2, 70, 200)))
        for a, r0, r1, w in ((-.55, 104, 134, 13), (-.2, 116, 134, 8), (2.3, 106, 126, 11), (3.6, 112, 126, 8)):
            p.dash(t + a * m, r0, r1, w, INK, tail=.9)
    elif f == 2:
        billow(p, [T(56, -42, 44), T(94, -16, 27), T(38, -84, 20)], 6, ((0, 170, 340), (1, -30, 90)))
        billow(p, [T(-62, 40, 32), T(-94, 22, 19)], 5.6, ((0, 60, 220),))
        for x, y, r, a0, a1 in ((-52, -62, 27, 150, 380), (28, 78, 21, 20, 230)):
            q = T(x, y, r)
            p.stroke(ring_pts(q[:2], r, a0, a1), 7, INK, .4, .6, dry=.35)
    else:
        billow(p, [T(96, -62, 17), T(114, -48, 10)], 4.6, ())
        for x, y, r, a0, a1 in ((-86, 62, 20, 60, 280), (-74, -88, 15, 170, 390), (58, 98, 12, 10, 220)):
            q = T(x, y, r)
            p.stroke(ring_pts(q[:2], r, a0, a1), 5.6, INK, .4, .6, dry=.5)
    return p


def dust(f, v):
    """kicked up by a foot, thrown back to -x: a low puff · bigger and torn · a curl"""
    p = Page(150, 130, 900 + 100 * v + f, (92, 78), 50)
    c = p.c
    if f == 0:
        m = 1 if v % 2 == 0 else .86
        billow(p, [(c[0] - 14, c[1] - 4 * m, 21 * m), (c[0] + 9, c[1] + 6, 14), (c[0] - 34, c[1] + 8, 10 + 3 * (v % 2))], 4.8, ((0, 170, 340),))
    elif f == 1:
        k = v % 2
        billow(p, [(c[0] - 28, c[1] - 10 + 4 * k, 24 - 3 * k), (c[0] - 2, c[1] - 16 + 14 * k, 17), (c[0] - 52, c[1] + 6, 13 + 3 * k), (c[0] - 8, c[1] + 8, 13 - 2 * k)], 4.8, ((0, 150, 320), (1, -60, 60)))
        p.stroke(ring_pts((c[0] + 26, c[1] + 2), 10, 170, 390), 5, INK, .4, .6)
    else:
        p.stroke(ring_pts((c[0] - 40, c[1] - 14), 22, 150, 390), 7, INK, .4, .6, dry=.5)
        p.stroke(ring_pts((c[0] + 4, c[1] + 2), 11, 200, 400), 5.5, INK, .4, .6)
    return p


def start(f, v):
    """the scuff a foot leaves when he sets off to +x: thrown back · torn · specks (drawn on the ground, by the back foot)"""
    p = Page(200, 136, 2200 + 100 * v + f, (156, 96), 50)
    c = p.c
    if f == 0:
        p.stroke([(c[0], c[1] + 4), (c[0] - 40, c[1] + 2), (c[0] - 84, c[1] - 12)], 17, INK, .1, .8, .1, dry=.6)
        p.dash(math.pi + .62, 10, 52, 10, INK, tail=.85)
    elif f == 1:
        billow(p, [(c[0] - 40, c[1] - 9, 19), (c[0] - 22, c[1] + 2, 12), (c[0] - 64, c[1] - 6, 13), (c[0] - 82, c[1] - 14, 7)], 4.6, ((0, 170, 330),))
        for a, r0, r1 in ((.2, 82, 118), (.5, 66, 98), (.84, 46, 70)):
            p.dash(math.pi + a + p.rng.uniform(-.05, .05), r0, r1, 6.5, INK, tail=.8)
    else:
        p.stroke(ring_pts((c[0] - 66, c[1] - 20), 17, 160, 380), 6, INK, .4, .6, dry=.5)
        for i in range(4):
            a = math.pi + p.rng.uniform(.1, .8)
            p.drop(polar(c, a, p.rng.uniform(86, 128)), a, 9, 5, INK)
    return p


def stop(f, v):
    """he digs his heel in, still pushed to +x: two drag lines and what they plough up · it billows · a curl"""
    p = Page(216, 150, 2400 + 100 * v + f, (96, 102), 50)
    c = p.c
    if f == 0:
        p.stroke([(c[0] - 86, c[1] + 2), (c[0] - 30, c[1] + 4), (c[0] + 16, c[1] + 1)], 12, INK, .8, .12, .1)
        p.stroke([(c[0] - 60, c[1] + 15), (c[0] - 10, c[1] + 16), (c[0] + 26, c[1] + 11)], 8, INK, .8, .12, .1)
        p.dash(-.5, 24, 62, 12, INK, tail=.8)
        p.dash(-.12, 30, 76, 10, INK, tail=.8)
        p.dash(-.95, 22, 50, 9, INK, tail=.8)
    elif f == 1:
        p.stroke([(c[0] - 74, c[1] + 3), (c[0] - 20, c[1] + 4)], 6, INK, .6, .3, .12, dry=.6)
        billow(p, [(c[0] + 38, c[1] - 12, 22), (c[0] + 14, c[1] - 1, 14), (c[0] + 64, c[1] - 2, 13), (c[0] + 82, c[1] - 12, 7)], 4.8, ((0, 190, 360),))
        for i in range(3):
            a = -.25 - .3 * i
            p.drop(polar(c, a, p.rng.uniform(86, 104)), a, 10, 6, INK)
    else:
        p.stroke(ring_pts((c[0] + 52, c[1] - 14), 20, -200, 40), 6.5, INK, .4, .6, dry=.5)
        p.stroke(ring_pts((c[0] + 84, c[1] - 24), 9, -190, 20), 5, INK, .4, .6)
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
    """splinters of what was hit"""
    p = Page(72, 72, 1100 + f, None, 24)
    c = p.c
    k = [[(-22, -5), (-4, -11), (23, -3), (8, 6), (-14, 8)], [(-20, 3), (2, -10), (21, -7), (6, 9)], [(-23, 0), (-6, -7), (22, 2), (-2, 8)], [(-15, -11), (17, -6), (12, 9), (-10, 11)]][f]
    p.poly([(c[0] + x, c[1] + y) for x, y in k], INK)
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


def lump(f, v):
    """one roll of smoke in the colour it is given, for anything that puffs along (Fx.blob)"""
    p = Page(260, 250, 7200 + 100 * v + f)
    T = _turn(p.c, (-.2, 2.6, 1.1, 4.0)[v], (1, -1)[v % 2])
    k = (1, .92, 1.06, .96)[v]
    billow(p, [T(12 * k, -8, 62), T(-48, -20 * k, 40), T(-26, 44 * k, 42), T(50, 40, 30 * k), T(70 * k, -26, 22)], 7, ((0, -70, 50), (1, 150, 280), (2, 60, 180)), COL)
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
    """a link of lightning, cut with a knife: hard corners, fat at one of them and thin at the next, a splinter off to
    the side · another way through the same air · broken in its thin places · bits. (Links are laid end to end: they
    begin and end in the middle.)"""
    p = Page(256, 128, 5600 + 100 * v + f)
    L, m = 256, 64
    R = p.rng.uniform
    #    x, y, how wide it is there
    W = [((0, 0, 12), (64, -24, 21), (52, 7, 5), (142, 33, 24), (131, -3, 5), (190, -36, 18), (184, -10, 5), (256, 0, 12)),
         ((0, 0, 12), (38, 30, 17), (32, 5, 5), (118, -35, 25), (108, 4, 5), (206, 27, 22), (197, -8, 5), (256, 0, 12)),
         ((0, 0, 12), (92, 34, 25), (80, -2, 5), (132, -31, 16), (126, -8, 5), (214, 22, 21), (207, -14, 5), (256, 0, 12))][(f + v) % 3]

    def run(g, col, i0=0, i1=99, k=1.0, shift=(0, 0)):
        i1 = min(i1, len(W) - 1)
        lf, rt = [], []
        for i in range(i0, i1 + 1):
            x, y, w = W[i]
            a = W[max(i0, i - 1)]
            b = W[min(i1, i + 1)]
            d0 = np.array([x - a[0], y - a[1]], float)
            d1 = np.array([b[0] - x, b[1] - y], float)
            if not d0.any():
                d0 = d1
            if not d1.any():
                d1 = d0
            if i in (0, len(W) - 1):
                n, q = np.array([0.0, 1.0]), 1.0                 # the joints are square to the way
            else:
                d0, d1 = d0 / np.hypot(*d0), d1 / np.hypot(*d1)
                n0, n1 = np.array([-d0[1], d0[0]]), np.array([-d1[1], d1[0]])
                n = n0 + n1
                n /= max(np.hypot(*n), 1e-6)
                q = min(1 / max(n @ n0, .3), 1.7)               # a corner runs out to its point
            hw = (w * k / 2 + g) * q
            c = np.array([x + shift[0], m + y + shift[1]])
            lf.append(tuple(c + n * hw))
            rt.append(tuple(c - n * hw))
        p.poly(lf + rt[::-1], col)
    if f < 2:
        k = 3
        x, y, _ = W[k]
        s0 = 1 if y > 0 else -1
        run(6, INK)
        run(6, INK, shift=(1.6, 2.6))
        p.stroke([(x - 6, m + y - 4 * s0), (x + 16, m + y + 9 * s0), (x + 34, m + y + 26 * s0)], 15, INK, .1, .85)
        run(0, COL)
        run(-3.6, WHT, 1, 6, .84)
    elif f == 2:
        for i0, i1 in ((0, 1), (2, 3), (4, 5), (6, 7)):
            if i0 == 2 * v:
                continue
            run(5, INK, i0, i1, .85)
            run(0, COL, i0, i1, .8)
    else:
        for i in (0, 2, 4):
            x0, y0, _ = W[i]
            x1, y1, _ = W[i + 1]
            p.stroke([(x0 * .8 + x1 * .2, m + y0 * .8 + y1 * .2), (x1, m + y1)], 11, INK if i != 4 else COL, .2, .8)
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


BOOK = {                                             # name: (drawing, frames, hands, strip?)
    "burst": (burst, 5, 3, False),
    "bloom": (bloom, 5, 2, False),
    "boom": (boom, 5, 2, False),
    "puff": (puff, 4, 3, False),
    "dust": (dust, 3, 2, False),
    "start": (start, 3, 2, False),
    "stop": (stop, 3, 2, False),
    "miss": (miss, 3, 2, False),
    "chip": (chip, 4, 1, False),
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
}
