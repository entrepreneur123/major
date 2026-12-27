"""기사: a helmet one can hardly see out of, a shield with a cross, a sword. What he does is heavy, and it is made of steel."""
from kitbase import *
from cards_b import _fig as fig
from cards_c import _fit as fit

F = [(0, .9), (.5, 1), (1, .9)]


# --- his things ---------------------------------------------------------------------------------------------------------

def helm(p, x, y, k=1.0, deg=0.0, m=1, look=None, plume=True, lw=LW):
    """His helmet with his head in it, the middle of his head at (x, y), about 60 k px across, he faces right (m = -1: left).
    look = (dx, dy): his eyes shine in the slit and look there; None: only the slit."""
    T = lambda q: at(p, [(a * m, b) for a, b in q], x, y, deg, k)
    if plume:                                           # the brush on top, blown back
        p.shape(sm(T([(8, -24), (12, -42), (0, -54), (-20, -56), (-42, -44), (-58, -20), (-60, 2), (-46, -12), (-32, -18), (-20, -18)]), 9, (6,)), COL, lw)
        p.stroke(T([(-2, -42), (-22, -42), (-42, -24)]), 6 * k ** .5, WHT, .3, .6, n=40)
    p.shape(sm(T([(29, -2), (26, 16), (10, 28), (-10, 27), (-31, 23), (-32, 6), (-26, -14), (-10, -28), (10, -29), (24, -18)]), 9, (4,)), WHT, lw)
    p.poly(sm(T([(-4, -9), (12, -12), (31, -10), (31, 3), (14, 3), (-3, 2)]), 7, (2, 3)), INK)
    if look is not None:
        for ex in (6, 20):
            p.blot(T([(ex + look[0] * 2.5, -4 + look[1] * 2.5)])[0], 4.2 * k, WHT, .1)
    p.stroke(T([(-14, -20), (-19, -2), (-13, 18)]), 5.5 * k ** .5, INK, .3, .4, n=30)
    for ex, ey in ((8, 14), (17, 13)):
        p.stroke(T([(ex, ey - 3), (ex, ey + 4)]), 4.5 * k ** .5, INK, .2, .2, n=14)


def shield(p, x, y, k=1.0, deg=0.0, kx=1.0, lw=LW, fill=COL):
    """His shield from the front, its middle at (x, y), 88 k px wide, 108 k px high."""
    T = lambda q: at(p, q, x, y, deg, k, kx)
    p.shape(sm(T([(-43, -42), (-22, -40), (0, -53), (22, -41), (43, -45), (44, -8), (34, 24), (2, 56), (-32, 26), (-44, -6)]), 9, (0, 2, 4, 7)), fill, lw)
    c = WHT if fill is COL else COL
    p.stroke(T([(1, -36), (0, 0), (2, 34)]), 12 * k, c, .06, .2, n=50)
    p.stroke(T([(-28, -13), (0, -11), (29, -15)]), 12 * k, c, .06, .12, n=50)


def sword(p, x, y, deg, k=1.0, l=120, w=12, lw=LW, m=1):
    """His sword, held at (x, y), the blade points along deg; l = its length, w = half its width. Its lower side (m = -1: the upper) lies in
    the shadow."""
    T = lambda q: at(p, [(a, b * m) for a, b in q], x, y, deg, k)
    p.stroke(T([(-22, 0), (12, 0)]), 10 * k ** .5 + 2, INK, .02, .02, n=20)
    p.blot(T([(-26, 0)])[0], 8.5 * k ** .5, INK, .06)
    t = l - w * 2.1
    p.shape(sm(T([(16, -w), (l * .45, -w * .88), (t, -w * .98), (l, 1), (t, w * .98), (l * .45, w * .88), (16, w)]), 8, (0, 2, 3, 4, 6)), WHT, lw)
    p.poly(sm(T([(16, 1), (l * .5, -1), (l - 2, 1), (t, w * .98), (l * .45, w * .88), (16, w)]), 8, (0, 2, 3, 5)), COL)
    p.stroke(T([(20, -w - 17), (15, -w), (13, 0), (15, w), (20, w + 17)]), 13 * k ** .5, INK, .06, .06, n=40)


def slash(p, x, y, r, a0, a1, w, sq=1.0, lw=8.0, shine=(.62, .07), press=((0, .0), (.3, .45), (.66, 1), (.88, .9), (1, .45))):
    """The way of his blade: a crescent of steel round (x, y) from a0 to a1 degrees, thin where it began, one light across it."""
    way = curve(at(p, ring_pts((x, y), r, a0, a1, sq, 13)), 120)
    p.stroke(way, w + 2 * lw, INK, press=[(u, (h * w + 2 * lw * min(1, .15 + u * 6)) / (w + 2 * lw)) for u, h in press], rough=.03, n=130)
    p.stroke(way[:117], w, COL, press=press, rough=.04, dry=.12, n=130)
    if shine:
        q = []
        for u, side in ((shine[0], 1), (shine[0] + shine[1], 1), (shine[0] + shine[1] * 1.7, -1), (shine[0] + shine[1] * .7, -1)):
            i = min(118, int(u * 119))
            t = way[i + 1] - way[max(0, i - 1)]
            q.append(way[i] + np.array([-t[1], t[0]]) / np.hypot(*t) * side * float(np.interp(u, *zip(*press))) * w * .46)
        p.poly(q, WHT)


def goo(p, pts, fill=WHT, lw=LW, sharp=()):
    """A slime in whatever form it has just been forced into."""
    p.shape(sm(at(p, pts), 10, sharp), fill, lw)


def sheet(seed):
    """A page with a wide margin: a scene may stand anywhere on it, fit() lays it into the real page."""
    return Page(380, 380, seed, (190, 190), 100)


# --- the buttons ----------------------------------------------------------------------------------------------------------

def ic_cut(f, v):
    """크게 베기: the sword comes round, the air is cut open behind it."""
    p = page(701)
    slash(p, -14, 8, 78, -176, 30, 50)
    sword(p, -42, -14, 36, 1.0, 152, 20, 8.5)
    return p


def ic_cut_awake(f, v):
    """Twice: a blade on both sides of the shield, and the air is cut open all round."""
    p = page(702)
    for a in (22, 202):
        slash(p, 0, 0, 78, a - 152, a - 4, 42)
    for a in (22, 202):
        c = math.radians(a)
        sword(p, 4 * math.cos(c), 4 * math.sin(c), a, .9, 109, 19, 8.5)
    shield(p, 0, 2, .78, -8, lw=8)
    return p


def ic_sub(f, v):
    """Handed down: one cut, from over the head down into the floor."""
    p = page(703)
    p.flare(pt(p, 18, 74), 50, 11, COL, .5, 7.5, rot=.3, sq=.42)
    slash(p, 14, -6, 84, 268, 104, 46)
    sword(p, 20, -66, 88, 1.0, 144, 19, 8.5, m=-1)
    return p


# --- the cards --------------------------------------------------------------------------------------------------------------

def quick(f, v):
    """빠른 방패: his shield has legs of its own and is so fast that he only flies behind it."""
    p = sheet(711)
    for q in ([(66, 42), (108, 50), (112, 96)], [(112, 96), (130, 90)], [(48, 46), (20, 78), (-26, 70)], [(-26, 70), (-35, 87)]):
        limb(p, q, 11)
    limb(p, [(-34, -34), (-2, -26), (36, -14)], 10)
    limb(p, [(-34, -34), (-92, -20)], 13.5)
    limb(p, [(-92, -20), (-116, -40), (-142, -30)], 10.5)
    limb(p, [(-92, -20), (-118, -4), (-143, 6)], 10.5)
    helm(p, -18, -58, 1.0, -6, look=(.4, .4))
    shield(p, 66, -6, 1.22, 15, lw=8)
    limb(p, [(-34, -34), (-8, 2), (26, 4)], 10)
    p.blot(pt(p, 26, 4), 7.5, INK, .08)
    for q in ([(-86, 34), (-54, 36), (-24, 32)], [(-114, 58), (-84, 60), (-54, 56)]):
        rush(p, q, 7.5)
    dust(p, -76, 92, .95, -1)
    return fit(p)


def counter(f, v):
    """더 센 반격: its club is bent on his shield, and now it is his turn."""
    p = sheet(712)
    for q in ([(-84, 74), (-104, 94), (-110, 120)], [(-84, 74), (-62, 94), (-62, 120)]):
        limb(p, q, 11)
    limb(p, [(-80, 12), (-84, 74)], 13)
    limb(p, [(-80, 12), (-122, -18), (-92, -58)], 10)
    sword(p, -86, -58, -14, 1.0, 222, 30, 8.5)
    p.blot(pt(p, -92, -60), 10, INK, .08)
    helm(p, -74, -18, 1.12, 2, look=(.7, .3))
    goo(p, [(28, 118), (26, 86), (38, 44), (58, 20), (84, 14), (110, 30), (124, 66), (130, 118), (78, 124)])
    ln(p, [(40, 78), (46, 54), (58, 36)], 6)
    eye(p, 68, 56, 12, "wide", -.4, -1); eye(p, 98, 56, 13, "wide", -.4, -1)
    ln(p, [(68, 92), (76, 85), (84, 92), (94, 86)], 7)
    shield(p, -52, 54, 1.0, -7, lw=8)
    # the club, folded where it met the shield; the stub of an arm that holds it
    p.stroke(at(p, [(44, 100), (24, 80), (2, 54), (0, 42), (10, 32), (34, 8), (44, -8)]), 24, INK, press=[(0, .5), (.35, .7), (1, 1.1)], n=70)
    p.blot(pt(p, 44, -8), 12.5, INK, .06)
    p.shape(sm(at(p, [(58, 84), (40, 80), (28, 88), (31, 102), (46, 107), (60, 102)]), 8), WHT, 7)
    ln(p, [(33, 90), (44, 91)], 5.5); ln(p, [(34, 98), (44, 98)], 5.5)
    hit(p, -4, 24, -120, 14, 7.5); hit(p, 2, 82, 110, 13, 7.5)
    return fit(p)


def push(f, v):
    """방패로 밀치기: whoever stood round him when they hit the shield does not stand there any more."""
    p = sheet(713)
    for x, y, d, k in ((-106, -8, -108, .95), (96, -70, 58, .85), (106, 62, 86, .95)):
        a = math.radians(d)
        foe(p, x - 34 * k * math.sin(a), y + 34 * k * math.cos(a), k, eyes="out", deg=d)
    for q in ([(-54, 46), (-74, 44), (-94, 52)], [(-50, 66), (-66, 68), (-82, 78)]):
        rush(p, q, 8)
    limb(p, [(-12, 72), (-28, 92), (-38, 116)], 11); limb(p, [(12, 72), (26, 92), (36, 116)], 11)
    helm(p, 2, -46, 1.05, 0, look=(.2, .5))
    shield(p, 0, 32, 1.02, -5, lw=8)
    return fit(p)


def bash(f, v):
    """무거운 방패: it folds up round the point of the shield."""
    p = sheet(714)
    goo(p, [(-100, 76), (-118, 44), (-116, 6), (-94, -14), (-68, -4), (-46, 26), (0, 44), (46, 24), (62, -6), (88, -26), (114, -12), (122, 26), (106, 72), (62, 108), (0, 116), (-58, 110)])
    shield(p, 0, -28, 1.55, 4, lw=9)
    ln(p, [(-20, 97), (-8, 88), (6, 96), (20, 88)], 7.5)
    eye(p, -92, 26, 10, "out"); eye(p, 96, 18, 10, "out")
    hit(p, -88, -44, 238, 20); hit(p, 98, -56, -56, 20)
    return fit(p)


def long(f, v):
    """긴 칼: up there it thought it was safe."""
    p = sheet(721)
    p.shape(sm(at(p, [(46, 118), (40, 88), (50, 56), (42, 26), (52, -2), (118, -4), (124, 24), (118, 58), (128, 90), (122, 118)]), 8, (0, 4, 5, 9)), COL, LW)
    ln(p, [(56, 60), (76, 66), (94, 60)], 7, WHT); ln(p, [(82, 22), (100, 28), (118, 24)], 7, WHT); ln(p, [(72, 98), (90, 92), (106, 98)], 7, WHT)
    goo(p, [(52, -40), (44, -72), (52, -108), (74, -130), (96, -128), (116, -102), (124, -68), (116, -38), (100, -52), (84, -40), (68, -52)])
    eye(p, 70, -90, 10, "wide", -.3, 1); eye(p, 96, -90, 10, "wide", -.5, 1)
    p.blot(pt(p, 84, -67), 7, INK, .1, 1.3)
    fig(p, 1.05, None, head=(-104, 26), neck=(-102, 48), hip=(-104, 84), el1=(-84, 62), ha1=(-70, 52), el2=(-86, 72), ha2=(-74, 62), kn1=(-86, 98), ft1=(-88, 120), kn2=(-120, 100), ft2=(-128, 120), lw=8)
    sword(p, -72, 54, -31, 1.0, 172, 11, 7)
    p.blot(pt(p, -73, 56), 8, INK, .08)
    helm(p, -104, 24, .9, -8, look=(.6, -.6))
    hit(p, 46, -26, 170, 13, 7.5); hit(p, 118, -22, 20, 13, 7.5)
    return fit(p)


def ready(f, v):
    """방패 고쳐 들기: the great cut in front of him is not over yet, and behind him the shield is up already."""
    p = sheet(731)
    slash(p, -2, 8, 98, -64, 48, 46)
    limb(p, [(-26, 58), (-52, 80), (-66, 114)], 11.5)
    limb(p, [(-14, 0), (-26, 58)], 14)
    limb(p, [(-26, 58), (10, 74), (12, 114)], 11.5)
    limb(p, [(-14, 0), (-50, 6), (-66, -26)], 10.5)
    helm(p, -8, -30, 1.15, 6, look=(.6, .4))
    shield(p, -84, -34, 1.1, -24, .86, lw=8)
    sword(p, 22, 32, 46, .96, 104, 17, 8)
    limb(p, [(-14, 0), (2, 28), (22, 32)], 10.5)
    p.blot(pt(p, 22, 32), 9.5, INK, .08)
    p.poly_ink(at(p, [(-15, -8), (-2, -17), (14, -12), (17, 5), (4, 16), (-12, 11)], -124, -112), INK, 3)
    ln(p, [(-132, -116), (-126, -122), (-119, -119)], 5.5, WHT)
    hit(p, -96, -104, -80, 17); hit(p, -134, -80, 170, 13)
    return fit(p)


def refund(f, v):
    """막고 바로 베기: they run their heads against it, and he whets his sword on its rim meanwhile."""
    p = sheet(732)
    goo(p, [(38, 114), (42, 90), (28, 66), (26, 38), (38, 16), (62, 6), (88, 16), (104, 44), (120, 82), (127, 112), (80, 118)])
    eye(p, 58, 44, 10, "out"); eye(p, 85, 46, 10, "out")
    ln(p, [(60, 76), (70, 70), (82, 76)], 7)
    p.shape(sm(at(p, [(-120, 116), (-124, 94), (-102, 82), (-70, 84), (-54, 96), (-56, 116)]), 9, (0, 5)), WHT, LW)       # the stone he sits on
    limb(p, [(-88, 78), (-42, 68), (-44, 114)], 11.5); limb(p, [(-44, 114), (-28, 115)], 10)
    limb(p, [(-88, 14), (-88, 78)], 14)
    shield(p, 16, 48, 1.24, 6, .46, lw=8)
    sword(p, -48, -12, -12, 1.0, 156, 15, 8)
    helm(p, -84, -24, 1.18, 10, look=(.7, .5))
    limb(p, [(-88, 14), (-74, 36), (-52, -6)], 10.5)
    p.blot(pt(p, -50, -10), 9.5, INK, .08)
    for a, l in ((-60, 22), (-92, 24), (-122, 20)):
        hit(p, 22 + math.cos(math.radians(a)) * 26, -42 + math.sin(math.radians(a)) * 22, a, l, 8)
    return fit(p)


def single(f, v):
    """한 명만 베기: a single one gets all of it; his halves look at each other."""
    p = sheet(733)
    goo(p, [(-20, 100), (-20, 20), (-26, -50), (-54, -46), (-84, -18), (-100, 34), (-110, 92), (-104, 110), (-56, 116)], lw=8.5, sharp=(0, 2))
    R = lambda q: [(x * math.cos(.16) - (y - 110) * math.sin(.16) + 6, 110 + x * math.sin(.16) * .3 + (y - 110) * math.cos(.16)) for x, y in q]
    goo(p, R([(26, 106), (18, 24), (16, -44), (48, -38), (78, -10), (94, 38), (106, 92), (100, 110), (58, 114)]), lw=8.5, sharp=(0, 2))
    ln(p, [(-86, 54), (-80, 18), (-62, -14)], 8)
    eye(p, -46, 22, 15, "wide", 1, 0)
    x, y = R([(48, 24)])[0]
    eye(p, x, y, 15, "wide", -1, -.1)
    ln(p, [(-50, 70), (-38, 62), (-26, 62)], 8); ln(p, R([(27, 64), (40, 62), (52, 72)]), 8)
    sword(p, -4, -98, 86, 1.0, 200, 17, 8.5)
    hit(p, -38, -74, 220, 20); hit(p, 34, -84, -44, 20)
    return fit(p)


def block(f, v):
    """방패 막기: with that on his back he does not even turn round."""
    p = sheet(741)
    fig(p, 1.25, "calm", head=(60, -48), neck=(50, -18), hip=(28, 48), el1=(82, 8), ha1=(98, -26), el2=(70, 14), ha2=(60, 34), kn1=(64, 74), ft1=(56, 114), kn2=(10, 82), ft2=(-14, 112), lw=8)
    p.shape(sm(at(p, [(92, -48), (122, -52), (119, -28), (112, -20), (100, -20), (94, -27)]), 8, (0, 1)), COL, 6.5)
    p.stroke(at(p, [(122, -44), (132, -42), (128, -30), (119, -30)]), 6, INK, .1, .1, n=30)
    for q in ([(100, -66), (95, -76), (102, -88)], [(114, -68), (110, -80), (117, -92)]):
        p.stroke(at(p, q), 6, INK, .4, .5, n=30)
    T = lambda q: at(p, q, 0, 14, 20)
    p.shape(sm(T([(20, -70), (4, -66), (-22, -40), (-34, -4), (-28, 34), (-6, 66), (14, 74), (20, 40), (24, 0), (24, -40)]), 9, (0, 6)), COL, 8.5)
    p.stroke(T([(-8, -44), (-18, -8), (-14, 28)]), 8, WHT, .3, .5, n=40)
    limb(p, [(50, -18), (26, -26)], 8); limb(p, [(28, 44), (8, 40)], 8)
    for o in ([(-92, -34), (-66, -48), (-52, -26), (-62, -6), (-86, -10)], [(-104, 6), (-84, 0), (-78, 18), (-96, 26)], [(-72, 20), (-56, 24), (-58, 42), (-76, 40)], [(-126, -40), (-110, -48), (-104, -32), (-118, -24)]):
        p.poly_ink(at(p, o), INK if o[0][0] in (-92, -72) else WHT, 5)
    for x, y, a in ((-52, -52, 250), (-46, 56, 130)):
        hit(p, x, y, a, 20)
    return fit(p)


def bash_l(f, v):
    """방패 치기: the shield is gone again, its cross stays in the face."""
    p = sheet(742)
    goo(p, [(-6, 112), (-4, 72), (4, 22), (10, -28), (36, -56), (74, -60), (102, -38), (112, 8), (124, 60), (132, 110), (70, 118)], lw=8)
    U = lambda q: at(p, q, 56, 10, 5)
    p.stroke(U([(0, -48), (-2, 0), (1, 52)]), 25, COL, press=F, n=40); p.stroke(U([(-38, -14), (0, -10), (40, -15)]), 25, COL, press=F, n=40)
    eye(p, 32, -28, 9, "out"); eye(p, 84, -24, 9, "out")
    ln(p, [(40, 84), (54, 76), (66, 86), (80, 78)], 7.5)
    limb(p, [(-132, 86), (-112, 50), (-84, 26)], 13)
    shield(p, -76, 6, 1.15, -16, .8, lw=8.5)
    for q in ([(-22, -66), (-8, -84), (14, -92)], [(-14, 66), (-24, 80), (-38, 86)]):
        rush(p, q, 8)
    hit(p, 108, -66, -48, 20); hit(p, 124, -40, -22, 18)
    return fit(p)


def cut_l(f, v):
    """크게 베기: a sword so big that it swings him, not he the sword."""
    p = sheet(743)
    slash(p, -8, 8, 98, -196, -8, 50)
    sword(p, -10, 6, -2, 1.0, 140, 22, 8.5)
    fig(p, 1.05, None, head=(-66, 10), neck=(-52, 24), hip=(-88, 62), el1=(-34, 24), ha1=(-20, 8), el2=(-38, 14), ha2=(-28, 4), kn1=(-104, 86), ft1=(-134, 78), kn2=(-88, 92), ft2=(-108, 114), lw=8)
    for x, k in ((20, .8), (88, .85)):
        goo(p, [(x - 34 * k, 112), (x - 36 * k, 92), (x - 22 * k, 70), (x, 64), (x + 22 * k, 70), (x + 38 * k, 92), (x + 38 * k, 112), (x, 116)])
        eye(p, x - 8, 86, 8.5, "wide", 0, -1); eye(p, x + 12, 86, 8.5, "wide", 0, -1)
    return fit(p)


TINT = (91, 107, 132)
BOOK = {
    "ic_knight_cut": flat(ic_cut),
    "ic_knight_cut_awake": flat(ic_cut_awake),
    "ic_sub_cut": flat(ic_sub),
    "t_quick": flat(quick),
    "t_counter": flat(counter),
    "t_push": flat(push),
    "t_bash": flat(bash),
    "t_long": flat(long),
    "t_ready": flat(ready),
    "t_refund": flat(refund),
    "t_single": flat(single),
    "l_block": flat(block),
    "l_bash": flat(bash_l),
    "l_cut": flat(cut_l),
}
