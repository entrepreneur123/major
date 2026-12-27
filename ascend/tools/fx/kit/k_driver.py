"""드라이버: a cap with goggles, one fat tyre, and a small car that is mostly wheels. Whatever he does, he does it too fast."""
from kitbase import *
from cards_b import _within as within

EVEN = [(0, .92), (.5, 1), (1, .92)]


# --- his things ---------------------------------------------------------------------------------------------------------

def cap(p, x, y, k=1.0, deg=0.0):
    """His cap on a head whose middle is (x, y), as big as the head of a man of k: the beak to the front, the goggles pushed up."""
    T = lambda q: at(p, [(a, b - 9) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-25, -3), (-29, -18), (-18, -34), (2, -38), (20, -31), (27, -16), (25, -5), (0, -8)]), 9, (0, 6)), COL, LW * .9)
    p.shape(sm(T([(8, -11), (26, -14), (47, -4), (44, 3), (25, -1), (8, -2)]), 8, (2,)), COL, LW * .85)
    p.stroke(T([(-28, -15), (-10, -19), (6, -22)]), 6 * k ** .5, INK, .05, .05, n=30)
    p.shape(sm(T([(2, -31), (13, -34), (25, -30), (30, -20), (25, -12), (17, -16), (9, -13), (1, -19)]), 7), WHT, LW * .75)


def tyre(p, x, y, r, deg=0.0, thick=0.0, hub=COL):
    """His tyre, its near wall round (x, y); thick = how much of its tread is seen, on the side away from deg; hub None = a hole."""
    a = math.radians(deg)
    ox, oy = -math.cos(a) * thick, -math.sin(a) * thick
    c, b = pt(p, x, y), pt(p, x + ox, y + oy)
    if thick:
        n = (-math.sin(a), math.cos(a))
        p.blot(b, r, INK, .03)
        p.poly([(c[0] + n[0] * r, c[1] + n[1] * r), (b[0] + n[0] * r, b[1] + n[1] * r), (b[0] - n[0] * r, b[1] - n[1] * r), (c[0] - n[0] * r, c[1] - n[1] * r)], INK)
        for t in (-62, -31, 0, 31, 62):                 # the grooves of the tread
            u = a + math.pi + math.radians(t)
            q = (math.cos(u) * r, math.sin(u) * r)
            p.stroke([(c[0] + q[0] * 1.0 + ox * .28, c[1] + q[1] + oy * .28), (b[0] + q[0] * .97 - ox * .12, b[1] + q[1] * .97 - oy * .12 + r * .07)], max(4.5, r * .1), WHT, .1, .3, n=16)
        p.blot(c, r + 3.2, WHT, .03)
    p.blot(c, r, INK, .035)
    for s, e in ((200, 262), (22, 74)):                 # light on the wall
        p.stroke(ring_pts(c, r * .77, s + deg * .3, e + deg * .3), max(4.5, r * .1), WHT, .3, .4, n=30)
    p.blot(c, r * .55, WHT, .04)
    if hub:
        p.blot(c, r * .55 - max(3.5, r * .1), hub, .05)
        p.blot(c, r * .14, WHT, .08)


def stream(p, pts, w):
    """The air behind him, one torn tongue of it, thin where it began."""
    q = at(p, pts)
    p.stroke(q, w + 11, INK, press=[(0, .1), (.7, 1), (1, 1)], n=60)
    p.stroke(q, w, COL, press=[(0, .04), (.7, 1), (1, 1)], dry=.3, n=60)


def bust(p, x, y, k=1.0, deg=0.0, scarf=False):
    """What of him looks out of the car, his neck at (x, y)."""
    q = lambda a: at(p, a, x, y, deg, k)
    if scarf:
        p.shape(sm(q([(-6, -10), (-30, -20), (-56, -12), (-82, -26), (-86, -10), (-60, 4), (-32, -4), (-6, 4)]), 8, (3, 4)), COL, LW * .85)
    p.stroke(q([(0, -24), (-3, 0), (-6, 16)]), LW * 1.3, INK, press=EVEN, n=30)
    p.stroke(q([(-3, 0), (18, 10), (36, 2)]), LW * 1.12, INK, press=EVEN, n=40)
    h = q([(2, -36)])[0]
    head(p, h[0] - p.c[0], h[1] - p.c[1], 20 * k + 1, "angry", 7)
    cap(p, h[0] - p.c[0], h[1] - p.c[1], k, deg)


def car(p, x, y, k=1.0, deg=0.0):
    """The car from the side, going to the right: a bath tub on two fat wheels, he in it. About 180 k px long."""
    T = lambda q: at(p, q, x, y, deg, k)
    w = lambda a, b, r: (lambda q: tyre(p, q[0] - p.c[0], q[1] - p.c[1], r * k, deg))(T([(a, b)])[0])
    n = T([(-22, -34)])[0]
    bust(p, n[0] - p.c[0], n[1] - p.c[1], k * .95, deg * .5)
    p.shape(sm(T([(12, -18), (22, -48), (30, -46), (28, -18)]), 7), WHT, 6.5)
    p.shape(sm(T([(-86, 8), (-90, -14), (-76, -34), (-52, -36), (-40, -22), (-8, -17), (16, -24), (52, -26), (82, -12), (92, 8), (86, 24), (-80, 24)]), 9, (10, 11)), COL, 8)
    p.stroke(T([(-78, -10), (-60, -20)]), 8 * k ** .5, WHT, .3, .4, n=20)
    p.stroke(T([(-12, 2), (20, -5), (58, -4)]), 9 * k ** .5, WHT, .2, .5, n=40)
    p.shape(sm(T([(74, -12), (88, -10), (94, 2), (82, 8), (72, 0)]), 7), WHT, 6)
    w(-48, 26, 32)
    w(54, 28, 25)


def racer(p, x, y, k=1.0, deg=0.0):
    """The racer: all nose, a wing at its tail, his scarf in the wind."""
    T = lambda q: at(p, q, x, y, deg, k)
    w = lambda a, b, r: (lambda q: tyre(p, q[0] - p.c[0], q[1] - p.c[1], r * k, deg))(T([(a, b)])[0])
    n = T([(-22, -22)])[0]
    bust(p, n[0] - p.c[0], n[1] - p.c[1], k * .9, deg, True)
    p.shape(sm(T([(-88, -2), (-104, -40), (-74, -42), (-62, -12)]), 8, (1, 2)), COL, 8)
    p.shape(sm(T([(-92, 6), (-86, -10), (-58, -18), (-40, -8), (-4, -8), (22, -20), (62, -10), (104, 14), (100, 24), (-84, 24)]), 9, (7, 8, 9)), WHT, 8)
    p.poly(sm(T([(-82, 8), (-40, 3), (20, -5), (62, 1), (96, 16), (60, 16), (-80, 17)]), 8, (4,)), COL)
    w(-58, 20, 31)
    w(56, 22, 24)


def front(p, x, y, k=1.0, deg=0.0):
    """The car from in front, coming: lamps like eyes, a radiator like a grin. About 170 k px wide."""
    T = lambda q: at(p, q, x, y, deg, k)
    for s in (-1, 1):                                   # the wheels, seen on edge
        p.shape(sm(T([(s * 54, 8), (s * 86, 6), (s * 90, 34), (s * 86, 64), (s * 58, 64)]), 8), INK, 5)
        for v in (18, 34, 50):
            p.stroke(T([(s * 66, v + 4), (s * 84, v - 2)]), 6 * k ** .5, WHT, .2, .2, n=14)
    n = T([(0, -44)])[0]
    h = (n[0] - p.c[0], n[1] - p.c[1] - 13 * k)
    head(p, h[0], h[1], 22 * k + 1, "angry", 0)
    p.shape(sm(T([(-26, -72), (-25, -92), (-10, -105), (10, -105), (25, -92), (26, -72), (0, -77)]), 8, (0, 5)), COL, LW)
    p.shape(sm(T([(-31, -74), (0, -81), (31, -74), (28, -66), (0, -71), (-28, -66)]), 7), COL, 6)
    for s in (-1, 1):
        p.shape(sm(T([(s * 2, -95), (s * 13, -98), (s * 21, -90), (s * 16, -84), (s * 4, -85)]), 7), WHT, 5)
    p.shape(sm(T([(-50, -30), (-40, -52), (0, -40), (40, -52), (50, -30)]), 8, (1, 3)), WHT, 7)
    p.shape(sm(T([(-64, 50), (-72, 16), (-62, -18), (-44, -34), (0, -40), (44, -34), (62, -18), (72, 16), (64, 50), (0, 56)]), 9, (0, 8)), COL, 8)
    p.stroke(T([(-34, -20), (-14, -27), (4, -28)]), 8.5 * k ** .5, WHT, .3, .5, n=30)
    for s in (-1, 1):
        q = T([(s * 42, 6)])[0]
        p.blot((q[0] + 1.5, q[1] + 2), 19 * k + 7, INK, .05)
        p.blot(q, 19 * k, WHT, .05)
        p.stroke(T([(s * 18, -14), (s * 42, -14), (s * 64, -22)]), 9 * k ** .5, INK, .2, .2, n=24)
    p.shape(sm(T([(-46, 34), (-20, 30), (20, 30), (46, 34), (38, 50), (0, 55), (-38, 50)]), 8, (0, 3)), WHT, 6.5)
    for v in (-24, -8, 8, 24):
        p.stroke(T([(v, 31), (v, 53)]), 5.5 * k ** .5, INK, .05, .05, n=12)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_car(f, v):
    """자동차 돌진: it rears up, and its hind wheel is on somebody."""
    p = page(701)
    stream(p, [(-94, -28), (-84, -4), (-48, 22)], 21)
    stream(p, [(-80, -62), (-74, -32), (-46, 0)], 18)
    form(p, [(-70, 72), (-76, 60), (-62, 50), (-36, 55), (-4, 48), (20, 52), (28, 62), (22, 73), (-26, 78)])
    eye(p, -61, 58, 8.5, "wide", -.3, -.6)
    eye(p, 12, 58, 8.5, "wide", .3, -.6)
    car(p, 7, 3, .94, -20)
    return p


def ic_car_awake(f, v):
    """The racer: it has been there and is already on its way back."""
    p = page(702)
    swoosh(p, 0, 0, 80, 170, 322, 36)
    swoosh(p, 0, 0, 80, -10, 142, 36)
    racer(p, 4, 6, .92, -18)
    return p


def ic_sub(f, v):
    """Handed down: the car, coming straight at you."""
    p = page(703)
    front(p, 1, 4, .95, -7)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def start(f, v):
    """3단 출발: the flag has hardly come down and he is already out of the picture."""
    p = page(711)
    p.stroke(at(p, [(-92, 97), (-78, 20), (-63, -88)]), 13, INK, press=EVEN)

    def cloth(u, w):                                    # u, w = 0..1 across and down, the wind in it
        x = -66 + 160 * u - 11 * w - 6 * math.sin(u * 5)
        return x, -80 + 80 * w + 13 * math.sin(u * 5.2 + .4) - 12 * u + 6 * w * math.sin(u * 4)
    edge = [cloth(u, 0) for u in np.linspace(0, 1, 24)] + [cloth(1, w) for w in np.linspace(0, 1, 8)] + [cloth(u, 1) for u in np.linspace(1, 0, 24)] + [cloth(0, w) for w in np.linspace(1, 0, 8)]
    p.shape(at(p, edge), WHT, 8)
    for i in range(5):
        for j in range(3):
            if (i + j) % 2 == 0:
                U, W = np.linspace(i / 5, (i + 1) / 5, 8), (j / 3, (j + 1) / 3)
                p.poly(at(p, [cloth(u, W[0]) for u in U] + [cloth(u, W[1]) for u in U[::-1]]), COL)
    dust(p, -44, 86, .9, -1)
    dust(p, -14, 92, .6, -1)
    man(p, 38, 94, .84, {"head": (22, -86), "neck": (12, -66), "hip": (-6, -36), "kn1": (22, -34), "ft1": (30, -8), "kn2": (-26, -22), "ft2": (-52, -26),
                         "el1": (26, -46), "ha1": (44, -52), "el2": (-12, -62), "ha2": (-30, -46)}, "angry", deg=6)
    cap(p, 64, 24, .84, 8)
    return p


def keep(f, v):
    """천천히 멈추기: he has stopped, but tell that to his tyre."""
    p = page(712)
    for a, w in (([(-100, 101), (-60, 98), (-18, 97)], 11), ([(-84, 87), (-56, 89), (-28, 89)], 7)):
        p.stroke(at(p, a), w, INK, .3, .1, dry=.3, n=40)
    for a in ([(40, -44), (14, -46), (-14, -34)], [(24, 92), (12, 96), (0, 94)], [(-2, -12), (-14, -10), (-26, -2)]):
        rush(p, a, 9)
    tyre(p, 51, 32, 52, 0, 17)
    p.stroke(at(p, [(-28, 8), (8, 18), (50, 32)]), 9, COL, line=INK, lw=5, press=EVEN)
    p.blot(pt(p, 50, 32), 9.5, INK, .06)
    man(p, -15, 95, 1.06, {"head": (-54, -86), "neck": (-45, -64), "hip": (-24, -32), "kn1": (0, -28), "ft1": (14, 0), "kn2": (-10, -12), "ft2": (-4, 0),
                           "el1": (-24, -82), "ha1": (-6, -86), "el2": (-26, -66), "ha2": (-12, -82)}, "angry")
    cap(p, -72, 4, 1.06, -8)
    return p


def firm(f, v):
    """맞아도 달리기: he runs inside his tyre, and what comes at him only meets rubber."""
    p = page(713)
    tyre(p, -12, 2, 92, 0, 0, None)
    c = pt(p, -12, 2)
    p.blot(c, 62, WHT, .03)
    p.stroke(ring_pts(c, 75, 95, 460, 1, 27), 13, COL, press=EVEN)
    man(p, -12, 58, .98, {"head": (14, -82), "neck": (6, -62), "hip": (-8, -30), "kn1": (24, -28), "ft1": (28, -4), "kn2": (-22, -12), "ft2": (-46, -20),
                          "el1": (24, -46), "ha1": (44, -54), "el2": (-20, -56), "ha2": (-34, -36)}, "calm")
    cap(p, 2, -22, .98, 4)
    p.shape(sm(at(p, [(58, 66), (74, 38), (80, 6), (76, -26), (86, -34), (100, -22), (104, 10), (100, 44), (86, 74), (68, 80)]), 9), WHT, LW)
    eye(p, 92, -8, 6.5, "out")
    eye(p, 91, 14, 6.5, "out")
    foe(p, -70, -56, .56, eyes="out", deg=-46, lw=6.5)
    for x, y, a in ((62, -66, -40), (84, -52, -70), (-92, -32, 200), (-34, -92, -80)):
        hit(p, x, y, a, 15)
    return p


def six(f, v):
    """6단 기어: there was no slot for a sixth one, so he tears one."""
    p = page(714)
    p.shape(sm(at(p, [(-80, 20), (74, 20), (94, 84), (85, 93), (-90, 93), (-99, 84)]), 8, (0, 1)), WHT, 8)
    for a in ([(-60, 34), (-70, 79)], [(-22, 34), (-26, 79)], [(-65, 56), (22, 56)], [(16, 34), (20, 56)]):
        p.stroke(at(p, a), 12, INK, press=EVEN, n=24)
        for q in a:
            p.blot(pt(p, *q), 6, INK, .05)
    p.poly(at(p, [(16, 50), (38, 52), (48, 62), (66, 58), (80, 70), (72, 78), (90, 92), (84, 101), (36, 101), (46, 88), (26, 80), (40, 70)]), INK)
    p.poly_ink(at(p, [(82, 40), (98, 32), (102, 52), (90, 58)]), WHT, 5)
    p.poly_ink(at(p, [(8, 80), (24, 84), (22, 100), (4, 97)]), WHT, 5)
    p.stroke(at(p, [(60, 86), (54, 40), (30, -12), (-10, -62)]), 19, WHT, line=INK, lw=7, press=EVEN)
    c = pt(p, -20, -70)
    p.blot((c[0] + 2.5, c[1] + 3), 38, INK, .04)
    p.blot(c, 31, COL, .04)
    p.stroke(ring_pts(c, 19, 185, 262), 9.5, WHT, .3, .5, n=30)
    p.blot(pt(p, -6, -82), 4, WHT, .1)
    fist(p, 36, -10, .84, 190, sleeve=COL, mirror=True)
    return p


def roll(f, v):
    """멀리 굴리기: he looks after it: it went over three of them and is still rolling."""
    p = page(715)
    p.stroke(at(p, [(-108, 8), (-60, 0), (-6, 2), (50, -14), (106, -2)]), 7.5, INK, .1, .1, n=80)
    for x, y, w, h in ((52, 9, 25, 8), (46, 40, 38, 12), (36, 80, 57, 18)):                            # flat as pancakes, the nearest one the biggest
        p.shape(sm(at(p, [(-w, h * .1), (-w * .8, -h * .7), (-w * .2, -h), (w * .5, -h * .85), (w, -h * .2), (w * .84, h * .7), (w * .1, h), (-w * .7, h * .8)], x, y), 8), WHT, 3.5 + w * .07)
        for s in (-1, 1):
            eye(p, x + s * w * .66, y - h * .1, 1.5 + w * .11, "out")
    a, b = np.array(pt(p, 34, 104)), np.array(pt(p, 53, -10))
    for t0, t1 in ((0, .15), (.19, .32), (.355, .47), (.5, .6), (.625, .71), (.735, .81), (.83, .9), (.92, 1)):      # the print of its tread, right over them
        q = lambda t, s: a + (b - a) * t + np.array([s * (21 - 16 * t), abs(s) * -7 * (1 - t)])
        p.poly([q(t0, -1), q(t0, 0), q(t0, 1), q(t1, 1), q(t1, 0), q(t1, -1)], COL)
    tyre(p, 53, -42, 27, 0, 0)
    hit(p, 13, -32, 172, 15, 8)
    hit(p, 15, -60, 200, 13, 7)
    man(p, -58, 97, 1.24, {"head": (2, -104), "el1": (34, -84), "ha1": (26, -108), "el2": (-20, -60), "ha2": (-8, -40), "ft1": (14, 0), "ft2": (-14, 0)}, None)
    T = lambda q: at(p, q, -56, -40, 0, 1.24)             # his cap from behind
    p.shape(sm(T([(-27, -4), (-29, -20), (-17, -35), (3, -39), (21, -32), (29, -17), (27, -3), (0, 3)]), 9, (0, 6)), COL, LW)
    p.stroke(T([(-27, -12), (0, -7), (27, -12)]), 7.5, WHT, .02, .02, n=40)
    p.stroke(T([(-14, -23), (-4, -29)]), 7, WHT, .3, .4, n=16)
    return p


def slow(f, v):
    """느림보 만들기: what is run over by a car goes on as a snail."""
    p = page(716)
    p.shape(sm(at(p, [(-101, 97), (-97, 89), (-60, 85), (40, 86), (72, 92), (60, 100), (-40, 101)]), 8), COL, 6)
    form(p, [(-98, 86), (-84, 72), (-40, 66), (10, 64), (34, 52), (42, 20), (52, -4), (68, -10), (84, 0), (90, 26), (88, 60), (78, 84), (40, 90), (-40, 91)], sharp=(0,))
    for a in ([(60, -4), (52, -30), (40, -44)], [(76, -4), (82, -32), (84, -52)]):
        limb(p, a, 9)
    for x, y in ((38, -48), (84, -58)):
        q = pt(p, x, y)
        p.blot((q[0] + 1, q[1] + 1.5), 19, INK, .05)
        p.blot(q, 13, WHT, .05)
        p.blot((q[0] + 3, q[1] + 6), 5, INK, .1)
        p.shape(sm(at(p, [(-14, 1), (-12, -10), (0, -15), (12, -10), (14, 1), (0, 0)], x, y), 7, (0, 4)), COL, 4)
    ln(p, [(62, 34), (73, 29), (83, 35)], 7)
    ln(p, [(-30, 80), (6, 80), (36, 74)], 6)
    tyre(p, -28, 12, 62, 0, 0)
    return p


def wide_(f, v):
    """힘껏 휘두르기: at full speed his arms get longer."""
    p = page(717)
    swoosh(p, -12, 14, 88, 190, 352, 46, sq=.92)
    man(p, -52, 95, .94, {"head": (-20, -84), "neck": (-12, -64), "hip": (-2, -34), "el1": (6, -56), "ha1": (24, -56), "el2": (6, -56), "ha2": (24, -56),
                          "kn1": (22, -26), "ft1": (30, 0), "kn2": (-20, -18), "ft2": (-34, 0)}, "angry")
    cap(p, -71, 16, .94, -8)
    for a in ([(-63, 35), (-34, 54), (-6, 50), (18, 30), (48, 26)], [(-63, 35), (-32, 38), (-8, 30), (14, 12), (44, 6)]):
        p.stroke(at(p, a), 9, INK, press=EVEN, n=120)
    tyre(p, 66, 14, 39, 0, 0)
    for y in (26, 4):
        p.blot(pt(p, 44, y + 2), 7.5, INK, .1)
    return p


def refund(f, v):
    """여럿 치면 충전: four of them on the windscreen, and the button on his wheel stands up again."""
    p = page(718)
    glass = sm(at(p, [(-98, 34), (-88, -70), (-70, -92), (0, -98), (70, -92), (88, -70), (98, 34), (0, 40)]), 9, (0, 6))
    p.shape(glass, WHT, 9)

    def splat():
        for x, y, k, a in ((-62, -14, 1.0, -14), (58, -6, 1.05, 12), (24, -58, .95, 170), (-26, -66, .85, 200)):
            q = [(-32, 20), (-38, 4), (-26, -20), (-6, -30), (14, -28), (28, -14), (38, 6), (30, 22), (10, 28), (-14, 26)]
            p.shape(sm(at(p, q, x, y, a, k), 9), WHT, LW)
    within(p, glass, splat)
    for x, y, r, kind in ((-74, -14, 10, "out"), (-48, -20, 10, "out"), (46, -8, 12, "wide"), (74, -2, 12, "wide"), (17, -55, 7.5, "out"), (41, -60, 7.5, "out"), (-38, -70, 9, "squint"), (-16, -64, 9, "squint")):
        eye(p, x, y, r, kind, 1 if x in (-38,) else -1 if x == -16 else 0, .3)
    p.stroke(at(p, [(-80, 50), (-30, 34), (4, -24)]), 10, INK, press=EVEN)
    p.shape(sm(at(p, [(-101, 96), (-99, 42), (-60, 32), (60, 32), (99, 42), (101, 96)]), 8, (0, 5)), COL, 8)
    c = pt(p, 0, 90)
    p.stroke(ring_pts(c, 62, 180, 360, .92, 15), 24, INK, press=EVEN)
    p.stroke(ring_pts(c, 62, 192, 260, .92, 9), 6, WHT, .2, .4)
    button(p, 0, 92, .74)
    for s in (-1, 1):
        fist(p, s * 58, 62, .62, -90 + s * 24, sleeve=WHT, lw=7, mirror=s < 0)
    return p


def gear(f, v):
    """속도 붙이기: he runs until his legs are a wheel."""
    p = page(719)
    stream(p, [(-104, 28), (-70, 26), (-20, 34)], 17)
    stream(p, [(-100, 66), (-66, 64), (-20, 64)], 22)
    c = pt(p, -2, 52)
    p.blot((c[0] + 2, c[1] + 3), 51, INK, .05)
    p.blot(c, 44, COL, .05)
    for a in (20, 140, 260):
        p.stroke([polar(c, math.radians(a + t), r) for t, r in ((0, 6), (24, 17), (58, 28), (100, 36))], 11, WHT, .4, .5, n=50)
    limb(p, [(-4, 46), (34, 70), (54, 92), (68, 86)], 9)
    limb(p, [(-4, 46), (-36, 32), (-54, 8), (-66, 14)], 9)
    p.stroke(at(p, [(-4, 48), (26, -14)]), 12.5, INK, press=EVEN, n=40)
    limb(p, [(24, -10), (-2, -2), (-22, -22)], 9)
    limb(p, [(24, -10), (50, 4), (74, -12)], 9)
    head(p, 35, -38, 24, "angry", 8)
    cap(p, 35, -38, 1.12, 10)
    return p


def tyre_(f, v):
    """타이어 굴리기: it does not stop for anybody."""
    p = page(720)
    form(p, [(-100, 92), (-97, 80), (-70, 75), (-20, 77), (0, 86), (-10, 95), (-60, 97)], WHT, LW)
    eye(p, -84, 70, 9, "wide", -.2, -.5)
    tyre(p, -10, 6, 70, 0, 18)
    foe(p, 68, 96, .84, eyes="wide", deg=14, look=(-4, 0))
    for a in ([(-88, -52), (-70, -68), (-50, -80)], [(-104, -14), (-100, -30), (-92, -42)]):
        rush(p, a, 9)
    hit(p, 82, 20, -50, 14, 7)
    hit(p, 96, 36, -20, 12, 7)
    return p


def car_(f, v):
    """자동차 돌진: he comes straight on, and they go off to both sides."""
    p = page(721)
    foe(p, -58, -18, .92, eyes="wide", deg=-34)
    foe(p, 44, -52, .74, eyes="out", deg=40)
    rush(p, [(-72, 44), (-92, 30), (-100, 6)], 9)
    rush(p, [(-66, 28), (-78, 22), (-84, 10)], 7)
    rush(p, [(70, 34), (90, 10), (94, -24)], 9)
    rush(p, [(62, 14), (74, -4), (76, -26)], 7)
    front(p, -2, 46, .78, 5)
    return p


TINT = (75, 93, 0)
BOOK = {
    "ic_driver_car": flat(ic_car),
    "ic_driver_car_awake": flat(ic_car_awake),
    "ic_sub_car": flat(ic_sub),
    "t_start": flat(start),
    "t_keep": flat(keep),
    "t_firm": flat(firm),
    "t_six": flat(six),
    "t_roll": flat(roll),
    "t_slow": flat(slow),
    "t_wide": flat(wide_),
    "t_refund": flat(refund),
    "l_gear": flat(gear),
    "l_tyre": flat(tyre_),
    "l_car": flat(car_),
}
