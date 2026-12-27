"""CARD PICTURES A: the plain numbers (more damage, faster, sturdier ...), each one a tiny scene with the stick man and the slimes.
All points are given round the middle of the page, y grows downward."""
from cardbase import *
from toys_cards import union as _union


# --- the pen of this module ------------------------------------------------------------------------------------------------

def _pt(p, x, y):
    return at(p, [(x, y)])[0]


def _ln(p, pts, w=6.5, col=INK, head=.3, tail=.4, n=40):
    """A line inside a form: a fold, a finger, a brow."""
    p.stroke(at(p, pts), w, col, head, tail, n=n)


def _limb(p, pts, w=8.6, col=INK):
    """An arm or a leg: even, a little thinner in the middle, round at its end."""
    p.stroke(at(p, pts), w, col, press=[(0, .9), (.5, 1), (1, .88)], n=60)
    for q in (pts[0], pts[-1]):
        p.blot(_pt(p, *q), w * .46, col, .05, n=30)


def _form(p, pts, fill=WHT, lw=LW, sharp=()):
    """A closed outline in page points, held inside the page. Gives back the outline as it was drawn (10 points for each given one)."""
    o = sm(at(p, np.clip(np.asarray(pts, float), -100, 97)), 10, sharp)
    p.shape(o, fill, lw)
    return o


def _swell(p, o, i0, i1, sag, shine):
    """What is swollen: the outline o from its point i0 to i1 filled with the colour, its lower edge sags by `sag`; light on it."""
    q = o[i0 * 10:i1 * 10 + 1]
    a, b = q[-1], q[0]
    t = np.linspace(0, 1, 24)[1:-1, None]
    low = a + (b - a) * t + np.c_[np.zeros(22), sag * np.sin(math.pi * t[:, 0]) * (1 + .1 * np.sin(2.5 * TAU * t[:, 0]))]
    p.poly(np.vstack([q, low]), COL)
    _ln(p, shine, 12, WHT)


def _head(p, x, y, r=23, face=None, look=6, tilt=0.0):
    """His head. look = how far his face is turned to the right (minus: left)."""
    p.blot(_pt(p, x + LW * .2, y + LW * .3), r + LW * .62, INK, .035)
    p.blot(_pt(p, x, y), r - LW * .3, WHT, .035)
    for ex in (look - 6.5, look + 6.5):
        q = _pt(p, x + ex, y - 1 + tilt * ex)
        if face == "eyes":
            p.blot(q, 4.2, INK, .1)
        elif face == "calm":
            q = (q[0] + (2.5 if ex > look else -2.5), q[1])
            p.stroke([(q[0] - 7, q[1] - 1), (q[0] - 3, q[1] + 2), (q[0] + 3, q[1] + 2), (q[0] + 7, q[1] - 1)], 4.8, INK, .15, .15, n=24)
        elif face == "angry":
            s = 1 if ex > look else -1
            p.stroke([(q[0] - 5 * s, q[1] - 5), (q[0] + 5 * s, q[1] - 9)], 5, INK, .3, .3, n=14)
            p.blot(q, 3.8, INK, .1)


def _eye(p, x, y, r=5.5, kind="dot", dx=0.0, dy=0.0):
    """An eye of a slime: dot | wide (r = the white of it, dx/dy where it looks, -1..1) | out | shut | squint (dx = which way it is squeezed)"""
    q = _pt(p, x, y)
    if kind == "dot":
        p.blot(q, r, INK, .1)
    elif kind == "wide":
        p.blot((q[0] + 1, q[1] + 1.4), r + 5.6, INK, .06)
        p.blot(q, r, WHT, .06)
        p.blot((q[0] + dx * r * .5, q[1] + dy * r * .5), max(3.8, r * .44), INK, .08)
    elif kind == "out":
        for s in (1, -1):
            p.stroke([(q[0] - r, q[1] - r * s), (q[0] + r, q[1] + r * s * .9)], 6, INK, .2, .3, n=16)
    elif kind == "shut":
        p.stroke([(q[0] - r, q[1] - 1), (q[0], q[1] + r * .6), (q[0] + r, q[1] - 1)], 6, INK, .3, .3, n=20)
    elif kind == "squint":
        p.stroke([(q[0] - r * dx, q[1] - r), (q[0] + r * dx * .8, q[1])], 6, INK, .3, .1, n=20)
        p.stroke([(q[0] + r * dx * .8, q[1]), (q[0] - r * dx, q[1] + r * .9)], 6, INK, .1, .3, n=20)


def _hit(p, x, y, deg, l=18, w=8.5, col=INK):
    """One short stroke thrown off a blow."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    p.stroke(at(p, [(x, y), (x + c * l * .5 - s * 1.5, y + s * l * .5 + c * 1.5), (x + c * l, y + s * l)]), w, col, .25, .7, n=24)


def _flat_button(p, x, y, k=1.0, deg=0.0, lw=LW):
    """The big button hit so hard that its cap swells out to both sides."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-58, -14), (-52, -25), (0, -31), (52, -25), (58, -14), (56, 2), (42, 10), (0, 14), (-43, 10), (-57, 1)]), 10), WHT, lw)
    p.shape(sm(T([(-40, -17), (-52, -25), (-50, -40), (-30, -46), (-12, -37), (6, -34), (22, -39), (38, -47), (53, -38), (52, -23), (40, -16), (20, -10), (-20, -10)]), 10), COL, lw)
    p.stroke(T([(-43, -31), (-37, -38), (-28, -39)]), 6.5, WHT, .3, .5, n=26)


def _knob(p, x, y, k=1.0, deg=0.0, m=1):
    """The end of his arm, seen large: the shared fist without its cuff."""
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-30, -21), (-14, -31), (12, -34), (28, -31), (34, -20), (36, 0), (33, 22), (20, 31), (-8, 30), (-32, 22), (-36, 0)]), 10), WHT, LW)
    for yy in (-13, 3, 18):
        p.stroke(T([(33, yy - 3), (20, yy), (11, yy + 1)]), 6.0, INK, .2, .5, n=26)
    p.stroke(T([(-20, -8), (-2, -6), (10, 2), (8, 14), (-4, 17), (-16, 13)]), 5.5, INK, .3, .3, n=40)


# --- the pictures ----------------------------------------------------------------------------------------------------------

def atk(f, v):
    """공격력: the fist goes into the cheek up to the thumb, and comes out as a bump on the other side."""
    p = page(11)
    fist(p, -20, 8, 1.28, -5)
    _form(p, [(-34, 95), (-48, 80), (-34, 62), (-6, 47), (6, 27), (10, 4), (3, -24), (-12, -37), (-34, -49), (-44, -70), (-26, -92), (12, -98), (46, -88), (62, -62),
              (76, -50), (93, -34), (98, -4), (92, 26), (76, 44), (66, 58), (72, 76), (82, 92), (24, 97)], WHT, LW)
    _eye(p, -8, -64, 12, "wide", -.4, .4)
    _eye(p, 26, -60, 14, "wide", -.4, .4)
    _ln(p, [(22, -26), (30, 2), (22, 32)], 7.5)
    _form(p, [(46, 10), (54, 0), (66, 4), (66, 18), (56, 24), (46, 20)], INK, 2.5)
    _ln(p, [(76, -26), (83, -4), (78, 18)], 6.5)
    _hit(p, 82, -62, -40, 24)
    _hit(p, 90, 58, 40, 18)
    return p


def aspd(f, v):
    """공격 속도: he drums on a slime's head, every stick in three places."""
    p = page(12)
    def stick(x, y, deg, l, was=()):
        for d, k in was:                                # where it was a moment ago: only its colour is left in the air
            a = math.radians(d)
            q = [(x + math.cos(a) * r, y + math.sin(a) * r) for r in (12, k * .6, k)]
            p.stroke(at(p, q), 12, COL, press=[(0, .25), (.55, .7), (.9, 1), (1, .8)], n=50)
            p.blot(_pt(p, *q[-1]), 5.4, COL, .1)
        o = [(-17, -5.5), (-17, 5.5), (l * .72, 3.6), (l * .8, 3), (l * .87, 7), (l * .97, 5.5), (l, 0), (l * .97, -5.5), (l * .87, -7), (l * .8, -3), (l * .72, -3.6)]
        p.shape(sm(at(p, o, x, y, deg), 6, (0, 1)), WHT, 5.6)
    _limb(p, [(-6, -40), (-2, 30)], 11.5)
    _limb(p, [(-6, -38), (-44, -52), (-80, -34)])
    _limb(p, [(-6, -38), (28, -22), (60, -30)])
    _head(p, -14, -70, 26, "angry", 2)
    _form(p, [(-88, 92), (-96, 64), (-84, 40), (-60, 28), (-42, 28), (-28, 42), (-12, 28), (18, 20), (50, 22), (78, 36), (92, 62), (90, 93), (40, 97), (-40, 97)])
    stick(-78, -32, 53, 80, ((-4, 54), (16, 62), (35, 72)))
    stick(60, -30, -88, 68, ((-14, 40), (-37, 50), (-62, 62)))
    p.blot(_pt(p, -78, -32), 7.5, INK, .1); p.blot(_pt(p, 60, -30), 7.5, INK, .1)
    _hit(p, -10, 14, -46, 17)
    _hit(p, -58, 16, 205, 16)
    _hit(p, 4, 30, -10, 14)
    _eye(p, -24, 66, 11, "squint", 1)
    _eye(p, 24, 64, 11, "squint", -1)
    _form(p, [(-12, 82), (2, 79), (14, 83), (2, 88)], INK, 3)
    return p


def crit(f, v):
    """치명타: one enormous shiny lump, and he squints at it."""
    p = page(13)
    o = _form(p, [(-96, 94), (-98, 66), (-84, 38), (-58, 22), (-48, 8), (-64, -18), (-64, -54), (-38, -82), (0, -86), (28, -62), (30, -26), (14, 2), (22, 16), (50, 32), (68, 60), (74, 95), (20, 97), (-46, 97)])
    _swell(p, o, 5, 10, 14, [(-46, -30), (-44, -54), (-22, -68)])
    _eye(p, -38, 54, 15, "wide", .95, -.6)
    _eye(p, 4, 52, 17, "wide", -.95, -.6)
    _ln(p, [(-38, 85), (-26, 79), (-13, 86), (2, 79), (14, 85)], 6.5)
    fist(p, 61, -56, .66, 135, sleeve=WHT)
    _hit(p, 40, -12, 30, 20)
    _hit(p, 36, 8, 62, 14)
    _hit(p, 22, -88, -62, 14)
    return p


def extra(f, v):
    """치명타 덤: a lump on the lump: the first one has its plaster already."""
    p = page(14)
    o = _form(p, [(-76, 95), (-80, 70), (-66, 50), (-44, 40), (-36, 30), (-50, 8), (-44, -18), (-24, -32), (-18, -42), (-28, -62), (-14, -88), (14, -96), (40, -82), (46, -58), (34, -38),
              (32, -30), (48, -14), (50, 12), (34, 32), (42, 42), (62, 52), (76, 74), (78, 95), (0, 97)])
    _swell(p, o, 9, 13, 14, [(-12, -62), (-6, -76), (8, -82)])
    _ln(p, [(-34, 6), (-32, -8), (-22, -18)], 7.5)
    for a in (34, -46):
        p.poly_ink(at(p, [(-25, -7), (25, -8), (26, 7), (-25, 8)], 9, 6, a), COL, 4.6)
    p.poly(at(p, [(-6, -6), (6, -7), (7, 6), (-6, 6)], 9, 6, -6), COL)
    _eye(p, -24, 66, 12, "wide", .3, -1)
    _eye(p, 16, 64, 14, "wide", 0, -1)
    _ln(p, [(-12, 88), (0, 83), (12, 89)], 6.5)
    _hit(p, -44, -62, 200, 26)
    _hit(p, -34, -88, 226, 18)
    _hit(p, 62, -66, -24, 28)
    return p


def skill(f, v):
    """스킬 피해: both fists down on the big button, all of him still in the air."""
    p = page(15)
    _flat_button(p, 0, 76, 1.54, -3)
    hip = (46, -62)
    _limb(p, [hip, (80, -82), (62, -101)], 9.5)
    _limb(p, [hip, (82, -48), (102, -72)], 9.5)
    _limb(p, [(0, -38), hip], 12)
    _limb(p, [(0, -38), (-34, -24), (-32, 0)], 9)
    _head(p, -26, -66, 26, "angry", -2, .12)
    _limb(p, [(0, -38), (32, -20), (26, 0)], 9)
    _knob(p, -32, 10, .68, 96)
    _knob(p, 24, 8, .68, 82, -1)
    _hit(p, -72, 10, 212, 28)
    _hit(p, -66, -12, 238, 18)
    _hit(p, 68, 6, -28, 30)
    return p


def proc(f, v):
    """특성 피해: the hat has arms, and shows them."""
    p = page(16)
    F = [(0, .9), (.5, 1), (1, .9)]
    for s, dx, dy in ((-1, 1, 6), (1, -2, -14)):
        G = lambda q: [(x * s + dx, y + dy) for x, y in q]
        _union(p, [(G([(24, 40), (54, 34), (82, 24)]), 25, F), (G([(46, 22), (62, 10)]), 44, F), (G([(83, 22), (85, -4), (72, -34)]), 23, [(0, 1), (.4, 1.2), (1, .72)]),
                   (G([(60, -52), (74, -52)]), 36, F)], WHT, LW)
        _ln(p, G([(38, 10), (52, -2), (66, 6)]), 6.5)
        for yy in (-61, -51, -41):
            _ln(p, G([(47, yy), (59, yy + 1)]), 6)
        _ln(p, G([(66, -62), (76, -52), (68, -42)]), 5.5)
    hat(p, -2, 74, 1.42, -7)
    return p


def hunt(f, v):
    """보스 피해: the big one wears a crown; not for long."""
    p = page(17)
    _form(p, [(-92, 94), (-97, 64), (-86, 28), (-54, 4), (-8, -4), (40, 0), (74, 22), (90, 56), (92, 94), (0, 97)])
    _ln(p, [(-78, 62), (-72, 42), (-56, 26)], 8)
    _eye(p, 4, 44, 16, "wide", -.4, -.95)
    _eye(p, 52, 42, 18, "wide", -.6, -.8)
    _ln(p, [(10, 84), (28, 76), (50, 83)], 7.5)
    # the crown comes off
    T = lambda q: at(p, q, 39, -44, 27, 1.02)
    p.poly_ink(T([(-34, 12), (-44, -26), (-21, -11), (-3, -44), (15, -14), (41, -32), (34, 12), (0, 17)]), COL, LW * .82)
    p.stroke(T([(-26, 2), (0, 6), (26, 2)]), 8, WHT, .2, .2, n=30)
    _hit(p, 84, 4, 48, 16)
    hip = (-44, -34)
    _limb(p, [hip, (-22, -30), (-20, 0)], 9)
    _limb(p, [hip, (-12, -36), (6, -6)], 9)
    _limb(p, [(-68, -58), hip], 11.5)
    _limb(p, [(-68, -58), (-32, -70), (6, -66)], 8.6)
    _head(p, -78, -78, 22, "angry", 5)
    _limb(p, [(-66, -56), (-30, -58), (10, -50)], 8.6)
    return p


def wave(f, v):
    """공격 범위: one pole that is far too long, and three slimes go up at once."""
    p = page(18)
    for x, y, d, k, e in ((-2, 14, -24, .72, "out"), (33, -56, -146, .76, "wide"), (73, -5, 66, .74, "out")):
        a = math.radians(d)
        x, y = x - 34 * k * math.sin(a), y + 34 * k * math.cos(a)
        foe(p, x, y, k, eyes="none", deg=d)
        for ex in (2, 24):
            q = at(p, [(ex, -29)], x, y, d, k)[0]
            _eye(p, q[0] - p.c[0], q[1] - p.c[1], 6.5 if e == "out" else 8, e, .1, .8)
    _limb(p, [(-84, 34), (-92, 66), (-102, 96)], 9.5)
    _limb(p, [(-62, 0), (-40, 18), (-34, 48)])
    _limb(p, [(-62, 0), (-84, 34)], 12)
    _limb(p, [(-84, 34), (-46, 50), (-60, 96)], 9.5)
    _head(p, -58, -34, 26, "angry", 8)
    p.stroke(at(p, [(-86, 48), (-32, 56), (36, 64), (93, 43)]), 12, COL, .02, .02, line=INK, lw=6)
    _limb(p, [(-62, 0), (-88, 20), (-60, 48)])
    p.stroke(at(p, [(-26, 84), (34, 98), (96, 72)]), 12, INK, .7, .2, .06, .4)
    _hit(p, 32, 46, -84, 26)
    _hit(p, 50, 44, -56, 18)
    _hit(p, 72, -48, -46, 18)
    return p


def hp(f, v):
    """최대 체력: a mountain of rice, and a belly that shows where the last one went."""
    p = page(19)
    _limb(p, [(-68, 44), (-76, 70), (-84, 95)], 9.5)
    _limb(p, [(-40, 46), (-34, 70), (-28, 95)], 9.5)
    _form(p, [(-58, -28), (-32, -20), (-12, 8), (-16, 40), (-42, 60), (-74, 54), (-92, 28), (-86, -4)])
    _ln(p, [(-50, 28), (-44, 33), (-40, 28)], 6)
    _limb(p, [(-60, -26), (-99, -6), (-76, 16)])
    _head(p, -58, -58, 26, "calm", 8)
    # rice, heaped far over the rim
    _form(p, [(0, 34), (-6, 14), (4, -4), (6, -30), (18, -44), (22, -68), (38, -84), (56, -92), (72, -80), (80, -60), (86, -36), (92, -14), (95, 10), (91, 32)])
    for x, y, d in ((40, -66, 20), (60, -66, -40), (30, -36, -20), (54, -40, 40), (74, -34, -10), (20, -6, 40), (46, -10, -30), (68, -2, 25), (84, 2, -50)):
        _hit(p, x, y, d, 11, 6.5)
    _form(p, [(-8, 26), (48, 34), (94, 25), (89, 56), (72, 78), (70, 90), (28, 91), (26, 79), (4, 60)], COL, LW * .95, (0, 2, 5, 6))
    _ln(p, [(10, 46), (16, 58), (26, 68)], 8, WHT)
    _limb(p, [(-50, -26), (-20, 2), (4, 54)])
    return p


def def_(f, v):
    """받는 피해 감소: a pot on his head, its lid in his hand, a stone that has found out."""
    p = page(20)
    hip = (-54, 36)
    _limb(p, [hip, (-80, 60), (-96, 94)], 9.5)
    _limb(p, [(-38, -4), hip], 12)
    _limb(p, [hip, (-16, 50), (-22, 96)], 9.5)
    _head(p, -34, -28, 27, None)
    p.blot(_pt(p, -28, -24), 4.8, INK); p.blot(_pt(p, -13, -26), 4.8, INK)
    # the pot, upside down
    T = lambda q: at(p, q, -38, -54, -9)
    for s in (-1, 1):
        p.stroke(T([(36 * s, -14), (52 * s, -17), (51 * s, 2), (36 * s, 2)]), 8, INK, .1, .1, n=40)
    p.shape(sm(T([(-40, 8), (-37, -14), (-36, -38), (-22, -43), (22, -44), (36, -38), (37, -14), (41, 8), (0, 13)]), 9, (0, 7)), COL, LW)
    p.stroke(T([(-24, -10), (-24, -26), (-16, -32)]), 8, WHT, .3, .4, n=30)
    # its lid, from the side
    T = lambda q: at(p, q, 31, 22, 9)
    p.stroke(T([(40, 0), (56, 0)]), 11, INK, .01, .01, n=20)
    p.shape(sm(T([(56, -13), (66, -11), (69, 1), (65, 12), (56, 13), (52, 0)]), 8), WHT, 6.5)
    p.shape(sm(T([(6, -57), (24, -46), (38, -22), (42, 2), (37, 26), (24, 47), (6, 58)]), 10, (0, 6)), COL, LW)
    p.shape(sm(T([(-7, -66), (6, -67), (10, -58), (10, 58), (5, 67), (-8, 66), (-10, 56), (-10, -56)]), 8), WHT, LW)
    p.stroke(T([(20, -32), (28, -16), (30, -2)]), 7.5, WHT, .3, .5, n=30)
    _limb(p, [(-38, -4), (-14, 28), (22, 24)])
    _form(p, [(66, -84), (82, -96), (98, -84), (97, -62), (78, -54), (62, -66)], INK, 3, (0, 3))
    _ln(p, [(74, -70), (82, -82), (90, -78)], 6, WHT)
    _hit(p, 50, -58, 238, 22)
    _hit(p, 88, -36, 34, 18)
    return p


def ls(f, v):
    """처치 회복: lunch, on somebody who does not mind any more."""
    p = page(21)
    _limb(p, [(-34, -20), (-68, 4), (-76, 44)])
    _form(p, [(-97, 90), (-99, 68), (-80, 50), (-44, 40), (-8, 44), (30, 40), (68, 48), (92, 68), (96, 92), (40, 97), (-40, 97)])
    _eye(p, 52, 72, 8.5, "out"); _eye(p, 78, 74, 8.5, "out")
    _limb(p, [(-34, -20), (-32, 34)], 12.5)
    _limb(p, [(-32, 34), (0, 30), (-8, 78)], 9.5)
    _limb(p, [(-32, 34), (14, 16), (24, 64)], 9.5)
    _head(p, -34, -56, 30, "calm", 9)
    _ln(p, [(-29, -38), (-20, -34), (-11, -39)], 6)
    p.stroke(at(p, [(42, 26), (62, -98)]), 7, INK, .05, .1)
    for x, y, r, c in ((49, -26, 17, COL), (54, -51, 14, WHT), (58, -76, 17, COL)):
        _form(p, [(x - r, y - 7), (x - 7, y - 12), (x + r * .8, y - 11), (x + r, y + 3), (x + 6, y + 11), (x - r * .9, y + 11)], c, 6)
        if c is COL:
            _hit(p, x - 9, y - 3, -8, 12, 6.5, WHT)
    _limb(p, [(-34, -18), (4, 14), (45, 5)])
    return p


def move(f, v):
    """이동 속도: he leans so far that his legs cannot keep up in twos."""
    p = page(22)
    hip = (-8, 14)
    _limb(p, [(42, -30), (8, -46), (-36, -42)])
    p.stroke(at(p, ring_pts(hip, 77, -26, 178)), 13, COL, .25, .4)
    for a in (-8, 28, 64, 100, 136, 172, 208):
        r = 68 + 4 * math.sin(a * 3)
        K = lambda d, q: (hip[0] + math.cos(math.radians(d)) * q, hip[1] + math.sin(math.radians(d)) * q)
        k, t = K(a - 22, 38), K(a + 5, r)
        _limb(p, [hip, k, t], 8.4)
        d = math.radians(a - 74)
        p.stroke(at(p, [(t[0] - math.cos(d) * 3, t[1] - math.sin(d) * 3), (t[0] + math.cos(d) * 17, t[1] + math.sin(d) * 17)]), 12, INK, .1, .35, n=16)
    _limb(p, [hip, (42, -30)], 12.5)
    _limb(p, [(42, -30), (8, -30), (-26, -66)])
    _head(p, 70, -52, 27, "eyes", 10)
    _form(p, [(-100, 92), (-99, 74), (-86, 68), (-78, 56), (-62, 58), (-56, 72), (-42, 78), (-44, 90), (-30, 95), (-66, 97)], WHT, 6.5, (8,))
    _ln(p, [(-84, 82), (-76, 74), (-66, 78)], 6)
    return p


def chain(f, v):
    """처치 충전: the one who is out feeds the button."""
    p = page(23)
    p.stroke(at(p, [(-72, -52), (-72, -86), (-40, -99), (-8, -84), (2, -54), (-14, -34), (-30, -46)]), 9, INK, .02, .02, n=120)
    p.stroke(at(p, [(-14, -34), (-30, -46), (-26, -68), (2, -84), (48, -84), (82, -58), (92, -14), (78, 40)]), 9, INK, .02, .02, n=140)
    _form(p, [(-94, 91), (-97, 62), (-86, 40), (-60, 28), (-28, 32), (-4, 48), (8, 72), (10, 95), (-40, 97)])
    _eye(p, -68, 62, 9.5, "out"); _eye(p, -36, 64, 9.5, "out")
    _ln(p, [(-60, 84), (-50, 80), (-40, 84)], 6.5)
    T = lambda q: at(p, q, -68, -14, -7, 1.1)
    for x in (-10, 10):
        p.stroke(T([(x, 18), (x, 44)]), 8.5, INK, .05, .05, n=20)
    p.shape(sm(T([(-21, 18), (-22, -10), (-12, -21), (-8, -36), (8, -36), (12, -21), (22, -10), (21, 18)]), 9, (0, 7)), WHT, LW)
    p.stroke(T([(-11, 7), (-11, -6)]), 6.5, INK, .3, .5, n=20)
    button(p, 45, 85, .96)
    _hit(p, 14, 6, 224, 22)
    _hit(p, 38, 0, 262, 18)
    _hit(p, 64, 2, 296, 16)
    return p


def leech(f, v):
    """흡혈: she drinks, he shrinks."""
    p = page(24)
    _form(p, [(34, 97), (44, 68), (56, 44), (52, 18), (56, -10), (72, -20), (86, -6), (90, 20), (82, 44), (90, 68), (101, 96), (70, 101)])
    _eye(p, 66, 10, 7, "wide", -.8, .2); _eye(p, 84, 12, 6, "wide", -.8, .2)
    _ln(p, [(66, 32), (72, 29), (79, 33)], 5.5)
    _ln(p, [(58, 56), (66, 60)], 6); _ln(p, [(86, 68), (76, 72)], 6)
    for q in ([(-30, -46), (-60, -66), (-96, -98), (-52, -100), (-22, -74)], [(-20, -48), (-26, -78), (-10, -101), (12, -96), (4, -68)]):
        _form(p, q, WHT, 6.5, (0,))
    for q in ([(-50, 30), (-74, 58), (-66, 94)], [(-34, 34), (-40, 66), (-26, 97)], [(-14, 20), (4, 46), (0, 80)]):
        p.stroke(at(p, q), 7.5, INK, press=[(0, 1), (.6, 1), (1, .6)], n=50)
    _form(p, [(-22, -40), (4, -20), (8, 10), (-12, 38), (-46, 46), (-82, 34), (-98, 6), (-84, -24), (-52, -40)], COL)
    _ln(p, [(-80, 0), (-70, -16), (-52, -24)], 10, WHT)
    p.stroke(at(p, [(8, -40), (32, -24), (58, 8)]), 9.5, INK, press=[(0, 1), (.7, .85), (1, .55)])
    _head(p, 0, -44, 23, None)
    _ln(p, [(-4, -54), (14, -51)], 6.5); p.blot(_pt(p, 7, -46), 5, INK)
    _ln(p, [(-10, -36), (-2, -31), (7, -34)], 5.5)
    return p


def leech_skill(f, v):
    """스킬 흡혈: she rides on the button and reaches him with her straw."""
    p = page(25)
    _form(p, [(28, 95), (30, 70), (42, 44), (58, 22), (63, 2), (71, 2), (77, 22), (92, 44), (97, 70), (97, 95), (64, 97)], WHT, LW)
    _eye(p, 53, 62, 9, "wide", .2, -1); _eye(p, 77, 63, 10, "wide", -.2, -1)
    _form(p, [(60, 83), (66, 79), (72, 84), (66, 88)], INK, 2.5)
    _flat_button(p, -36, 84, 1.08, 2)
    for q in ([(-76, -4), (-94, 20), (-82, 42)], [(-58, 0), (-62, 24), (-48, 46)], [(-44, -8), (-20, 14), (-18, 42)]):
        p.stroke(at(p, q), 7.5, INK, press=[(0, 1), (.6, 1), (1, .7)], n=50)
    for q in ([(-46, -52), (-72, -62), (-98, -88), (-64, -96), (-38, -76)], [(-38, -54), (-42, -80), (-26, -98), (-6, -92), (-16, -70)]):
        _form(p, q, WHT, 6.5, (0,))
    _form(p, [(-40, -48), (-27, -30), (-34, -8), (-60, 2), (-86, -8), (-94, -28), (-80, -46), (-58, -52)], COL)
    _ln(p, [(-80, -22), (-74, -34), (-60, -40)], 9.5, WHT)
    p.stroke(at(p, [(-12, -46), (14, -70), (44, -70), (62, -42), (67, 14)]), 9.5, INK, press=[(0, 1), (.6, .9), (1, .7)], n=140)
    _head(p, -20, -46, 21, None)
    _ln(p, [(-22, -56), (-6, -53)], 6.5); p.blot(_pt(p, -13, -48), 5, INK)
    _ln(p, [(-29, -37), (-21, -33), (-13, -36)], 5.5)
    return p


BOOK = {n: (g, 1, 1, False) for n, g in (
    ("atk", atk), ("aspd", aspd), ("crit", crit), ("extra", extra), ("skill", skill), ("proc", proc), ("hunt", hunt), ("wave", wave), ("hp", hp), ("def", def_),
    ("ls", ls), ("move", move), ("chain", chain), ("leech", leech), ("leech_skill", leech_skill))}
