"""메딕: medicine. Thick wet drops with a light in them, glass that breaks, soapy bubbles, and white cloth.
Everything here is round, wet and soft where the other jobs are sharp."""
from brush import *

TINT = (10, 147, 201)


ROUND = [(.94, 1), (.975, .78), (.992, .42), (1, .02)]     # the end of a stroke that is wet: it closes round


# --- his things --------------------------------------------------------------------------------------------

def fat(p, q, ang, r, ln, fill=COL, lw=5.0, light=True):
    """One heavy drop on its way along `ang`: a round belly in front (radius r), drawn out to a tail ln behind; a light in it."""
    d = np.array((math.cos(ang), math.sin(ang)))
    n = np.array((-d[1], d[0]))
    q = np.array(q, float)
    R = p.rng.uniform
    b = R(-.12, .12) * ln
    P = curve([q - d * ln + n * b, q - d * ln * .45 + n * r * .5, q - d * r * .1 + n * r * R(.94, 1.05), q + d * r * .75 + n * r * .62,
               q + d * r * R(.98, 1.06), q + d * r * .72 - n * r * .66, q - d * r * .12 - n * r * R(.94, 1.05), q - d * ln * .45 - n * r * .46, q - d * ln + n * b], 64)
    p.shape(P, fill, lw)
    if light:
        up = n if n[1] < 0 else -n
        e = q + up * r * .34 + d * r * .1
        p.stroke([e - d * r * .5, e + up * r * .16, e + d * r * .34], r * .3, WHT, .4, .6, n=30)


def liquid(p, B, fill=COL, lw=6.0, k=7.0, light=True, hole=None, wob=2.2):
    """Medicine in the air or on the floor. B = [(x, y, r), ...]: lumps of it that pull at each other, so that whatever comes
    near its neighbour runs together with it over a neck, as wet things do. k = how far (px) they feel each other; hole =
    lumps of paper that open it from inside. The contour is heavy below and thin above, and its edge is never even."""
    H, W = p.h * SS, p.w * SS
    st = 2                                   # half the resolution is enough for the field
    yy, xx = np.mgrid[0:H:st, 0:W:st].astype(np.float32) / SS

    def field(L):
        F = np.zeros_like(xx)
        for z in L:
            z = z if isinstance(z, list) else [z]          # (a string is one body: only bodies pull at each other)
            F += np.exp(np.clip(-np.minimum.reduce([np.hypot(xx - x, yy - y) - r for x, y, r in z]) / k, -30, 30))
        return -k * np.log(np.maximum(F, 1e-12))
    D = field(B)
    n = Image.fromarray(np.float32(p.rng.uniform(-1, 1, (max(3, p.h // 17), max(3, p.w // 17))))).resize((xx.shape[1], xx.shape[0]), Image.BICUBIC)
    N = np.asarray(n)
    D = D + N * wob
    if hole:
        D = np.maximum(D, -(field(hole) + N[::-1] * wob * 1.4))
    im = np.asarray(p.im).copy()
    up = lambda m: np.kron(m, np.ones((st, st), bool))[:H, :W]
    if lw > 0:
        o = int(lw * .42 * SS / st)
        G = D - lw * (.82 + .5 * N[:, ::-1])
        im[up(G < 0)] = INK
        im[up(np.roll(np.roll(G, o, 0), int(o * .7), 1) < 0)] = INK
    im[up(D < 0)] = fill
    if light:
        # the light lies along its upper left edge, and only where there is enough of it
        o = int(5.4 * SS / st)
        far = np.roll(np.roll(D, -o, 0), int(-o * .5), 1)
        L = (D < -5.0 - 1.2 * N) & (np.roll(np.roll(D, int(o * 1.15), 0), int(o * 1.0), 1) > -5.2 - 1.6 * N) & (far < -11)
        im[up(L)] = WHT
    p.im = Image.fromarray(im)
    p.d = ImageDraw.Draw(p.im)


def string(way, r):
    """A run of it along `way`: lumps close together; r = [(where 0..1, radius)] thick and thin along it."""
    n = int(max(30, sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(way[:-1], way[1:])) / 3))
    c = curve(way, n)
    u = np.linspace(0, 1, n)
    q = np.interp(u, *zip(*r))
    q = np.convolve(np.pad(q, 2, mode="edge"), (.1, .24, .32, .24, .1), "valid")
    return [[(float(x), float(y), float(z)) for (x, y), z in zip(c, q)]]


def shard(p, q, t, l, w, lw=4.0, fill=WHT):
    """A splinter of glass with a light on it."""
    d = (math.cos(t), math.sin(t))
    n = (-d[1], d[0])
    R = p.rng.uniform
    V = [(-.5, -.3 + R(-.1, .1)), (.1, -.5), (.62, R(-.1, .1)), (.0, .42), (-.42, .3)]
    p.poly_ink([(q[0] + d[0] * l * a + n[0] * w * b, q[1] + d[1] * l * a + n[1] * w * b) for a, b in V], fill, lw)
    if l > 22:
        p.stroke([(q[0] - d[0] * l * .24, q[1] - d[1] * l * .24), (q[0] + d[0] * l * .3, q[1] + d[1] * l * .3)], w * .26, COL if fill == WHT else WHT, .3, .6, n=24)


# --- the needle goes in ------------------------------------------------------------------------------------

def hit(f, v):
    """a needle going in: a black line through him, and it spits back past the needle · it swells out of the other side, still on a
    neck · it tears off in one heavy lump and what hangs on it · lumps, no two alike · the last"""
    p = Page(410, 330, 40 * v + f, (164, 165))
    x, y = p.c
    R = p.rng.uniform
    s = -1 if v else 1
    if f == 0:
        B = string([(x - 4, y), (x + 22, y - 3 * s), (x + 52, y + 2 * s)], [(0, 30), (.5, 41), (1, 24)])
        B += string([(x - 8, y - 14 * s), (x - 46, y - 44 * s), (x - 70, y - 96 * s)], [(0, 17), (.55, 7), (.85, 11), (1, 9)])
        B += string([(x + 4, y - 26 * s), (x + 4, y - 62 * s), (x + 22, y - 86 * s)], [(0, 14), (.6, 6), (1, 9)])
        B += string([(x - 6, y + 20 * s), (x - 32, y + 50 * s), (x - 82, y + 66 * s)], [(0, 16), (.6, 6), (1, 8)])
        B += string([(x + 20, y + 26 * s), (x + 34, y + 58 * s), (x + 30, y + 78 * s)], [(0, 15), (1, 8)])
        B += [(x - 92, y - 112 * s, 8), (x - 112, y + 84 * s, 6)]
        liquid(p, B, COL, 7, 6)
        p.stroke([(x - 150, y + 3), (x - 66, y + 1), (x + 60, y)], 15, INK, .6, .12, .05)
    elif f == 1:
        B = string([(x - 40, y), (x + 6, y + 2 * s), (x + 48, y - 4 * s), (x + 88, y - 8 * s)], [(0, 7), (.22, 11), (.42, 30), (.66, 53), (1, 45)])
        B += string([(x + 66, y + 34 * s), (x + 96, y + 60 * s), (x + 132, y + 68 * s)], [(0, 22), (.6, 8), (1, 13)])
        B += string([(x + 50, y - 40 * s), (x + 74, y - 74 * s), (x + 74, y - 96 * s)], [(0, 18), (.6, 7), (1, 9)])
        B += [(x + 146, y - 22 * s, 11), (x + 160, y + 82 * s, 6)]
        liquid(p, B, COL, 7.5, 7)
        p.stroke([(x - 134, y + 2), (x - 92, y + 1), (x - 44, y)], 9, INK, .5, .5)
    elif f == 2:
        B = string([(x - 6, y + 2 * s), (x + 44, y), (x + 84, y - 6 * s), (x + 116, y - 10 * s)], [(0, 4), (.36, 8), (.56, 18), (.78, 38), (1, 37)])
        B += string([(x + 126, y + 20 * s), (x + 156, y + 48 * s), (x + 186, y + 58 * s)], [(0, 16), (.5, 7), (1, 14)])
        B += string([(x + 96, y - 40 * s), (x + 108, y - 76 * s)], [(0, 14), (1, 11)])
        B += [(x + 186, y - 30 * s, 15), (x + 206, y - 40 * s, 8), (x + 118, y - 108 * s, 7), (x + 62, y + 52 * s, 10)]
        liquid(p, B, COL, 7, 7)
    elif f == 3:
        B = string([(x + 104, y - 8 * s), (x + 142, y - 16 * s), (x + 166, y - 16 * s)], [(0, 8), (.6, 22), (1, 25)])
        B += string([(x + 150, y + 62 * s), (x + 182, y + 74 * s)], [(0, 6), (1, 14)])
        B += [(x + 212, y - 44 * s, 11), (x + 112, y - 82 * s, 12), (x + 122, y - 94 * s, 7), (x + 74, y + 62 * s, 9), (x + 218, y + 26 * s, 6), (x + 30, y - 30 * s, 6)]
        liquid(p, B, COL, 6, 6)
        p.stroke([(x + 8, y + 8 * s), (x + 48, y + 12 * s), (x + 86, y + 4 * s)], 9, INK, .4, .6, dry=.6)
    else:
        B = string([(x + 176, y - 20 * s), (x + 206, y - 24 * s)], [(0, 5), (1, 11)])
        B += [(x + 186, y + 72 * s, 8), (x + 122, y - 98 * s, 6), (x + 80, y + 76 * s, 5), (x + 226, y + 30 * s, 5)]
        liquid(p, B, COL, 5, 5)
    return p


# --- strokes ------------------------------------------------------------------------------------------------

def jab(f, v):
    """the needle's way: a thin black line in a wet sheath · the sheath tears · beads run along it"""
    p = Page(330, 56, 200 + f)
    L, m = 330, 28
    R = p.rng.uniform
    if f == 0:
        p.stroke([(2, m), (L * .5, m), (L - 6, m)], 44, INK, press=[(0, .05), (.4, .36), (.72, .9), (.86, 1), (.95, .5), (1, .1)], rough=.05)
        p.stroke([(20, m), (L * .5, m), (L - 16, m)], 31, COL, press=[(0, .05), (.4, .34), (.74, .9), (.88, 1), (.96, .4), (1, .1)], rough=.05)
        p.stroke([(L * .42, m - 5), (L * .66, m - 7), (L * .86, m - 4)], 8, WHT, .4, .6)
        p.stroke([(L * .3, m), (L * .7, m), (L - 2, m)], 5, INK, .3, .2)
    elif f == 1:
        for y, x0, x1, w in ((-13, .3, .88, 10), (1, .12, .98, 13), (14, .42, .92, 9)):
            p.stroke([(L * x0, m + y), (L * (x0 + x1) / 2, m + y * 1.1), (L * x1, m + y * .7)], w, COL if y == 1 else INK, .7, .3, .08, dry=.3)
    else:
        for x, r in ((.42, 5), (.58, 7), (.74, 9), (.9, 7)):
            fat(p, (L * x, m + R(-9, 9)), R(-.2, .2), r, r * 2, COL, 3.6, False)
    return p


def within(B, m, h):
    """The same lumps, none of them (with its ink) further than h from the middle line m: a strip has no room beyond its edge."""
    far = max(abs(y - m) + r for z in B for x, y, r in (z if isinstance(z, list) else [z])) + 6
    k = min(1.0, h / far)
    go = lambda z: (z[0], m + (z[1] - m) * k, z[2] * (.5 + .5 * k))
    return [[go(q) for q in z] if isinstance(z, list) else go(z) for z in B]


def rise(f, v):
    """the wet swing: liquid flung off the needle, a ragged sheet with the weight of it in front · it is thin now, tears and hangs in
    drips, no two alike · what was hanging lets go · beads"""
    p = Page(384, 100, 300 + 40 * v + f)
    L, m = 384, 46
    if f == 0:
        B = string([(10, m + 2), (L * .3, m), (L * .6, m - 4), (L * .8, m), (L * .92, m + 2)], [(0, 0), (.3, 4), (.55, 12), (.8, 24), (1, 17)])
        B += string([(L * .5, m + 6), (L * .43, m + 26), (L * .36, m + 34)], [(0, 9), (.6, 3.6), (1, 5)]) + string([(L * .72, m + 16), (L * .7, m + 32), (L * .665, m + 42)], [(0, 11), (.6, 4.6), (1, 6.5)])
        B += string([(L * .66, m - 16), (L * .59, m - 31), (L * .53, m - 36)], [(0, 9), (.6, 3.6), (1, 4.6)]) + string([(L * .9, m - 8), (L * .955, m - 22)], [(0, 11), (1, 6)])
        B += [(L * .3, m - 17, 4.4), (L * .27, m + 28, 3.4), (L * .97, m + 22, 5)]
        liquid(p, within(B, m, 46), COL, 5, 5)
    elif f == 1:
        B = string([(L * .12, m - 4), (L * .4, m - 13), (L * .7, m - 19), (L * .93, m - 10)], [(0, 1), (.25, 4), (.5, 9), (.75, 15), (1, 9)])
        for x, d, r in ((.88, 27, 8), (.755, 10, 5), (.69, 42, 8.5), (.56, 19, 5), (.47, 30, 6.5)):
            B += string([(L * x, m - 16), (L * (x - .008), m - 16 + (d + 14) * .5), (L * x, m + d)], [(0, 9), (.55, 3.8), (1, r)])
        B += [(L * .34, m + 12, 4), (L * .8, m + 41, 5), (L * .24, m - 22, 3.4)]
        liquid(p, within(B, m, 46), COL, 4.8, 4.6, hole=[(L * .815, m - 18, 7), (L * .6, m - 17, 4)])
    elif f == 2:
        p.stroke([(L * .4, m - 22), (L * .68, m - 27), (L * .97, m - 14)], 10, INK, .7, .25, .08, dry=.5)
        B = string([(L * .9, m - 6), (L * .885, m + 8), (L * .88, m + 24)], [(0, 3), (.5, 4.6), (1, 9)]) + string([(L * .7, m + 4), (L * .69, m + 20), (L * .7, m + 38)], [(0, 3), (.6, 5), (1, 9.5)])
        B += string([(L * .5, m + 4), (L * .49, m + 24)], [(0, 3), (1, 7.5)]) + string([(L * .56, m - 16), (L * .64, m - 20), (L * .73, m - 14)], [(0, 3), (.5, 7), (1, 4)])
        B += [(L * .785, m + 12, 5), (L * .37, m + 10, 4.6), (L * .6, m + 40, 4.4), (L * .97, m + 36, 4.4)]
        liquid(p, within(B, m, 46), COL, 4.4, 4)
    else:
        liquid(p, within([(L * .5, m + 24, 4.6), (L * .69, m + 42, 6.5), (L * .67, m + 32, 3.6), (L * .87, m + 32, 6), (L * .95, m + 44, 3.4), (L * .6, m - 14, 3.6)], m, 46), COL, 3.6, 3.4, light=False)
    return p


def push(f, v):
    """the plunger goes home: a rope of medicine as thick as an arm, more and more of it behind its head · the head has hit something
    and splits, one half far bigger · it breaks up into lumps and strings · beads"""
    p = Page(400, 110, 500 + f)
    L, m = 400, 55
    if f == 0:
        B = string([(12, m + 1), (L * .26, m - 1), (L * .5, m + 3), (L * .72, m - 4), (L * .9, m - 2)], [(0, 3), (.2, 7), (.36, 12), (.5, 8.5), (.68, 19), (.85, 31), (1, 24)])
        B += string([(L * .8, m - 22), (L * .76, m - 40), (L * .7, m - 45)], [(0, 13), (.6, 4), (1, 5.4)]) + string([(L * .7, m + 14), (L * .62, m + 32), (L * .55, m + 36)], [(0, 11), (.6, 4), (1, 5)])
        B += string([(L * .92, m + 14), (L * .965, m + 30)], [(0, 12), (1, 7)])
        B += [(L * .4, m - 24, 4.6), (L * .96, m - 38, 6), (L * .3, m + 20, 3.6)]
        liquid(p, within(B, m, 53), COL, 5.6, 5.4)
    elif f == 1:
        B = string([(L * .1, m), (L * .3, m + 2), (L * .5, m - 3), (L * .68, m - 2)], [(0, 2), (.3, 8), (.55, 5.4), (.8, 13), (1, 19)])
        B += string([(L * .68, m - 6), (L * .8, m - 28), (L * .915, m - 34)], [(0, 17), (.5, 11), (.85, 14), (1, 11)]) + string([(L * .7, m + 6), (L * .78, m + 24), (L * .8, m + 42)], [(0, 14), (.55, 6), (1, 8.5)])
        B += string([(L * .74, m - 2), (L * .86, m + 2), (L * .94, m + 12)], [(0, 14), (.6, 6), (1, 9)])
        B += [(L * .97, m - 14, 6), (L * .9, m + 34, 6.5), (L * .42, m + 24, 4.4), (L * .6, m - 34, 5)]
        liquid(p, within(B, m, 53), COL, 5.4, 5)
    elif f == 2:
        p.stroke([(L * .24, m - 6), (L * .4, m - 9), (L * .56, m - 5)], 9, INK, .4, .6, .1, dry=.6)
        B = string([(L * .38, m + 6), (L * .46, m + 2), (L * .54, m + 6)], [(0, 3), (.6, 7), (1, 5)]) + string([(L * .62, m - 14), (L * .72, m - 26), (L * .82, m - 28)], [(0, 4), (.7, 11), (1, 9)])
        B += string([(L * .66, m + 16), (L * .76, m + 24)], [(0, 5), (1, 11)]) + string([(L * .82, m + 4), (L * .9, m), (L * .955, m + 4)], [(0, 5), (.6, 13), (1, 10)])
        B += [(L * .93, m - 38, 6), (L * .87, m + 38, 6.5), (L * .56, m + 28, 4.4)]
        liquid(p, within(B, m, 53), COL, 5, 5)
    else:
        liquid(p, within([(L * .6, m + 14, 4.4), (L * .78, m - 28, 6.5), (L * .765, m - 36, 3.6), (L * .84, m + 26, 6), (L * .95, m + 1, 7.5), (L * .97, m + 8, 4)], m, 53), COL, 4, 4, light=False)
    return p


# --- the bottle ----------------------------------------------------------------------------------------------

def splat(f, v):
    """the bottle bursts: one heavy lump of medicine, torn on one side, paper showing through · it is thrown out over the floor, far
    to one side and hardly at all to another · it is thin in the middle and opens · what stays is in pieces · flecks"""
    p = Page(430, 400, 700 + 40 * v + f, None, 160)
    c = p.c
    R = p.rng.uniform
    m = -1 if v else 1
    q = lambda x, y: (c[0] + m * x, c[1] + y)
    # [the way of a tongue (x y x y x y), its thickness at the root, at the neck, at its end]: two long ones side by side, one far
    # across the floor the other way, the rest hardly got out
    T = [((44, -22, 92, -44, 158, -36), 25, 8, 17), ((36, -40, 70, -84, 126, -112), 20, 6, 11), ((-12, -46, -20, -72, -14, -92), 26, 15, 15), ((-52, -14, -84, -30, -104, -30), 26, 15, 17),
         ((-44, 26, -100, 46, -150, 84), 27, 8, 16), ((-20, 46, -46, 86, -46, 118), 17, 6, 9), ((30, 44, 52, 76, 46, 104), 28, 13, 18), ((66, 16, 92, 26, 108, 24), 25, 17, 13)]

    def arms(k, thin):
        B = []
        for i, (P, a, n, e) in enumerate(T):
            P = np.array(P, float).reshape(3, 2) * (k * R(.9, 1.08))
            B += string([q(*z) for z in P], [(0, a * thin), (.55, n * thin), (.9, e), (1, e * .8)])
        return B
    if f == 0:
        B = [(*q(-6, 4), 50), (*q(34, -14), 34), (*q(-38, 20), 30), (*q(14, 34), 28)]
        B += string([q(30, -30), q(62, -62), q(74, -96)], [(0, 24), (.6, 9), (1, 12)])
        B += string([q(-44, 10), q(-86, 4), q(-112, 14)], [(0, 22), (.6, 10), (1, 13)])
        B += string([q(16, 40), q(30, 72), q(56, 92)], [(0, 20), (.6, 9), (1, 11)])
        liquid(p, B, COL, 7.5, 8, hole=[(*q(20, -18), 24), (*q(44, -34), 15), (*q(4, -2), 11)], light=False)
        for a, l, w in ((-1.9, 52, 14), (.15, 40, 11), (2.6, 34, 10)):
            a = (math.pi - a) if v else a
            p.stroke([polar(c, a, 118), polar(c, a, 118 + l)], w, INK, .3, .6, .06)
    elif f == 1:
        liquid(p, [(*q(-8, 2), 56), (*q(30, -12), 42), (*q(-40, 14), 34), (*q(12, 30), 38)] + arms(.94, 1.1) +
               [(*q(158, -84), 8), (*q(150, -124), 5), (*q(-78, -98), 9), (*q(-160, 40), 6), (*q(126, 82), 10), (*q(138, 72), 6)], COL, 7.5, 8)
    elif f == 2:
        liquid(p, [(*q(-52, 6), 26), (*q(-20, -42), 26), (*q(38, -36), 26), (*q(62, 6), 24), (*q(30, 44), 28), (*q(-30, 42), 26)] + arms(1.03, .8) +
               [(*q(172, -78), 9), (*q(152, -132), 6), (*q(-98, -120), 9), (*q(-88, -110), 5), (*q(-172, 60), 7), (*q(150, 94), 11), (*q(-58, 144), 7)], COL, 6.5, 7, light=False,
               hole=[(*q(-4, 0), 33), (*q(24, -8), 26), (*q(-30, 10), 16)])
    elif f == 3:
        B = string([q(-132, -30), q(-150, -8), q(-140, 18)], [(0, 8), (.6, 17), (1, 7)]) + string([q(120, -76), q(148, -60), q(162, -36)], [(0, 6), (.5, 15), (1, 9)])
        B += string([q(-8, 128), q(22, 142), q(48, 134)], [(0, 9), (.5, 16), (1, 6)]) + string([q(58, -132), q(72, -146)], [(0, 7), (1, 11)])
        B += [(*q(-84, -112), 12), (*q(-98, -122), 7), (*q(-98, 104), 11), (*q(132, 100), 13), (*q(146, 110), 7), (*q(84, 26), 6), (*q(-54, 60), 5)]
        liquid(p, B, COL, 6, 6)
        for x0, y0, x1, y1, x2, y2, w in ((-70, -14, -50, -46, -14, -58, 13), (34, 58, 62, 40, 72, 8, 10)):
            p.stroke([q(x0, y0), q(x1, y1), q(x2, y2)], w, COL, .3, .6, .1, dry=.8)
    else:
        B = [(*q(-156, -4), 9), (*q(-164, 8), 5), (*q(160, -48), 8), (*q(36, 150), 9), (*q(-92, -128), 6), (*q(146, 116), 7), (*q(-106, 118), 5), (*q(76, -154), 5)]
        liquid(p, B, COL, 5, 5, light=False)
    return p


def glass(f, v):
    """what is left of the bottle: its whole neck goes one way, still corked, the thick curved bottom the other, and three slivers ·
    they turn over · the slivers"""
    p = Page(340, 340, 900 + f, (166, 226), 90)
    c = p.c
    k = (0, 1, 2)[f]

    def bit(x, y, t, V, col=None, w=4.4):
        """one piece: V = its corners, turned by t; col = the pieces of colour on it"""
        ca, sa = math.cos(t), math.sin(t)
        q = [(c[0] + x + a * ca - b * sa, c[1] + y + a * sa + b * ca) for a, b in V]
        p.poly_ink(q, WHT, w)
        if col:
            p.poly([(c[0] + x + a * ca - b * sa, c[1] + y + a * sa + b * ca) for a, b in col], COL)
    if f < 2:
        # the bottom: a bowl of thick glass with a rest of the medicine in it
        x, y, t = ((62, -30, .5), (104, -44, 1.9))[f]
        bit(x, y, t, [(-30, -12), (-17, -4), (-6, -17), (5, -3), (17, -10), (29, -20), (31, 4), (22, 19), (2, 25), (-20, 20), (-31, 5)], [(-26, 2), (-8, 5), (10, 3), (27, 0), (19, 15), (1, 20), (-18, 16)])
        # the neck
        x, y, t = ((-34, -74, -.5), (-52, -128, -1.7))[f]
        bit(x, y, t, [(-8, -20), (8, -21), (9, 6), (19, 17), (9, 14), (3, 25), (-4, 13), (-17, 19), (-9, 6)], [(3, -14), (6, -14), (6, 6), (12, 12), (3, 10)])
        ca, sa = math.cos(t), math.sin(t)
        P = [(c[0] + x + a * ca - b * sa, c[1] + y + a * sa + b * ca) for a, b in ((-7, -18), (-9, -35), (9, -37), (7, -19))]
        p.poly(P, INK)
        p.stroke([P[0], P[1]], 5, INK, .1, .1)
        p.stroke([P[2], P[3]], 5, INK, .1, .1)
    for i, (x, y, t, l) in enumerate((((-72, -20, -2.7, 40), (8, -98, -1.3, 46), (30, -62, -.7, 22)), ((-116, -34, -1.2, 36), (18, -160, .4, 42), (54, -96, 1.2, 20)), ((-138, -28, .6, 24), (26, -184, 1.8, 28), (112, -78, .2, 14)))[k]):
        bit(x, y, t, [(-l * .5, -l * .14), (-l * .1, -l * .24), (l * .6, -l * .02), (l * .1, l * .12), (-l * .34, l * .2)], [(-l * .3, l * .02), (l * .3, 0), (l * .02, l * .07)] if l > 22 else None, 4)
    return p


def bubble(f, v):
    """what the poison does: it comes up out of him in a hump · blows up into a lopsided blister on a neck, a small one beside it ·
    it tears open at the top and spits · two flecks"""
    p = Page(130, 170, 1000 + 40 * v + f, (65, 120), 45)
    x, y = p.c
    s = -1 if v else 1
    if f == 0:
        liquid(p, [(x - 16 * s, y + 4, 9), (x, y - 6, 14), (x + 15 * s, y + 3, 9), (x + 6 * s, y - 20, 8)], COL, 5, 4.5)
    elif f == 1:
        liquid(p, [(x - 18 * s, y + 6, 9), (x, y + 2, 11), (x + 17 * s, y + 5, 8), (x - 3 * s, y - 14, 9), (x - 6 * s, y - 38, 20), (x + 3 * s, y - 44, 16), (x + 26 * s, y - 20, 9)], COL, 5, 4.5)
    elif f == 2:
        B = [(x - 12 * s, y - 6, 8), (x - 2 * s, y - 14, 7)] + string([(x - 14 * s, y - 14), (x - 26 * s, y - 34), (x - 26 * s, y - 58)], [(0, 7), (.6, 6), (1, 4)])
        B += string([(x + 2 * s, y - 16), (x + 16 * s, y - 36), (x + 12 * s, y - 64)], [(0, 7), (.6, 6.5), (1, 5)]) + [(x - 8 * s, y - 86, 7), (x + 30 * s, y - 66, 5), (x - 38 * s, y - 80, 4.5)]
        liquid(p, B, COL, 4.8, 4.5)
    else:
        liquid(p, [(x - 14 * s, y - 98, 5.5), (x + 28 * s, y - 84, 4.5), (x + 32 * s, y - 78, 3.5), (x - 38 * s, y - 82, 3.5)], COL, 4, 3, light=False)
    return p


# --- cloth ----------------------------------------------------------------------------------------------------

def cloth(p, x0, x1, y, w, waves, ph, lw, torn=False, blue=6.0):
    """A strip of bandage from the side: it turns over on its way (narrow where it stands on edge), a blue line woven in along
    one edge, a dark fold where it turns. torn = its left end is ripped."""
    R = p.rng.uniform
    n = 90
    X = np.linspace(x0, x1, n)
    u = np.linspace(0, 1, n)
    turn = np.cos(u * waves * math.pi + ph)
    sway = w * .16 * np.sin(u * waves * math.pi * .7 + ph * 1.7)
    h = w * .5 * (.42 + .58 * np.abs(turn))
    if torn:                             # its end lies flat and flares: it must never look like a wrist and a hand
        e = np.clip((X - x0) / (w * 1.5), 0, 1)
        e = e * e * (3 - 2 * e)
        h = h * e + w * (.56 - .1 * np.clip((X - x0) / w, 0, 1)) * (1 - e)
    a = y + sway - h + w * .04 * noise1(p.rng, n, 9)
    b = y + sway + h + w * .04 * noise1(p.rng, n, 9)
    top, bot = list(zip(X, a)), list(zip(X, b))[::-1]
    end = []
    if torn:
        # cut on the slant with a deep notch: two points, the upper one longer
        H = b[0] - a[0]
        end = [(x0 + .02 * w, b[0] + .02 * H), (x0 + .5 * w, a[0] + .6 * H), (x0 - .4 * w, a[0] - .02 * H)]
        p.poly_ink(top + bot + end, WHT, lw, (.1, .4))
    else:
        p.poly(np.vstack([np.c_[X, a - lw], np.c_[X, b + lw * 1.3][::-1]]), INK)
        p.poly(np.vstack([np.c_[X, a], np.c_[X, b][::-1]]), WHT)
    k = .3
    m = 0
    if torn:                             # two short blue bars across the end, as woven into a roll of bandage
        m = int(n * w * .95 / (x1 - x0))
        for d in (.62, .8):
            i = min(int(n * w * d / (x1 - x0)), n - 2)
            p.stroke([(X[i] + w * .05, a[i] + lw * .55), (X[i] - w * .03, b[i] - lw * .55)], blue * .8, COL, .06, .06, .1, n=20)
    p.stroke([(X[i], a[i] * (1 - k) + b[i] * k) for i in list(range(m, n - 1, 8)) + [n - 1]], blue, COL, .04, .02, .1, n=80)
    for i in range(4, n - 9):
        if turn[i - 1] * turn[i] < 0:
            p.stroke([(X[i - 4], a[i - 4] + lw * .3), ((X[i] + X[i + 8]) / 2, (a[i] + b[i + 8]) / 2), (X[i + 8], b[i + 8] - lw * .3)], lw * 1.05, INK, .25, .5, n=24)


def tail(f, v):
    """the loose end of his bandage, its torn end first: three drawings that go round, it flutters"""
    p = Page(200, 80, 1200 + f)
    cloth(p, 26, 204, 40, 44, (1.7, 2.1, 1.9)[f], (.3, 1.9, 3.7)[f], 6.4, True, 7.5)
    return p


def band(f, v):
    """the same cloth in the middle of its roll: for the turns round his body"""
    p = Page(150, 66, 1300 + f)
    cloth(p, -4, 154, 32, 46, (.7, .8, .6)[f], (-1.0, -.5, -1.3)[f], 6.4, False, 7.5)
    return p


def whip(f, v):
    """a long bandage cracked like a whip, its torn end first · it turns over · it tears into rags"""
    p = Page(400, 92, 1350 + f)
    if f < 2:
        cloth(p, 28, 404, 46, 52 - 6 * f, (3.6, 4.8)[f], (.4, 1.6)[f], 5.8, True, 6.5)
    else:
        for x0, x1, y, w in ((60, 130, 40, 20), (178, 262, 46, 28), (300, 372, 36, 24)):
            cloth(p, x0, x1, y, w, 1.3, x0 * .1, 4.6, True, 4)
    return p


def knot(f, v):
    """tied: a flat knot, its two torn ends still flying · pulled tight, they flap the other way · they hang"""
    p = Page(190, 140, 1400 + f, None, 46)
    x, y = p.c
    R = p.rng.uniform
    e = ((-26, -10), (8, -26), (22, 16))[f]
    for k, dy, l in ((-1, e[0], 56), (1, e[1], 62)):
        a, b = (x + k * 6, y - 5), (x + k * 6, y + 7)
        m = (x + k * l * .55, y + dy * .15 - 9)
        q = (x + k * l, y + dy)
        w = 17
        P = list(curve([a, m, (q[0], q[1] - w * .62)], 24)) + [(q[0] + k * 9, q[1] - w * .66), (q[0] - k * 5, q[1]), (q[0] + k * 2, q[1] + w * .66)] + list(curve([(q[0], q[1] + w * .66), (m[0], m[1] + w * .9), b], 24))
        p.poly_ink(P, WHT, 4.2)
        p.stroke([(x + k * 13, y - 3), (m[0], m[1] + 5), (q[0] - k * 9, q[1] - 3)], 4.6, COL, .2, .3, n=40)
    p.shape(curve([(x - 9, y - 10), (x + 3, y - 13), (x + 11, y - 6), (x + 9, y + 9), (x - 2, y + 13), (x - 11, y + 6), (x - 9, y - 10)], 34), WHT, 4.6)
    p.stroke([(x - 4, y - 6), (x + 1, y + 1), (x - 2, y + 8)], 3.4, INK, .3, .5, n=20)
    return p


def plus(f, v):
    """painted in two strokes of a wet brush: down · across, and it is a plus · it jumps · its four ends fly off"""
    p = Page(200, 200, 1500 + f, None, 60)
    x, y = p.c
    R = p.rng.uniform
    t, k = ((.04, .96), (.06, 1.0), (-.12, 1.14), (.2, 1))[f]

    def q(a, b):
        return (x + (a * math.cos(t) - b * math.sin(t)) * k, y + (a * math.sin(t) + b * math.cos(t)) * k)

    def arms(S):
        for g, col in ((6.5, INK), (0, COL)):
            for P in S:
                n = len(P)
                # a loaded brush set down: round where it lands, a little dry where it lifts
                p.stroke(P, 32 * k + 2 * g, col, press=[(0, .03), (.015, .5), (.05, .86), (.12, 1), (.5, .88), (.88, .97), (.95, .84), (.985, .48), (1, .03)], rough=.05)
    if f == 0:
        arms([[q(-5, -64), q(1, -10), q(-2, 58)]])
        p.stroke([q(-11, -46), q(-9, -14)], 8, WHT, .3, .6, n=20)
    elif f in (1, 2):
        arms([[q(-4, -60), q(2, 0), q(-2, 60)], [q(-62, 5), q(0, -2), q(60, -5)]])
        p.stroke([q(-11, -44), q(-10, -22)], 8, WHT, .3, .6, n=20)
        p.stroke([q(-46, -5), q(-24, -9)], 7, WHT, .3, .6, n=20)
        if f == 2:
            for a, l in ((-2.3, 76), (-.7, 80), (.86, 78), (2.36, 74)):
                p.dash(a, 56, l, 8, INK, tail=.8)
    else:
        for i, a in enumerate((-1.5, -.02, 1.64, 3.0)):
            fat(p, polar(p.c, a + .3, R(62, 74)), a + .3, 8, 18, COL if i % 2 == 0 else WHT, 4.2, False)
    return p


# --- the awakening ----------------------------------------------------------------------------------------------

def spot(f, v):
    """where the bottle will come down: its shadow on the floor, scrubbed in with a drying brush, thick in the middle, and the drops
    that got there before it (three drawings that go round)"""
    p = Page(270, 210, 1450 + f, None, 100)
    c = p.c
    R = p.rng.uniform
    for i, (y, x0, x1, w) in enumerate(((-58, -34, 40, 9), (-37, -70, 52, 13), (-14, -58, 94, 17), (9, -96, 78, 19), (31, -52, 84, 14), (52, -44, 22, 9))):
        x0, x1 = x0 + R(-9, 9), x1 + R(-9, 9)
        if (i + f) % 2:
            x0, x1 = x1, x0
        p.stroke([(c[0] + x0, c[1] + y + 5), (c[0] + (x0 + x1) / 2, c[1] + y - 2 + R(-3, 3)), (c[0] + x1, c[1] + y - 5)], w, COL, .2, .5, .1, dry=.45)
    liquid(p, [(c[0] + x + R(-2, 2), c[1] + y + R(-2, 2), r) for x, y, r in ((-104, 34, 8), (-92, 46, 4.6), (84, -52, 5.4))], COL, 4, 3, light=False)
    return p


def drop(f, v):
    """one drop, flying to the right (three drawings that go round: it trembles)"""
    p = Page(130, 76, 1480 + f, (80, 38), 20)
    b = (0, 3.5, -3)[f]
    fat(p, (80, 38 + b * .3), b * .02, (20, 18.5, 19)[f], (44, 52, 40)[f], COL, 6)
    return p


def fount(f, v):
    """the needles shoot at the sky: two spurts, one far ahead of the other · the high one topples over and tears, the low one falls
    in on itself · it comes down in lumps and strings · the last"""
    p = Page(420, 384, 1600 + f, (210, 340), 150)
    x, y = p.c
    if f == 0:
        B = string([(x, y - 4), (x + 4, y - 120), (x + 18, y - 206), (x + 22, y - 262)], [(0, 9), (.45, 11), (.72, 17), (.88, 30), (1, 20)])
        B += string([(x + 30, y - 236), (x + 58, y - 262), (x + 66, y - 290)], [(0, 14), (.6, 6), (1, 9)]) + string([(x + 2, y - 214), (x - 34, y - 236), (x - 52, y - 222)], [(0, 13), (.6, 6), (1, 11)])
        B += [(x + 10, y - 304, 9), (x - 66, y - 252, 6), (x - 26, y - 120, 7), (x + 34, y - 84, 6)]
        liquid(p, B, COL, 6.5, 7)
    elif f == 1:
        B = string([(x + 2, y - 14), (x + 4, y - 130), (x + 26, y - 230), (x + 82, y - 262), (x + 136, y - 220), (x + 158, y - 146)], [(0, 7), (.3, 9), (.5, 20), (.64, 24), (.76, 11), (.9, 27), (1, 14)])
        B += string([(x + 20, y - 226), (x - 28, y - 262), (x - 84, y - 238), (x - 108, y - 176)], [(0, 18), (.4, 7), (.8, 19), (1, 10)]) + string([(x + 78, y - 250), (x + 86, y - 200), (x + 76, y - 168)], [(0, 14), (.5, 6), (1, 11)])
        B += [(x + 168, y - 96, 12), (x - 114, y - 130, 10), (x - 128, y - 268, 7), (x + 36, y - 296, 9), (x + 180, y - 246, 8), (x - 40, y - 150, 8)]
        liquid(p, B, COL, 6.5, 7)
    elif f == 2:
        B = string([(x - 124, y - 84), (x - 130, y - 40)], [(0, 6), (1, 17)]) + string([(x + 150, y - 150), (x + 168, y - 92), (x + 166, y - 56)], [(0, 6), (.6, 12), (1, 21)])
        B += string([(x + 70, y - 220), (x + 88, y - 182), (x + 84, y - 150)], [(0, 7), (.5, 9), (1, 18)]) + string([(x + 8, y - 236), (x + 4, y - 196)], [(0, 7), (1, 16)])
        B += [(x - 52, y - 122, 14), (x - 60, y - 140, 7), (x + 120, y - 96, 10), (x - 84, y - 170, 9), (x + 40, y - 96, 11), (x + 42, y - 112, 6), (x - 20, y - 60, 8)]
        liquid(p, B, COL, 6, 6)
    else:
        B = [(x - 136, y - 12, 11), (x - 128, y - 24, 6), (x + 168, y - 14, 13), (x + 90, y - 74, 11), (x + 90, y - 90, 6), (x + 6, y - 100, 9), (x - 58, y - 44, 9), (x + 124, y - 30, 7), (x + 44, y - 24, 8)]
        liquid(p, B, COL, 5, 5)
    return p


# --- his feet -----------------------------------------------------------------------------------------------------

def start(f, v):
    """off on quick small feet over a wet floor: two short scuffs one behind the other · each spits up a little · ticks"""
    p = Page(170, 90, 1700 + 40 * v + f, (136, 64), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x, y + 3), (x - 22, y + 1), (x - 42, y - 9)], 11, INK, .1, .8, .1, dry=.4)
        p.stroke([(x - 50, y + 3), (x - 66, y + 1), (x - 80, y - 6)], 7.5, INK, .1, .8, .1, dry=.4)
    elif f == 1:
        B = string([(x - 14, y + 2), (x - 34, y), (x - 50, y - 16)], [(0, 3), (.5, 6), (1, 4)]) + string([(x - 66, y + 2), (x - 84, y - 6)], [(0, 3.4), (1, 4)]) + [(x - 62, y - 28, 5), (x - 100, y - 16, 3.4), (x - 38, y - 24, 3.4)]
        liquid(p, B, COL, 4, 3.4, light=False)
    else:
        p.stroke([(x - 34, y + 2), (x - 58, y)], 5, INK, .4, .6, .1, dry=.6)
        liquid(p, [(x - 78, y - 26, 3.6), (x - 112, y - 12, 3), (x - 52, y - 24, 2.6)], COL, 3, 2, light=False)
    return p


def stop(f, v):
    """two little steps and he stands: a tick under each foot, the second one ahead · a little of it slops on ahead · a tick"""
    p = Page(184, 100, 1800 + 40 * v + f, (60, 74), 50)
    x, y = p.c
    if f == 0:
        p.stroke([(x - 40, y + 3), (x - 18, y + 4), (x - 4, y)], 9, INK, .7, .2, .1)
        p.stroke([(x + 14, y + 3), (x + 36, y + 4), (x + 52, y - 2)], 9, INK, .7, .2, .1)
        for a in (-.35, -.8):
            p.dash(a, 14, 34, 7.5, INK, c=(x + 46, y), tail=.8)
    elif f == 1:
        B = string([(x + 24, y + 2), (x + 54, y + 1), (x + 78, y - 18)], [(0, 3), (.6, 7), (1, 4)]) + [(x + 90, y - 32, 5), (x + 62, y - 26, 3.6), (x + 98, y - 10, 3.4), (x - 6, y - 4, 4), (x + 4, y, 4)]
        liquid(p, B, COL, 4, 3.4, light=False)
    else:
        p.stroke([(x + 40, y + 2), (x + 74, y)], 5.5, INK, .4, .6, .1, dry=.6)
        liquid(p, [(x + 92, y - 20, 3.4), (x + 72, y - 34, 2.8)], COL, 3, 2, light=False)
    return p


class Kept:
    """A page that is kept smaller than it was drawn: big soft drawings do not need every px (the shader pulls the edge tight)."""

    def __init__(s, p, q):
        s.p, s.q, s.w, s.h, s.r, s.c = p, q, int(p.w * q), int(p.h * q), p.r * q, (p.c[0] * q, p.c[1] * q)

    def done(s, k=1.0):
        return s.p.done(k * s.q)


def at(q, fn):
    return lambda f, v: Kept(fn(f, v), q)



# --- the bottle he throws ----------------------------------------------------------------------------------------------------------
from toys_cards import sm, at as put
from cards_b import _within

BU = 2.6


def flask(f, v):
    """A bottle of his, half full, its bottom down, in the game's own px (BU of them here): the medicine swings to one side · to the
    other. 0 round, 1 a slim one with a label, 2 pointed: another one each time."""
    p = Page(110, 140, 800 + 4 * v + f, (55, 74), BU)
    T = lambda q: put(p, q, 0, 0, 0, BU)
    s = (-1, 1)[f]
    o = (((-3.2, -13), (-3.2, -6.6), (-8, -3), (-10.4, 3), (-9, 9), (-4, 12.6), (4, 12.6), (9, 9), (10.4, 3), (8, -3), (3.2, -6.6), (3.2, -13)),
         ((-3, -13), (-3, -8.6), (-6.8, -6), (-7.4, 0), (-7.2, 12.6), (7.2, 12.8), (7.4, 0), (6.8, -6), (3, -8.6), (3, -13)),
         ((-3, -13), (-3, -6), (-6.4, 2), (-11.4, 10), (-9.6, 13), (9.6, 13), (11.4, 10), (6.4, 2), (3, -6), (3, -13)))[v]
    o = sm(T(o), 8, ((0, 11), (0, 4, 5, 9), (0, 9))[v])
    p.shape(o, WHT, 6.2)

    def fill():
        y = (1.4, -2.6, 3.6)[v]
        p.poly(sm(T([(-16, 26), (-16, y - 4.4 * s), (-5, y - 1.8 * s), (4, y + 1.8 * s), (16, y + 4.4 * s), (16, 26)]), 7, (0, 1, 4, 5)), COL)
        p.blot(T([(3 * s, y + 5.4)])[0], 2.6, WHT, .1)
        p.blot(T([(-1.6 * s, y + 8.4)])[0], 2.0, WHT, .1)
    _within(p, o, fill)
    if v == 1:                                          # (a cross on it: to be taken as needed)
        p.shape(sm(T([(-7.4, 2.4), (7.4, 2), (7.4, 9.4), (-7.4, 9.8)]), 6, (0, 1, 2, 3)), WHT, 4)
        p.stroke(T([(0, 3.6), (0, 8.2)]), 4.6, INK, press=[(0, 1), (1, 1)], n=12)
        p.stroke(T([(-2.6, 5.9), (2.6, 5.9)]), 4.6, INK, press=[(0, 1), (1, 1)], n=12)
    else:
        p.stroke(T([(-5.8, 3.4), (-4.6, -.6)] if v == 0 else [(-6.4, 8), (-3.6, 2.4)]), 4.4, WHT, .3, .5, n=14)
    p.shape(sm(T([(-3.8, -12.4), (3.8, -12.4), (4.4, -17), (-4.4, -17)]), 6, (0, 1, 2, 3)), INK, 4)
    return p


BOOK = {
    "hit": (at(0.8, hit), 5, 2, False),
    "jab": (at(0.75, jab), 3, 1, True),
    "rise": (at(0.62, rise), 4, 1, True),
    "push": (at(0.68, push), 4, 1, True),
    "splat": (at(0.62, splat), 5, 2, False),
    "glass": (at(0.62, glass), 3, 1, False),
    "bubble": (at(0.7, bubble), 4, 2, False),
    "tail": (at(0.5, tail), 3, 1, True),
    "band": (at(0.5, band), 3, 1, True),
    "whip": (at(0.62, whip), 3, 1, True),
    "knot": (at(0.6, knot), 3, 1, False),
    "spot": (at(0.7, spot), 3, 1, False),
    "drop": (at(0.62, drop), 3, 1, False),
    "plus": (at(0.62, plus), 4, 1, False),
    "fount": (at(0.56, fount), 4, 1, False),
    "start": (at(0.72, start), 3, 1, False),
    "stop": (at(0.7, stop), 3, 1, False),
    "flask": (flask, 2, 3, False),
}
