"""낚시꾼: his things are a soft hat, a rod with its float and hook, a net, and fish that are much too big."""
from kitbase import *
from cards_b import _within as within
from toys_cards import union


# --- his things ---------------------------------------------------------------------------------------------------------

def cap(p, x, y, k=1.0, deg=0.0, lw=LW):
    """His soft hat, the middle of its brim at (x, y), about 88 k px wide: a high crown with a band, a brim that hangs."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-24, 0), (-19, -28), (-13, -38), (2, -40), (17, -37), (22, -26), (26, 0)]), 10), WHT, lw)
    p.poly(sm(T([(-24, 0), (-21, -17), (0, -13), (23, -16), (26, 0), (0, 4)]), 8, (0, 1, 3, 4)), COL)
    p.stroke(T([(-21, -17), (0, -13), (23, -16)]), 5, INK, .2, .2, n=40)
    p.shape(sm(T([(-24, -5), (0, -1), (26, -5), (36, 4), (46, 17), (30, 15), (2, 8), (-28, 14), (-44, 18), (-35, 5)]), 10, (4, 8)), COL, lw)


def fisher(p, x, y, k=1.0, pose=None, face=None, deg=0.0, tilt=0.0, lw=LW):
    """Himself, his feet at (x, y), the hat on (tilt = how it sits)."""
    man(p, x, y, k, pose, face, lw, deg=deg)
    h = (pose or {}).get("head", (0, -100))
    q = at(p, [(h[0], h[1] - 17)], x, y, deg, k)[0]
    cap(p, q[0] - p.c[0], q[1] - p.c[1], .92 * k, deg + tilt, lw)


def rod(p, pts, w=11.0, grip=.24):
    """The rod along the way from its butt to its tip: thick at the grip, thin as a hair at the tip."""
    c = curve(at(p, pts), 91)
    p.stroke(c[::9], w, INK, press=[(0, .9), (.3, .8), (1, .36)], n=90)
    n = int(90 * grip)
    p.stroke(c[1:n:4], w * 1.05, COL, press=[(0, 1), (1, .9)], line=INK, lw=4.5, n=40)
    q, d = c[n + 5], c[n + 8] - c[n + 5]
    d = d / np.hypot(*d) * w * 1.25
    q = (q[0] - d[1], q[1] + d[0])
    p.blot(q, w * 1.05, INK, .05)
    p.blot(q, w * .5, WHT, .05)


def line(p, pts, w=4.6):
    """The line."""
    p.stroke(at(p, pts), w, INK, press=[(0, 1), (1, 1)], rough=.03, n=70)


def bob(p, x, y, r=14.0, deg=0.0, lw=6.5):
    """The float: a ball, its lower half coloured."""
    T = lambda q: at(p, q, x, y, deg, r)
    p.stroke(T([(0, -1.7), (0, 1.7)]), lw * .9, INK, press=[(0, 1), (1, 1)], n=20)
    o = [(math.cos(t), math.sin(t)) for t in np.linspace(0, TAU, 26, endpoint=False)]
    p.shape(T(o), WHT, lw)
    p.poly(T([(math.cos(t), math.sin(t)) for t in np.linspace(0, math.pi, 16)] + [(0, .12)]), COL)
    p.stroke(T([(-1, 0), (0, .14), (1, 0)]), lw * .7, INK, .1, .1, n=20)


def hook(p, x, y, k=1.0, deg=0.0, fill=WHT, w=10.0, lw=6.5):
    """The hook, its eye at (x, y), hanging down about 74 k px, its point up on the left with a barb."""
    T = lambda q: at(p, q, x, y, deg, k)
    way = T([(0, 6), (1, 26), (0, 48), (-9, 66), (-26, 68), (-38, 56), (-41, 36)])
    barb = T([(-42, 24), (-46, 44), (-33, 47), (-24, 49)])
    p.poly_ink(barb, fill, lw * .8)
    p.stroke(way, w * k, fill, press=[(0, .9), (.6, 1.15), (.9, 1), (1, .55)], line=INK, lw=lw, n=80)
    p.poly(barb, fill)
    e = T([(0, 0)])[0]
    p.blot((e[0] + 1.5, e[1] + 2), 9 * k + lw * .8, INK, .04)
    p.blot(e, 9 * k, fill, .04)
    p.blot(e, 4.2 * k, INK, .06)


def bent(pts, b):
    """Points of a thing that lies along x, bent round: b = how far its ends go down (y) at x = +-80."""
    return [(x * (1 - abs(b) * .0016 * abs(x) / 80), y + b * (x / 80) ** 2) for x, y in pts]


def fish(p, x, y, k=1.0, deg=0.0, side=1, bend=0.0, mouth=0.0, eyes="wide", lw=LW, look=(.2, .2)):
    """The big fish, its middle at (x, y), about 165 k px long, looking to `side` (1 = right, its back up): coloured back,
    white belly, thick lips. mouth = 0..1 how wide it is open."""
    m = 34 * mouth
    T = lambda q: at(p, [(a * side, b) for a, b in bent(q, bend)], x, y, deg, k)
    # fins behind the body
    p.shape(sm(T([(-30, -24), (-26, -48), (-6, -54), (22, -50), (34, -30), (4, -28)]), 9, (1, 0)), COL, lw)
    p.stroke(T([(-12, -34), (-10, -46)]), 5 * k ** .5, INK, .3, .5, n=20)
    p.stroke(T([(8, -34), (12, -46)]), 5 * k ** .5, INK, .3, .5, n=20)
    p.shape(sm(T([(-46, 0), (-66, -20), (-92, -36), (-84, -12), (-76, 0), (-86, 12), (-94, 36), (-68, 22)]), 9, (2, 6)), COL, lw)
    for s in (-1, 1):
        p.stroke(T([(-60, s * 7), (-80, s * 20)]), 5 * k ** .5, INK, .3, .5, n=20)
    if mouth:                                           # its throat
        p.shape(sm(T([(64, -8 - m * .5), (72, 4), (64, 14 + m * .7), (46, 14), (44, -4)]), 8), INK, lw * .5)
    body = sm(T([(76, -4 - m * .6), (66, -20 - m * .5), (44, -34), (8, -38), (-26, -28), (-56, -7), (-57, 8), (-28, 26), (6, 36), (40, 34),
                 (62, 24 + m * .6), (74, 12 + m * .8), (66, 7 + m * .5), (52, 3), (66, -1 - m * .35)]), 10)
    p.shape(body, WHT, lw)
    back = T([(100, -80), (84, 0), (60, 2), (40, 6), (10, 12), (-20, 10), (-46, 4), (-70, 0), (-90, -80)])
    within(p, body, lambda: p.poly(curve(back[1:-1], 60).tolist() + [back[-1], back[0]], COL))
    # lips, gill, side fin, scales, eye
    p.stroke(T([(75, 11 + m * .8), (66, 7 + m * .5), (52, 3), (66, -1 - m * .35), (77, -5 - m * .6)]), 6 * k ** .5, INK, .2, .2, n=40)
    p.stroke(T([(26, -25), (17, -6), (22, 15), (30, 24)]), 6.5 * k ** .5, INK, .3, .4, n=40)
    p.shape(sm(T([(10, 6), (-8, 6), (-28, 18), (-20, 25), (-4, 22), (8, 16)]), 8, (2,)), WHT, lw * .8)
    for a, b in ((-2, -20), (-20, -12), (-36, -4)):
        p.stroke(T([(a + 3, b - 7), (a - 5, b), (a + 2, b + 7)]), 5 * k ** .5, WHT, .3, .4, n=20)
    q = [c - d for c, d in zip(T([(44, -13)])[0], p.c)]
    eye(p, q[0], q[1], 11 * k, "wide", look[0], look[1])
    if eyes == "angry":
        p.stroke(T([(28, -30), (44, -25), (60, -17)]), 9 * k ** .5, INK, .2, .2, n=30)


def mesh(p, M, n, m, body, w=7.5, col=COL, a=0.0):
    """The cords of a net over the patch M(u, v), u and v = 0..1, inside the outline `body`: n of them each way across u,
    crossing m times along v; a = how far the meshes are shifted."""
    def draw():
        for i in range(-m, n + m + 1):
            for s in (-1, 1):
                us = [(i / n + s * t * m / n + a, t) for t in np.linspace(0, 1, 22)]
                q = [M(u, t) for u, t in us if -.06 <= u <= 1.06]
                if len(q) > 2:
                    p.stroke(at(p, q), w, col, press=[(0, 1), (1, 1)], rough=.06, n=60)
    within(p, body, draw)


def cast(p, x, y, L, W, deg=0.0, n=4, m=3, w=9.0, lw=LW, dark=False, sag=.28, beads=5):
    """The net in the air, open like a bell: its knot at (x, y), L px long along deg (0 = down), 2 W px wide at its rim, the
    leads along the rim. dark: the ground is the colour and the cords are ink (a second net behind the first)."""
    R = lambda q: [(a - p.c[0], b - p.c[1]) for a, b in at(p, q, x, y, deg)]
    hw = lambda v: W * (.07 + .93 * v ** .85)
    M0 = lambda u, v: ((2 * u - 1) * hw(v), L * v * (1 - sag * (2 * u - 1) ** 2))
    rim = []
    for i in range(beads):                              # it hangs in bows from lead to lead
        rim += [M0((i + t) / beads, 1 - .11 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 7, endpoint=False)]
    o = at(p, R([M0(0, v) for v in np.linspace(0, .97, 12)] + rim + [M0(1, v) for v in np.linspace(1, 0, 12)]))
    p.shape(o, COL if dark else WHT, lw)
    mesh(p, lambda u, v: R([M0(u, v)])[0], n, m, o, w * (.75 if dark else 1), INK if dark else COL)
    for i in range(beads + 1):
        q = pt(p, *R([M0(i / beads, 1.03)])[0])
        p.blot(q, lw * 1.25, INK, .1)
    p.stroke(at(p, R([(-W * .1, 3), (0, 0), (W * .1, 3)])), lw * 2, INK, .1, .1, n=20)


def caught(p, o, n=4, m=4, w=8.0, lw=LW, a=0.0, inner=None):
    """Something soft in the net, pulled tight: its outline o (page points, held in the page) with the cords over it, which
    bulge with the body. inner() draws what is in it."""
    q = form(p, o, WHT, lw)
    if inner:
        within(p, q, inner)
    x0, y0 = q.min(0) - p.c
    x1, y1 = q.max(0) - p.c
    cx, hw = (x0 + x1) / 2, (x1 - x0) / 2
    mesh(p, lambda u, v: (cx + hw * math.sin((u - .5) * math.pi * .94) * 1.04, y0 + (y1 - y0) * (v + .05 * math.cos((u - .5) * math.pi))), n, m, q, w, a=a)
    q = q - p.c
    p.stroke(at(p, np.vstack([q, q[:2]])), lw * .9, INK, press=[(0, 1), (1, 1)], rough=.03, n=240)


def rope(p, *ways, w=12.0, lw=4.5):
    """The rope of the net."""
    for q in ways:
        p.stroke(at(p, q), w, COL, press=[(0, 1), (1, 1)], line=INK, lw=lw, n=60)


def flex(p, x, y, side=1, k=1.0, lw=LW):
    """An arm of the big fish, bent to show what is in it; its shoulder at (x, y)."""
    T = lambda *q: [(x + a * side * k, y + b * k) for a, b in q]
    union(p, [(T((0, 0), (22, 3), (44, 2)), 30 * k, [(0, .7), (.5, 1.1), (1, .85)]), (T((44, 2), (49, -20), (42, -42)), 25 * k, [(0, 1), (.4, 1.05), (1, .75)]),
              (T((41, -50), (36, -52)), 31 * k, [(0, 1), (1, 1)]), (T((16, -6), (26, -9)), 28 * k, [(0, .8), (1, 1)])], COL, lw)
    ln(p, T((14, -14), (24, -19), (33, -12)), 5.5)
    ln(p, T((26, -50), (34, -45), (42, -46)), 5.5)
    ln(p, T((16, 9), (26, 11)), 5)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_net(f, v):
    """그물 던지기: the net flies open out of his fist."""
    p = page(601)
    cast(p, -44, -46, 131, 85, -45, 4, 3, 10.5, 8.5)
    fist(p, -46, -48, .58, 45, lw=8, sleeve=COL)
    return p


def ic_net_awake(f, v):
    """Two nets at once, to both sides."""
    p = page(602)
    cast(p, 7, -40, 98, 58, 44, 3, 3, 9, 8, True, .2)
    cast(p, -7, -36, 103, 61, -40, 4, 3, 10, 8, False, .2)
    fist(p, 0, -48, .62, 88, lw=8, sleeve=COL)
    return p


def ic_sub(f, v):
    """Handed down: a slime is in it already."""
    p = page(603)
    p.stroke(at(p, [(0, -100), (2, -84), (0, -62)]), 12, INK, press=[(0, 1), (1, 1)], n=30)
    caught(p, [(-14, -62), (14, -62), (40, -46), (74, -6), (81, 34), (60, 72), (24, 86), (-24, 86), (-60, 72), (-81, 34), (-74, -6), (-40, -46)], 4, 4, 9.5, 8.5)
    p.shape(sm(at(p, [(-20, -70), (0, -74), (20, -70), (22, -54), (0, -50), (-22, -54)]), 8), COL, 7.5)
    eye(p, -26, 12, 19, "wide", .2, -.7)
    eye(p, 28, 10, 19, "wide", -.2, -.7)
    form(p, [(-12, 47), (0, 42), (13, 47), (0, 55)], INK, 3)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def often(f, v):
    """자주 무는 물고기: one hook, and all of them want it at once."""
    p = page(611)
    fish(p, 50, -44, .5, -12, -1, 16, 1, look=(-.6, .2))
    fish(p, -54, 6, .62, -30, 1, 18, 1, look=(.6, -.2))
    fish(p, 28, 32, .77, 44, -1, -8, 1, look=(-.6, -.2))
    line(p, [(-8, -108), (-4, -84), (-6, -62)])
    bob(p, -5, -84, 11, lw=6)
    hook(p, -4, -62, .62)
    return p


def hold(f, v):
    """안 풀리는 그물: tied up in it like a ham, and the knot is pulled tighter still."""
    p = page(612)
    o = [(-20, 2), (0, -6), (20, 2), (52, 0), (70, 14), (74, 28), (92, 36), (99, 58), (94, 82), (64, 96), (0, 97), (-62, 96), (-93, 84), (-99, 58), (-92, 36), (-74, 28), (-70, 14), (-52, 0)]
    def cords():                                        # it cuts in at the waist, and all of it bulges between
        rope(p, [(-88, 22), (0, 36), (88, 22)], w=11)
    caught(p, o, 5, 3, 7.5, a=.1)
    within(p, at(p, o), cords)
    eye(p, -27, 60, 16, "wide", .6, -.7)
    eye(p, 27, 60, 16, "wide", -.6, -.7)
    form(p, [(-11, 84), (0, 79), (12, 84), (0, 90)], INK, 3)
    rope(p, [(8, 0), (34, -30), (60, -52)], [(-8, 0), (-34, -28), (-60, -48)])
    p.shape(sm(at(p, [(-20, -10), (0, -20), (20, -12), (22, 8), (0, 17), (-22, 8)]), 8), COL, LW)
    ln(p, [(-9, 8), (-4, -3), (-8, -11)], 5)
    ln(p, [(7, 9), (11, -2), (6, -12)], 5)
    fist(p, 62, -55, .7, 140, sleeve=WHT, mirror=True)
    fist(p, -63, -52, .7, 40, sleeve=WHT)
    hit(p, 2, -40, -90, 20)
    hit(p, -20, -38, -112, 14, 7)
    hit(p, 24, -40, -68, 14, 7)
    return p


def sharp(f, v):
    """뾰족한 바늘: it only wanted to sit down."""
    p = page(613)
    hook(p, 58, -56, 1.95, 4, COL, 13, 7.5)
    form(p, [(-66, -20), (-74, -46), (-62, -80), (-36, -98), (-10, -90), (6, -62), (14, -30), (6, -14), (-10, -22), (-24, -30), (-40, -24), (-54, -12)])
    eye(p, -38, -70, 9.5, "wide", 0, -.6)
    eye(p, -12, -68, 9.5, "wide", 0, -.6)
    form(p, [(-34, -46), (-26, -54), (-16, -46), (-25, -37)], INK, 3)
    hit(p, -62, 8, 140, 20)
    hit(p, -46, 18, 110, 18)
    hit(p, -76, -80, 205, 14, 7)
    hit(p, 12, -90, -45, 14, 7)
    return p


def second(f, v):
    """바늘 두 개: two on one line, and their heads knock together."""
    p = page(614)
    line(p, [(0, -108), (0, -24)], 5.5)
    line(p, [(0, -28), (-24, -24), (-46, -36)], 5.5)
    line(p, [(0, -28), (24, -24), (50, -36)], 5.5)
    form(p, [(-46, -2), (-34, 10), (-14, 28), (-4, 50), (-8, 72), (-24, 90), (-52, 97), (-82, 92), (-96, 74), (-90, 48), (-72, 24), (-58, 8)])
    form(p, [(50, -4), (62, 8), (78, 26), (92, 48), (97, 74), (84, 91), (52, 97), (22, 90), (4, 70), (0, 46), (14, 28), (36, 12)])
    hook(p, -44, -46, .8, 0, COL, 14, 6)
    hook(p, 52, -46, .8, 0, COL, 14, 6)
    eye(p, -48, 56, 10, "squint", 1)
    eye(p, -22, 58, 10, "squint", -1)
    eye(p, 28, 58, 12, "wide", -.6, 0)
    eye(p, 58, 56, 13, "wide", -.6, 0)
    bob(p, 0, -68, 27, 0, LW)
    return p


def inside(f, v):
    """그물 속 때리기: a sack to box with."""
    p = page(615)
    p.stroke(at(p, [(8, -108), (18, -84), (26, -62)]), 9, INK, press=[(0, 1), (1, 1)], n=30)
    caught(p, [(18, -62), (38, -66), (62, -50), (86, -12), (96, 30), (84, 64), (56, 78), (24, 70), (4, 48), (12, 22), (6, -2), (4, -36)], 3, 4, 8.5)
    p.shape(sm(at(p, [(10, -62), (28, -72), (46, -68), (48, -54), (30, -50), (14, -48)]), 8), COL, 6.5)
    eye(p, 38, -12, 13, "wide", -.8, .3)
    eye(p, 68, -6, 14, "wide", -.8, .3)
    fisher(p, -60, 96, 1.1, {"head": (4, -96), "neck": (2, -74), "hip": (-10, -40), "el1": (24, -76), "ha1": (56, -64), "el2": (-20, -62), "ha2": (-4, -48),
                             "kn1": (16, -22), "ft1": (20, 0), "kn2": (-26, -20), "ft2": (-38, 0)}, "angry")
    fist(p, 0, 24, .52, 6, sleeve=WHT)
    return p


def many(f, v):
    """한 번에 많이: a catch bigger than he is."""
    p = page(616)
    o = [(-10, -46), (-24, -54), (-46, -66), (-72, -58), (-92, -30), (-99, 14), (-97, 58), (-84, 88), (-50, 96), (-14, 95), (6, 84), (14, 54), (8, 16), (-1, -10), (4, -36)]
    def catch():
        foe(p, -44, 30, 1.3, eyes="none", deg=-6)
        foe(p, -76, 106, 1.25, eyes="none", deg=4)
        foe(p, -8, 106, 1.2, eyes="none", deg=-6)
    caught(p, o, 3, 4, 7.0, inner=catch)
    for x, y, r, dx, dy in ((-60, -16, 12, .8, -.2), (-32, -20, 12, .8, -.2), (-82, 56, 10, -.7, .5), (-60, 58, 10, -.7, .5), (-20, 56, 11, .7, -.6), (5, 54, 11, .7, -.6)):
        eye(p, x, y, r, "wide", dx, dy)
    rope(p, [(-4, -44), (14, -24), (32, 8), (46, 38), (44, 60)], w=11)
    P = {"head": (24, -84), "neck": (12, -62), "hip": (-14, -36), "el1": (30, -40), "ha1": (4, -46), "el2": (30, -40), "ha2": (4, -46), "kn1": (20, -26), "ft1": (16, 0), "kn2": (-20, -16), "ft2": (-40, 0)}
    fisher(p, 46, 96, .92, P, "tired", tilt=8)
    return p


def hide(f, v):
    """그물 치고 버티기: his net is a tent; what jumps at it comes off again."""
    p = page(617)
    cast(p, 8, -94, 184, 90, 0, 5, 4, 7.5, LW, False, .05, 5)
    p.shape(sm(at(p, [(8, -46), (24, -14), (46, 30), (56, 84), (8, 90), (-40, 84), (-30, 30), (-8, -14)]), 9, (0, 3, 5)), WHT, LW)
    fisher(p, 8, 86, .8, {"el1": (24, -62), "ha1": (5, -45), "el2": (-24, -62), "ha2": (-5, -45)}, "calm")
    foe(p, -64, -16, .78, eyes="out", deg=-34)
    hit(p, -28, -66, -80, 18)
    hit(p, -50, -80, -100, 14)
    hit(p, -84, 6, 120, 16)
    return p


def flop(f, v):
    """힘센 물고기: it stands on its tail and on what was in its way."""
    p = page(618)
    flex(p, -22, -4, -1, 1.0)
    fish(p, -2, -2, .98, -78, 1, 16, 0, "angry", look=(.4, .1))
    flex(p, 28, 12, 1, .98)
    form(p, [(-84, 88), (-76, 74), (-40, 66), (0, 70), (40, 66), (78, 74), (86, 88), (60, 97), (0, 97), (-60, 97)])
    eye(p, -52, 82, 7, "out")
    eye(p, -28, 82, 7, "out")
    return p


def l_fish(f, v):
    """큰 물고기: it comes from above, the mouth first."""
    p = page(619)
    form(p, [(-52, 95), (-50, 74), (-36, 54), (-8, 42), (24, 44), (46, 60), (56, 80), (56, 95), (0, 97)])
    fish(p, -2, -17, .94, 84, 1, -10, 1, look=(.5, .4))
    eye(p, -22, 76, 10, "wide", .3, -1)
    eye(p, 6, 77, 10, "wide", -.3, -1)
    for x, y, a, l in ((-66, 52, 215, 22), (-74, 74, 190, 18), (68, 54, -35, 22), (76, 76, -10, 18)):
        hit(p, x, y, a, l)
    return p


def l_hook(f, v):
    """바늘 던지기: it stood far away. It did."""
    p = page(620)
    for a, b, w in (((66, 22), (106, 52), 24), ((46, 58), (86, 92), 20), ((82, -14), (108, 6), 18)):
        m = ((a[0] + b[0]) / 2 + 2, (a[1] + b[1]) / 2 - 4)
        p.stroke(at(p, [a, m, b]), w, COL, press=[(0, .5), (.25, 1), (1, .05)], line=INK, lw=5, n=60)
    form(p, [(-26, -44), (0, -44), (30, -46), (56, -36), (70, -12), (66, 12), (46, 40), (24, 54), (12, 40), (0, 14), (-14, -16)])
    eye(p, 8, -18, 12, "wide", -.9, -.6)
    eye(p, 32, -8, 13, "wide", -.9, -.6)
    form(p, [(12, 14), (22, 10), (30, 18), (22, 26)], INK, 3)
    rod(p, [(-70, 100), (-72, 40), (-74, -20), (-64, -78), (-40, -96)], 12, .34)
    line(p, [(-40, -96), (-35, -80), (-30, -62)], 5)
    hook(p, -30, -62, .5, -20, COL, 14, 5.5)
    fist(p, -72, 66, .56, 0)
    return p


def l_net(f, v):
    """그물 던지기: they look up."""
    p = page(621)
    foe(p, -58, 93, .86, eyes="none", deg=-4)
    foe(p, 62, 94, .86, eyes="none", deg=5)
    foe(p, 0, 96, 1.0, eyes="none")
    cast(p, -16, -97, 124, 86, -12, 4, 3, 9, LW, False, .22, 5)
    for x, y in ((-62, 74), (-42, 73), (-8, 70), (16, 70), (56, 76), (76, 77)):
        eye(p, x, y, 8.5, "wide", 0, -.9)
    return p


TINT = (124, 111, 58)
BOOK = {
    "ic_fisher_net": flat(ic_net),
    "ic_fisher_net_awake": flat(ic_net_awake),
    "ic_sub_net": flat(ic_sub),
    "t_often": flat(often),
    "t_hold": flat(hold),
    "t_sharp": flat(sharp),
    "t_second": flat(second),
    "t_inside": flat(inside),
    "t_many": flat(many),
    "t_hide": flat(hide),
    "t_flop": flat(flop),
    "l_fish": flat(l_fish),
    "l_hook": flat(l_hook),
    "l_net": flat(l_net),
}
