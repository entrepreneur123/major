"""콩벌레: a pill bug. Five plates over a row of tiny feet; rolled up it is a striped ball; on its back it is a bowl of kicking legs.
It moves in pieces: the back, the head that looks out from under it, the feet, and lines for its feelers and for the legs it kicks with."""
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


def body(f, v):
    """the back alone: the head comes out from under it in front, the feet run under its hem"""
    p = pg(84, 50, 20, 8)
    form(p, [(23.5, -14), (20.5, -10.4), (16, -11.6), (11, -9.6), (4, -11.6), (-3, -9.4), (-10, -11.5), (-16.5, -9.4), (-22, -11.3), (-29, -9.6), (-35, -13.5),
             (-34, -21), (-28, -28.5), (-19.5, -31.5), (-14.5, -37), (-7.5, -38.2), (-1, -41.2), (5.5, -39), (12, -39), (17, -33.5), (22.5, -30), (25, -21)])
    for a, b in ((0, 1), (2, 3)):
        e, g = arch(SEAMS[a], 4), arch(SEAMS[b], 4)
        inside(p, [(e[0][0], -46)] + e + [(e[-1][0], -3), (g[-1][0], -3)] + g[::-1] + [(g[0][0], -46)], sharp=(0, 1, 9, 10, 11, 12, 20, 21))
    for a in SEAMS:
        ln(p, arch(a, 4), 3.4, head=.02, tail=.04)
    return p


def head(f, v):
    """what looks out in front; the page's middle is where it hangs on the neck"""
    p = pg(48, 21, 23, 21)
    form(p, [(-14, -9), (-5, -12.6), (5, -11.8), (12, -6), (13.6, 2), (9, 8.6), (-.5, 10.4), (-12, 7.6)])
    return p


STEP = 1.78     # px the ground goes by from one beat of the feet to the next


def feet(f, v):
    """seven feet in six beats: each stands for four and goes back with the ground, and is up and forward again in two. The next one is a third behind"""
    p = pg(78, 17, 26 + f, 6)
    for i, x in enumerate((-27, -18.5, -10, -1.5, 7, 15.5, 23)):
        q = (f + 2 * i) % 6
        dx, up = ((2.7, 0), (.9, 0), (-.9, 0), (-2.7, 0), (-1.2, 3.4), (2.0, 3.8))[q]
        limb(p, [(x, -12), (x + dx * .3 + 1.6, -7.4 - up * .4), (x + dx, -1.6 - up)], 3.2)
    return p


def plates(p, E, dark):
    """the seams E (each a few points from the back to the belly), the plates between the pairs `dark` in grey"""
    for a, b in dark:
        o, q = E[a][0], E[b][0]                                      # (out over the edge of the back: it stays inside by itself)
        inside(p, [(o[0] * 1.3, o[1] * 1.3)] + E[a] + E[b][::-1] + [(q[0] * 1.3, q[1] * 1.3), ((o[0] + q[0]) * .8, (o[1] + q[1]) * .8)],
               sharp=(0, len(E[a]), len(E[a]) + 1, len(E[a]) + len(E[b]) + 1))
    for e in E:
        ln(p, e, 3.3, head=.02, tail=.08)


def curl(f, v):
    """on the way into the ball: 0 it bends, nose down; 1 nearly shut, the head goes in last. The page's middle is the ball's middle"""
    p = pg((70, 60)[f], 31, 40 + f * 5, 30)
    if f == 0:
        for x, y in ((-12, 13), (-4, 10), (4, 9.4)):
            limb(p, [(x, y - 6), (x + 2.4, y + 1.4), (x + .4, y + 6)], 3.2)
        form(p, [(11, -7), (20, -8), (27, -1), (28, 8), (23, 15.6), (15, 16.4), (8, 10), (7, 1)])
        form(p, [(-24, 18.6), (-29, 12), (-29, 2), (-25, -10), (-16.5, -19), (-6, -24.4), (5, -24), (14.6, -18.4), (20.4, -9.4), (19, -1), (13, 3.4), (6, 3), (-2, 5), (-9, 9), (-14, 15), (-18.4, 19)])
        plates(p, [[(-28.6, 3), (-20, 6), (-13, 12)], [(-20.6, -15.6), (-12, -7), (-7, 6)], [(-6, -24), (-2, -13), (0, 3)], [(8.6, -22), (9, -12), (8, 2)]], ((0, 1), (2, 3)))
    else:
        form(p, [(9, 2), (17, .4), (21.4, 6), (19.4, 13.4), (12, 17.6), (4, 15.6), (2, 8)])
        form(p, [(-4, 19), (-13, 16.6), (-19.6, 8), (-21, -2), (-17, -12.4), (-8.6, -19.4), (2, -21), (12.4, -17), (19.4, -8.4), (20.6, 1), (14, 4.6), (7, 5.6), (3.6, 10), (2.4, 18)])
        plates(p, [[(-18, 11), (-8, 9), (2, 11)], [(-20, -6), (-9, -2), (2, 7)], [(-9, -19), (-3, -8), (5, 5)], [(8, -19.4), (8, -8), (10, 3)]], ((0, 1), (2, 3)))
    return p


def ball(f, v):
    """rolled up. 0: its plates run round it, the head is tucked in. 1: so fast that only streaks are left (two hands)"""
    p = pg(54, 27, 60 + f * 9 + v * 5, 27)
    r = 19.5
    disc(p, 0, 0, r)
    if f == 1:
        t0 = (.3, 2.1)[v]
        for i in range(2):
            a = t0 + i * math.pi + (.5 if i else 0)
            o = [polar((0, 0), t, r - 2) for t in np.linspace(a, a + 1.5, 8)]
            q = [polar((0, 0), t, 10.6) for t in np.linspace(a + 1.8, a + .5, 7)]
            wet(p, o + q, sharp=(0, 7, 8, 14))
        for rr, a, w in ((13.6, t0 + 1.9, 1.5), (9.2, t0 + 4.4, 1.9), (13.4, t0 + 5.1, .8), (4.4, t0 + .6, 2.4)):
            ln(p, [polar((0, 0), t, rr) for t in np.linspace(a, a + w, 7)], 3.0, head=.5, tail=.12)
        return p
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
    """on its back: the shell alone, a bowl"""
    p = pg(84, 29, 80, 9)
    form(p, [(-33, -22.5), (-36, -15.5), (-30.5, -7), (-23, -4.6), (-19, -1.6), (-9, -1.8), (-4, .3), (5, -.6), (11, -.2), (18, -3.6), (23.5, -6.8), (27, -14), (25, -21.5),
             (18, -22), (9, -19.8), (-2, -20.6), (-14, -19.6), (-24, -21.6)])
    E = [[(a, b), ((a + c) / 2 - 3, (b + d) / 2), (c, d)] for a, b, c, d in [(-22, -21, -20, -2.6), (-9, -20, -6.5, -.6), (5, -20.4, 7, -.4), (16, -21.6, 17, -3.6)]]
    for a, b in ((0, 1), (2, 3)):
        inside(p, [(E[a][0][0], -26)] + E[a] + [(E[a][2][0], 5), (E[b][2][0], 5)] + E[b][::-1] + [(E[b][0][0], -26)], sharp=(0, 1, 3, 4, 5, 6, 8, 9))
    for e in E:
        ln(p, e, 3.4, head=.03, tail=.04)
    return p


def line(f, v):
    """0 a leg, from (-7, 0) to (7, 0), its knee up; 1 a feeler, from (-15, 0) to (15, 0). The game lays them between two points"""
    if f == 0:
        p = pg(26, 9, 91, 5)
        limb(p, [(-7, 0), (-1, -4), (7, 0)], 3.2)
    else:
        p = pg(40, 11, 92, 5)
        p.stroke(P(p, [(-15, 0), (-8, -4.8), (2, -6), (15, 0)]), 2.9 * U, INK, press=[(0, 1.1), (.6, .9), (1, .55)], rough=.03)
    return p


def front(f, v):
    """half-way round: it looks at you"""
    p = pg(58, 46, 96, 5)
    for x in (-15, -9, 9, 15):
        limb(p, [(x, -10), (x * 1.06, -1.6)], 3.2)
    form(p, [(-19, -10), (-23, -20), (-19, -32), (-9, -39.6), (1, -41), (11, -38.6), (20, -31), (23, -19), (18.6, -9.6), (8, -7.6), (-9, -7.4)])
    inside(p, [(-18, -30), (-9, -34.6), (1, -35.6), (11, -34), (18.6, -29), (22, -38), (0, -48), (-22, -38)], sharp=(0, 4, 5, 7))
    ln(p, [(-18.4, -29), (-9, -34), (1, -35), (11, -33.4), (18.8, -28)], 3.4, head=.05, tail=.05)
    form(p, [(-13, -14), (-12, -24), (-4, -29), (6, -28.6), (13, -22.6), (13, -13), (6, -7), (-6, -7)])
    disc(p, .5, -18, 5.6, lw=3.0)
    dab(p, .7, -17.4, 1.7)
    return p


BOOK = {"roller": (body, 1, 1, False), "roller_head": (head, 1, 1, False), "roller_feet": (feet, 6, 1, False), "roller_curl": (curl, 2, 1, False),
        "roller_ball": (ball, 2, 2, False), "roller_belly": (belly, 1, 1, False), "roller_line": (line, 2, 1, False), "roller_front": (front, 1, 1, False)}
