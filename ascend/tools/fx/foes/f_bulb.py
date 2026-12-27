"""깜빡전구: a light bulb that got a stick man's body and has been worried ever since. Its glass says what comes: grey = off,
white with rays = it is about to go, black = burnt out, and it cannot see its own hands. (Its legs are the game's: they walk.)"""
from foebase import *

GLASS = [(-4.6, -41), (-7.2, -45.6), (-14, -52), (-15.2, -61), (-9.4, -69.4), (1, -72), (11.4, -68.6), (15.6, -60), (13.2, -51.4), (7, -45.4), (5, -41)]
NECK = (0, -31.5)


def bulb(p, fill, v, k=1.0, wire=True):
    """The head: glass on its screw. k = how far it has swollen."""
    form(p, [(-5, -42), (5.4, -42), (5.6, -35.4), (2.6, -31), (-2.2, -31), (-5.2, -35.2)], WHT, 2.8, (0, 1))
    ln(p, [(-6.6, -36), (5.8, -39.2)], 2.3, head=.1, tail=.1)                    # its thread
    ln(p, [(-4.2, -32.4), (5.4, -35)], 2.1, head=.1, tail=.1)
    form(p, [(x * (1 + (k - 1) * min(1, max(0, (-y - 41) / 12))), -41 + (y + 41) * k) for x, y in GLASS], fill)
    if wire:                                        # the wire in the glass, a curl of hair on its brow
        j = [0, .8, -.6][v]
        ln(p, [(-6.4, -62.6), (-4, -66.8 + j), (-1.4, -66), (-2, -62.4), (-.2, -61.6), (2.2, -66.4 - j), (4.8, -66), (4.4, -62), (6.4, -61.6), (8.8, -65 + j)], 1.9, head=.1, tail=.1, n=90)


def rays(p, v, r0, r1, w):
    for i in range(9):
        a = -201 + i * 27.7 + [3, -4, 0][v] + (i % 2) * 3
        q = r1 if i % 2 == 0 else r0 + (r1 - r0) * .6
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        ln(p, [(.4 + c * r0, -57.5 + s * r0), (.4 + c * q, -57.5 + s * q)], w, head=.25, tail=.7)


def body(f, v):
    p = pg([64, 98, 98, 78, 78][f], [80, 98, 98, 94, 94][f], 21 + f * 7 + v * 3)
    j = [0, .8, -.7][v]
    if f == 0:                                      # it wrings its hands
        limb(p, [(0, -32), (-1.2, -24), (0, -16)], 3.6)
        limb(p, [(-.4, -30), (-9, -26.5), (-3, -21.6 + j), (7.4, -23.6)], 2.9)
        limb(p, [(.4, -30), (10.6, -29), (12, -24.4), (6, -20.8 - j)], 2.9)
        bulb(p, GRY, v)
        ln(p, [(-4.4, -56.4 + j * .4), (.2, -59.4)], 2.3, head=.3, tail=.3)      # brows that expect the worst
        ln(p, [(8.8, -59.6), (13, -56.8 + j * .4)], 2.3, head=.3, tail=.3)
        ln(p, [(.6, -45.4), (3, -47.6), (5.4, -45.8), (8, -47.4)], 2.1, head=.2, tail=.2)
    elif f in (1, 2):                               # stiff as a poker, filled with light
        h = f - 1
        limb(p, [(0, -32), (0, -16)], 3.6)
        limb(p, [(-.4, -30), (-8, -27 - h * 2), (-15 - h * 3, -19 - h * 10 + j)], 2.9)
        limb(p, [(.4, -30), (8, -27 - h * 2), (15 + h * 3, -19 - h * 10 - j)], 2.9)
        bulb(p, WHT, v, 1.0 + .08 * h)
        form(p, [(-2.6, -48.4 - h), (1.4, -49.4 - h), (5.4, -48.4 - h), (4.8, -45.4 + h), (1.4, -44.8 + h * 1.2), (-2, -45.4 + h)], INK, .6)      # its teeth
        ln(p, [(-1.8, -47), (4.8, -46.8)], 1.3, WHT, head=.1, tail=.1)
        rays(p, v, 21.5 + h * 2, 28 + h * 9, 3.3 + h * .6)
    else:                                           # burnt out: it feels its way
        h = f - 3
        limb(p, [(-1, -32), (0, -24), (0, -16)], 3.6)
        hands = ((23, -34 + h * 9 + j), (22, -21 - h * 11 - j))
        limb(p, [(-.6, -30), (10, -31 + h * 5), hands[0]], 2.9)
        limb(p, [(-.4, -29), (10, -22 - h * 5), hands[1]], 2.9)
        for x, y in hands:                          # spread fingers
            for dx, dy in ((4.4, -4.4), (6, -.4), (4, 3.8)):
                ln(p, [(x - 1, y), (x + dx, y + dy)], 2.2, head=.1, tail=.25)
        bulb(p, INK, v, wire=False)
        ln(p, [(-10.4, -55.6), (-10, -62), (-5, -66.8)], 2.4, WHT)               # the last shine on the glass
        ln(p, [(.6, -45), (3, -47), (5.4, -45.2), (8, -46.8)], 1.9, WHT, head=.2, tail=.2)
        q = -1 if h else 1                          # what is left of the light
        ln(p, [(0, -76), (3 * q, -80), (-2 * q, -84.4 + j), (2.6 * q, -89)], 3.0, head=.3, tail=.6)
    return p


def flash(f, v):
    """It goes: one hollow splash of light, drawn small (the game lays it as wide as its circle)"""
    p = pg(126, 63, 58 + v, 63)
    p.flare((63 * U, 63 * U), 54 * U, 13, WHT, inner=.56, lw=4.2, rough=.2)
    return p


BOOK = {"bulb": (lambda f, v: body(0, v), 1, 3, False), "bulb_lit": (lambda f, v: body(1 + f, v), 2, 1, False),
        "bulb_dark": (lambda f, v: body(3 + f, v), 2, 1, False), "bulb_flash": (flash, 1, 1, False)}
