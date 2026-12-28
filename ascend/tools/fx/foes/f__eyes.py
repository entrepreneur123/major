"""The eyes every enemy may have (Kit.eyes_on). Drawn 20 px wide, the game makes them as small as they are needed.
eye = a dot of ink; eye_light = the same in white, for a face that is dark (a mask, iron, a burnt bulb). No balls with rings and
pupils: on twenty bodies at once those are what makes a field restless."""
from foebase import *


def lids(p, f, col):
    if f == 2:
        ln(p, [(-9, -1), (0, 4), (9, -1)], 4.6, col, head=.2, tail=.2)
    elif f == 3:
        ln(p, [(-7.5, -7.5), (7, 0)], 4.8, col, head=.2, tail=.08)
        ln(p, [(7, 0), (-7.5, 7.5)], 4.8, col, head=.08, tail=.2)


def eye(f, v):
    """0 open, 1 cross (a brow lies on it), 2 shut, 3 squeezed, 4 half asleep, 5 startled"""
    p = pg(32, 16, 90 + f * 3 + v, 16)
    if f in (0, 5):
        p.blot(P(p, [(0, 0)])[0], (5.6 if f == 0 else 6.6) * U, INK, .05, 1.2)
    elif f == 1:                                      # (the near eye: its brow falls towards the front)
        p.blot(P(p, [(0, 2.4)])[0], 5.2 * U, INK, .05)
        form(p, [(-10, -9), (0, -7.5), (10, -2.5), (9, 1), (0, -2.5), (-10, -5)], INK, .6)
    elif f == 4:
        form(p, [(-8.6, -2.6), (0, -3.2), (8.6, -2.6), (5.6, 3.6), (0, 5.4), (-5.6, 3.6)], INK, .4, (0, 2))
    lids(p, f, INK)
    return p


def light(f, v):
    """the same six, white"""
    p = pg(32, 16, 90 + f * 3 + v, 16)
    if f in (0, 5):
        p.blot(P(p, [(0, 0)])[0], (6.6 if f == 0 else 8.0) * U, WHT, .05, 1.15)
    elif f in (1, 4):
        q = [(-8.4, -5), (0, -2.4), (8, 1.4), (4.6, 6), (-2, 6.6), (-7, 2.6)] if f == 1 else [(-8.6, -2), (0, -2.6), (8.6, -2), (5.6, 4), (0, 6), (-5.6, 4)]
        p.poly(sm(P(p, q), 8, (0, 2)), WHT)
    lids(p, f, WHT)
    return p


BOOK = {"eye": (eye, 6, 2, False), "eye_light": (light, 6, 2, False)}
