"""깜빡전구: a light bulb that got a stick man's body and has been worried ever since. Its glass says what comes: grey = off,
white with rays = it is about to go, black = burnt out, and it cannot see its own hands. Only the heads are drawn here, standing on
the end of their screw: the head is too heavy for its neck and wobbles on it, so neck, arms and legs are the game's."""
from foebase import *

GLASS = [(-4.6, -10), (-7.2, -14.6), (-14, -21), (-15.2, -30), (-9.4, -38.4), (1, -41), (11.4, -37.6), (15.6, -29), (13.2, -20.4), (7, -14.4), (5, -10)]


def bulb(p, fill, v, k=1.0, wire=True):
    """The head: glass on its screw, whose end is at (0, 0). k = how far it has swollen."""
    form(p, [(-5, -11), (5.4, -11), (5.6, -4.4), (2.6, 0), (-2.2, 0), (-5.2, -4.2)], WHT, 2.8, (0, 1))
    ln(p, [(-6.6, -5), (5.8, -8.2)], 2.3, head=.1, tail=.1)                      # its thread
    ln(p, [(-4.2, -1.4), (5.4, -4)], 2.1, head=.1, tail=.1)
    form(p, [(x * (1 + (k - 1) * min(1, max(0, (-y - 10) / 12))), -10 + (y + 10) * k) for x, y in GLASS], fill)
    if wire:                                        # the wire in the glass, a curl of hair on its brow
        j = [0, .8, -.6][v]
        ln(p, [(-6.4, -31.6), (-4, -35.8 + j), (-1.4, -35), (-2, -31.4), (-.2, -30.6), (2.2, -35.4 - j), (4.8, -35), (4.4, -31), (6.4, -30.6), (8.8, -34 + j)], 1.9, head=.1, tail=.1, n=90)


def rays(p, v, r0, r1, w):
    for i in range(9):
        a = -201 + i * 27.7 + [3, -4, 0][v] + (i % 2) * 3
        q = r1 if i % 2 == 0 else r0 + (r1 - r0) * .6
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        ln(p, [(.4 + c * r0, -26.5 + s * r0), (.4 + c * q, -26.5 + s * q)], w, head=.25, tail=.7)


def off(f, v):
    """No light: it expects the worst"""
    p = pg(52, 48, 21 + v * 3)
    j = [0, .8, -.7][v]
    bulb(p, GRY, v)
    ln(p, [(-4.4, -25.4 + j * .4), (.2, -28.4)], 2.3, head=.3, tail=.3)
    ln(p, [(8.8, -28.6), (13, -25.8 + j * .4)], 2.3, head=.3, tail=.3)
    ln(p, [(.6, -14.4), (3, -16.6), (5.4, -14.8), (8, -16.4)], 2.1, head=.2, tail=.2)
    return p


def lit(f, v):
    """0 it is on, 1 it cannot hold it any more"""
    p = pg(98, 70, 28 + f * 7)
    bulb(p, WHT, v, 1.0 + .08 * f)
    form(p, [(-2.6, -17.4 - f), (1.4, -18.4 - f), (5.4, -17.4 - f), (4.8, -14.4 + f), (1.4, -13.8 + f * 1.2), (-2, -14.4 + f)], INK, .6)      # its teeth
    ln(p, [(-1.8, -16), (4.8, -15.8)], 1.3, WHT, head=.1, tail=.1)
    rays(p, v, 21.5 + f * 2, 28 + f * 9, 3.3 + f * .6)
    return p


def dark(f, v):
    """Burnt out: the last shine on the glass, and what is left of the light"""
    p = pg(52, 66, 42 + f * 7)
    bulb(p, INK, v, wire=False)
    ln(p, [(-10.4, -24.6), (-10, -31), (-5, -35.8)], 2.4, WHT)
    ln(p, [(.6, -14), (3, -16), (5.4, -14.2), (8, -15.8)], 1.9, WHT, head=.2, tail=.2)
    q = -1 if f else 1
    ln(p, [(0, -45), (3 * q, -49), (-2 * q, -53.4), (2.6 * q, -58)], 3.0, head=.3, tail=.6)
    return p


def hand(f, v):
    """Three spread fingers that feel for something, the wrist in the middle of the page"""
    p = pg(20, 10, 73, 10)
    for dx, dy in ((5.6, -5.6), (8.2, -.4), (5.4, 5.0)):
        ln(p, [(-1, 0), (dx, dy)], 2.3, head=.1, tail=.2)
    return p


def flash(f, v):
    """It goes: one hollow splash of light, drawn small (the game lays it as wide as its circle)"""
    p = pg(126, 63, 58 + v, 63)
    p.flare((63 * U, 63 * U), 54 * U, 13, WHT, inner=.56, lw=4.2, rough=.2)
    return p


BOOK = {"bulb": (off, 1, 3, False), "bulb_lit": (lit, 2, 1, False), "bulb_dark": (dark, 2, 1, False), "bulb_hand": (hand, 1, 1, False), "bulb_flash": (flash, 1, 1, False)}
