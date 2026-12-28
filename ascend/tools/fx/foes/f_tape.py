"""출입금지: the man of the neighbourhood watch. A peaked cap, a moustache, a belly in a striped vest, a baton and a big roll of tape; and what
he puts up with it: cones and the tape itself. (Body: feet on (0, 0); cap, roll, baton: the middle or the fist; cone: it stands on (0, 0).)"""
from foebase import *


def belly(p, dx, dy, j, sway=0.0):
    form(p, [(-15 + dx, -47 + dy), (-20.6, -34), (-22, -21 + j), (-16, -12.4), (-3, -9.6), (12, -10.6), (22 + sway, -17), (26 + sway, -27 - j), (21.6 + dx * .6, -39 + dy * .6), (13 + dx, -48.6 + dy), (0 + dx, -51.6 + dy)], WHT)
    # the vest: open over the belly, two bands that shine
    form(p, [(-15 + dx, -46.6 + dy), (-20.4, -34), (-21.8, -21.6 + j), (-15.6, -13.6), (-5.4, -11.4), (-1.6, -20), (-1.4, -33), (1.4 + dx, -46 + dy), (-6 + dx, -50 + dy)], GRY, 3.0, (4, 7))
    ln(p, [(-20, -31.4), (-10, -29.6), (-2.4, -30)], 4.4, WHT, .05, .05)
    ln(p, [(-20.6, -22), (-11, -19.8), (-3, -20.2)], 4.4, WHT, .05, .05)
    ln(p, [(7, -14.6), (14, -14.8), (20.6 + sway, -19)], 2.3, head=.3, tail=.5)                       # his belt has lost
    dab(p, 13.4, -29.4, 1.3)


def body(f, v):
    """0 on his feet, belly out · 1 at a run: he leans back from it, it goes ahead of him"""
    p = pg(76, 62, 511 + f * 5 + v)
    j = (0, .8)[v]
    if f == 0:
        belly(p, 0, 0, j)
    else:
        belly(p, -6, 1.6, j, 3.4)
    return p


def head(f, v):
    """Cap, nose, moustache. 0 stern · 1 he blows his whistle, his cheeks are two balls"""
    p = pg(60, 27, 521 + f * 3 + v, 22)
    if f == 0:
        form(p, [(-10.6, -4), (-11, 4), (-6.4, 11), (1, 13), (8, 10.6), (11.4, 4), (11.4, -4), (0, -8)], WHT, 3.3)
    else:
        form(p, [(-10.6, -4), (-11.6, 4), (-7, 11.6), (0, 14), (8, 14.4), (14, 9.4), (13.6, 2.6), (11.4, -4), (0, -8)], WHT, 3.3)
        ln(p, [(4.4, 5.8), (2.6, 9.4), (5.6, 12)], 2.0, head=.3, tail=.5)
        form(p, [(13, 5.4), (19, 4), (23.4, 6), (23, 11), (17.6, 11.6), (13.6, 9.4)], INK, .9)
        dab(p, 20, 7.8, 1.3, WHT)
    # nose and moustache
    form(p, [(8.6, -2.6), (13.4, -2), (15.6, 1.4), (12.6, 4), (8.2, 3)], WHT, 2.6)
    form(p, [(13.8, 4.6), (9, 3.2), (3, 4), (-2.4, 8), (3.6, 9), (8.4, 7.2), (12, 9.4), (17.6, 9)], INK, .7, (3, 5, 7))
    # the cap: a crown that is too big, a badge, a black peak
    form(p, [(-12, -4.6), (-15.6, -13), (-11, -19.4), (0, -21.6), (11.4, -20), (15, -13.4), (11.8, -5.6), (0, -6.8)], WHT, 3.4, (0, 6))
    form(p, [(-12.6, -3.4), (-13, -8.2), (0, -10.4), (12.4, -8.8), (12.6, -4.4), (0, -5.6)], INK, .9, (0, 1, 3, 4))
    form(p, [(9.6, -7.6), (16.6, -6.6), (22.4, -2.4), (15.6, -2.4), (9, -3.6)], INK, .9, (2,))
    dab(p, 3.6, -14.6, 2.6)
    return p


def rod(f, v):
    """His baton that lights up: a black grip, a grey glass (red when he means it)"""
    p = pg(80, 12, 531, 12)
    form(p, [(8, -4.8), (27, -5), (32.4, -.4), (27, 4.6), (8, 4.6)], GRY, 3.2)
    p.stroke(P(p, [(-6, 0), (9, 0)]), 7.4 * U, INK, press=[(0, .85), (.5, .95), (1, 1)], n=30)
    ln(p, [(12, -1.2), (19, -1.6), (25, -1.2)], 2.0, WHT, .2, .3)
    return p


def roll(f, v):
    """The roll of tape, seen from the side: it turns as he runs"""
    p = pg(36, 18, 541, 18)
    disc(p, 0, 0, 13, WHT, 3.4)
    for d in range(0, 360, 60):
        a, b = math.radians(d), math.radians(d + 30)
        form(p, [(6 * math.cos(a), 6 * math.sin(a)), (11.8 * math.cos(a), 11.8 * math.sin(a)), (12.2 * math.cos((a + b) / 2), 12.2 * math.sin((a + b) / 2)), (11.8 * math.cos(b), 11.8 * math.sin(b)), (6 * math.cos(b), 6 * math.sin(b))], INK, .3, (0, 1, 3, 4))
    disc(p, 0, 0, 4.6, WHT, 2.8)
    return p


def cone(f, v):
    """A traffic cone that has seen something: a dent, a tip that leans"""
    p = pg(42, 36, 551 + v * 3, 8)
    form(p, [(-14.6, -2.6), (-13, -5.4), (13.4, -5.2), (15, -2), (13.6, 2.6), (-13.6, 2.8)], INK, 1.2, (0, 3))
    form(p, [(-10, -4.4), (-6, -16.4), (-2.8 + v, -28), (2.4 + v, -28.4), (5.6, -16.6), (10, -4.4)], WHT, 3.2, (0, 2, 3, 5))
    wet(p, [(-7.2, -10.4), (-5, -17.6), (4.8, -17.8), (7, -10.8), (0, -9.6)], INK, (0, 1, 2, 3))
    return p


def band(f, v):
    """100 px of the tape: it is stretched from cone to cone. Two edges and black bars across"""
    p = pg(112, 10, 561, 10)
    form(p, [(-50, -5.4), (0, -5), (50, -5.4), (50, 5.4), (0, 5.2), (-50, 5.4)], WHT, 2.4, (0, 2, 3, 5))
    for x in range(-42, 46, 17):
        wet(p, [(x - 2, 5), (x + 4.6, -5), (x + 11, -5), (x + 4.4, 5)], INK, (0, 1, 2, 3))
    return p


BOOK = {"tape": (body, 2, 2, False), "tape_head": (head, 2, 1, False), "tape_rod": (rod, 1, 1, False), "tape_roll": (roll, 1, 1, False),
        "tape_cone": (cone, 1, 2, False), "tape_band": (band, 1, 1, False)}
