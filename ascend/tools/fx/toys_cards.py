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


def drop(p, x, y, ang, r, ln, lw=5):
    """A drop of sweat or a tear: clear water, only its shadow is COL. Nobody's tears are brown."""
    o = [(-ln, 0), (-ln * .45, -r * .42), (r * -.1, -r * .92), (r * .78, -r * .55), (r, r * .06), (r * .7, r * .66), (r * -.12, r * .94), (-ln * .45, r * .36)]
    d = math.degrees(ang)
    p.shape(sm(at(p, o, x, y, d), 8, (0,)), WHT, lw)
    s = 1 if math.cos(ang) >= 0 else -1                 # its shadow lies on the side of the floor
    q = [(-ln * .5, r * .3), (r * -.12, r * .92), (r * .7, r * .64), (r * .98, r * .02), (r * .5, r * .22), (r * -.05, r * .34)]
    p.poly(sm(at(p, [(a, b * s) for a, b in q], x, y, d), 8, (0, 3)), COL)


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
        _flap(p, [(3, 2), (12, -30), (6, -62), (22, -96)], 34, lw, .2, 1)
        _flap(p, [(-4, 4), (-36, -12), (-44, -48), (-76, -72)], 37, lw, .36, 1)
        _flap(p, [(6, 4), (38, -10), (54, -42), (88, -58)], 37, lw, .36, -1)
        p.stroke(at(p, [(1, -8), (1, 14), (-5, 40)]), 23, COL, line=INK, lw=lw, press=[(0, 1), (.5, .72), (1, .55)])
        p.stroke(at(p, [(-4, 34), (-7, 44)]), 15, INK, .1, .1, .03)
        return p
    s, top, d = (1.16, -22, 0) if f == 1 else ((1.0, -42, 0) if f == 2 else (1.03, -40, 3))
    _flap(p, [(6, top + 4), (30, top - 5), (50 * s, top + 8), (78 * s, top + 1 - d)], 28, lw, .24, 1)
    _flap(p, [(-3, top + 4), (-38, top + 1), (-62 * s, top + 34), (-100 * s, -5 - d)], 38, lw, .4, -1, ((.24, 0),))
    _flap(p, [(6, top + 6), (40, top + 8), (60 * s, 4), (98 * s, 6 + d)], 38, lw, .4, 1)
    _flap(p, [(1, top + 6), (-2, -14), (-9 * s, 12), (-34 * s, 38 + d)], 40, lw, .36, 1)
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
    # what is stamped on it: one fat stroke down the middle with a nick on top, and light along the edge
    d = -side * .35
    p.stroke(at(p, [(-9, -13), (2, -21), (3, 0), (1, 21)], d, 0, 0, 1, kx), 11 * max(kx, .7), INK, .3, .2, .05, n=40)
    p.stroke(at(p, [(-27, 8), (-29, -5), (-22, -19)], d, 0, 0, 1, kx), 7, COL, .3, .5, .05, n=30)
    p.stroke(at(p, [(15, 26), (24, 17)], d, 0, 0, 1, kx), 5.5, INK, .3, .5, .05, n=20)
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
            drop(p, *polar((0, 0), a, 46 * k), a, r * .75, 14, 6)
    elif f == 1:
        for a, k, r in D:
            drop(p, *polar((0, 0), a, 82 * k), a, r, 28, lw=6.5)
        for a in (-2.85, -.3):
            p.dash(a, 48, 68, 9, INK, tail=.6)
    elif f == 2:
        for a, k, r in D:
            x, y = polar((0, 0), a, 94 * k)
            drop(p, x * 1.14, y + 6, 1.57 + (.8 if x < -9 else -.8 if x > 9 else 0), r * 1.08, 17, lw=6.5)
    else:
        for a, k, r in D[::2]:
            x, y = polar((0, 0), a, 88 * k)
            drop(p, x * 1.4, y + 44, 1.57, r * .85, 20, lw=6.5)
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


# --- 풍선 --------------------------------------------------------------------------------------------------

def air(f, v):
    """The balloon he takes along, upright, its knot (the middle of the page + 46) at the bottom. 0 and 1 it is
    pleased with itself, 2 it is afraid."""
    p = Page(130, 156, 3 * v + f + 1, (65, 70), 50)
    lw = 6.4
    body = [
        [(-3, -49), (24, -43), (42, -17), (36, 12), (16, 35), (0, 43), (-17, 34), (-37, 11), (-42, -16), (-27, -42)],
        [(3, -47), (30, -39), (44, -12), (35, 15), (15, 36), (0, 43), (-15, 36), (-36, 14), (-44, -14), (-25, -41)],
        [(0, -53), (22, -47), (37, -20), (33, 11), (14, 36), (0, 43), (-15, 36), (-33, 11), (-37, -20), (-22, -47)],
    ][f]
    p.shape(at(p, [(-3, 38), (-12, 54), (-3, 51), (1, 57), (5, 50), (13, 52), (4, 38)]), COL, lw)
    p.shape(sm(at(p, body)), COL, lw)
    p.stroke(at(p, [(-29, -8), (-28, -25), (-15, -36)]), 9, WHT, .35, .5, .06)
    p.blot(at(p, [(-5, -40)])[0], 4.4, WHT)
    if f < 2:
        d = (0, 1.5)[f]
        for x in (-6, 17):
            p.stroke(at(p, [(x, -14 + d), (x + 1, -2 + d)]), 8, INK, .2, .3, .03, n=20)
        p.stroke(at(p, [(-10, 9), (-1, 17 + d), (12, 17), (22, 8 + d)]), 6, INK, .2, .25, .04, n=40)
    else:
        for x, r in ((-9, 10), (15, 11.5)):
            p.blot(at(p, [(x, -11)])[0], r + 4.4, INK, .05, 1.12)
            p.blot(at(p, [(x, -11)])[0], r, WHT, .06, 1.12)
            p.blot(at(p, [(x + 1.5, -9)])[0], 4, INK)
        p.stroke(at(p, [(-12, 18), (-4, 12), (3, 19), (10, 12), (19, 18)]), 5.4, INK, .15, .15, .03, n=50)
    return p


def bang(f, v):
    """It bursts: long rags of rubber whip round and are gone (the middle = the middle of the balloon)."""
    p = Page(280, 260, 13 * v + f + 4, (140, 130), 70)
    lw = 4.6

    def rag(x, y, deg, k=1.0, bend=1.0, w=15):
        # a strip of rubber: fat where it tore, thin where it was stretched, curled
        q = at(p, [(-27, 5 * bend), (-14, -5 * bend), (2, 3 * bend), (15, 8 * bend), (30, -7 * bend)], x, y, deg, k)
        p.stroke(q, w * 1.15 * k, COL, .02, .5, .16, line=INK, lw=lw, press=[(0, .95), (.16, .7), (.32, 1), (.6, .5), (1, .1)], n=40)
    if f == 0:
        p.flare(p.c, 80, 12, WHT, .46, 6, rough=.3)
        for x, y, d, b in ((-20, -20, 215, 1), (24, -14, 325, -1), (4, 26, 95, 1)):
            rag(x, y, d, 1.05, b, 20)
        for a in (-2.6, -1.7, -.9, -.2, .6, 1.5, 2.5):
            p.dash(a, 88, 114, 10, INK, tail=.8)
    elif f == 1:
        for x, y, d, b, w in ((-62, -42, 215, 1, 17), (6, -72, 280, -1, 13), (64, -32, 330, 1, 18), (54, 44, 40, -1, 13), (-14, 66, 110, 1, 17), (-70, 26, 160, -1, 13)):
            rag(x, y, d, 1.0, b, w)
        for a in (-2.1, -1.15, -.1, .95, 2.05, 3.0):
            p.dash(a, 98, 124, 7, INK, tail=.9)
    elif f == 2:
        for x, y, d, b, w in ((-88, -34, 250, -1.6, 14), (12, -90, 320, 1.5, 11), (90, -18, 20, -1.5, 15), (70, 68, 80, 1.4, 11), (-86, 58, 190, 1.5, 13)):
            rag(x, y, d, .84, b, w)
    else:
        for x, y, d, b, w in ((-100, 6, 300, 2, 12), (18, -66, 20, -2, 10), (102, 30, 70, 2, 12), (-80, 90, 230, -2, 11)):
            rag(x, y, d, .62, b, w)
    return p


def cord(f, v):
    """A thin string."""
    p = Page(220, 18, 5 * v + f + 1, (0, 9))
    p.stroke([(1, 9), (60, 8 + f), (140, 10 - f), (219, 9)], 7, INK, .01, .01, .12, n=70)
    return p


# --- 용수철 신발 ---------------------------------------------------------------------------------------------

def coil(f, v):
    """A steel spring from the shoe (left) to the wall (right): laid along that way it stretches."""
    p = Page(260, 78, 5 * v + f + 1, (0, 39))
    n, a, b = 5, 11, 24
    th = np.linspace(0, TAU * n, 600)
    x = 20 + th / (TAU * n) * 218 + a * np.sin(th)
    y = 39 - b * np.cos(th + .12 * f)
    w = (y > 39 - b * 2)
    turn = (th / math.pi).astype(int)
    for back in (0, 1):                                # the halves behind first, the ones in front over them
        for h in range(2 * n):
            if h % 2 == back:
                continue
            k = np.where(turn == h)[0]
            lo, hi = max(0, k[0] - 16), min(len(th) - 1, k[-1] + 16)
            q = np.c_[x[lo:hi:9], y[lo:hi:9]]
            p.stroke(q, 6.5 if back == 0 else 8.5, COL if back == 0 else WHT, line=INK, lw=4.2, press=[(0, .8), (.5, 1.06), (1, .8)], rough=.03, n=50)
    return p


def tread(f, v):
    """The little spring under a shoe (the middle of the page = the sole, it hangs down from it): 0 at rest, 1 it
    was stepped on, 2 it shoots out."""
    p = Page(120, 170, 5 * v + f + 1, (60, 24), 40)
    h, w, n = ((60, 27, 2.5), (30, 34, 2.5), (120, 22, 3.5))[f]
    k = int(n * 2)
    for i in range(k):                                  # there behind him, back in front of him
        y0, y1 = 4 + h * i / k, 4 + h * (i + 1) / k
        if i % 2 == 1:
            p.stroke(at(p, [(w, y0), (0, (y0 + y1) / 2 - 2), (-w, y1)]), 7, INK, .02, .02, .04, n=30)
    for i in range(k):
        y0, y1 = 4 + h * i / k, 4 + h * (i + 1) / k
        if i % 2 == 0:
            p.stroke(at(p, [(-w, y0), (-w * .7, y0 + (y1 - y0) * .5), (w * .6, y1 + 1), (w, y1)]), 14 if f != 1 else 10, INK, .1, .1, .04, n=40)
            if f != 1:
                p.stroke(at(p, [(-w * .7, y0 + (y1 - y0) * .42), (w * .6, y1 - 1)]), 5, COL, .1, .3, .02, n=30)
    return p


def boing(f, v):
    """What the wall says: +x = away from it. The wall shivers, strokes fly."""
    p = Page(220, 250, 7 * v + f + 2, (50, 125), 70)
    r0, r1, w = ((22, 66, 15), (54, 104, 13), (92, 124, 8))[f]
    for a, k in ((-1.2, .8), (-.7, 1.05), (-.2, .86), (.3, 1.1), (.84, .84), (1.25, .95)):
        p.dash(a, r0, r1 * k, w, COL if k > 1 else INK, head=.3, tail=.7, bend=.05)
    if f < 2:
        A = (13, 8)[f]
        for x0, h, g in ((-14, 92, 1), (5, 58, 1)):
            p.stroke(at(p, [(x0 + g * A * math.sin(t * 2.6) * (1 - abs(t) * .22), t * h / 3) for t in np.linspace(-3, 3, 13)]), 9 - 2 * f, INK, .5, .5, .05, n=80)
    return p


# --- 별 줍기 -----------------------------------------------------------------------------------------------

def star(f, v):
    """A fat little star (mode GOLD, col = Pal.LIGHT is its light): 0 and 1 it rocks, 2 it is turned away."""
    p = Page(156, 150, 3 * v + f + 1, (78, 79), 50)
    lw = 8.2
    deg, kx = ((-10, 1), (9, 1), (-3, .52))[f]
    o = []
    for i in range(5):
        # (a star somebody drew in one go: no two arms alike, one of them lazy)
        a = -math.pi / 2 + TAU * i / 5 + (.16, -.10, .14, -.16, .02)[i]
        r = (63, 49, 58, 60, 43)[i]
        b = (.24, .32, .24, .22, .36)[i]
        o += [polar((0, 0), a - b, r * .72), polar((0, 0), a - .05, r * .985), polar((0, 0), a + .05, r), polar((0, 0), a + b, r * .73), polar((0, 0), a + TAU / 10, (30, 35, 27, 34, 31)[i])]
    p.shape(sm(at(p, o, 0, 0, deg, 1, kx), 7), WHT, lw)
    p.stroke(at(p, [(-27, -10), (-12, -15), (-5, -31)], 0, 0, deg, 1, kx), 9.5, COL, .3, .5, .05, n=30)
    p.blot(at(p, [(4, -36)], 0, 0, deg, 1, kx)[0], 3.6, COL)
    return p


def stail(f, v):
    """What a falling star leaves behind it: from far away (left) to where it is."""
    p = Page(280, 84, 7 * v + f + 3, (0, 42))
    L = [((10, 42), (150, 40), (274, 42), 15), ((110 - 40 * f, 14), (190, 15), (252, 18), 9), ((60 + 60 * f, 70), (170, 69), (256, 65), 9)]
    for a, b, c, w in L:
        p.stroke([a, b, c], w, WHT, .85, .08, .08, .3, line=INK, lw=4)
    return p


# --- 딱밤 --------------------------------------------------------------------------------------------------

def flick(f, v):
    """A big glove from the left, about to flick somebody on the right: 0 his finger is held by the thumb, 1 it
    strains, 2 it is out, 3 it hangs. The middle of the page = the knuckle, the tip of the finger flies to (92, 0)
    of 80."""
    p = Page(300, 230, 11 * v + f + 1, (152, 124), 80)
    lw = 5
    j = (0, -4, 6, 2)[f]
    F = [(0, .92), (.6, 1), (1, .9)]
    p.stroke(at(p, [(-142, 10), (-104, 7), (-74 + j, 4)]), 56, COL, line=INK, lw=lw, press=[(0, .9), (1, 1)], rough=.01)
    p.stroke(at(p, [(-120, 12), (-94 + j, 9)]), 5, INK, .5, .4)
    union(p, [([(-72 + j, -24), (-69 + j, 4), (-73 + j, 32)], 17, F)], WHT, lw)
    # two fingers that have nothing to do with it, stretched away from the business
    union(p, [([(-20 + j, -22), (10 + j, -50), (22 + j, -82)], 22, F), ([(-34 + j, -22), (-22 + j, -58), (-22 + j, -92)], 22, F)], WHT, lw)
    palm = ([(-52 + j, 0), (-30 + j, -1), (-8 + j, -4)], 66, [(0, .84), (.5, 1), (1, .82)])
    index = ([(-6 + j, -18), (22 + j, -36), (50 + j, -46)], 21, F)
    if f == 0:
        fing = ([(-4, -10), (34, -20), (58, 2), (40, 25)], 21, F)
    elif f == 1:
        fing = ([(-8, -9), (30, -25), (57, -4), (37, 22)], 22, F)
    elif f == 2:
        fing = ([(4, -8), (44, -6), (92, 0)], 22, [(0, .9), (.7, 1), (1, .98)])
    else:
        fing = ([(0, -8), (40, 0), (70, 22)], 22, F)
    union(p, [index], WHT, lw)
    union(p, [fing], WHT, lw)
    union(p, [palm], WHT, lw)
    p.poly(at(p, [(-12 + j, -21), (6, -19), (7, -2), (-12 + j, 8)]), WHT)
    th = [(-40 + j, 22), (-8 + j, 38), (32 + j * .3, 33)] if f < 2 else [(-40 + j, 22), (-12 + j, 40), (18, 48)]
    union(p, [(th, 23, F)], WHT, lw)
    p.poly(at(p, [(-46 + j, 6), (-24 + j, 6), (-22 + j, 24), (-42 + j, 26)]), WHT)
    p.stroke(at(p, [(-30 + j, 2), (-16 + j, 10), (-10 + j, 20)]), 4.4, INK, .4, .5, n=24)
    if f == 1:
        for a, r in ((-.7, 66), (-.1, 70), (.5, 66)):
            q = polar((4, 0), a, r)
            p.stroke(at(p, [(q[0], q[1] - 7), (q[0] + 5, q[1]), (q[0], q[1] + 7)]), 5, INK, .4, .4, n=20)
    if f == 2:
        p.stroke(at(p, [(34, 30), (68, 27), (92, 14)]), 11, INK, .85, .12, .06, .4, n=50)
        p.stroke(at(p, [(44, 44), (66, 41), (82, 34)]), 6, INK, .8, .2, .06, n=30)
    return p


def daze(f, v):
    """Somebody's head goes round: a scribble that turns over it, two little stars in it."""
    p = Page(190, 122, 5 * v + f + 1, (95, 63), 50)
    ph = TAU * f / 3
    th = np.linspace(ph, ph + TAU * 2.6, 46)
    k = np.linspace(1.04, .34, 46)
    wob = 1 + .07 * np.sin(th * 1.6 + f * 2)
    p.stroke([(p.c[0] + math.cos(t) * 58 * q * m + 4 * math.sin(t * .5), p.c[1] + math.sin(t) * 21 * q * m - 9 * (1 - q)) for t, q, m in zip(th, k, wob)], 6.4, INK, .12, .4, .06, n=140)
    for o in (0.6, 3.6):
        a = ph + o
        x, y = math.cos(a) * 64, math.sin(a) * 25
        r = 13 if y > 0 else 10
        s = []
        for i in range(5):
            t = -math.pi / 2 + TAU * i / 5 + a * .4
            s += [polar((x, y), t, r * 1.12), polar((x, y), t + TAU / 10, r * .52)]
        p.poly_ink(at(p, s), WHT, 4.4)
    return p


# --- 돌멩이 줍기 ---------------------------------------------------------------------------------------------

def stone(f, v):
    """A pebble, tumbling."""
    p = Page(130, 124, 5 * v + 1, (65, 62), 44)
    lw = 10
    o = [(-43, 8), (-37, -14), (-22, -31), (4, -36), (30, -24), (43, -3), (37, 20), (14, 31), (-20, 29)]
    deg = (0, 118, 241)[f]
    s = sm(at(p, o, 0, 0, deg, (1, .97, 1.02)[f]), 9, (0, 3, 5, 7))
    p.shape(s, WHT, lw)
    d = np.asarray(s, float) - np.array(p.c)
    a = np.degrees(np.arctan2(d[:, 1], d[:, 0]))
    k = [i for i in np.argsort(a) if -20 < a[i] < 150]
    t = [1 - .5 * max(0.0, math.sin(math.radians((a[i] + 20) / 170 * 180))) ** 1.1 for i in k]
    p.poly(np.vstack([d[k], (d[k] * np.array(t)[:, None])[::-1]]) + np.array(p.c), COL)
    p.stroke(at(p, [(5, -35), (12, -17), (-2, -5), (-14, -6)], 0, 0, deg), 6, INK, .1, .7, .05, n=30)
    p.stroke(at(p, [(12, -17), (24, -13)], 0, 0, deg), 5.5, INK, .1, .8, .05, n=14)
    return p


def lump(f, v):
    """A bump grows on the head it fell on, with a plaster across it (the middle of the page = the top of that
    head). It is open below: it grows out of the head."""
    p = Page(170, 140, 3 * v + f + 2, (85, 98), 50)
    lw = 6
    h, w = ((18, 24), (47, 37), (41, 40), (24, 36))[f]
    o = [(-w * 1.3, 8), (-w * 1.02, -h * .12), (-w * .92, -h * .55), (-w * .6, -h * .9), (0, -h), (w * .62, -h * .88), (w * .95, -h * .5), (w * 1.04, -h * .1), (w * 1.32, 8)]
    p.shape(sm(at(p, o), 10, (0, 8)), WHT, lw)
    p.poly(at(p, [(-w * 1.24, 5), (w * 1.27, 5), (w * 1.7, 20), (-w * 1.7, 20)]), OFF)
    if f:
        # the plaster: two strips, not quite square to each other
        for a in (38, -44):
            p.poly_ink(at(p, [(-19, -6), (19, -7), (20, 6), (-19, 7)], 1, -h * .5, a, .62 + h * .008), COL, 3.6)
        p.poly(at(p, [(-5, -5), (5, -6), (6, 5), (-5, 5)], 1, -h * .5, 0, .8), COL)
    if f in (1, 2):
        for a, r in ((-2.8, 0), (-2.1, 6), (-1.05, 6), (-.36, 0)):
            q = (math.cos(a) * 58, -h * .4 + math.sin(a) * 44)
            p.stroke(at(p, [q, (q[0] + math.cos(a) * (12 + r), q[1] + math.sin(a) * (12 + r))]), 7.5, INK, .25, .7, n=20)
    return p


# --- 깜짝 상자 ----------------------------------------------------------------------------------------------

def _bow(p, x, y, deg, k, lw):
    for s in (-1, 1):
        p.shape(sm(at(p, [(0, 0), (s * 14, -15), (s * 30, -17), (s * 33, -6), (s * 24, 2), (s * 10, 2)], x, y, deg, k), 9, (0,)), COL, lw)
        p.stroke(at(p, [(s * 6, -4), (s * 16, -8), (s * 23, -8)], x, y, deg, k), 4 * k, INK, .2, .6, n=20)
    p.shape(sm(at(p, [(-7, -6), (6, -7), (8, 4), (-6, 5)], x, y, deg, k)), COL, lw)


def box(f, v):
    """A parcel standing on the floor (the middle of the page): 0 and 1 it can hardly wait, 2 it is open."""
    p = Page(170, 170, 3 * v + f + 1, (85, 134), 50)
    lw = 6
    if f < 2:
        l = (0, -7)[f]
        b = (0, 4)[f]
        o = [(-37, -47), (36, -48), (39 + b, -24), (37, 4), (-36, 5), (-39 - b, -20)]
        p.shape(sm(at(p, o), 6, (0, 1, 3, 4)), WHT, lw)
        p.poly(at(p, [(-8, -48), (9, -48), (10, 4), (-8, 4)]), COL)
        for x in (-9, 10):
            p.stroke(at(p, [(x, -46), (x + .6, -20), (x - .4, 4)]), 4.4, INK, .1, .1, .06, n=30)
        p.poly_ink(at(p, [(-43, -66), (42, -67), (43, -48), (-42, -46)], 0, 0, l * .7), WHT, lw)
        p.poly(at(p, [(-9, -66), (10, -66), (10, -48), (-9, -47)], 0, 0, l * .7), COL)
        for x in (-10, 11):
            p.stroke(at(p, [(x, -65), (x, -48)], 0, 0, l * .7), 4.4, INK, .1, .1, .06, n=20)
        _bow(p, 0 + (6 if f else 0), -71, l, 1.0, lw * .84)
        if f:
            for q in ([(-58, -46), (-66, -38), (-60, -28)], [(58, -58), (67, -48), (61, -38)]):
                p.stroke(at(p, q), 6, INK, .4, .4, n=24)
    else:
        # its sides have fallen outward a little, torn paper stands in it
        p.shape(sm(at(p, [(-34, -34), (-24, -58), (-12, -42), (0, -62), (12, -43), (25, -57), (35, -34), (20, -24), (-20, -24)]), 5, tuple(range(9))), COL, lw * .8)
        p.shape(sm(at(p, [(-46, -34), (45, -36), (39, -14), (37, 4), (-36, 5), (-40, -14)]), 6, (0, 1, 3, 4)), WHT, lw)
        p.poly(at(p, [(-8, -34), (9, -34), (10, 4), (-8, 4)]), COL)
        for x in (-9, 10):
            p.stroke(at(p, [(x, -32), (x, 4)]), 4.4, INK, .1, .1, .06, n=30)
    return p


def lid(f, v):
    """Its lid, on its own way."""
    p = Page(134, 98, 3, (67, 58), 50)
    p.poly_ink(at(p, [(-43, 2), (42, 0), (43, 19), (-42, 21)], 0, 0, -5), WHT, 6)
    p.poly(at(p, [(-9, 2), (10, 1), (10, 19), (-9, 20)], 0, 0, -5), COL)
    _bow(p, 1, -3, -5, 1.0, 5)
    return p


def goods(f, v):
    """What was in it: 0 a running shoe, 1 a can that fizzes, 2 a boxing glove, 3 a shield."""
    p = Page(170, 160, 5 * v + f + 1, (85, 82), 50)
    lw = 7
    if f == 0:
        p.shape(sm(at(p, [(-40, -28), (-34, -34), (-14, -32), (-8, -22), (12, -6), (38, 2), (47, 16), (42, 24), (-38, 24), (-43, 8)]), 9, (0, 7, 8)), COL, lw)
        p.shape(sm(at(p, [(-44, 20), (46, 18), (49, 28), (40, 35), (-38, 36), (-46, 30)]), 8, (0, 1)), WHT, lw)
        for x, y in ((-8, -16), (3, -9), (14, -3)):
            p.stroke(at(p, [(x - 7, y + 8), (x + 5, y - 4)]), 6.5, WHT, .2, .2, line=INK, lw=3, n=16)
        p.stroke(at(p, [(-36, -12), (-26, -8), (-12, 6), (-30, 14)]), 6.5, WHT, .2, .5, n=30)
        for y, l in ((-16, 14), (2, 20), (20, 14)):
            p.stroke(at(p, [(-54, y), (-54 - l, y + 1)]), 8, INK, .2, .7, n=20)
    elif f == 1:
        p.shape(sm(at(p, [(-24, -26), (-20, -33), (20, -34), (25, -27), (27, 26), (20, 37), (-19, 38), (-26, 28)]), 7, (0, 3)), COL, lw)
        p.stroke(at(p, [(-22, -25), (0, -21), (23, -26)]), 5, INK, .2, .2, n=24)
        # a flash of lightning, by hand
        p.poly_ink(at(p, [(7, -14), (-13, 9), (-1, 10), (-8, 29), (14, 2), (2, 2)]), WHT, 3.6)
        for x, y, r in ((-13, -48, 7), (6, -57, 9), (21, -45, 5.5)):
            p.shape(sm(at(p, [(x - r, y), (x, y - r), (x + r, y + 1), (x, y + r)])), WHT, 5)
        for a in (-2.4, -.7):
            p.dash(a, 60, 74, 7, INK, tail=.6)
    elif f == 2:
        # standing on its white cuff, the thumb laid over the fist
        p.shape(sm(at(p, [(-25, 12), (-36, -8), (-35, -30), (-14, -45), (14, -46), (36, -32), (41, -8), (28, 14)]), 10), COL, lw)
        p.poly_ink(at(p, [(-25, 13), (28, 12), (31, 38), (-27, 40)]), WHT, lw)
        p.stroke(at(p, [(-22, 25), (2, 27), (27, 24)]), 5, INK, .15, .3, n=24)
        p.shape(sm(at(p, [(-27, 9), (-49, 0), (-53, -16), (-42, -26), (-29, -19), (-20, -7), (-3, -7), (5, 1), (-5, 11)]), 9), COL, lw * .8)
        p.stroke(at(p, [(-44, -13), (-35, -5), (-23, 1)]), 7.5, WHT, .3, .5, .05, n=24)
        p.stroke(at(p, [(-14, -33), (6, -37), (25, -25), (29, -9)]), 11, WHT, .3, .55, .05, n=40)
    else:
        # a shield like in a school play: one half of it white, a nail in each corner
        o = [(-38, -33), (-20, -38), (0, -46), (20, -39), (39, -34), (39, -8), (30, 18), (2, 46), (-28, 20), (-38, -8)]
        p.shape(sm(at(p, o), 8, (0, 2, 4, 7)), COL, lw)
        p.poly(sm(at(p, [(-33, -28), (-18, -33), (-2, -39), (-1, 0), (0, 38), (-24, 16), (-33, -8)]), 8, (0, 2, 4)), WHT)
        p.stroke(at(p, [(0, -42), (-1, 0), (1, 42)]), 5, INK, .1, .1, .05, n=40)
        p.stroke(at(p, [(-37, -10), (0, -13), (38, -11)]), 5, INK, .1, .1, .05, n=40)
        p.stroke(at(p, [(13, -28), (28, -25)]), 7, WHT, .3, .5, n=16)
    return p


def conf(f, v):
    """Paper curls and torn snips fly out of it."""
    p = Page(320, 280, 23 * v + f + 7, (160, 188), 70)
    k = (.52, .86, 1.08, 1.2)[f]
    fall = (0, 6, 26, 62)[f]
    for i, (a, d, turn) in enumerate(((-2.75, 104, .4), (-2.2, 126, -.5), (-1.72, 142, .3), (-1.3, 128, -.2), (-.85, 136, .6), (-.36, 108, -.4))):
        # streamers: a wave that rolls up at its end
        x, y = math.cos(a) * d * k, math.sin(a) * d * k + fall
        s = 1 if f < 3 else .74
        b = a + turn * (f - 1)
        q = [(t, 8 * math.sin(t * .16 + f)) for t in np.linspace(-30, 26, 16)]
        p.stroke(at(p, q, x, y, math.degrees(b), s), 6.4 * s, COL if i % 2 == 0 else WHT, .2, .5, .05, line=INK, lw=3, n=70)
    for i, (a, d) in enumerate(((-2.5, 76), (-1.95, 92), (-1.48, 84), (-1.05, 96), (-.6, 82), (-2.95, 60), (-.15, 66))):
        x, y = math.cos(a) * d * k * 1.15, math.sin(a) * d * k * 1.1 + fall * 1.1
        b = a * 3 + f * 1.3
        l = (12, 9, 11, 8, 12, 9, 10)[i] * (1 if f < 3 else .7)
        p.stroke(at(p, [(x - math.cos(b) * l, y - math.sin(b) * l), (x + 3, y - 3), (x + math.cos(b) * l, y + math.sin(b) * l)]), 11 if f < 3 else 8, INK if i % 2 else COL, .3, .5, .12, n=24)
    return p


# --- 엄살 --------------------------------------------------------------------------------------------------

def tears(f, v):
    """He bawls: it flies out of his eyes to both sides (the middle = his head; nothing touches it, or it is ears)."""
    p = Page(250, 170, 3 * v + f + 2, (125, 84), 50)
    for s in (-1, 1):
        for i in range(2):
            u = (i + (f + (s > 0)) % 3 / 3) / 2
            x, y = 34 + 74 * u, -8 - 100 * u * (1 - u) + 44 * u * u
            dx, dy = 74, -100 * (1 - 2 * u) + 88 * u
            drop(p, s * x, y, math.atan2(dy, s * dx), 6.6 + 3.6 * u, 14 + 6 * u, 4.6)
    return p


def huh(f, v):
    """What is the matter with him?"""
    p = Page(114, 138, 3 * v + f + 1, (57, 70), 44)
    j = (0, 2)[f]
    q = [(-20 - j, -22), (-12, -42), (10, -45 + j), (22, -28), (12, -10), (-1, 0), (-2, 13 + j)]
    p.stroke(at(p, q), 14, INK, .12, .1, .05, line=WHT, lw=6)
    p.stroke(at(p, q), 14, INK, .12, .1, .05)
    p.blot(at(p, [(-1 + j, 35)])[0], 9.5, WHT)
    p.blot(at(p, [(-1 + j, 35)])[0], 9, INK)
    return p


# --- 하나 둘 셋 ----------------------------------------------------------------------------------------------

def tally(f, v):
    """The f-th stroke he counts with, straight down, no two alike."""
    p = Page(70, 130, 13 * v + f + 1, (35, 65), 50)
    a, b, c = [((3, -46), (-2, 0), (1, 46)), ((-3, -47), (2, -4), (4, 44)), ((4, -43), (1, 2), (-4, 48))][f]
    j = (0, 2)[v]
    q = at(p, [(a[0] + j, a[1]), b, (c[0] - j, c[1])])
    p.stroke(q, 22, INK, .08, .26, .06, .3, line=WHT, lw=5)
    p.stroke(q, 22, INK, .08, .26, .06, .3)
    p.stroke(at(p, [(a[0] - 5 + j, a[1] + 1), (a[0] + 6 + j, a[1] + 5)]), 9, INK, .2, .4, n=16)
    return p


def stamp(f, v):
    """The stamp he gets for the third one, in his colour: three strokes cut into it. 0 it comes down (ink jumps
    aside), 1 the print, 2 it dries, 3 it breaks up."""
    p = Page(230, 220, 17 * v + f + 3, (115, 110), 70)
    R = p.rng
    n = 26
    o = []
    for i in range(n):
        a = TAU * i / n
        o.append((math.cos(a) * 66 * (1 + R.uniform(-.045, .045)), math.sin(a) * 62 * (1 + R.uniform(-.05, .05))))
    p.shape(sm(at(p, o, 0, 0, -9, (1.12, 1, 1, .98)[f]), 5), COL, (6, 5, 4.4, 4)[f])
    ring = [(math.cos(a) * 52, math.sin(a) * 48) for a in np.linspace(-1.2, TAU - 1.35, 26)]
    p.stroke(at(p, ring, 0, 0, -9), 5, WHT, .04, .08, .16, .3, n=120)
    for i, (x, a, b) in enumerate(((-21, -26, 25), (0, -31, 29), (21, -27, 27))):
        p.stroke(at(p, [(x + 3, a), (x - 1, 0), (x + 1 - 2 * (i == 2), b)], 0, 0, -9), 13, WHT, .08, .26, .07, .2, n=60)
    if f == 0:
        for a in (-2.7, -2.0, -1.2, -.4, .3, 1.0, 1.9, 2.7):
            p.dash(a + .1, 80, 104, 12, INK if a < 1 and a > -1.5 else COL, tail=.8)
    if f == 1:
        for a in (-2.3, -.8, .6, 2.3):
            p.dash(a + .1, 92, 106, 8, INK, tail=.8)
    for _ in range((0, 5, 22, 60)[f]):                  # where no ink took
        a, r = R.uniform(0, TAU), 64 * math.sqrt(R.uniform(.02, 1))
        q = (math.cos(a) * r, math.sin(a) * r)
        l = R.uniform(5, 11) * (1.7 if f == 3 else 1)
        b = R.uniform(-.7, .3)
        p.stroke(at(p, [(q[0] - math.cos(b) * l, q[1] - math.sin(b) * l), q, (q[0] + math.cos(b) * l, q[1] + math.sin(b) * l)]), l * .8, OFF, .4, .5, .2, n=16)
    return p


def tex(fn, q, big=(), qb=1.0):
    """Keeps a drawing at `q` of its size in the picture (the frames in `big`, the ones a card shows, at `qb`): what
    is small in the round needs few pixels. About 1.5 of them to a px of the game are enough, q = 2 x its radius in
    the game / the radius of its page."""
    def draw(f, v):
        p = fn(f, v)
        k = qb if f in big else q
        p.c, p.r, whole = (p.c[0] * k, p.c[1] * k), p.r * k, p.done
        p.done = lambda s=1.0: whole(s * k)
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
    "air": (tex(air, .92), 3, 1, False), "bang": (tex(bang, .74), 4, 1, False), "cord": (tex(cord, .8), 1, 1, True),
    "coil": (tex(coil, .74), 2, 1, True), "tread": (tex(tread, .5, (0, 1), 1.0), 3, 1, False), "boing": (tex(boing, .7), 3, 1, False),
    "star": (tex(star, .74, (0,), 1.0), 3, 1, False), "stail": (tex(stail, .7), 2, 1, True),
    "flick": (tex(flick, 1.0), 4, 1, False), "daze": (tex(daze, .72), 3, 1, False),
    "stone": (tex(stone, .7, (0,), .9), 3, 1, False), "lump": (tex(lump, .7, (1,), .9), 4, 1, False),
    "box": (tex(box, .86), 3, 1, False), "lid": (tex(lid, .8), 1, 1, False), "goods": (tex(goods, .8), 4, 1, False), "conf": (tex(conf, .7), 4, 1, False),
    "tears": (tex(tears, .8), 3, 1, False), "huh": (tex(huh, .7), 2, 1, False),
    "tally": (tex(tally, .9), 3, 2, False), "stamp": (tex(stamp, .8, (1,), 1.0), 4, 1, False),
}
