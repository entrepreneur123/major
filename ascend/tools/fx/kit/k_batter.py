"""야구선수: his things are a cap with a long peak, a fat bat and a ball. Whatever comes off the bat flies like a ball."""
from kitbase import *
from cards_b import _fig as fig, _within as within
from toys_cards import union


# --- his things ---------------------------------------------------------------------------------------------------------

def cap(p, x, y, k=1.0, m=1, deg=0.0, lw=LW):
    """His cap on a head whose middle is (x, y) and whose radius is 22 k; m = 1 / -1: where the peak points."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg * m, k)
    p.shape(sm(T([(14, -21), (34, -22), (56, -13), (70, 0), (66, 7), (50, 3), (32, -4), (13, -6)]), 9, (0, 7)), COL, lw)
    o = sm(T([(-25, -5), (-26, -20), (-17, -37), (0, -43), (17, -37), (26, -20), (25, -5), (0, -9)]), 10, (0, 6))
    p.shape(o, WHT, lw)
    within(p, o, lambda: p.poly(sm(T([(2, -50), (-3, -28), (0, -2), (40, 4), (40, -50)]), 8, (0, 2, 3, 4)), COL))
    p.stroke(T([(2, -42), (-3, -26), (0, -8)]), lw * .8, INK, .1, .1, n=30)
    p.blot(T([(1, -45)])[0], lw * .62, INK, .08)


def cap_back(p, x, y, k=1.0, lw=LW):
    """The cap from behind, when he looks away from us: the strap over its opening, the peak shows on the far side."""
    T = lambda q: at(p, q, x, y, 0, k)
    p.shape(sm(T([(18, -22), (32, -26), (44, -22), (46, -14), (34, -10), (20, -8)]), 8), COL, lw)
    o = sm(T([(-25, 2), (-27, -18), (-18, -36), (0, -42), (18, -36), (27, -18), (25, 2), (12, 5), (-12, 5)]), 10, (0, 6))
    p.shape(o, WHT, lw)
    within(p, o, lambda: (p.poly(T([(8, -60), (13, -30), (15, 20), (50, 20), (50, -60)]), COL), p.poly(T([(-8, -60), (-13, -30), (-15, 20), (-50, 20), (-50, -60)]), COL)))
    for s in (1, -1):
        p.stroke(T([(s * 5, -41), (s * 13, -26), (s * 15, 2)]), lw * .7, INK, .1, .1, n=30)
    p.shape(sm(T([(-11, 6), (-10, -6), (0, -12), (10, -6), (11, 6)]), 8, (0, 4)), WHT, lw * .8)
    p.blot(T([(0, -44)])[0], lw * .62, INK, .08)


def bat(p, x, y, k=1.0, deg=0.0, lw=LW, ring=False, end=False):
    """His bat: the knob at (x, y), 100 k px long along deg, 30 k px thick; ring = the band of the bigger one, end = its end
    is the job's colour."""
    T = lambda q: at(p, q, x, y, deg, k)
    o = sm(T([(3, -5), (28, -5), (48, -8.5), (70, -14), (89, -14.5), (99, -8), (101, 1), (98, 9), (88, 14.5), (69, 14), (47, 8.5), (28, 5), (3, 5)]), 9)
    p.shape(o, WHT, lw)

    def paint():
        p.poly(T([(0, -20), (31, -20), (28, 20), (0, 20)]), COL)
        p.stroke(T([(31, -9), (28, 9)]), lw * .7, INK, .05, .05, n=20)
        if end:
            p.poly(T([(82, -22), (120, -22), (120, 22), (80, 22)]), COL)
            p.stroke(T([(82, -20), (80, 20)]), lw * .7, INK, .05, .05, n=20)
        if ring:
            p.poly(T([(71, -22), (84, -22), (82, 22), (69, 22)]), COL)
            for a in (70, 83):
                p.stroke(T([(a + 1, -20), (a - 1, 20)]), lw * .6, INK, .05, .05, n=20)
    within(p, o, paint)
    p.stroke(T([(52, -5), (68, -9), (84, -9)] if not ring else [(44, -4), (54, -6.5), (64, -9)]), max(3.2, 3.4 * k ** .5), INK, .4, .5, n=26)
    p.shape(sm(T([(-5, -8), (2, -9), (5, -4), (5, 4), (2, 9), (-5, 8), (-7, 0)]), 8), WHT, lw * .92)


def ball(p, x, y, r, deg=0.0, lw=LW, sq=1.0, fill=WHT, seam=COL):
    """A baseball: two bent seams with their stitches; sq < 1: flattened along deg."""
    a = math.radians(deg)
    c = pt(p, x, y)
    p.blot((c[0] + lw * .25, c[1] + lw * .38), r + lw * .72, INK, .03, sq, a + math.pi / 2)
    p.blot(c, r - lw * .28, fill, .03, sq, a + math.pi / 2)
    R = r / 30
    for s in (1, -1):
        q = [(s * 19 * sq, -18), (s * 10 * sq, -7), (s * 9 * sq, 8), (s * 17 * sq, 19)]
        way = at(p, q, x, y, deg, R)
        p.stroke(way, max(3.6, 5.2 * R ** .6), seam, .1, .1, n=40)
        if r > 17:
            w = curve(way, 30)
            for i in (6, 14, 22):
                t = w[i + 1] - w[i - 1]
                n = np.array([-t[1], t[0]]) / max(1e-6, math.hypot(*t)) * 5.6 * R
                g = t / max(1e-6, math.hypot(*t)) * 3.4 * R * s
                p.stroke([w[i] - n + g, w[i] + n - g * .2], max(3.0, 3.8 * R ** .6), seam, .2, .3, n=12)


def tail(p, pts, w, lw=6.0, light=True):
    """What flies leaves the job's colour behind it: thin where it came from, w wide at the end of pts."""
    p.stroke(at(p, pts), w, COL, line=INK, lw=lw, press=[(0, .03), (.4, .4), (.8, .95), (1, 1)], rough=.05, n=110)
    if light:
        c = curve(at(p, pts), 50)
        t = np.gradient(c, axis=0)
        n = np.c_[-t[:, 1], t[:, 0]] / np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
        q = (c - n * w * .2 * np.linspace(.2, 1, 50)[:, None])[18:42]
        p.stroke(q, w * .17, WHT, .7, .4, n=40)


def rock(p, x, y, k=1.0, deg=0.0, lw=7.0):
    """A stone that breaks in two on him."""
    for o, dx, d in (([(-26, -2), (-20, -20), (-2, -25), (4, -10), (-5, 0), (3, 12), (-6, 24), (-22, 16)], -5, -8), ([(6, -24), (22, -17), (27, 2), (20, 19), (3, 23), (10, 11), (1, 1), (11, -10)], 7, 10)):
        q = at(p, o, dx, 0, d)
        p.poly_ink(at(p, [(a - p.c[0], b - p.c[1]) for a, b in q], x, y, deg, k), COL, lw)
    ln(p, [(x - 17 * k, y - 4 * k), (x - 14 * k, y - 13 * k)], 5.5, WHT)


def dazed(p, x, y, r, w=5.5, turn=1):
    """An eye that goes round and round."""
    c = pt(p, x, y)
    p.blot((c[0] + 1, c[1] + 1.4), r + 5.2, INK, .05)
    p.blot(c, r, WHT, .05)
    a = np.linspace(0, 2.1 * TAU, 34)
    p.stroke([(c[0] + math.cos(t * turn) * (1 + t / a[-1] * r * .8), c[1] + math.sin(t * turn) * (1 + t / a[-1] * r * .8)) for t in a], w, INK, .05, .3, n=90)


def crosses(p, x, y, k, deg, *ex):
    """The crossed eyes of a foe() that lies turned by deg."""
    for e in ex:
        for u in (45, -45):
            c, s = math.cos(math.radians(u)) * 9.5, math.sin(math.radians(u)) * 9.5
            p.stroke(at(p, [(e - c, -30 - s), (e + c, -30 + s)], x, y, deg, k), 4.8, INK, .2, .3, n=16)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_homer(f, v):
    """홈런: the bat in full swing, and a slime wrapped round its thick end."""
    p = page(601)
    swoosh(p, -2, 0, 75, 122, 290, 44)
    bat(p, -46, 69, 1.78, -55, 8.5)
    form(p, [(-8, -46), (1, -59), (19, -55), (40, -42), (61, -30), (82, -15), (91, 10), (84, 37), (63, 52), (42, 46), (36, 29), (26, 12), (7, -5), (-8, -21)], WHT, 8.5)
    eye(p, 32, -21, 12.5, "wide", .9, .5)
    eye(p, 58, 4, 14.5, "wide", .9, .5)
    form(p, [(51, 31), (61, 27), (69, 33), (63, 41), (53, 40)], INK, 2)
    return p


def ic_homer_awake(f, v):
    """The bigger bat, and five balls leave it at once."""
    p = page(602)
    for a in (-172, -131, -90, -49, -8):
        A = math.radians(a)
        q = lambda r: (2 + math.cos(A) * r, 33 + (math.sin(A) * 75 - 40) * r / 75)
        tail(p, [q(8), q(33), q(68)], 28, 6, False)
        ball(p, *q(75), 19, a, 7)
    bat(p, -60, 59, 1.44, -13, 9, True)
    return p


def ic_sub(f, v):
    """Handed down: the slime itself flies off like a ball, it has the seams already."""
    p = page(603)
    tail(p, [(-94, 34), (-66, 34), (-34, 22), (-4, 4)], 62, 8)
    tail(p, [(-44, 88), (-38, 66), (-22, 38), (2, 14)], 62, 8)
    T = lambda q: at(p, q, -14, 18, 47, 1.56)
    p.shape(sm(T([(-35, 4), (-37, -20), (-30, -50), (-11, -66), (11, -66), (28, -52), (36, -22), (35, 4), (16, 12), (-14, 12)]), 10), WHT, 8.5)
    for s in (1, -1):
        w = curve(T([(s * 27, -47), (s * 20.5, -34), (s * 20, -14), (s * 28, 1)]), 40)
        p.stroke(w, 7, COL, .1, .1, n=40)
        for i in (8, 19, 30):
            t = (w[i + 1] - w[i]) * 5.4
            p.stroke([w[i] + (-t[1], t[0]), w[i] - (-t[1], t[0])], 5, COL, .2, .3, n=12)
    for x in (-9, 9):
        c = T([(x, -40)])[0]
        p.blot(c, 18, INK, .05)
        p.blot(c, 12, WHT, .05)
        p.blot((c[0] - 4, c[1] + 4), 5.4, INK, .08)
    p.shape(sm(T([(-7, -17), (0, -22), (7, -17), (6, -6), (-5, -6)]), 8), INK, 0, None)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def bounce(f, v):
    """한 번 더 튕기기: from head to head to head."""
    p = page(611)
    tail(p, [(-100, -58), (-88, -34), (-74, 10)], 13, 5.5, False)
    tail(p, [(-70, 14), (-54, -38), (-34, -56), (-14, -34), (-2, 20)], 19, 6, False)
    form(p, [(-102, 95), (-101, 66), (-94, 38), (-84, 26), (-72, 34), (-60, 25), (-48, 38), (-40, 66), (-38, 95), (-70, 97)], sharp=(0, 9))
    form(p, [(-34, 95), (-34, 72), (-26, 48), (-16, 36), (0, 46), (16, 35), (26, 48), (33, 72), (34, 95), (0, 97)], sharp=(0, 8))
    form(p, [(38, 95), (41, 62), (48, 32), (62, 18), (78, 18), (91, 34), (98, 62), (101, 95), (70, 97)], sharp=(0, 7))
    tail(p, [(4, 24), (14, -40), (32, -80), (56, -84), (72, -50)], 26, 6.5)
    ball(p, 72, -36, 23, 74, 7)
    for x in (-84, -60):
        eye(p, x, 62, 7.5, "out")
    eye(p, -11, 66, 8, "squint", 1)
    eye(p, 12, 66, 8, "squint", -1)
    eye(p, 57, 46, 10, "wide", .3, -1)
    eye(p, 82, 46, 10, "wide", -.3, -1)
    form(p, [(63, 70), (70, 67), (77, 71), (75, 80), (65, 80)], INK, 2)
    return p


def stun(f, v):
    """단단한 공: it stays where it hit, and the slime sees rings."""
    p = page(612)
    pow_(p, 0, -28, 74, 11, COL, .76, 7, rot=.3, heart=None)
    form(p, [(-84, 95), (-86, 60), (-78, 18), (-66, -10), (-50, -22), (-36, -14), (-18, 2), (6, 4), (26, -6), (40, -24), (56, -26), (72, -8), (82, 22), (88, 62), (88, 95), (0, 97)])
    ball(p, 0, -36, 38, 24, 8)
    ln(p, [(-70, 58), (-66, 28), (-58, 8)], 7)
    dazed(p, -26, 38, 17)
    dazed(p, 26, 36, 20, turn=-1)
    form(p, [(-14, 74), (4, 70), (20, 72), (20, 86), (10, 96), (-2, 94), (-6, 80)], COL, 6)
    ln(p, [(-28, 76), (-6, 70), (16, 71), (32, 65)], 7)
    return p


def far(f, v):
    """쭉 뻗는 공: the one with the mitt makes itself as long as it can. The ball goes on over it."""
    p = page(613)
    tail(p, [(-104, 24), (-88, -32), (-46, -70), (4, -81), (56, -74)], 40, 7)
    ball(p, 73, -68, 29, 14, 7.5)
    form(p, [(-66, 95), (-62, 80), (-44, 66), (-36, 40), (-34, 8), (-28, -18), (-12, -30), (6, -24), (12, -4), (10, 34), (14, 64), (30, 80), (34, 95), (-16, 97)], sharp=(0, 12))
    limb(p, [(4, 20), (32, 28), (48, 14)], 9)
    form(p, [(34, 22), (25, 4), (30, -8), (41, -4), (44, -18), (56, -21), (63, -10), (75, -14), (81, 0), (75, 16), (68, 32), (48, 36)], COL, 6.5)
    ln(p, [(42, 12), (52, 2), (64, 4)], 6, WHT)
    eye(p, -18, -4, 10, "wide", .8, -1)
    eye(p, 3, -6, 11, "wide", .8, -1)
    p.stroke(at(p, [(-14, 26), (-6, 22), (2, 26)]), 6.5, INK, .2, .2, n=20)
    return p


def harder(f, v):
    """더 센 받아치기: a pebble went out of the sling, and this comes back."""
    p = page(614)
    foe(p, 46, 95, .9, eyes="none", kx=-.94, lw=7)
    eye(p, 28, 66, 9, "wide", -.5, -1)
    eye(p, 48, 66, 10, "wide", -.5, -1)
    form(p, [(32, 82), (39, 79), (46, 83), (43, 89), (34, 89)], INK, 2)
    even = [(0, 1), (1, 1)]
    limb(p, [(68, 84), (84, 82)], 7)
    p.stroke(at(p, [(70, 38), (76, 60), (85, 66), (94, 60), (102, 38)]), 5, INK, .1, .1, n=30)
    union(p, [([(84, 95), (85, 74)], 6.5, even), ([(85, 74), (72, 58), (69, 36)], 6.5, even), ([(85, 74), (99, 58), (102, 36)], 6.5, even)], COL, 5)
    pow_(p, -34, -2, 62, 12, COL, .6, 7.5, rot=.35, heart=None)
    c = pt(p, 10, -40)
    p.blot((c[0] + 2, c[1] + 3), 57, INK, .025, .94, math.radians(-50))
    p.stroke(at(p, [(-24, -52), (-12, -74), (10, -82)]), 13, WHT, .3, .5, n=40)
    p.blot(pt(p, 28, -80), 5.5, WHT, .1)
    bat(p, -94, 92, 1.12, -52, 8)
    return p


def guard(f, v):
    """참았다가 치기: up on one leg he waits for his moment. The rest can wait too."""
    p = page(615)
    form(p, [(-100, 95), (-99, 68), (-88, 44), (-66, 34), (-42, 38), (-20, 50), (-9, 62), (-26, 68), (-38, 76), (-24, 82), (-6, 84), (-12, 95), (-50, 98)], sharp=(0, 6, 8, 10, 11))
    eye(p, -66, 58, 6, "dot")
    eye(p, -45, 57, 6, "dot")
    ln(p, [(-78, 46), (-66, 49), (-58, 53)], 6.5)
    ln(p, [(-50, 50), (-42, 47), (-34, 48)], 6.5)
    fig(p, 1.22, None, head=(-2, -48), neck=(-10, -20), hip=(-8, 32), el1=(-34, -2), ha1=(-52, -32), el2=(-46, 8), ha2=(-58, -20), kn1=(32, 14), ft1=(26, 56), kn2=(-14, 64), ft2=(-10, 97))
    bat(p, -50, -16, .86, -112, 7)
    cap(p, -2, -48, 1.16, 1, -3)
    for x in (4, 17):
        ln(p, [(x - 5, -46), (x, -42), (x + 5, -46)], 5)
    rock(p, 80, 14, .72, 20)
    rock(p, 66, 74, .96, -35)
    hit(p, 58, -8, -120, 13)
    hit(p, 48, 30, 40, 13)
    return p


def tip(f, v):
    """방망이 끝으로: played like billiards, with the very end."""
    p = page(616)
    form(p, [(36, 95), (40, 68), (56, 48), (68, 36), (70, 26), (66, 14), (52, 4), (46, -18), (54, -38), (74, -42), (92, -24), (102, 14), (105, 60), (103, 95), (70, 97)], sharp=(0, 13))
    eye(p, 63, -20, 10, "wide", -.4, 1)
    eye(p, 85, -18, 10, "wide", -.7, 1)
    fig(p, 1.1, None, head=(-34, -46), neck=(-54, -26), hip=(-84, -14), el1=(-40, 0), ha1=(-14, 8), el2=(-58, -4), ha2=(-80, 30), kn1=(-62, 36), ft1=(-66, 96), kn2=(-102, 36), ft2=(-100, 96))
    bat(p, -95, 37, 1.57, -4, 7.5, end=True)
    cap(p, -34, -46, 1.05, 1, 6)
    p.blot(pt(p, -21, -42), 4.4, INK, .1)
    ln(p, [(-34, -44), (-29.5, -41), (-26, -44)], 5)
    hit(p, 44, 50, 118, 16)
    hit(p, 38, -4, 232, 16)
    return p


def crash(f, v):
    """더 세게 부딪히기: head first into the next one. Neither of them had seen it coming."""
    p = page(617)
    pow_(p, 10, -22, 74, 13, COL, .7, 7.5, rot=.2, heart=None)
    form(p, [(38, 95), (40, 64), (34, 38), (36, 10), (32, -22), (36, -48), (54, -60), (74, -46), (88, -14), (95, 28), (99, 66), (99, 95), (68, 97)], sharp=(0, 11))
    T = lambda q: at(p, q, -74, -56, 107)
    p.shape(sm(T([(-41, 2), (-39, -30), (-34, -62), (-40, -84), (-38, -98), (-20, -106), (0, -103), (22, -107), (38, -98), (40, -82), (33, -60), (37, -28), (42, 2), (18, 10), (-16, 9)]), 10, (0, 12)), WHT, LW)
    ln(p, [(-58, -10), (-36, -2), (-14, 5)], 7)
    for q in ([(-108, -78), (-92, -73)], [(-111, -48), (-91, -42)], [(-102, -16), (-90, -13)]):
        ln(p, q, 8.5, INK, .7, .2)
    eye(p, 6, -42, 13, "wide", .9, -.3)
    eye(p, 9, -8, 13, "wide", .9, .2)
    eye(p, 56, -32, 11, "wide", -.9, -.2)
    eye(p, 58, 0, 14, "wide", -.9, .2)
    ln(p, [(58, 40), (68, 33), (80, 41)], 7)
    return p


def streak(f, v):
    """세 번 다 맞히기: one, two, three, and he spins like a top."""
    p = page(618)
    for x, y, k, d in ((-62, -8, .7, -52), (-56, 76, .7, -78), (58, 82, .7, 62)):
        foe(p, x, y, k, eyes="none", deg=d, lw=6.5)
        crosses(p, x, y, k, d, -10, 15)
    man(p, 2, 90, 1.1, {"head": (0, -128), "neck": (0, -102), "hip": (0, -50), "el1": (26, -92), "ha1": (44, -84), "el2": (22, -80), "ha2": (36, -78)})
    bat(p, 38, -2, .68, -20, 7)
    p.shape(at(p, [(-44, 6), (44, 6), (4, 96), (-2, 96)]), COL, 7)
    for y, r, w in ((80, 9, 20), (60, 22, 24), (36, 37, 27), (8, 53, 30)):
        p.stroke(at(p, ring_pts((0, y), r, 202, -24, .36, 13)), w, COL, line=INK, lw=6, press=[(0, .1), (.3, .7), (.7, 1), (1, .55)], rough=.04, n=90)
        p.stroke(at(p, ring_pts((0, y - w * .1), r, 150, 50, .36, 9)), 5.5, WHT, .5, .4, n=50)
    cap(p, 2, -51, 1.05, 1, -4)
    for a, b in ((5, 13), (25, 18)):
        ln(p, [(a, -51), (b, -47)], 5)
    p.blot(pt(p, 9, -43), 3.6, INK, .1)
    p.blot(pt(p, 20, -43), 3.6, INK, .1)
    return p


def back(f, v):
    """받아치기: over his shoulder one sees who threw it, and that he is sorry already."""
    p = page(621)
    foe(p, 73, -46, .74, eyes="none", lw=6.5)
    eye(p, 63, -68, 8.5, "wide", -.8, .9)
    eye(p, 84, -68, 8.5, "wide", -.8, .9)
    p.stroke(at(p, ring_pts((-20, 28), 78, 196, 0, .5, 13)), 40, COL, line=INK, lw=6.5, press=[(0, .03), (.4, .5), (.8, 1), (1, .8)], dry=.3, n=110)
    fig(p, 1.3, None, head=(-36, -36), neck=(-36, -6), hip=(-36, 46), el1=(-6, 0), ha1=(18, 18), el2=(-20, 22), ha2=(10, 22), kn1=(-12, 68), ft1=(-6, 97), kn2=(-58, 68), ft2=(-68, 97))
    bat(p, 8, 23, .92, -4, 7.5)
    for q in ((14, 22), (24, 21)):
        p.blot(pt(p, *q), 7.5, INK, .06)
    cap_back(p, -36, -36, 1.24)
    p.blot(pt(p, 36, -20), 16, INK, .08)
    ln(p, [(28, -24), (32, -29), (38, -31)], 5.5, WHT)
    for q in ([(8, 0), (17, -7)], [(24, 6), (29, 0)], [(3, -20), (13, -20)]):
        ln(p, q, 7, INK, .5, .3)
    return p


def ball_(f, v):
    """공 치기: the moment itself. The ball is an egg."""
    p = page(622)
    pow_(p, 24, -14, 74, 14, COL, .68, 8, rot=.15, heart=None)
    ball(p, 30, -26, 46, 76, 8, .66)
    bat(p, -90, 74, 1.86, -14, 8.5)
    return p


def homer(f, v):
    """홈런: as far as the moon, who had been asleep."""
    p = page(623)
    c = (34, -26)
    out = [(c[0] + math.cos(math.radians(d)) * 70, c[1] + math.sin(math.radians(d)) * 70) for d in range(-108, 141, 18)]
    form(p, [*out, (4, 8), (24, 0), (33, -10), (29, -18), (34, -25), (29, -31), (36, -37), (20, -47), (22, -53), (38, -60), (40, -74), (30, -86)], COL, 8, (0, 14, 21))
    eye(p, 58, -56, 12, "wide", -.8, .9)
    ln(p, [(44, -74), (58, -80), (72, -72)], 8, INK, .2, .3)
    ln(p, [(31, -21), (44, -18), (54, -24)], 7, INK, .05, .4)
    foe(p, -12, -12, .92, eyes="none", deg=-30, lw=7)
    crosses(p, -12, -12, .92, -30, -4, 19)
    man(p, -76, 97, .6, {"head": (-4, -98), "neck": (-4, -76), "el1": (22, -58), "ha1": (44, -46), "el2": (12, -44), "ha2": (38, -42), "kn1": (16, -24), "ft1": (24, 0), "ft2": (-22, 0)}, lw=6.5)
    bat(p, -56, 69, .92, 6, 6.5)
    for x in (-48, -40):
        p.blot(pt(p, x, 69 + (x + 56) * .1), 5.8, INK, .08)
    cap(p, -78, 38, .6, 1, -26, 5.5)
    p.blot(pt(p, -73, 36), 3, INK, .1)
    return p


TINT = (29, 79, 145)
BOOK = {
    "ic_batter_homer": flat(ic_homer),
    "ic_batter_homer_awake": flat(ic_homer_awake),
    "ic_sub_homer": flat(ic_sub),
    "t_bounce": flat(bounce),
    "t_stun": flat(stun),
    "t_far": flat(far),
    "t_harder": flat(harder),
    "t_guard": flat(guard),
    "t_tip": flat(tip),
    "t_crash": flat(crash),
    "t_streak": flat(streak),
    "l_back": flat(back),
    "l_ball": flat(ball_),
    "l_homer": flat(homer),
}
