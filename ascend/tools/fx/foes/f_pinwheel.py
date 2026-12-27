"""바람개비: a paper pinwheel hopping on its stick, a small face where the pin should be. The wheel, the face and the gusts are
drawings of their own: the game turns the first, and bends the stick."""
from foebase import *

R = 27.5


def vane(p, deg, j=0.0):
    """One of the four: a corner of the sheet folded over to the middle. Its edge is straight, its back is grey."""
    form(p, [(0, 0), (R * .5, -1.6), (R, -1.2 + j), (R * .93, R * .3), (R * .66, R * .53 + j), (R * .3, R * .42)], WHT, 3.3, (0, 2), deg=deg)
    wet(p, [(2, 1), (R * .5, R * .1), (R * .82, R * .16), (R * .72, R * .35), (R * .5, R * .37), (R * .24, R * .28)], GRY, (0, 2), deg=deg)
    ln(p, [(3, 1), (R * .45, R * .06), (R * .8, R * .17)], 1.9, head=.1, tail=.6, deg=deg)


def wheel(f, v):
    """0-3 the same wheel a quarter of the way to the next vane on each time (so its heavy side stays below), 4-5 a blur"""
    p = pg(72, 36, 40 + f * 5 + v, 36)
    if f < 4:
        for i in range(4):
            vane(p, f * 22.5 + i * 90, [0, .8, -.7, .4][(i + f) % 4])
        return p
    p.blot(P(p, [(.8, 1.2)])[0], (R - 1) * U, INK, .03)
    p.blot(P(p, [(0, 0)])[0], (R - 4.4) * U, WHT, .03)
    for i in range(4):                              # what is left of a vane that is too fast to see
        a = i * 90 + (f - 4) * 47
        o = [(R * .3, -2), (R * .62, -3), (R * .86, 2), (R * .8, R * .4), (R * .56, R * .66), (R * .5, R * .3)]
        wet(p, o, GRY, deg=a)
        ln(p, ring(R * .62, a + 34, a + 96), 2.7, head=.5, tail=.6)
    for i in range(3):                              # the air it throws off
        a = i * 120 + (f - 4) * 40
        ln(p, ring(R + 3.0, a, a + 46), 2.6, head=.6, tail=.3)
    return p


def ring(r, a0, a1, n=7):
    return [(math.cos(math.radians(a0 + (a1 - a0) * i / (n - 1))) * r, math.sin(math.radians(a0 + (a1 - a0) * i / (n - 1))) * r) for i in range(n)]


def face(f, v):
    """0 whistling to itself, 1 its cheeks full of wind, 2 giddy, 3 it blows: all mouth"""
    p = pg(38, 18, 70 + f * 3 + v, 18)
    j = [0, .5][v]
    if f == 1:
        form(p, [(-12.4, 1.6), (-9, -6), (0, -10 - j), (9, -6), (12.4, 1.6), (9.6, 7.4), (0, 9), (-9.6, 7.4)], WHT, 3.2)
        dab(p, 1, 3.8, 2.2)
        ln(p, [(-8.4, 1.6), (-6.4, 4), (-7.4, 6.4)], 1.7, head=.2, tail=.3)
        ln(p, [(9.6, 1.4), (7.8, 4), (8.8, 6.2)], 1.7, head=.2, tail=.3)
    elif f == 3:
        form(p, [(-8.6, -2), (-6.6, -8.6), (.4, -11 + j), (7.4, -8.4), (9.4, -1), (7.8, 7.6), (1, 11.4 - j), (-6.6, 8)], WHT, 3.2)
        form(p, [(-3.4, 3.4), (1, .2), (5.6, 3.2), (5, 7), (1.2, 8.8), (-2.8, 7)], INK, .8)
    else:
        form(p, [(-10, 0), (-7.4, -7.2), (0, -10 + j), (7.6, -7), (10, .4), (7, 7.2), (0, 9.6 - j), (-7.2, 7)], WHT, 3.2)
        if f == 0:
            ln(p, [(-2.4, 3.4), (1, 5.4), (5, 3)], 2.0, head=.2, tail=.2)
        else:
            ln(p, [(-4, 5), (-1.6, 3), (1, 5), (3.6, 3), (6, 4.8)], 2.0, head=.15, tail=.15)
    return p


def gust(f, v):
    """A blade of wind out of the middle (a stroke along an arm of the cross): it leaves, it is out, it breaks up."""
    p = Page(460, 100, 90 + f + v * 5, r=50)
    m = 50
    if f == 0:
        p.stroke([(6, m), (120, m - 6), (250, m + 4)], 34, INK, .5, .4, dry=.3)
        p.stroke([(20, m - 1), (120, m - 6), (226, m + 2)], 22, WHT, .5, .5)
    elif f == 1:
        p.stroke([(60, m + 2), (220, m - 7), (440, m + 3)], 40, INK, .5, .3, dry=.3)
        p.stroke([(84, m), (220, m - 7), (410, m + 1)], 27, WHT, .5, .4, dry=.2)
        p.stroke([(100, m + 30), (230, m + 26), (330, m + 30)], 7, INK, .4, .6)
        p.stroke([(180, m - 34), (290, m - 36), (380, m - 30)], 7, INK, .4, .6)
    else:
        for y, x0, x1, w in ((-22, 250, 410, 9), (2, 300, 454, 12), (24, 220, 380, 8)):
            p.stroke([(x0, m + y), ((x0 + x1) / 2, m + y - 5), (x1, m + y + 2)], w, INK, .4, .6, dry=.3)
    return p


BOOK = {"pinwheel": (wheel, 6, 1, False), "pinwheel_face": (face, 4, 2, False), "pinwheel_gust": (gust, 3, 1, True)}
