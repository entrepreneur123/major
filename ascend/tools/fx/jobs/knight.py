"""기사: sheet steel. A flat brush, loaded and set down hard: broad bands with chopped ends, plates that buckle and
tear, never a needle and never a point."""
from brush import *

TINT = (91, 107, 132)
FLAT = [(0, .5), (.03, .86), (.3, .97), (.62, .9), (.95, 1), (1, .84)]          # a flat brush: broad at once, chopped at the end


def plate(p, q, t, w, h, fill, lw=5.0, bend=.0, fold=None):
    """A torn scrap of sheet steel, w along its angle t, h across: four straight edges that do not agree, one corner
    drawn out; `fold` = the colour of the part that is bent over."""
    d, n = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t))
    R = p.rng.uniform

    def at(a, b):
        return (q[0] + d[0] * w * a + n[0] * h * (b + bend * a), q[1] + d[1] * w * a + n[1] * h * (b + bend * a))
    P = [at(-.5 + R(-.06, .06), -.2), at(.12 + R(-.1, .1), -.52), at(.62, -.3 + R(-.08, .08)), at(.36, .44), at(-.3 + R(-.08, .08), .5)]
    p.poly_ink(P, fill, lw)
    if fold:
        p.poly([P[1], P[2], P[3]], fold)


def lanes(p, x0, x1, y0, y1, n, w0, w1, bow=0.0):
    """The hair of a flat brush leaves the paper in long lanes: n of them, open to the right end or the left."""
    for _ in range(n):
        y = p.rng.uniform(y0, y1)
        a = x0 + (x1 - x0) * p.rng.uniform(0, .55)
        b = a + (x1 - x0) * p.rng.uniform(.2, .5)
        p.stroke([(a, y), ((a + b) / 2, y + bow + p.rng.uniform(-1.5, 1.5)), (b, y + p.rng.uniform(-3, 3))], p.rng.uniform(w0, w1), OFF, .15, .3, n=40)


def ragged(p, x, m, h, deep=16):
    """The chopped end of a stroke is hair, not a ruler: a few deep tears, long stretches that held, no two alike."""
    y = m - h / 2 + p.rng.uniform(0, .12) * h
    while y < m + h / 2:
        u = p.rng.uniform(0, 1) ** 2.4
        w = 2.5 + 11 * p.rng.uniform(0, 1) ** 2 + 5 * u
        l = deep * (.25 + 1.5 * u)
        k = p.rng.uniform(-.7, .7) * w
        p.poly([(x + 9, y), (x + 9, y + w), (x - l * .5, y + w * .75 + k * .5), (x - l, y + w * .5 + k), (x - l * .4, y + w * .2 + k * .4)], OFF)
        y += w + h * (.03 + .24 * p.rng.uniform(0, 1) ** 1.6)


def flat(p, pts, w, col=INK, dry=0.0, tines=0, tail=.12, press=None):
    p.stroke(pts, w, col, press=press or FLAT, rough=.045, dry=dry, tines=tines, tail=tail)


def hit(f, v):
    """steel on the body: a broad plate stands across the way and rings. It is there · it swings · again · it tears · scraps"""
    p = Page(400, 376, 40 * v + f, (178, 188))
    x, y = p.c
    s = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * s)
    slab = [(0, .55), (.06, .92), (.4, 1), (.75, .9), (.95, .96), (1, .6)]
    if f == 0:
        flat(p, [q(-18, -100), q(6, -6), q(-4, 98)], 58, INK, press=slab)
        flat(p, [q(-14, -78), q(4, -6), q(-4, 78)], 27, WHT, press=slab)
        flat(p, [q(-96, 14), q(-44, 10)], 19, press=[(0, .1), (.6, 1), (1, .8)])
    elif f in (1, 2):
        g = f - 1
        # the way it came: three strokes run into it, no two alike
        for yy, a, b, w in ((-52, 34, 118, 17), (2, 26, 152, 30), (58, 40, 98, 13)):
            p.stroke([q(-a, yy), q(-(a + b) / 2, yy + 5), q(-b - 12 * g, yy + 13)], w - 7 * g, INK, .05, .9, .07, dry=.45 + .3 * g, tines=2 if w > 20 else 0)
        # the swing of the plate: a second edge that leans across the first
        if g == 0:
            flat(p, [q(62, -128), q(52, -30), q(16, 60), q(-8, 134)], 24, INK, dry=.4, press=slab)
            flat(p, [q(-34, -138), q(6, -52), q(12, 36), q(-16, 132)], 78, INK, press=slab)
            flat(p, [q(-30, -116), q(6, -48), q(12, 34), q(-13, 110)], 46, COL, press=slab)
            flat(p, [q(2, -92), q(24, -44), q(28, 10)], 13, WHT, press=[(0, .3), (.3, 1), (.8, .9), (1, .2)])
            flat(p, [q(-14, 48), q(-20, 88)], 8, WHT, press=[(0, .3), (.4, 1), (1, .2)])
        else:
            flat(p, [q(-46, -132), q(-10, -60), q(10, 30), q(6, 138)], 22, INK, dry=.7, press=slab)
            flat(p, [q(32, -142), q(36, -44), q(22, 40), q(-20, 128)], 66, INK, dry=.35, tines=3, tail=.4, press=slab)
            flat(p, [q(30, -118), q(34, -42), q(20, 36), q(-10, 98)], 33, COL, dry=.3, press=slab)
            flat(p, [q(46, -92), q(48, -40), q(42, 0)], 9, WHT, press=[(0, .3), (.3, 1), (.8, .9), (1, .2)])
        plate(p, q(92 + 16 * g, -84 - 8 * g), (-.5 + .8 * g) * s, 44, 24, WHT, 5.5)
        plate(p, q(74 + 20 * g, 86 + 8 * g), (.8 - 1.1 * g) * s, 30, 19, COL if g else INK, 4 if g else 1)
        p.dash((.04 - .1 * g) * s, 84 + 14 * g, 138 + 26 * g, 16 - 4 * g, INK, head=.08, tail=.9, dry=.5 * g)
    elif f == 3:
        flat(p, [q(30, -150), q(50, -108), q(50, -58)], 38, INK, dry=.9, tines=3, tail=.5, press=slab)
        flat(p, [q(34, -128), q(46, -98)], 15, COL, dry=.4)
        flat(p, [q(28, 34), q(10, 88), q(-26, 126)], 42, INK, dry=.9, tines=3, tail=.5, press=slab)
        flat(p, [q(22, 46), q(6, 84)], 16, WHT)
        p.stroke([q(-70, 6), q(-112, 12), q(-150, 20)], 12, INK, .1, .9, .1, dry=.9)
        p.dash(-.02 * s, 122, 178, 11, INK, head=.2, tail=.8, dry=.8)
        plate(p, q(124, -82), .9 * s, 36, 20, WHT, 5)
        plate(p, q(104, 98), -.6 * s, 26, 15, COL, 4)
    else:
        p.stroke([q(56, -150), q(68, -122), q(68, -96)], 12, INK, .2, .7, .1, dry=.9)
        p.stroke([q(14, 118), q(-8, 142)], 10, INK, .2, .7, .1, dry=.8)
        plate(p, q(146, -74), 2.0 * s, 25, 14, WHT, 4.4)
        plate(p, q(126, 104), .3 * s, 18, 11, INK, 1)
    return p


def cut(f, v):
    """his two everyday cuts: a flat brush pulled round once. It bites, dries along the way and is gone in rags."""
    p = Page(384, 92, 300 + 40 * v + f)
    L, m = 384, 46
    if f == 0:
        pr = [(0, .06), (.1, .2), (.36, .62), (.66, .94), (.93, 1), (1, .8)]
        p.stroke([(3, m), (L * .5, m), (L - 5, m)], 82, INK, press=pr, rough=.04, one=.7)
        p.stroke([(L * .16, m + 5), (L * .55, m + 6), (L * .945, m + 5)], 50, COL, press=pr, rough=.05, one=.7)
        p.stroke([(L * .3, m - 14), (L * .62, m - 17), (L * .92, m - 15)], 10, WHT, .5, .1)
        p.stroke([(L * .5, m + 21), (L * .84, m + 22)], 6, INK, .5, .3)
        ragged(p, L - 5, m, 78, 12)
    elif f == 1:
        pr = [(0, .04), (.16, .3), (.5, .8), (.9, 1), (1, .72)]
        p.stroke([(3, m), (L * .5, m), (L - 5, m)], 78, INK, press=pr, rough=.06, one=.7)
        p.stroke([(L * .3, m - 6), (L * .62, m - 8), (L * .94, m - 5)], 27, COL, press=pr, rough=.08)
        lanes(p, L * .02, L, m + 4, m + 37, 9, 2.6, 8)
        ragged(p, L - 5, m, 78, 26)
    elif f == 2:
        # one torn band, heavy on its outer edge
        p.stroke([(L * .22, m - 16), (L * .6, m - 17), (L * .97, m - 17)], 42, INK, press=[(0, .05), (.4, .7), (.85, 1), (1, .7)], rough=.08, one=.5, dry=.8)
        p.stroke([(L * .5, m - 9), (L * .86, m - 11)], 12, COL, .5, .4, .1)
        p.stroke([(L * .4, m + 18), (L * .58, m + 24), (L * .8, m + 20)], 17, INK, press=[(0, .1), (.5, 1), (1, .3)], dry=.8)
        lanes(p, L * .24, L, m - 26, m + 4, 7, 2.4, 6)
        ragged(p, L * .97, m - 16, 40, 44)
    else:
        p.stroke([(L * .66, m - 27), (L * .82, m - 29), (L * .975, m - 27)], 17, INK, press=[(0, .05), (.5, .8), (1, .8)], dry=1)
        ragged(p, L * .975, m - 27, 20, 30)
        p.stroke([(L * .84, m + 3), (L * .94, m + 2)], 9, COL, .4, .5, .1, dry=.6)
    return p


def big(f, v):
    """크게 베기: the whole width of the brush, and what it tears out of the paper along the way"""
    p = Page(520, 150, 400 + 40 * v + f)
    L, m = 520, 75
    if f == 0:
        pr = [(0, .05), (.12, .24), (.36, .66), (.62, .92), (.94, 1), (1, .86)]
        p.stroke([(3, m - 8), (L * .5, m - 8), (L - 6, m - 8)], 128, INK, press=pr, rough=.035, one=.7)
        p.stroke([(L * .14, m), (L * .55, m), (L * .955, m - 1)], 84, COL, press=pr, rough=.05, one=.6)
        p.stroke([(L * .26, m - 38), (L * .62, m - 44), (L * .94, m - 42)], 15, WHT, .4, .08)
        p.stroke([(L * .44, m + 20), (L * .7, m + 25), (L * .9, m + 22)], 12, WHT, .5, .3)
        p.stroke([(L * .3, m + 40), (L * .56, m + 44)], 8, INK, .5, .5)
        ragged(p, L - 6, m - 8, 122, 20)
    elif f == 1:
        pr = [(0, .04), (.14, .3), (.45, .82), (.9, 1), (1, .8)]
        p.stroke([(3, m - 8), (L * .5, m - 8), (L - 6, m - 8)], 122, INK, press=pr, rough=.06, one=.7)
        p.stroke([(L * .24, m - 20), (L * .6, m - 24), (L * .95, m - 20)], 46, COL, press=pr, rough=.07)
        p.stroke([(L * .5, m - 34), (L * .74, m - 37), (L * .92, m - 34)], 9, WHT, .5, .2)
        lanes(p, 0, L, m - 2, m + 52, 14, 3, 11)
        ragged(p, L - 6, m - 8, 122, 42)
        plate(p, (L * .8, m + 50), .15, 50, 24, WHT, 5)
    elif f == 2:
        p.stroke([(L * .16, m - 32), (L * .6, m - 34), (L * .98, m - 34)], 70, INK, press=[(0, .05), (.4, .7), (.85, 1), (1, .7)], rough=.08, one=.5, dry=.9)
        p.stroke([(L * .42, m - 22), (L * .7, m - 26), (L * .9, m - 24)], 21, COL, .5, .4, .1, dry=.3)
        p.stroke([(L * .3, m + 26), (L * .5, m + 34), (L * .78, m + 24)], 29, INK, press=[(0, .1), (.5, 1), (1, .3)], dry=.9)
        lanes(p, L * .16, L, m - 56, m + 2, 11, 2.6, 8)
        ragged(p, L * .98, m - 32, 70, 70)
        plate(p, (L * .87, m + 42), -.5, 42, 21, WHT, 5)
        plate(p, (L * .7, m + 58), .4, 24, 14, INK, 1)
    else:
        p.stroke([(L * .56, m - 50), (L * .78, m - 54), (L * .98, m - 51)], 28, INK, press=[(0, .05), (.5, .8), (1, .8)], dry=1)
        ragged(p, L * .98, m - 51, 30, 50)
        p.stroke([(L * .76, m - 8), (L * .92, m - 10)], 14, COL, .4, .5, .1, dry=.7)
        p.stroke([(L * .5, m + 38), (L * .66, m + 36)], 12, INK, .4, .5, .1, dry=.9)
        plate(p, (L * .93, m + 34), .7, 28, 15, WHT, 4.4)
    return p


def wave(f, v):
    """기사단장: what the shield pushes ahead of itself. A wall that runs, everything it scrapes off dragging behind."""
    p = Page(400, 230, 600 + 40 * v + f)
    m = 115
    X = (170, 262, 344, 352, 360)[f]
    k = (.72, .9, 1.0, 1.0, 1.0)[f]

    def w(a, b):
        return (X + a * k, m + b * k)
    drag = [(-74, 10, 96, 20, INK), (-40, 6, 150, 27, INK), (-8, -4, 178, 21, COL), (30, 2, 122, 30, INK), (66, 14, 160, 14, INK)]
    if f < 3:
        for i, (yy, a, l, th, c) in enumerate(drag):
            l = min(l * (.8, 1.05, 1.0)[f], X - 14)
            y2 = yy * p.rng.uniform(.62, .86) + p.rng.uniform(-6, 6)
            p.stroke([w(-a - 12, yy), (X - l * .55, m + (yy + y2) * .5 * k + p.rng.uniform(-5, 5)), (X - l, m + y2 * k)], th * k, c, .05, .85, .07, dry=.35 + .25 * f, tines=2 if th > 18 else 0)
        way = [w(-52, -102), w(-6, -62), w(12, -8), w(2, 50), w(-44, 100)]
        flat(p, way, 60 * k, INK, press=[(0, .28), (.2, .8), (.5, 1), (.8, .84), (1, .3)])
        inner = [w(-46, -84), w(-10, -52), w(5, -8), w(-3, 42), w(-36, 82)]
        flat(p, inner, 34 * k, COL, press=[(0, .3), (.25, .86), (.55, 1), (.8, .8), (1, .3)])
        p.stroke([w(-8, -58), w(10, -16), w(8, 22)], 9 * k, WHT, .4, .5)
        for a, b, t, s in ((26, -80, -.6, 30), (34, 62, .7, 24), (30, -26, .2, 15)):
            if f or s > 20:
                plate(p, w(a, b), t + .5 * f, s, s * .56, WHT if s > 20 else INK, 4.6)
    elif f == 3:
        flat(p, [w(-46, -102), w(-8, -70), w(4, -30)], 30, INK, dry=.8, tines=3, tail=.5)
        flat(p, [w(6, 14), w(-2, 56), w(-34, 96)], 34, INK, dry=.8, tines=3, tail=.5)
        flat(p, [w(-6, -22), w(2, 6), w(-4, 34)], 13, COL, dry=.5, tail=.5)
        for yy, x0, x1, th in ((-56, 250, 128, 12), (-14, 300, 170, 15), (36, 284, 208, 10), (64, 240, 120, 8)):
            p.stroke([(x0, m + yy), ((x0 + x1) / 2, m + yy * .9), (x1, m + yy * .8)], th, COL if yy == -14 else INK, .2, .8, .1, dry=.8)
        plate(p, (376, m - 64), -.3, 34, 18, WHT, 4.6)
        plate(p, (378, m + 48), 1.2, 28, 15, COL, 4.6)
    else:
        for yy, x0, x1, th in ((-78, 356, 296, 11), (-30, 330, 262, 9), (52, 350, 290, 12), (80, 300, 250, 7)):
            p.stroke([(x0, m + yy), (x1, m + yy * .92)], th, COL if yy == -30 else INK, .2, .8, .1, dry=.9)
        plate(p, (384, m - 50), .4, 22, 13, WHT, 4)
        plate(p, (380, m + 74), -.5, 20, 12, INK, 1)
    return p


def block(f, v):
    """a blow breaks on the shield (the one who struck stands at +x): nearly all of it is thrown up along the steel and
    curls back at him, what is left drops off the lower corner"""
    p = Page(300, 340, 800 + 40 * v + f, (86, 170))
    x, y = p.c
    s = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * s)
    if f == 0:
        flat(p, [q(-6, -86), q(20, -12), q(10, 52)], 50, INK, press=[(0, .7), (.3, 1), (.7, .8), (1, .3)])
        flat(p, [q(2, -64), q(20, -14), q(14, 22)], 22, WHT, press=[(0, .7), (.3, 1), (.7, .8), (1, .2)])
        flat(p, [q(48, -22), q(104, -48)], 24, INK, press=[(0, .9), (.5, .8), (1, .1)], dry=.3)
    elif f in (1, 2):
        g = f - 1
        o = 12 * g
        up = [q(14 + o, 44), q(22 + o, -26), q(50 + o, -94 - o), q(132 + o, -138 - o)]
        p.stroke(up, 66 - 22 * g, INK, .1, .5, .06, dry=.35 + .5 * g, tines=4)
        p.stroke([q(24 + o, 58), q(44 + o, 82 + o), q(82 + o, 86 + o)], 27 - 9 * g, INK, .3, .6, .06, dry=.6 + .3 * g, tines=2)
        if g == 0:
            p.stroke([q(20, 24), q(27, -28), q(50, -80), q(92, -112)], 33, COL, .16, .6, dry=.2, tines=2)
            p.stroke([q(33, -14), q(44, -52), q(66, -80)], 11, WHT, .3, .6)
            flat(p, [q(66, -22), q(152, -50)], 30, INK, press=[(0, .6), (.25, 1), (.7, .7), (1, .1)], dry=.4)
            flat(p, [q(64, 20), q(104, 24)], 13, INK, press=[(0, .7), (.3, 1), (.7, .7), (1, .1)])
        else:
            p.stroke([q(42, -34), q(62, -86), q(108, -120)], 14, COL, .3, .7, dry=.5)
            flat(p, [q(116, -40), q(184, -62)], 18, INK, press=[(0, .5), (.3, 1), (.7, .7), (1, .1)], dry=.7)
            plate(p, q(108, 30), .5 * s, 32, 17, WHT, 5)
    else:
        p.stroke([q(86, -128), q(122, -146), q(164, -142)], 15, INK, .3, .7, .1, dry=.9)
        p.stroke([q(104, -118), q(132, -130)], 7, COL, .3, .7, .1, dry=.6)
        p.stroke([q(160, -58), q(188, -67)], 9, INK, .3, .7, .1, dry=.7)
        plate(p, q(138, 50), 1.4 * s, 23, 12, WHT, 4.4)
    return p


def shock(f, v):
    """hit back all round: he heaves ONE side open. A heavy slab of a pull in front and under him, a thinner one far out
    behind; they do not meet, they are not as far, and the steel flies off the heavy side only"""
    p = Page(430, 430, 1000 + 40 * v + f, None, 160)
    c = p.c
    o = v * 140

    def arc(a, b, r0, r1, w, col, dry=0.0, tines=0, tail=.25, pr=None):
        n = 11
        pts = [polar(c, math.radians(a + o + (b - a) * i / (n - 1)), r0 + (r1 - r0) * i / (n - 1)) for i in range(n)]
        p.stroke(pts, w, col, press=pr or [(0, .3), (.12, .9), (.5, .8), (.85, 1), (1, .5)], rough=.06, dry=dry, tines=tines, tail=tail, n=130)
    heavy = [(0, .15), (.2, .6), (.55, 1), (.85, .95), (1, .6)]
    if f == 0:
        arc(-104, 88, 44, 104, 62, INK, .25, 4, .3, heavy)
        arc(-60, 70, 60, 98, 30, COL, .1, 0, .2, heavy)
        arc(8, 56, 84, 98, 8, WHT)
        p.dash(math.radians(196 + o), 58, 96, 24, INK, head=.1, tail=.85, dry=.4)
    elif f == 1:
        arc(-88, 112, 96, 152, 74, INK, .3, 5, .3, heavy)
        arc(-46, 92, 112, 148, 38, COL, .25, 3, .3, heavy)
        arc(18, 66, 134, 147, 9, WHT)
        p.dash(math.radians(188 + o), 104, 172, 34, INK, head=.1, tail=.85, dry=.5, bend=.1)
        p.dash(math.radians(222 + o), 128, 166, 15, INK, head=.1, tail=.85, dry=.5)
        for a, r0, r1, w in ((-.2, 172, 206, 14), (.5, 186, 210, 26), (.78, 184, 208, 11)):
            p.dash(a + math.radians(o), r0, r1, w, INK, head=.06, tail=.9, dry=.2)
    elif f == 2:
        arc(-52, 34, 146, 168, 40, INK, .9, 5, .6, heavy)
        arc(52, 106, 166, 174, 30, INK, .9, 4, .6)
        arc(-10, 26, 156, 168, 15, COL, .7, 2, .6)
        p.dash(math.radians(187 + o), 152, 192, 15, INK, head=.15, tail=.8, dry=1)
        for a, r, w, fl in ((.72, 172, 50, WHT), (1.95, 178, 30, COL), (-.55, 184, 24, WHT)):
            plate(p, polar(c, a + math.radians(o), r), a * 2, w, w * .5, fl, 5)
    else:
        arc(-24, 10, 180, 186, 19, INK, 1, 2, .7)
        arc(62, 84, 184, 186, 12, COL, 1, 2, .7)
        plate(p, polar(c, .72 + math.radians(o), 194), .4, 30, 15, WHT, 4.4)
        plate(p, polar(c, 2.0 + math.radians(o), 196), 2.0, 20, 11, INK, 1)
    return p


def stop(f, v):
    """the stamp of an iron boot (pushed to +x): the floor jumps up flat on both sides of it"""
    p = Page(236, 150, 1200 + 40 * v + f, (104, 104), 50)
    x, y = p.c
    if f == 0:
        # one press of the whole brush, rolled off to the front: no box under him, no pair of wings
        p.stroke([(x - 46, y + 5), (x + 8, y + 7), (x + 58, y - 1), (x + 100, y - 24)], 27, INK, press=[(0, .1), (.2, .7), (.45, 1), (.72, .75), (1, .12)], rough=.09, dry=.4, tines=3, tail=.4)
        p.stroke([(x + 6, y + 3), (x + 38, y + 1), (x + 62, y - 7)], 7, WHT, .4, .5)
        p.stroke([(x - 58, y - 1), (x - 74, y - 8), (x - 84, y - 20)], 11, INK, .2, .7, dry=.4)
        p.dash(-.95, 34, 70, 12, INK, head=.1, tail=.8)
    elif f == 1:
        flat(p, [(x - 20, y + 5), (x + 26, y + 5)], 8, INK, dry=.7)
        # dust that a flat iron sole presses out: two broad low wedges, the front one twice the other
        p.stroke([(x + 26, y + 4), (x + 60, y - 2), (x + 92, y - 22), (x + 98, y - 44)], 36, INK, press=[(0, .3), (.4, 1), (.8, .7), (1, .2)], rough=.09, dry=.4, tines=3, tail=.4)
        p.stroke([(x + 38, y + 1), (x + 64, y - 5), (x + 86, y - 21)], 17, WHT, press=[(0, .3), (.5, 1), (1, .2)], rough=.09)
        p.stroke([(x - 28, y + 5), (x - 56, y + 1), (x - 76, y - 14)], 21, INK, press=[(0, .3), (.4, 1), (1, .2)], rough=.09, dry=.5, tines=2, tail=.4)
        plate(p, (x + 98, y - 40), -.6, 21, 12, COL, 4)
        p.dash(-1.0, 60, 84, 7, INK, dry=.6)
    else:
        p.stroke([(x + 62, y - 4), (x + 96, y - 24), (x + 106, y - 52)], 15, INK, .4, .6, dry=.9, tines=2)
        p.stroke([(x - 62, y - 4), (x - 84, y - 20)], 8, INK, .4, .6, dry=.9)
        plate(p, (x + 112, y - 30), .5, 15, 9, INK, 1)
    return p


def ready(f, v):
    """the shield is whole again: one bright pull of the brush over its shoulder that runs off the edge, no more"""
    p = Page(230, 200, 1400 + f, (104, 118), 60)

    def over(a, b, r0, r1, w, col, dry=0.0, tines=0, pr=None):
        pts = [polar(p.c, math.radians(a + (b - a) * i / 8), r0 + (r1 - r0) * i / 8) for i in range(9)]
        p.stroke(pts, w, col, press=pr or [(0, .2), (.3, .8), (.7, 1), (1, .2)], rough=.07, dry=dry, tines=tines, tail=.4)
    if f == 0:
        over(-112, -30, 52, 58, 30, INK)
        over(-98, -44, 53, 58, 13, WHT)
    elif f == 1:
        over(-122, 6, 62, 84, 25, INK, .45, 3)
        over(-88, -22, 67, 79, 9, COL, .2)
        p.stroke([(p.c[0] - 44, p.c[1] - 30), (p.c[0] - 58, p.c[1] - 44), (p.c[0] - 66, p.c[1] - 66)], 13, INK, .2, .7, dry=.4)
    else:
        over(-60, -8, 90, 98, 12, INK, 1, 2)
        p.stroke([(p.c[0] - 58, p.c[1] - 56), (p.c[0] - 64, p.c[1] - 74)], 6, INK, .3, .6, dry=.8)
    return p


def raised(f, v):
    """기사단장: the sword goes up and takes the air with it: broad strokes pulled straight up, torn at the top (the way
    runs from the floor to the sky)"""
    p = Page(520, 200, 1500 + f)
    L, m = 520, 100
    if f == 0:
        flat(p, [(6, m), (L * .3, m + 3), (L * .56, m - 2)], 96, INK, dry=.2, tines=4, tail=.6, press=[(0, .7), (.1, 1), (.6, .7), (1, .3)])
        flat(p, [(14, m + 4), (L * .26, m + 5), (L * .46, m)], 50, COL, tail=.5, press=[(0, .7), (.1, 1), (.6, .7), (1, .2)])
        flat(p, [(24, m - 6), (L * .34, m - 7)], 16, WHT, press=[(0, .6), (.2, 1), (1, .2)])
    elif f == 1:
        flat(p, [(20, m - 6), (L * .5, m), (L * .97, m - 4)], 84, INK, dry=.45, tines=5, tail=.6, press=[(0, .5), (.12, .9), (.6, .9), (1, .3)])
        flat(p, [(40, m), (L * .46, m + 4), (L * .84, m)], 40, COL, dry=.4, tail=.5, press=[(0, .4), (.2, 1), (.7, .8), (1, .2)])
        flat(p, [(60, m - 14), (L * .5, m - 14), (L * .74, m - 12)], 12, WHT, press=[(0, .4), (.3, 1), (1, .2)])
        flat(p, [(30, m + 58), (L * .4, m + 70)], 17, INK, dry=.6, press=[(0, .3), (.3, 1), (1, .1)])
        flat(p, [(56, m - 60), (L * .56, m - 78)], 22, INK, dry=.6, press=[(0, .3), (.3, 1), (1, .1)])
    elif f == 2:
        flat(p, [(L * .16, m - 6), (L * .5, m + 8), (L * .97, m - 20)], 52, INK, dry=1, tines=5, tail=.6, press=[(0, .15), (.35, 1), (.7, .75), (1, .15)])
        flat(p, [(L * .36, m + 2), (L * .6, m + 4), (L * .8, m - 8)], 17, COL, dry=.7, press=[(0, .2), (.3, 1), (1, .1)])
        flat(p, [(L * .24, m + 58), (L * .44, m + 74), (L * .66, m + 66)], 23, INK, dry=.8, press=[(0, .2), (.3, 1), (1, .1)])
        flat(p, [(L * .52, m - 62), (L * .7, m - 80), (L * .84, m - 86)], 14, INK, dry=.8, press=[(0, .2), (.3, 1), (1, .1)])
    elif f == 3:
        flat(p, [(L * .52, m + 2), (L * .74, m - 12), (L * .98, m - 30)], 25, INK, dry=1, tines=3, tail=.6, press=[(0, .1), (.35, 1), (1, .1)])
        flat(p, [(L * .56, m + 66), (L * .7, m + 60)], 13, INK, dry=1, press=[(0, .2), (.4, 1), (1, .1)])
        flat(p, [(L * .8, m + 14), (L * .9, m + 8)], 12, COL, dry=.6, press=[(0, .2), (.4, 1), (1, .1)])
    else:
        for y, x0, x1, w, c in ((-40, .86, .98, 9, INK), (48, .78, .86, 7, INK)):
            flat(p, [(L * x0, m + y), (L * x1, m + y * 1.06)], w, c, dry=.9, press=[(0, .2), (.4, 1), (1, .1)])
    return p


def kept(k, fn):
    """The page is kept at k of its size: it is never shown bigger than that."""
    def small(f, v):
        p = fn(f, v)
        p.w, p.h = round(p.w * k), round(p.h * k)
        p.im = p.im.resize((p.w * SS, p.h * SS), Image.LANCZOS)
        p.c, p.r = (p.c[0] * k, p.c[1] * k), p.r * k
        return p
    return small


BOOK = {
    "hit": (kept(.7, hit), 5, 2, False),
    "cut": (kept(.9, cut), 4, 1, True),
    "big": (kept(.7, big), 4, 1, True),
    "wave": (kept(.7, wave), 5, 1, True),
    "block": (kept(.7, block), 4, 2, False),
    "shock": (kept(.6, shock), 4, 1, False),
    "stop": (stop, 3, 2, False),
    "ready": (ready, 3, 1, False),
    "raised": (kept(.5, raised), 5, 1, True),
}
