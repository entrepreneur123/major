"""The drawings every job shares: bursts, puffs, booms, dust, chips, and the strokes that are laid along a
path (swings, speed lines, cuts, trails, ring pieces). See brush.py for the hand, gen_fx.py for the book."""
from brush import *

STRIP_L, STRIP_H = 384, 88                          # a stroke page: the way runs left -> right, its outer edge is up


# --- a blow lands -----------------------------------------------------------------------------------------

def burst(f, v):
    """contact · open · open again (redrawn) · it flies apart · the last of it"""
    p = Page(320, 300, 100 * v + f, (146, 150))
    c = p.c
    if f == 0:
        p.flare((c[0] + 6, c[1]), 62, 6, COL, .56, 6, lean=.35)
    elif f in (1, 2):
        rot = v * 1.3 + (0 if f == 1 else .34)
        n = 9 if f == 1 else 10
        p.flare(c, 98, n, COL, .5, 6, lean=.34, rot=rot)
        p.flare((c[0] + 7, c[1]), 50, 7, WHT, .56, 0, None, lean=.3)
        for k in range(3):
            a = p.rng.uniform(-.7, .7)
            p.dash(a, 116, 140, 9, INK, tail=.9)
    elif f == 3:
        n = 9
        for i in range(n):
            a = v * 1.3 + TAU * (i + p.rng.uniform(-.2, .2)) / n
            k = 1 + .32 * max(0, math.cos(a)) - .2 * max(0, -math.cos(a))
            r0, r1 = p.rng.uniform(52, 66) * k, p.rng.uniform(98, 120) * k
            col = COL if i % 3 == 1 else INK
            p.dash(a, r0, r1, p.rng.uniform(15, 23), col, head=.3, tail=.75, dry=.5, bend=p.rng.uniform(-.12, .12))
        for i in range(4):
            a = p.rng.uniform(-.9, .9)
            p.drop(polar(c, a, p.rng.uniform(124, 140)), a, 12, 7, INK)
    else:
        n = 7
        for i in range(n):
            a = v * 1.3 + .2 + TAU * (i + p.rng.uniform(-.25, .25)) / n
            k = 1 + .3 * max(0, math.cos(a)) - .25 * max(0, -math.cos(a))
            r1 = p.rng.uniform(106, 122) * k
            p.dash(a, r1 - p.rng.uniform(16, 30), r1, p.rng.uniform(7, 11), COL if i % 3 == 1 else INK, head=.3, tail=.8)
    return p


def bloom(f, v):
    """an area goes off: a wide soft splash · it opens · torn open in the middle · scraps"""
    p = Page(320, 320, 300 + 100 * v + f)
    c = p.c
    if f == 0:
        p.flare(c, 74, 9, COL, .74, 7, rough=.12, bend=.05)
        p.flare(c, 44, 7, WHT, .7, 0, None, rough=.14)
    elif f in (1, 2):
        p.flare(c, 112, 13 if f == 1 else 14, COL, .72, 7, rough=.13, bend=.06)
        p.flare(c, 76 if f == 1 else 88, 11, WHT, .74, 5, rough=.12, bend=.06)
    elif f == 3:
        for i in range(8):
            a0 = i * 45 + p.rng.uniform(-10, 10) + v * 20
            r = p.rng.uniform(104, 120)
            p.stroke(ring_pts(c, r, a0, a0 + p.rng.uniform(24, 38)), p.rng.uniform(16, 26), COL if i % 2 else INK, .25, .7, dry=.6)
        for i in range(7):
            a = TAU * (i + p.rng.uniform(-.3, .3)) / 7
            p.dash(a, 128, p.rng.uniform(142, 154), 10, INK, tail=.9)
    else:
        for i in range(6):
            a0 = i * 60 + p.rng.uniform(-14, 14) + v * 20
            r = p.rng.uniform(116, 128)
            p.stroke(ring_pts(c, r, a0, a0 + p.rng.uniform(10, 20)), p.rng.uniform(8, 12), COL if i % 2 else INK, .3, .7, dry=.5)
    return p


def boom(f, v):
    """an explosion: flash · fire · smoke round the fire · the smoke parts · last puffs"""
    p = Page(340, 340, 500 + 100 * v + f)
    c = p.c
    if f == 0:
        p.flare(c, 104, 11, WHT, .6, 7, rough=.2)
        p.flare(c, 60, 9, COL, .62, 0, None, rough=.2)
    elif f == 1:
        p.flare(c, 122, 13, COL, .7, 7, rough=.2)
        p.flare(c, 74, 10, WHT, .66, 5, rough=.2)
    elif f == 2:
        p.cloud(c, 118, 10, WHT, 6.5)
        p.flare((c[0], c[1] + 3), 66, 9, COL, .64, 5, rough=.2)
        p.flare((c[0], c[1] + 3), 30, 7, WHT, .66, 0, None, rough=.2)
        for i in range(8):
            a = TAU * (i + p.rng.uniform(-.3, .3)) / 8
            p.dash(a, 130, p.rng.uniform(146, 164), 11, INK, tail=.9)
    elif f == 3:
        m = 5
        for i in range(m):
            a = TAU * (i + p.rng.uniform(-.2, .2)) / m + v
            p.cloud(polar(c, a, 78), p.rng.uniform(38, 52), 7, WHT if i % 3 else COL, 6)
        for i in range(6):
            a = TAU * (i + p.rng.uniform(-.3, .3)) / 6
            p.dash(a, 136, p.rng.uniform(150, 164), 8, INK, tail=.9)
    else:
        m = 5
        for i in range(m):
            a = TAU * (i + p.rng.uniform(-.2, .2)) / m + v + .3
            p.cloud(polar(c, a, 112), p.rng.uniform(16, 26), 6, WHT, 5, curls=False)
    return p


def puff(f, v):
    """a body bursts: a solid dab · the puff · it parts · small ones drift off"""
    p = Page(310, 310, 700 + 100 * v + f)
    c = p.c
    if f == 0:
        p.blot(c, 78, INK, .1)
        for i in range(7):
            a = TAU * (i + p.rng.uniform(-.3, .3)) / 7
            p.dash(a, 66, p.rng.uniform(92, 112), 26, INK, head=.05, tail=.95)
    elif f == 1:
        p.cloud(c, 100, 8, WHT, 6.5)
        for i in range(7):
            a = TAU * (i + p.rng.uniform(-.3, .3)) / 7 + .3
            p.dash(a, 112, p.rng.uniform(126, 138), 10, INK, tail=.9)
    elif f == 2:
        m = 4 + v % 2
        for i in range(m):
            a = TAU * (i + p.rng.uniform(-.2, .2)) / m + v
            p.cloud(polar(c, a, 70), p.rng.uniform(32, 46), 7, WHT, 6)
    else:
        m = 5
        for i in range(m):
            a = TAU * (i + p.rng.uniform(-.25, .25)) / m + v + .3
            q = polar(c, a, 104)
            p.cloud(q, p.rng.uniform(13, 21), 5, WHT, 4.6, curls=False)
    return p


def dust(f, v):
    """kicked up by a foot, thrown back to -x: a low puff · bigger and torn · a curl"""
    p = Page(150, 130, 900 + 100 * v + f, (92, 78), 50)
    c = p.c
    if f == 0:
        p.cloud((c[0] - 6, c[1]), 27, 6, WHT, 4.6, .8)
    elif f == 1:
        p.cloud((c[0] - 22, c[1] - 6), 31, 6, WHT, 4.6, .85)
        p.cloud((c[0] + 14, c[1] + 6), 17, 5, WHT, 4.2, .85, False)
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
        p.cloud((c[0] - 40, c[1] - 6), 23, 5, WHT, 4.4, .82)
        p.cloud((c[0] - 78, c[1] - 14), 14, 5, WHT, 4.0, .85, False)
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
        p.cloud((c[0] + 34, c[1] - 6), 27, 6, WHT, 4.6, .84)
        p.cloud((c[0] + 72, c[1] - 14), 15, 5, WHT, 4.0, .85, False)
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
}
