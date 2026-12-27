"""WHAT THE PIRATE THROWS: four things full of powder, one `hand` each: 0 the keg, 1 the treasure chest, 2 the keg with a skull on
it, 3 the big cannonball.

    0 .. 3   it tumbles: from the front, its lid coming towards us, its lid from above, its lid going away under it
    4        it lands: flat and wide
    5, 6     it stands, and its fuse shakes (the skull's teeth chatter)

MEASURE: 1 px of the game = U px of the page (the radius of every page), the middle of the thing at (0, 0). The end of the cord,
where the game puts the flame, is TIP: src/jobs/pirate_keg.gd has the same numbers in px of the game."""
import math
from brush import Page, INK, COL, WHT
from toys_cards import sm
from _dogs import T, form, patch, ln, dab

U = 4
LINE = 10.0
# where the cord ends, page px: one row per thing, one column per frame
TIP = (
    ((14, -84), (20, -72), (26, -30), (18, 82), (26, -64), (13, -86), (23, -80)),
    ((14, -72), (20, -66), (26, -34), (18, 72), (28, -52), (13, -74), (23, -68)),
    ((14, -84), (20, -72), (26, -30), (18, 82), (26, -64), (13, -86), (23, -80)),
    ((18, -84), (26, -66), (28, -34), (22, 82), (26, -66), (17, -86), (27, -79)),
)


def pg(v, f):
    return Page(172 if f == 4 else 152, 200, 5200 + 10 * v + f, (86 if f == 4 else 76, 104), U)


def cord(p, v, f, root):
    x, y = TIP[v][f]
    a, b = root
    m = 1 if f != 6 else -1
    ln(p, [(a, b), (a + (x - a) * .3 - 5 * m, b + (y - b) * .5), (x, y)], 8, INK, .02, .02)


def tun(p, h, r, wide=1.0, up=1, plain=False):
    """A keg: its lids h above and below the middle, r = how round we see them, up = -1: the lid we see is the lower one.
    plain = no bands and no boards (something is painted on it)."""
    q = lambda pts: [(x * wide, y * up) for x, y in pts]
    form(p, q([(40, -h), (48, -h * .5), (51, 0), (48, h * .5), (40, h), (32, h + r * .64), (17, h + r * .92), (0, h + r), (-17, h + r * .92), (-32, h + r * .64), (-40, h), (-48, h * .5), (-51, 0), (-48, -h * .5), (-40, -h),
        (-32, -h - r * .64), (-17, -h - r * .92), (0, -h - r), (17, -h - r * .92), (32, -h - r * .64)]), COL, LINE)
    if not plain:
        for x in (-16, 17):
            ln(p, q([(x, -h * .8), (x * 1.3, h * .1), (x, h + r * .5)]), 4.6, INK, .1, .1)
        for y, w in ((-h * .5, 48), (h * .5, 49)):
            form(p, q([(-w, y - 6), (-w * .5, y + r * .7 - 4), (0, y + r - 3), (w * .5, y + r * .7 - 4), (w, y - 6), (w, y + 7), (w * .5, y + r * .7 + 9), (0, y + r + 10), (-w * .5, y + r * .7 + 9), (-w, y + 7)]), WHT, 5.5, (0, 4, 5, 9))
    form(p, q([(-39, -h), (-31, -h - r * .62), (-16, -h - r * .92), (0, -h - r), (16, -h - r * .92), (31, -h - r * .62), (39, -h), (31, -h + r * .62), (16, -h + r * .92), (0, -h + r), (-16, -h + r * .92), (-31, -h + r * .62)]), WHT, 7.5)


def lid(p):
    """The keg from above."""
    for r, c, w in ((49, COL, LINE), (37, WHT, 7)):
        form(p, [(r * math.cos(a * math.tau / 14), r * math.sin(a * math.tau / 14)) for a in range(14)], c, w)


def keg(p, f):
    if f == 0 or f > 4:
        tun(p, 45, 9)
        cord(p, 0, f, (0, -46))
    elif f == 1:
        tun(p, 32, 26)
        cord(p, 0, f, (0, -34))
    elif f == 2:
        lid(p)
        for x in (-13, 13):
            ln(p, [(x, -32), (x, 32)], 4.6, INK, .1, .1)
        cord(p, 0, f, (0, -6))
    elif f == 3:
        tun(p, 32, 26, up=-1)
        cord(p, 0, f, (0, 36))
    else:
        tun(p, 31, 9, wide=1.26)
        cord(p, 0, f, (0, -32))


def chest(p, f):
    """A box with a round lid, two straps, a lock."""
    def straps(o, y0, y1, bend=0.0):
        for x in (-34, 34):
            patch(p, o, [(x - 7, y0), (x + 7, y0), (x + 7 - bend, y1), (x - 7 - bend, y1)], WHT, (0, 1, 2, 3))
            ln(p, [(x - 8, y0 + 3), (x - 8, y1 - 3)], 4.4, INK, .05, .05)
            ln(p, [(x + 8, y0 + 3), (x + 8, y1 - 3)], 4.4, INK, .05, .05)

    def lock(x, y, k=1.0):
        form(p, [(x - 12 * k, y - 9 * k), (x + 12 * k, y - 9 * k), (x + 12 * k, y + 8 * k), (x, y + 16 * k), (x - 12 * k, y + 8 * k)], WHT, 6)
        dab(p, x, y + 1, 4.4 * k)

    if f == 0 or f > 4:
        form(p, [(-52, -8), (52, -8), (50, 43), (-50, 43)], COL, LINE, (0, 1, 2, 3))
        o = form(p, [(-55, -8), (-54, -28), (-40, -44), (0, -50), (40, -44), (54, -28), (55, -8)], COL, LINE, (0, 6))
        straps(o, -52, -12)
        ln(p, [(-50, 18), (50, 18)], 4.4, INK, .05, .05)
        lock(0, -5)
        cord(p, 1, f, (0, -48))
    elif f == 1:
        form(p, [(-52, 6), (52, 6), (46, 44), (-46, 44)], COL, LINE, (0, 1, 2, 3))
        o = form(p, [(-55, 8), (-54, -34), (-44, -50), (0, -54), (44, -50), (54, -34), (55, 8)], COL, LINE, (0, 6))
        straps(o, -56, 4)
        lock(0, 12, .9)
        cord(p, 1, f, (0, -36))
    elif f == 2:
        o = form(p, [(-55, -32), (-46, -42), (0, -44), (46, -42), (55, -32), (55, 32), (46, 42), (0, 44), (-46, 42), (-55, 32)], COL, LINE)
        straps(o, -44, 42)
        dab(p, 0, -6, 9)
        cord(p, 1, f, (0, -6))
    elif f == 3:
        # its bottom, and the boards of it
        form(p, [(-55, -8), (-53, -36), (-36, -48), (36, -48), (53, -36), (55, -8), (55, 36), (44, 48), (-44, 48), (-55, 36)], COL, LINE)
        form(p, [(-50, -44), (50, -44), (46, 4), (-46, 4)], WHT, 7.5, (0, 1, 2, 3))
        ln(p, [(-44, -20), (44, -20)], 4.6, INK, .05, .05)
        cord(p, 1, f, (0, 40))
    else:
        # the lid gapes when it comes down
        p.poly(sm(T(p, [(-60, 6), (-56, -22), (60, -26), (62, 6)]), 6, (0, 1, 2, 3)), INK)
        form(p, [(-62, 4), (62, 4), (58, 40), (-58, 40)], COL, LINE, (0, 1, 2, 3))
        o = form(p, [(-62, -14), (-60, -28), (-42, -40), (0, -45), (42, -44), (62, -34), (66, -20)], COL, LINE, (0, 6))
        straps(o, -46, -14)
        lock(0, 14)
        cord(p, 1, f, (0, -42))


def face(p, x, y, f, k=1.0, sq=1.0):
    """The skull somebody painted on it: 0 it grins, 4 it did not like that, 6 its teeth are apart."""
    q = lambda pts: [(x + a * k, y + b * k * sq) for a, b in pts]
    d = 7 if f == 6 else 0
    form(p, q([(-17, 13), (17, 13), (16, 26 + d), (10, 31 + d), (-10, 31 + d), (-16, 26 + d)]), WHT, 6, (0, 1))
    if d:
        p.poly(sm(T(p, q([(-13, 15), (13, 15), (12, 23), (-12, 23)])), 5), INK)
    form(p, q([(-20, 14), (-33, 2), (-32, -18), (-16, -32), (0, -34), (16, -32), (32, -18), (33, 2), (20, 14), (0, 17)]), WHT, 7)
    for s in (-1, 1):
        if f == 4:
            ln(p, q([(s * 22, -14), (s * 8, -5), (s * 22, 3)]), 6.5, INK, .1, .1)
        else:
            dab(p, x + s * 14 * k, y - 6 * k * sq, 9.4 * k)
    ln(p, q([(-3, 7), (3, 7)]), 6, INK, .1, .1)
    for a in (-6, 6):
        ln(p, q([(a, 22 + d), (a, 30 + d)]), 4, INK, .05, .05)


def skull(p, f):
    if f == 0 or f > 4:
        tun(p, 45, 9, plain=True)
        cord(p, 2, f, (0, -46))
        face(p, 0, 7, f)
    elif f == 1:
        tun(p, 32, 26, plain=True)
        cord(p, 2, f, (0, -34))
        face(p, 0, 29, f, .84, .74)
    elif f == 2:
        lid(p)
        cord(p, 2, f, (0, -6))
    elif f == 3:
        tun(p, 32, 26, up=-1, plain=True)
        cord(p, 2, f, (0, 36))
    else:
        tun(p, 31, 9, wide=1.26, plain=True)
        cord(p, 2, f, (0, -32))
        face(p, 0, 4, f, 1.08, .74)


def ball(p, f):
    """Iron, with a neck for the cord."""
    if f == 4:
        form(p, [(62, 8), (54, 30), (30, 42), (0, 45), (-30, 42), (-54, 30), (-62, 8), (-54, -14), (-30, -27), (0, -31), (30, -27), (54, -14)], COL, LINE)
        form(p, [(-15, -40), (15, -40), (17, -26), (-17, -26)], WHT, 7, (0, 1, 2, 3))
        ln(p, [(-46, 10), (-40, -6), (-24, -16)], 9, WHT, .3, .4)
        cord(p, 3, f, (0, -40))
        return
    o = 48
    form(p, [(o * math.cos(a * math.tau / 14), 4 + o * math.sin(a * math.tau / 14)) for a in range(14)], COL, LINE)
    ln(p, [(-36, 14), (-34, -8), (-20, -26)], 9, WHT, .3, .4)
    if f == 0 or f > 4:
        form(p, [(-15, -56), (15, -56), (18, -40), (-18, -40)], WHT, 7, (0, 1, 2, 3))
        cord(p, 3, f, (0, -56))
    elif f == 1:
        form(p, [(-17, -34), (0, -46), (17, -34), (19, -20), (0, -12), (-19, -20)], WHT, 7)
        dab(p, 0, -32, 7, INK, .6)
        cord(p, 3, f, (0, -32))
    elif f == 2:
        form(p, [(20 * math.cos(a * math.tau / 10), 4 + 20 * math.sin(a * math.tau / 10)) for a in range(10)], WHT, 7)
        dab(p, 0, 4, 9)
        cord(p, 3, f, (0, 4))
    else:
        form(p, [(-15, 60), (15, 60), (18, 44), (-18, 44)], WHT, 7, (0, 1, 2, 3))
        cord(p, 3, f, (0, 60))


def thrown(f, v):
    p = pg(v, f)
    (keg, chest, skull, ball)[v](p, f)
    return p


BOOK = {"keg": (thrown, 7, 4, False)}
