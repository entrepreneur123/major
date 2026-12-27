"""소방관: his things are a helmet with a long brim behind, a thick nozzle and its hose. What moves is always the water."""
from kitbase import *
from water import Water


# --- his things ---------------------------------------------------------------------------------------------------------

def helmet(p, x, y, k=1.0, deg=0.0, m=1, lw=LW):
    """His helmet from the side, on a head of 20.5 k px whose middle is (x, y): the dome, the brim that falls down behind his neck, the
    white plate on the forehead. m = -1: he looks to the left."""
    T = lambda q: at(p, [(a * m, b - 7) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-26, -4), (-26, -18), (-19, -30), (-6, -37), (8, -37), (21, -30), (27, -18), (27, -7), (10, -8), (-8, -7)]), 10), COL, lw)
    p.stroke(T([(-17, -17), (-11, -26), (-3, -30)]), 7.5 * k ** .5, WHT, .3, .5, .05, n=30)
    p.shape(sm(T([(35, -3), (31, -11), (11, -13), (-9, -12), (-25, -7), (-36, 5), (-46, 22), (-43, 28), (-33, 20), (-22, 8), (-9, 0), (11, -3), (28, 1)]), 10), COL, lw)
    p.shape(sm(T([(8, -35), (20, -42), (33, -35), (33, -20), (22, -7), (11, -20)]), 9, (0, 2, 4)), WHT, lw * .85)


def face(p, x, y, k=1.0):
    """What is to be seen of his face under the brim: two calm eyes; the head's middle at (x, y)."""
    for ex in (0, 11):
        q = pt(p, x + ex * k, y + 5 * k)
        p.stroke([(q[0] - 4.5 * k, q[1] - 2), (q[0], q[1] + 2), (q[0] + 4.5 * k, q[1] - 2)], 4.6 * k ** .5, INK, .3, .3, n=16)


def nozzle(p, x, y, k=1.0, deg=0.0, lw=LW):
    """The nozzle, its mouth to the right (deg turns it) at (50 k, 0), its middle at (x, y), 100 k px long: collar, cone, ring."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-28, -16), (0, -13), (32, -9), (32, 9), (0, 13), (-28, 16)]), 8, (0, 2, 3, 5)), COL, lw)
    p.shape(sm(T([(-50, -15), (-46, -19), (-29, -19), (-26, -14), (-26, 14), (-29, 19), (-46, 19), (-50, 15)]), 7), WHT, lw)
    p.shape(sm(T([(29, -12), (32, -15), (46, -16), (50, -12), (50, 12), (46, 16), (32, 15), (29, 12)]), 7), WHT, lw)
    p.stroke(T([(-20, -5), (0, -5), (20, -3)]), 7 * k ** .5, WHT, .2, .6, .05, n=30)


def hose(p, pts, w=15.0, lw=6.0, n=120):
    """The hose: a white tube along page points."""
    p.stroke(at(p, pts), w, WHT, press=[(0, 1), (1, 1)], rough=.03, line=INK, lw=lw, n=n)


def water(p, lw=7.0):
    """A body of water: put its parts together, then .ink()."""
    return Water(p, lw, p.c, INK, COL, COL)


def blast(w, x, y, deg, k=1.0, m=1):
    """Water out of a mouth at (x, y) along deg, 118 k px far: it opens like a fan and breaks up into fingers. m = -1: the other
    way up."""
    a = math.radians(deg)
    J = lambda q: [(x + math.cos(a) * u * k - math.sin(a) * v * k * m, y + math.sin(a) * u * k + math.cos(a) * v * k * m) for u, v in q]
    W = lambda *h: [i * k for i in h]
    w.arm(J([(-10, 0), (0, 0), (16, 0), (30, -2)]), *W(17, 21, 32, 40))
    w.sheet(*J([(0, -10), (30, -20), (62, -38), (84, -30), (92, 0), (80, 34), (58, 35), (30, 18), (0, 10)]))
    w.arm(J([(58, -22), (80, -42), (84, -66)]), *W(28, 20, 12), bead=9 * k)
    w.arm(J([(76, -10), (102, -22), (118, -14)]), *W(32, 24, 16), bead=11 * k)
    w.arm(J([(76, 16), (100, 22), (110, 42)]), *W(30, 20, 12), bead=9 * k)
    w.arm(J([(44, 22), (56, 46), (46, 64)]), *W(26, 16, 9), bead=7.5 * k)
    w.arm(J([(34, -14), (36, -34), (26, -46)]), *W(20, 12, 8), bead=6.5 * k)
    for q, b in (([(8, -3), (40, -14), (68, -24)], 11), ([(20, 4), (56, 6), (88, -2)], 13), ([(40, 16), (60, 24), (76, 24)], 8)):
        w.lane(J(q), b * k ** .7, WHT)
    return w


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_jet(f, v):
    """물대포: the nozzle, and what comes out of it."""
    p = page(701)
    blast(water(p, 7.5), -12, 13, -45, .94).ink(5, heavy=.6)
    nozzle(p, -41, 42, .86, -45, 8.5)
    tear(p, 60, 56, .8, 9, 20, COL, 6)
    tear(p, -36, -62, -2.0, 8.5, 22, COL, 6)
    return p


def ic_jet_awake(f, v):
    """Two of them, and a whole tree of water."""
    p = page(702)
    w = water(p, 7.5)
    w.sheet((-30, 4), (-20, -50), (4, -60), (24, -50), (32, 4), (0, 16))
    blast(w, -18, 18, -106, .82)
    blast(w, 20, 18, -70, .76, -1)
    w.ink(5, heavy=.6)
    nozzle(p, -27, 49, .7, -106, 8)
    nozzle(p, 31, 48, .7, -70, 8)
    tear(p, 84, 28, .7, 8.5, 18, COL, 6)
    tear(p, 6, -86, -1.5, 8.5, 16, COL, 6)
    return p


def ic_sub(f, v):
    """Handed down: a small jet that goes up and comes down again."""
    p = page(703)
    w = water(p, 7.5)
    w.arm([(-30, 8), (-10, -42), (24, -58), (54, -26), (60, 30)], 15, 22, 30, 36, 40)
    w.arm([(58, 28), (38, 48), (18, 50)], 26, 19, 12, bead=9)
    w.arm([(60, 28), (80, 34), (90, 14)], 22, 14, 9, bead=8)
    w.arm([(60, 20), (60, 48), (56, 66)], 38, 34, 26)
    w.lane([(-21, -4), (-3, -38), (24, -50), (44, -22), (49, 20)], 10, WHT)
    w.ink(6, heavy=.6)
    nozzle(p, -46, 38, .84, -62, 8.5)
    tear(p, 34, -86, -1.1, 9, 18, COL, 6)
    tear(p, 14, 14, 2.2, 8, 18, COL, 6)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def bricks(p, o, x0, y0, x1, y1, h=22, lw=7):
    """A piece of brick wall in the outline o: rows h high between (x0, y0) and (x1, y1)."""
    p.poly_ink(at(p, o), WHT, lw)
    for i, y in enumerate(np.arange(y0 + h, y1 - 4, h)):
        p.stroke(at(p, [(x0, y), ((x0 + x1) / 2, y + 1.5), (x1, y - 1)]), 5.5, INK, .05, .05, n=30)
    for i, y in enumerate(np.arange(y0, y1 - 4, h)):
        x = x0 + (x1 - x0) * (.36 if i % 2 else .68)
        p.stroke(at(p, [(x, y + 1), (x + 1, y + h)]), 5.5, INK, .05, .05, n=14)


def wall(f, v):
    """벽에 밀어붙이기: it did not know that a slime can be so flat."""
    p = page(711)
    bricks(p, [(60, -98), (99, -98), (97, -40), (99, 20), (96, 97), (60, 97), (62, 40), (58, -30)], 60, -98, 98, 97, 24)
    form(p, [(24, -76), (44, -92), (60, -74), (62, -20), (61, 40), (59, 76), (42, 92), (24, 78), (22, 30), (20, -30)])
    eye(p, 40, -64, 13, "wide", -.5, .3)
    eye(p, 40, 64, 13, "wide", -.5, -.3)
    w = water(p)
    w.arm([(-50, 14), (-24, 9), (4, 4)], 18, 30, 44)
    w.sheet((-10, -20), (14, -36), (30, -30), (27, 0), (30, 32), (16, 40), (-8, 26))
    w.arm([(14, -26), (-2, -46), (-22, -48)], 22, 15, 9, bead=8)
    w.arm([(14, 28), (-4, 50), (-26, 48)], 22, 15, 9, bead=8)
    w.lane([(-40, 6), (-12, -2), (18, -12)], 10, WHT)
    w.lane([(-24, 18), (0, 14), (18, 12)], 8, WHT)
    w.ink(5, heavy=.5)
    nozzle(p, -70, 18, .68, -10)
    tear(p, -44, -58, 3.6, 9, 22, COL, 6)
    return p


def stone(p, x, y, r, lw=6, fill=WHT):
    """What they throw at him."""
    q = [(math.cos(t) * r * k, math.sin(t) * r * k) for t, k in zip(np.linspace(0, TAU, 7, endpoint=False), (1, .85, 1.1, .9, 1.05, .8, 1.1))]
    p.poly_ink(at(p, q, x, y), fill, lw)


def turn(f, v):
    """빠른 물대포: he found the swivel chair from the office."""
    p = page(712)
    P = lambda t, r, y: (math.cos(math.radians(t)) * r, y + math.sin(math.radians(t)) * r * .3)
    a = water(p)
    a.arm([P(180, 90, 10), P(210, 92, 14), P(245, 92, 19), P(280, 92, 23), P(310, 90, 27), P(338, 88, 31)], 19, 21, 21, 19, 17, 14, bead=10)
    a.lane([P(t, 90, y) for t, y in ((205, 14), (250, 19), (300, 27))], 7, WHT)
    a.ink(4, heavy=.5)
    p.stroke(at(p, [(0, 60), (0, 88)]), 10, INK, .02, .02, n=20)
    for x, y in ((-38, 94), (38, 94), (4, 99)):
        p.stroke(at(p, [(0, 82), (x * .6, 85), (x, y)]), 9, INK, .02, .05, n=30)
        p.blot(pt(p, x, y), 6, INK, .05)
    p.shape(sm(at(p, [(-40, 60), (0, 54), (38, 60), (40, 69), (0, 75), (-41, 69)]), 9), COL, 7)
    man(p, 0, 60, 1.0, {"head": (0, -112), "neck": (0, -88), "hip": (-6, -6), "el1": (18, -66), "ha1": (38, -80), "el2": (10, -64), "ha2": (24, -78), "kn1": (34, -18), "ft1": (48, 16), "kn2": (20, -10), "ft2": (26, 22)})
    face(p, 0, -52)
    helmet(p, 0, -52, 1.0)
    b = water(p)
    b.arm([(66, -16), P(16, 88, -8), P(40, 92, -8), P(70, 92, -6), P(105, 92, -2), P(140, 92, 3), P(180, 90, 10)], 13, 23, 26, 26, 24, 22, 19)
    b.lane([P(t, 90, y) for t, y in ((24, -11), (60, -9), (100, -5), (140, 0))], 8, WHT)
    b.ink(4, heavy=.5)
    nozzle(p, 46, -19, .56, 8, 7)
    return p


def dome(f, v):
    """물의 벽: under his own waterfall he stays dry, and whatever they throw stays outside."""
    p = page(713)
    w = water(p)
    w.sheet((-72, -14), (-66, -56), (-36, -86), (6, -96), (46, -86), (72, -54), (78, -12), (62, -30), (30, -44), (-26, -44), (-58, -30))
    w.arm([(28, -20), (27, -50)], 13, 20)
    w.arm([(-62, -30), (-66, 14), (-63, 66)], 30, 26, 17, bead=10)
    w.arm([(66, -30), (71, 8), (70, 48)], 30, 25, 16, bead=10)
    w.arm([(-44, -42), (-46, -26), (-46, -14)], 20, 14, 10, bead=7)
    w.arm([(50, -42), (51, -20), (50, -2)], 20, 14, 10, bead=8)
    w.arm([(-90, 92), (-60, 93), (-36, 92)], 9, 14, 9)
    w.arm([(44, 92), (72, 93), (96, 92)], 9, 14, 9)
    w.lane([(4, -84), (-34, -74), (-56, -44), (-60, 0)], 11, WHT)
    w.lane([(38, -72), (60, -46), (66, -8)], 9, WHT)
    w.ink(5, heavy=.5)
    man(p, -6, 92, .98, {"head": (0, -80), "neck": (0, -58), "hip": (-2, -34), "el1": (20, -40), "ha1": (32, -58), "el2": (-20, -44), "ha2": (-26, -28)})
    face(p, -6, 14, .98)
    helmet(p, -6, 14, .98)
    nozzle(p, 28, 14, .6, -92, 6.8)
    p.blot(pt(p, 27, 36), 6, INK, .05)
    tear(p, 72, 74, 1.6, 8, 16, COL, 5.5)
    for x, y, r, a in ((-90, -78, 12, 200), (94, -70, 11, -20)):
        stone(p, x, y, r, 5.5)
        hit(p, x + (14 if x < 0 else -14), y + 22, a - 26, 14, 7)
        hit(p, x + (6 if x < 0 else -6), y + 34, a - 40 if x < 0 else a + 40, 12, 7)
    return p


def far(f, v):
    """더 센 물줄기: he is only a dot by now, and still his water pushes it on."""
    p = page(714)
    ln(p, [(-102, -34), (-60, -37), (-10, -35), (30, -37)], 6, INK, .2, .3, 60)
    man(p, -84, -34, .48, {"head": (0, -96), "neck": (-2, -74), "hip": (-10, -40), "el1": (14, -52), "ha1": (30, -52), "el2": (4, -48), "ha2": (22, -46), "kn1": (8, -24), "ft1": (14, 0), "kn2": (-22, -20), "ft2": (-32, 0)}, None, 6)
    helmet(p, -84, -80, .5, 0, 1, 5)
    for q in ([(-58, 0), (-46, 34), (-22, 72)], [(-76, 8), (-68, 50), (-44, 94)]):        # the way it has slid
        ln(p, q, 7, INK, .5, .15, 50)
    foe(p, 34, 84, 1.36, eyes="none", deg=11, kx=1.1)
    eye(p, 53, 36, 11.5, "wide", -.7, -.5)
    eye(p, 81, 40, 11.5, "wide", -.7, -.5)
    ln(p, [(57, 65), (66, 60), (75, 66)], 6.5)
    w = water(p)
    w.arm([(-54, -56), (-28, -38), (-2, -10), (12, 8)], 11, 24, 42, 54)
    w.arm([(10, -8), (24, -30), (44, -34)], 26, 16, 10, bead=9)
    w.arm([(18, 14), (24, 36), (20, 50)], 26, 16, 10, bead=9)
    w.arm([(-4, 14), (-16, 32), (-30, 33)], 24, 14, 9, bead=8)
    w.lane([(-36, -44), (-8, -20), (12, 4)], 10, WHT)
    w.lane([(-18, -22), (-2, -2), (6, 14)], 8, WHT)
    w.ink(5, heavy=.5)
    nozzle(p, -62, -60, .3, 26, 5)
    tear(p, 66, -22, -.5, 9, 20, COL, 6)
    return p


def refund(f, v):
    """부딪칠수록 빨리: heads knock, the water flies, and his helmet is full again."""
    p = page(715)
    form(p, [(-44, 46), (0, 52), (44, 46), (42, 74), (24, 95), (0, 99), (-25, 95), (-43, 74)], COL)
    p.stroke(at(p, [(-32, 62), (-29, 76), (-20, 86)]), 8, WHT, .3, .5, .05, n=30)
    form(p, [(-70, 46), (-54, 37), (0, 32), (54, 36), (70, 45), (52, 58), (0, 64), (-54, 59)], COL)
    form(p, [(-12, 66), (0, 63), (14, 66), (15, 80), (2, 92), (-12, 80)], WHT, 6.5, (0, 2, 4))
    w = water(p, 6.5)
    w.arm([(0, -30), (2, 6), (0, 40)], 22, 20, 26)
    w.sheet((-46, 44), (-36, 28), (-16, 36), (0, 30), (20, 36), (36, 26), (47, 44), (0, 50))
    w.lane([(-3, 0), (-3, 14), (-6, 30)], 7, WHT)
    w.ink(4, heavy=.4)
    foe(p, -52, -10, 1.06, eyes="none", deg=21, kx=1.06)
    foe(p, 54, -2, 1.06, eyes="none", deg=-23, kx=-1.06)
    for x, y, d in ((-44, -46, 1), (-21, -39, 1), (47, -42, -1), (24, -34, -1)):
        eye(p, x, y, 9, "squint", d)
    ln(p, [(-46, -23), (-38, -25), (-31, -19)], 6)
    ln(p, [(33, -14), (40, -20), (48, -18)], 6)
    tear(p, -4, -92, -1.8, 8.5, 18, COL, 6)
    tear(p, 26, -88, -.9, 7.5, 16, COL, 5.5)
    return p


def soak(f, v):
    """흠뻑 젖은 적: so wet and so slow that it is overtaken by a snail."""
    p = page(716)
    form(p, [(-88, 88), (-86, 58), (-72, 24), (-58, -14), (-38, -46), (-8, -60), (18, -48), (26, -24), (14, -16), (10, 0), (20, 26), (30, 58), (34, 88), (-26, 92)])
    w = water(p)
    w.sheet((-66, -4), (-44, -46), (-10, -64), (20, -52), (30, -24), (16, -10), (-6, -4), (-36, 4))
    w.arm([(-60, -10), (-70, 24), (-74, 50)], 22, 15, 10, bead=8)
    w.arm([(-34, -8), (-38, 12), (-39, 24)], 20, 13, 9, bead=7)
    w.arm([(4, -14), (5, 4), (7, 16)], 20, 14, 10, bead=8)
    w.arm([(26, -30), (33, -10), (34, 6)], 14, 10, 7, bead=7)
    w.lane([(-54, -14), (-40, -38), (-14, -52)], 10, WHT)
    w.ink(5, heavy=.5)
    q = water(p, 6.5)
    q.arm([(-96, 90), (-40, 93), (36, 91)], 10, 14, 10)
    q.ink(3, heavy=.3)
    for x in (-34, -2):
        p.blot(pt(p, x, 45), 12, INK, .06)
        p.blot(pt(p, x - .5, 44.5), 7.4, WHT, .06)
        p.poly(at(p, [(x - 9, 37), (x, 33), (x + 9, 37), (x + 11, 45), (x - 11, 45)]), WHT)
        ln(p, [(x - 14, 43), (x, 45.5), (x + 14, 43)], 6)
        p.blot(pt(p, x + 1, 49), 3.6, INK, .1)
    ln(p, [(-26, 70), (-16, 65), (-6, 70)], 6)
    form(p, [(46, 96), (48, 88), (66, 86), (80, 84), (83, 64), (92, 60), (98, 68), (97, 88), (92, 97), (70, 98)], WHT, 6.5)
    p.blot(pt(p, 64, 71), 21, INK, .04)
    p.blot(pt(p, 63, 70), 15.5, COL, .04)
    p.stroke(at(p, [(63, 71), (68, 68), (64, 63), (57, 69), (62, 78), (72, 76)]), 4.6, INK, .2, .3, n=50)
    for x, y in ((84, 48), (97, 50)):
        p.stroke(at(p, [(x + (90 - x) * .3, 64), (x, y)]), 5, INK, .1, .1, n=20)
        p.blot(pt(p, x, y), 5, INK, .06)
    return p


def wipe(f, v):
    """물로 씻어내기: down the drain with everything it has thrown."""
    p = page(717)
    foe(p, 40, -30, .92, eyes="none")
    eye(p, 34, -58, 11, "wide", -.6, .8)
    eye(p, 57, -57, 11, "wide", -.6, .8)
    w = water(p)
    w.sheet((-96, 26), (-84, -14), (-44, -36), (2, -40), (54, -36), (88, -10), (97, 28), (80, 64), (40, 86), (-6, 90), (-52, 84), (-86, 60))
    w.ink(4, heavy=.5)
    P = lambda t, r: (2 + math.cos(math.radians(t)) * r, 28 + math.sin(math.radians(t)) * r * .56)
    for t0, t1, r0, r1, b in ((150, 330, 84, 62, 10), (-20, 150, 82, 58, 10), (170, 340, 56, 34, 9), (-10, 160, 54, 34, 9)):
        ln(p, [P(t0 + (t1 - t0) * u, r0 + (r1 - r0) * u) for u in np.linspace(0, 1, 7)], b, WHT, .3, .6, 60)
    p.shape(sm(at(p, [P(t, 25) for t in range(0, 360, 40)]), 8), INK, 0, None)
    for t, r, k in ((196, 74, 15), (62, 72, 14), (318, 50, 11.5), (110, 24, 9)):
        x, y = P(t, r)
        p.blot(pt(p, x, y), k + 4, WHT, .05)
        p.blot(pt(p, x, y), k, INK, .05)
        ln(p, [(x - k * .5, y - k * .1), (x - k * .3, y - k * .5), (x + k * .1, y - k * .6)], 4.6, WHT, .3, .4, 20)
    return p


def wring(f, v):
    """젖은 적 노리기: whoever is wet is wrung out."""
    p = page(718)
    w = water(p)
    w.arm([(-34, 6), (-38, 30), (-36, 48)], 26, 17, 12, bead=11)
    w.arm([(-6, 8), (-4, 36), (-6, 58)], 32, 24, 16, bead=14)
    w.arm([(30, -8), (33, 12), (32, 24)], 24, 16, 11, bead=10)
    w.arm([(-58, 92), (-4, 90), (52, 93)], 9, 20, 9)
    w.lane([(-10, 20), (-9, 38), (-11, 56)], 9, WHT)
    w.lane([(-36, 20), (-39, 34), (-39, 44)], 6.5, WHT)
    w.ink(5, heavy=.5)
    form(p, [(-58, -26), (-38, -38), (-20, -56), (4, -66), (28, -66), (44, -62), (62, -54), (66, -30), (46, -20), (28, 0), (4, 14), (-24, 16), (-40, 8), (-56, 2)])
    for q in ([(-40, -36), (-26, -20), (-34, 6)], [(-54, -12), (-46, -14), (-40, -10)], [(36, -62), (32, -40), (46, -22)], [(60, -42), (54, -42), (48, -46)]):
        ln(p, q, 6.5)
    eye(p, -11, -30, 12, "wide", .4, .5)
    eye(p, 17, -38, 14, "wide", -.4, .5)
    form(p, [(-4, -4), (6, -11), (17, -7), (9, 2)], INK, 2)
    for x, y, a, m in ((-66, -10, -14, False), (66, -43, 167, True)):
        fist(p, x, y, .6, a, sleeve=INK, mirror=m, lw=7)
    tear(p, 34, 66, 1.6, 9, 18, COL, 5.5)
    return p


def bucket(p, x, y, k=1.0, deg=0.0, lw=LW):
    """A bucket, its mouth up (deg turns it), the middle of its mouth at (x, y), 76 k px wide."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.stroke(T([(-36, 2), (-30, -34), (0, -46), (30, -34), (36, 2)]), 6.5, INK, .05, .05, n=60)
    p.shape(sm(T([(-38, 0), (0, 6), (38, 0), (28, 62), (0, 68), (-28, 62)]), 8, (0, 2, 3, 5)), WHT, lw)
    p.poly(sm(T([(-33, 28), (0, 33), (33, 28), (31, 42), (0, 47), (-31, 42)]), 8, (0, 2, 3, 5)), INK)
    p.shape(sm(T([(-38, 0), (0, -9), (38, 0), (0, 9)]), 9, (0, 2)), COL, lw * .85)


def wet(f, v):
    """적시기: a bucket of cold water."""
    p = page(721)
    bucket(p, 24, -54, .8, -114)
    foe(p, -18, 96, 1.34, eyes="none")
    eye(p, -18, 66, 11, "squint", 1)
    eye(p, 12, 66, 11, "squint", -1)
    ln(p, [(-12, 84), (-4, 80), (4, 85), (12, 81)], 6)
    w = water(p)
    w.arm([(22, -54), (0, -44), (-15, -18), (-18, 6)], 42, 42, 44, 54)
    w.sheet((-52, 8), (-40, -8), (-16, -12), (12, -8), (22, 10), (12, 26), (-16, 22), (-42, 28))
    w.arm([(-44, 12), (-58, 34), (-62, 58)], 24, 16, 10, bead=9)
    w.arm([(-18, 16), (-20, 34), (-20, 42)], 20, 14, 10, bead=8)
    w.arm([(16, 14), (32, 26), (40, 50)], 22, 15, 10, bead=8)
    w.arm([(-38, -2), (-66, -12), (-80, 2)], 22, 15, 9, bead=8)
    w.arm([(12, -2), (38, -10), (54, 4)], 20, 14, 9, bead=8)
    w.lane([(6, -52), (-18, -34), (-28, 4)], 11, WHT)
    w.lane([(12, -34), (2, -12), (4, 8)], 8, WHT)
    w.ink(5, heavy=.5)
    tear(p, 70, 26, .7, 9, 20, COL, 6)
    tear(p, -84, -40, -2.3, 8.5, 20, COL, 6)
    return p


def spurt(f, v):
    """물벼락: it has sat down on the wrong hydrant."""
    p = page(722)
    w = water(p)
    w.arm([(0, 44), (-3, 8), (0, -34)], 26, 28, 42)
    w.arm([(0, -34), (-36, -36), (-62, -52)], 30, 20, 12, bead=10)
    w.arm([(0, -34), (40, -34), (60, -14)], 30, 20, 12, bead=10)
    w.arm([(-14, -28), (-38, -12), (-46, 8)], 20, 14, 9, bead=8)
    w.arm([(12, -24), (26, -6), (28, 8)], 18, 13, 9, bead=7)
    w.lane([(-6, 30), (-8, 6), (-14, -20)], 8, WHT)
    w.lane([(5, 22), (6, 0), (12, -18)], 7, WHT)
    w.ink(5, heavy=.5)
    foe(p, 0, -34, .9, eyes="none", deg=-10)
    eye(p, -1, -62, 9.5, "wide", -.2, .9)
    eye(p, 18, -65, 9.5, "wide", -.2, .9)
    form(p, [(-24, 30), (0, 35), (24, 30), (26, 90), (-26, 90)], COL, LW, (0, 2, 3, 4))
    form(p, [(-31, 24), (0, 20), (31, 24), (31, 34), (0, 39), (-31, 34)], WHT, 6.5)
    form(p, [(-33, 87), (0, 85), (33, 87), (34, 97), (-34, 97)], WHT, 6.5, (0, 2, 3, 4))
    for m in (-1, 1):
        form(p, [(m * 27, 53), (m * 38, 51), (m * 38, 71), (m * 27, 69)], WHT, 6)
    p.stroke(at(p, [(-15, 46), (-15, 62), (-14, 76)]), 7, WHT, .3, .5, .05, n=30)
    p.blot(pt(p, 4, 61), 11, INK, .05)
    p.blot(pt(p, 4, 61), 5.5, WHT, .05)
    T = lambda q: at(p, q, 74, 30, 118)
    p.shape(sm(T([(-24, 7), (-19, -10), (0, -19), (19, -10), (24, 7), (0, 12)]), 9), COL, 6.5)
    p.shape(sm(T([(-7, -17), (-6, -28), (6, -28), (7, -17)]), 7), WHT, 6)
    hit(p, 50, 26, 200, 14)
    hit(p, 56, 44, 160, 13)
    return p


def wild(f, v):
    """물대포: whoever is not a fireman should not hold on to the hose."""
    p = page(723)
    hose(p, [(-88, 90), (-30, 91), (22, 90), (52, 78), (52, 54), (22, 44), (-18, 42), (-50, 22), (-52, -10), (-34, -34), (-12, -32)], 17, 6.5, 220)
    limb(p, [(-34, -50), (-66, -70)], 11)
    limb(p, [(-66, -70), (-84, -58), (-101, -72)], 9.5)
    limb(p, [(-66, -70), (-80, -90), (-100, -98)], 9.5)
    head(p, -14, -72, 22, None)
    for x, y in ((-11, -76), (2, -73)):
        p.blot(pt(p, x, y), 3.8, INK, .1)
    form(p, [(-8, -65), (-2, -68), (3, -62), (-2, -56), (-8, -58)], INK, 1.5)
    blast(water(p), 26, -14, 24, .61).ink(4, heavy=.5)
    nozzle(p, 0, -26, .6, 24, 7)
    limb(p, [(-34, -50), (-20, -48), (-6, -37)], 9)
    form(p, [(-99, 76), (-80, 75), (-80, 97), (-99, 97)], COL, 6.5, (0, 1, 2, 3))
    return p


TINT = (14, 116, 144)
BOOK = {
    "ic_fireman_jet": flat(ic_jet),
    "ic_fireman_jet_awake": flat(ic_jet_awake),
    "ic_sub_fireman": flat(ic_sub),
    "t_wall": flat(wall),
    "t_turn": flat(turn),
    "t_guard": flat(dome),
    "t_far": flat(far),
    "t_refund": flat(refund),
    "t_soak": flat(soak),
    "t_wipe": flat(wipe),
    "t_wetdmg": flat(wring),
    "l_wet": flat(wet),
    "l_spurt": flat(spurt),
    "l_jet": flat(wild),
}
