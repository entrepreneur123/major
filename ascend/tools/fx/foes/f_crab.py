"""옆집꽃게: a wide crab, always seen from the front, one claw far too big for it."""
from foebase import *


def body(f, v):
    """0 as it always is, 1 its claws are stuck. Its legs, its arms and what its eyes stand on are the game's, the claws are drawings of their own"""
    p = pg(90, 50, 30 + f * 5 + v * 17)
    form(p, [(37, -30), (31.5, -24), (27, -14), (15, -7), (0, -5.4), (-15, -7), (-27, -14), (-31.5, -24), (-37, -30), (-28, -36.5), (-14, -42.4), (0, -41), (14, -42.4), (28, -36.5)], sharp=(0, 8))
    wet(p, [(24, -17), (14, -10.4), (0, -8.6), (-14, -10.4), (-24, -17), (-12, -16.4), (0, -15.4), (12, -16.4)])
    if f == 1:
        ln(p, [(-6.6, -22.6), (-2, -25.4), (2, -22.6), (6.6, -25.4)], 3.0, head=.15, tail=.2)
    else:
        ln(p, [(-8, -25), (-1, -22.8), (8, -26.6)], 3.2, head=.2, tail=.25)
    return p


def leg(f, v):
    """one leg: hip (0, 0), knee (16, -5), foot (12, 15). The game lays it between a hip and a foot that stands on the floor"""
    p = pg(46, 14, 60 + v * 9, 24)
    limb(p, [(0, 0), (8, -3.6), (13.4, -5.2), (16.2, -4.2), (15.6, 1.6), (13.6, 8.4), (12, 15)], 3.7)
    return p


def arm(f, v):
    """what a claw (0: it sags) and an eye (1: straight) hang on: from (-15, 0) to (15, 0). The game lays it between two points; pulled long it stays as thick"""
    p = pg(42, 7, 90 + f * 7, 9)
    if f == 0:
        limb(p, [(-15, 0), (-8, 3.6), (0, 5), (8, 3.6), (15, 0)], 4.2)
    else:
        limb(p, [(-15, 0), (0, .5), (15, 0)], 3.8)
    return p


def claw(f, v):
    """the big one: 0 open, 1 shut. It points to the right, the page's middle is its wrist"""
    p = pg(116, 34, 120 + f * 3 + v, 34)
    if f == 0:
        form(p, [(-3, -7), (5, -17), (18, -26), (33, -28), (45, -21), (50, -9), (40, -14), (30, -12), (20.5, -1), (29, 5), (38, 5.6), (46, 2), (44, 11.6), (35, 18), (21, 19), (7, 13.6), (-3, 7)], GRY, sharp=(5, 8, 11))
    else:
        form(p, [(-3, -7), (5, -16), (18, -22), (33, -20.6), (44, -11), (48, 1), (43, 9.6), (34, 15), (21, 16.6), (7, 13), (-3, 7)], GRY, sharp=(5,))
        ln(p, [(20, -2), (28, 1.6), (38, 2.4), (47, 1)], 4.2, head=.3, tail=.02)
    ln(p, [(4.4, -6), (9.6, -12), (18, -16)], 3.4, WHT, .3, .5)
    return p


def pinch(f, v):
    """the small one"""
    p = pg(80, 22, 150 + f * 3 + v, 22)
    if f == 0:
        form(p, [(-2, -5), (5, -12), (15, -16), (25, -13.6), (30, -6), (21, -8.6), (12, 0), (19, 5), (27, 4.4), (24, 11), (15, 12.6), (6, 10), (-2, 5)], GRY, lw=3.4, sharp=(4, 6, 8))
    else:
        form(p, [(-2, -5), (5, -11), (15, -12.4), (24, -7), (27.6, 1), (23, 7.4), (15, 10.6), (6, 9.6), (-2, 5)], GRY, lw=3.4, sharp=(4,))
        ln(p, [(12, -1), (18, 1.2), (27, .8)], 3.4, head=.3, tail=.02)
    return p


BOOK = {"crab": (body, 2, 1, False), "crab_leg": (leg, 1, 3, False), "crab_arm": (arm, 2, 1, False), "crab_claw": (claw, 2, 1, False), "crab_pinch": (pinch, 2, 1, False)}
