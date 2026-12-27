"""콩벌레: a pill bug. Five plates over a row of tiny feet; rolled up it is a striped ball; on its back it is a bowl of kicking legs."""
from foebase import *

# where a plate ends: (x on the back, y there, x at the hem)
SEAMS = [(-19, -30.5, -22), (-7.5, -37.5, -10), (5.5, -38.5, 4), (16.5, -34, 14.5)]
HEM = -11.5


def inside(p, pts, col=GRY, sharp=()):
    """A flat patch that stays inside what is white already: it never runs over a line."""
    m = Image.new("L", p.im.size, 0)
    ImageDraw.Draw(m).polygon([(float(x) * SS, float(y) * SS) for x, y in sm(P(p, pts), 10, sharp)], fill=255)
    a = np.asarray(p.im)
    keep = (np.asarray(m) > 0) & (a[..., 2] > 0)
    p.im.paste(col, (0, 0), Image.fromarray(np.uint8(keep) * 255))


def arch(a, bow, n=9):
    """The edge of a plate, from the back down to the hem, bent towards the tail."""
    x0, y0, x1 = a
    return [(x0 + (x1 - x0) * t - bow * math.sin(t * math.pi), y0 + (HEM - y0) * t) for t in np.linspace(0, 1, n)]


def feet(p, f, xs):
    for i, x in enumerate(xs):
        dx, up = [(-2.6, 0), (.8, -3.0), (2.4, 0)][(i + f) % 3]
        limb(p, [(x, HEM), (x + dx * .3 + 1, (HEM - 1.6) / 2), (x + dx, -1.6 + up)], 3.2)


def walk(f, v):
    """0-2: the feet run in a wave under a back that hardly moves"""
    p = pg(102, 52, 20 + f * 3 + v * 11)
    j = [0, .6, -.6][f]
    feet(p, f, [-26, -17, -8, 1, 10, 19, 27])
    form(p, [(15, -29), (24, -32.5), (34, -31.5), (40.5, -25.5), (42, -17.5), (37.5, -11), (28, -9.4), (17, -12)])                   # the head looks out
    form(p, [(23.5, -14), (20.5, -10.4), (16, -11.6), (11, -9.6), (4, -11.6), (-3, -9.4), (-10, -11.5), (-16.5, -9.4), (-22, -11.3), (-29, -9.6), (-35, -13.5),
             (-34, -21), (-28, -28.5), (-19.5, -31.5), (-14.5, -37 + j), (-7.5, -38.2), (-1, -41.2 + j), (5.5, -39), (12, -39 + j), (17, -33.5), (22.5, -30), (25, -21)])
    for a, b in ((0, 1), (2, 3)):
        e, g = arch(SEAMS[a], 4), arch(SEAMS[b], 4)
        inside(p, [(e[0][0], -46)] + e + [(e[-1][0], -3), (g[-1][0], -3)] + g[::-1] + [(g[0][0], -46)], sharp=(0, 1, 9, 10, 11, 12, 20, 21))
    for a in SEAMS:
        ln(p, arch(a, 4), 3.4, head=.02, tail=.04)
    return p


def ball(f, v):
    """rolled up: its plates run round it, the head is tucked in"""
    p = pg(58, 27, 60 + v * 5, 27)
    r = 19.5
    disc(p, 0, 0, r)
    n = 7
    for i in range(n):
        a = math.tau * i / n + .1
        b = a + math.tau / n
        if i % 2 == 0 and i < 6:
            o = [polar((0, 0), t, r - 1.9) for t in np.linspace(a, b, 7)]
            q = [polar((1.5, 1), t + .55, 7.5) for t in np.linspace(b, a, 5)]
            wet(p, o + q, sharp=(0, 6, 7, 11))
    for i in range(n):
        a = math.tau * i / n + .1
        ln(p, [polar((0, 0), a, r), polar((0, 0), a + .2, 13.5), polar((1.5, 1), a + .55, 7.2)], 3.0, head=.1, tail=.2)
    disc(p, 1.5, 1, 7.4, lw=3.0)
    ln(p, [(-2, .4), (1.4, 2.8), (5, .8)], 2.6, head=.2, tail=.2)
    return p


def belly(f, v):
    """0, 1: on its back, all its feet in the air"""
    p = pg(104, 50, 80 + f * 7 + v * 3)
    for i, x in enumerate([-25, -15.5, -6, 3.5, 13, 21.5]):
        up = (i + f) % 2
        k = -1 if i < 3 else 1
        limb(p, [(x, -20), (x + k * (.6 + 2.6 * up), -27.5 - up * 2.5), (x + k * (4.4 - 5.2 * up), -31.5 - up * 6)], 3.2)
    form(p, [(19, -21), (27, -25.5), (36.5, -25), (43, -19), (43.5, -11.5), (38, -5.5), (29, -4.4), (18, -9)])
    form(p, [(-33, -22.5), (-36, -15.5), (-30.5, -7), (-23, -4.6), (-19, -1.6), (-9, -1.8), (-4, .3), (5, -.6), (11, -.2), (18, -3.6), (23.5, -6.8), (27, -14), (25, -21.5),
             (18, -22), (9, -19.8), (-2, -20.6), (-14, -19.6), (-24, -21.6)])
    E = [[(a, b), ((a + c) / 2 - 3, (b + d) / 2), (c, d)] for a, b, c, d in [(-22, -21, -20, -2.6), (-9, -20, -6.5, -.6), (5, -20.4, 7, -.4), (16, -21.6, 17, -3.6)]]
    for a, b in ((0, 1), (2, 3)):
        inside(p, [(E[a][0][0], -26)] + E[a] + [(E[a][2][0], 5), (E[b][2][0], 5)] + E[b][::-1] + [(E[b][0][0], -26)], sharp=(0, 1, 3, 4, 5, 6, 8, 9))
    for e in E:
        ln(p, e, 3.4, head=.03, tail=.04)
    return p


BOOK = {"roller": (walk, 3, 1, False), "roller_ball": (ball, 1, 3, False), "roller_belly": (belly, 2, 2, False)}
