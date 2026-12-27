"""냄비머리: a stick man who went to war with what the kitchen had: a dented pot over his head, its handle sticking out behind, and the
big knife. Head, pot and knife are laid on the Rig's bones (src/enemies/grunt.gd): (0, 0) = the middle of the head, or the fist."""
from foebase import *


def head(f, v):
    """What looks out from under the pot: a chin and a mouth. 0 grim · 1 the mouth open (he strikes, he is struck)"""
    p = pg(40, 20, 21 + f * 3 + v, 20)
    form(p, [(12.4, -2), (11, 6.5), (4.5, 12), (-4, 12), (-10.8, 6.5), (-12.2, -2), (-8, -10), (0, -12.4), (8.4, -10)])
    if f == 0:
        ln(p, [(1.5, 8.2), (5, 7.4), (8.2, 8)], 2.0, head=.3, tail=.3)
    else:
        p.blot(P(p, [(5, 7.6)])[0], 2.7 * U, INK, .08, 1.15)
    return p


def pot(f, v):
    """A saucepan upside down: its flat bottom is the top, a thick rim, a dent in the front of it, the long handle out behind."""
    p = pg(116, 32, 31 + v * 3, 12)
    # the handle: from the wall just over the rim, back and a little up, a hole at its end to hang it by
    form(p, [(-15, -3.2), (-30, -7.4), (-46, -13.4), (-51, -13.2), (-51.6, -18), (-46, -20), (-30, -13.4), (-15, -9)], INK, .8, (0, 7))
    p.blot(P(p, [(-46.6, -16.4)])[0], 1.9 * U, WHT, .06)
    form(p, [(18, -1), (18, -7.4), (15.4, -10), (17, -13), (15.4, -18.6), (10, -20.4), (0, -21), (-11.6, -20.2), (-15.6, -17), (-17.6, -1), (0, 1)], GRY, sharp=(0, 9))
    ln(p, [(14.6, -10), (11.4, -10.2), (9, -12.4)], 2.3, head=.1, tail=.6)
    ln(p, [(-11.8, -16), (-12.8, -11), (-12.6, -6)], 3.0, WHT, .4, .4)
    # the rim: rolled, wider than the wall
    form(p, [(20.2, -1.8), (19.6, 2.2), (8, 3.4), (-8, 3.5), (-19.4, 2.2), (-20, -1.8), (-8, -.6), (8, -.7)], WHT, 3.2, (0, 1, 4, 5))
    return p


def knife(f, v):
    """The big kitchen knife, as long as a sword on him. The fist is on (0, 0), it points right, its edge is below."""
    p = pg(108, 15, 41 + v, 15)
    form(p, [(6, -4), (26, -4.8), (38, -2.8), (46, 1.4), (38, 5.2), (26, 7.4), (12, 8), (6, 7.6)], WHT, 3.3, (0, 3, 7))
    ln(p, [(12, -.2), (23, -.9), (32, -.1)], 1.9, GRY, .3, .6)
    p.stroke(P(p, [(-10.5, .4), (-3, 0), (7, 0)]), 7.8 * U, INK, press=[(0, .82), (.14, 1), (.6, .8), (1, .95)], n=40)
    for x in (-6.4, -1.2):
        p.blot(P(p, [(x, .3)])[0], .9 * U, WHT, .05)
    return p


BOOK = {"grunt_head": (head, 2, 1, False), "grunt_pot": (pot, 1, 2, False), "grunt_knife": (knife, 1, 1, False)}
