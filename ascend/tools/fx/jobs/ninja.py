"""닌자: a razor. One long stroke through the body, already drying out when you see it, and a short one across it."""
from brush import *

TINT = (122, 44, 245)


def hit(f, v):
    p = Page(320, 300, 40 * v + f, (150, 150))
    c = p.c
    a = -.80 + (.12 if v else 0)                    # the cut lies aslant across the way of the blow
    ux, uy = math.cos(a), math.sin(a)

    def at(k, o=0.0, L=118):
        return (c[0] + ux * k * L - uy * o, c[1] + uy * k * L + ux * o)
    if f == 0:
        p.stroke([at(-1.05, 2), at(0, -7), at(1.05, 2)], 40, INK, .5, .5)
        p.stroke([at(-.92, 1), at(0, -7), at(.92, 1)], 24, WHT, .5, .5)
    elif f == 1:
        p.stroke([at(-1.12, 3), at(.1, -9), at(1.18, 3)], 44, INK, .42, .62, dry=.25, tines=2)
        p.stroke([at(-.86, 2), at(.08, -8), at(.92, 1)], 28, COL, .5, .55)
        p.stroke([at(-.6, 0), at(.05, -8), at(.66, 0)], 12, WHT, .5, .5)
        p.stroke([at(-.36, -62, 90), at(.0, -6, 90), at(.34, 58, 90)], 15, INK, .4, .6, dry=.3)
    elif f == 2:
        p.stroke([at(-1.08, -1), at(.15, -13), at(1.24, 1)], 34, INK, .4, .7, dry=.7, tines=3)
        p.stroke([at(-.7, 1), at(.15, -10), at(.95, 0)], 14, COL, .4, .6, dry=.3)
        p.stroke([at(-.42, -70, 90), at(.0, -8, 90), at(.4, 66, 90)], 11, INK, .4, .6, dry=.6)
    elif f == 3:
        p.stroke([at(-.5, -16), at(.4, -22), at(1.3, -4)], 17, INK, .45, .6, dry=.9, tines=3)
        p.stroke([at(-1.0, 16), at(-.2, 9), at(.7, 14)], 10, COL, .4, .6, dry=.5)
        for i in range(5):
            b = a + p.rng.uniform(-.5, .5)
            p.drop(polar(c, b, p.rng.uniform(96, 142)), b, p.rng.uniform(12, 20), p.rng.uniform(5, 8), INK if i % 3 else COL)
    else:
        p.stroke([at(.5, -26), at(.9, -20), at(1.32, -8)], 8, INK, .4, .6, dry=.8)
        p.stroke([at(-1.0, 22), at(-.6, 18), at(-.1, 19)], 6, COL, .4, .6)
        p.stroke([at(.3, 24), at(.6, 24), at(.9, 28)], 4.5, INK, .4, .6)
    return p


BOOK = {"hit": (hit, 5, 2, False)}
