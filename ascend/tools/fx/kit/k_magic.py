"""마술사: a black top hat, playing cards, and whoever lives in the hat: a fat rabbit and a few doves."""
from kitbase import *
from toys_cards import union
from cards_c import _fit as fit

SPADE, CLUB, DIAMOND, HEART = range(4)
EVEN = [(0, .9), (.5, 1), (1, .9)]


def sheet(seed):
    """A page with a wide margin: a scene may stand anywhere on it, fit() lays it into the real page."""
    return Page(380, 380, seed, (190, 190), 100)


def inside(p, room=106.0):
    """What was drawn for a button, laid into its circle: made smaller round the middle of the page if any of it stands out."""
    ys, xs = np.nonzero(np.asarray(p.im).max(2) > 100)
    k = min(1.0, room * SS / float(np.hypot(xs - MID * SS, ys - MID * SS).max()))
    c = p.im.resize((round(p.im.width * k), round(p.im.height * k)), Image.LANCZOS)
    p.im.paste(OFF, (0, 0, p.im.width, p.im.height))
    p.im.paste(c, ((p.im.width - c.width) // 2, (p.im.height - c.height) // 2))
    return p


# --- his things ---------------------------------------------------------------------------------------------------------

def topper(p, x, y, k=1.0, deg=0.0, tall=1.0, m=1, band=20):
    """His hat, the middle of its brim at (x, y), about 120 k px wide, 76 k tall px high."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    t = tall
    p.shape(sm(T([(-28, 4), (-30, -22 * t), (-35, -46 * t), (-41, -68 * t), (-22, -73 * t), (2, -76 * t), (26, -75 * t), (39, -69 * t), (33, -46 * t), (30, -22 * t), (29, 4)]), 9, (0, 3, 7, 10)), INK, 1.5)
    p.poly(sm(T([(-29, -6), (-30.5, -6 - band), (0, band * -1), (31, -7 - band), (30, -6), (0, 0)]), 8, (0, 1, 3, 4)), COL)
    p.stroke(T([(-29, -62 * t), (-23, -48 * t), (-21, -34 * t)]), 8 * k ** .5, WHT, .3, .55, n=40)
    p.shape(sm(T([(-62, -13), (-44, -4), (-20, 1), (0, 2), (20, 1), (44, -5), (61, -16), (57, 3), (36, 12), (0, 15), (-36, 12), (-57, 5)]), 9, (0, 6)), INK, 1.5)


def oval(rx, ry, a0, a1, n):
    """Points on a flat oval round the middle, degrees."""
    return [(math.cos(a) * rx, math.sin(a) * ry) for a in np.radians(np.linspace(a0, a1, n))]


def pot(p, x, y, k=1.0, deg=0.0):
    """The hat turned over, what one sees of it behind the things that come out: the far brim and the lining. Its mouth at (x, y)."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(T(oval(62, 21, 0, 350, 40)), INK, 2)
    p.poly(T(oval(47, 13, 0, 350, 40)), COL)


def pot_front(p, x, y, k=1.0, deg=0.0, tall=1.0, fat=0.0):
    """And what one sees of it before them: the near brim and the crown, 80 k tall px deep. fat = how far its sides are blown out."""
    T = lambda q: at(p, q, x, y, deg, k)
    t, f = tall, fat
    p.shape(sm(T([(-34, 12), (-32 - f * .7, 34 * t), (-35 - f, 58 * t), (-42 - f * .3, 82 * t), (-22, 88 * t), (2, 90 * t), (26, 88 * t), (42 + f * .3, 81 * t), (35 + f, 58 * t), (32 + f * .7, 34 * t), (34, 12)]), 9, (0, 3, 7, 10)), INK, 1.5)
    p.poly(sm(T([(-33, 24), (-32 - f * .55, 44), (0, 50), (32 + f * .55, 44), (33, 24), (0, 31)]), 8, (0, 1, 3, 4)), COL)
    p.stroke(T([(-24 - f * .8, 56 * t), (-26 - f * .8, 66 * t), (-29 - f * .5, 76 * t)]), 8 * k ** .5, WHT, .3, .5, n=30)
    p.shape(T(oval(62, 21, 0, 180, 20) + oval(47, 12, 180, 0, 20)), INK, 1.5)


_SUIT = (
    [(0, -1), (.26, -.6), (.62, -.22), (.86, .14), (.74, .48), (.42, .52), (.14, .38), (.2, .68), (.44, .98), (0, .92), (-.44, 1), (-.2, .68), (-.14, .38), (-.44, .54), (-.76, .46), (-.86, .1), (-.6, -.24), (-.24, -.6)],
    None,
    [(0, -1), (.3, -.46), (.7, .02), (.32, .5), (0, 1), (-.34, .48), (-.7, -.02), (-.32, -.5)],
    [(0, -.5), (.2, -.78), (.5, -.86), (.84, -.64), (.88, -.24), (.6, .3), (0, .94), (-.6, .32), (-.9, -.22), (-.84, -.62), (-.52, -.86), (-.2, -.78)])


def suit(p, kind, x, y, r, deg=0.0, col=None, lw=0.0):
    """What is printed on a card, 2 r high. Spade and club are black, diamond and heart are his colour."""
    if col is None:
        col = COL if kind in (DIAMOND, HEART) else INK
    if kind == CLUB:
        q = []
        for c, s, a0, a1 in (((-.46, .14), .44, 62, 304), ((.02, -.52), .45, 140, 400), ((.48, .12), .44, 236, 478)):
            q += [(c[0] + math.cos(a) * s, c[1] + math.sin(a) * s) for a in np.radians(np.linspace(a0, a1, 16))]
        q += [(.13, .6), (.4, .98), (0, .93), (-.4, 1), (-.13, .6)]
        o = at(p, q, x, y, deg, r)
    else:
        o = sm(at(p, _SUIT[kind], x, y, deg, r), 8, ((0, 8, 10), (), (0, 2, 4, 6), (0, 6))[kind])
    p.shape(o, col, lw, INK if lw else None)


def card(p, x, y, h, deg=0.0, kind=SPADE, bend=0.0, kx=1.0, lw=LW, fill=WHT, pip=.56, col=None):
    """A playing card, its middle at (x, y), h = half its height, bend = how far its middle bows out to the right.
    kind = None: seen from behind, his colour with a white line round it."""
    w = .7 * h
    B = lambda a, b: (a * w * kx + bend * h * (1 - b * b), b * h)
    e = np.linspace(-.86, .86, 7)
    o = [B(-.8, -1), B(0, -1.01), B(.8, -1), B(1, -.86)] + [B(1, b) for b in e[1:-1]] + [B(1, .86), B(.8, 1), B(0, 1.01), B(-.8, 1), B(-1, .86)] + [B(-1, b) for b in e[::-1][1:-1]] + [B(-1, -.86)]
    p.shape(sm(at(p, o, x, y, deg), 6), COL if kind is None else fill, lw)
    if kind is None:
        q = [B(a, b) for a, b in ((-.6, -.7), (0, -.72), (.6, -.7), (.6, 0), (.6, .7), (0, .72), (-.6, .7), (-.6, 0), (-.6, -.7))]
        p.stroke(at(p, q, x, y, deg), 4.6, WHT, press=EVEN, n=120)
        return
    c = at(p, [B(0, 0)], x, y, deg)[0]
    suit(p, kind, c[0] - p.c[0], c[1] - p.c[1], h * pip, deg, col)


def ear(p, pts, w=26, lw=LW, inside=True):
    """One long ear along pts, root first."""
    union(p, [(pts, w, [(0, .62), (.45, 1), (.8, .8), (1, .28)])], WHT, lw)
    if inside:
        c = curve(at(p, pts), 40)
        p.stroke(c[7:36:3], w * .5, COL, press=[(0, .4), (.45, 1), (.8, .75), (1, .15)], n=50)


def bunny(p, x, y, k=1.0, deg=0.0, ears=None, face="glad", lw=LW, look=(0, 0)):
    """The head of the rabbit from the front, 84 k px wide, 66 k px high; ears = two ways in its own points, root first.
    face: glad | grim | wide | shut"""
    T = lambda q: at(p, q, x, y, deg, k)
    for q in ears or ([(-16, -24), (-26, -58), (-24, -92)], [(16, -24), (28, -56), (38, -88)]):
        ear(p, [(a - p.c[0], b - p.c[1]) for a, b in T(q)], 27 * k, lw)
    p.shape(sm(T([(-31, -22), (0, -33), (31, -22), (42, 4), (38, 25), (16, 33), (-16, 33), (-38, 26), (-42, 4)]), 10), WHT, lw)
    g = k ** .5
    for i, a in enumerate((-19, 19)):
        c = T([(a, -4)])[0]
        if face == "wide":
            p.blot(c, 11.5 * k, INK, .06); p.blot(c, 7.6 * k, WHT, .06); p.blot((c[0] + look[0] * 3 * k, c[1] + look[1] * 3 * k), 3.8 * k, INK, .06)
        elif face == "shut":
            p.stroke(T([(a - 8, -6), (a, -1), (a + 8, -6)]), 5.6 * g, INK, .3, .3, n=24)
        else:
            p.blot(c, 5.8 * k, INK, .08)
            if face == "grim":
                s = 1 if i else -1
                p.stroke(T([(a + 9 * s, -17), (a - 7 * s, -11)]), 6 * g, INK, .3, .3, n=20)
    p.poly_ink(T([(-5, 15), (5, 15), (5, 26), (-4, 26)]), WHT, 3.6 * g)                                  # its teeth
    p.stroke(T([(-14, 11), (-7, 15), (0, 11), (7, 15), (14, 11)]), 5 * g, INK, .25, .25, n=40)
    p.shape(sm(T([(-7, 2), (0, 0), (7, 2), (0, 10)]), 6), COL, 3.4 * g)


def slime(p, x, y, k=1.0, deg=0.0, kind="out", r=6.0, dx=0.0, dy=0.0, lw=LW, kx=1.0, at_=(8, -33), apart=11.0):
    """A slime in any position, its two eyes turned with it: kind, dx and dy as in eye()."""
    foe(p, x, y, k, eyes="none", deg=deg, lw=lw, kx=kx)
    for i in (-1, 1):
        q = at(p, [(at_[0] + i * apart, at_[1])], x, y, deg, k, kx)[0]
        eye(p, q[0] - p.c[0], q[1] - p.c[1], r, kind, dx if kind != "squint" else -i, dy)


def dove(p, x, y, k=1.0, deg=0.0, m=1, wing=1.0, eyes="dot", lw=LW):
    """A dove that flies to the right (m = -1: left), about 110 k px long, its wings up (wing = -1: beaten down)."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    W = lambda q: T([(a, b * wing - (0 if wing > 0 else 6)) for a, b in q])
    p.shape(sm(W([(14, -6), (12, -34), (24, -62), (30, -48), (40, -58), (40, -42), (48, -44), (38, -18), (30, -2)]), 8, (2, 3, 4, 5, 6)), WHT, lw)
    p.shape(sm(T([(-30, 2), (-62, -16), (-56, -2), (-66, 6), (-52, 12), (-54, 22), (-24, 20), (4, 27), (30, 20), (42, 2), (50, -12), (48, -28), (34, -36), (20, -30), (14, -14), (-6, -6)]), 8, (1, 2, 3, 4, 5)), WHT, lw)
    p.shape(sm(W([(16, 4), (-2, -34), (-14, -78), (-22, -62), (-34, -76), (-36, -56), (-50, -60), (-44, -40), (-54, -36), (-36, -10), (-14, 8), (6, 12)]), 8, (2, 3, 4, 5, 6, 7, 8)), WHT, lw)
    p.stroke(W([(-20, -52), (-14, -28), (-4, -10)]), 5 * k ** .5, INK, .3, .5, n=30)
    p.stroke(W([(-36, -42), (-28, -24), (-16, -8)]), 5 * k ** .5, INK, .3, .5, n=30)
    p.shape(sm(T([(47, -26), (66, -15), (47, -11)]), 6, (0, 1, 2)), COL, lw * .7)
    c = T([(37, -21)])[0]
    if eyes == "wide":
        p.blot(c, 8 * k, INK, .06); p.blot(c, 5.2 * k, WHT, .06); p.blot(c, 2.8 * k, INK, .06)
    else:
        p.blot(c, 4.4 * k, INK, .08)


def rabbit(p, x, y, k=1.0, face="grim", lw=LW, ears=None):
    """All of the rabbit from the front, sitting down hard: its soles towards us. Its seat at (x, y), 170 k px wide, 190 k px high."""
    P = lambda q: at(p, q, x, y, 0, k)
    G = lambda q: [(a - p.c[0], b - p.c[1]) for a, b in P(q)]
    for q in ears or ([(-13, -126), (-22, -152), (-40, -180)], [(13, -126), (24, -156), (28, -186)]):
        ear(p, G(q), 27 * k, lw)
    p.shape(sm(P([(-34, -110), (-60, -74), (-68, -38), (-48, -8), (0, 0), (48, -8), (68, -38), (60, -74), (34, -110)]), 10), WHT, lw)
    for s, u in ((-1, 0), (1, -8)):
        p.shape(sm(P([(s * 46, -88), (s * 72, -112 + u), (s * 90, -108 + u), (s * 85, -86 + u), (s * 58, -62)]), 8), WHT, lw)
        p.poly(sm(P([(s * 42, -84), (s * 57, -92), (s * 60, -70), (s * 46, -60)]), 6), WHT)
    bunny(p, *G([(0, -106)])[0], .98 * k, 0, [], face, lw)
    for s in (-1, 1):
        T = lambda q: [P([(s * 37 + a * s * .98 - b * .17 * s, -24 + b + a * .17)])[0] for a, b in q]
        p.shape(sm(T([(-21, 14), (-23, -14), (-6, -33), (15, -29), (25, -4), (19, 23), (0, 31)]), 10), WHT, lw)
        p.shape(sm(T([(-11, 14), (-6, 2), (6, 2), (12, 13), (6, 21), (-6, 21)]), 8), COL, 0, None)
        for a, b in ((-11, -10), (2, -18), (14, -9)):
            p.blot(T([(a, b)])[0], 5.6 * k, COL, .08)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_hat(f, v):
    """모자 마술: turned over, tapped, and out it shoots: a rabbit with half a firework."""
    p = page(701)
    p.flare(pt(p, 4, -14), 90, 13, COL, .72, 8, rot=.42, sq=.94, rough=.16)
    pot(p, -6, 30, 1.08, -11)
    bunny(p, 0, 2, 1.0, 8)
    pot_front(p, -6, 30, 1.08, -11, .78)
    return inside(p)


def ic_hat_awake(f, v):
    """The great magician's: a wider firework, and two of them fight their way out of the hat."""
    p = page(702)
    p.flare(pt(p, 0, -14), 90, 15, COL, .9, 8, rot=.1, rough=.12)
    pot(p, 0, 28, 1.08, 3)
    bunny(p, 34, -10, .8, 20, ([(-15, -24), (-17, -54), (-8, -86)], [(16, -24), (30, -52), (46, -66)]), "grim")
    bunny(p, -25, 1, .86, -14)
    pot_front(p, 0, 28, 1.08, 3, .8)
    return inside(p)


def ic_rabbit(f, v):
    """Handed down: only the rabbit, and it comes down with all it has."""
    p = page(703)
    p.flare(pt(p, 0, 30), 98, 13, COL, .84, 8, rot=.05, sq=.78, rough=.05)
    rabbit(p, 0, 76, .92, lw=8)
    return inside(p)


# --- the cards --------------------------------------------------------------------------------------------------------------

def twice(f, v):
    """똑같은 카드: the same card twice, and now it has ears like the rabbit."""
    p = sheet(711)
    card(p, -34, -50, 62, -17, DIAMOND, -.05, pip=.82)
    card(p, 42, -56, 62, 15, DIAMOND, .05, pip=.82)
    form(p, [(-86, 92), (-84, 44), (-64, 8), (-34, -12), (4, -17), (42, -12), (70, 10), (88, 46), (92, 92), (40, 97), (-40, 97)])
    for q in ([(-46, -7), (-26, 3), (-6, -9)], [(12, -10), (32, 2), (54, -5)]):                              # where they went in
        ln(p, q, 7)
    eye(p, -22, 38, 15, "wide", .9, .1)
    eye(p, 26, 38, 15, "wide", -.9, .1)
    ln(p, [(-14, 72), (-4, 66), (6, 74), (18, 68)], 7)
    return fit(p)


def line(f, v):
    """줄줄이 스페이드: it goes through one after the other, and every hole is bigger than the one before."""
    p = sheet(712)
    def one(x, y, k, r, look):
        o = [(-37, 0), (-35, -26), (-26, -58), (-9, -76), (10, -76), (25, -59), (34, -28), (38, 0), (16, 5), (-14, 4)]
        p.shape(sm(at(p, o, x, y, 0, k), 10, (0, 7)), WHT, LW)
        suit(p, SPADE, x + 2 * k, y - 29 * k, r, 0, COL, 6)
        for ex in (-9, 11):
            eye(p, x + ex * k, y - 60 * k, 7.5 * k, "wide", *look)
    p.stroke(at(p, [(-76, 44), (-40, 34), (20, 16), (104, -44)]), 36, COL, press=[(0, .3), (.5, .7), (1, 1)], dry=.3, line=INK, lw=6, n=140)
    one(-74, 70, .9, 16, (.2, 1))
    one(-22, 84, 1.2, 26, (.1, 1))
    one(54, 102, 1.64, 42, (0, 1))
    card(p, 108, -56, 44, 52, SPADE, .12, pip=.6)
    return fit(p)


def club(f, v):
    """커다란 클로버: when this one goes up, the cloud over it has the form of what was on the card."""
    p = sheet(713)
    p.shape(sm(at(p, [(-16, 24), (-12, 52), (-26, 78), (-52, 92), (0, 97), (54, 91), (28, 78), (14, 52), (18, 24)]), 9), COL, LW)
    for g, c in ((LW, INK), (0, COL)):
        for dx, dy in ((0, 0), (2, 3)) if g else ((0, 0),):
            for x, y, r in ((-52, 2, 47), (54, 0, 46), (0, -62, 49), (0, -8, 30)):
                p.blot(pt(p, x + dx, y + dy), r + g, c, .06)
    p.stroke(at(p, [(0, -10), (-1, 20), (0, 60)]), 26, COL, press=EVEN, n=40)
    for x, y, r, a in ((-56, -2, 28, 150), (52, -4, 27, 180), (-4, -66, 29, 160), (-2, -4, 16, 200)):
        p.stroke(at(p, ring_pts((x, y), r, a, a + 150)), 7, WHT, .3, .5, n=50)
    slime(p, -56, 96, .84, -66, lw=7)
    slime(p, 60, 96, .84, 64, lw=7, kx=-1)
    return fit(p)


def heart(f, v):
    """하트는 둘에게: one heart, and both of them stand there and forget what they came for."""
    p = sheet(714)
    card(p, 4, -26, 98, 5, HEART, 0, pip=.72, lw=8)
    form(p, [(-92, 96), (-92, 60), (-78, 26), (-54, 10), (-26, 10), (-6, 28), (2, 60), (4, 96), (-40, 98)])
    form(p, [(-2, 96), (0, 66), (10, 38), (32, 22), (58, 23), (80, 40), (92, 68), (94, 95), (50, 98)])
    for x, y, r, d in ((-54, 44, 13, -6), (-24, 46, 14, 4), (28, 56, 13, -4), (56, 55, 13, 8)):
        suit(p, HEART, x, y, r, d, COL, 5)
    ln(p, [(-48, 70), (-38, 78), (-27, 70)], 6.5)
    ln(p, [(34, 79), (43, 86), (54, 78)], 6.5)
    return fit(p)


def four(f, v):
    """네 무늬 카드: all four on one card. It is so large that he can only just look round it."""
    p = sheet(721)
    for x, d in ((-40, -1), (30, 1)):
        limb(p, [(x, 78), (x + 3 * d, 112), (x + 15, 115)], 10)
    limb(p, [(76, 8), (78, 26), (62, 20)], 9.5)
    head(p, 74, -22, 30, None)
    for x in (73, 93):
        eye(p, x, -19, 6.5, "wide", .8, .1)
    topper(p, 86, -52, .92, 19)
    card(p, -10, 0, 98, -5, SPADE, pip=0, lw=8)
    for a, b, r, k in ((-41, -43, 33, SPADE), (17, -48, 33, HEART), (-35, 44, 37, DIAMOND), (22, 46, 33, CLUB)):
        suit(p, k, a, b, r, -5)
    for x, y, d in ((-80, 24, 1), (60, 4, -1)):                                                         # his fingers round its edges
        for u in (-12, 0, 12):
            limb(p, [(x - 9 * d, y + u), (x + 9 * d, y + u * .9)], 9.5)
    return fit(p)


def more(f, v):
    """가득 찬 모자: they all live in there. The hat is about to burst and nobody has room for his ears."""
    p = sheet(722)
    pot(p, 0, 6, 1.5, -3)
    p.shape(sm(at(p, [(38, 10), (46, -20), (40, -46), (52, -66), (74, -66), (84, -48), (80, -26), (84, 4)]), 9), WHT, LW)      # one that got its head out
    p.shape(sm(at(p, [(81, -60), (106, -50), (82, -43)]), 6, (0, 1, 2)), COL, 5.5)
    eye(p, 68, -50, 6.5, "wide", .6, .4)
    dove(p, -44, -86, .92, 6, -1)
    bunny(p, -18, -28, 1.34, -4, ([(-18, -20), (-42, -34), (-66, -20)], [(14, -24), (20, -58), (12, -92)]), "grim")
    pot_front(p, 0, 6, 1.5, -3, .84, 16)
    return fit(p)


def hide(f, v):
    """모자 밑에 숨기: nothing to be seen, only a hat. It has feet, though, and it looks back."""
    p = sheet(723)
    slime(p, 112, 97, .92, 4, "wide", 7, -1, -.4, kx=-1)
    for x, d in ((-26, -1), (14, 1)):
        limb(p, [(x, 60), (x + 2 * d, 92), (x + 15 * d, 95)], 10.5)
    topper(p, -8, 32, 1.62, -4, 1.0, 1, 27)
    p.shape(sm(at(p, [(-92, 40), (-50, 34), (-6, 34), (40, 34), (80, 30), (56, 58), (10, 72), (-36, 72), (-72, 60)]), 9), INK, 1.5)
    for x in (-24, 10):
        p.blot(pt(p, x, 54), 11.5, WHT, .06); p.blot(pt(p, x + 5, 53), 5, INK, .06)
    return fit(p)


def seven(f, v):
    """일곱 번째 카드: six stay in the hand, the seventh goes, and another one just like it goes after it."""
    p = sheet(724)
    for i in range(6):
        a = math.radians(-66 + 21 * i)
        card(p, -30 + math.sin(a) * 92, 76 - math.cos(a) * 92, 46, math.degrees(a), None)
    fist(p, -30, 74, .84, -86, sleeve=WHT)
    card(p, 72, -12, 47, 68, DIAMOND, .06, pip=.66)
    card(p, 112, -84, 47, 38, DIAMOND, -.08, pip=.66)
    return fit(p)


def face(f, v):
    """카드 뽑기: draw one. It has drawn one, and wishes it had not."""
    p = sheet(731)
    form(p, [(4, 97), (0, 50), (10, 4), (34, -26), (62, -28), (86, -4), (97, 42), (98, 97), (50, 98)])
    for a in (-34, 6):
        r = math.radians(a)
        card(p, -66 + math.sin(r) * 84, 80 - math.cos(r) * 84, 45, a, None)
    fist(p, -66, 82, .82, -84, sleeve=WHT)
    card(p, 32, 66, 41, 14, CLUB, .06, pip=.6)
    for y in (46, 60, 74):                                                                              # the stub that holds it
        limb(p, [(64, y + 7), (76, y + 9)], 9)
    eye(p, 32, -2, 13, "wide", 0, .9)
    eye(p, 63, -1, 14, "wide", -.4, .9)
    sweat(p, 84, -48, -48, 10)
    sweat(p, 6, -46, 232, 8)
    return fit(p)


def twist(p, pts, amp, w, turns, lw=5.5):
    """A paper ribbon that winds along pts like a corkscrew, thin where it begins: his colour outside, white inside."""
    c = curve(at(p, pts), 240)
    t = np.gradient(c, axis=0)
    t /= np.hypot(t[:, 0], t[:, 1])[:, None]
    n = np.c_[-t[:, 1], t[:, 0]]
    u = np.linspace(0, 1, 240)
    th = turns * math.pi * u
    m = c + n * (np.cos(th) * amp * np.interp(u, (0, .65, 1), (.35, 1, .5)))[:, None]
    e = t * (w / 2 * (.4 + .6 * u))[:, None]
    cut = [round(i / turns * 239) for i in range(turns + 1)]
    for side in (1, 0):
        for i in range(turns):
            if i % 2 == side:
                a, b = cut[i], cut[i + 1] + 1
                q = np.vstack([(m - e)[a:b], (m + e)[a:b][::-1]])
                p._fat(q, lw, INK)
                p.poly(q, WHT if side else COL)


def throw(f, v):
    """카드 던지기: out of the wrist, and the air is wound up behind it."""
    p = sheet(732)
    twist(p, [(-92, 88), (-50, 56), (0, 14), (60, -46)], 52, 64, 7, 6.5)
    fist(p, -104, 98, .92, -36, sleeve=WHT)
    card(p, 76, -62, 72, 40, SPADE, .1, pip=.62, lw=8)
    return fit(p)


def sit(f, v):
    """토끼 꺼내기: it has come down on a slime, his hat still on its head, and it does not mean to get up."""
    p = sheet(733)
    p.flare(pt(p, 0, 26), 122, 13, COL, .82, 8, rot=.34, sq=.8, rough=.06)
    form(p, [(-104, 90), (-98, 70), (-66, 60), (0, 64), (66, 59), (98, 70), (104, 90), (76, 100), (-76, 100)])
    rabbit(p, 0, 80, .86, lw=8, ears=[[(-24, -122), (-50, -148), (-66, -178)], [(24, -122), (54, -146), (78, -168)]])
    topper(p, 2, -44, .66, 5)
    eye(p, -90, 58, 13, "wide", -.5, -.7)
    eye(p, 90, 58, 13, "wide", .5, -.7)
    return fit(p)


TINT = (126, 75, 142)
BOOK = {
    "ic_magic_hat": flat(ic_hat),
    "ic_magic_hat_awake": flat(ic_hat_awake),
    "ic_sub_rabbit": flat(ic_rabbit),
    "t_twice": flat(twice),
    "t_line": flat(line),
    "t_club": flat(club),
    "t_heart": flat(heart),
    "t_four": flat(four),
    "t_more": flat(more),
    "t_hide": flat(hide),
    "t_seven": flat(seven),
    "l_face": flat(face),
    "l_card": flat(throw),
    "l_rabbit": flat(sit),
}
