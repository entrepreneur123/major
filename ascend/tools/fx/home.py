"""THE HOME SCREEN'S OWN PICTURES (src/ui/title_screen.gd): the doors that belong to no page of the account. The others are in the
account's book (tools/fx/meta.py), and these three are drawn to stand beside them: the same page, the same weight of line."""
from cardbase import *

WIDE, FULL = 256, 112                              # a page, and how much of it is radius 1: a picture fills its whole box


def flat(fn):
    return (fn, 1, 1, False)


def page(seed):
    return Page(WIDE, WIDE, seed, (WIDE / 2, WIDE / 2), FULL)


def T(p, k=1.0, x=0.0, y=0.0, deg=0.0, kx=1.0):
    return lambda q: at(p, q, x, y, deg, k, kx)


def skins(f, v):
    """a shirt on its hanger"""
    p = page(71)
    t = T(p, 1.0, 0, 8, -4)
    p.stroke(curve(t([(0, -46), (0, -74), (14, -82), (18, -95), (6, -106), (-8, -101), (-10, -91)]), 60), 10, INK, .1, .5, n=60)
    body = [(-28, -62), (-62, -46), (-98, -6), (-68, 20), (-50, 4), (-52, 92), (52, 94), (50, 6), (66, 22), (98, -4), (64, -46), (30, -62), (14, -48), (-12, -48)]
    p.shape(sm(t(body), 7, (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11)), WHT, LW)
    p.poly(sm(t([(-49, 26), (-50, 58), (50, 60), (49, 28)]), 5, (0, 1, 2, 3)), COL)
    p.stroke(t([(-49, 26), (0, 25), (49, 28)]), 6, INK, .1, .1, n=40)
    p.stroke(t([(-50, 58), (0, 58), (50, 60)]), 6, INK, .1, .1, n=40)
    for d in (-1, 1):                              # the hems of its sleeves
        p.poly(sm(t([(d * 98, -6), (d * 67, 21), (d * 58, 10), (d * 88, -18)]), 5, (0, 1, 2, 3)), COL)
        p.stroke(t([(d * 88, -18), (d * 58, 11)]), 6, INK, .1, .1, n=30)
        p.stroke(t([(d * 98, -6), (d * 67, 21)]), LW, INK, .1, .1, n=30)
    p.stroke(curve(t([(-28, -62), (-14, -46), (0, -41), (16, -46), (30, -62)]), 50), 8, INK, .1, .1, n=50)
    return p


def codex(f, v):
    """an open book, somebody in it"""
    p = page(72)
    t = T(p, 1.0, 0, 4)
    p.shape(sm(t([(-104, -56), (-104, 72), (0, 88), (104, 72), (104, -56), (0, -40)]), 6, (0, 1, 2, 3, 4, 5)), COL, LW)
    p.shape(sm(t([(0, -52), (-24, -72), (-60, -78), (-92, -70), (-92, 56), (-60, 48), (-24, 54), (0, 74)]), 8, (0, 3, 4, 7)), WHT, LW * .8)
    p.shape(sm(t([(0, -52), (24, -72), (60, -78), (92, -70), (92, 56), (60, 48), (24, 54), (0, 74)]), 8, (0, 3, 4, 7)), WHT, LW * .8)
    # a slime on the left leaf, what one knows of it on the right one
    p.shape(sm(t([(-78, 22), (-76, -8), (-62, -30), (-46, -36), (-30, -28), (-18, -4), (-16, 26), (-46, 30)]), 7), INK, 0)
    for x in (-54, -36):
        p.blot(t([(x, -8)])[0], 6.5, WHT, .1)
    for y, a, b in ((-44, 22, 72), (-20, 20, 74), (4, 22, 62), (28, 20, 52)):
        p.stroke(t([(a, y + 6), ((a + b) / 2, y - 1), (b, y - 3)]), 8, INK, .2, .5, n=30)
    p.shape(sm(t([(70, -76), (88, -74), (88, -30), (79, -42), (70, -32)]), 5, (0, 1, 2, 3, 4)), COL, 5)
    return p


def gear(f, v):
    """a cog wheel, cut by hand"""
    p = page(73)
    q = []
    keep = []
    for i in range(8):
        a = TAU * (i + .1) / 8
        for u, r in ((-.27, 70), (-.19, 98), (.17, 100), (.26, 71)):
            keep.append(len(q))
            q.append((math.cos(a + u) * r, math.sin(a + u) * r))
    p.shape(sm(at(p, q), 5, keep), COL, LW)
    p.shape(sm(at(p, [(math.cos(a) * 34, math.sin(a) * 33) for a in np.linspace(0, TAU, 9, endpoint=False)]), 8), WHT, LW)
    p.stroke(at(p, ring_pts((0, 0), 56, 170, 262, 1, 9)), 9, WHT, .4, .5, .08, n=50)
    return p


BOOK = {"skins": flat(skins), "codex": flat(codex), "gear": flat(gear)}
