"""으악거미: a spider who knits. A big round behind in a jumper of her own make, a bobble hat, a small worried face; the eight legs are the
game's, and each has a sock on. (Body: the middle of her behind is over (0, 0), which is the floor; hat and sock: where they are put on.)"""
from foebase import *


def body(f, v):
    """0 on her way · 1 she spins: her behind goes up, her face to the floor · 2 on her back? no: flat, all her legs out"""
    p = pg(86, 70, 911 + f * 5 + v)
    j = (0, .8)[v]
    if f == 0:
        b, h, a = (-9, -33), (21, -25), -8
    elif f == 1:
        b, h, a = (-7, -42), (18, -21), -34
    else:
        b, h, a = (-9, -22), (22, -17), 6
    # the jumper: a ball, a zigzag knitted into it, a hem
    o = [(-22, 1), (-20, -12), (-10, -20 - j), (4, -20.6 - j), (16, -13), (20.6, -1), (17, 11), (6, 18), (-8, 18.6), (-18, 12)]
    q = dict(x=b[0], y=b[1], deg=a)
    form(p, o, GRY, 3.7, **q)
    z = [(-19, 1.6), (-13.6, -5), (-8, 2), (-2.4, -5.6), (3.4, 1.4), (9, -5.6), (13.6, .4)]
    for s in range(len(z) - 1):
        limb(p, [z[s], z[s + 1]], 3.1, WHT, **q)
    ln(p, [(14.6, -13), (12.6, -1), (14, 11)], 2.4, head=.15, tail=.15, **q)
    ln(p, [(-13, 12), (-4, 14.6), (6, 13)], 2.2, head=.3, tail=.4, **q)
    ln(p, [(-20.6, -1), (-24.6, -3.6), (-26, -1)], 2.6, head=.1, tail=.3, **q)
    # her face, and two little fangs
    x, y = h
    form(p, [(x - 9.4, y + 1), (x - 8, y - 7), (x, y - 10.4), (x + 8.6, y - 7), (x + 11, y + .6), (x + 7.4, y + 8), (x - 1, y + 9.6), (x - 7.4, y + 6.6)], WHT, 3.3)
    form(p, [(x + 2.4, y + 7.6), (x + 5.6, y + 7), (x + 4.4, y + 13)], INK, .8, (2,))
    form(p, [(x + 7, y + 6.6), (x + 9.8, y + 5), (x + 9.8, y + 11)], INK, .8, (2,))
    return p


def hat(f, v):
    """Her bobble hat, the middle of its rim on (0, 0)"""
    p = pg(40, 29, 931, 7)
    disc(p, -4.4, -18.6, 5.4, WHT, 2.8)
    form(p, [(-10.4, -1.4), (-11, -8), (-6, -14), (2, -14.6), (8.8, -9.6), (10.4, -2)], WHT, 3.0, (0, 5))
    for x in (-5.4, .2, 5.4):
        ln(p, [(x - 1, -12), (x, -6)], 1.9, head=.2, tail=.3)
    form(p, [(-12.6, -3), (0, -5.4), (12.4, -3.4), (12.6, 1.4), (0, -.4), (-12, 2)], GRY, 2.8, (0, 2, 3, 5))
    return p


def sock(f, v):
    """A sock on the end of a leg, its heel on (0, 0), the toe to the right"""
    p = pg(26, 14, 941, 8)
    form(p, [(-3.8, -8), (2.6, -8), (3, -3.6), (7.6, -1.6), (7.4, 2.2), (-2, 2.6), (-4.4, -1)], WHT, 2.5, (0, 1))
    return p


def ball(f, v):
    """The ball of yarn at the end of a thread that has been thrown"""
    p = pg(30, 15, 951, 15)
    disc(p, 0, 0, 8.6, WHT, 3.0)
    ln(p, [(-6.4, -2.6), (0, -6.4), (6, -3.4)], 1.9, head=.2, tail=.3)
    ln(p, [(-7, 2), (0, -2), (7, 1)], 1.9, head=.2, tail=.3)
    ln(p, [(-4.6, 6), (1, 2), (6.6, 4)], 1.9, head=.2, tail=.3)
    return p


BOOK = {"spider": (body, 3, 1, False), "spider_hat": (hat, 1, 1, False), "spider_sock": (sock, 1, 1, False), "spider_ball": (ball, 1, 1, False)}
