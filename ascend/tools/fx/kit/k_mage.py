"""마법사: a black hat with a tired tip, a staff with a ball on it, and magic, which is always one fat brush stroke that winds up."""
from kitbase import *
from toys_cards import union
from cards_b import _fig as fig
from cards_c import _fit as fit

ORANGE, ICE, BOLT = (235, 149, 0), (61, 155, 217), (29, 26, 204)


# --- his things ---------------------------------------------------------------------------------------------------------

def curl(x, y, a, r0, r1, turns, sq=1.0, ease=.85, n=30):
    """A way that winds round (x, y) from a degrees, from radius r0 to r1."""
    a = math.radians(a)
    return [(x + math.cos(a + turns * TAU * t) * (r0 + (r1 - r0) * t ** ease), y + math.sin(a + turns * TAU * t) * (r0 + (r1 - r0) * t ** ease) * sq)
            for t in np.linspace(0, 1, n)]


def magic(p, pts, w, lw=7.0, col=COL, light=.24, head=.3, tail=.5, dry=.12, lit=(.16, .62)):
    """A stroke of magic: ink first, the colour a little inside it, a light along its back."""
    q = at(p, pts)
    p.stroke(q, w + 2 * lw, INK, head * .7, tail, .05, 0, 0, n=140)
    c = curve(q, 100)
    p.stroke(c[2:-9:3], w, col, head * .9, tail * 1.05, .05, dry, n=140)
    if light:
        p.stroke(c[int(lit[0] * 100):int(lit[1] * 100):3], w * light, WHT, .4, .7, .06, .1, n=80)


def whorl(p, x, y, r, a=0.0):
    """How magic is wound up inside a ball: a white curl round its middle."""
    p.stroke(at(p, curl(x, y, a, r * .1, r * .62, 1.25)), r * .24, WHT, .25, .45, .06, n=90)


def ball(p, x, y, r, a=0.0, lw=LW, col=COL):
    """The ball on his staff: magic wound up tight."""
    o = [(math.cos(t) * r * q, math.sin(t) * r * q) for t, q in zip(np.linspace(0, TAU, 9, endpoint=False), (1, .97, 1.02, 1, .97, 1.03, .98, 1.01, .98))]
    p.shape(sm(at(p, o, x, y), 10), col, lw)
    whorl(p, x, y, r, a)


def bolt(p, x, y, k=1.0, deg=0.0, lw=LW, m=1):
    """One throw of magic: a ball that flies along deg, licks of it torn off behind; about 104 k px long, 48 k px high, the ball at (x, y)."""
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    licks = (([(-80, -2), (-58, 4), (-34, 1), (0, 2)], 40), ([(-58, -30), (-44, -20), (-24, -13), (2, -10)], 24), ([(-66, 27), (-48, 22), (-26, 13), (2, 10)], 24))
    grow = [(0, .02), (.3, .34), (.7, .85), (1, 1)]
    for q, w in licks:
        p.stroke(T(q), w * k + 2 * lw, INK, press=[(0, .1), (.3, .45), (.7, .9), (1, 1)], n=70)
    ball(p, x, y, 24 * k, deg, lw)
    for q, w in licks:
        p.stroke(T(q), w * k, COL, press=grow, n=70, rough=.07)
    whorl(p, x, y, 24 * k, deg + 60)


def cone(p, x, y, k=1.0, deg=0.0, m=1, lw=LW):
    """His hat, the middle of its brim at (x, y), about 112 k px wide, 84 k px high, its tip hangs to the left (m = -1: right)."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-26, 2), (-26, -22), (-20, -44), (-30, -53), (-46, -52), (-58, -44), (-54, -62), (-38, -75), (-16, -78), (4, -68), (18, -46), (25, -20), (27, 2)]), 10, (5,)), INK, 1.5)
    p.poly(sm(T([(-26, 1), (-27, -13), (0, -18), (25, -13), (27, 1), (0, -4)]), 8, (0, 1, 3, 4)), COL)
    p.stroke(T([(2, -58), (12, -42), (17, -25)]), 6.5 * k ** .5, WHT, .35, .5, n=40)
    p.shape(sm(T([(-58, 4), (-40, -3), (-14, -6), (14, -6), (40, -2), (58, 7), (52, 13), (26, 7), (0, 5), (-28, 6), (-52, 11)]), 9), INK, 2)


def staff(p, x, y, k=1.0, deg=0.0, r=17, ln=150, up=40, lw=LW, turn=0.0):
    """His staff, held at (x, y): `up` px of it above the hand, the ball on top; deg = how far it leans to the right."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.stroke(T([(0, ln - up), (1, 20), (0, -up)]), 9.5 * k ** .5, INK, press=[(0, .85), (.5, 1), (1, 1)], n=60)
    p.blot(T([(0, ln - up)])[0], 4.5 * k ** .5, INK, .05)
    p.shape(sm(T([(-5, -up + 6), (-11, -up - 8), (11, -up - 8), (5, -up + 6)]), 6), INK, 2)
    c = T([(0, -up - r - 2)])[0]
    ball(p, c[0] - p.c[0], c[1] - p.c[1], r * k, turn, lw)


def goo(p, pts, fill=WHT, lw=LW, sharp=()):
    """A slime in whatever form it has just been forced into."""
    p.shape(sm(at(p, pts), 10, sharp), fill, lw)


def sheet(seed):
    """A page with a wide margin: a scene may stand anywhere on it, fit() lays it into the real page."""
    return Page(380, 380, seed, (190, 190), 100)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_blast(f, v):
    """마력 폭발: magic bursts open, three arms of it, seen from above."""
    p = page(601)
    for a, w, t in ((200, 38, .6), (318, 32, .56), (80, 34, .58)):
        magic(p, curl(0, 0, a, 23, 98, t), w, 8, head=.35, tail=.5)
    p.blot(pt(p, 0, 0), 25, INK, .08)
    p.blot(pt(p, 0, 0), 14, WHT, .1)
    return p


def ic_fire(f, v):
    """불덩이: a great ball of fire comes down on the slant, its flames licked back."""
    p = page(602)
    o = [(-46, 88), (-80, 68), (-90, 30), (-76, -4), (-66, -24), (-78, -62), (-52, -44), (-36, -44), (-34, -72), (-52, -102), (-18, -90), (2, -62), (16, -56), (42, -76), (46, -104), (68, -76),
         (58, -44), (56, -30), (76, -28), (102, -44), (92, -6), (64, 10), (50, 18), (66, 26), (90, 22), (66, 50), (38, 64), (8, 86), (-20, 92)]
    p.shape(sm(at(p, o, 0, 3, 0, .93), 9, (5, 9, 14, 19, 24)), COL, 8.5)
    q = [(-40, 72), (-66, 58), (-72, 30), (-58, 8), (-50, -14), (-34, -2), (-22, -14), (-26, -42), (-2, -24), (6, -8), (26, -22), (34, -44), (38, -16), (22, 8), (20, 20), (42, 22), (18, 44), (-4, 64), (-20, 74)]
    p.poly(sm(at(p, q, 0, 3, 0, .93), 9, (4, 7, 11, 15)), WHT)
    p.shape(sm(at(p, [(-52, 50), (-52, 28), (-40, 16), (-34, 2), (-22, 16), (-8, 24), (-4, 40), (-16, 56), (-36, 60)], 0, 3, 0, .93), 9, (3,)), COL, 0, None)
    return p


def icicle(p, x, y, deg, l, w, bend=0.0, lw=8.0):
    """One spike of ice, its foot at (x, y), as a brush would do it: bent, thickest at its foot, white on the side of the light."""
    T = lambda q: at(p, q, x, y, deg)
    B = lambda t: bend * t * t
    o = [(-w, 4), (-w * .92 + B(.3), -l * .3), (-w * .6 + B(.56), -l * .56), (-w * .42 + B(.62), -l * .6), (B(1), -l), (w * .5 + B(.6), -l * .6), (w * .72 + B(.52), -l * .54), (w * .95 + B(.3), -l * .3), (w, 4)]
    p.shape(sm(T(o), 8, (0, 2, 3, 4, 5, 6, 8)), COL, lw)
    p.poly(sm(T([(-w * .94, 2), (-w * .86 + B(.3), -l * .3), (-w * .5 + B(.58), -l * .58), (B(1) - 1, -l * .97), (-w * .06 + B(.55), -l * .5), (-w * .34 + B(.3), -l * .3), (-w * .2, 2)]), 8, (0, 3, 5, 6)), WHT)


def ic_ice(f, v):
    """얼음 기둥: a crown of ice breaks out of the floor."""
    p = page(603)
    for q in ((-34, 66, -54, 74, 19, -12), (36, 66, 52, 68, 19, 14), (-24, 70, -28, 126, 25, -14), (28, 70, 23, 136, 26, 14), (0, 78, -5, 174, 31, 10)):
        icicle(p, *q)
    for o in ([(-88, 60), (-62, 42), (-38, 64), (-54, 84)], [(-52, 80), (-20, 58), (10, 74), (-2, 95), (-36, 97)], [(12, 78), (34, 56), (62, 72), (46, 93)], [(54, 60), (74, 42), (92, 58), (70, 79)]):
        p.poly_ink(at(p, o), WHT, 7)
    return p


def ic_bolt(f, v):
    """번개 폭풍: a bolt as thick as a tree, the floor jumps where it strikes."""
    p = page(604)
    p.flare(pt(p, -8, 64), 74, 13, COL, .5, 8, rot=.25, sq=.42)
    p.flare(pt(p, -12, 66), 48, 9, WHT, .5, 0, None, rot=.1, sq=.42)
    for o in ([(-86, 34), (-66, 6), (-46, 20), (-58, 44)], [(52, 44), (62, 10), (88, 20), (84, 48)]):       # slabs of the floor
        p.poly_ink(at(p, o), WHT, 7)
    o = [(-18, -104), (62, -98), (32, -46), (74, -46), (24, 14), (50, 14), (-24, 90), (-14, 36), (-52, 40), (-18, -20), (-62, -18)]
    p.poly_ink(at(p, o), COL, 9)
    p.stroke(at(p, [(4, -90), (-16, -58), (-34, -34)]), 15, WHT, .3, .5, n=30)
    p.stroke(at(p, [(34, -30), (12, -4), (-8, 18)]), 12, WHT, .3, .6, n=30)
    return p


def ic_sub(f, v):
    """Handed down: one great drop of it comes down and splashes."""
    p = page(605)
    p.flare(pt(p, -2, 58), 82, 13, COL, .56, 8, rot=.1, sq=.4)
    p.flare(pt(p, -2, 58), 58, 9, WHT, .56, 0, None, rot=.3, sq=.4)
    way = [(44, -102), (34, -66), (10, -30), (-4, 20)]
    p.stroke(at(p, way), 100, INK, press=[(0, .1), (.4, .5), (.8, .92), (1, 1)], n=90)
    ball(p, -6, 26, 44, 40, 8.5)
    p.stroke(at(p, way), 82, COL, press=[(0, .01), (.06, .08), (.4, .5), (.8, .95), (1, 1)], n=90)
    p.stroke(at(p, [(22, -62), (4, -36), (-18, -14)]), 10, WHT, .4, .6, n=40)
    whorl(p, -6, 30, 44, 100)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

F = [(0, .9), (.5, 1), (1, .9)]


def echo_three(f, v):
    """메아리 세 발: three hats, one on the other, and each of them spits."""
    p = sheet(611)
    fig(p, 1.12, None, head=(2, 48), neck=(1, 70), hip=(-1, 104), el1=(26, 86), ha1=(46, 70), el2=(-24, 86), ha2=(-46, 72), kn1=(15, 118), ft1=(20, 140), kn2=(-14, 118), ft2=(-24, 139), lw=8)
    eye(p, -3, 47, 5.5, "wide", .2, -1)
    eye(p, 15, 47, 6, "wide", .2, -1)
    for x, y, k, d, m, q in ((0, 28, 1.0, 3, 1, (-96, -14, 186)), (6, -18, .92, -5, -1, (100, -58, -8)), (-2, -60, .84, 8, 1, (-84, -108, 206))):
        bolt(p, q[0], q[1], .84, q[2], m=m)
        cone(p, x, y, k, d, m)
    return fit(p)


def snake(p, x, y, k, deg, m=1):
    """The head of a magic that bites: mouth open to +x."""
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-24, -22), (-4, -34), (22, -32), (44, -20), (46, -10), (18, -4), (8, 2), (20, 8), (40, 14), (36, 26), (14, 30), (-10, 26), (-24, 20)]), 9, (4, 6, 8)), COL, LW)
    p.poly(sm(T([(-34, -16), (-20, -20), (-20, 18), (-34, 14)]), 6), COL)
    c = T([(4, -18)])[0]
    p.blot(c, 9.5 * k, INK, .06); p.blot(c, 6.5 * k, WHT, .06); p.blot(T([(7, -17)])[0], 3.4 * k, INK, .06)
    p.stroke(T([(-8, -32), (8, -27), (18, -25)]), 7 * k ** .5, INK, .2, .3, n=20)


def split(f, v):
    """세 갈래 마법: the magic grows three heads, a big one and two small ones, and each has its own lunch."""
    p = sheet(612)
    foe(p, 84, 42, .95, eyes="wide", deg=8)
    foe(p, 66, -58, .6, eyes="wide", deg=-8, lw=6.5)
    foe(p, 78, 104, .6, eyes="wide", deg=6, lw=6.5)
    union(p, [([(-74, 44), (-46, 20), (-14, 14), (14, 12)], 48, [(0, .6), (.4, .9), (1, 1)]), ([(-60, 30), (-44, -20), (-20, -58), (8, -72)], 30, [(0, .9), (1, .9)]),
              ([(-60, 34), (-36, 66), (-6, 82), (20, 84)], 30, [(0, .9), (1, .9)])], COL, LW)
    snake(p, 24, 12, 1.05, -4)
    snake(p, 20, -76, .72, 6)
    snake(p, 32, 84, .72, -4)
    p.stroke(at(p, [(-62, 14), (-30, 2), (0, 0)]), 10, WHT, .4, .6, n=50)
    staff(p, -92, 72, 1.0, 22, 22, 100, 26, turn=40)
    return fit(p)


def hop(f, v):
    """이어서 맞히기: one is flat, and the magic jumps off him straight to the next."""
    p = sheet(613)
    goo(p, [(-104, 88), (-98, 70), (-78, 60), (-56, 66), (-36, 58), (-12, 70), (-4, 88), (-24, 98), (-56, 100), (-88, 98)])
    eye(p, -70, 78, 8, "out"); eye(p, -40, 78, 8, "out")
    way = [(-112, -40), (-88, -6), (-58, 46), (-50, -14), (-22, -74), (24, -88), (58, -62), (68, -14)]
    grow = [(0, .02), (.2, .34), (.34, .5), (.7, .8), (1, 1)]
    p.stroke(at(p, way), 58, INK, press=grow, n=160)
    ball(p, 68, -14, 25)
    p.stroke(at(p, way), 44, COL, press=grow, n=160, dry=.06)
    p.poly(sm(at(p, [(-62, 14), (-52, 6), (-46, 20), (-55, 44), (-64, 32)]), 6), COL)      # the inside of its sharp turn
    p.stroke(at(p, [(-40, -30), (-14, -72), (24, -82), (46, -66)]), 8, WHT, .4, .6, n=60)
    whorl(p, 68, -12, 25, 40)
    foe(p, 64, 98, 1.15, eyes="none")
    eye(p, 66, 58, 10, "wide", 0, -1); eye(p, 90, 58, 10, "wide", -.2, -1)
    ln(p, [(72, 82), (80, 78), (88, 83)], 6)
    hit(p, -88, 46, 215, 16); hit(p, -32, 46, -40, 16)
    return fit(p)


def again(f, v):
    """마법 한 번 더: he already waves the white flag, and here comes the second one."""
    p = sheet(614)
    p.shape(sm(at(p, [(-92, 88), (-60, 70), (0, 64), (60, 70), (94, 88), (60, 104), (0, 110), (-62, 104)]), 9), INK, 2)
    goo(p, [(-58, 88), (-54, 50), (-36, 26), (-10, 18), (18, 26), (34, 52), (38, 90), (0, 97)])
    for o in ([(-104, 96), (-88, 66), (-62, 78), (-70, 104)], [(48, 106), (56, 80), (86, 76), (98, 100)], [(-40, 110), (-30, 90), (6, 90), (18, 108)]):
        p.poly_ink(at(p, o), WHT, 6.5)
    eye(p, -26, 58, 10, "wide", .7, -.8); eye(p, 4, 57, 11, "wide", .7, -.8)
    ln(p, [(-20, 80), (-12, 75), (-4, 80), (4, 76)], 6)
    p.poly_ink(at(p, [(-14, -5), (14, -6), (14, 6), (-14, 6)], -14, 35, -16), COL, 5)
    p.stroke(at(p, [(-66, 72), (-84, -44)]), 8.5, INK, .05, .05, n=40)
    p.shape(sm(at(p, [(-49, 62), (-60, 46), (-74, 38), (-85, 46), (-80, 60), (-64, 74), (-49, 78)]), 8, (0, 6)), WHT, 7)
    p.poly(sm(at(p, [(-46, 65), (-56, 53), (-60, 65), (-46, 77)]), 6), WHT)
    p.shape(sm(at(p, [(-84, -44), (-64, -52), (-44, -40), (-26, -46), (-22, -14), (-42, -8), (-60, -18), (-78, -10)]), 8, (0, 3, 4, 7)), WHT, 6.5)
    bolt(p, 40, -30, 1.75, 114, 8)
    return fit(p)


def echo_shield(f, v):
    """메아리 보호막: magic wrapped round him turn upon turn, like a roll of blankets; one bites into it and gets nowhere."""
    p = sheet(621)
    for x in (-34, -4):
        limb(p, [(x, 84), (x - 2, 118)], 10)
        limb(p, [(x - 2, 118), (x + 13, 119)], 9.5)
    head(p, -22, -56, 30, "calm", 8)
    cone(p, -24, -75, 1.05, -6)
    goo(p, [(52, 30), (60, 2), (80, -16), (106, -12), (124, 14), (132, 60), (138, 94), (134, 116), (96, 121), (62, 117), (56, 94), (66, 74)])
    magic(p, [(-30, -8), (-74, -30), (-104, -8), (-140, -36)], 27, 7, head=.1, tail=.3, light=0)     # its loose end
    turns = [([(-68, -14), (-36, 0), (2, -4), (30, -22)], 32), ([(-86, 16), (-46, 36), (10, 34), (50, 8)], 40), ([(-84, 50), (-42, 72), (12, 70), (50, 44)], 38), ([(-64, 80), (-36, 94), (4, 92), (32, 76)], 28)]
    for q, w in turns:
        p.stroke(at(p, q), w + 16, INK, press=F, n=60)
        for e in (q[0], q[-1]):
            p.blot(pt(p, *e), w / 2 + 7, INK, .04)
        p.stroke(at(p, q), w - 1, COL, press=F, n=60)
        for e in (q[0], q[-1]):
            p.blot(pt(p, *e), w / 2 - 2, COL, .04)
        p.stroke(at(p, [(a, b - w * .2) for a, b in q[:3]]), 6.5, WHT, .3, .6, n=50)
    eye(p, 86, 18, 9, "squint", 1); eye(p, 110, 20, 9, "squint", -1)
    ln(p, [(68, 46), (84, 40), (98, 46)], 7)
    hit(p, 58, -26, -76, 18); hit(p, 80, -32, -56, 14)
    return fit(p)


def push(f, v):
    """가까운 적 밀치기: the ball on his staff swells up in the face of whoever comes too near."""
    p = sheet(622)
    goo(p, [(60, 98), (74, 70), (84, 40), (76, 6), (56, -26), (58, -56), (80, -68), (102, -54), (116, -18), (124, 24), (122, 62), (134, 92), (122, 106), (90, 108)])
    ball(p, 14, 6, 68, 20, 8.5)
    eye(p, 72, -46, 11, "wide", -.9, .3); eye(p, 96, -40, 11, "wide", -.9, .3)
    ln(p, [(94, 14), (103, 8), (110, 15)], 6.5)
    fig(p, 1.2, None, head=(-92, -34), neck=(-90, -8), hip=(-104, 44), el1=(-66, 18), ha1=(-48, 38), el2=(-72, 24), ha2=(-54, 62), kn1=(-72, 68), ft1=(-84, 110), kn2=(-126, 74), ft2=(-138, 110), lw=8)
    p.stroke(at(p, [(-62, 104), (-52, 50), (-42, 26)]), 10, INK, .05, .05, n=40)
    head(p, -92, -34, 25, "angry", 7)
    cone(p, -96, -50, .92, -12)
    hit(p, 116, -66, -44, 20); hit(p, 128, -36, -20, 16); hit(p, 136, 70, 0, 16)
    return fit(p)


def walk_cast(f, v):
    """걸으면서 스킬: he strolls along with the whole storm on his stick, like candy floss from the fair."""
    p = sheet(623)
    fig(p, 1.18, None, head=(-34, -8), neck=(-32, 16), hip=(-40, 62), el1=(-6, 36), ha1=(24, 26), el2=(-62, 34), ha2=(-74, 56), kn1=(-6, 76), ft1=(12, 108), kn2=(-54, 86), ft2=(-88, 100), lw=8)
    limb(p, [(12, 108), (24, 104)], 9)
    head(p, -34, -8, 25, "calm", 8)
    cone(p, -38, -24, 1.0, -8)
    p.stroke(at(p, [(8, 74), (24, 26), (42, -34)]), 10, INK, .05, .05, n=40)
    p.blot(pt(p, 46, -78), 34, INK)
    magic(p, curl(46, -78, 100, 8, 66, 1.72, .86), 34, 8, head=.2, tail=.35)
    limb(p, [(-6, 36), (24, 26)], 9)
    return fit(p)


def echo_cd(f, v):
    """메아리 충전: one more goes into the pot, and it boils over."""
    p = sheet(624)
    for x in (-52, 44):
        p.stroke(at(p, [(x, 88), (x * 1.18, 114)]), 15, INK, press=F, n=20)
    p.shape(sm(at(p, [(-70, 4), (-88, 42), (-74, 84), (-36, 106), (30, 106), (70, 84), (84, 42), (66, 4)]), 10), INK, 3)
    p.stroke(at(p, [(-66, 34), (-64, 62), (-46, 84)]), 10, WHT, .3, .6, n=40)
    for a, d in ((-96, 20), (90, 200)):
        p.stroke(at(p, ring_pts((a, 28), 13, d, d + 320)), 8, INK, .05, .05, n=60)
    p.shape(sm(at(p, [(-88, -2), (-50, 8), (0, 11), (50, 8), (86, -4), (84, 12), (48, 22), (0, 25), (-50, 22), (-86, 12)]), 9), WHT, 7)
    goo(p, [(-80, 0), (-84, -24), (-62, -40), (-42, -34), (-26, -54), (2, -44), (20, -56), (44, -40), (62, -42), (82, -22), (80, 2), (62, 6), (66, 34), (56, 58), (44, 34), (40, 8), (-26, 10), (-28, 26), (-38, 38), (-46, 24), (-48, 8)], COL)
    for x, y, r in ((-52, -16, 9), (-6, -24, 12), (40, -18, 8)):
        p.stroke(at(p, ring_pts((x, y), r, 150, 330)), 6.5, WHT, .3, .4, n=30)
    bolt(p, 14, -72, 1.15, 104, 8)
    for x, y, d in ((-40, -76, 230), (62, -70, -50)):
        tear(p, x, y, math.radians(d), 9, 20, COL, 5.5)
    return fit(p)


def echo(f, v):
    """메아리: another one's fist, but it wears the hat, and what comes out of the hat hits once more."""
    p = sheet(631)
    goo(p, [(8, 120), (4, 92), (22, 70), (44, 50), (38, 20), (56, -4), (88, -8), (112, 14), (124, 54), (130, 94), (132, 120), (70, 126)])
    fist(p, -28, 50, 1.3, -4, lw=8, sleeve=WHT)
    cone(p, -28, 8, 1.15, -6, -1)
    bolt(p, 72, -54, 1.15, 38, 8)
    eye(p, 72, 32, 10, "wide", -.3, -1); eye(p, 98, 34, 11, "wide", -.3, -1)
    ln(p, [(76, 72), (88, 66), (98, 74)], 7)
    return fit(p)


def fan(f, v):
    """마력탄 세 발: wherever it runs, three of them run after it."""
    p = sheet(632)
    bolt(p, -48, -66, .95, 18)
    bolt(p, -8, 0, 1.2, 2)
    bolt(p, -52, 74, 1.02, -14)
    for q in ([(76, 56), (62, 84), (34, 86)], [(98, 56), (118, 74), (108, 100)]):
        limb(p, q, 10)
    limb(p, [(108, 100), (122, 98)], 9.5)
    goo(p, [(44, 60), (40, 30), (56, -14), (82, -46), (108, -46), (126, -18), (132, 22), (128, 56), (108, 68), (66, 70)])
    ln(p, [(56, 26), (62, 2), (74, -18)], 6)
    eye(p, 82, -8, 11, "wide", -1, -.1); eye(p, 108, -4, 11, "wide", -1, -.1)
    goo(p, [(84, 26), (98, 20), (110, 28), (106, 44), (90, 46)], INK, 2)
    drop(p, 40, -40, math.radians(215), 9, 18, 5.5); drop(p, 66, -70, math.radians(245), 8, 16, 5.5)
    return fit(p)


def blast(f, v):
    """마력 폭발: right into the middle of the crowd."""
    p = sheet(633)
    for x, y, d, k in ((-86, -30, -50, .9), (92, -44, 48, .9), (4, -72, 160, .82)):
        a = math.radians(d)
        foe(p, x - 34 * k * math.sin(a), y + 34 * k * math.cos(a), k, eyes="out" if d < 100 else "wide", deg=d)
    magic(p, [(-6, 92), (-70, 100), (-116, 70), (-112, 30), (-84, 22), (-74, 42)], 34, 8, tail=.35, light=.2)
    magic(p, [(6, 92), (76, 102), (122, 66), (116, 20), (84, 14), (74, 38)], 36, 8, tail=.35, light=.2)
    ball(p, 2, 44, 52, 30, 8.5)
    return fit(p)


TINT = (162, 28, 175)
ACCENT = {"ic_mage_fire": ORANGE, "ic_mage_ice": ICE, "ic_mage_bolt": BOLT}
BOOK = {
    "ic_mage_blast": flat(ic_blast),
    "ic_mage_fire": flat(ic_fire),
    "ic_mage_ice": flat(ic_ice),
    "ic_mage_bolt": flat(ic_bolt),
    "ic_sub_mage_blast": flat(ic_sub),
    "t_echo_three": flat(echo_three),
    "t_split": flat(split),
    "t_hop": flat(hop),
    "t_again": flat(again),
    "t_echo_shield": flat(echo_shield),
    "t_push": flat(push),
    "t_walk_cast": flat(walk_cast),
    "t_echo_cd": flat(echo_cd),
    "l_echo": flat(echo),
    "l_fan": flat(fan),
    "l_blast": flat(blast),
}
