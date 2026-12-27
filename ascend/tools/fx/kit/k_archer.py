"""궁수: his things are the green cap with its feather, the bow, and arrows that go through everybody. What is COL is cloth,
feathers and the heads of his arrows."""
from kitbase import *
from cards_a import _knob as hand
from cards_c import _fit, _sheet
from cards_d import _fig as fig


def scene(fn):
    """A card: drawn on a wide sheet, then laid into the middle of its page, smaller only if it would touch the edge."""
    return flat(lambda f, v: _fit(fn(f, v), room=216.0))


def badge(fn, r=108.0):
    """A button: the same, but what counts is the circle round it."""
    def g(f, v):
        p = fn(f, v)
        y, x = np.nonzero(np.asarray(p.im).max(2)[::SS, ::SS])
        c = np.array([(x.min() + x.max()) / 2, (y.min() + y.max()) / 2])
        for i in range(400):                            # the middle of the smallest circle that holds it
            d = np.hypot(x - c[0], y - c[1])
            j = d.argmax()
            c += (np.array([x[j], y[j]]) - c) / (i + 2)
        k = min(1.0, r / np.hypot(x - c[0], y - c[1]).max())
        w = round(MID / k * SS)
        a, b = (round(q * SS) for q in c)
        q = page(1)
        q.im.paste(p.im.crop((a - w, b - w, a + w, b + w)).resize(q.im.size, Image.LANCZOS))
        return q
    return flat(g)


# --- his things ---------------------------------------------------------------------------------------------------------

def plume(p, x, y, k=1.0, deg=0.0, lw=LW):
    """A feather, its foot at (x, y), standing up and bending over to the left (deg turns it), 76 k px long."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(3, 2), (11, -18), (10, -40), (-2, -60), (-22, -74), (-46, -78), (-34, -68), (-37, -60), (-24, -56), (-25, -46), (-15, -40), (-14, -28), (-7, -20), (-6, 0)]), 8, (0, 5, 7, 9, 11)), WHT, lw)
    p.stroke(T([(-1, 0), (1, -24), (-6, -44), (-26, -65)]), 5.5 * k ** .5, COL, .1, .4, n=40)


def cap(p, x, y, k=1.0, deg=0.0, lw=LW):
    """His cap, the middle of its lower edge at (x, y), about 92 k px wide, its peak to the right, the feather behind it."""
    T = lambda q: at(p, q, x, y, deg, k)
    f = T([(-14, -32)])[0]
    plume(p, f[0] - p.c[0], f[1] - p.c[1], .74 * k, deg - 12, lw=lw * .9)
    p.shape(sm(T([(-32, -4), (-37, -22), (-32, -32), (-22, -30), (-10, -42), (6, -44), (20, -34), (32, -16), (60, 3), (24, 5), (-6, 5)]), 9, (2, 8)), COL, lw)
    p.stroke(T([(-28, -14), (0, -11), (28, -5), (44, -1)]), 5.5 * k ** .5, INK, .2, .3, n=40)
    p.stroke(T([(-10, -32), (2, -36), (12, -30)]), 6 * k ** .5, WHT, .3, .5, n=30)


def vanes(p, x, y, deg=0.0, k=1.0, lw=LW):
    """The feathers of an arrow, its nock at (x, y), it flies to the right (deg turns it)."""
    for s in (-1, 1):
        p.shape(sm(at(p, [(54, -2 * s), (40, -15 * s), (22, -18 * s), (19, -12 * s), (12, -19 * s), (-6, -19 * s), (7, -2 * s)], x, y, deg, k), 7, (0, 2, 3, 4, 5, 6)), COL, lw * .8)


def point(p, x, y, deg=0.0, k=1.0, lw=LW):
    """The head of an arrow, like a leaf, its tip at (x, y), 40 k px long."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(4, 0), (-13, -13), (-38, -20), (-31, 0), (-38, 20), (-13, 13)]), 9, (0, 2, 4)), COL, lw)
    p.stroke(T([(-28, -10), (-18, -7), (-8, -2)]), 6 * k ** .5, WHT, .3, .5, n=30)


def arrow(p, x0, y0, x1, y1, k=1.0, lw=LW, stuck=False):
    """An arrow from its nock (x0, y0) to its point (x1, y1). stuck: its point is inside of somebody."""
    d = math.degrees(math.atan2(y1 - y0, x1 - x0))
    ln(p, [(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2), (x1, y1) if stuck else at(p, [(-20 * k, 0)], x1 - p.c[0], y1 - p.c[1], d)[0]], 8.5 * k, INK, .01, .01)
    vanes(p, x0, y0, d, k, lw)
    if not stuck:
        point(p, x1, y1, d, k, lw)


def bow(p, x, y, k=1.0, deg=0.0, draw=1.0, w=11.0, lw=5.0):
    """The bow, its grip at (x, y), shooting to the right (deg turns it), about 160 k px high; draw = 0..1. Gives back the point of
    the string where the arrow sits (page points)."""
    T = lambda q: at(p, q, x, y, deg, k)
    d = draw
    n = (-22 - 40 * d, 0)
    tips = [(-20 - 22 * d, s * (78 - 12 * d)) for s in (-1, 1)]
    p.stroke(T([tips[0], n]), 5, INK, .01, .01, n=30)
    p.stroke(T([n, tips[1]]), 5, INK, .01, .01, n=30)
    q = T([(-13 - 22 * d, -90 + 14 * d), (-20 - 20 * d, -76 + 12 * d), (-2 - 9 * d, -48 + 3 * d), (6, -20), (4, 0), (6, 20), (-2 - 9 * d, 48 - 3 * d), (-20 - 20 * d, 76 - 12 * d), (-13 - 22 * d, 90 - 14 * d)])
    pr = [(0, .5), (.14, .62), (.32, 1), (.5, .92), (.68, 1), (.86, .62), (1, .5)]
    p.stroke([(a + lw * .25, b + lw * .35) for a, b in q], w * k + 2 * lw, INK, press=[(u, (v * w * k + 2 * lw) / (w * k + 2 * lw)) for u, v in pr], n=120)
    p.stroke(q, w * k, COL, press=pr, n=120)
    p.stroke(T([(5, -15), (4, 0), (5, 15)]), w * k + 2 * lw, INK, .02, .02, n=30)
    e = T([n])[0]
    return e[0] - p.c[0], e[1] - p.c[1]


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_pierce(f, v):
    """꿰뚫는 화살: the bow bent as far as it goes, one great arrow on it."""
    p = _sheet(701)
    n = bow(p, 8, -8, 1.3, -45, 1.0, 15, 6.5)
    arrow(p, *n, 78, -78, 1.24, 8.5)
    return p


def ic_pierce_awake(f, v):
    """Three great arrows at once, one swifter than the other."""
    p = _sheet(702)
    for d, r0, r1, k in ((-58, -74, 62, 1.0), (58, -62, 74, 1.0), (0, -100, 104, 1.34)):
        q = lambda r: ((r + d) * .7071, (d - r) * .7071)
        arrow(p, *q(r0), *q(r1), k, 8.5)
    return p


def ic_sub(f, v):
    """Handed down: one arrow, straight through, and he has not quite understood it yet."""
    p = _sheet(703)
    arrow(p, -94, 40, 100, -20, 1.56, 8.5)
    form(p, [(-46, 82), (-47, 44), (-40, -16), (-22, -62), (-2, -76), (20, -64), (34, -20), (43, 40), (45, 78), (0, 90)], WHT, 8.5)
    eye(p, -16, -28, 14, "wide", .8, .7)
    eye(p, 16, -32, 14, "wide", .7, .8)
    ln(p, [(-14, 26), (-2, 21), (10, 27)], 7.5)
    hit(p, 58, -44, -52, 17)
    hit(p, 40, -66, -66, 14)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def bird(p, x, y, k=1.0):
    """A small round bird, its feet at (x, y), looking to the left."""
    T = lambda q: at(p, q, x, y, 0, k)
    p.shape(sm(T([(-19, -34), (-31, -28), (-19, -24)]), 5, (0, 1, 2)), WHT, 5.5)
    p.shape(sm(T([(-20, -30), (-12, -43), (4, -43), (12, -30), (24, -24), (40, -30), (36, -16), (20, -4), (0, -1), (-16, -8)]), 8, (5,)), COL, 6.5)
    p.poly(sm(T([(-17, -22), (-6, -18), (2, -6), (-6, -3), (-15, -9)]), 7), WHT)
    p.blot(T([(-8, -31)])[0], 4.6 * k, WHT, .1)
    p.stroke(T([(10, -22), (18, -14), (26, -17)]), 5 * k ** .5, INK, .3, .4, n=24)


def calm(f, v):
    """숨 고르기: so still that a bird has sat down on his arrow."""
    p = _sheet(711)
    fig(p, (-46, -26), (-43, 4), (-44, 50), None, None, ((-60, 74), (-92, 92)), ((-8, 56), (-14, 95)), 24, 9.5, "calm")
    n = bow(p, 20, 14, .8, 0, 1.0)
    limb(p, [(-42, 6), (-10, 18), (16, 14)], 9)
    arrow(p, *n, 101, 14, .78, 6.5)
    limb(p, [(-42, 6), (-62, 24), n], 9)
    cap(p, -48, -43, .82, -7)
    bird(p, 58, 7, .84)
    return p


def far(f, v):
    """멀리 맞히기: a mountain in between is no help."""
    p = _sheet(712)
    form(p, [(-26, 97), (-19, 60), (-9, 14), (0, -18), (10, -22), (23, 4), (40, 46), (58, 97)], COL, 8, (0, 7))
    p.shape(sm(at(p, [(-12, 8), (0, -18), (10, -22), (22, 2), (14, 12), (6, 2), (0, 16), (-5, 4)]), 8, (0, 3)), WHT, 5.5)
    ln(p, [(20, 34), (28, 56), (34, 78)], 7, WHT)
    fig(p, (-74, 36), (-73, 54), (-75, 76), ((-90, 60), (-82, 74)), ((-54, 62), (-44, 44)), ((-86, 86), (-92, 97)), ((-66, 86), (-62, 97)), 18, 8, None)
    cap(p, -74, 27, .56, -4, lw=6)
    ln(p, [(-50, -34), (-32, -76), (4, -97), (42, -84), (68, -44), (76, 0)], 8, INK, .01, .01, 90)
    vanes(p, -56, -20, -70, .8, 6.5)
    point(p, 78, 20, 82, .78, 7)
    foe(p, 76, 96, .8, eyes="wide", lw=7, look=(-6, -4))
    return p


def dipped(p, x, y, k, deg, face):
    """A slime on a stick, syrup running down its head; its foot at (x, y)."""
    foe(p, x, y, k, eyes="none", deg=deg, kx=1.12)
    T = lambda q: at(p, q, x, y, deg, k, 1.12)
    o = sm(T([(-32, -38), (-26, -53), (-9, -69), (9, -69), (24, -54), (31, -38), (26, -32), (20, -44), (10, -46), (3, -34), (-5, -46), (-14, -47), (-22, -29), (-28, -31)]), 8)
    p.poly(o, COL)
    p.stroke(o[40:], 5, INK, .1, .1, n=90)
    p.stroke(T([(-14, -52), (-8, -60), (0, -63)]), 6, WHT, .3, .5, n=20)
    for ex in (-13, 15):
        q = T([(ex, -17)])[0]
        eye(p, q[0] - p.c[0], q[1] - p.c[1], 6, face, 1 if ex < 0 else -1)


def thread(f, v):
    """줄줄이 꿰기: three on one stick, dipped in syrup; the higher up, the worse it went."""
    p = _sheet(713)
    c, s = math.cos(math.radians(-57)), math.sin(math.radians(-57))
    q = lambda r: (-64 + c * r, 94 + s * r)
    arrow(p, *q(0), *q(236), .96, 7)
    for r, face in ((42, "dot"), (102, "squint"), (162, "out")):
        dipped(p, *q(r), .61, 33, face)
    return p


def twin(f, v):
    """한 대 더: he has three in his head already, here comes the little one that goes with them."""
    p = _sheet(714)
    arrow(p, -36, -84, 8, 30, .82, 7, True)
    arrow(p, 76, -78, 32, 30, .82, 7, True)
    arrow(p, 20, -102, 20, 30, .82, 7, True)
    foe(p, 20, 94, 1.42, eyes="none", lw=8)
    eye(p, 4, 44, 13, "wide", -.9, 0)
    eye(p, 38, 44, 13, "wide", -.9, 0)
    ln(p, [(8, 76), (20, 71), (32, 77)], 7)
    arrow(p, -104, 24, -34, 44, .64, 6.5)
    return p


def pin(f, v):
    """발목 맞히기: he runs and runs, and his hem stays where it is."""
    p = _sheet(715)
    form(p, [(-98, 95), (-94, 82), (-66, 80), (-28, 74), (0, 46), (14, 4), (30, -30), (54, -42), (76, -28), (86, 6), (90, 48), (100, 84), (96, 96), (20, 95), (-40, 92)], WHT, 8)
    ln(p, [(-50, 84), (-26, 82), (-6, 70)], 6)
    ln(p, [(-34, 90), (-10, 88), (8, 78)], 5.5)
    eye(p, 46, -4, 9, "squint", 1)
    eye(p, 74, -2, 9, "squint", -1)
    form(p, [(50, 18), (62, 14), (74, 19), (70, 30), (56, 30)], INK, 2)
    arrow(p, -84, -74, -54, 82, 1.36, 8, True)
    hit(p, -80, 70, 205, 15, 7)
    hit(p, -36, 66, -32, 14, 7)
    sweat(p, 18, -50, 215, 11)
    sweat(p, -4, -14, 200, 9)
    return p


def push(f, v):
    """밀어내는 화살: this one has a glove on."""
    p = _sheet(716)
    form(p, [(-94, 92), (-97, 62), (-98, 24), (-88, -16), (-62, -38), (-34, -36), (-18, -20), (-24, 2), (-26, 18), (-8, 34), (-2, 60), (6, 90), (-44, 97)], WHT, 8)
    eye(p, -72, -10, 12, "wide", .7, .4)
    eye(p, -44, -14, 13, "wide", .7, .5)
    ln(p, [(-64, 36), (-56, 30), (-46, 34)], 7)
    arrow(p, 102, -60, 30, -14, 1.1, 8, True)
    glove(p, 8, -2, .92, -122)
    for q, w in (([(20, 84), (56, 82), (98, 86)], 11), ([(24, 98), (50, 96), (80, 98)], 8)):
        p.stroke(at(p, q), w, INK, .3, .7, n=40)
    return p


def turtle(p, x, y, k=1.0):
    """A turtle on its way to the right, its feet at y, 150 k px long."""
    T = lambda q: at(p, q, x, y, 0, k)
    p.shape(sm(T([(44, -26), (62, -36), (66, -54), (84, -62), (100, -50), (98, -34), (82, -26), (74, -12), (48, -8)]), 8), WHT, LW)
    p.blot(T([(86, -47)])[0], 4.8, INK, .1)
    ln(p, [(u - p.c[0], v - p.c[1]) for u, v in T([(88, -35), (94, -36), (98, -40)])], 5)
    for a, b in ((-46, -8), (30, 8)):
        p.shape(sm(T([(a - 12, -16), (a + b - 14, -1), (a + b + 8, 0), (a + 12, -16)]), 7, (0, 3)), WHT, LW)
    p.shape(sm(T([(-62, -18), (-80, -10), (-62, -8)]), 6, (1,)), WHT, LW)
    p.shape(sm(T([(-66, -12), (-60, -40), (-36, -64), (0, -72), (34, -64), (56, -40), (62, -12), (0, -6)]), 9, (0, 6)), COL, LW)
    p.stroke(T([(-64, -20), (0, -14), (60, -20)]), 7, WHT, .1, .1, n=40)
    for q in ([(-22, -64), (-30, -44), (-22, -22)], [(20, -64), (26, -44), (20, -22)], [(-28, -44), (0, -40), (26, -44)]):
        p.stroke(T(q), 6, WHT, .2, .2, n=30)


def walk(f, v):
    """걸으며 쏘기: he stands perfectly still. What walks is the turtle."""
    p = _sheet(717)
    turtle(p, -12, 98, .96)
    fig(p, (-32, -42), (-30, -20), (-28, 8), None, None, ((-40, 18), (-42, 33)), ((-12, 16), (-10, 31)), 20, 9, "calm")
    n = bow(p, 32, -14, .66, 0, 1.0)
    limb(p, [(-29, -18), (0, -10), (28, -14)], 8.6)
    arrow(p, *n, 92, -14, .7, 6.5)
    limb(p, [(-29, -18), (-46, -4), n], 8.6)
    cap(p, -34, -56, .68, -7)
    return p


def apple(p, x, y, r=20.0, deg=0.0):
    """An apple with its stalk, r = half its width."""
    T = lambda q: at(p, q, x, y, deg, r / 20)
    p.stroke(T([(1, -13), (3, -24), (9, -30)]), 6, INK, .05, .1, n=20)
    p.shape(sm(T([(0, -14), (12, -18), (21, -8), (19, 8), (9, 19), (0, 16), (-9, 19), (-19, 8), (-21, -8), (-12, -18)]), 8), COL, 6.5)
    p.stroke(T([(-12, 2), (-12, -6), (-6, -11)]), 6, WHT, .3, .5, n=20)


def row(f, v):
    """한 줄에 셋: three apples on three heads (the short one needs two), and one arrow for all of them."""
    p = _sheet(718)
    arrow(p, -107, -14, 107, -34, .78, 7)
    foe(p, -51, 90, 1.16, eyes="wide", kx=.82, look=(-8, 0))
    foe(p, 58, 90, 1.34, eyes="wide", kx=.7, look=(-8, 0))
    foe(p, 4, 91, .92, eyes="shut", kx=1.02, look=(-14, 2))
    for x, y in ((-49, -10), (5, 16), (4, -21), (56, -20)):
        apple(p, x, y, 18, (x + y) % 17 - 8)
    return p


def still(f, v):
    """자리 잡기: he has put down roots, and now his hands are free."""
    p = _sheet(719)
    for q, c in (([(-34, -10), (6, -44), (52, -62)], (66, -66)), ([(-34, -8), (12, 22), (56, 24)], (72, 25))):
        limb(p, q, 9)
        hand(p, *c, .56, math.degrees(math.atan2(q[2][1] - q[1][1], q[2][0] - q[1][0])))
    limb(p, [(-36, -8), (-74, 2), (-58, 28)], 9.5)
    fig(p, (-36, -46), (-37, -14), (-38, 46), None, None, ((-38, 48), (-38, 50)), ((-38, 48), (-38, 50)), 26, 10, "angry")
    limb(p, [(-35, -10), (10, -14), (62, -20)], 9.5)
    hand(p, 82, -22, .68, -4)
    for a, l in ((-128, 1.0), (-52, .86)):              # a sprout on his head
        p.shape(sm(at(p, [(0, 0), (12, -11), (30, -9), (42, 2), (26, 10), (10, 8)], -35, -74, a + 20 * (a > -90), l), 8, (0, 3)), COL, 6)
    p.shape(sm(at(p, [(-76, 52), (-38, 44), (0, 51), (-38, 60)]), 8), INK, 5)
    p.shape(sm(at(p, [(-80, 58), (4, 58), (-6, 94), (-14, 97), (-64, 97), (-71, 94)]), 7, (0, 1)), COL, 8)
    p.shape(sm(at(p, [(-88, 48), (-38, 58), (12, 48), (10, 64), (-38, 73), (-86, 64)]), 7, (0, 2, 3, 5)), COL, 8)
    ln(p, [(-68, 80), (-66, 90)], 8, WHT)
    return p


def shot(f, v):
    """화살 한 대: every fourth time there is an arrow in the punch."""
    p = _sheet(720)
    arrow(p, -16, 15, 101, -40, 1.3, 8.5)
    fist(p, -45, 30, .92, -25)
    for x, y, d, l in ((-30, -26, -98, 26), (-8, -30, -66, 18), (4, 48, 62, 24), (-16, 64, 92, 18)):
        hit(p, x, y, d, l, 10)
    return p


def pierce(f, v):
    """꿰뚫는 화살: they stood in a line, and out it comes on this side."""
    p = _sheet(721)
    vanes(p, 103, -72, 143, .56, 6)
    foe(p, 76, -34, .6, eyes="out", lw=6.5)
    foe(p, 40, 12, .92, eyes="out")
    foe(p, -4, 66, 1.32, eyes="none", lw=8)
    eye(p, -8, 2, 12, "wide", -.7, .8)
    eye(p, 24, 0, 12, "wide", -.8, .8)
    p.blot(pt(p, -9, 26), 17, INK, .06, .8, -.6)
    p.shape(at(p, [(-8, 19), (-3, 27), (-52, 68), (-66, 50)]), WHT, 6)
    point(p, -98, 90, 143, 1.9, 8.5)
    return p


TINT = (10, 125, 60)
BOOK = {
    "ic_archer_pierce": badge(ic_pierce),
    "ic_archer_pierce_awake": badge(ic_pierce_awake),
    "ic_sub_pierce": badge(ic_sub),
    "t_calm": scene(calm),
    "t_far": scene(far),
    "t_thread": scene(thread),
    "t_twin": scene(twin),
    "t_pin": scene(pin),
    "t_push": scene(push),
    "t_walk": scene(walk),
    "t_row": scene(row),
    "l_still": scene(still),
    "l_shot": scene(shot),
    "l_pierce": scene(pierce),
}
