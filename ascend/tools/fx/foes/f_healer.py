"""약장수: a stick man bent double under a chest of drawers with a flag on it. The chest is a thing of its own: it sways behind
him as he walks, and when he is tired it stands on the floor and he leans on it. (His legs are the game's while he walks.)"""
from foebase import *


def hat(p, x, y, deg=0.0, k=1.0, j=0.0):
    form(p, [(-18, 2.4), (-9.6, -4.6), (-1.6, -13), (2.6, -13), (9.4, -5), (18.4, 1.8 + j), (9, 3.4), (-8, 4)], WHT, 3.2, (0, 5), x=x, y=y, deg=deg, k=k)
    ln(p, [(-1, -9.6), (-5, -4), (-10, .2)], 1.8, head=.2, tail=.5, x=x, y=y, deg=deg, k=k)
    ln(p, [(2, -9), (3.6, -4), (3.4, .4)], 1.8, head=.2, tail=.5, x=x, y=y, deg=deg, k=k)


def head(p, x, y, v, deg=0.0):
    """A nose like a pear, and a whisker as long as his face"""
    j = [0, 1.0][v]
    form(p, [(-8.4, -4), (-5, -10), (3, -10.6), (8.2, -6), (8.4, 1), (5.6, 6.4), (0, 8), (-6.6, 5)], WHT, 3.1, x=x, y=y, deg=deg)
    ln(p, [(8.4, 4), (12.6, 5.4), (15, 10), (14, 15.6), (17, 19.4 - j)], 2.7, head=.3, tail=.6, x=x, y=y, deg=deg)
    form(p, [(6.6, -3.2), (11.6, -3.6), (15.4, .2), (13.6, 4.2), (8.4, 4.4), (5.4, 1.2)], WHT, 2.5, x=x, y=y, deg=deg)


def man(f, v):
    p = pg(92, 88, 31 + f * 5 + v)
    j = [0, .8][v]
    if f == 0:                                      # under way: a fist on the strap
        limb(p, [(-3, -18), (-2, -27), (3, -37)], 3.8)
        limb(p, [(1.4, -34), (-8, -39), (-14, -36)], 2.6)
        limb(p, [(1, -33), (6, -24), (14, -26 + j)], 3.0)
        head(p, 7, -48, v)
        hat(p, 5.4, -59, 4, j=j)
    elif f == 1:                                    # he takes aim: the bottle is up behind his hat (the game puts it in his hand)
        limb(p, [(-3, -18), (-5, -27), (-4, -38)], 3.8)
        limb(p, [(-5, -33), (4, -27), (13, -30 + j)], 3.0)
        limb(p, [(-5, -34), (-18, -34), (-28, -45), (-28, -59 + j)], 3.0)
        head(p, -1.6, -48, v, -12)
        hat(p, -5, -58.6, -12, j=j)
    elif f == 2:                                    # thrown: he is still pointing after it
        limb(p, [(-3, -18), (1, -26), (7, -33)], 3.8)
        limb(p, [(4, -29), (14, -24), (27, -26 + j)], 3.0)
        limb(p, [(4, -30), (-4, -24), (-11, -28)], 3.0)
        head(p, 13, -43.6, v, 10)
        hat(p, 13, -54.6, 15, j=j)
    else:                                           # worn out: he sits against the chest and fans himself with the hat
        h = f - 3
        limb(p, [(-8, -3), (-11, -13), (-9, -25)], 3.8)
        limb(p, [(-8, -3), (0, -12 - j), (7, -2), (12, -2)], 3.4)
        limb(p, [(-8, -3), (6, -3), (19, -1.6)], 3.4)
        limb(p, [(-9.6, -20), (-17, -15), (-19, -5)], 3.0)
        limb(p, [(-9.6, -20), (0, -16), (13, -19 - h * 5)], 3.0)
        head(p, -7.4, -35, v, -14)
        for a, b in (((-14, -43), (-16.6, -48.6)), ((-10.4, -45), (-11, -51)), ((-7, -45.4), (-5, -51))):      # three hairs, all he has
            ln(p, [a, ((a[0] + b[0]) / 2 - 1, (a[1] + b[1]) / 2), b], 2.1, head=.2, tail=.4)
        hat(p, 21 + h * 3, -19 - h * 8, 74 - h * 40, .82, j)
        o = [(4, -53 - h * 2), (6.4, -48.4 - h * 2), (4.6, -45.4 - h * 2), (1.6, -47.6 - h * 2)]
        form(p, o, WHT, 1.9, (0,))                  # a drop of sweat
    return p


def pack(f, v):
    """The chest, its feet at (0, 0): six drawers, two bottles, and a flag that says what he sells"""
    p = pg(62, 92, 55 + v)
    j = [0, 2.2][v]
    limb(p, [(-8, -50), (-9.4, -86)], 2.6)
    form(p, [(-9.4, -86), (-19, -88 + j), (-26, -84.4 - j), (-25, -73.6 - j), (-18, -76.6 + j), (-9, -73.6)], WHT, 2.8, (0, 2, 3, 5))
    ln(p, [(-20.8, -80.6), (-13.8, -80.8)], 2.9, head=.1, tail=.1)
    ln(p, [(-17.2, -84.4), (-17.4, -77)], 2.9, head=.1, tail=.1)
    form(p, [(-2.6, -50), (-3, -57.6), (-.8, -60), (-.8, -65), (3, -65), (3.2, -60), (5.4, -57.4), (5, -50)], WHT, 2.8, (3, 4))
    form(p, [(6.4, -50), (6, -56), (8, -58), (8, -61.4), (11, -61.4), (11, -58), (12.6, -56), (12.2, -50)], INK, 1.4, (3, 4))
    form(p, [(-13.4, -52), (0, -53), (13.6, -51.6), (14.6, -26), (13.6, -2), (0, -1), (-13.8, -2.4), (-14.4, -27)], GRY, 3.6, (0, 2, 4, 6))
    for y in (-36.4, -19.4):
        ln(p, [(-13.6, y - .4), (0, y - 1), (13.6, y)], 2.3, head=.1, tail=.1)
    ln(p, [(.4, -51), (-.4, -27), (.4, -3)], 2.3, head=.1, tail=.1)
    for x in (-6.8, 7):
        for y in (-43.6, -27.4, -10.4):
            dab(p, x, y, 1.9)
    return p


def jug(f, v):
    """A gourd with a stopper, its middle at (0, 0)"""
    p = pg(30, 18, 66 + v, 18)
    form(p, [(-2, -8.6), (-2.2, -12), (2.2, -12), (2, -8.6)], INK, .8, (0, 1, 2, 3))
    form(p, [(-1.6, -9), (-4.8, -6), (-3, -1.6), (-7.4, 2.4), (-6, 8.6), (0, 10.4), (6.2, 8.4), (7.4, 2.4), (3, -1.6), (4.8, -6), (1.6, -9)], WHT if f == 0 else GRY, 2.8)
    ln(p, [(-4.4, 5), (-3.6, 2), (-1.6, .8)], 1.8, INK if f == 0 else WHT, head=.3, tail=.4)
    return p


def plus(f, v):
    """It does you good: a cross slapped down in two strokes"""
    p = pg(22, 11, 77 + v * 3, 11)
    a = [4, -9, 14][v]
    ln(p, [(-7.4, .4), (7.6, -.4)], 5.0, head=.14, tail=.2, deg=a)
    ln(p, [(-.2, -7.6), (.4, 7.4)], 5.0, head=.14, tail=.2, deg=a)
    return p


BOOK = {"healer": (man, 5, 2, False), "healer_pack": (pack, 1, 2, False), "healer_jug": (jug, 2, 1, False), "healer_plus": (plus, 1, 3, False)}
PEEK = {"healer": {0: (9.6, -50, 0, 3.8, 4), 1: (0, -51, 0, 3.8, 1), 2: (15.8, -45.4, 0, 3.8, 4), 3: (-5.4, -38, 0, 3.8, 2), 4: (-5.4, -38, 0, 3.8, 2)}}
