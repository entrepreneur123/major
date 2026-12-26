"""Playthings of the ordinary cards (src/augments/perks_toys.gd).

All of them are drawn standing on their ground point: the middle of the page is where the thing touches the
floor (or the middle of the thing, when it flies). COL is the hero's colour in the game.

HOW THICK. The pen of the game is about 3 px wide. A thing that is put into the world smaller than it is drawn
here needs a line that much thicker: lw = 3 / (its radius in the game / the radius of its page)."""
from brush import *


def sm(pts, n=16, sharp=()):
    """A smooth closed outline through the points; the ones in `sharp` stay corners."""
    p = [np.array(q, float) for q in pts]
    m = len(p)
    out = []
    for i in range(m):
        b, c = p[i], p[(i + 1) % m]
        a = b if i in sharp else p[i - 1]
        d = c if (i + 1) % m in sharp else p[(i + 2) % m]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def at(p, pts, dx=0.0, dy=0.0, deg=0.0, k=1.0, kx=1.0):
    """Points given round (0, 0) -> on the page, turned by deg, k times as big, kx times as wide."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    return [(p.c[0] + dx + (x * kx * ca - y * sa) * k, p.c[1] + dy + (x * kx * sa + y * ca) * k) for x, y in pts]


def tear(p, x, y, ang, r, ln, fill=COL, lw=3.6):
    """A drop of water, its round end going along ang (radians), r = how fat, ln = how long its tail."""
    o = [(-ln, 0), (-ln * .45, -r * .42), (r * -.1, -r * .92), (r * .78, -r * .55), (r, r * .06), (r * .7, r * .66), (r * -.12, r * .94), (-ln * .45, r * .36)]
    p.shape(sm(at(p, o, x, y, math.degrees(ang)), 8, (0,)), fill, lw)
    if r > 8 and fill is COL:
        p.stroke(at(p, [(r * .1, -r * .5), (r * .5, -r * .34)], x, y, math.degrees(ang)), r * .3, WHT, .3, .4, n=14)


def union(p, parts, fill, lw):
    """Several fat strokes run together inside ONE contour. parts = [(points, width, press), ...], round at their ends."""
    for g, col in ((lw, INK), (0, fill)):
        for shift in ((0, 0), (lw * .28, lw * .4)) if g else ((0, 0),):
            for pts, w, pr in parts:
                q = curve([(x + shift[0], y + shift[1]) for x, y in at(p, pts)], 60)
                pa, pb = (np.array(v, float) for v in zip(*pr))
                h = np.interp(np.linspace(0, 1, 60), pa, pb) * w / 2 + g
                for c, r in zip(q[::2], h[::2]):
                    p.d.ellipse([(c[0] - r) * SS, (c[1] - r) * SS, (c[0] + r) * SS, (c[1] + r) * SS], fill=col)
                t = np.gradient(q, axis=0)
                t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
                n = np.c_[-t[:, 1], t[:, 0]] * h[:, None]
                p.poly(np.vstack([q + n, (q - n)[::-1]]), col)


# --- 바나나 껍질 ---------------------------------------------------------------------------------------------

def _flap(p, pts, w, lw, fold, side=1, spots=()):
    """One strip of peel along pts. It turns over on its way: up to `fold` (0..1) one sees its skin, then more
    and more of its pale inside, on the side `side` of the way. Brown spots on the skin, a dark tip."""
    c = curve(at(p, pts), 60)
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
    nr = np.c_[-t[:, 1], t[:, 0]] * side
    u = np.linspace(0, 1, 60)
    h = np.interp(u, [0, .2, .45, .74, .92, 1], [.6, .88, 1, .82, .42, .12]) * w / 2
    h = np.convolve(np.pad(h, 4, mode="edge"), np.ones(9) / 9, "valid") * (1 + .04 * noise1(p.rng, 60, 9))
    A, B = c + nr * h[:, None], c - nr * h[:, None]
    p.shape(np.vstack([A, B[::-1]]), WHT, lw)
    k = np.interp(u, [0, max(0, fold - .3), fold, 1], [1.02, 1.02, .2, -.75])       # where the skin ends: +1 = the far edge
    F = c + nr * (h * k)[:, None]
    p.poly(np.vstack([F, B[::-1]]), COL)
    i0 = int(60 * max(0, fold - .22))
    p.stroke(F[i0:56:4], lw * .6, INK, .5, .3, .04, n=40)
    for a, b in spots:
        q = c[int(60 * a)] + nr[int(60 * a)] * b * w
        p.stroke([q - t[int(60 * a)] * 4, q + t[int(60 * a)] * 4], 5, INK, .5, .5, n=12)
    p.stroke(c[48:60:2], w * .5, INK, press=[(0, .1), (.5, 1), (1, .9)], n=20)
    p.blot(c[57], w * .2, INK)


def peel(f, v):
    """0 falling, 1 flat on the floor, 2 and 3 lying there."""
    p = Page(270, 220, 7 * v + f + 1, (134, 146), 60)
    lw = 8.5
    if f == 0:
        # turning in the air: the strips stream up behind it
        _flap(p, [(3, 2), (12, -30), (6, -62), (22, -96)], 30, lw, .2, 1)
        _flap(p, [(-4, 4), (-36, -12), (-44, -48), (-76, -72)], 32, lw, .5, 1, ((.3, -.2),))
        _flap(p, [(6, 4), (38, -10), (54, -42), (88, -58)], 32, lw, .5, -1, ((.36, -.2),))
        p.stroke(at(p, [(1, -8), (1, 14), (-5, 40)]), 23, COL, line=INK, lw=lw, press=[(0, 1), (.5, .72), (1, .55)])
        p.stroke(at(p, [(-4, 34), (-7, 44)]), 15, INK, .1, .1, .03)
        return p
    s, top, d = (1.16, -22, 0) if f == 1 else ((1.0, -42, 0) if f == 2 else (1.03, -40, 3))
    _flap(p, [(6, top + 4), (30, top - 5), (50 * s, top + 8), (76 * s, top + 1 - d)], 25, lw, .3, 1)
    _flap(p, [(-3, top + 4), (-38, top + 1), (-62 * s, top + 34), (-100 * s, -5 - d)], 33, lw, .56, -1, ((.26, 0), (.4, -.12)))
    _flap(p, [(6, top + 6), (40, top + 8), (60 * s, 4), (98 * s, 6 + d)], 33, lw, .56, 1, ((.3, -.05),))
    _flap(p, [(1, top + 6), (-2, -14), (-9 * s, 12), (-34 * s, 36 + d)], 34, lw, .5, 1, ((.3, -.1),))
    # the stalk they all hang from
    p.stroke(at(p, [(1, top + 16), (2, top - 2), (11 - d, top - 30)]), 25, COL, line=INK, lw=lw, press=[(0, 1), (.45, .7), (1, .5)])
    p.stroke(at(p, [(9 - d, top - 25), (13 - d, top - 35)]), 16, INK, .1, .1, .03)
    return p


def bite(f, v):
    """The banana he eats on the run (the middle = his mouth, he looks to +x): whole, half, the last bit."""
    p = Page(170, 190, 3 * v + f + 1, (50, 50), 50)
    lw = 8.5
    k = (0, 20, 36)[f]
    a, b, c, d = (0, 0), (34 - k * .7, 24 - k * .5), (54 - k, 58 - k), (56 - k * .9, 104 - k * .8)
    # the skin, pulled down: three strips hanging over, the end he holds it by
    p.stroke(at(p, [a, b, c]), 33, WHT, line=INK, lw=lw, press=[(0, .62), (.4, 1), (1, 1)])
    p.stroke(at(p, [(8, 9), (b[0] - 2, b[1] + 3)]), 4.5, INK, .4, .6, n=20)
    p.stroke(at(p, [c, (c[0] + 6, c[1] + 22), d]), 34, COL, line=INK, lw=lw, press=[(0, 1), (.6, .85), (1, .4)])
    p.stroke(at(p, [(d[0] + .5, d[1] - 6), (d[0] - 2, d[1] + 6)]), 14, INK, .1, .1, .03)
    for q, w in (([(c[0] - 13, c[1] + 1), (c[0] - 36, c[1] + 5), (c[0] - 42, c[1] + 30)], 22), ([(c[0] + 13, c[1] - 7), (c[0] + 37, c[1] - 8), (c[0] + 46, c[1] + 15)], 22), ([(c[0] - 1, c[1] - 2), (c[0] - 7, c[1] + 14), (c[0] - 12, c[1] + 34)], 22)):
        p.stroke(at(p, q), w, COL, line=INK, lw=lw * .9, press=[(0, .9), (.6, .8), (1, .3)])
    return p


def _puff(p, x, y, k, lw, side=1):
    """A lump of dust or breath running off to the side it is thrown: round in front, torn to a tail behind."""
    o = [(-34, 9), (-14, 1), (-15, -14), (0, -22), (10, -17), (22, -21), (33, -9), (28, 2), (35, 11), (20, 17), (4, 13), (-12, 14)]
    p.shape(sm(at(p, [(a * side, b) for a, b in o], x, y, 0, k), 9, (0,)), WHT, lw)
    p.stroke(at(p, [(a * side, b) for a, b in ((-3, -6), (6, -9), (13, -3))], x, y, 0, k), lw * .7, INK, .3, .6, n=24)


def bump(f, v):
    """Somebody sat down hard: the floor answers. Middle = where he landed, +y = the floor."""
    p = Page(320, 170, 11 * v + f + 3, (160, 118), 80)
    if f == 0:
        p.flare(at(p, [(0, -6)])[0], 62, 9, WHT, .5, 8.5, sq=.62)
        for a in (-2.7, -2.1, -1.0, -.4):
            p.dash(a, 74, 98, 9, INK, tail=.8)
    elif f == 1:
        _puff(p, -66, -6, 1.02, 8, -1)
        _puff(p, 64, -5, .82, 8)
        for a, l in ((-2.35, 100), (-1.5, 88), (-.75, 104)):
            p.dash(a, l - 30, l, 11, COL if a == -1.5 else INK, tail=.9)
    elif f == 2:
        _puff(p, -92, -10, .9, 8, -1)
        _puff(p, 92, -9, .74, 8)
        for a, l in ((-2.1, 108), (-1.0, 110)):
            p.dash(a, l - 18, l, 9, INK, tail=.9)
    else:
        for sx, w in ((-1, 11), (1, 9)):
            p.stroke(at(p, [(sx * 96, -10), (sx * 110, -15), (sx * 126, -12)]), w, INK, .5, .3, n=24)
    return p


def skid(f, v):
    """What a sliding thing leaves on the floor: laid from where it began to where it is."""
    p = Page(240, 54, 5 * v + f + 1, (0, 27))
    y = 27
    if f == 0:
        p.stroke([(4, y + 4), (110, y - 3), (236, y)], 17, INK, .5, .12, .08, .5)
        p.stroke([(60, y - 14), (150, y - 15), (226, y - 12)], 6, INK, .4, .4, .05, .3)
    elif f == 1:
        p.stroke([(40, y + 2), (140, y - 3), (232, y)], 13, INK, .7, .2, .1, .9)
        p.stroke([(110, y - 14), (170, y - 15), (220, y - 12)], 5, INK, .5, .5, .05, .4)
    else:
        p.stroke([(120, y), (180, y - 3), (230, y - 1)], 8, INK, .8, .3, .1, .9)
        p.stroke([(60, y + 6), (90, y + 5), (112, y + 6)], 5, INK, .5, .5, .1)
    return p


# --- 물풍선 -------------------------------------------------------------------------------------------------

def bal(f, v):
    """A water balloon on its way to +x, its knot behind it. It wobbles: long, fat, crooked."""
    p = Page(170, 150, 3 * v + f + 1, (90, 75), 50)
    lw = 8.5
    body = [
        [(-40, 2), (-30, -20), (-4, -34), (28, -30), (48, -8), (46, 16), (24, 32), (-6, 33), (-30, 20)],
        [(-33, -2), (-26, -28), (2, -45), (28, -38), (39, -8), (36, 24), (14, 43), (-12, 40), (-29, 20)],
        [(-38, -4), (-26, -26), (0, -30), (26, -40), (46, -18), (42, 12), (22, 28), (2, 42), (-26, 24)],
    ][f]
    # the knot: a twist and its little lip
    kx = body[0][0]
    p.shape(at(p, [(kx - 17, -12 + 4 * f), (kx - 11, 0), (kx - 18, 11 + 2 * f), (kx + 4, 6), (kx + 4, -5)]), COL, lw)
    p.shape(sm(at(p, body)), COL, lw)
    # light on its skin, and the water line leaning over inside
    hi = [[(-14, -19), (4, -25), (22, -21)], [(-14, -26), (2, -33), (17, -29)], [(-18, -17), (-2, -22), (14, -25)]][f]
    p.stroke(at(p, hi), 11, WHT, .35, .5, .06)
    p.blot(at(p, [(hi[2][0] + 11, hi[2][1] + 6)])[0], 5.5, WHT)
    p.stroke(at(p, [(-20, 18), (0, 24 + 4 * (f == 1)), (22, 17)]), 6.5, INK, .5, .6, .05)
    return p


def _splash(p, T, R, lw, y=0.0):
    """Water thrown up from the floor: one torn sheet with tongues T = [(foot x, tip x, tip y, width), ...] that
    lean outward, sharp at their ends, over a wet edge R wide on each side."""
    o = [(-R, y + 1)]
    for i, (x0, x1, y1, w) in enumerate(T):
        s = 1 if x1 >= x0 else -1
        a, b = x0 - w / 2, x0 + w / 2
        # up its outer side in a hollow, down its inner side in a belly
        o += [(a, y - abs(y1) * .16)] if i else []
        o += [(a * .62 + x1 * .38 - 1, y + y1 * .52), (x1, y + y1), (b * .5 + x1 * .5 + 1, y + y1 * .5)]
    o += [(R, y + 1), (R * .55, y + 12), (0, y + 16), (-R * .6, y + 11)]
    tips = [0]
    k = 1
    for i in range(len(T)):
        k += 1 if i else 0
        tips.append(k + 1)
        k += 3
    p.shape(sm(at(p, o), 9, tuple(tips) + (k,)), COL, lw)
    for x0, x1, y1, w in T:
        p.stroke(at(p, [(x0, y - 4), (x0 * .72 + x1 * .28, y + y1 * .34), (x0 * .38 + x1 * .62, y + y1 * .66)]), w * .3, WHT, .5, .6, .05, n=30)


def wet(f, v):
    """The balloon bursts on the floor (the middle of the page = the spot)."""
    p = Page(360, 280, 17 * v + f + 5, (180, 200), 100)
    lw = 6
    if f == 0:
        # torn skin and the first jet
        p.flare(at(p, [(0, -26)])[0], 62, 9, COL, .55, lw, sq=.8)
        p.flare(at(p, [(0, -24)])[0], 34, 7, WHT, .6, 0, None, sq=.8)
        for a, l in ((-2.6, 88), (-1.9, 98), (-1.2, 94), (-.5, 88)):
            tear(p, math.cos(a) * l, math.sin(a) * l * .8 - 10, a, 9, 24)
    elif f == 1:
        _splash(p, [(-46, -88, -42, 24), (-26, -48, -96, 27), (-2, -8, -66, 22), (20, 34, -112, 27), (44, 82, -52, 24)], 66, lw)
        for x, y, a, r in ((-74, -92, -2.2, 8), (-22, -124, -1.8, 10), (66, -102, -1.0, 9), (104, -62, -.6, 7)):
            tear(p, x, y, a, r, 20)
    elif f == 2:
        _splash(p, [(-72, -126, -30, 24), (-48, -86, -84, 28), (-20, -32, -58, 24), (8, 6, -104, 26), (34, 64, -66, 25), (66, 122, -44, 26)], 92, lw)
        for x, y, a, r in ((-134, -52, 2.7, 9), (-112, -104, -2.3, 11), (-34, -108, -1.7, 8), (30, -140, -1.3, 11), (92, -98, -.8, 10), (142, -66, -.4, 9)):
            tear(p, x, y, a, r, 20)
    elif f == 3:
        # the wall falls back outward, the floor shines where it was
        p.stroke(at(p, [(-104, 4), (-40, 17), (22, 16), (100, 2)]), 15, COL, .35, .35, .1, line=INK, lw=4.4)
        p.stroke(at(p, [(-52, -14), (-12, -19), (30, -16)]), 6, INK, .4, .5, .08)
        for x, y, a, r in ((-132, -26, 2.2, 12), (-86, -78, 2.5, 13), (-10, -98, 1.8, 11), (62, -88, .9, 14), (134, -34, .8, 12)):
            tear(p, x, y, a, r, 24)
    else:
        for q, w, c in (([(-138, -2), (-110, 12), (-74, 20)], 9, COL), ([(48, 22), (98, 14), (130, 2)], 10, COL), ([(-34, -22), (-4, -25), (22, -22)], 5, INK), ([(-22, 28), (4, 30), (20, 28)], 6, INK)):
            p.stroke(at(p, q), w, c, .4, .4, .1)
        for x, y in ((-116, -26), (-36, -44), (52, -38), (112, -22)):
            tear(p, x, y, 1.57, 8, 13)
    return p


def drip(f, v):
    """Somebody is soaked: two drops at a time run off him (the middle = his head)."""
    p = Page(130, 160, 5 * v + f + 2, (65, 36), 40)
    y = [2, 38, 80][f]
    for x, dy, r in (((-30, 6, 6.5), (24, -8, 8)), ((-36, 0, 8), (16, 10, 6)), ((-24, -8, 6), (32, 4, 7)))[f]:
        tear(p, x, y + dy, 1.57, r * (1, 1, .85)[f], (10, 18, 14)[f])
    return p


# --- 눈덩이 -------------------------------------------------------------------------------------------------

def ball(f, v):
    """A snowball rolling to +x: the curl it was rolled up in, its crumbs and the twig in it go round. The middle
    of the page is its middle."""
    p = Page(160, 160, 31 + 7 * v, (80, 80), 56)
    lw = 8
    turn = 90 * f
    out = [(math.cos(a) * r, math.sin(a) * r) for a, r in zip(np.linspace(0, TAU, 11, endpoint=False), (54, 58, 55, 57, 53, 58, 56, 54, 58, 55, 57))]
    skin = sm(at(p, out, deg=turn / 4 + 22.5 * f))
    p.shape(skin, WHT, lw)
    # its shaded side stays below on the far side, whatever the ball does: a sickle right along the edge
    d = np.asarray(skin, float) - at(p, [(0, 0)])[0]
    a = np.degrees(np.arctan2(d[:, 1], d[:, 0]))
    k = [i for i in np.argsort(a) if -28 < a[i] < 118]
    thick = [1 - .34 * max(0.0, math.sin(math.radians((a[i] + 28) / 146 * 180))) ** 1.2 for i in k]
    p.poly(np.vstack([d[k], (d[k] * np.array(thick)[:, None])[::-1]]) + at(p, [(0, 0)])[0], COL)
    # one long curl, off the middle, with an open end: snow laid on in turns
    curl = [polar((-5, -5), math.radians(a + turn), r) for a, r in ((200, 30), (250, 29), (300, 27), (350, 24), (40, 20), (90, 16), (140, 11), (195, 7))]
    p.stroke(at(p, curl), 7.5, INK, .35, .55, .05, n=60)
    for a, r, l in ((176, 42, 9), (154, 38, 6)):
        c = polar((0, 0), math.radians(a + turn), r)
        p.stroke(at(p, [polar(c, math.radians(a + turn + 60), -l / 2), polar(c, math.radians(a + turn + 60), l / 2)]), 7, INK, .5, .6, .06, n=20)
    a = math.radians(-50 + turn)
    q = [polar((0, 0), a, 46), polar((0, 0), a + .06, 60), polar((0, 0), a - .05, 70)]
    p.stroke(at(p, q), 10, INK, .2, .5, .05, n=20)
    p.stroke(at(p, [polar((0, 0), a + .03, 58), polar((0, 0), a + .22, 67)]), 7.5, INK, .2, .5, .05, n=20)
    return p


def pow_(f, v):
    """A snowball bursts: lumps fly on to +x and fall apart."""
    p = Page(300, 250, 13 * v + f + 9, (120, 125), 90)
    lw = 7.5

    def lump(x, y, r):
        # a crumb of packed snow: broken off flat on one side, drawn long the way it flies
        w = math.atan2(y, x)
        o = [(1.25, .1), (.7, .72), (-.35, .8), (-1.0, .35), (-.72, -.5), (.1, -.85), (.85, -.55)]
        k = p.rng.uniform(.84, 1.14, 7)
        q = [(a * r * m, b * r * m) for (a, b), m in zip(o, k)]
        p.shape(sm(at(p, q, x, y, math.degrees(w)), 8, (2, 4)), WHT, lw * (.85 if r < 14 else 1))
        if r > 15:
            p.stroke(at(p, [(x - r * .5, y + r * .3), (x + r * .05, y + r * .5), (x + r * .6, y + r * .2)]), r * .34, COL, .4, .5, .1, n=30)
    if f == 0:
        o = [(44, 50), (92, 26), (60, 4), (104, -24), (52, -30), (40, -76), (8, -40), (-30, -58), (-28, -16), (-62, -4), (-34, 16), (-44, 52), (-4, 36), (14, 72)]
        p.shape(sm(at(p, o), 9), WHT, lw)
        p.stroke(at(p, [(-20, 20), (8, 31), (40, 20), (56, 6)]), 14, COL, .4, .5, .1)
        for a in (-1.15, .75, -.05):
            p.dash(a, 100, 126, 11, INK, tail=.9)
    elif f == 1:
        for x, y, r in ((62, -34, 24), (74, 26, 27), (18, 52, 19), (8, -58, 20), (-26, 6, 17), (108, -4, 15)):
            lump(x, y, r)
        for a in (-1.0, -.3, .35, 1.0, 2.6, -2.5):
            p.dash(a, 92, 116, 10, INK, tail=.9)
    elif f == 2:
        for x, y, r in ((92, -58, 17), (112, 24, 19), (36, 78, 14), (10, -84, 14), (-46, 16, 11), (140, -18, 9), (62, -6, 9)):
            lump(x, y, r)
    else:
        for x, y, r in ((116, -66, 15), (134, 40, 17), (46, 96, 13), (8, -96, 13), (-62, 30, 11)):
            a = math.atan2(y, x)
            p.stroke(at(p, [(x - math.cos(a) * r, y - math.sin(a) * r), (x + math.cos(a) * r * .4, y + math.sin(a) * r * .4)]), r * .75, INK, .6, .3, n=20)
    return p


# --- 동전 줍기 ----------------------------------------------------------------------------------------------

def coin(f, v):
    """A coin spinning about its upright axis: face, turned, edge, turned back. Drawn in GOLD with a white light
    (mode GOLD, col = Pal.LIGHT)."""
    p = Page(136, 128, 3 * v + 1, (68, 64), 42)
    lw = 9
    kx = (1.0, .66, .2, .66)[f]
    a = np.linspace(0, TAU, 14, endpoint=False)
    rr = (42, 40, 42, 41, 43, 41, 40, 42, 41, 43, 42, 40, 41, 42)
    o = [(math.cos(t) * r, math.sin(t) * r) for t, r in zip(a, rr)]
    if f == 2:
        p.shape(sm(at(p, [(-12, -37), (0, -42), (12, -37), (13, 0), (12, 37), (0, 42), (-12, 37), (-13, 0)]), 8), WHT, lw)
        for y in (-22, -8, 7, 21):
            p.stroke(at(p, [(-6, y), (6, y + 1)]), 6, INK, .3, .3, n=14)
        return p
    side = 0 if f == 0 else (8 if f == 1 else -8)
    if side:
        p.shape(sm(at(p, o, side, 0, 0, 1, kx), 8), WHT, lw)
    p.shape(sm(at(p, o, -side * .35, 0, 0, 1, kx), 8), WHT, lw)
    # a face that is pleased about it
    d = -side * .35
    for x in (-13, 12):
        p.stroke(at(p, [(x, -17), (x + 1, -3)], d, 0, 0, 1, kx), 11 * max(kx, .7), INK, .2, .3, .03, n=20)
    p.stroke(at(p, [(-22, 9), (-10, 20), (6, 21), (21, 8)], d, 0, 0, 1, kx), 9.5, INK, .2, .25, .04, n=40)
    return p


def glint(f, v):
    """Picked up: a short bright answer."""
    p = Page(190, 190, 7 * v + f + 3, (95, 95), 60)
    A = [(-1.9, 1.0), (-1.1, .8), (-.35, 1.05), (.6, .7), (2.5, .75), (-2.75, .9)]
    r0, r1, w = ((14, 44, 11), (36, 68, 10), (60, 76, 7))[f]
    for a, k in A:
        p.dash(a + .1 * f, r0, r1 * k + (0 if f else 6), w, INK if k < .85 else WHT, tail=.8) if k < .85 else p.stroke([polar(p.c, a + .1 * f, r0), polar(p.c, a + .1 * f, r1 * k + 6)], w, WHT, .3, .7, .05, line=INK, lw=3.6, n=30)
    return p


# --- 가위바위보 ---------------------------------------------------------------------------------------------

def hand(f, v):
    """0 rock, 1 scissors, 2 paper: a big glove on a short sleeve, held up. The middle = the middle of the palm."""
    p = Page(196, 236, 11 * v + f + 1, (98, 132), 80)
    lw = 7
    j = (0, 1.6)[v % 2]
    F = [(0, .9), (.6, 1), (1, .94)]                  # the pressure of a finger
    # sleeve, and the rolled edge of the glove
    p.stroke(at(p, [(2, 40), (3 + j, 84)]), 48, COL, line=INK, lw=lw, press=[(0, .84), (1, 1)], rough=.01)
    p.stroke(at(p, [(4, 60), (5 + j, 82)]), 6, INK, .5, .3)
    palm = ([(0, -8), (1, 12), (2, 20)], 74, [(0, .92), (.5, 1), (1, .86)])
    cuff = ([(-25, 47), (1, 51), (28, 46)], 13, F)
    if f == 0:
        union(p, [cuff], WHT, lw)
        union(p, [palm] + [([(x, -2), (x + .4 * j, y)], 21, F) for x, y in ((-28, -29), (-9, -36), (11, -36), (29, -29))], WHT, lw)
        for x, y in ((-18.5, -32), (1, -36), (20.5, -32)):
            p.stroke(at(p, [(x, y), (x + .6, y + 14), (x - .4, y + 30)]), 6.5, INK, .1, .5, .04, n=30)
        union(p, [([(-31, 20), (-14, 15), (8, 9 + j)], 21, F)], WHT, lw)
        p.stroke(at(p, [(5, 3 + j), (12, 5 + j), (13, 12 + j)]), 5, INK, .4, .4, n=16)
        p.poly(at(p, [(-32, 22), (-22, 12), (-14, 26), (-24, 35)]), WHT)
    elif f == 1:
        union(p, [cuff], WHT, lw)
        union(p, [palm, ([(-15, -20), (-24, -56), (-37 - j, -92)], 22, F), ([(9, -20), (20, -56), (35 + j, -90)], 22, F)], WHT, lw)
        for x, y in ((15, 0), (31, 4)):
            union(p, [([(x, y + 14), (x, y - 6)], 17, F)], WHT, lw * .92)
        union(p, [([(-31, 18), (-12, 13), (17, 10 + j)], 21, F)], WHT, lw)
        p.stroke(at(p, [(14, 4 + j), (21, 6 + j), (22, 13 + j)]), 5, INK, .4, .4, n=16)
        p.poly(at(p, [(-32, 20), (-22, 10), (-14, 24), (-24, 33)]), WHT)
    else:
        union(p, [cuff], WHT, lw)
        union(p, [palm, ([(-24, -14), (-40, -46), (-52 - j, -72)], 20, F), ([(-10, -20), (-15, -60), (-18, -94)], 21, F), ([(9, -20), (15, -60), (21 + j, -91)], 21, F),
                  ([(25, -14), (40, -44), (54 + j, -66)], 19, F), ([(-18, 24), (-48, 12), (-66 - j, -10)], 21, F)], WHT, lw)
        p.stroke(at(p, [(-20, 2), (-5, 10), (4, 27)]), 6, INK, .4, .6, n=30)
        p.stroke(at(p, [(-15, -11), (6, -8), (25, 0)]), 6, INK, .4, .6, n=30)
    return p


def rays(f, v):
    """Tada: short strokes thrown out round something that has just shown itself."""
    p = Page(340, 340, 7 * v + f + 3, (170, 170), 110)
    r0, r1, w = ((76, 122, 15), (102, 148, 13), (136, 158, 8))[f]
    n = 11
    for i in range(n):
        a = TAU * i / n + p.rng.uniform(-.1, .1)
        k = p.rng.uniform(.0, .3)
        p.dash(a, r0 + 12 * (i % 2), r1 - (r1 - r0) * k + 8 * (i % 2), w, COL if i % 3 == 0 else INK, head=.35, tail=.75, bend=.06)
    return p


# --- 허수아비 -----------------------------------------------------------------------------------------------

def _straw(p, x, y, a, l, n, w=5, spread=.9):
    for i in range(n):
        b = a + spread * ((i + .5) / n - .5) * 2 + p.rng.uniform(-.1, .1)
        k = l * p.rng.uniform(.75, 1.1)
        p.stroke(at(p, [(x, y), (x + math.cos(b) * k * .5, y + math.sin(b) * k * .5 - 1), (x + math.cos(b) * k, y + math.sin(b) * k)]), w, INK, .15, .6, .05, n=24)


def crow(f, v):
    """The scarecrow (the foot of its pole in the middle). 0 and 1 standing, 2 struck, 3 and 4 it falls apart. The
    game leans it, stretches it and puts the hero's hat on it: its head is at (0, -109), its hands at (66, -74)
    of 100 (PerksToys.SCARE_HEAD / SCARE_HAND)."""
    p = Page(270, 250, 23 * v + f + 1, (135, 206), 100)
    lw = 5.0
    if f >= 3:
        k = f - 3
        R = p.rng
        for i in range(15 - 5 * k):
            a = R.uniform(-2.9, -.25)
            d = R.uniform(34, 78) + 34 * k
            x, y = math.cos(a) * d * 1.2, -56 + math.sin(a) * d * .8 + 22 * k
            b = a + R.uniform(-.7, .7)
            l = R.uniform(12, 20) * (1 - .25 * k)
            p.stroke(at(p, [(x, y), (x + math.cos(b) * l, y + math.sin(b) * l * .8), (x + math.cos(b) * l * 1.9, y + math.sin(b) * l * 1.6)]), 6 - k, INK, .2, .6, n=24)
        if k == 0:
            p.stroke(at(p, [(-3, 4), (3, -34), (24, -74)]), 7, WHT, .1, .1, .06, line=INK, lw=4.2)
            p.shape(sm(at(p, [(-46, -66), (-26, -84), (-2, -72), (22, -88), (42, -66), (24, -54), (28, -34), (0, -44), (-22, -30), (-20, -52)]), 8, (0, 4, 6, 8)), COL, lw)
        else:
            p.stroke(at(p, [(-44, 3), (0, -2), (46, 1)]), 6, WHT, .1, .1, .06, line=INK, lw=4)
            # the shirt in a heap, one sleeve thrown out, the sack rolled off
            p.shape(sm(at(p, [(-58, 2), (-54, -10), (-34, -11), (-22, -24), (-6, -19), (6, -27), (20, -14), (34, -13), (30, 3), (8, 1), (-6, 7), (-26, 1), (-40, 7)]), 8, (0, 1, 8)), COL, lw)
            p.stroke(at(p, [(-32, -8), (-22, -4), (-14, -10)]), 3.8, INK, .2, .6)
            p.stroke(at(p, [(4, -18), (8, -8), (18, -5)]), 3.8, INK, .2, .6)
        return p
    lean, up = ((-.8, 1.0), (.8, 1.0), (0, .96))[f]
    X = 1.0 / math.sqrt(up)

    def P(pts):
        return at(p, [(x * X, y * up) for x, y in pts], deg=lean)

    def K(pts, *a, **b):
        p.stroke(P(pts), *a, **b)

    def S(x, y, a, *r):
        q = P([(x, y)])[0]
        _straw(p, q[0] - p.c[0], q[1] - p.c[1], a + math.radians(lean), *r)
    # the pole, a crooked one, stuck into the floor
    K([(1, 4), (-2, -40), (1, -92)], 7.5, WHT, .02, .02, .07, line=INK, lw=4.2)
    p.stroke(at(p, [(-13, 3), (0, 6), (15, 2)]), 5, INK, .3, .4)
    # a shirt that is far too wide, straw out of its sleeves and its hem
    sag = (0, 1.5, -9)[f]
    S(-55, -74 + sag, math.pi - .12, 24, 5, 4.6, .7)
    S(55, -76 + sag, .12, 24, 5, 4.6, .7)
    S(-1, -40, math.pi / 2, 19, 6, 4.4, .85)
    p.shape(sm(P([(-58, -83 + sag), (-26, -91), (0, -94), (26, -92), (58, -86 + sag), (60, -67 + sag), (34, -66), (22, -60), (25, -36), (13, -41), (3, -34), (-10, -41), (-23, -34), (-21, -60), (-33, -66), (-59, -64 + sag)]), 8, (0, 4, 5, 8, 9, 10, 11, 12, 15)), COL, lw)
    # sleeve creases, a patch, sewn on
    K([(-33, -68), (-27, -76)], 3.6, INK, .1, .6, n=16)
    K([(34, -69), (28, -77)], 3.6, INK, .1, .6, n=16)
    p.poly_ink(P([(-1, -64), (17, -66), (18, -49), (2, -47)]), WHT, 2.6)
    for q in ([(15, -58), (22, -57)], [(-4, -56), (3, -56)]):
        K(q, 3, INK, .2, .2, n=12)
    # the head: a stuffed sack tied at the neck, straw where it was sewn up
    S(0, -124, -math.pi / 2, 14, 4, 4.4, .8)
    p.shape(sm(P([(-6, -92), (-15, -98), (-18, -110), (-13, -122), (0, -127), (13, -122), (18, -110), (15, -98), (6, -92), (12, -86), (0, -89), (-12, -85)])), WHT, lw)
    K([(-8, -92), (0, -90), (9, -93)], 5, INK, .1, .1, n=20)
    for sx in (-7, 7):
        if f == 2 or sx > 0:
            K([(sx - 3.6, -114), (sx + 3.6, -107)], 4, INK, .1, .1, n=14)
            K([(sx + 3.6, -114), (sx - 3.6, -107)], 4, INK, .1, .1, n=14)
        else:
            p.blot(P([(sx, -110)])[0], 4.0, INK)
    K([(-9, -100), (-1, -97), (9, -101)], 3.6, INK, .15, .15, n=24)
    for sx in (-5, 0, 5):
        K([(sx, -102), (sx, -95)], 2.8, INK, .2, .2, n=12)
    return p


# --- 종이비행기 ---------------------------------------------------------------------------------------------

def plane(f, v):
    """A folded dart flying to +x, a little of its underside showing. 0 - 2 its wings give in the air."""
    p = Page(190, 140, 3 * v + f + 1, (97, 71), 62)
    lw = 8
    b = (0, 5, -4)[f]
    N = (72, 3)
    p.poly_ink(at(p, [N, (-34, -43 - b), (-46, -8)]), WHT, lw)                      # the far wing
    p.poly_ink(at(p, [N, (-46, -6), (-40, 28)]), COL, lw)                          # the fold it is held by
    p.poly_ink(at(p, [N, (-70, 6 - b * 1.4), (-46, -9)]), WHT, lw)                  # the near wing
    p.stroke(at(p, [(60, 1), (10, -4), (-38, -8)]), 5.5, INK, .1, .6, .04)
    return p


def fold(f, v):
    """A sheet, folded once, folded again."""
    p = Page(150, 140, 3 * v + f + 1, (75, 70), 50)
    lw = 8.5
    if f == 0:
        p.poly_ink(at(p, [(-32, -44), (30, -48), (36, 40), (-28, 46)]), WHT, lw)
        for y in (-24, -8, 9):
            p.stroke(at(p, [(-18, y), (2, y - 2), (20, y - 1 - (y == 9) * 0)]), 7, COL, .2, .4, .05, n=30)
    elif f == 1:
        p.poly_ink(at(p, [(0, -50), (30, -14), (32, 42), (-30, 44), (-31, -12)]), WHT, lw)
        p.poly_ink(at(p, [(0, -48), (27, -14), (1, -6)]), COL, lw * .75)
        p.poly_ink(at(p, [(0, -48), (-28, -12), (-1, -6)]), WHT, lw * .75)
        p.stroke(at(p, [(0, -44), (1, 0), (0, 40)]), 6, INK, .1, .3)
    else:
        p.poly_ink(at(p, [(48, -22), (-36, 6), (-20, 30)]), COL, lw)
        p.poly_ink(at(p, [(48, -24), (-44, -14), (-34, 8)]), WHT, lw)
    return p


def trail(f, v):
    """The way it came: a line of dashes, oldest first."""
    p = Page(330, 22, 5 * v + f + 1, (0, 11))
    x = 6 + 9 * f
    i = 0
    while x < 316:
        l = 15 + 5 * p.rng.uniform(-1, 1) + x * .02
        w = 7 + 5 * x / 330
        if x + l < 326:
            p.stroke([(x, 11 + p.rng.uniform(-1, 1)), (x + l, 11 + p.rng.uniform(-1, 1))], w, INK, .3, .4, .05, n=20)
        x += l + 18 + (i % 3)
        i += 1
    return p


def crump(f, v):
    """It hits nose first: a crushed paper, creases, and it is gone."""
    p = Page(200, 180, 7 * v + f + 5, (100, 90), 60)
    lw = 7.5
    if f == 0:
        p.poly_ink(at(p, [(26, -6), (2, -40), (-36, -30), (-14, -6), (-42, 18), (0, 30), (6, 8)]), WHT, lw)
        p.stroke(at(p, [(18, -4), (-6, -14), (-26, -24)]), 5.5, INK, .1, .5)
        p.poly(at(p, [(-14, -4), (-34, 16), (-4, 22), (0, 4)]), COL)
        for a in (-.9, -.2, .5):
            p.dash(a, 44, 74, 9, INK, tail=.8)
    elif f == 1:
        o = [(24, -8), (14, -24), (-4, -20), (-20, -26), (-28, -6), (-20, 10), (-24, 22), (-2, 26), (10, 18), (26, 14), (20, 2)]
        p.poly_ink(at(p, o), WHT, lw)
        for q in ([(-18, -14), (-4, -4), (12, -14)], [(-4, -4), (-8, 14)], [(-2, -2), (16, 8)]):
            p.stroke(at(p, q), 5.5, INK, .1, .4, n=24)
        for a in (-1.2, -.35, .6, 2.6):
            p.dash(a, 58, 80, 7, COL if a == -.35 else INK, tail=.8)
    else:
        o = [(18, 22), (12, 8), (-2, 10), (-14, 4), (-20, 18), (-14, 28), (-18, 38), (0, 42), (9, 36), (20, 34)]
        p.poly_ink(at(p, o), WHT, 7)
        p.stroke(at(p, [(-10, 14), (0, 24), (11, 18)]), 5, INK, .1, .4, n=24)
        for x in (-34, 34):
            p.stroke(at(p, [(x, 34), (x * 1.35, 30)]), 6, INK, .3, .6, n=20)
    return p


# --- 아슬아슬 -----------------------------------------------------------------------------------------------

def sweat(f, v):
    """That was close: drops jump off his brow (the middle = his head)."""
    p = Page(250, 190, 3 * v + f + 2, (125, 128), 60)
    D = [(-2.35, 1.0, 10), (-1.62, 1.08, 13), (-.85, .96, 11)]
    if f == 0:
        for a, k, r in D:
            tear(p, *polar((0, 0), a, 46 * k), a, r * .75, 14, WHT, 6)
    elif f == 1:
        for a, k, r in D:
            tear(p, *polar((0, 0), a, 82 * k), a, r, 28, lw=6.5)
        for a in (-2.85, -.3):
            p.dash(a, 48, 68, 9, INK, tail=.6)
    elif f == 2:
        for a, k, r in D:
            x, y = polar((0, 0), a, 94 * k)
            tear(p, x * 1.14, y + 6, 1.57 + (.8 if x < -9 else -.8 if x > 9 else 0), r * 1.08, 17, lw=6.5)
    else:
        for a, k, r in D[::2]:
            x, y = polar((0, 0), a, 88 * k)
            tear(p, x * 1.4, y + 44, 1.57, r * .85, 20, lw=6.5)
    return p


def phew(f, v):
    """The breath he lets go, blown to +x (the middle = his mouth)."""
    p = Page(200, 120, 5 * v + f + 4, (24, 66), 60)
    if f == 0:
        p.stroke(at(p, [(8, 0), (24, -7), (44, -4)]), 10, INK, .3, .6)
        p.stroke(at(p, [(10, 11), (22, 13), (34, 10)]), 8.5, INK, .3, .6)
    elif f == 1:
        _puff(p, 50, -1, 1.0, 7.5)
    elif f == 2:
        _puff(p, 84, -10, 1.18, 7.5)
        p.stroke(at(p, [(22, 8), (34, 6), (44, 8)]), 8, INK, .4, .5, n=24)
    else:
        _puff(p, 116, -26, .7, 7)
        p.stroke(at(p, [(74, -2), (84, -5), (94, -3)]), 7, INK, .4, .5, n=24)
    return p


def face(f, v):
    """The picture of the card: he shuts his eyes and lets his breath go."""
    p = Page(240, 210, 3, (100, 126), 60)
    lw = 5.6
    o = [(math.cos(a) * r, math.sin(a) * r) for a, r in zip(np.linspace(0, TAU, 11, endpoint=False), (45, 47, 46, 44, 46, 47, 45, 46, 44, 46, 47))]
    p.shape(sm(at(p, o), 9), WHT, lw)
    p.stroke(at(p, [(-6, -12), (4, -4), (14, -11)]), 6.5, INK, .2, .3, n=24)
    p.stroke(at(p, [(23, -11), (31, -4), (39, -12)]), 6.5, INK, .2, .3, n=24)
    p.shape(sm(at(p, [(24, 11), (32, 9), (36, 16), (32, 24), (24, 23), (20, 17)]), 7), INK, 2)
    _puff(p, 82, 20, 1.0, 5)
    for a, k, r in ((-2.55, 68, 10), (-1.8, 72, 13), (-1.05, 68, 10)):
        tear(p, *polar((0, 0), a, k + 12), a, r, 20, lw=5)
    return p


def tex(fn, q, big=(), qb=1.0):
    """Keeps a drawing at `q` of its size in the picture (the frames in `big`, the ones a card shows, at `qb`): what
    is small in the round needs few pixels. About 1.5 of them to a px of the game are enough, q = 2 x its radius in
    the game / the radius of its page."""
    def draw(f, v):
        p = fn(f, v)
        k = qb if f in big else q
        p.c, p.r, whole = (p.c[0] * k, p.c[1] * k), p.r * k, p.done
        p.done = lambda s: whole(s * k)
        return p
    return draw


BOOK = {
    "peel": (tex(peel, .6, (2,), .9), 4, 1, False), "bite": (tex(bite, .7), 3, 1, False), "bump": (tex(bump, .7), 4, 1, False), "skid": (tex(skid, .6), 3, 1, True),
    "bal": (tex(bal, .7, (0,)), 3, 1, False), "wet": (tex(wet, .8), 5, 1, False), "drip": (tex(drip, .8), 3, 1, False),
    "ball": (tex(ball, .74, (0,), .9), 4, 1, False), "pow": (tex(pow_, .72), 4, 1, False),
    "coin": (tex(coin, .62, (0, 1), .9), 4, 1, False), "glint": (tex(glint, .66), 3, 1, False),
    "hand": (tex(hand, .74), 3, 2, False), "rays": (tex(rays, .6), 3, 1, False),
    "crow": (tex(crow, .86), 5, 1, False),
    "plane": (tex(plane, .66, (0,)), 3, 1, False), "fold": (tex(fold, .64), 3, 1, False), "trail": (tex(trail, .7), 2, 1, True), "crump": (tex(crump, .64), 3, 1, False),
    "sweat": (tex(sweat, .74), 4, 1, False), "phew": (tex(phew, .72), 4, 1, False), "face": (tex(face, .9), 1, 1, False),
}
