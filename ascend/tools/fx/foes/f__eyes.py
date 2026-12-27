"""The eyes every enemy may have (Kit.eyes_on). Drawn 20 px wide, the game makes them as small as they are needed."""
from foebase import *


def eye(f, v):
    """0 open (its pupil is put in by the game), 1 cross (a brow lies on it), 2 shut, 3 squeezed, 4 half asleep, 5 startled"""
    p = pg(32, 16, 90 + f * 3 + v, 16)
    if f in (0, 1, 4, 5):
        g = 1.12 if f == 5 else 1.0
        p.blot(P(p, [(.4, .5)])[0], 9.9 * g * U, INK, .05)
        p.blot(P(p, [(0, 0)])[0], 6.9 * g * U, WHT, .05)
    if f == 1:                                      # (the near eye: its brow falls towards the front)
        form(p, [(-11, -9.5), (0, -9), (11, -2.5), (10, 1.5), (0, -2.5), (-10, -5)], INK, .6)
    elif f == 4:
        form(p, [(-10.5, -1), (-8, -8), (0, -10.5), (8, -8), (10.5, -1), (0, .6)], INK, .4, (0, 4))
    elif f == 2:
        ln(p, [(-9, -1), (0, 4), (9, -1)], 4.6, head=.2, tail=.2)
    elif f == 3:
        ln(p, [(-7.5, -7.5), (7, 0)], 4.8, head=.2, tail=.08)
        ln(p, [(7, 0), (-7.5, 7.5)], 4.8, head=.08, tail=.2)
    return p


BOOK = {"eye": (eye, 6, 2, False)}
