"""응원단장: the head of the cheering squad: a headband whose ends fly behind him, a whistle he never takes out of his mouth, white gloves, and a
flag bigger than he is. (0, 0) = the middle of the head, the knot, the middle of the fist, the corner of the cloth at the top of the pole."""
from foebase import *


def head(f, v):
    """0 the whistle between his teeth · 1 he blows it, cheeks out · 2 it hangs on its string, he is out of breath"""
    p = pg(84, 20, 171 + f * 3 + v, 20)
    if f == 1:
        form(p, [(13, -3), (15.4, 2), (13.4, 9), (6, 13.4), (-4, 13), (-11.4, 7.6), (-13.2, -1.5), (-9.4, -10.4), (-.5, -13.4), (8.6, -11)])
        ln(p, [(5, 7.6), (7.6, 10), (11, 9)], 2.2)
    else:
        form(p, [(13, -1.5), (12.4, 6), (6.5, 12.4), (-3.5, 13), (-11.2, 7.6), (-13.2, -1.5), (-9.4, -10.4), (-.5, -13.4), (8.6, -11)])
    # black hair over the band
    form(p, [(-12.4, -6), (-9.4, -10.6), (-.5, -13.8), (8.8, -11.2), (12, -6.6), (-1, -8)], INK, 1.6, (0, 4))
    form(p, [(-13.8, -6.6), (-1, -9.6), (12.8, -8.2), (13.8, -3.2), (-1, -4.4), (-14, -1.4)], WHT, 2.8, (0, 2, 3, 5))
    if f < 2:
        x, y = (12, 5.4) if f == 0 else (15, 5)
        form(p, [(x - 1, y - 2.6), (x + 6, y - 3), (x + 12, y - 1.8), (x + 13.4, y + 3.4), (x + 9.6, y + 7), (x + 5, y + 5.6), (x + 3.6, y + 2), (x - 1, y + 1.8)], INK, 1.0, (0, 1, 6, 7))
        p.blot(P(p, [(x + 8.8, y + 2.2)])[0], 1.7 * U, WHT, .05)
        if f == 1:
            for q in ([(x + 13, y - 6), (x + 16.4, y - 10)], [(x + 17, y - 2), (x + 21.6, y - 3)]):
                ln(p, q, 2.8, head=.3, tail=.3)
    else:
        p.blot(P(p, [(7.4, 7.2)])[0], 2.8 * U, INK, .08, 1.2)
    return p


def ends(f, v):
    """The long ends of the headband, to the left of their knot."""
    p = pg(110, 26, 181 + f, 26)
    d = [(0, 0, 0), (-4.4, 4, -5), (4, -4.4, 5)][f]
    form(p, [(1, -2.4), (-14, -7 + d[0]), (-29, -2 + d[1]), (-45, -8 + d[2]), (-46.4, -2 + d[2]), (-30, 3.4 + d[1]), (-14, -1 + d[0]), (1, 2)], WHT, 2.8, (3, 4))
    form(p, [(0, 0), (-10, 3 - d[0] * .6), (-22, 10 - d[1] * .7), (-35, 8 - d[2]), (-35.4, 14 - d[2]), (-22, 15.4 - d[1] * .7), (-9, 8 - d[0] * .6), (0, 4)], WHT, 2.8, (3, 4))
    form(p, [(4, -2.4), (3.6, 3.6), (-1.4, 5), (-4, .4), (-1, -4.4)], WHT, 2.8)
    return p


def glove(f, v):
    """A white glove shut round the pole, which goes up and down behind it."""
    p = pg(32, 16, 191, 16)
    form(p, [(6.6, -4), (7.6, 1), (5.6, 6), (-1, 7.4), (-6.6, 4.6), (-7.2, -2), (-3.6, -6.4), (3, -6.8)], lw=3.3)
    for y in (-2, 1.8):
        ln(p, [(1.4, y), (6.6, y + .4)], 1.9, head=.4, tail=.1)
    return p


def flag(f, v):
    """The cloth, off to the left of the pole; its top corner on (0, 0). Four drawings of one wave running out through it. A fist on it: keep fighting."""
    p = Page(100 * U, 84 * U, 201 + f, (90 * U, 18 * U), 100)
    w = lambda u, k: 7.5 * u * math.sin(TAU * (.85 * u - f / 4.0) + k)
    n = 7
    top = [(-78 * u, w(u, 0) + 3 * u * u) for u in np.linspace(0, 1, n)]
    bot = [(-75 * u + 2 * math.sin(TAU * (.85 * u - f / 4.0)) * u, 47 - 4 * u + w(u, .5)) for u in np.linspace(1, 0, n)]
    form(p, top + bot, GRY, 3.7, (0, n - 1, n, 2 * n - 1))
    # the fist, riding on the wave
    cx, cy = -38, 24 + w(.5, .25)
    a = math.degrees(math.atan2(w(.6, .25) - w(.4, .25), -15.6)) + 180
    form(p, [(-9, 14), (-9.6, 5), (-13, -1), (-12, -10), (-6, -13), (4, -13.4), (11.4, -11), (13, -3), (10.4, 4.6), (9.4, 14)], WHT, 3.2, (0, 9), x=cx, y=cy, deg=a, k=.92)
    for x in (-5.4, .6, 6.4):
        ln(p, [(x, -12.4), (x + .2, -4)], 2.2, head=.1, tail=.4, x=cx, y=cy, deg=a, k=.92)
    ln(p, [(-11.6, -1), (-3, -.6), (4, 2.4), (.4, 6)], 2.4, head=.1, tail=.4, x=cx, y=cy, deg=a, k=.92)
    # one fold where the cloth leaves the pole
    ln(p, [(-7, 9 + w(.1, .1)), (-13, 22 + w(.16, .2)), (-8, 36 + w(.1, .4))], 2.4)
    return p


BOOK = {"bannerman_head": (head, 3, 1, False), "bannerman_ends": (ends, 3, 1, False), "bannerman_glove": (glove, 1, 1, False), "bannerman_flag": (flag, 4, 1, False)}
