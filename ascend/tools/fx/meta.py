"""THE ACCOUNT'S PICTURES (src/ui/meta/meta_art.gd): the two currencies, the packs the shop sells, and one small picture for every
page and thing of the account.

A currency is drawn in three sizes, each a drawing of its own and not a smaller print of the big one: the smaller it is shown, the
fewer lines it has and the fatter they are.
    coin_s  gem_s      beside a number (22 - 34 px)
    coin    gem        on a row, a button, a tile (36 - 80 px)
    coin_l  gem_l      alone on a page
COL = gold on what a coin is, blue on what a gem is, else whatever the page gives it."""
from cardbase import *
from cards_a import _pt as pt

TINT = (255, 180, 0)
MINI = 0.5                                         # the _s ones: half the page (nobody sees them larger)
WIDE, FULL = 256, 112                              # a page, and how much of it is radius 1: a picture fills its whole box


def flat(fn):
    return (fn, 1, 1, False)


def page(seed):
    return Page(WIDE, WIDE, seed, (WIDE / 2, WIDE / 2), FULL)


def mini(seed):
    return Page(round(WIDE * MINI), round(WIDE * MINI), seed, (WIDE * MINI / 2, WIDE * MINI / 2), FULL * MINI)


def T(p, k=1.0, x=0.0, y=0.0, deg=0.0, kx=1.0):
    return lambda q: at(p, q, x, y, deg, k, kx)


def ell(rx, ry, cx=0.0, cy=0.0, n=16, a0=0.0, a1=360.0):
    a = np.radians(np.linspace(a0, a1, n, endpoint=a1 - a0 < 359))
    return [(cx + math.cos(t) * rx, cy + math.sin(t) * ry) for t in a]


# --- the coin ---------------------------------------------------------------------------------------------------------

def _coin(p, k, x=0.0, y=0.0, deg=0.0, lw=LW, face="man", kx=1.0, ridge=True):
    """A thick coin seen a little from the side: its face, and the edge that shows at its lower right."""
    t = T(p, k, x, y, deg, kx)
    R = 80
    dx, dy = 13, 14
    out = []                                       # the face and its shadow side as one outline
    for a in np.radians(np.linspace(0, 360, 40, endpoint=False)):
        c, s = math.cos(a), math.sin(a)
        push = 1.0 if (c * dx + s * dy) > 0 else 0.0
        out.append((c * R - 6 + dx * push, s * R - 7 + dy * push))
    p.shape(sm(t(out), 4), COL, lw)
    if ridge:                                      # the milled edge
        for a in np.radians((-24, -4, 16, 36, 56, 76, 96, 114)):
            q = (math.cos(a) * R - 6, math.sin(a) * R - 7)
            p.stroke(t([(q[0] + 1, q[1] + 1), (q[0] + dx * .55, q[1] + dy * .55), (q[0] + dx, q[1] + dy)]), lw * .62, INK, .1, .2, n=14)
    p.shape(sm(t(ell(R, R * .985, -6, -7, 14)), 8), COL, lw * .62, lean=(0, 0))
    # the light that runs round its upper left
    p.stroke(t(ell(R - 13, R - 13, -6, -7, 9, 150, 258)), lw * 1.15, WHT, .4, .5, .08, n=60)
    if face == "man":                              # the stick man himself, as a king is on other coins
        p.stroke(t(ell(R - 21, R - 21, -6, -7, 14, -62, 236)), lw * .46, INK, .12, .3, .12, n=120)
        w = lw * 1.35
        p.stroke(t([(-7, 16), (-7, 34), (-7, 49)]), w * 1.15, INK, press=[(0, .9), (1, 1)], n=30)
        p.stroke(t([(-7, 24), (-26, 27), (-41, 40)]), w, INK, press=[(0, .9), (.6, 1), (1, .8)], n=40)
        p.stroke(t([(-7, 24), (13, 26), (29, 38)]), w, INK, press=[(0, .9), (.6, 1), (1, .8)], n=40)
        h = t([(-6, -15)])[0]
        p.blot((h[0] + lw * .2, h[1] + lw * .3), 34 * k + lw * .5, INK, .025)
        p.blot(h, 34 * k - lw * .42, WHT, .025)
        for ex in (4, 20):
            p.stroke(t([(-6 + ex, -23), (-5.4 + ex, -8)]), 8.6 * k, INK, .3, .3, n=14)
    elif face == "A":                              # the letter the game begins with, three strokes of a fat brush
        w = 19 * k
        p.stroke(t([(-44, 36), (-27, -6), (-6, -50)]), w, INK, .06, .3, .05, n=60)
        p.stroke(t([(-9, -50), (13, -10), (33, 38)]), w * 1.12, INK, .06, .25, .05, n=60)
        p.stroke(t([(-37, 13), (-6, 9), (30, 14)]), w * .8, INK, .15, .4, .05, n=40)


def coin_l(f, v):
    p = page(11)
    _coin(p, 1.08, 0, 0, -8)
    return p


def coin(f, v):
    p = page(12)
    _coin(p, 1.12, 0, 0, -8, 10.5, "A")
    return p


def coin_s(f, v):
    p = mini(13)
    _coin(p, .545, 0, 0, -8, 8.0, "A", ridge=False)
    return p


# --- the gem ----------------------------------------------------------------------------------------------------------

CUT = [(-47, -62), (6, -72), (52, -55), (90, -13), (4, 86), (-88, -10)]      # its outline ...
BELT = [(-88, -10), (-39, -2), (10, 1), (54, -5), (90, -13)]                   # ... the edge it is widest at
TOP = [(-22, -50), (28, -52)]                                                 # ... and what is left of the flat on top of it


def _gem(p, k, x=0.0, y=0.0, deg=0.0, lw=LW, lines=3, fill=COL):
    """A cut stone, its point down: flat faces, each edge one stroke of the pen, light on the left, its shadow on the right."""
    t = T(p, k, x, y, deg)
    p.poly_ink(t(CUT), fill, lw)
    # the faces that catch the light, and the one that lies in the dark
    p.poly(t([(-44, -57), (-22, -50), (-39, -5), (-80, -12)]), WHT)
    if lines > 1:
        p.poly(t([(-32, 4), (-4, 4), (3, 72)]), WHT)
        for i, (a, b) in enumerate((((68, -3), (18, 62)), ((78, -6), (27, 54)))):
            p.stroke(t([a, ((a[0] + b[0]) / 2 + 1, (a[1] + b[1]) / 2), b]), lw * (.5, .42)[i], INK, .2, .5, .1, n=40)
    w = lw * (.62 if lines > 1 else .8)
    p.stroke(t(BELT), w * 1.1, INK, .12, .16, .06, n=90)
    p.stroke(t([(-45, -60), (-39, -2), (4, 84)] if lines == 1 else [(-22, -50), (-39, -2)]), w, INK, .1, .2, .06, n=50)
    if lines > 1:
        p.stroke(t([(-39, -2), (-15, 45), (4, 84)]), w, INK, .1, .3, .06, n=50)
        p.stroke(t([(54, -5), (31, 42), (4, 84)]), w, INK, .1, .3, .06, n=50)
        p.stroke(t([(28, -52), (54, -5)]), w, INK, .1, .2, .06, n=40)
        p.stroke(t([(-46, -60), (-22, -50), (28, -52), (51, -55)]), w, INK, .15, .2, .06, n=60)
    else:
        p.stroke(t([(5, -70), (54, -5)]), w, INK, .1, .2, .06, n=40)
    if lines > 2:
        p.stroke(t([(-22, -50), (10, 1), (28, -52)]), w * .8, INK, .12, .2, .06, n=50)
        p.stroke(t([(10, 1), (8, 40), (5, 80)]), w * .7, INK, .12, .4, .06, n=40)


def _glint(p, x, y, r, w=5.0):
    """The one flash of light beside it."""
    for a, l in ((-90, 1.0), (0, .8), (90, .9), (180, .7)):
        p.dash(math.radians(a), r * .28, r * l, w, INK, pt(p, x, y), .3, .7)


def gem_l(f, v):
    p = page(21)
    _gem(p, 1.02, 0, -2, -5, 7.5, 3)
    return p


def gem(f, v):
    p = page(22)
    _gem(p, 1.03, 0, -2, -5, 10.5, 2)
    return p


def gem_s(f, v):
    p = mini(23)
    _gem(p, .525, 0, -1, -5, 8.2, 1)
    return p


# --- what the shop sells: more is more ----------------------------------------------------------------------------------

def _sack(p, x, y, k=1.0, lw=LW):
    """An open sack, its foot at (x, y), about 150 k px wide."""
    t = T(p, k, x, y)
    p.shape(sm(t([(-52, -96), (-66, -58), (-78, -22), (-66, 2), (-30, 9), (22, 9), (64, 3), (78, -22), (67, -58), (54, -96), (20, -88), (-18, -88)]), 9), WHT, lw)
    p.shape(sm(t([(-58, -98), (-28, -92), (0, -90), (28, -92), (58, -98), (62, -84), (30, -75), (0, -73), (-30, -75), (-62, -84)]), 7), COL, lw * .8)
    p.stroke(t([(-50, -68), (-58, -44), (-63, -20)]), 6, INK, .3, .5, n=40)
    p.stroke(t([(-22, -66), (-25, -46), (-24, -30)]), 5, INK, .3, .6, n=40)
    p.stroke(t([(47, -68), (56, -46), (60, -26)]), 5, INK, .3, .5, n=40)
    p.stroke(t([(20, -4), (36, -12), (44, -26)]), 5, INK, .3, .5, n=30)


def pack1(f, v):
    """one of them, and a small one"""
    p = page(31)
    _gem(p, .82, -14, -8, -8, 9, 2)
    _gem(p, .40, 66, 52, 14, 7.5, 1)
    return p


def pack2(f, v):
    """a handful"""
    p = page(32)
    _gem(p, .56, -46, -20, -16, 8, 2)
    _gem(p, .58, 46, -26, 13, 8, 2)
    _gem(p, .70, 0, 26, -3, 8.5, 2)
    return p


def pack3(f, v):
    """a heap"""
    p = page(33)
    _gem(p, .52, 2, -56, -8, 7.5, 2)
    _gem(p, .50, -56, -12, -20, 7.5, 2)
    _gem(p, .50, 58, -10, 18, 7.5, 2)
    _gem(p, .54, -30, 44, -10, 7.5, 2)
    _gem(p, .54, 32, 46, 9, 7.5, 2)
    _gem(p, .52, 1, 4, 2, 7.5, 2)
    return p


def pack4(f, v):
    """a sack that does not close any more"""
    p = page(34)
    p.shape(sm(at(p, [(-58, -10), (-40, -22), (0, -26), (40, -22), (58, -10), (40, 8), (-40, 8)]), 8), INK, 5)
    _gem(p, .46, -42, -30, -26, 7.5, 2)
    _gem(p, .46, 44, -32, 24, 7.5, 2)
    _gem(p, .58, 0, -46, -4, 7.5, 2)
    _sack(p, 0, 90, 1.02)
    return p


def pack5(f, v):
    """a chest full of them"""
    p = page(35)
    t = T(p, 1.0, 0, 0)
    # the lid, thrown back
    p.shape(sm(t([(-84, -34), (-90, -74), (-70, -94), (0, -100), (70, -94), (90, -74), (84, -34)]), 9, (0, 6)), WHT, 7.5)
    p.stroke(t([(-74, -42), (-76, -70), (-60, -82), (0, -87), (60, -82), (76, -70), (74, -42)]), 5, INK, .1, .1, n=120)
    for x, y, k, d in ((-52, -30, .46, -20), (52, -32, .46, 18), (-2, -44, .56, -5), (-26, -12, .44, -8), (28, -12, .44, 12)):
        _gem(p, k, x, y, d, 7.2, 2)
    # its box, before them
    p.shape(sm(t([(-92, -4), (-40, 0), (40, 0), (92, -4), (88, 60), (80, 84), (0, 89), (-80, 84), (-88, 60)]), 8, (0, 3)), WHT, 7.5)
    p.stroke(t([(-88, 22), (0, 27), (88, 22)]), 5, INK, .1, .1, n=60)
    for x in (-58, 58):
        p.poly(sm(t([(x - 9, 1), (x + 9, 1), (x + 8, 85), (x - 8, 85)]), 6, (0, 1, 2, 3)), INK)
    p.shape(sm(t([(-17, 8), (17, 8), (18, 36), (0, 46), (-18, 36)]), 7, (0, 1)), COL, 6.5)
    p.blot(t([(0, 21)])[0], 5.2, INK, .08)
    p.stroke(t([(0, 22), (0, 34)]), 5, INK, .1, .2, n=14)
    return p


def coins(f, v):
    """two stacks and the one that leans on them"""
    p = page(36)
    for x, y, n in ((-40, 78, 5), (34, 82, 3)):
        for i in range(n):
            j = (0, 4, -3, 3, -2)[i]
            t = T(p, 1.0, x + j, y - 20 * i)
            p.shape(sm(t([(-46, -8), (-40, -18), (0, -22), (40, -18), (46, -8), (45, 4), (30, 13), (0, 16), (-31, 13), (-45, 4)]), 7), COL, 7)
            for q in (-30, -14, 3, 20, 34):
                p.stroke(t([(q, 5 - abs(q) * .1), (q, 11 - abs(q) * .1)]), 4, INK, .2, .3, n=10)
        t = T(p, 1.0, x + (0, 4, -3, 3, -2)[n - 1], y - 20 * (n - 1))
        p.stroke(t([(-44, -7), (-20, 2), (0, 4), (22, 2), (44, -7)]), 4.5, INK, .2, .2, n=50)
        p.stroke(t([(-28, -11), (-10, -15), (6, -15)]), 6, WHT, .3, .5, n=30)
    _coin(p, .54, 56, -34, 10, 7.5, "A", ridge=False)
    return p


# --- one picture for every page and thing ---------------------------------------------------------------------------------

def quests(f, v):
    """a leaf torn from a pad: what is done has its tick"""
    p = page(41)
    t = T(p, 1.06, 0, 0, -5)
    p.shape(sm(t([(-62, -78), (-30, -81), (30, -79), (64, -81), (62, 0), (66, 74), (44, 82), (28, 76), (8, 84), (-12, 76), (-32, 84), (-46, 77), (-65, 80), (-61, 0)]), 7, (0, 3, 5, 6, 7, 8, 9, 10, 11, 12)), WHT, 9)
    for x in (-38, 0, 38):                          # the wire it hangs on
        p.stroke(t([(x - 4, -62), (x - 9, -84), (x, -96), (x + 7, -84), (x + 5, -66)]), 7, INK, .15, .2, n=40)
    for i, y in enumerate((-36, 2, 40)):
        p.stroke(t([(-8, y + 1), (18, y - 2), (42, y)]), 9, INK, .2, .3, n=40)
        if i < 2:
            p.stroke(t([(-48, y - 5), (-38, y + 8), (-18, y - 20)]), 13, COL, .16, .5, n=50)
        else:
            p.stroke(t([(-46, y - 8), (-26, y - 9), (-27, y + 10), (-45, y + 9), (-46, y - 9)]), 5.5, INK, .2, .2, n=60)
    return p


def shop(f, v):
    """a stall, its awning out"""
    p = page(42)
    t = T(p, 1.04, 0, 2)
    p.shape(sm(t([(-68, -34), (68, -34), (70, 82), (-70, 82)]), 7, (0, 1, 2, 3)), WHT, 9)
    p.shape(sm(t([(-44, 0), (6, 0), (6, 40), (-44, 41)]), 6, (0, 1, 2, 3)), WHT, 6.5)
    p.stroke(t([(-34, 28), (-20, 12), (-12, 7)]), 5, INK, .3, .5, n=24)
    p.shape(sm(t([(26, 4), (52, 4), (53, 80), (25, 80)]), 6, (0, 1, 2, 3)), COL, 6.5)
    p.blot(t([(34, 45)])[0], 4.6, INK, .1)
    # five cloths side by side
    for i in range(5):
        a, b = -86 + 34.4 * i, -86 + 34.4 * (i + 1)
        a1, b1 = -66 + 26.4 * i, -66 + 26.4 * (i + 1)
        p.shape(sm(t([(a1, -86), (b1, -86), (b, -36), (b - 4, -18), ((a + b) / 2, -10), (a + 4, -18), (a, -36)]), 6, (0, 1, 2, 6)), COL if i % 2 == 0 else WHT, 8)
    return p


def season(f, v):
    """the mountain one climbs in four weeks, a flag on its top"""
    p = page(43)
    t = T(p, 1.05, 0, 0)
    p.stroke(t([(16, -26), (17, -62), (15, -100)]), 9, INK, press=[(0, 1), (1, .7)], n=40)
    p.shape(sm(t([(17, -98), (44, -104), (62, -94), (88, -98), (76, -78), (86, -58), (60, -56), (42, -64), (18, -58)]), 7, (0, 3, 4, 5, 8)), COL, 8)
    p.shape(sm(t([(-98, 78), (-66, 34), (-52, 22), (-34, -2), (-8, -22), (16, -34), (34, -14), (44, 6), (62, 22), (74, 48), (100, 78), (40, 84), (-40, 84)]), 7, (0, 10)), WHT, 9)
    p.poly(sm(t([(14, -29), (30, -11), (40, 9), (30, 8), (24, 20), (12, 4), (2, 14), (-10, -14)]), 6, (0, 2, 3, 4, 5, 6)), COL)
    p.stroke(t([(-14, -13), (1, 14), (12, 5), (24, 20), (31, 8), (41, 9)]), 6, INK, .12, .2, n=70)
    # the way up
    for a, b in (((-70, 68), (-40, 60)), ((-24, 54), (6, 58)), ((22, 60), (40, 48)), ((28, 38), (4, 34)), ((-12, 31), (-26, 22))):
        p.stroke(t([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 1), b]), 6.5, INK, .3, .4, n=24)
    return p


def rank(f, v):
    """the cup"""
    p = page(44)
    t = T(p, 1.04, 0, 0)
    for s in (-1, 1):
        p.stroke(t([(s * 50, -66), (s * 84, -70), (s * 86, -34), (s * 66, -10), (s * 38, -4)]), 21, INK, press=[(0, .9), (1, .9)], n=70)
        p.stroke(t([(s * 50, -66), (s * 84, -70), (s * 86, -34), (s * 66, -10), (s * 38, -4)]), 6, WHT, press=[(0, 1), (1, .8)], n=70)
    p.shape(sm(t([(-58, 84), (-50, 58), (0, 54), (50, 58), (58, 84), (0, 89)]), 7, (0, 4)), WHT, 9)
    p.shape(sm(t([(-13, 12), (13, 12), (14, 40), (26, 58), (-26, 58), (-14, 40)]), 7, (0, 1, 3, 4)), COL, 8)
    p.shape(sm(t([(-60, -88), (0, -93), (60, -88), (59, -44), (42, -4), (18, 20), (0, 25), (-18, 20), (-42, -4), (-59, -44)]), 8, (0, 2)), COL, 9)
    p.stroke(t([(-58, -75), (0, -69), (58, -75)]), 6, INK, .15, .2, n=60)
    p.stroke(t([(-40, -54), (-36, -26), (-22, -2)]), 11, WHT, .3, .6, n=40)
    p.stroke(t([(2, -40), (12, -50), (12, -4)]), 9.5, INK, .15, .15, n=50)
    return p


def account(f, v):
    """his card: who he is"""
    p = page(45)
    t = T(p, 1.02, 0, 0, -4)
    p.shape(sm(t([(-96, -62), (0, -66), (96, -61), (98, 0), (95, 63), (0, 67), (-95, 63), (-98, 0)]), 8, (0, 2, 4, 6)), WHT, 9)
    p.shape(sm(t([(-78, -42), (-8, -44), (-7, 44), (-78, 45)]), 7, (0, 1, 2, 3)), COL, 6.5)
    h = t([(-43, -13)])[0]
    p.stroke(t([(-72, 43), (-62, 20), (-43, 13), (-24, 20), (-14, 43)]), 10, INK, press=[(0, .7), (.5, 1), (1, .7)], n=70)
    p.stroke(t([(-43, 6), (-43, 43)]), 11, INK, press=[(0, 1), (1, 1)], n=20)
    p.blot((h[0] + 1.5, h[1] + 2), 24, INK, .03)
    p.blot(h, 17.5, WHT, .03)
    for ex in (0, 9):
        p.blot((h[0] + ex, h[1] - 1), 3, INK, .1)
    for y, x1 in ((-28, 76), (-2, 62), (24, 72)):
        p.stroke(t([(14, y + 1), ((14 + x1) / 2, y - 1), (x1, y)]), 9, INK, .2, .35, n=40)
    return p


def slots(f, v):
    """three drawers, one pulled out: where the runs are kept"""
    p = page(46)
    t = T(p, 1.04, 0, 0)
    p.shape(sm(t([(-70, -88), (0, -91), (70, -88), (72, 0), (70, 84), (0, 87), (-70, 84), (-72, 0)]), 8, (0, 2, 4, 6)), WHT, 9)
    for y in (-60, 58):
        p.shape(sm(t([(-54, y - 17), (54, y - 17), (54, y + 16), (-54, y + 16)]), 6, (0, 1, 2, 3)), WHT, 6.5)
        p.stroke(t([(-15, y - 2), (0, y + 4), (15, y - 2)]), 8, INK, .2, .2, n=30)
    # the open one, with what lies in it
    p.poly(sm(t([(-55, -28), (55, -28), (62, 4), (-62, 4)]), 6, (0, 1, 2, 3)), INK)
    for x, d in ((-26, -8), (6, 4), (34, 10)):
        q = T(p, 1.0, x, -22, d)
        p.shape(sm(q([(-15, -14), (15, -15), (16, 24), (-16, 24)]), 5, (0, 1, 2, 3)), WHT if d != 4 else COL, 5.5)
    p.shape(sm(t([(-72, -6), (0, -4), (72, -6), (73, 32), (0, 36), (-73, 32)]), 7, (0, 2, 3, 5)), COL, 8)
    p.stroke(t([(-17, 10), (0, 17), (17, 10)]), 9, INK, .2, .2, n=30)
    return p


def jobs(f, v):
    """a hat waits for a head"""
    p = page(47)
    h = pt(p, 0, 34)
    p.stroke(at(p, [(-46, 100), (-30, 78), (0, 74), (30, 78), (46, 100)]), 11, INK, press=[(0, .7), (.5, 1), (1, .7)], n=70)
    p.blot((h[0] + 2, h[1] + 3), 43, INK, .025)
    p.blot(h, 35, WHT, .025)
    for x in (3, 21):
        p.stroke(at(p, [(x, 28), (x + 1, 42)]), 8, INK, .3, .3, n=16)
    hat(p, 0, -12, 1.18, -9, COL, 9)
    for x0, y0, x1, y1 in ((-74, -74, -60, -60), (76, -70, 62, -58), (-86, -32, -72, -30)):
        rush(p, [(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2), (x1, y1)], 7)
    return p


def _reel(p, t, lw=9):
    """one picture of a film, the mark that says: it plays"""
    p.shape(sm(t([(-94, -66), (0, -69), (94, -66), (96, 0), (94, 66), (0, 69), (-94, 66), (-96, 0)]), 8, (0, 2, 4, 6)), INK, lw * .5)
    for y in (-53, 53):
        for x in (-72, -36, 0, 36, 72):
            p.poly(sm(t([(x - 10, y - 7), (x + 10, y - 7), (x + 10, y + 7), (x - 10, y + 7)]), 5, (0, 1, 2, 3)), WHT)
    p.poly(sm(t([(-82, -37), (82, -37), (83, 37), (-83, 37)]), 6, (0, 1, 2, 3)), WHT)
    p.shape(sm(t([(-22, -30), (32, 1), (-22, 31)]), 9, (0, 1, 2)), COL, 6)


def ad(f, v):
    p = page(48)
    _reel(p, T(p, 1.04, 0, 0, -4))
    return p


def ad_s(f, v):
    """... beside a button's word: a frame and its mark, no more"""
    p = mini(148)
    t = T(p, .525, 0, 0, -3)
    p.shape(sm(t([(-88, -66), (0, -69), (88, -66), (91, 0), (88, 66), (0, 69), (-88, 66), (-91, 0)]), 8, (0, 2, 4, 6)), WHT, 8.5)
    p.shape(sm(t([(-26, -36), (42, 1), (-26, 38)]), 9, (0, 1, 2)), COL, 6)
    return p


def noads(f, v):
    """... and struck out"""
    p = page(49)
    _reel(p, T(p, .98, 0, 0, -4))
    way = at(p, [(-92, 78), (-20, 14), (30, -28), (94, -84)])
    p.stroke(way, 30, WHT, .04, .1, .03, n=90)
    p.stroke(way, 17, INK, .06, .4, .06, dry=.3, tines=2, n=90)
    return p


def gift(f, v):
    p = page(50)
    t = T(p, 1.04, 0, 4, -3)
    p.shape(sm(t([(-72, -20), (72, -20), (68, 82), (0, 86), (-68, 82)]), 7, (0, 1, 2, 4)), WHT, 9)
    p.shape(sm(t([(-16, -18), (16, -18), (15, 85), (-15, 85)]), 5, (0, 1, 2, 3)), COL, 7)
    p.shape(sm(t([(-84, -48), (0, -51), (84, -48), (83, -16), (0, -13), (-83, -16)]), 7, (0, 2, 3, 5)), WHT, 9)
    p.shape(sm(t([(-17, -50), (17, -50), (18, -14), (-18, -14)]), 5, (0, 1, 2, 3)), COL, 7)
    for s in (-1, 1):
        p.shape(sm(t([(0, -52), (s * 20, -88), (s * 50, -98), (s * 60, -78), (s * 40, -58)]), 9, (0,)), COL, 8)
        p.stroke(t([(s * 14, -62), (s * 28, -76), (s * 42, -80)]), 5.5, INK, .3, .5, n=30)
    p.shape(sm(t([(-13, -64), (12, -65), (14, -46), (-13, -45)]), 6), COL, 7)
    return p


def moon(f, v):
    """the monthly gems: one hangs from the moon"""
    p = page(51)
    t = T(p, 1.03, 0, 0)
    p.shape(sm(t([(30, -94), (-24, -84), (-66, -48), (-82, 4), (-64, 52), (-24, 84), (28, 90), (62, 76), (24, 58), (-6, 24), (-14, -16), (-2, -56)]), 9, (0, 7)), WHT, 9)
    p.stroke(t([(-10, -74), (-46, -42), (-62, 2), (-52, 38)]), 6.5, INK, .3, .5, n=60)
    p.blot(t([(-40, 40)])[0], 6.5, INK, .1)
    p.stroke(t([(27, -88), (38, -60), (40, -34)]), 5.5, INK, .1, .1, n=30)
    _gem(p, .52, 46, 2, 5, 8, 2)
    return p


def lock(f, v):
    p = page(52)
    t = T(p, 1.06, 0, 0, -4)
    for w, c in ((30, INK), (12, WHT)):
        p.stroke(t([(-37, 6), (-39, -42), (-26, -74), (0, -84), (27, -74), (39, -42), (37, 6)]), w, c, press=[(0, 1), (1, 1)], n=90)
    p.shape(sm(t([(-60, -10), (0, -15), (60, -10), (66, 30), (56, 76), (0, 84), (-56, 76), (-66, 30)]), 8, (0, 2)), COL, 9)
    p.stroke(t([(-46, 8), (-50, 34), (-44, 58)]), 9, WHT, .3, .5, n=30)
    p.blot(t([(0, 24)])[0], 12, INK, .06)
    p.stroke(t([(0, 26), (1, 54)]), 12, INK, .1, .25, n=24)
    return p


def _sword(p, x, y, deg, k=1.0, lw=8.5, blade=WHT):
    t = T(p, k, x, y, deg)
    p.shape(sm(t([(-11, 34), (-12, -70), (-1, -100), (12, -70), (12, 34)]), 7, (0, 2, 4)), blade, lw)
    p.stroke(t([(0, 26), (0, -20), (-1, -66)]), 5, INK, .1, .6, n=50)
    p.shape(sm(t([(-7, 46), (8, 46), (8, 82), (-7, 82)]), 5, (0, 1, 2, 3)), INK, lw * .4)
    p.shape(sm(t([(-36, 32), (0, 36), (36, 31), (34, 47), (0, 51), (-34, 48)]), 7), COL, lw * .9)
    p.blot(t([(0, 90)])[0], 14 * k, INK, .05)
    p.blot(t([(0, 90)])[0], 7.5 * k, COL, .05)


def swords(f, v):
    p = page(53)
    _sword(p, 6, -4, -43)
    _sword(p, -6, -4, 43)
    return p


BOOK = {n: flat(fn) for n, fn in {
    "coin_l": coin_l, "coin": coin, "coin_s": coin_s, "gem_l": gem_l, "gem": gem, "gem_s": gem_s,
    "pack1": pack1, "pack2": pack2, "pack3": pack3, "pack4": pack4, "pack5": pack5, "coins": coins,
    "quests": quests, "shop": shop, "season": season, "rank": rank, "account": account, "slots": slots, "jobs": jobs,
    "ad": ad, "ad_s": ad_s, "noads": noads, "gift": gift, "moon": moon, "lock": lock, "swords": swords,
}.items()}
