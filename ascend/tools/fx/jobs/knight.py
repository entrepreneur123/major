"""기사: sheet steel. A flat brush, loaded and set down hard: broad bands with chopped ends, plates that buckle and
tear, never a needle and never a point."""
from brush import *

TINT = (91, 107, 132)
FLAT = [(0, .5), (.03, .86), (.3, .97), (.62, .9), (.95, 1), (1, .84)]          # a flat brush: broad at once, chopped at the end


def plate(p, q, t, w, h, fill, lw=5.0):
    """A shaving of steel, w along its angle t, h across: bent as it was torn off, broad at one end, run out at the other."""
    R = p.rng.uniform
    d, n = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t))
    b = R(.3, .5) * (1 if R(0, 1) < .5 else -1) * w
    P = [(q[0] + d[0] * w * a + n[0] * b * c, q[1] + d[1] * w * a + n[1] * b * c) for a, c in ((-.62, .5), (-.2, -.22), (.26, -.3), (.66, .34))]
    pr = [(0, .3), (.16, .95), (.4, 1), (.75, .6), (1, .06)]
    p.stroke(P, h * .8 + lw * 1.7, INK, press=pr, rough=.05, n=40)
    if fill != INK:
        p.stroke([P[0], P[1], P[2], ((P[2][0] + P[3][0]) / 2, (P[2][1] + P[3][1]) / 2)], h * .8 - lw * .4, fill, press=[(0, .1), (.2, .9), (.45, 1), (.8, .5), (1, .05)], rough=.06, n=40)


def sheet(p, spine, w, lw=7.0, shine=((.16, .2), (.44, .09)), dent=0.0, ends=(.3, .5), fold=0.0, lean=(.8, .3)):
    """A sheet of steel, flat on: `spine` = its middle from top to bottom, w its width. In the job's colour, the light
    lying across it in slanted bars (`shine` = where, how broad), heavy contour on the far side, cut off aslant (`ends`).
    dent > 0: the middle is driven in and creased. fold > 0: the upper corner is bent over."""
    R = p.rng.uniform
    N = 40
    c = curve(spine, N)
    t = np.gradient(c, axis=0)
    t /= np.hypot(t[:, 0], t[:, 1])[:, None]
    n = np.c_[t[:, 1], -t[:, 0]]                                                # to the far side (+x when it runs down)
    u = np.linspace(0, 1, N)
    hw = w / 2 * (1 + .035 * noise1(p.rng, N, 9))
    far = c + n * (hw * (1 - dent * np.exp(-((u - .5) / .1) ** 2)))[:, None]
    near = c - n * (hw * (1 - .5 * dent * np.exp(-((u - .5) / .14) ** 2)))[:, None]
    far[0] = far[0] + t[0] * w * ends[0]
    far[-1] = far[-1] - t[-1] * w * ends[1]
    far[1], far[2] = far[0] * .6 + far[3] * .4, far[0] * .3 + far[3] * .7
    far[-2], far[-3] = far[-1] * .6 + far[-4] * .4, far[-1] * .3 + far[-4] * .7
    p.poly_ink(list(far) + list(near[::-1]), COL, lw, lean)

    def on(k, m):
        """The spot at share k of its length and m of its width (0 = the near side)."""
        i = min(N - 1.001, max(0.0, k * (N - 1)))
        j = int(i)
        g = near[j] * (1 - i + j) + near[j + 1] * (i - j)
        h = far[j] * (1 - i + j) + far[j + 1] * (i - j)
        return g + (h - g) * m
    L = float(np.hypot(*(c[-1] - c[0])))
    for k, b in shine:
        p.stroke([on(k + .15 + b / 2, .03), on(k + .06 + b / 2, .5), on(k + b / 2, .95)], b * L, WHT,
                 press=[(0, R(.5, .8)), (.3, .9), (.7, 1), (1, .7)], rough=.16, dry=.35, tines=2, tail=.3, n=40)
    p.stroke([on(.12, .9), on(.4, .88), on(.62, .91)], lw * 1.1, INK, .5, .6, .12, dry=.5, n=50)         # the edge is thick: a second pull of ink inside it
    if dent:
        for k, m0, m1, w1 in ((.36, .96, .2, 8), (.5, .8, .1, 6), (.63, .96, .34, 9)):
            p.stroke([on(k, m0), on((k + .5) / 2, (m0 + m1) / 2), on(.5 + (k - .5) * .3, m1)][::-1], w1, INK, .5, .3, .1, n=30)
    if fold:
        A, B = on(.0, 1 - fold), on(fold * .5, 1.0)
        A, B = A - (B - A) * .1, B + (B - A) * .1
        out = far[0] - t[0] * lw * 3 + n[0] * lw * 3
        p.poly([A, A - t[0] * lw * 3, out, B + n[0] * lw * 4, B], OFF)
        p.poly_ink([on(.0, 1 - fold), on(fold * .5, 1.0), on(fold * .56, 1 - fold * .82)], WHT, lw * .8)
    return on


def lanes(p, x0, x1, y0, y1, n, w0, w1, bow=0.0):
    """The hair of a flat brush leaves the paper in long lanes: n of them, open to the right end or the left."""
    for _ in range(n):
        y = p.rng.uniform(y0, y1)
        a = x0 + (x1 - x0) * p.rng.uniform(0, .55)
        b = a + (x1 - x0) * p.rng.uniform(.2, .5)
        p.stroke([(a, y), ((a + b) / 2, y + bow + p.rng.uniform(-1.5, 1.5)), (b, y + p.rng.uniform(-3, 3))], p.rng.uniform(w0, w1), OFF, .15, .3, n=40)


def gleam(p, L, y0, y1, bars):
    """The light lies across his steel in slanted bars, broad and narrow, as it does on the plates he hits with."""
    for u, w in bars:
        x = L * u
        s = (y1 - y0) * p.rng.uniform(.5, .8)
        p.stroke([(x + s * .5, y0), (x, (y0 + y1) / 2 + p.rng.uniform(-3, 3)), (x - s * .5, y1)], w, WHT, press=[(0, .7), (.4, 1), (1, .5)], rough=.13, dry=.3, n=36)


def ragged(p, x, m, h, deep=16):
    """The chopped end of a stroke is hair, not a ruler: it runs out in a few broad tongues, the outer ones furthest,
    with deep tears between them; no two alike."""
    y = m - h / 2 - 4
    back = deep * p.rng.uniform(.1, .5)
    while y < m + h / 2 + 4:                                                     # the line it ends on
        w = h * p.rng.uniform(.12, .3)
        nxt = deep * p.rng.choice((.2, .7, 1.4, 2.1)) * p.rng.uniform(.8, 1.2) * (.55 + .9 * max(0, (y + w - m) / h + .3))
        p.poly([(x + 12, y), (x + 12, y + w + 1), (x - nxt, y + w + 1), (x - back * .8 - nxt * .1, y + w * .4), (x - back * .4, y)], OFF)
        y += w
        back = nxt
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
    """steel on the body: a whole sheet of it stands across the way and whoever is hit is flat against it. Its edge
    comes · it is there · it buckles round him · it tears in two · shavings"""
    p = Page(400, 376, 40 * v + f, (178, 188))
    x, y = p.c
    s = -1 if v else 1

    def q(a, b):
        return (x + a, y + b * s)

    def way(*P):
        return [q(*k) for k in P][::s]                                       # a sheet always runs from the top down
    if f == 0:
        sheet(p, way((-4, -94), (14, -6), (2, 92)), 44, 8, ((.2, .24),))
        flat(p, [q(-104, 16), q(-48, 10)], 22, press=[(0, .1), (.6, 1), (1, .8)], dry=.4)
    elif f in (1, 2):
        g = f - 1
        # the way it came: three short strokes run into its back, no two alike
        for yy, a, b, w in ((-46, 34, 112, 19), (6, 26, 150, 31), (56, 40, 96, 14)):
            p.stroke([q(-a, yy), q(-(a + b) / 2, yy + 5), q(-b - 14 * g, yy + 12)], w - 8 * g, INK, .05, .9, .07, dry=.45 + .4 * g, tines=2 if w > 20 else 0)
        if g == 0:
            sheet(p, way((-20, -120), (12, -44), (14, 36), (-12, 120)), 84, 9, ((.1, .2), (.4, .07), (.62, .13)), 0, (.34, .2), .42)
        else:
            sheet(p, way((46, -124), (24, -46), (24, 40), (44, 118)), 76, 7.5, ((.12, .13), (.72, .12)), .55, (.3, .3), .5)
        plate(p, q(104 + 16 * g, -78 - 10 * g), (-.7 + .9 * g) * s, 46, 21, WHT, 5.5)
        plate(p, q(92 + 18 * g, 84 + 6 * g), (.9 - 1.2 * g) * s, 34, 17, COL, 4.6)
        for a, r0, r1, w in ((-.12, 88, 132, 17), (.24, 92, 118, 10)):
            p.dash(a * s, r0 + 14 * g, r1 + 26 * g, w - 4 * g, INK, head=.1, tail=.88, dry=.6 * g)
    elif f == 3:
        sheet(p, way((44, -146), (72, -112), (78, -66)), 46, 6, ((.24, .24),), 0, (.6, .1))
        sheet(p, way((82, 56), (66, 96), (28, 124)), 40, 6, ((.3, .22),), 0, (.1, .7))
        p.stroke([q(-70, 8), q(-112, 14), q(-150, 22)], 12, INK, .1, .9, .1, dry=.9)
        plate(p, q(130, -70), .9 * s, 38, 17, WHT, 5)
        plate(p, q(126, 64), -.6 * s, 28, 14, COL, 4)
        p.dash(-.02 * s, 116, 160, 9, INK, head=.2, tail=.8, dry=.8)
    else:
        plate(p, q(86, -136), 1.9 * s, 34, 15, WHT, 4.6)
        plate(p, q(60, 134), 2.6 * s, 28, 12, COL, 4)
        plate(p, q(156, -62), 2.0 * s, 24, 11, WHT, 4)
        plate(p, q(142, 78), .3 * s, 18, 9, INK, 1)
    return p


def cut(f, v):
    """his two everyday cuts: a flat brush pulled round once. It bites, dries along the way and is gone in rags."""
    p = Page(384, 92, 300 + 40 * v + f)
    L, m = 384, 46
    if f == 0:
        pr = [(0, .06), (.1, .2), (.36, .62), (.66, .94), (.93, 1), (1, .8)]
        p.stroke([(3, m), (L * .5, m), (L - 5, m)], 82, INK, press=pr, rough=.05, one=.7)
        p.stroke([(L * .2, m + 4), (L * .55, m + 2), (L * .945, m + 3)], 44, COL, press=pr, rough=.1, one=.5)
        gleam(p, L, m - 18, m + 22, ((.56, 9), (.66, 19), (.9, 13)))
        lanes(p, L * .02, L * .7, m + 6, m + 34, 7, 2.2, 5.5)                    # the outer hairs were dry before he began
        p.stroke([(L * .5, m + 25), (L * .84, m + 26)], 7, INK, .5, .3)
        ragged(p, L - 5, m, 78, 24)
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
        p.stroke([(3, m - 8), (L * .5, m - 8), (L - 6, m - 8)], 128, INK, press=pr, rough=.045, one=.7)
        p.stroke([(L * .18, m - 4), (L * .55, m - 6), (L * .955, m - 5)], 70, COL, press=pr, rough=.09, one=.5)
        gleam(p, L, m - 38, m + 27, ((.44, 10), (.54, 26), (.62, 8), (.86, 19)))
        lanes(p, L * .02, L * .74, m + 14, m + 50, 11, 2.6, 7.5)
        p.stroke([(L * .3, m + 44), (L * .56, m + 48)], 8, INK, .5, .5)
        ragged(p, L - 6, m - 8, 122, 40)
    elif f == 1:
        pr = [(0, .04), (.14, .3), (.45, .82), (.9, 1), (1, .8)]
        p.stroke([(3, m - 8), (L * .5, m - 8), (L - 6, m - 8)], 122, INK, press=pr, rough=.06, one=.7)
        p.stroke([(L * .24, m - 20), (L * .6, m - 24), (L * .95, m - 20)], 46, COL, press=pr, rough=.07)
        gleam(p, L, m - 42, m + 2, ((.6, 17), (.68, 6), (.9, 11)))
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
    X = (170, 262, 326, 344, 356)[f]
    k = (.72, .9, 1.0, 1.0, 1.0)[f]

    def w(a, b):
        return (X + a * k, m + b * k)
    drag = [(-74, 10, 96, 20, INK), (-40, 6, 150, 27, INK), (-8, -4, 178, 21, COL), (30, 2, 122, 30, INK), (66, 14, 160, 14, INK)]
    if f < 3:
        for i, (yy, a, l, th, c) in enumerate(drag):
            l = min(l * (.8, 1.05, 1.0)[f], X - 14)
            y2 = yy * p.rng.uniform(.62, .86) + p.rng.uniform(-6, 6)
            p.stroke([w(-a - 12, yy), (X - l * .55, m + (yy + y2) * .5 * k + p.rng.uniform(-5, 5)), (X - l, m + y2 * k)], th * k, c, .05, .85, .07, dry=.35 + .25 * f, tines=2 if th > 18 else 0)
        sheet(p, [w(-24, -100), w(0, -52), w(8, 0), w(2, 50), w(-18, 100)], 62 * k, 8 * k, ((.08, .2), (.38, .08), (.62, .15)), 0, (.3, .3))
        for a, b, t, s in ((52, -78, -.6, 34), (56, 66, .7, 28), (62, -20, .2, 17)):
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
    """hit back all round: plates of steel are thrown off him, one behind the other, each as wide as a shield and none
    like the next; most of them to the front, one small one behind; between them there is nothing"""
    p = Page(430, 430, 1000 + 40 * v + f, None, 160)
    c = p.c
    #      where (degrees), how far out, how long, how broad, how it is turned, where the light lies on it
    P = ((-60, .98, 100, 46, 24, ((.16, .16), (.52, .09))), (2, 1.04, 124, 54, -16, ((.12, .12), (.4, .2), (.7, .06))), (64, 1.02, 86, 44, 30, ((.24, .24),)), (112, .84, 52, 30, -30, ()), (200, .84, 50, 28, 20, ((.3, .2),)))
    if f < 3:
        r = (74, 122, 140)[f]
        for i, (a, k, l, w, tw, lt) in enumerate(P):
            if f == 0 and i == 3:
                continue
            l *= (.74, 1, .66)[f]                                               # they do not grow with the way: they are plates
            w *= (.8, 1, .84)[f]
            m, t = math.radians(a), math.radians(a + 90 + tw * (.4, 1, 3.4)[f])
            q = polar(c, m, r * k)
            d = (math.cos(t), math.sin(t))
            o = (-d[1], d[0]) if -d[1] * math.cos(m) + d[0] * math.sin(m) > 0 else (d[1], -d[0])
            pts = [(q[0] + d[0] * l * u - o[0] * l * .15 * u * u * 2, q[1] + d[1] * l * u - o[1] * l * .15 * u * u * 2) for u in (-.5, -.2, .1, .5)]
            sheet(p, pts, w, 7 - f * .8, lt if f < 2 else lt[:1], .4 if f == 2 and i == 1 else 0, (.0, .0), .42 if f == 1 and i in (1, 2) else 0, (.3, .45))
            h = math.degrees(l * .5 / (r * k))
            for q in (-.42, .3) if i < 3 else (.1,):                              # what each of them drags behind itself
                t = m + math.radians(q * h * 1.2)
                p.dash(t, r * k - w * (1.5, 1.7, 1.5)[f] * (1 + .4 * q), r * k - w * .62, (15, 17, 9)[f] * (1 - .3 * q), INK, head=.75, tail=.2, dry=.3 + .3 * f)
    else:
        for i, (a, r, l, h, col) in enumerate(((-.94, 180, 40, 18, WHT), (.12, 178, 50, 21, COL), (1.2, 182, 36, 16, WHT), (2.05, 172, 24, 11, INK), (3.5, 166, 28, 13, COL))):
            plate(p, polar(c, a, r), a * 2 + i, l, h, col, 5)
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
