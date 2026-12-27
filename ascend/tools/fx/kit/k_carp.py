"""목수: his things are a hard hat, a claw hammer, nails, planks, and a nail launcher he has knocked together himself."""
from kitbase import *
from cards_b import _within as within


# --- his things ---------------------------------------------------------------------------------------------------------

def helmet(p, x, y, k=1.0, deg=0.0, lw=LW):
    """His hard hat, the middle of its brim at (x, y), about 84 k px wide: a dome with a crest over it, the brim longer in front."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-32, 4), (-32, -14), (-22, -32), (0, -40), (21, -32), (32, -14), (33, 4)]), 10, (0, 6)), COL, lw)
    p.shape(sm(T([(-24, -25), (-15, -43), (2, -50), (19, -43), (28, -24), (16, -31), (2, -34), (-12, -32)]), 9, (0, 4)), COL, lw * .9)
    if k > .7:
        p.stroke(T([(-23, -5), (-22, -14), (-17, -22)]), 7 * k ** .5, WHT, .3, .5, n=26)
    p.shape(sm(T([(-37, -4), (-10, 0), (20, -1), (44, 2), (55, 9), (44, 13), (10, 11), (-34, 10), (-41, 4)]), 9), COL, lw)


def hammer(p, x, y, deg=0.0, k=1.0, ln_=70.0, fill=COL, lw=LW, side=1):
    """His claw hammer: held at (x, y), the handle ln_ k px along deg, the face of the head on its `side` (1 = clockwise)."""
    T = lambda q: at(p, [(a, b * side) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-22, -7), (-26, 0), (-22, 7), (0, 6), (ln_ - 6, 5), (ln_ - 6, -5), (0, -6)]), 8, (3, 4)), WHT, lw)
    h = ln_
    p.shape(sm(T([(h - 12, -14), (h - 12, -30), (h - 20, -46), (h - 36, -58), (h - 14, -58), (h + 6, -46), (h + 14, -28), (h + 14, -8), (h + 12, 14), (h + 19, 22), (h + 19, 42), (h - 17, 42), (h - 17, 22), (h - 11, 14)]), 9,
                 (3, 9, 10, 11, 12)), fill, lw)
    p.stroke(T([(h - 8, 27), (h + 4, 28), (h + 11, 27)]), 5.5 * k ** .5, WHT if fill is not WHT else INK, .3, .4, n=20)
    p.stroke(T([(h + 5, -4), (h + 5, -24), (h - 3, -40)]), 6.5 * k ** .5, WHT if fill is not WHT else INK, .3, .5, n=30)


def nail(p, x, y, deg=0.0, k=1.0, ln_=70.0, fill=COL, lw=LW, d=1.0):
    """A nail, its point at (x, y), flying along deg; ln_ k px long, its shaft 14 d k px thick, a flat head, two notches under it."""
    T = lambda q: at(p, [(a, b * d) for a, b in q], x, y, deg, k)
    p.poly_ink(T([(0, 0), (-13 * d, 7), (-ln_ + 3, 7), (-ln_ + 3, -7), (-13 * d, -7)]), fill, lw)
    p.shape(sm(T([(-ln_ - 5, 0), (-ln_ - 4, -14), (-ln_, -17), (-ln_ + 5, -14), (-ln_ + 6, 0), (-ln_ + 5, 14), (-ln_, 17), (-ln_ - 4, 14)]), 8), fill, lw)
    if ln_ > 45:
        for a in (16, 24):
            p.stroke(T([(-ln_ + a, -1), (-ln_ + a - 1, 8)]), 4.6, INK, .1, .3, n=14)
    if ln_ > 60 and fill is not WHT:
        p.stroke(T([(-ln_ + 32, -2.5), (-ln_ * .45, -2.8), (-15 * d, -2)]), 5 * (k * d) ** .5, WHT, .2, .5, n=30)


def plank(p, x, y, deg=0.0, l=60.0, w=17.0, fill=WHT, lw=LW, torn=False, dot=True):
    """A plank, its middle at (x, y); torn: broken off at its right end."""
    T = lambda q: at(p, q, x, y, deg)
    a, b = l / 2, w / 2
    end = [(a - 9, -b), (a + 2, -b * .5), (a - 8, -b * .1), (a + 6, b * .3), (a - 5, b)] if torn else [(a, -b), (a + 1, b)]
    p.poly_ink(T([(-a, -b)] + end + [(-a - 1, b)]), fill, lw)
    p.stroke(T([(-a * .5, -b * .2), (0, -b * .05), (a * .55, -b * .25)]), 4.6, INK if fill is WHT else WHT, .3, .6, n=26)
    if dot:
        p.blot(T([(-a + 7, b * .25)])[0], 3.2, INK, .1)


def gun(p, x, y, k=1.0, deg=0.0, floor=60.0, side=1, lw=LW, load=3, leg=12.0, legs=(-38, 40, 4), fill=WHT, ring=None):
    """The nail launcher: a fat wooden barrel on its legs, a hopper full of nails on it. The middle of the barrel at (x, y), it
    aims along deg (side = -1: to the left), its feet stand `floor` px under it, `legs` px to its side (times k; the third one is the dark one). load = how many nails
    stick out of the hopper; fill = its wood, ring = its muzzle."""
    T = lambda q: at(p, [(a * side, b) for a, b in q], x, y, deg * side, k)
    dark = COL if fill is WHT else WHT
    for i, a1 in sorted(enumerate(legs), key=lambda q: -q[0]):
        a0 = a1 * .24 * k
        a1 *= k
        n = leg / 2 / math.hypot(a1 - a0, floor)
        u, w = floor * n, (a1 - a0) * n
        p.poly_ink(at(p, [((a0 - u) * side, w), ((a1 - u) * side, floor + w), ((a1 + u) * side, floor - w), ((a0 + u) * side, -w)], x, y), dark if i == 2 else fill, lw)
    for i in range(load):                               # the nails that wait
        a, d = ((-20, -14), (4, 12), (-8, -2))[i % 3]
        q = np.array(T([(a, -36)])[0]) - p.c
        nail(p, q[0], q[1], (deg + 90 + d) * side + (180 if side < 0 else 0), k * .62, 40, WHT, lw * .8)
    p.shape(sm(T([(-36, -52), (20, -52), (9, -14), (-25, -14)]), 6, (0, 1, 2, 3)), dark, lw)
    p.stroke(T([(-25, -43), (-21, -30), (-18, -24)]), 6.5 * k ** .5, WHT if dark is COL else INK, .3, .5, n=26)
    p.shape(sm(T([(-46, -14), (-20, -20), (20, -16), (40, -14), (40, 14), (20, 16), (-20, 20), (-46, 15), (-52, 0)]), 9), fill, lw)
    p.stroke(T([(-36, 4), (-14, 7), (10, 4)]), 5 * k ** .5, INK if fill is WHT else WHT, .3, .6, n=26)
    p.shape(sm(T([(34, -22), (50, -23), (52, 0), (50, 23), (34, 22), (32, 0)]), 8, (0, 1, 3, 4)), ring or dark, lw)


def hopper(p, x, y, deg=0.0, k=1.0, lw=LW):
    """The hopper alone, come off its launcher."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-28, -20), (28, -20), (17, 20), (-17, 20)]), 6, (0, 1, 2, 3)), WHT, lw)
    p.poly(T([(-28, -14), (28, -14), (17, 20), (-17, 20)]), COL)
    p.stroke(T([(-24, -13), (24, -13)]), 5, INK, .1, .1, n=20)
    p.stroke(T([(-16, -4), (-13, 6), (-11, 12)]), 6, WHT, .3, .5, n=20)


def stone(p, x, y, r=12.0, fill=COL, lw=5.5):
    """A stone somebody has thrown."""
    p.poly_ink(at(p, [(math.cos(t) * r * q, math.sin(t) * r * q) for t, q in zip(np.linspace(0, TAU, 7, endpoint=False), (1, .85, 1.1, .9, 1.05, .8, 1.1))], x, y), fill, lw)


def carp(p, x, y, k=1.0, pose=None, face=None, deg=0.0, tilt=0.0, lw=LW):
    """Himself, his feet at (x, y), the hard hat on (tilt = how it sits)."""
    man(p, x, y, k, pose, face, lw, deg=deg)
    h = (pose or {}).get("head", (0, -100))
    q = at(p, [(h[0] - 1, h[1] - 15)], x, y, deg, k)[0]
    helmet(p, q[0] - p.c[0], q[1] - p.c[1], .78 * k, deg + tilt, lw * .84)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_gun(f, v):
    """못 발사대: the launcher, and the nail that leaves it."""
    p = page(701)
    pow_(p, 0, -16, 60, 11, COL, .52, 7.5, heart=None, rot=.25)
    nail(p, 93, -36, -14, 1.0, 64, WHT, 8, 1.45)
    gun(p, -46, 2, .92, -14, 70, load=2, leg=15, lw=8, legs=(-26, 40, 7), ring=WHT)
    return p


def ic_gun_awake(f, v):
    """Two of them, one on top of the other: one looks this way, one that way."""
    p = page(702)
    for s, y in ((-1, -34), (1, 40)):
        pow_(p, s * 30, y - 2, 46, 10, COL, .52, 7, heart=None, rot=.2 * s)
        nail(p, s * 95, y - 3, 90 - 90 * s, 1.0, 48, WHT, 7.5, 1.4)
    gun(p, -24, 42, .8, 0, 42, 1, load=0, leg=14, lw=7.5, ring=WHT)
    gun(p, 22, -32, .8, 0, 44, -1, load=2, leg=14, lw=7.5, legs=(-24, 40, 8), fill=COL)
    return p


def ic_sub(f, v):
    """Handed down: a small one, just being knocked together."""
    p = page(703)
    pow_(p, -8, 10, 72, 12, COL, .5, 7.5, heart=None, rot=.1)
    gun(p, -8, 42, 1.02, 0, 42, load=0, leg=16, lw=8)
    hammer(p, 58, -32, 172, 1.12, 59, COL, 8, -1)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def stay(f, v):
    """튼튼한 발사대: patched up all over, and nobody pushes it down."""
    p = page(711)
    gun(p, -24, -26, 1.2, -4, 112, load=3, leg=19)
    plank(p, -24, 40, -16, 116, 19, COL)
    plank(p, -22, 62, 14, 124, 19)
    plank(p, -30, -26, 58, 40, 15, COL)
    form(p, [(34, 96), (36, 74), (34, 56), (44, 40), (64, 40), (82, 58), (94, 82), (97, 96), (66, 97)])
    eye(p, 48, 62, 8, "squint", -1)
    eye(p, 68, 64, 8, "squint", -1)
    sweat(p, 84, 30, -50, 9)
    sweat(p, 98, 48, -20, 7)
    return p


def pierce(f, v):
    """뚫고 가는 못: through the first one, through the second one, and on."""
    p = page(712)
    p.stroke(at(p, [(-106, 36), (0, 35), (90, 34)]), 22, COL, press=[(0, .3), (.4, 1), (1, 1)], line=INK, lw=5.5, n=60)
    def holed(x, k, deg):
        foe(p, x, 95, k, eyes="none", deg=deg, kx=.52)
        q = pt(p, x + 2, 35)
        p.blot(q, 27, INK, .05)
        p.blot(q, 20, COL, .05)
        p.blot((q[0] + 7, q[1] - 2), 14.5, WHT, .05)
        for a in (-13, 14):
            eye(p, x + 2 + a, 131 - 80 * k, 10.5, "wide", 0, .9)
    holed(-58, 1.95, -2)
    holed(19, 1.8, 2)
    nail(p, 101, 34, -2, 1.0, 40, COL, LW, 1.75)
    return p


def burst(f, v):
    """무너지며 터지기: when its time is over it goes to pieces, and somebody gets a piece."""
    p = page(713)
    pow_(p, -4, 8, 84, 13, COL, .62, LW, heart=WHT, k=.5, rot=.1)
    plank(p, -66, -34, 206, 60, 20, WHT, torn=True)
    plank(p, 58, -56, -48, 60, 20, WHT, torn=True)
    plank(p, -62, 58, 142, 58, 19, WHT, torn=True)
    nail(p, -38, -96, -106, .8, 42, WHT, 6.5, 1.2)
    hopper(p, -2, -38, -18, 1.05)
    foe(p, 50, 95, 1.05, eyes="none", deg=8)
    plank(p, 54, 42, 13, 78, 21, WHT, torn=True)
    eye(p, 40, 72, 8, "out")
    eye(p, 63, 76, 8, "out")
    return p


def near(f, v):
    """발사대 곁에서: the best place is right under it."""
    p = page(714)
    gun(p, -4, -38, 1.12, 0, 128, load=0, leg=15, legs=(-72, 74))
    carp(p, -4, 92, .86, {"head": (-24, -74), "neck": (-19, -50), "hip": (0, -8), "el1": (-34, -28), "ha1": (-34, -3), "el2": (-34, -28), "ha2": (-34, -3),
                          "kn1": (28, -34), "ft1": (38, -2), "kn2": (28, -8), "ft2": (60, -4)}, "calm", tilt=-6)
    stone(p, 38, -92, 13)
    stone(p, 88, -68, 11)
    stone(p, -72, -82, 11)
    hit(p, 26, -74, 130, 14)
    hit(p, 76, -50, 120, 12)
    hit(p, -58, -68, 40, 12)
    return p


def stun(f, v):
    """더 긴 못: so long that he needs a ladder."""
    p = page(715)
    form(p, [(-46, 95), (-42, 76), (-20, 62), (24, 57), (66, 60), (92, 74), (98, 95), (26, 97)])
    nail(p, 28, 84, 90, 1.0, 134, COL, LW, 1.7)
    p.poly(sm(at(p, [(8, 64), (28, 71), (50, 64), (52, 90), (6, 90)]), 8, (0, 2, 3, 4)), WHT)
    ln(p, [(8, 62), (18, 70), (28, 71), (40, 70), (50, 62)], 6, INK, .1, .1)
    eye(p, 62, 78, 8, "out")
    eye(p, 84, 80, 7, "out")
    for a in (-14, 14):                                 # the ladder
        p.stroke(at(p, [(-76 + a, 96), (-30 + a, -14)]), 7.5, INK, press=[(0, 1), (1, 1)], n=30)
    for i in range(6):
        x, y = -76 + 46 * (i + .5) / 6, 96 - 110 * (i + .5) / 6
        p.stroke(at(p, [(x - 14, y), (x + 14, y)]), 6, INK, press=[(0, 1), (1, 1)], n=20)
    carp(p, -44, 10, .62, {"el1": (24, -84), "ha1": (36, -108), "el2": (18, -60), "ha2": (30, -44), "ft1": (12, 0), "ft2": (-12, 4)}, "angry", lw=6.5)
    hammer(p, -20, -58, -12, .62, 66, COL, 6)
    return p


def guard(f, v):
    """짓는 동안 버티기: let them throw; he has nails in his mouth and a hat on."""
    p = page(716)
    head(p, -14, 53, 41, None)
    for ex in (-22, 8):
        ln(p, [(ex - 9, 52), (ex, 57), (ex + 9, 52)], 7.5, INK, .2, .2)
    for a in (-30, -6, 18):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        nail(p, 2 + c * 6, 74 + s * 4, a + 180, 1.0, 64, COL, 6, .62)
    ln(p, [(-24, 73), (-8, 77), (10, 74)], 7.5, INK, .2, .1)
    helmet(p, -18, 18, 1.62, -5, 8.5)
    for s in (-1, 1):                                   # the stone did not know about the hat
        p.poly_ink(at(p, [(s * 4, -92), (s * 26, -98), (s * 38, -82), (s * 32, -66), (s * 16, -68), (s * 10, -80)], -6 + s * 10, 2, s * 8), WHT, 7)
    hit(p, -6, -66, -90, 14, 7)
    hit(p, -60, -62, 205, 18)
    hit(p, 50, -64, -25, 18)
    return p


def refund(f, v):
    """다음 발사대: over the one that is done for, with the next one already."""
    p = page(717)
    form(p, [(-94, 91), (-84, 80), (-40, 74), (10, 76), (60, 74), (86, 81), (94, 92), (60, 97), (0, 97), (-60, 97)])
    eye(p, -74, 86, 7, "out")
    eye(p, -50, 87, 7, "out")
    nail(p, 58, 86, 98, .8, 42, COL, 6.5, 1.1)
    gun(p, 44, -24, .86, -8, 42, load=2, leg=13)
    carp(p, -36, 62, 1.0, {"head": (-8, -98), "neck": (-8, -76), "hip": (-8, -42), "el1": (14, -48), "ha1": (50, -60), "el2": (10, -44), "ha2": (46, -54),
                           "kn1": (26, -34), "ft1": (38, -6), "kn2": (-26, -18), "ft2": (-52, -22)}, "eyes")
    for y, x in ((-10, -76), (12, -82)):
        rush(p, [(x + 12, y - 1), (x - 6, y + 1), (x - 24, y)], 8)
    return p


def big(f, v):
    """큰 못: it hardly came out."""
    p = page(718)
    form(p, [(30, 96), (42, 74), (62, 54), (66, 32), (58, 8), (36, -8), (28, -34), (42, -58), (68, -62), (92, -42), (99, 6), (98, 60), (95, 96)])
    nail(p, 62, 28, 0, 1.0, 104, COL, 8, 2.3)
    gun(p, -74, 30, .56, 0, 62, load=2, leg=12)
    eye(p, 48, -30, 11, "wide", -.4, .8)
    eye(p, 73, -32, 12, "wide", -.4, .8)
    return p


def l_nail(f, v):
    """못 박기: it wants to go, a corner of it does not."""
    p = page(719)
    form(p, [(94, 96), (92, 86), (60, 82), (24, 72), (-2, 44), (-26, 22), (-56, 18), (-82, 36), (-92, 62), (-90, 88), (-70, 97), (0, 97)])
    nail(p, 60, 90, 90, 1.0, 52, COL, LW, 1.2)
    hammer(p, -22, -42, 12, 1.1, 74, COL)
    eye(p, -72, 52, 11, "squint", 1)
    eye(p, -46, 50, 11, "squint", -1)
    hit(p, 90, 24, -20, 14)
    hit(p, 88, 42, 14, 12)
    return p


def l_fan(f, v):
    """못 뿌리기: three at once, out of the hand."""
    p = page(720)
    for a in (-86, -38, 10):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        nail(p, -54 + c * 152, 52 + s * 152, a, 1.1, 74, COL, LW, 1.15)
        for d in (-9, 9):
            u = lambda r, d=d: (-54 + c * r - s * d, 52 + s * r + c * d)
            p.stroke(at(p, [u(44), u(54), u(63)]), 6, INK, .6, .3, n=20)
    fist(p, -52, 54, .82, -38, sleeve=COL)
    return p


def l_gun(f, v):
    """못 발사대: all of them beside it, one after the other."""
    p = page(721)
    for x, a, b, d in ((4, -94, 90, -1), (42, -98, 94, 1), (80, -92, 90, -1)):
        plank(p, x, (a + b) / 2, 90 + d, b - a, 38, COL, dot=False)
    for x, y in ((4, 16), (14, -22), (52, -48), (98, -36), (104, 10)):
        nail(p, x, y, -24, .74, 44, WHT, 6, 1.05)
    foe(p, 42, 88, 1.42, eyes="none", kx=.74)
    eye(p, 34, 28, 13, "wide", -.8, .3)
    eye(p, 60, 28, 13, "wide", -.8, .3)
    ln(p, [(34, 58), (42, 53), (50, 59), (58, 54)], 6)
    gun(p, -68, 40, .72, -14, 56, load=2, leg=13)
    return p


TINT = (74, 79, 196)
BOOK = {
    "ic_carp_gun": flat(ic_gun),
    "ic_carp_gun_awake": flat(ic_gun_awake),
    "ic_sub_carp": flat(ic_sub),
    "t_stay": flat(stay),
    "t_pierce": flat(pierce),
    "t_burst": flat(burst),
    "t_near": flat(near),
    "t_stun": flat(stun),
    "t_guard": flat(guard),
    "t_refund": flat(refund),
    "t_big": flat(big),
    "l_nail": flat(l_nail),
    "l_fan": flat(l_fan),
    "l_gun": flat(l_gun),
}
