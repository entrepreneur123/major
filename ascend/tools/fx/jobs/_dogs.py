"""THE TRAINER'S DOGS, taken apart: what the game hangs on the living dog of src/jobs/tamer_look.gd.

A dog is never one picture. Its back, its tail, its legs, its ears and its tongue are STROKES that are laid along the way they
have just now (so they bend, and nothing pops), its head and its chops are pictures that turn. One `hand` = one breed:

    0 the hound      hanging ears, a saddle, a white tip on its tail       the dog of the buttons and the cards
    1 the watchdog   pricked ears, a pointed face, its tail rolled up on its back
    2 the sausage    twice as long as high, a long nose, ears like flaps
    3 the mop        hair everywhere; nobody has ever seen its eyes, until it bites
    4 the bulldog    all head and chest, its lower jaw in front, a stump of a tail

MEASURE: 1 px of the game = U px of the page, and the radius of every page is U: the numbers of the book are px of the game.
Strokes run from the rump to the neck / from the root to the tip, their upper edge is the back / the front."""
import math
import numpy as np
from PIL import Image, ImageChops, ImageDraw
from brush import Page, INK, COL, WHT, SS
from toys_cards import sm

U = 4
LINE = 10.5                                        # the line of a dog, page px
N = 5


def pg(x0, x1, y0, y1, seed):
    """A page from x0 to x1 and y0 to y1 round the point the game holds it by."""
    return Page(x1 - x0, y1 - y0, seed, (-x0, -y0), U)


def T(p, pts):
    return [(p.c[0] + x, p.c[1] + y) for x, y in pts]


def form(p, pts, fill=WHT, lw=LINE, sharp=(), n=10):
    o = sm(T(p, pts), n, sharp)
    p.shape(o, fill, lw)
    return o


def patch(p, o, pts, fill=COL, sharp=(), n=10):
    """A patch of the coat: what of it lies within the outline o."""
    def mask(q):
        m = Image.new("L", p.im.size, 0)
        ImageDraw.Draw(m).polygon([(float(x) * SS, float(y) * SS) for x, y in q], fill=255)
        return m
    p.im.paste(fill, (0, 0) + p.im.size, ImageChops.multiply(mask(o), mask(sm(T(p, pts), n, sharp))))


def ln(p, pts, w=8.0, col=INK, head=.3, tail=.45, n=40):
    p.stroke(T(p, pts), w, col, head, tail, n=n)


def dab(p, x, y, r, col=INK, sq=1.0):
    p.blot((p.c[0] + x, p.c[1] + y), r, col, .07, sq)


def eye(p, x, y, mood, col=INK, k=1.0):
    """0 a dot · 1 glad, or a blink · 2 it means it."""
    if mood == 1:
        ln(p, [(x - 9 * k, y + 3), (x, y - 5 * k), (x + 9 * k, y + 3)], 7, col, .3, .3)
    else:
        dab(p, x, y + (2 if mood == 2 else 0), 7.4 * k, col)
        if mood == 2:
            ln(p, [(x - 13 * k, y - 15 * k), (x, y - 11 * k), (x + 12 * k, y - 3 * k)], 8, col, .3, .3)


def fangs(p, at):
    for x, y, h in at:
        p.poly_ink(T(p, [(x - 5, y - 4), (x + 1, y + h), (x + 6, y - 5)]), WHT, 3.4)


# --- heads: the neck joins them at (0, 0), they look to the right. frame = the mood -----------------------------------------

def head(f, v):
    p = pg(-64, 104, -76, 64, 3100 + 10 * v + f)
    if v == 0:
        if f == 2:
            fangs(p, ((34, 14, 13), (50, 11, 12)))
        form(p, [(-30, 6), (-32, -18), (-17, -37), (6, -42), (24, -31), (40, -21), (60, -18), (69, -7), (63, 7), (42, 11), (20, 14), (-4, 26), (-24, 21)])
        p.shape(sm(T(p, [(54, -23), (66, -24), (77, -13), (70, -3), (57, -7)]), 8), INK, 1.5)
        eye(p, 19, -14, f)
    elif v == 1:
        if f == 2:
            fangs(p, ((38, 12, 13), (52, 9, 11)))
        o = form(p, [(-24, 2), (-30, -16), (-18, -36), (2, -42), (20, -33), (35, -19), (60, -13), (71, -4), (64, 7), (42, 11), (22, 13), (12, 24), (2, 19), (-8, 33), (-15, 20), (-28, 24)], WHT, LINE, (11, 13, 15))
        patch(p, o, [(-60, 4), (-60, -70), (90, -70), (90, -12), (56, -4), (30, -2), (10, 4), (-6, 2), (-20, 8)])
        p.shape(sm(T(p, [(60, -16), (70, -15), (78, -6), (71, 1), (61, -3)]), 8), INK, 1.5)
        eye(p, 21, -13, f)
    elif v == 2:
        if f == 2:
            fangs(p, ((46, 13, 11), (62, 11, 10)))
        o = form(p, [(-26, 6), (-27, -14), (-13, -30), (7, -32), (22, -23), (42, -13), (70, -10), (83, -3), (80, 8), (56, 12), (28, 13), (0, 20), (-18, 18)], COL)
        patch(p, o, [(20, 40), (26, 6), (48, -1), (72, -2), (100, 4), (100, 40)], WHT)
        p.shape(sm(T(p, [(72, -14), (83, -13), (91, -4), (84, 4), (74, 0)]), 8), INK, 1.5)
        eye(p, 17, -11, f, INK, .95)
    elif v == 3:
        o = form(p, [(-38, 2), (-36, -26), (-20, -45), (4, -51), (26, -45), (40, -30), (58, -24), (68, -10), (64, 6), (60, 25), (49, 14), (42, 36), (31, 21), (22, 42), (11, 24), (-2, 44), (-12, 24), (-26, 34), (-30, 16)], WHT, LINE, (9, 11, 13, 15, 17))
        up = 14 if f == 2 else 0                    # (it bites: the hair flies up, and there they are)
        if up:
            for x in (18, 40):
                dab(p, x, -13, 12, INK); dab(p, x, -13, 8, WHT); dab(p, x + 2, -12, 4, INK)
        q = [(-34, -14), (-24, -40), (4, -51), (28, -46), (46, -28 - up), (46, -4 - 2.2 * up), (36, -17 - up), (28, 4 - 2 * up), (17, -14 - up), (7, 7 - 1.6 * up), (-3, -12), (-14, 8), (-21, -8)]
        p.shape(sm(T(p, q), 9, (5, 7, 9, 11)), COL, 4.5)
        if f == 1:
            ln(p, [(30, 10), (40, 15), (50, 9)], 6)
        p.shape(sm(T(p, [(50, -26), (66, -27), (77, -15), (68, -4), (54, -9)]), 8), INK, 1.5)
    else:
        # (its lower jaw stands out in front of its lip: that is the jaw's own drawing, behind this one)
        o = form(p, [(-34, 16), (-40, -10), (-31, -38), (-6, -51), (18, -48), (34, -38), (41, -27), (50, -20), (55, -6), (55, 11), (46, 25), (31, 25), (20, 19), (4, 32), (-16, 33)])
        patch(p, o, [(-60, 4), (-60, -80), (14, -80), (34, -60), (34, -16), (22, -1), (4, -6), (-14, 8)])
        ln(p, [(50, -9), (38, -3), (30, 8), (31, 20)], 7.5, INK, .2, .4)
        p.shape(sm(T(p, [(39, -33), (51, -35), (63, -25), (57, -13), (44, -17)]), 8), INK, 1.5)
        eye(p, 20, -20, f)
    return p


def jaw(f, v):
    """The lower chops, shut, held by their hinge; the dark of the mouth stands over them and is hidden by the head until they open."""
    p = pg(-26, 94, -48, 50, 3160 + v)
    if v == 4:
        p.poly(sm(T(p, [(-6, 8), (2, -18), (30, -24), (44, -12), (48, 6), (20, 12)]), 8), INK)
        p.poly_ink(T(p, [(52, 2), (62, -26), (74, 0)]), WHT, 5.5)
        form(p, [(-8, 2), (20, 8), (44, 5), (58, -2), (70, -2), (75, 9), (64, 21), (40, 26), (10, 25), (-8, 16)])
        return p
    w = (1.0, 1.0, 1.22, 1.0)[v]
    p.poly(sm(T(p, [(-6, 6), (2, -18), (24 * w, -26), (43 * w, -18), (48 * w, 2), (20, 8)]), 8), INK)
    if v == 3:
        form(p, [(-8, -2), (14, 0), (40, -3), (50, 0), (50, 12), (40, 10), (33, 24), (22, 14), (10, 26), (2, 13), (-6, 10)], WHT, LINE * .9, (4, 6, 8))
    else:
        form(p, [(-8, -2), (14, 0), (38 * w, -4), (49 * w, 0), (47 * w, 9), (32 * w, 12), (12, 13), (-6, 9)], WHT, LINE * .9)
    return p


def tongue(f, v):
    p = pg(-8, 60, -19, 19, 3170)
    p.shape(sm(T(p, [(-20, -6), (6, -7), (28, -9), (44, -8), (51, 1), (43, 9), (27, 9), (6, 7), (-20, 6)]), 9), COL, 7.5)
    ln(p, [(8, 0), (24, 1), (36, 0)], 4.5, INK, .2, .6)
    return p


# --- what bends ----------------------------------------------------------------------------------------------------------

def ear(f, v):
    """From its root to its tip; the upper edge is the front one. (the second drawing: the far ear, that is the same one from behind)"""
    p = pg(-16, 90, -36, 36, 3180 + v)
    if v == 0:
        form(p, [(-8, -7), (8, -13), (32, -18), (54, -18), (68, -8), (70, 6), (57, 18), (34, 19), (10, 13), (-7, 7)], COL)
    elif v == 1:
        o = form(p, [(-12, -17), (12, -17), (48, -2), (50, 2), (16, 14), (-12, 16)], COL, LINE, (2, 3))
    elif v == 2:
        form(p, [(-8, -7), (10, -13), (36, -17), (54, -15), (64, -3), (58, 13), (38, 18), (12, 13), (-7, 7)], INK, 3)
        ln(p, [(14, -4), (34, -7), (50, -4)], 6, WHT)
    elif v == 3:
        form(p, [(-8, -8), (12, -15), (36, -17), (62, -21), (56, -9), (74, -4), (60, 4), (66, 17), (44, 14), (30, 22), (10, 14), (-7, 8)], COL, LINE, (3, 5, 7, 9))
    else:
        form(p, [(-8, -9), (8, -14), (26, -12), (36, -1), (28, 9), (10, 13), (-8, 9)], COL)
    return p


def body(f, v):
    """From the rump to the neck: x = 30 is the hip, 124 the shoulder (the sausage: 168); the head hides the open end."""
    w = (184, 184, 224, 184, 184)[v]
    p = pg(0, w, -48, 48, 3190 + v)
    z = w + 20
    if v == 0:
        o = form(p, [(12, 0), (17, -13), (34, -18), (64, -15), (94, -18), (120, -20), (148, -14), (z, -12), (z, 12), (150, 17), (126, 21), (96, 16), (62, 11), (34, 17), (17, 13)], WHT, LINE, (7, 8))
        patch(p, o, [(36, -40), (108, -40), (110, -8), (96, 5), (72, 3), (52, -1), (38, -8)])
    elif v == 1:
        o = form(p, [(12, 0), (16, -13), (34, -18), (64, -14), (94, -17), (120, -20), (148, -16), (z, -14), (z, 13), (158, 18), (150, 30), (138, 21), (127, 32), (117, 19), (92, 13), (62, 8), (34, 16), (16, 12)], WHT, LINE, (7, 8, 10, 12))
        patch(p, o, [(0, 6), (0, -44), (z, -44), (z, -2), (150, 0), (118, 3), (90, 1), (60, -3), (34, 5), (16, 14)])
    elif v == 2:
        o = form(p, [(11, 0), (17, -13), (36, -17), (80, -15), (130, -16), (164, -18), (190, -13), (z, -11), (z, 11), (192, 15), (166, 19), (130, 15), (80, 14), (36, 16), (17, 12)], COL, LINE, (7, 8))
        patch(p, o, [(150, 40), (156, 14), (176, 4), (200, 2), (z, 3), (z, 40)], WHT)
    elif v == 3:
        o = form(p, [(8, 2), (12, -15), (28, -22), (44, -18), (62, -23), (84, -18), (104, -24), (124, -20), (148, -20), (z, -15), (z, 14), (154, 20), (146, 33), (132, 21), (120, 36), (106, 22), (92, 34), (78, 20), (62, 32), (50, 20), (34, 33), (22, 19), (8, 24)], WHT, LINE, (9, 10, 12, 14, 16, 18, 20, 22))
        patch(p, o, [(52, -40), (112, -40), (112, -10), (102, 4), (92, -5), (80, 8), (70, -4), (60, 2), (52, -12)], COL, (3, 5, 7))
    else:
        o = form(p, [(12, 2), (17, -13), (34, -18), (62, -16), (92, -23), (122, -27), (150, -22), (z, -19), (z, 20), (154, 27), (128, 33), (100, 26), (64, 13), (34, 18), (17, 14)], WHT, LINE, (7, 8))
        patch(p, o, [(0, 40), (0, -44), (56, -44), (60, -14), (48, 2), (34, 4), (24, 16)])
    return p


def tail(f, v):
    """From its root to its tip; the upper edge is the upper one."""
    p = pg(-14, 92, -34, 34, 3200 + v) if v != 1 else pg(-12, 80, -62, 26, 3201)
    if v == 0:
        o = form(p, [(-30, -5), (14, -5), (50, -5), (72, -3), (80, 0), (70, 4), (48, 4), (14, 5), (-30, 5)], WHT, 7, (4,))
        patch(p, o, [(-40, -20), (44, -20), (52, -4), (46, 4), (50, 20), (-40, 20)], INK)
    elif v == 1:
        # rolled up like a bun, it lies on its back
        form(p, [(4, -6), (12, -28), (30, -44), (52, -38), (64, -18), (56, 2), (36, 9), (12, 5), (4, 2)], COL)
        ln(p, [(10, -4), (30, 1), (46, -7), (46, -24), (32, -28), (25, -18), (33, -13)], 7.5, INK, .5, .4, 70)
    elif v == 2:
        ln(p, [(-14, 0), (18, 2), (48, 1), (84, -2)], 16, INK, .05, .8, 60)
    elif v == 3:
        form(p, [(-30, -7), (6, -10), (26, -19), (34, -14), (54, -22), (58, -14), (80, -13), (72, 0), (80, 11), (60, 12), (52, 23), (36, 14), (20, 20), (8, 9), (-30, 7)], WHT, LINE, (2, 4, 6, 8, 10, 12))
    else:
        form(p, [(-30, -9), (12, -9), (34, -9), (42, 0), (34, 8), (12, 9), (-30, 9)], COL)
    return p


def leg(f, v):
    """0 a foreleg, 1 a hind leg with its thigh · hand 1: thick ones (the bulldog's)."""
    p = pg(0, 72, -24, 24, 3210 + 10 * v + f)
    k = (1.0, 1.32)[v]
    if f == 0:
        p.stroke(T(p, [(0, 0), (36, 0), (72, 0)]), 17 * k, INK, press=[(0, 1), (.4, .8), (.75, .74), (1, .84)], n=50)
    else:
        p.stroke(T(p, [(0, 0), (36, 0), (72, 0)]), 34 * k, INK, press=[(0, .8), (.2, .72), (.5, .45), (.75, .38), (1, .42)], n=50)
    return p


def paw(f, v):
    """The ankle is held; the toes point to the right."""
    p = pg(-18, 32, -20, 18, 3230 + v)
    k = (1.0, 1.22)[v]
    p.poly(sm(T(p, [(a * k, b * k) for a, b in ((-9, -4), (0, -10), (11, -7), (18, -2), (19, 5), (8, 8), (-6, 8))]), 8), INK)
    return p


BOOK = {
    "dog_head": (head, 3, N, False),
    "dog_jaw": (jaw, 1, N, False),
    "dog_tongue": (tongue, 1, 1, True),
    "dog_ear": (ear, 1, N, True),
    "dog_body": (body, 1, N, True),
    "dog_tail": (tail, 1, N, True),
    "dog_leg": (leg, 2, 2, True),
    "dog_paw": (paw, 1, 2, False),
}
