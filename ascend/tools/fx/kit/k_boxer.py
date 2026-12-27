"""권투선수: his things are a padded headgear and two fat gloves. Whatever happens, a glove does it."""
from kitbase import *


# --- his things ---------------------------------------------------------------------------------------------------------

def gear(p, x, y, k=1.0, deg=0.0, m=1, lw=LW):
    """His headgear from the side, on a head of 20.5 k px whose middle is (x, y): a white crown, a fat pad round the brow and
    down over the ear. m = -1: he looks to the left."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(25, -11), (31, -17), (26, -26), (12, -32), (-7, -32), (-22, -25), (-31, -9), (-30, 10), (-23, 22), (-13, 26), (-6, 20), (-7, 9), (-4, -5), (9, -11)]), 10), WHT, lw)
    p.shape(sm(T([(25, -11), (31, -17), (26, -25), (12, -24), (-4, -20), (-18, -11), (-31, 1), (-29, 13), (-23, 22), (-13, 26), (-6, 20), (-7, 9), (-4, -5), (9, -11)]), 10), COL, lw * .8)


def gear_front(p, x, y, k=1.0, deg=0.0, lw=LW):
    """The same from the front, round a head of 20.5 k px: the crown, the roll over the brow, a pad on each cheek."""
    T = lambda q: at(p, q, x, y, deg, k)
    p.shape(sm(T([(-27, -9), (-23, -27), (-9, -35), (10, -35), (23, -26), (27, -8), (0, -15)]), 10), WHT, lw)
    p.shape(sm(T([(-30, -14), (-15, -22), (1, -25), (17, -22), (30, -13), (33, 3), (30, 17), (22, 22), (19, 11), (20, -2), (0, -10), (-20, -2), (-19, 11), (-22, 22), (-30, 18), (-34, 3)]), 10), COL, lw * .8)


def glove(p, x, y, k=1.0, deg=0.0, m=1, fill=COL, cuff=WHT, lw=LW):
    """A glove flying to the right (deg turns it), the middle of its fist at (x, y), about 84 k px long without the cuff, its wrist at
    (-52 k, 0). m = -1: the thumb below."""
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    p.shape(sm(T([(-61, -20), (-48, -19), (-32, -25), (-26, 0), (-32, 25), (-48, 19), (-61, 20), (-64, 0)]), 8, (0, 6)), cuff, lw * .92)
    p.shape(sm(T([(-37, -20), (-20, -34), (6, -38), (30, -29), (42, -6), (39, 17), (20, 33), (-8, 35), (-35, 23)]), 10), fill, lw)
    p.shape(sm(T([(-33, -14), (-28, -35), (-10, -48), (12, -49), (22, -38), (13, -26), (-4, -19), (-17, -5)]), 10), fill, lw * .9)
    lit = WHT if fill is not WHT else COL
    q = max(.62, k) ** .6
    p.stroke(T([(30, -10), (31, 6), (21, 20)]), 9.5 * q, lit, .3, .5, .05, n=40)
    p.stroke(T([(-19, -30), (-8, -39), (5, -41)]), 7 * q, lit, .3, .5, .05, n=30)


def frown(p, x, y, k=1.0):
    """His eyes when he means it, the middle of his head at (x, y); he looks to the right."""
    for ex, s in ((0, -1), (11, 1)):
        p.blot(pt(p, x + ex * k, y + 2 * k), 3.6 * k, INK, .1)
        ln(p, [(x + (ex - 4 * s) * k, y - 4 * k), (x + (ex + 5 * s) * k, y - 9 * k)], 5 * k ** .5, INK, .3, .3, 16)


def trail(p, pts, w, lw=6.0, dry=.5):
    """What a glove leaves in the air: thin where it came from, as fat as the glove where it is now."""
    p.stroke(at(p, pts), w, COL, press=[(0, .05), (.4, .5), (.8, .95), (1, 1)], rough=.07, dry=dry, line=INK, lw=lw, n=90)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def past(p, x, y, deg, gaps, l, w):
    """The air a glove at (x, y) has left behind it: a line at each of `gaps` beside its way, `l` px long."""
    a = math.radians(deg)
    ux, uy = math.cos(a), math.sin(a)
    for i, g in enumerate(gaps):
        m = l * (1.0 if i % 2 == 0 else .66)
        bx, by = x - uy * g, y + ux * g
        ln(p, [(bx - ux * m, by - uy * m), (bx, by)], w, INK, .5, .8, 40)


def ic_rain(f, v):
    """주먹 소나기: three fists one above the other, all on their way at once."""
    p = page(601)
    d = -14
    past(p, -42, -46, d, (-9, 9), 30, 7)
    past(p, -46, 66, d, (-9, 9), 26, 7)
    past(p, -52, 14, d, (-20, 0, 20), 42, 9)
    glove(p, 6, -60, .68, d, fill=WHT, cuff=COL, lw=7.5)
    glove(p, 2, 62, .68, d, fill=WHT, cuff=COL, m=-1, lw=7.5)
    glove(p, 34, -2, 1.1, d, lw=8.5)
    return p


def ic_rain_awake(f, v):
    """Five, and the one in the middle has grown."""
    p = page(602)
    d = -14
    past(p, -66, 12, d, (-22, 0, 22), 28, 9)
    for i, (x, y) in enumerate(((22, -76), (-44, -52), (-40, 62), (30, 74))):
        glove(p, x, y, .56, d, (1, 1, -1, -1)[i], WHT, COL, 7)
    glove(p, 22, -1, 1.3, d, lw=8.5)
    return p


def ic_sub(f, v):
    """Handed down: one glove, one good splash."""
    p = page(603)
    pow_(p, 34, 34, 46, 11, COL, .54, 8, rot=.12)
    glove(p, -11, -13, 1.18, 44, lw=8.5)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def more(f, v):
    """더 이어 치기: he has thought about it for a long time and now has six fists. What he sits on has given up."""
    p = page(611)
    for s, ex, ey, hx, hy in ((-1, -30, -44, -46, -66), (1, 34, -42, 52, -62), (-1, -40, -14, -62, -24), (1, 42, -14, 64, -18), (-1, -34, 8, -58, 16), (1, 38, 10, 60, 20)):
        limb(p, [(0, -22), (ex, ey), (hx, hy)], 8)
        d = math.atan2(hy - ey, hx - ex)
        glove(p, hx + math.cos(d) * 20, hy + math.sin(d) * 20, .46, math.degrees(d), -s, lw=6.5)
    form(p, [(-88, 95), (-86, 80), (-60, 71), (0, 69), (58, 70), (84, 80), (90, 95), (0, 98)])
    eye(p, -62, 85, 6, "out")
    eye(p, -39, 86, 6, "out")
    limb(p, [(0, -22), (1, 34)], 11)
    p.stroke(at(p, [(1, 34), (28, 42), (54, 60), (20, 60), (-16, 50)]), 9, INK, .05, .05, n=60)
    p.stroke(at(p, [(1, 34), (-26, 43), (-52, 62), (-18, 62), (18, 51)]), 9, INK, .05, .05, n=60)
    head(p, 0, -56, 26, "calm", 0)
    gear_front(p, 0, -57, 1.24)
    return p


def slow(f, v):
    """천천히 식기: a glove with a bobble hat and a scarf keeps its heat."""
    p = page(612)
    T = lambda q: at(p, q, 0, 8, -6)
    for x, y, h in ((-86, 18, 1), (84, -14, 1), (-74, -46, .8)):
        p.stroke(at(p, [(x, y), (x - 9 * h, y - 12 * h), (x + 3, y - 24 * h), (x - 7 * h, y - 38 * h)]), 7.5, INK, .3, .5, n=50)
    glove(p, 0, 14, 1.3, -90, m=-1, lw=8)
    p.shape(sm(T([(30, 56), (56, 60), (82, 80), (88, 98), (66, 99), (50, 84), (24, 78)]), 9, (0, 3, 4, 6)), WHT, 7)
    p.poly(sm(T([(50, 59), (66, 68), (52, 85), (38, 81)]), 8, (0, 1, 2, 3)), COL)
    p.shape(sm(T([(-46, 50), (0, 58), (44, 48), (50, 64), (40, 78), (0, 84), (-42, 77), (-51, 64)]), 10), WHT, 7)
    for x in (-34, 2, 32):
        p.poly(sm(T([(x - 7, 54), (x + 5, 55), (x + 7, 80), (x - 5, 81)]), 8, (0, 1, 2, 3)), COL)
    p.shape(sm(T([(-46, -34), (-40, -66), (-14, -84), (14, -84), (38, -66), (46, -34), (0, -40)]), 10), WHT, 7)
    for q in ([(-22, -42), (-20, -60), (-10, -78)], [(2, -44), (1, -60), (1, -80)], [(24, -42), (20, -62), (12, -78)]):
        p.stroke(T(q), 5.5, INK, .2, .3, n=30)
    p.shape(sm(T([(-52, -26), (-50, -42), (0, -50), (50, -42), (53, -26), (0, -32)]), 10), WHT, 7)
    p.blot(T([(1, -93)])[0], 19, INK, .1)
    p.blot(T([(0, -94)])[0], 12.5, COL, .12)
    return p


def third(f, v):
    """세 번째 주먹: two were only knocking; the third one is the size of the sky."""
    p = page(613)
    form(p, [(-62, 95), (-68, 70), (-60, 46), (-46, 30), (-30, 24), (-22, 38), (0, 43), (24, 38), (32, 22), (48, 28), (62, 44), (69, 70), (65, 95), (0, 97)])
    glove(p, -70, 66, .5, 4, fill=WHT, cuff=COL, lw=6.5)
    glove(p, 71, 62, .5, 184, -1, fill=WHT, cuff=COL, lw=6.5)
    glove(p, 0, -20, 1.24, 88, lw=8.5)
    eye(p, -20, 66, 11, "wide", .2, -.8)
    eye(p, 17, 66, 11, "wide", -.2, -.8)
    ln(p, [(-14, 88), (-2, 83), (10, 88)], 6)
    return p


def rock(p, x, y, r, lw=6, fill=WHT):
    """What they throw at him."""
    q = [(math.cos(t) * r * k, math.sin(t) * r * k) for t, k in zip(np.linspace(0, TAU, 7, endpoint=False), (1, .85, 1.1, .9, 1.05, .8, 1.1))]
    p.poly_ink(at(p, q, x, y), fill, lw)


def guard(f, v):
    """맞으면서 치기: he looks out between his gloves; what they throw jumps off the leather."""
    p = page(614)
    head(p, 2, -28, 41, None)
    gear_front(p, 2, -32, 1.96, 0, 8)
    for s in (-1, 1):
        ln(p, [(2 + s * 4, -27), (2 + s * 22, -37)], 8)
        p.blot(pt(p, 2 + s * 13, -19), 6.6, INK, .1)
    glove(p, -46, 38, .94, -80, m=-1, lw=8)
    glove(p, 50, 42, .94, -101, lw=8)
    rock(p, -88, -66, 14, 5.5, COL)
    hit(p, -74, -38, 176, 20)
    hit(p, -74, -26, 150, 15)
    rock(p, 90, -50, 13, 5.5, COL)
    hit(p, 79, -22, 6, 19)
    hit(p, 78, -10, 36, 14)
    return p


def air(f, v):
    """높이 올려치기: from up here he looks very small."""
    p = page(615)
    trail(p, [(-76, 36), (-54, 34), (-16, 18), (14, -14)], 72, lw=7, dry=.35)
    man(p, -80, 98, .5, {"head": (0, -92), "neck": (0, -72), "hip": (-2, -38), "el1": (16, -90), "ha1": (22, -106), "el2": (-14, -52), "ha2": (-22, -62), "kn1": (12, -24), "ft1": (16, 0), "kn2": (-12, -20), "ft2": (-22, 0)}, None, 6)
    gear(p, -80, 52, .5, 0, 1, 4.6)
    glove(p, -62, 26, .46, -64, lw=5.5)
    foe(p, 20, 6, 1.3, eyes="none", deg=26)
    for a, b in ((34, -42), (64, -30)):
        eye(p, a, b, 12, "wide", -.6, .7)
    ln(p, [(32, -14), (42, -19), (50, -10)], 6.5)
    p.shape(sm(at(p, [(22, 72), (24, 58), (40, 56), (48, 40), (68, 42), (76, 56), (94, 60), (96, 72), (60, 77)]), 9), WHT, 6.5)
    p.shape(sm(at(p, [(-98, -54), (-92, -68), (-76, -68), (-66, -82), (-46, -78), (-40, -64), (-28, -60), (-34, -48), (-68, -46)]), 9), WHT, 6.5)
    return p


def counter(f, v):
    """맞받아치기: he took one on the chin, and his glove is swelling with it."""
    p = page(616)
    foe(p, -62, 95, .74, eyes="none", kx=1.1)
    eye(p, -64, 72, 9.5, "wide", .5, -.9)
    eye(p, -43, 71, 9.5, "wide", .5, -.9)
    man(p, 66, 97, .92, {"head": (4, -76), "neck": (8, -54), "hip": (8, -32), "el1": (36, -96), "ha1": (-14, -148), "el2": (30, -38), "ha2": (16, -27), "kn1": (-12, -26), "ft1": (-18, 0), "kn2": (20, -16), "ft2": (30, 0)}, None)
    for x in (58, 68):
        p.blot(pt(p, x, 29), 3.8, INK, .1)
    ln(p, [(51, 20), (60, 24)], 5.5)
    ln(p, [(57, 40), (64, 37), (71, 40)], 5)
    gear(p, 70.5, 26, .92, 8, -1)
    glove(p, -14, -38, 1.28, 158, -1, lw=8.5)
    return p


def bars(p, a, b, n, w, lw=5.0):
    """Lazy tongs from a to b: n crossings, a pin wherever two bars meet."""
    a, b = np.array(a, float), np.array(b, float)
    d = (b - a) / n
    r = np.array((-d[1], d[0])) / np.hypot(*d) * w
    for s in (1, -1):
        for i in range(n):
            p.stroke(at(p, [a + d * i + r * s, a + d * (i + 1) - r * s]), 7.5, WHT, press=[(0, 1), (1, 1)], line=INK, lw=lw, rough=.03, n=30)
    for i in range(n):
        for e in (a + d * i + r, a + d * i - r, a + d * (i + .5)):
            p.blot(pt(p, *e), 5.4, INK, .06)


def reach(f, v):
    """쭉 뻗기: his arm folds out like the tongs from the joke shop."""
    p = page(617)
    foe(p, 62, -34, .84, eyes="none", deg=34, kx=.9)
    eye(p, 69, -74, 8.5, "wide", .5, -.6)
    eye(p, 86, -62, 8.5, "wide", .5, -.6)
    bars(p, (-50, 66), (28, -8), 3, 20)
    glove(p, 47, -27, .72, -40)
    man(p, -76, 98, .74, {"head": (-4, -98), "el1": (14, -48), "ha1": (36, -52), "el2": (-16, -50), "ha2": (30, -36)}, None, 7)
    frown(p, -79, 27, .74)
    gear(p, -79, 25.5, .74, -4, lw=6.5)
    hit(p, 28, -70, 235, 18)
    hit(p, 46, -88, 260, 13)
    hit(p, 82, 0, 40, 16)
    return p


def extra(f, v):
    """두 대 더: he is out already, and two more jump out of him."""
    p = page(618)
    coil(p, [(-16, 62), (-36, 34), (-50, -8)], 4, 17, 11.5, 4.4)
    coil(p, [(20, 62), (38, 36), (50, 6)], 3, 17, 11.5, 4.4)
    glove(p, -56, -56, .84, -104, m=-1)
    glove(p, 62, -34, .84, -66)
    form(p, [(-70, 96), (-68, 76), (-56, 58), (-28, 64), (-4, 54), (24, 64), (54, 56), (66, 74), (71, 96), (0, 98)], sharp=(2, 3, 4, 5, 6))
    eye(p, -18, 80, 7.5, "out")
    eye(p, 18, 80, 7.5, "out")
    return p


def count(f, v):
    """연속 주먹: a slime makes a good punching ball; the longer he hits it the faster it goes."""
    p = page(621)
    ball = [(-6, 4), (6, 4), (15, 32), (33, 62), (36, 90), (22, 109), (0, 114), (-22, 109), (-36, 90), (-33, 62), (-15, 32)]
    c = pt(p, 26, -84)
    for r, w in ((52, 15), (72, 20), (94, 20)):         # how it swings: only its colour is left in the air
        for a0, a1 in ((146, 100), (32, 84)):
            p.stroke(ring_pts(c, r, a0 + (r - 72) * .3 * (1 if a0 < 90 else -1), a1), w, COL, press=[(0, .1), (.35, .75), (1, 1)], rough=.07, dry=.2, n=60)
    p.shape(sm(at(p, ball, 26, -84, -6, .98), 10), WHT, LW)
    T = lambda x, y: tuple(np.array(at(p, [(x, y)], 26, -84, -6, .98)[0]) - p.c)
    for a, b in ((-14, 72), (14, 72)):
        eye(p, *T(a, b), 9.5, "out")
    ln(p, [T(-8, 99), T(1, 94), T(10, 99)], 6)
    form(p, [(-36, -84), (-34, -98), (28, -100), (86, -98), (88, -84), (28, -79)], WHT)
    man(p, -56, 97, .9, {"head": (0, -96), "neck": (-2, -72), "hip": (-8, -38), "el1": (16, -50), "ha1": (34, -58), "el2": (-22, -46), "ha2": (-30, -58), "kn1": (12, -24), "ft1": (12, 0), "kn2": (-18, -20), "ft2": (-30, 0)})
    frown(p, -54, 11, .9)
    glove(p, -80, 22, .46, -96, lw=6.5)
    glove(p, -4, 38, .56, -22, lw=6.5)
    return p


def fly(f, v):
    """글러브 날리기: a glove goes past, and whoever stood there goes with it."""
    p = page(622)
    for q, w in (([(-100, 6), (-66, -4), (-4, -14)], 24), ([(-101, 38), (-66, 34), (-4, 26)], 30), ([(-88, 70), (-56, 62), (-4, 46)], 22)):
        trail(p, q, w, lw=5.5, dry=.6)
    foe(p, 14, -46, .66, eyes="out", deg=-48, lw=6.5)
    glove(p, 12, 18, 1.12, -14, lw=8.5)
    form(p, [(52, -62), (72, -74), (90, -60), (98, -22), (98, 20), (86, 48), (66, 52), (54, 30), (49, -2), (46, -36)])
    eye(p, 72, -44, 11, "wide", .8, -.2)
    eye(p, 78, -12, 11, "wide", .8, .2)
    ln(p, [(76, 18), (84, 26), (80, 36)], 6.5)
    return p


def rain(f, v):
    """주먹 소나기: today: fists. The umbrella will not help."""
    p = page(623)
    limb(p, [(20, 34), (22, 66), (22, 92)], 7)
    foe(p, -8, 97, .66, eyes="none", kx=1.12, lw=7)
    eye(p, -10, 78, 7.5, "wide", 0, -.9)
    eye(p, 7, 78, 7.5, "wide", 0, -.9)
    T = lambda q: at(p, q, 6, 44, 6)
    dome = [(-68, 14), (-59, -8), (-36, -25), (0, -32), (36, -25), (59, -8), (68, 14), (52, 8), (35, 15), (18, 9), (0, 16), (-18, 9), (-35, 15), (-52, 8)]
    p.shape(sm(T(dome), 9, (0, 6, 8, 10, 12)), WHT, 7)
    p.poly(sm(T([(-35, 15), (-18, 9), (0, 16), (-1, -31), (-23, -14)]), 9, (0, 2, 3)), INK)
    p.poly(sm(T([(35, 15), (52, 8), (68, 14), (57, -8), (36, -25), (0, -31), (25, -14)]), 9, (0, 2, 5)), INK)
    for x, y, h in ((-88, -52, 18), (-70, -54, 26), (74, -54, 14), (0, -54, 12)):
        ln(p, [(x, y), (x - 1, y + h)], 7)
    glove(p, -80, 8, .56, 97, lw=6.5)
    glove(p, 10, -20, .64, 88, lw=6.8)
    glove(p, 82, -6, .5, 78, -1, lw=6.5)
    form(p, [(-88, -70), (-92, -83), (-74, -93), (-56, -89), (-40, -99), (-8, -98), (8, -91), (32, -99), (60, -92), (70, -83), (88, -80), (92, -68), (66, -63), (30, -66), (-6, -62), (-44, -65)])
    ln(p, [(-44, -79), (-34, -86), (-20, -82)], 6)
    ln(p, [(30, -78), (42, -85), (54, -78)], 6)
    hit(p, -22, 6, 215, 15)
    hit(p, 40, 8, -30, 13)
    return p


TINT = (77, 124, 15)
BOOK = {
    "ic_boxer_rain": flat(ic_rain),
    "ic_boxer_rain_awake": flat(ic_rain_awake),
    "ic_sub_rain": flat(ic_sub),
    "t_more": flat(more),
    "t_slow": flat(slow),
    "t_third": flat(third),
    "t_guard": flat(guard),
    "t_air": flat(air),
    "t_counter": flat(counter),
    "t_reach": flat(reach),
    "t_extra": flat(extra),
    "l_count": flat(count),
    "l_fly": flat(fly),
    "l_rain": flat(rain),
}
