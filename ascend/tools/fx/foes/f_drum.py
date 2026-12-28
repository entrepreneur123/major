"""앗뜨거: the man who sells roast sweet potatoes. A fur hat with its flaps down, and in front of him, on two wheels, an oil drum with a
chimney. The drum is the grey thing on him: the game heats it from grey to red. (Cart: its wheels stand on (0, 0); the rest: its middle.)"""
from foebase import *


def head(f, v):
    """Hollow cheeks, stubble, a stub of a match in his mouth. 0 as he is · 1 he blows (his cheeks are full)"""
    p = pg(52, 27, 311 + f * 3 + v, 22)
    if f == 0:
        form(p, [(-10, -5), (-10.4, 3), (-6, 10.4), (1, 13), (7.4, 11), (11.4, 5.4), (12.6, -1), (10.6, -7), (0, -10)], WHT, 3.3)
        ln(p, [(3, 7.6), (7, 7.2), (10.6, 5.4)], 2.2, head=.2, tail=.2)
        limb(p, [(9.6, 6.2), (16.6, 3.6)], 1.9)
        for x, y in ((-1.4, 7.6), (1, 10), (4.8, 10.4)):
            dab(p, x, y, .75)
    else:
        form(p, [(-10, -5), (-10.6, 3), (-7, 10.4), (1, 13.4), (8.4, 13.6), (13.4, 9.4), (14, 3), (11.4, -2), (10.6, -7), (0, -10)], WHT, 3.3)
        dab(p, 14.4, 5.4, 2.0)
        ln(p, [(4, 10.4), (8, 9.8), (10, 6.6)], 2.0, head=.3, tail=.5)
    # the hat: a crown of cloth, a band of fur over the brow, an ear flap
    form(p, [(-13, -5), (-13.6, -13), (-8, -20.4), (1, -22.4), (9.6, -19), (13.4, -11), (12.6, -6)], WHT, 3.3, (0, 6))
    form(p, [(-15.4, -4), (-16.4, -8.6), (-12.6, -11.4), (-8.6, -10), (-4.6, -12.8), (0, -11), (4.4, -13.2), (8.4, -11), (13, -12), (16.4, -8), (14.6, -3.4), (9.6, -4.6), (4.6, -2.4), (0, -4.4), (-5, -2.2), (-10, -3)], GRY, 3.2)
    return p


def flap(f, v):
    """An ear flap of the hat, it hangs from (0, 0) and swings: fur, and a string"""
    p = pg(38, 10, 321 + v, 34)
    form(p, [(-5.6, -1), (-7, 6), (-5.4, 12), (-1.6, 16.6), (3, 14.4), (5.8, 9), (6.2, 2), (4, -2)], GRY, 3.1)
    ln(p, [(-1, 16.4), (.4, 20), (-1.8, 23)], 2.0, head=.1, tail=.4)
    return p


def cart(f, v):
    """The drum on its frame, the handle behind (left), the chimney before it. Three lids with a potato behind each."""
    p = pg(116, 86, 331 + v * 3)
    # chimney: a pipe with a hat, a little crooked
    form(p, [(15.4, -48), (15, -66), (21.4, -67), (22.6, -48)], WHT, 3.2, (0, 1, 2, 3))
    form(p, [(10.6, -68.4), (14, -74), (18.4, -77), (23.4, -74.4), (27, -69), (18, -67.4)], INK, 1.0, (0, 2, 4))
    # the frame: a bar from the handle under the drum, a leg to stand on
    limb(p, [(-47, -33), (-38, -31), (-29, -20), (-20, -14), (28, -14)], 3.8)
    limb(p, [(-49, -33.4), (-43, -32)], 5.4)
    limb(p, [(-24, -15), (-26, -2.4)], 3.4)
    # the drum lies on its side: a round lid at the near end, two hoops
    form(p, [(-24, -47), (-6, -49.4), (14, -49), (27, -46.6), (32.4, -39), (33.4, -30), (30.6, -20), (25, -14.6), (4, -13), (-23, -14.6), (-27.4, -22), (-28.4, -32), (-27, -42)], GRY, 3.7)
    ln(p, [(-11.4, -48), (-13.4, -38), (-13.2, -25), (-11, -14.6)], 2.5, head=.1, tail=.1)
    ln(p, [(16, -48.4), (18, -38), (18, -25), (15.4, -14)], 2.5, head=.1, tail=.1)
    # three little stove doors with a bar to pull them by, and behind the middle one, ajar, what he sells
    for x, w in ((-20.2, 4.4), (25, 4.2)):
        form(p, [(x - w, -38.6), (x + w, -38.8), (x + w, -24), (x - w, -23.8)], WHT, 2.6, (0, 1, 2, 3))
        ln(p, [(x - 2, -28.4), (x + 2.2, -28.4)], 2.2, head=.05, tail=.05)
    form(p, [(-6.6, -40), (10.8, -40), (10.6, -24), (-6.4, -23.8)], INK, 1.6, (0, 1, 2, 3))
    form(p, [(-3.4, -28.6), (.4, -34), (6, -35.6), (9, -32), (5.4, -27.4), (0, -26.4)], WHT, 2.0)
    return p


def wheel(f, v):
    """A wheel with spokes, turned by the way it has rolled"""
    p = pg(28, 14, 341, 14)
    disc(p, 0, 0, 9.4, WHT, 3.4)
    for d in (10, 72, 131):
        a = math.radians(d)
        limb(p, [(-7 * math.cos(a), -7 * math.sin(a)), (7 * math.cos(a), 7 * math.sin(a))], 1.9)
    dab(p, 0, 0, 2.5)
    return p


def fan(f, v):
    """A paper fan on a stick, his fist on (0, 0)"""
    p = pg(72, 28, 351 + v, 22)
    limb(p, [(-3, 0), (8, 0)], 3.4)
    form(p, [(6, -1.6), (9, -10), (16, -14.6), (23, -11.6), (25, -1), (22, 10), (15, 13.6), (8.6, 9), (6, 1.6)], WHT, 3.1)
    for y in (-7.6, 0, 7):
        ln(p, [(9.6, y * .3), (15, y * .7), (20, y)], 1.7, head=.2, tail=.4)
    return p


def potato(f, v):
    """A sweet potato, hot (the game paints it), broken open the second time"""
    p = pg(42, 15, 361 + v, 15)
    form(p, [(-15, 1.4), (-9.6, -5.4), (-1, -7.4), (8, -5.8), (15.4, -1.4), (9.6, 5.4), (0, 7.4), (-9, 5.8)], GRY, 3.0, (0, 4))
    ln(p, [(-7, -1.4), (-3.4, -2.8), (-.6, -2)], 1.9, head=.2, tail=.5)
    ln(p, [(3, 2), (6.4, 1.6), (8.6, -.4)], 1.9, head=.2, tail=.5)
    return p


def steam(f, v):
    """A curl of steam: it goes up, thinner each time"""
    p = pg(22, 24, 371 + f, 6)
    w = (3.0, 2.5, 1.9)[f]
    ln(p, [(-1, 2), (-4.6, -3.4), (-.6, -8), (3.4, -12.4), (0, -17.4 - f)], w, head=.3, tail=.55)
    if f < 2:
        ln(p, [(6.6, -1), (4.4, -5), (7.4, -9.4)], w * .8, head=.3, tail=.6)
    return p


BOOK = {"drum_head": (head, 2, 1, False), "drum_flap": (flap, 1, 1, False), "drum_cart": (cart, 1, 2, False), "drum_wheel": (wheel, 1, 1, False),
        "drum_fan": (fan, 1, 1, False), "drum_potato": (potato, 1, 2, False), "drum_steam": (steam, 3, 1, False)}
