"""Who lives in the magician's hat: the rabbit of his cards (fat, grim, two big teeth) in five breeds, and five kinds of birds.

THE RABBIT is drawn in pieces, so that the game can let one follow the other late (src/jobs/magic_cards.gd): a body (one drawing
for each thing it does), a head (one for each face), one long ear (a strip, laid along a bent line), and what it may wear.
All numbers are px of the GAME, x grows the way it looks, y DOWN. (0, 0) of a body = the floor under its seat, of a head = its
middle. The breeds of a body ("hands"): white · coloured with a white belly · spotted; the head has a lop-eared one more.
"""
from brush import *
from toys_cards import sm

U = 1.05                                           # page px per px of the game
LW = 5.0                                           # its line
WHITE, BELLY, SPOTS, LOP = range(4)


def pg(w, up, down, seed):
    return Page(w * U, (up + down) * U, seed, (w * U / 2, up * U), 100 * U)


def P(p, pts, x=0.0, y=0.0, deg=0.0, k=1.0, kx=1.0):
    """Points round (x, y), turned by deg, k times as big, kx times as wide -> on the page."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    return [(p.c[0] + (x + (u * kx * ca - v * sa) * k) * U, p.c[1] + (y + (u * kx * sa + v * ca) * k) * U) for u, v in pts]


def form(p, pts, fill=WHT, lw=LW, sharp=(), n=10, **q):
    p.shape(sm(P(p, pts, **q), n, sharp), fill, lw * U)


def wet(p, pts, fill=COL, sharp=(), n=10, **q):
    """A flat patch without a line."""
    p.poly(sm(P(p, pts, **q), n, sharp), fill)


def ln(p, pts, w=4.0, col=INK, head=.3, tail=.4, n=44, **q):
    p.stroke(P(p, pts, **q), w * U, col, head, tail, n=n)


def dot(p, a, b, r, col=INK, sq=1.0, **q):
    p.blot(P(p, [(a, b)], **q)[0], r * U, col, .06, sq)


def mass(p, parts, fill=WHT, lw=LW):
    """Several shapes in ONE go of the pen: one contour round all of them, none between them. A part = a closed outline (its
    points), or a limb: (points, width, [(where, how wide 0..1), ...]), round at its ends."""
    for g, col in ((lw, INK), (0, fill)):
        for s in ((0, 0), (lw * .28, lw * .4)) if g else ((0, 0),):
            for q in parts:
                if isinstance(q, list):
                    o = sm(P(p, q, x=s[0], y=s[1]), 10)
                    p._fat(o, g * .86 * U, col) if g else p.poly(o, col)
                    continue
                pts, w, pr = q
                c = curve(P(p, pts, x=s[0], y=s[1]), 60)
                u, v = (np.array(z, float) for z in zip(*pr))
                h = np.convolve(np.pad(np.interp(np.linspace(0, 1, 60), u, v), 6, mode="edge"), np.hanning(15)[1:-1] / np.hanning(15).sum(), "valid")
                h = (h * w / 2 + g * .86) * U
                for e, r in zip(c[::2], h[::2]):
                    p.d.ellipse([(e[0] - r) * SS, (e[1] - r) * SS, (e[0] + r) * SS, (e[1] + r) * SS], fill=col)
                t = np.gradient(c, axis=0)
                t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
                n = np.c_[-t[:, 1], t[:, 0]] * h[:, None]
                p.poly(np.vstack([c + n, (c - n)[::-1]]), col)


ARM = [(0, 1.1), (.3, .82), (.62, .74), (.86, 1.12), (1, .94)]     # thin at the wrist, a fat paw
LEG = [(0, 1.25), (.35, .9), (.7, .7), (.9, .86), (1, .7)]


# --- the body --------------------------------------------------------------------------------------------------------------

def both(q):
    """The same limb on both sides, the right one a little higher: nobody holds himself like a mirror."""
    return [[(-x, y) for x, y in q], [(x, y - 3) for x, y in q]]


def toes(p, q, w=21, col=INK, v=0):
    """What makes the end of a limb a paw: two short lines (and it is white on the coloured one)."""
    c = np.array(q[-1], float)
    d = c - np.array(q[-2], float)
    d /= math.hypot(*d)
    n = np.array([-d[1], d[0]])
    if v == BELLY:
        o = [tuple(c + d * a * w + n * b * w) for a, b in ((-.42, -.5), (-.1, -.56), (.3, -.36), (.44, 0), (.3, .36), (-.1, .56), (-.42, .5), (-.3, 0))]
        wet(p, o, WHT)
    for z in (-.2, .2):
        ln(p, [tuple(c + d * w * .5 + n * z * w), tuple(c + d * w * .08 + n * z * w * .8)], 3.2, col, .1, .7)


def sole(p, x, y, m, v, k=1.0, deg=-10.0, flat=1.0):
    """The sole of a hind foot, seen from in front: the thing everybody under it sees first. m = -1: the left one."""
    T = lambda q: [(a * m, b * flat) for a, b in q]
    form(p, T([(-21, 14), (-23, -14), (-7, -33), (14, -30), (25, -5), (19, 22), (0, 31)]), WHT, x=x, y=y, deg=deg * m, k=k)
    wet(p, T([(-12, 15), (-7, 1), (6, 1), (13, 13), (7, 22), (-7, 22)]), COL, x=x, y=y, deg=deg * m, k=k)
    for a, b in ((-12, -10), (1, -19), (14, -11)):
        dot(p, a * m, b * flat, 5.6 * k, COL, flat, x=x, y=y, deg=deg * m, k=k)


def coat(p, parts, v, belly=None, spots=()):
    mass(p, parts, COL if v == BELLY else WHT)
    if v == BELLY and belly:
        wet(p, belly, WHT)
    if v == SPOTS:
        for q in spots:
            wet(p, q, COL)


def tail(p, x, y, v, k=1.0):
    """The puff at its back."""
    form(p, [(-13, 6), (-17, 0), (-15, -8), (-8, -11), (-4, -16), (4, -14), (11, -13), (14, -5), (17, 2), (12, 8), (6, 14), (0, 11), (-7, 14)],
         WHT if v == BELLY else COL, x=x, y=y, k=k, sharp=(1, 3, 6, 8, 11))


def up(f, v):
    """Out of the hat, both fists first · it opens its arms and draws the knees up"""
    p = pg(232, 212, 80, 900 + f + 20 * v)
    if f == 0:
        A, L = both([(24, -104), (45, -138), (31, -178)]), both([(17, -26), (22, 8), (11, 52)])
        coat(p, [(q, 25, ARM) for q in A] + [(q, 30, LEG) for q in L]
             + [[(-20, -130), (-33, -98), (-41, -52), (-31, -12), (0, -4), (31, -12), (41, -52), (34, -98), (20, -130)]], v,
             [(-17, -112), (-25, -66), (-19, -22), (0, -13), (19, -22), (25, -66), (17, -112)],
             ([(-36, -66), (-20, -76), (-10, -56), (-20, -38), (-37, -44)], [(10, -28), (22, -36), (33, -26), (22, -12)]))
    else:
        A, L = both([(32, -98), (64, -98), (86, -136)]), both([(30, -30), (62, -24), (44, 22)])
        coat(p, [(q, 25, ARM) for q in A] + [(q, 34, LEG) for q in L]
             + [[(-26, -122), (-46, -88), (-55, -48), (-40, -10), (0, -2), (40, -10), (55, -48), (47, -88), (26, -122)]], v,
             [(-24, -100), (-34, -58), (-24, -20), (0, -12), (24, -20), (34, -58), (24, -100)],
             ([(-50, -58), (-32, -70), (-20, -50), (-32, -32), (-50, -38)], [(14, -26), (28, -34), (40, -23), (26, -10)]))
    for q in A + L:
        toes(p, q, 22, v=v)
    return p


def fall(f, v):
    """Down it comes: everything spread out, its soles first · the air pushes arms and legs up"""
    p = pg(272, 188, 34, 910 + f + 20 * v)
    A = both([[(42, -84), (74, -94), (108, -118)], [(40, -90), (74, -112), (92, -156)]][f])
    coat(p, [(q, 26, ARM) for q in A]
         + [[[(-30, -112), (-56, -78), (-66, -42), (-48, -9), (0, -2), (48, -9), (66, -42), (57, -78), (30, -112)],
             [(-28, -120), (-50, -84), (-61, -44), (-44, -9), (0, 0), (44, -9), (61, -44), (51, -84), (28, -120)]][f]], v,
         [(-26, -88), (-38, -54), (-28, -18), (0, -10), (28, -18), (38, -54), (26, -88)],
         ([(-54, -74), (-34, -88), (-20, -72), (-32, -52), (-58, -52)], [(32, -84), (46, -80), (52, -64), (36, -62)]))
    for q in A:
        toes(p, q, 23, v=v)
    for m in (-1, 1):
        x, y, d = [(54, -24, 24), (64, -40, 40)][f]
        sole(p, m * x, y + (0 if m < 0 else -3), m, v, 1.12, d)
    return p


def splat(f, v):
    """Flat as a pancake"""
    p = pg(320, 82, 28, 920 + 20 * v)
    A = both([(64, -28), (104, -32), (136, -7)])
    coat(p, [(q, 27, ARM) for q in A]
         + [[(-100, -8), (-94, -28), (-58, -47), (0, -52), (58, -47), (94, -28), (100, -8), (62, 1), (0, 4), (-62, 1)]], v,
         [(-66, -12), (-52, -32), (0, -40), (52, -32), (66, -12), (0, -4)],
         ([(-96, -18), (-76, -38), (-52, -38), (-56, -20), (-80, -8)], [(24, -44), (48, -42), (54, -30), (30, -30)]))
    for q in A:
        toes(p, q, 24, v=v)
    for m in (-1, 1):
        sole(p, m * 55, -9, m, v, 1.12, 32, .62)
    return p


def sit(f, v):
    """It sits there, its fists on its hips, and does not mean to get up."""
    p = pg(250, 128, 20, 930 + 20 * v)
    A = both([(38, -84), (72, -86), (97, -66), (79, -49), (52, -45)])
    coat(p, [(q, 21, [(0, 1.15), (.35, .84), (.55, .92), (.8, .8), (1, 1)]) for q in A]
         + [[(-28, -112), (-54, -78), (-67, -40), (-50, -7), (0, 0), (50, -7), (68, -40), (55, -78), (28, -112)]], v,
         [(-24, -96), (-40, -58), (-32, -20), (0, -10), (32, -20), (40, -58), (24, -96)],
         ([(-36, -94), (-20, -98), (-14, -82), (-28, -72), (-42, -78)], [(14, -72), (30, -78), (38, -64), (24, -54)]))
    for m in (-1, 1):
        for y in (-48, -40):
            ln(p, [(m * 52, y), (m * 43, y + 1)], 3.4, head=.1, tail=.6)
        sole(p, m * 38, -24 - (2 if m > 0 else 0), m, v, 1.0, 9)
    return p


def crouch(f, v):
    """Low in front, high behind, its hind foot flat: the spring is wound"""
    p = pg(216, 116, 20, 940 + 20 * v)
    tail(p, -80, -56, v)
    coat(p, [([(30, -44), (52, -26), (66, -6)], 21, ARM), ([(16, -40), (34, -22), (42, -4)], 23, ARM),
             [(-58, -8), (-76, -34), (-72, -70), (-44, -95), (-10, -90), (24, -76), (50, -58), (54, -40), (34, -24), (0, -12), (-30, -3)]], v,
         [(-6, -17), (12, -34), (36, -46), (50, -42), (34, -27), (0, -15)],
         ([(-64, -66), (-48, -84), (-26, -82), (-26, -66), (-50, -52)], [(6, -76), (24, -70), (28, -56), (8, -58)]))
    ln(p, [(-14, -14), (0, -34), (-12, -54), (-34, -58), (-50, -44)], 5.2, head=.1, tail=.6)
    mass(p, [([(-46, -9), (-16, -9), (18, -6)], 22, [(0, .8), (.5, .82), (.85, 1.06), (1, .9)])], WHT)
    for q in ([(52, -26), (66, -6)], [(34, -22), (42, -4)], [(-16, -9), (18, -6)]):
        toes(p, q, 21, v=v)
    return p


def leap(f, v):
    """One long line from the hind feet to the fists"""
    p = pg(300, 122, 30, 950 + 20 * v)
    tail(p, -62, -84, v)
    H, h, A, a = [(-34, -62), (-84, -40), (-128, -48)], [(-30, -50), (-76, -22), (-118, -20)], [(30, -66), (72, -66), (116, -80)], [(34, -56), (72, -46), (108, -52)]
    coat(p, [(h, 30, LEG), (a, 22, ARM), (H, 36, LEG), (A, 24, ARM),
             [(-58, -50), (-62, -74), (-40, -92), (-4, -98), (32, -92), (56, -76), (52, -56), (26, -44), (-10, -36), (-40, -38)]], v,
         [(-28, -46), (-4, -54), (28, -62), (50, -66), (30, -50), (-8, -41)],
         ([(-44, -78), (-24, -90), (-4, -86), (-10, -70), (-34, -66)], [(12, -88), (28, -84), (30, -72), (12, -74)]))
    ln(p, [(-12, -48), (-6, -64), (-20, -78), (-40, -78)], 5.2, head=.1, tail=.6)
    for q in (H, h, A, a):
        toes(p, q, 23, v=v)
    return p


def off(f, v):
    """And away: all one sees of it is its back"""
    p = pg(236, 182, 78, 960 + 20 * v)
    A, L = both([(32, -94), (66, -104), (84, -146)]), both([(30, -24), (54, 6), (36, 52)])
    coat(p, [(q, 25, ARM) for q in A] + [(q, 36, LEG) for q in L]
         + [[(-26, -120), (-48, -84), (-62, -42), (-46, -5), (0, 3), (46, -5), (62, -42), (49, -84), (26, -120)]], v, None,
         ([(-46, -80), (-24, -94), (-10, -76), (-24, -56), (-52, -58)], [(24, -54), (46, -60), (54, -40), (34, -30)]))
    for q in A:
        toes(p, q, 22, v=v)
    for m in (-1, 1):
        wet(p, [(m * 30, 40), (m * 40, 36), (m * 44, 48), (m * 37, 57), (m * 29, 51)], COL if v != BELLY else WHT)
    tail(p, 1, -22, v, 1.22)
    return p


def body(f, v):
    p = (up, up, fall, fall, splat, sit, crouch, leap, off)[f]((0, 1, 0, 1, 0, 0, 0, 0, 0)[f], v)
    if f < 2:                                                                        # (small when it is seen: kept small)
        d = p.done
        p.c, p.r = (p.c[0] * .7, p.c[1] * .7), p.r * .7
        p.done = lambda q=1.0: d(.7 * q)
    return p


# --- the head ---------------------------------------------------------------------------------------------------------------

def head(f, v):
    """A glare · eyes like plates, it screams · it looks aside, one brow up · shut, it chews · flat on the floor · a wink over
    its shoulder · it is glad to be out"""
    p = pg(130 if f != 4 else 156, 74, 58, 970 + f + 20 * v)
    dx = (0, 0, 12, 0, 0, 9, 0)[f]                                                   # how far its face is turned
    o = [(-31, -23), (0, -34), (31, -23), (43, 3), (39, 25), (16, 33), (-16, 33), (-39, 26), (-43, 4)]
    if f == 1:                                                                       # the jaw drops
        o = [(-29, -27), (0, -37), (29, -27), (41, 0), (39, 26), (20, 42), (-20, 42), (-39, 27), (-41, 1)]
    elif f == 3:
        o = [(-31, -22), (0, -32), (31, -22), (45, 4), (46, 24), (24, 34), (-16, 32), (-40, 26), (-43, 4)]
    elif f == 4:
        o = [(-40, -18), (0, -27), (40, -18), (58, 4), (52, 20), (22, 28), (-22, 28), (-52, 21), (-58, 5)]
    elif dx:
        o = [(-30, -24), (2, -34), (34, -22), (43, 2), (42, 24), (22, 33), (-12, 32), (-38, 25), (-43, 3)]
    form(p, o, COL if v == BELLY else WHT)
    X = lambda q: [(a + dx, b) for a, b in q]
    low = 8 if f == 1 else 0
    if v == BELLY:                                                                   # a white blaze and muzzle
        t = -31 if f != 4 else -24
        wet(p, X([(-4, t), (6, t), (8, -6), (27, 6), (27, 22), (14, 31 + low), (-14, 31 + low), (-27, 22), (-27, 6), (-8, -6)]) if not dx else
            X([(-4, t), (6, t), (8, -6), (24, 6), (25, 22), (10, 30), (-15, 30), (-28, 22), (-27, 6), (-8, -6)]), WHT)
    if v == SPOTS:                                                                   # a patch round one eye
        wet(p, X([(8, -10), (16, -22), (29, -18), (34, -2), (26, 9), (12, 6)]) if f != 4 else [(12, -8), (24, -17), (42, -11), (46, 1), (34, 9), (17, 6)], COL)
    if v == LOP:                                                                     # its hair hangs into its eyes
        h = 7 if f == 4 else 0
        form(p, [(-25, -27 + h), (-14, -39 + h), (-9, -34 + h), (0, -45 + h), (5, -37 + h), (17, -41 + h), (27, -26 + h), (22, -13 + h), (15, -20 + h), (8, -8 + h), (1, -19 + h), (-8, -7 + h), (-13, -19 + h), (-21, -11 + h)],
             COL, 3.6, (0, 1, 3, 5, 6, 7, 9, 11, 13), x=dx * .6, y=-7)
    ink = 5.8
    for i, a in enumerate((-19, 19)):
        s = 1 if i else -1
        if f == 1:
            dot(p, a, -6, 13, INK); dot(p, a, -6, 8.8, WHT); dot(p, a, -3, 4.2, INK)
        elif f == 4:                                                                 # squeezed shut
            ln(p, [(a * 1.5 + s * 9, -8), (a * 1.5 - s * 5, -2), (a * 1.5 + s * 9, 4)], 5.4)
        elif f == 3 or (f == 5 and i == 1):
            ln(p, X([(a - 9, -7), (a, -1), (a + 9, -7)]) if f == 3 else X([(a - 9, -2), (a, -8), (a + 9, -2)]), 5.6)
        else:
            if v == BELLY or (v == SPOTS and i):                                     # (a dark eye on a coloured face)
                dot(p, a + dx, -4, ink + 3.4, WHT)
            dot(p, a + dx + (2 if f == 2 else 0), -4, ink)
            if f == 0 or f == 5:
                ln(p, X([(a + 10 * s, -18), (a - 8 * s, -11)]), 6)
            elif f == 2:
                ln(p, X([(a + 9 * s, -17), (a - 7 * s, -11)]) if i == 0 else X([(a - 10, -18), (a - 2, -23), (a + 6, -19)]), 6)
    n = COL if v != BELLY else INK
    if f == 1:                                                                       # it screams
        form(p, [(-13, 14), (0, 10), (13, 14), (15, 26), (8, 35), (-8, 35), (-15, 26)], INK, 1)
        wet(p, [(-6, 13), (6, 13), (6, 22), (-6, 22)], WHT, (0, 1, 2, 3))
        form(p, [(-7, 3), (0, 1), (7, 3), (0, 11)], n, 3.2)
        return p
    if f == 4:
        ln(p, [(-30, 13), (-14, 17), (0, 12), (14, 17), (30, 13)], 5)
        form(p, [(-9, 16), (9, 16), (8, 25), (-8, 25)], WHT, 3, (0, 1, 2, 3))
        ln(p, [(0, 17), (0, 25)], 2.4, head=.05, tail=.05)
        form(p, [(-9, 3), (0, 1), (9, 3), (0, 10)], n, 3.2)
        return p
    if f == 3:                                                                       # one cheek is full
        ln(p, [(-12, 13), (-4, 17), (4, 12), (14, 18), (24, 15)], 5)
        ln(p, [(33, 6), (38, 14), (35, 23)], 4)
    elif f in (5, 6):                                                                # from ear to ear
        form(p, X([(-17, 11), (0, 14), (17, 10), (12, 23), (0, 28), (-11, 24)]), INK, 1)
    else:
        ln(p, X([(-14, 12), (-7, 16), (0, 12), (7, 16), (14, 12)]), 5)
    t = X([(-7, 14), (7, 14), (6.5, 25), (-6, 25)])
    form(p, t, WHT, 3, (0, 1, 2, 3))                                                 # its two teeth
    ln(p, X([(0, 15), (0, 25)]), 2.4, head=.05, tail=.05)
    form(p, X([(-7, 2), (0, 0), (7, 2), (0, 10)]), n, 3.2)
    return p


def ear(f, v):
    """One ear (a strip, its root first): white, coloured inside · coloured, white inside · white with a dark tip · a lop's"""
    L, w = 92, (40, 40, 40, 45)[v]
    p = Page(L * U, w * U, 990 + v, (0, w * U / 2), 100 * U)
    e, h = L - LW * 1.5, w / 2 - LW * 1.45
    o = [(0, .66), (.2, .8), (.44, 1), (.68, .95), (.86, .66)] if v != LOP else [(0, .5), (.2, .6), (.46, .86), (.7, 1), (.88, .8)]
    side = lambda s, k=1.0, a=0.0, b=1.0: [((a + (b - a) * t) * e, s * z * h * k) for t, z in o]
    root = [(-14, h * .6), (-14, -h * .6)] if v != LOP else [(5, h * .42), (3, 0), (5, -h * .42)]        # (a lop's hangs in front of its head)
    form(p, root + side(-1) + [(e, 0)] + side(1)[::-1], COL if v in (1, LOP) else WHT)
    if v == 2:
        wet(p, [(60, -h * .95), (55, 0), (60, h * .95), (74, h * .74), (82, 0), (74, -h * .74)], COL)
        ln(p, [(12, 0), (30, -1), (48, 0)], 6, INK, .2, .7)
    elif v == LOP:
        ln(p, [(12, -3), (34, -5), (58, -2)], 5, INK, .3, .6)
    else:
        wet(p, [(4, -2.5)] + side(-1, .46, .12, .9) + [(e * .92, 0)] + side(1, .46, .12, .9)[::-1] + [(4, 2.5)], WHT if v else COL)
    return p


def wear(f, v):
    """What the vain one has on: a hat of its own (0, 0 = its brim on the head) · a bow"""
    if f == 0:
        p = pg(74, 50, 18, 1000)
        form(p, [(-13, 1), (-15, -16), (-18, -33), (-8, -36), (8, -36), (18, -32), (15, -16), (14, 1)], INK, 1.5, (0, 2, 5, 7))
        wet(p, [(-14, -3), (-14.6, -12), (0, -10), (14.8, -12), (14, -3), (0, -1)], COL, (0, 1, 3, 4))
        ln(p, [(-12, -29), (-10, -23), (-9.5, -17)], 3.4, WHT)
        form(p, [(-27, -5), (-16, 0), (0, 2), (16, 0), (27, -6), (24, 4), (0, 8), (-24, 4)], INK, 1.5, (0, 4))
        return p
    p = pg(84, 28, 28, 1001)
    form(p, [(-4, -3), (-26, -15), (-30, 0), (-26, 15), (-4, 4)], COL, 4, (0, 1, 3, 4))
    form(p, [(4, -3), (26, -15), (31, 0), (26, 14), (4, 4)], COL, 4, (0, 1, 3, 4))
    form(p, [(-6, -6), (6, -6), (7, 6), (-7, 6)], COL, 4)
    return p


# --- the birds ------------------------------------------------------------------------------------------------------------------
# They fly to the right, (0, 0) = the middle of the body, about 60 px long.

B = 1.5                                            # page px per px of the game: they are small, so they are kept larger
BLW = 3.0
DOVE, PARROT, OWL, SPARROW, DUCK = range(5)


def bird(f, v):
    """wings up · beaten halfway down, spread · right down and forward · drawn up again, folded · it dives, wings swept
    back · like a stone. Hands: a dove · a parrot · an owl · a sparrow · a duckling"""
    p = Page(140 * B, 124 * B, 1100 + f + 10 * v, (80 * B, 66 * B), 100 * B)
    G = lambda pts, k=1.0: [(p.c[0] + x * B * k, p.c[1] + y * B * k) for x, y in pts]
    lw = BLW * B
    dive = f >= 4
    ks = (1.0, 1.02, 1.12, .80, .60)[v]                                              # how long its wings are

    def shape(pts, fill, sharp=(), w=lw, k=1.0):
        p.shape(sm(G(pts, k), 9, sharp), fill, w)

    def wing(lead, tips, back, fill, dx=0.0, dy=0.0):
        """Along its front edge, then from feather to feather back to the body."""
        o, sh = list(lead), [0]
        for i, t in enumerate(tips):
            sh.append(len(o))
            o.append(t)
            n = tips[i + 1] if i + 1 < len(tips) else back
            m = ((t[0] + n[0]) / 2, (t[1] + n[1]) / 2)
            c = ((lead[0][0] + back[0]) / 2, (lead[0][1] + back[1]) / 2)
            o.append((m[0] + (c[0] - m[0]) * .26, m[1] + (c[1] - m[1]) * .26))
            sh.append(len(o) - 1)
        o.append(back)
        sh.append(len(o) - 1)
        r = lead[0]
        dx += (0, 0, -7, -5, -2)[v]                                                  # (never over its eyes)
        shape([(r[0] + (x - r[0]) * ks + dx, r[1] + (y - r[1]) * ks + dy) for x, y in o], fill, sh)
    W = [([(9, -6), (7, -22), (-2, -40)], [(-8, -46), (-19, -40), (-25, -29), (-24, -16)], (-11, -2)),
         ([(11, -5), (2, 4), (-14, 14)], [(-26, 18), (-33, 11), (-33, 3), (-26, -4)], (-10, -7)),
         ([(9, -4), (15, 14), (12, 30)], [(8, 39), (-3, 34), (-11, 24), (-14, 12)], (-9, 2)),
         ([(10, -6), (3, -19), (-8, -22)], [(-22, -18), (-29, -9), (-25, -1), (-17, 4)], (-6, 1)),
         ([(12, -6), (0, -19), (-18, -23)], [(-37, -24), (-36, -15), (-30, -8)], (-8, -1)),
         ([(12, -6), (0, -13), (-16, -14)], [(-38, -10), (-32, -4), (-24, 0)], (-6, 2))][f]
    wc = COL if v in (OWL, SPARROW, PARROT, DUCK) else WHT
    # the far wing
    if f == 0:
        wing([(12, -7), (15, -24), (10, -40)], [(5, -48), (-5, -42), (-9, -30)], (0, -5), WHT if v != PARROT else COL)
    elif f == 1:
        wing([(12, -7), (14, -18), (8, -24)], [(0, -28), (-9, -22), (-12, -14)], (0, -6), WHT if v != PARROT else COL)
    elif f == 2:
        wing([(13, -3), (23, 10), (24, 24)], [(21, 32), (11, 28), (4, 18)], (3, 2), WHT if v != PARROT else COL)
    feet = {0: 1.0, 1: .9, 2: .7, 3: .8, 4: 0, 5: 0}[f]
    if v == DOVE:
        o = [(25, -8), (22, -16), (13, -17), (6, -10), (-8, -8), (-22, -9), (-41, -19), (-38, -11), (-44, -7), (-38, -3), (-42, 3), (-22, 5), (-6, 10), (9, 10), (20, 4)]
        shape([(24, -13), (34, -8), (24, -5)], COL, (0, 1, 2), lw * .8)
        shape(o, WHT, (6, 7, 8, 9, 10))
        p.poly(G([(-39, -16.5), (-33, -13.5), (-34, -11.5)]), COL)
        p.poly(G([(-42, -7), (-35, -9.5), (-35, -4.5)]), COL)
        p.poly(G([(-40, 1.5), (-34, -1.5), (-33, 2.5)]), COL)
        e = (18, -10)
    elif v == PARROT:
        for a, b in (((-58, -10), 0), ((-63, -1), 3), ((-54, 8), 6)):
            shape([(-16, -6 + b), (-38, -7 + b * .8), a, (-36, 0 + b * .8), (-16, 1 + b)], (COL, WHT, COL)[b // 3], (2,), lw * .9)
        for a in ((1, -31), (-6, -24)):
            shape([(15, -19), (8, -26), a, (5, -20), (9, -13)], COL, (2,), lw * .9)
        shape([(23, -20), (34, -17), (37, -7), (33, 0), (30, -7), (22, -6)], INK, (3, 4), 1)
        shape([(27, -10), (24, -19), (15, -21), (7, -13), (-6, -9), (-20, -7), (-24, 0), (-8, 9), (8, 9), (20, 3)], COL)
        p.poly(sm(G([(26, -11), (22, -18), (14, -16), (13, -9), (20, -4)]), 8), WHT)
        e = (20, -12)
    elif v == OWL:
        shape([(-14, -8), (-38, -10), (-41, -2), (-36, 6), (-14, 6)], COL, (1, 3))
        shape([(29, -10), (31, -27), (20, -21), (9, -21), (1, -28), (2, -12), (-12, -10), (-20, -1), (-8, 11), (8, 13), (22, 6)], WHT, (1, 4))
        p.poly(sm(G([(30, -24), (20, -20), (9, -20), (2, -26), (4, -16), (15, -14), (28, -16)]), 8, (0, 3)), COL)
        for x, y in ((3, 1), (10, 4), (-4, 4)):
            p.stroke(G([(x - 2.4, y - 2), (x, y + 1), (x + 2.4, y - 2)]), 2.4 * B, INK, .2, .2, n=20)
        e = None
    elif v == SPARROW:
        shape([(-12, -6), (-34, -12), (-29, -4), (-36, 3), (-12, 4)], COL, (1, 2, 3))
        shape([(20, -12), (32, -6), (20, -2)], INK, (0, 1, 2), 1)
        shape([(23, -7), (18, -17), (6, -19), (-8, -13), (-19, -2), (-10, 9), (6, 12), (19, 5)], WHT)
        p.poly(sm(G([(22, -10), (17, -16), (6, -18), (-8, -12), (-17, -3), (-4, -5), (8, -8), (15, -9)]), 8), COL)
        e = (15, -7)
    else:
        for x, y in ((-4, 9), (6, 10)):                                              # its feet dangle
            if feet:
                q = [(x, y), (x - 5, y + 8 * feet), (x - 9, y + 12 * feet)]
            else:
                q = [(x - 10, y - 3), (x - 22, y - 2), (x - 28, y - 1)]
            p.stroke(G(q), 3.4 * B, INK, .05, .05, n=30)
            c, d = q[-1], .45 if feet else 1.5                                         # webbed: three toes, hollow between them
            T = lambda a, l: (c[0] + 3 * math.cos(d) - l * math.sin(d + a), c[1] - 3 * math.sin(d) + l * math.cos(d + a))
            shape([c, T(-.55, 12), T(-.28, 9), T(0, 13), T(.28, 9), T(.55, 12)], WHT, (0, 1, 2, 3, 4, 5), lw * .7)
        shape([(22, -11), (36, -11), (37, -6), (22, -3)], WHT, (0, 3), lw * .8)
        for a in ((-2, -29), (5, -31)):
            p.stroke(G([(11, -21), ((11 + a[0]) / 2 + 1, -27), a]), 3 * B, INK, .1, .7, n=30)
        shape([(26, -9), (22, -21), (9, -23), (1, -14), (-8, -9), (-20, -12), (-28, -15), (-24, -2), (-12, 9), (4, 11), (17, 5)], COL, (6,))
        e = (17, -12)
    # its eye
    if v == OWL:
        for x in (11.5, 23.5):
            p.blot(G([(x, -11)])[0], 6.6 * B, INK, .05)
            p.blot(G([(x, -11)])[0], 4.4 * B, WHT, .05)
            if dive:                                                                 # it has made up its mind
                p.poly(G([(x - 6, -18), (x + 6, -18), (x + 6, -12 if x < 15 else -15), (x - 6, -15 if x < 15 else -12)]), INK)
            p.blot(G([(x + .8, -9.6 if dive else -11)])[0], 2.1 * B, INK, .05)
        shape([(15.5, -8), (19.5, -8), (17.5, -1)], INK, (0, 1, 2), 1)
    elif v == DUCK and dive:                                                         # it would rather not look
        p.stroke(G([(13, -13), (17, -9.5), (21, -13)]), 2.8 * B, INK, .2, .2, n=24)
    else:
        p.blot(G([e])[0], 2.7 * B, INK, .06)
        if v == SPARROW:
            p.stroke(G([(9, -14), (14, -12), (19, -10)]), 3 * B, INK, .2, .3, n=24)
    # the near wing
    wing(*W, wc)
    if f in (0, 1, 2):
        r, m = W[0][0], W[1]
        for t in (m[1], m[2]):
            t = (r[0] + (t[0] - r[0]) * ks, r[1] + (t[1] - r[1]) * ks)
            q = lambda u: (r[0] - 5 + (0, 0, -7, -5, -2)[v] + (t[0] - r[0] + 5) * u, r[1] + (t[1] - r[1]) * u)
            p.stroke(G([q(.74), q(.56), q(.4)]), 2.4 * B, INK, .1, .7, n=24)
    return p


# --- the hat on the floor --------------------------------------------------------------------------------------------------------

def hat(f, v):
    """It stands on its crown · something in it wants out: it is blown up like a ball, two eyes look out of it · it has been
    left: stretched, its brim torn wide"""
    K = 1.5
    p = Page(76 * K, 78 * K, 1200 + f, (38 * K, 66 * K), 100 * K)
    G = lambda pts: [(p.c[0] + x * K, p.c[1] + y * K) for x, y in pts]
    lw = 3.0 * K
    w, h, t = ((12.5, 26, 11), (20, 25, 12.5), (11, 33, 12))[f]                      # half its waist, its height, half its mouth
    bx, by = ((22, 7), (25, 8), (27, 8.5))[f]
    oval = lambda rx, ry, a0, a1, n: [(math.cos(a) * rx, math.sin(a) * ry - h) for a in np.radians(np.linspace(a0, a1, n))]
    p.shape(G(oval(bx, by, 0, 350, 36)), INK, 1)
    p.poly(G(oval(bx - 5, by - 2.6, 0, 350, 36)), COL)
    if f == 1:                                                                       # (whoever it is: his eyes)
        for m in (-1, 1):
            c = G([(m * 6.6, -h - 4.5)])[0]
            p.blot(c, 8.2 * K, INK, .05, 1.12)
            p.blot(c, 5.8 * K, WHT, .05, 1.12)
            p.blot((c[0] + 1.6 * K, c[1] - 1.5 * K), 2.7 * K, INK, .06)
    p.shape(sm(G([(-t, -h + 5), (-w, -h * .55), (-w * (1.02 if f == 1 else .98), -h * .3), (-14, -1), (-6, 1), (6, 1), (14, -1), (w * (1.02 if f == 1 else .98), -h * .3), (w, -h * .55), (t, -h + 5)]), 9, (0, 3, 6, 9)), INK, 1)
    p.poly(sm(G([(-t - .4, -h + 7), (-(t + w) / 2 - .6, -h * .62), (0, -h * .55), ((t + w) / 2 + .6, -h * .62), (t + .4, -h + 7), (0, -h + 10)]), 8, (0, 1, 3, 4)), COL)
    p.stroke(G([(-w * .72, -h * .36), (-w * .74, -h * .24), (-w * .7, -h * .12)]), 3 * K, WHT, .3, .4, n=24)
    p.shape(G(oval(bx, by, 0, 180, 20) + oval(bx - 5, by - 3, 180, 0, 20)), INK, 1)
    return p


BEASTS = {
    "rab_body": (body, 9, 3, False),
    "rab_head": (head, 7, 4, False),
    "rab_ear": (ear, 1, 4, True),
    "rab_wear": (wear, 2, 1, False),
    "birds": (bird, 6, 5, False),
    "hat": (hat, 3, 1, False),
}
