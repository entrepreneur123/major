"""WHAT COMES OUT OF THE WATER, AND THE NET (src/jobs/fisher_catch.gd, fisher_look.gd).

THE CATCH is drawn lying straight, its mouth to the right, in px of the game (foebase): the game lays the page along the
back of the body and bends it, so there is one drawing for every face and none for every bend. Frame 0 = the mouth open (out
of the water, into it), 1 = shut, 2 = the slap. Only the face changes: the same seed draws the same body.

THE NET is cords only: whoever is in it is seen through it."""
import os, sys
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "foes"))
from foebase import *
from cards_b import _within as within

SL = 3.5                                   # the line of the catch, px of the game


def page(hl, hh, seed, u=U):
    """A page hl px to both sides of the middle of the body and hh px up and down."""
    return Page(round(2 * hl * u), round(2 * hh * u), seed, (round(2 * hl * u) / 2, round(2 * hh * u) / 2), 50 * u)


def eye(p, x, y, r, dx=.3, dy=.1, mad=True, hurt=False):
    """The eye of something that has been pulled out of bed. dx, dy = where it looks; hurt = squeezed shut."""
    if hurt:
        ln(p, [(x + r * .9, y - r * 1.05), (x - r * .75, y - r * .1)], 3.6, head=.15, tail=.12)
        ln(p, [(x - r * .75, y - r * .1), (x + r * .9, y + r * .95)], 3.6, head=.12, tail=.15)
        return
    c = P(p, [(x, y)])[0]
    p.blot((c[0] + 1, c[1] + 1.6), (r + 2.9) * U, INK, .05)
    p.blot(c, r * U, WHT, .05)
    p.blot((c[0] + dx * r * U * .5, c[1] + dy * r * U * .5), r * U * .5, INK, .07)
    if mad:
        ln(p, [(x - r * 1.5, y - r * 1.75), (x, y - r * 1.3), (x + r * 1.55, y - r * .35)], 4.6, head=.25, tail=.2)


def coat(p, body, low):
    """The coloured back of a body: all of it above the line `low` (from the head to the tail)."""
    q = curve(P(p, low), 60)
    top = [(q[-1][0], -999), (q[0][0], -999)]
    within(p, body, lambda: p.poly(np.vstack([q, top]), COL))


def scales(p, at_, w=2.7, r=4.6, col=WHT):
    for x, y in at_:
        ln(p, [(x + r * .45, y - r), (x - r * .75, y), (x + r * .45, y + r)], w, col, .3, .35, n=22)


def rays(p, *ways, w=2.6, col=INK):
    for q in ways:
        ln(p, list(q), w, col, .25, .55, n=22)


# --- five of them -----------------------------------------------------------------------------------------------------------

def carp(f, v):
    """잉어: a high back, scales as big as plates, a pout."""
    p = page(67, 47, 710)
    m = [6.5, 0, 0][f]
    o = [3.0, 0, 1.5][f]
    form(p, [(20, -24), (12, -38), (-2, -42), (-15, -36), (-22, -20), (0, -16)], COL)
    rays(p, [(6, -26), (3, -36)], [(-5, -26), (-9, -34)])
    form(p, [(-32, -4), (-45, -18), (-62, -29), (-57, -11), (-53, 0), (-58, 12), (-63, 27), (-45, 17), (-32, 5)], COL, sharp=(2, 6))
    rays(p, [(-41, -6), (-54, -17)], [(-41, 6), (-55, 17)])
    form(p, [(6, 20), (-2, 34), (-13, 36), (-10, 20)], COL)
    if m:
        form(p, [(49, -7 - m), (57, 0), (49, 7 + m), (38, 6), (38, -4)], INK, 1)
    b = form(p, [(57 + o, -5 - m), (50, -15 - m * .3), (36, -24), (16, -30), (-4, -26), (-22, -14), (-37, -6), (-37, 6), (-22, 13), (0, 23), (20, 25), (38, 20),
                 (50, 12 + m * .5), (56 + o, 5 + m), (50, 2 + m * .6), (43, 0), (50, -1 - m * .5)])
    coat(p, b, [(80, -8), (58, -7), (44, 1), (30, 5), (8, 9), (-14, 6), (-40, 1), (-70, 0)])
    scales(p, [(14, -17), (3, -19), (8, -7), (-4, -8), (-8, -16), (-14, -5), (14, 2), (-23, -3), (2, 2)])
    ln(p, [(26, -19), (19, -6), (22, 8), (28, 15)], 3.8)
    if f == 1:
        ln(p, [(58, -1), (50, 0), (44, 4), (42, 9)], 3.6, head=.2)
    elif f == 2:
        ln(p, [(59, 0), (54, -2), (50, 2), (46, -1), (43, 2)], 3.4, head=.2, tail=.2)
    else:
        ln(p, [(57, -3 - m), (49, -1 - m * .4), (43, 0), (49, 2 + m * .5), (56, 4 + m)], 3.2, head=.1, tail=.1)
    form(p, [(14, 7), (5, 8), (-6, 17), (0, 22), (10, 18)], WHT, 3)
    rays(p, [(47, 11 + m * .5), (48, 19 + m), (44, 25 + m)], w=3.2)
    eye(p, 38, -10, 6.2, .35, .1, True, f == 2)
    return p


def catfish(f, v):
    """메기: a mouth as wide as its head, whiskers, and the rest of it is tail."""
    p = page(79, 41, 720)
    m = [7, 0, 0][f]
    # the far whisker, the long fin under it, the small one on its back
    ln(p, [(52, -8 - m), (62, -19 - m), (70, -18 - m * .5), (75, -26)], 4.0, head=.1, tail=.6)
    form(p, [(6, 12), (-14, 22), (-38, 22), (-58, 14), (-56, 4), (-20, 6)], COL)
    rays(p, [(-10, 12), (-14, 19)], [(-24, 12), (-28, 19)], [(-38, 9), (-43, 16)])
    form(p, [(8, -14), (-1, -30), (-13, -31), (-9, -14)], COL)
    form(p, [(-48, -3), (-60, -12), (-72, -13), (-74, 0), (-71, 13), (-60, 11), (-48, 5)], COL)
    if m:
        form(p, [(58, -7 - m), (64, 2), (57, 10 + m), (36, 8), (36, -3)], INK, 1)
    b = form(p, [(62, -6 - m), (54, -14 - m * .7), (38, -20), (20, -20), (0, -15), (-24, -9), (-52, -5), (-53, 4), (-26, 10), (-4, 17), (16, 23), (36, 22),
                 (52, 16 + m * .7), (60, 9 + m), (56, 4 + m * .8), (38, 3), (56, -1 - m * .7)])
    coat(p, b, [(80, -8), (62, -6), (50, 2), (34, 5), (14, 11), (-10, 6), (-30, 2), (-60, 1), (-80, 1)])
    for x, y, r in ((6, -8, 2.6), (-6, -3, 1.9), (-17, -5, 2.3), (17, -13, 1.7), (-31, -2, 1.7)):
        dab(p, x, y, r, INK)
    if f == 2:
        ln(p, [(63, 1), (57, 5), (51, 1), (45, 5), (38, 2)], 3.6, head=.15, tail=.2)
    elif f == 1:
        ln(p, [(63, 2), (54, 5), (42, 5), (32, 0), (29, -4)], 3.8, head=.15, tail=.3)
    else:
        ln(p, [(61, -4 - m), (54, -1 - m * .5), (38, 3), (54, 5 + m * .6), (60, 8 + m)], 3.2, head=.1, tail=.1)
    form(p, [(14, 9), (4, 11), (-5, 22), (2, 27), (12, 21)], WHT, 3)
    # the near whiskers
    ln(p, [(46, -9 - m * .5), (54, -25 - m * .5), (47, -33), (37, -35)], 4.4, head=.1, tail=.6)
    ln(p, [(48, 17 + m * .6), (50, 28 + m * .4), (42, 34), (33, 33)], 4.2, head=.1, tail=.6)
    ln(p, [(56, 13 + m * .8), (63, 23 + m * .5), (60, 33)], 4.0, head=.1, tail=.6)
    eye(p, 34, -10, 4.6, .4, .0, True, f == 2)
    return p


def puffer(f, v):
    """복어: 0 slim and in a hurry, 1 it has swallowed some air, 2 round: it hit something."""
    p = page(58, 52, 730)
    k = [.62, .86, 1.0][f]
    X, Y = 36 + 3 * k, 38 * k
    form(p, [(-30, -4), (-41, -10), (-53, -14), (-50, 0), (-54, 13), (-41, 10), (-30, 4)], COL, sharp=(2, 4))
    rays(p, [(-39, -3), (-48, -7)], [(-39, 3), (-48, 7)])
    form(p, [(-10, -Y + 6), (-18, -Y - 4), (-28, -Y - 2), (-24, -Y * .62)], COL)
    if f:                                           # its prickles stand up
        for a in (-118, -92, -64, -38, 34, 60, 84, 108, 134, 160, 202):
            t = math.radians(a)
            q = (math.cos(t) * X * .97, math.sin(t) * Y * .98)
            d = (5.5 + 2 * f) * (1 + .12 * math.sin(a * 7.0))
            e = (q[0] + math.cos(t) * d, q[1] + math.sin(t) * d)
            s = (-math.sin(t) * 3.6, math.cos(t) * 3.6)
            p.poly_ink(P(p, [(q[0] + s[0], q[1] + s[1]), e, (q[0] - s[0], q[1] - s[1])]), WHT, 2.4 * U)
    b = form(p, [(X * math.cos(t) - (5 * (1 - k) if math.cos(t) < 0 else 0), Y * math.sin(t) * (1 + .05 * math.sin(3 * t))) for t in np.linspace(0, TAU, 13)[:-1]])
    coat(p, b, [(80, -6), (40, -4), (26, 4 * k), (6, 8 * k), (-16, 5 * k), (-36, 0), (-60, 0)])
    for x, y, r in ((2, -.52, 4.2), (-11, -.30, 3.2), (-2, -.12, 2.2), (-22, -.42, 2.6), (14, -.74, 2.8), (-26, -.10, 2.0)):
        dab(p, x, y * Y, r, WHT)
    ln(p, [(-6, Y * .52), (0, Y * .62), (8, Y * .62)], 2.6)
    ln(p, [(-16, Y * .40), (-12, Y * .52)], 2.4)
    # a small thick mouth; when it is shut, cheeks
    if f == 0:
        disc(p, X + 1, 2, 5.4, INK, 3)
    elif f == 1:
        form(p, [(X - 4, -3), (X + 5, -4), (X + 7, 1), (X + 1, 2.5), (X + 7, 5), (X + 5, 9), (X - 4, 8)], WHT, 3)
    else:
        form(p, [(X - 5, -4), (X + 4, -7), (X + 8, -1), (X + 3, 2), (X + 8, 5), (X + 3, 10), (X - 5, 8)], WHT, 3)
        ln(p, [(X - 14, 10), (X - 10, 14), (X - 5, 14)], 3)
    form(p, [(3, 3), (-8, -1), (-19, 5), (-16, 13), (-4, 13)], WHT, 3)
    rays(p, [(-7, 5), (-14, 7)], w=2.4)
    eye(p, 20, -10 * k - 2, [7.2, 7.4, 8.0][f], [.5, .4, .2][f], [-.2, .1, .3][f], f == 1, False)
    return p


def sword(f, v):
    """황새치: most of it is in front of it."""
    p = page(85, 44, 740)
    m = [4.5, 0, 0][f]
    form(p, [(22, -16), (16, -37), (7, -40), (6, -28), (-2, -18), (-10, -12), (6, -10)], COL, sharp=(2,))
    rays(p, [(14, -20), (12, -32)])
    form(p, [(-44, -2), (-54, -18), (-70, -34), (-64, -14), (-59, 0), (-65, 14), (-72, 33), (-54, 18), (-44, 3)], COL, sharp=(2, 6))
    form(p, [(12, 12), (4, 28), (-7, 33), (-4, 14)], COL, sharp=(2,))
    if m:
        form(p, [(38, -2), (50, 3), (44, 10 + m), (30, 8)], INK, 1)
    b = form(p, [(81, -5 - m * 1.2), (58, -6 - m * .6), (42, -11), (24, -18), (4, -17), (-20, -10), (-48, -4), (-49, 3), (-22, 9), (4, 15), (24, 15), (40, 10 + m * .5),
                 (51, 5 + m), (46, 2 + m * .4), (40, 0), (58, -1 - m * .6)], sharp=(0, 12))
    coat(p, b, [(100, -5 - m * 1.2), (81, -4 - m * 1.2), (58, -3 - m * .6), (40, 0), (24, 3), (4, 4), (-22, 1), (-50, 0), (-80, 0)])
    if f == 2:                                      # (its bill has run into something: it rings)
        ln(p, [(66, -14), (72, -18), (78, -15)], 2.6)
        ln(p, [(68, 5), (74, 8), (79, 5)], 2.6)
    ln(p, [(22, -13), (17, -4), (19, 4), (23, 10)], 3.6)
    if f:
        ln(p, [(50, 4), (42, 3), (35, 6)] if f == 1 else [(51, 5), (46, 2), (42, 6), (37, 3)], 3.2, head=.2)
    form(p, [(12, 4), (2, 5), (-10, 13), (-4, 18), (8, 13)], WHT, 3)
    ln(p, [(-6, -6), (-18, -4), (-32, -1)], 2.8, WHT)
    eye(p, 30, -7, 5.4, .45, .1, True, f == 2)
    return p


def boot(f, v):
    """장화: nobody ordered it. Its sole has come off in front, and it bites."""
    p = page(56, 54, 750)
    m = [15, 6, 1.5][f]
    # the sole, hanging open in front; the nails that held it
    form(p, [(-38, 20), (-12, 19), (10, 21), (30, 25 + m * .5), (46, 22 + m), (51, 27 + m), (46, 33 + m), (26, 34 + m * .6), (4, 29), (-8, 28), (-12, 36), (-38, 36), (-42, 28)], COL, sharp=(0, 9, 10, 11))
    if f < 2:
        form(p, [(8, 17), (47, 14), (50, 22 + m * .8), (30, 24 + m * .5), (8, 23)], INK, 1)
    o = [(-36, 22), (-39, 4), (-37, -18), (-40, -38), (-20, -42), (-1, -38), (1, -20), (5, -8), (22, -6), (40, -1), (50, 9), (49, 17), (28, 18), (4, 21), (-16, 22)]
    b = form(p, o, COL, sharp=(3, 5))
    if f < 2:
        for x, d in ((21, .28), (32, .42), (43, .46)):
            p.poly(P(p, [(x - 4, 17.6), (x + 4, 17.2), (x + .6, 20 + m * d)]), WHT)
    # its mouth (turned over), a strap, light on the toe, a patch
    form(p, [(-43, -31), (-42, -43), (-20, -47), (2, -43), (4, -31), (-20, -34)], WHT, sharp=(0, 1, 3, 4))
    form(p, [(-31, -8), (-17, -11), (-15, 4), (-29, 6)], WHT, 3, sharp=(0, 1, 2, 3))
    rays(p, [(-33, -3), (-27, -3)], [(-24, -13), (-23, -7)], [(-19, -2), (-12, -3)], [(-23, 2), (-22, 8)], w=2.6)
    ln(p, [(26, 1), (36, 4), (41, 9)], 4.0, WHT)
    ln(p, [(-2, -12), (-8, -9), (-10, -5)], 3)
    if f == 2:
        ln(p, [(8, 1), (14, 4), (20, 2)], 3)
    return p


# --- the net --------------------------------------------------------------------------------------------------------------------

N = 1.15                                   # page px per px of the game: it is the largest thing he throws
CORD, EDGE = 3.6, 1.3                      # a cord and the ink on both its sides, px of the game


def cords(p, ways, knots=(), w=CORD, e=EDGE, hole=None):
    """All cords of a net at once: they run into one another at the knots, and nothing is painted between them. What sticks out
    over the outline `hole` is cut off."""
    keep = p.im
    p.im = Image.new("RGB", keep.size, OFF)
    p.d = ImageDraw.Draw(p.im)
    c = [curve(q, 41)[::4] for q in ways]
    for g, col in ((e, INK), (0, COL)):
        for q in c:
            p.stroke(q, (w + 2 * g) * N, col, press=[(0, 1), (1, 1)], rough=.05, n=60)
        for q in knots:
            p.blot(q, (w * .92 + g) * N, col, .12)
    if hole is not None:
        m = Image.new("L", keep.size, 0)
        ImageDraw.Draw(m).polygon([(x * SS, y * SS) for x, y in hole], fill=255)
        keep.paste(p.im, (0, 0), m)
        p.im = keep
        p.d = ImageDraw.Draw(p.im)


def rope(p, pts, w=3.6, e=1.8, n=240):
    p.stroke(pts, w * N, COL, press=[(0, 1), (1, 1)], rough=.05, line=INK, lw=e * N, n=n)


def lead(p, x, y, r, a=0.0):
    """One of the leads along its rim: a dull lump, a glint on it."""
    p.blot((x, y), r * N, INK, .1, .86, a)
    p.blot((x - r * .3 * N, y - r * .3 * N), r * .27 * N, WHT, .1)


def tie(p, x, y, r):
    """The knot it is thrown by."""
    p.blot((x + 1, y + 1.4), (r + 2.6) * N, INK, .08)
    p.blot((x, y), r * N, COL, .08)


def net_open(f, v):
    """Seen from above as it turns: 0 it has just left his hand, 1 half open, 2 as wide as it catches (its leads lie at radius 1)."""
    R, n, b, sag, slope = [(40, 6, 7, .70, .5), (84, 10, 10, .85, .6), (130, 14, 13, .945, .66)][f]
    s = round((R + 11) * 2 * N)
    p = Page(s, s, 760 + f, r=R * N)
    g = np.random.default_rng(761 + f)
    P_ = lambda a, d: polar(p.c, a, d * R * N)
    A = [TAU * (i + g.uniform(-.1, .1)) / b for i in range(b)]
    D = [1 + g.uniform(-.02, .02) for _ in range(b)]
    rim = []
    for i in range(b):
        a0, a1 = A[i], A[(i + 1) % b] + (TAU if i == b - 1 else 0)
        for t in np.linspace(0, 1, 9, endpoint=False):
            rim.append(P_(a0 + (a1 - a0) * t, (D[i] + (D[(i + 1) % b] - D[i]) * t) * (1 - (1 - sag) * math.sin(math.pi * t))))
    # the meshes: spirals to both sides; every other one begins further out, on a crossing: the meshes stay as large as they were
    lo = [.12, .10, .08][f]
    T = {d: [TAU * (i + g.uniform(-.06, .06)) / n + .2 for i in range(n)] for d in (-1, 1)}
    r0 = lambda i: lo if i % 2 == 0 or f == 0 else lo * math.exp([0, 3, 5][f] * TAU / n / (2 * slope))
    ways = [[P_(T[d][i], .02)] * (r0(i) == lo) + [P_(T[d][i] + d * slope * math.log(q / lo), q) for q in np.geomspace(r0(i), 1.1, 12)] for d in (-1, 1) for i in range(n)]
    knots = []
    for i in range(n):
        for j in range(n):
            for m in range(-1, 4):
                q = lo * math.exp((T[-1][j] - T[1][i] + TAU * m) / (2 * slope))
                if max(r0(i) * .97, r0(j) * .97, .2) < q < sag - .03:
                    knots.append(P_(T[1][i] + slope * math.log(q / lo), q))
    cords(p, ways, knots, [4.4, 3.9, CORD][f], hole=rim)
    rope(p, rim + rim[:2], 4.2, 1.9, 260)
    for i in range(b):
        lead(p, *P_(A[i], D[i]), [6.4, 6.0, 5.6][f], A[i])
    tie(p, p.c[0], p.c[1], [6, 5.2, 4.8][f])
    return p


def net_lie(f, v):
    """Over them: 0 one body, 1 a heap, 2 a row of them. The game stretches it to whoever is in it; the middle of its near rim
    is the floor, w and h what it is drawn for (LIE_W, LIE_H of fisher_look.gd)."""
    w, h, n, m, b = [(50, 128, 2, 3, 5), (84, 158, 4, 4, 7), (124, 134, 5, 3, 9)][f]
    p = Page(round((w + 13) * 2 * N), round((h + 34) * N), 770 + f, ((w + 13) * N, (h + 20) * N), 100 * N)
    X = lambda x, y: (p.c[0] + x * N, p.c[1] + y * N)
    wide = lambda t: w * (.10 + .90 * math.sin(min(1.0, t * 1.02) * math.pi / 2) ** (.72 if f != 0 else .8))
    M = lambda u, t: X(math.sin((u - .5) * math.pi * .97) * wide(t), -h * (1 - t) + (9 * t - 3) * math.cos((u - .5) * math.pi) - 6.3 * t * t)
    c = .9 * m / n
    ways = []
    for i in range(-m, n + m + 1):
        for s in (-1, 1):
            q = [(i / n + s * t * c + .08, t) for t in np.linspace(.03, 1.02, 24)]
            q = [M(u, t) for u, t in q if -.05 <= u <= 1.05]
            if len(q) > 2:
                ways.append(q)
    knots = [M(i / n + .08 + t * c, t) for i in range(-m, n + m + 1) for j in range(-m, n + 2 * m + 1) for t in [(j - i) / (2 * n * c)] if .16 < t < .93 and .05 < i / n + .08 + t * c < .95]
    rim = [M((i + t) / b, 1 - .055 * math.sin(math.pi * t)) for i in range(b) for t in np.linspace(0, 1, 7, endpoint=False)]
    o = [X(0, -h)] + [M(0, t) for t in np.linspace(.02, 1, 14)[:-1]] + rim + [M(1, t) for t in np.linspace(1, .02, 14)] + [X(0, -h)]
    cords(p, ways, knots, hole=o)
    rope(p, o, 3.6, 1.9, 300)
    for i in range(b + 1):
        lead(p, *M(i / b, 1.0), 5.6, i)
    rope(p, [X(1, -h - 3), X(9, -h - 10), X(18, -h - 4), X(25, -h + 7)], 3.2, 1.7, 50)
    tie(p, *X(0, -h), 5.6)
    return p


def net_bunch(f, v):
    """All of it hanging from one hand (at the middle of the page's top): 0 before the throw, 1 drawn up with nobody in it."""
    w, h, b = [(27, 52, 5), (31, 86, 5)][f]
    p = Page(round((w + 13) * 2 * N), round((h + 32) * N), 780 + f, ((w + 13) * N, 17 * N), 50 * N)
    X = lambda x, y: (p.c[0] + x * N, p.c[1] + y * N)
    fat = [[.22, .40, .82, 1.0, .92], [.16, .26, .60, 1.0, .80]][f]
    W_ = lambda t: w * np.interp(t, [0, .2, .55, .85, 1], fat)
    M = lambda u, t: X((2 * u - 1) * W_(t) + 2.5 * math.sin(t * 4), h * t)
    rim = [M((i + t) / b, 1 - .10 * math.sin(math.pi * t) + .05 * ((i % 2) * 2 - 1)) for i in range(b) for t in np.linspace(0, 1, 7, endpoint=False)]
    o = [M(0, t) for t in np.linspace(0, .95, 10)] + rim + [M(1, t) for t in np.linspace(.95, 0, 10)]
    ways = [[M(u0 + (u1 - u0) * t, t) for t in np.linspace(0, 1.04, 9)] for u0, u1 in ((.05, .62), (.95, .38), (.35, .95), (.65, .05))]
    cords(p, ways, w=3.4, hole=o)
    rope(p, o, 3.4, 1.8, 200)
    for i in range(b + 1):
        lead(p, *M(i / b, 1.0 + .05 * ((i % 2) * 2 - 1)), 5.4, i)
    rope(p, [X(-7, -3), X(-3, -8), X(4, -8), X(7, -2)], 3.2, 1.7, 40)
    tie(p, *X(0, 1), 5.0)
    return p


# --- what else was in the water: it hangs in the net ----------------------------------------------------------------------------------

def bit(w, h, seed):
    """It is held by the middle of its top."""
    return Page(round(w * U), round(h * U), seed, (w * U / 2, 12 * U), 50 * U)


def weed(f, v):
    p = bit(48, 62, 790)
    for q, w in (([(-1, 0), (-9, 12), (-6, 24), (-14, 40)], 8), ([(2, 0), (10, 11), (7, 24), (14, 36)], 7.4), ([(0, -2), (3, 14), (-2, 28), (3, 45)], 9)):
        p.stroke(P(p, q), w * U, COL, press=[(0, .5), (.3, 1), (.6, .8), (1, .06)], line=INK, lw=2.6 * U, n=60)
    ln(p, [(1, 9), (1, 20), (0, 30)], 2.2)
    return p


def crab(f, v):
    """It holds on with one claw, and snaps with the other."""
    p = bit(68, 65, 791)
    for s in (-1, 1):
        for y, a in ((25, 0), (30, 4), (34, 9)):
            limb(p, [(s * 11, y), (s * 20, y - 2 + a * .4), (s * 24, y + 7 + a * .7)], 3.4)
    limb(p, [(9, 20), (15, 12), (10, 6)], 4)
    limb(p, [(-10, 20), (-20, 14), (-21, 7)], 4)
    o = [6, 1][f]
    form(p, [(4, 8), (3, 0), (8, -4), (15, -1), (16, 7), (10, 11)], COL, 3)
    form(p, [(-26, 9), (-29, 1 - o * .3), (-25, -4), (-22 - o * .3, 1), (-19 + o * .3, 1), (-15, -3), (-14, 4), (-18, 10)], COL, 3, sharp=(2, 5))
    form(p, [(-17, 26), (-12, 18), (0, 16), (12, 18), (17, 26), (11, 35), (0, 37), (-11, 35)], COL, 3.2)
    for x in (-5, 6):
        disc(p, x, 16, 5.0, WHT, 2.6)
        dab(p, x + .9, 16.6, 2.0)
    ln(p, [(-4, 29), (0, 27.4), (5, 29)], 2.6)
    return p


def shoe(f, v):
    """The other one."""
    p = bit(62, 52, 792)
    form(p, [(-16, 27), (6, 27), (22, 27), (23, 33), (4, 33.5), (-4, 32), (-6, 35), (-17, 35)], WHT, 3)
    form(p, [(-16, 27), (-17, 13), (-15, 0), (-4, 1), (3, 0), (4, 11), (12, 15), (21, 19), (23, 27), (4, 27.5)], COL, 3.2, sharp=(2, 4))
    form(p, [(-18, 5), (-17, -3), (-5, -1), (5, -3), (6, 4), (-5, 7)], WHT, 3)
    ln(p, [(0, 12), (-5, 13)], 2.4)
    ln(p, [(3, 16), (-2, 18)], 2.4)
    return p


def patch(f, v):
    """It has been mended."""
    p = bit(54, 48, 793)
    form(p, [(-15, -1), (-2, 2), (14, -2), (16, 12), (13, 26), (-1, 24), (-16, 27), (-14, 12)], COL, 3, sharp=(0, 2, 4, 6))
    for a, b in (((-19, 6), (-11, 7)), ((-20, 18), (-11, 17)), ((-7, -4), (-6, 5)), ((6, -5), (6, 4)), ((11, 5), (20, 4)), ((11, 17), (19, 19)), ((-7, 21), (-8, 30)), ((6, 20), (7, 29))):
        ln(p, [a, b], 2.6, head=.2, tail=.25)
    return p


def minnow(f, v):
    """The very small one: 27 px long in the game, so its line is as fat as it can bear."""
    k = 4.0
    p = Page(round(31 * k), round(20 * k), 795, (15.5 * k, 10 * k), 50 * k)
    Q = lambda *q: sm([(p.c[0] + x * k, p.c[1] + y * k) for x, y in q], 10)
    p.shape(Q((-6, 0), (-10, -4.4), (-13, -5.6), (-11.4, 0), (-13, 5.6), (-10, 4.4)), COL, 1.9 * k)
    p.shape(Q((-1, -4), (-3, -7.2), (4, -7), (5, -4)), COL, 1.9 * k)
    b = Q((13, .6), (9.4, -4.2), (3, -5.8), (-3, -3.4), (-8, 0), (-3, 3.6), (3, 5.6), (9.6, 4.4))
    p.shape(b, WHT, 1.9 * k)
    within(p, b, lambda: p.poly(Q((20, -1), (8, .6), (0, 1.6), (-9, 0), (-12, -14), (20, -14)), COL))
    p.blot((p.c[0] + 7 * k, p.c[1] - 1.2 * k), 1.9 * k, INK, .06)
    return p


K = 0.64                                   # kept as finely as the enemies are (tools/gen_fx.py)
SEA = {
    "carp": (carp, 3, 1, True, K),
    "catfish": (catfish, 3, 1, True, K),
    "puffer": (puffer, 3, 1, True, K),
    "sword": (sword, 3, 1, True, K),
    "boot": (boot, 3, 1, True, K),
    "minnow": (minnow, 1, 1, True, K),
    "net_open": (net_open, 3, 1, False, .75),
    "net_lie": (net_lie, 3, 1, False, .75),
    "net_bunch": (net_bunch, 2, 1, False, .75),
    "in_weed": (weed, 1, 1, False, K),
    "in_crab": (crab, 2, 1, False, K),
    "in_shoe": (shoe, 1, 1, False, K),
    "in_patch": (patch, 1, 1, False, K),
}
