"""Playthings of the prisms (src/augments/prisms_toys.gd)."""
from brush import *


def small(fn, k):
    """The same drawing kept at k of its size: things that are small in the game need no big picture."""
    def out(f, v):
        p = fn(f, v)
        p.im = p.im.resize((round(p.w * k) * SS, round(p.h * k) * SS), Image.LANCZOS)
        p.w, p.h, p.c, p.r = round(p.w * k), round(p.h * k), (p.c[0] * k, p.c[1] * k), p.r * k
        return p
    return out


def closed(pts, n=90):
    """A smooth line through the points and round to the first again."""
    m = len(pts)
    q = curve(list(pts[-2:]) + list(pts) + list(pts[:2]), n * (m + 4) // m)
    s = np.hypot(*(q - np.asarray(pts[0], float)).T)
    e = np.argsort(s)
    i = min(j for j in e[:6])
    d = np.hypot(*(q[i + n // 2:] - np.asarray(pts[0], float)).T)
    return q[i:i + n // 2 + int(np.argmin(d))]


# --- 동그라미 그리기 ---------------------------------------------------------------------------------------

def chalk(f, v):
    """one piece of the crayon line behind him, laid end to end: fresh · worn · the last crumbs of it"""
    L, H = 200, 46
    p = Page(L, H, 100 + 10 * v + f)
    R, m = p.rng.uniform, H / 2
    if f == 2:
        for i in range(7):
            x = R(8, L - 12)
            p.stroke([(x, m + R(-9, 9)), (x + R(5, 15), m + R(-9, 9))], R(3, 8), COL, .5, .5, .3, n=14)
        return p
    w = (26, 19)[f]
    n = 60
    x = np.linspace(-4, L + 4, n)
    # the wax goes on in grains: the edge is broken up, never smooth
    hold = np.clip(np.minimum(x, L - x) / 14, 0, 1)
    top = m - w / 2 - (noise1(p.rng, n, 1.3) * 3.4 + noise1(p.rng, n, 7) * 2.2) * hold
    bot = m + w / 2 + (noise1(p.rng, n, 1.3) * 3.4 + noise1(p.rng, n, 7) * 2.2) * hold
    p.poly(np.vstack([np.c_[x, top], np.c_[x, bot][::-1]]), COL)
    for i in range((26, 50)[f]):                       # paper that the wax jumped over: short slivers along the way
        a, y, l = R(-10, L), m + R(-.5, .5) * w * 1.05, R(5, (19, 34)[f])
        p.stroke([(a, y), (a + l, y + R(-1.6, 1.6))], R(1.6, (3.6, 4.6)[f]), OFF, .4, .5, .3, n=16)
    for i in range(7):                                 # grains beside it
        a, s = R(4, L - 8), (-1 if i % 2 else 1)
        p.blot((a, m + s * (w / 2 + R(2.5, 6))), R(1.1, 2.4), COL, .4, n=12)
    return p


def dab(f, v):
    """one short touch of the crayon"""
    p = Page(66, 40, 160 + v)
    p.stroke([(5, 21), (32, 19 + v), (61, 20)], 24, COL, .3, .35, .2, dry=.5)
    return p


def crayon(f, v):
    """the stub that runs along behind him and draws by itself: upright on its tip, three shaky drawings"""
    p = Page(170, 250, 170 + f, (85, 226))
    a = (-.05, .1, .02)[f]
    ca, sa = math.cos(a), math.sin(a)
    R = p.rng.uniform

    def at(x, y):                                      # x across, y up from the tip
        return (85 + x * ca + y * sa, 226 - y * ca + x * sa)
    body = [at(-33 + R(-2, 2), 62), at(-35 + R(-2, 2), 120), at(-33, 176), at(-26, 186), at(0, 190 + R(-2, 2)), at(27, 185), at(34, 175), at(35 + R(-2, 2), 118), at(33, 60)]
    tip = [at(-31, 66), at(-13, 14), at(-7, 6), at(8, 5), at(14, 13), at(31, 66)]
    p.shape(tip, COL, 13)
    p.shape(body, COL, 13)
    band = [at(-34, 84), at(-36, 122), at(-35, 160), at(-10, 164), at(12, 163), at(35, 159), at(36, 120), at(34, 82), at(10, 79), at(-12, 80)]
    p.poly(band, WHT)
    p.stroke([at(-32, 90), at(0, 85), at(32, 89)], 9, INK, .2, .3, .1)
    p.stroke([at(-32, 154), at(2, 157), at(33, 153)], 9, INK, .2, .3, .1)
    p.stroke([at(-15, 112), at(-7, 130), at(2, 112), at(10, 129), at(17, 114)], 9, INK, .2, .3, .1)
    return p


def snap(f, v):
    """the line shuts: loaded and wet, both ends run past each other · pulled tight · the hair splits · wisps"""
    L, H = 420, 74
    p = Page(L, H, 200 + 10 * v + f)
    m = H / 2
    way = [(3, m + 2), (L * .5, m), (L - 3, m - 2)]
    if f == 0:
        pr = [(0, .12), (.03, .5), (.12, .74), (.5, .82), (.85, 1), (.96, .9), (1, .25)]
        p.stroke(way, 60, INK, press=pr, rough=.07)
        p.stroke([(10, m + 1), (L * .5, m), (L - 11, m - 2)], 40, COL, press=pr, rough=.09)
        p.stroke([(L * .1, m - 5), (L * .5, m - 7), (L * .88, m - 8)], 11, WHT, .3, .5, .12)
    elif f == 1:
        pr = [(0, .1), (.05, .5), (.4, .7), (.8, 1), (.95, .8), (1, .2)]
        p.stroke(way, 50, INK, press=pr, rough=.09)
        p.stroke([(L * .05, m - 1), (L * .5, m - 3), (L * .95, m - 3)], 24, COL, press=pr, rough=.12)
        for i in range(10):
            x0, y = L * p.rng.uniform(.0, .7), m + p.rng.uniform(-3, 22)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.1, .3), y + p.rng.uniform(-2, 2))], p.rng.uniform(2, 5), OFF, .4, .5, n=30)
    elif f == 2:
        for i, y in enumerate((-21, -8, 5, 18)):
            for k in range(3):
                x0 = L * (k / 3 + p.rng.uniform(.0, .1))
                x1 = x0 + L * p.rng.uniform(.14, .28)
                p.stroke([(x0, m + y), ((x0 + x1) / 2, m + y * 1.15), (min(x1, L - 2), m + y)], (9, 13, 11, 8)[i], COL if i in (1, 3) else INK, .5, .4, .1, dry=.5)
    else:
        for i in range(9):
            x0, y = L * (i / 9 + p.rng.uniform(0, .04)), m + p.rng.uniform(-24, 24)
            p.stroke([(x0, y), (x0 + L * p.rng.uniform(.04, .07), y + p.rng.uniform(-4, 4))], p.rng.uniform(5, 9), INK if i % 3 else COL, .6, .35, .1)
    return p


# --- 따라쟁이 ----------------------------------------------------------------------------------------------

def mock(f, v):
    """the cheeky face of the one who copies him, on a head of radius 1: two eyes, a grin, the tongue out"""
    p = Page(220, 220, 300 + f)
    R = p.rng.uniform
    x, y = 122, 104
    for ex, h in ((-26, 21), (22, 24)):
        q = (x + ex + R(-1.5, 1.5), y - 20 + R(-1.5, 1.5))
        p.stroke([(q[0] - 1, q[1] - h), (q[0] + 1, q[1] + h * .7)], 21, INK, .4, .45, .05)
    # the tongue first, the mouth over its root
    a = (0, 5, -4)[f]
    p.shape(curve([(x - 6, y + 26), (x - 10 + a, y + 52), (x + 4 + a, y + 66), (x + 19 + a, y + 53), (x + 19, y + 25)], 30), COL, 8)
    p.stroke([(x + 6, y + 32), (x + 5 + a * .7, y + 50)], 5, INK, .3, .5)
    p.stroke([(x - 38, y + 12), (x - 14, y + 29), (x + 14, y + 29), (x + 41, y + 10)], 13, INK, .2, .25, .06)
    p.stroke([(x + 34, y + 3), (x + 46, y + 14)], 9, INK, .4, .4)
    return p


def wad(f, v):
    """a crumpled ball of paper: three turns of it"""
    p = Page(260, 260, 420 + f)
    c = p.c
    R = p.rng.uniform
    rot = f * 2.2
    knob = [(0, 96), (.36, 74), (.72, 92), (1.2, 98), (1.55, 80), (2.0, 94), (2.6, 90), (2.95, 70), (3.35, 95), (3.9, 86), (4.3, 97), (4.75, 78), (5.2, 95), (5.75, 84)]
    rim = [polar(c, rot + a + R(-.06, .06), l * R(.95, 1.05)) for a, l in knob]
    p.poly_ink(rim, WHT, 11)
    # the shaded side: two folds in the colour
    for i, j, k in ((3, 4, 5), (8, 9, 10)):
        p.poly([polar(c, rot + knob[i][0], 84), polar(c, rot + knob[j][0], 72), polar(c, rot + knob[k][0], 84), polar(c, rot + knob[j][0] + .1, 40)], COL)
    # creases: they run in from the notches and break off
    for i, bend, l in ((1, .5, 20), (4, -.4, 26), (7, .45, 14), (11, -.5, 22), (13, .3, 36)):
        a = rot + knob[i][0]
        p.stroke([polar(c, a, knob[i][1] - 2), polar(c, a + bend * .35, 52), polar(c, a + bend, l)], 9, INK, .05, .75, .05)
    p.stroke([polar(c, rot + 1.9, 16), polar(c, rot + 4.9, 22)], 8, INK, .4, .5)
    return p


# --- 거인 -------------------------------------------------------------------------------------------------

def stomp(f, v):
    """a huge foot comes down (seen lying on the floor): the floor is pushed up all round · it opens · clods · dust"""
    p = Page(430, 300, 500 + 10 * v + f, (215, 160))
    c, R = p.c, p.rng.uniform
    if f == 0:
        for i in range(9):
            a = TAU * i / 9 + R(-.2, .2)
            q = polar(c, a, 62)
            q = (q[0], c[1] + (q[1] - c[1]) * .5)
            e = polar(c, a, R(104, 128))
            e = (e[0], c[1] + (e[1] - c[1]) * .5 - 10)
            p.stroke([q, ((q[0] + e[0]) / 2, (q[1] + e[1]) / 2 + 3), e], R(17, 24), INK, .2, .7, .06)
    elif f == 1:
        for i in range(8):
            a = TAU * i / 8 + R(-.2, .2)
            b = R(24, 34)
            q = polar(c, a, R(112, 134))
            q = (q[0], c[1] + (q[1] - c[1]) * .5 - 14)
            p.cloud(q, b, 5, WHT, 6.5)
        for i in range(6):
            a = TAU * i / 6 + R(-.2, .2)
            q = polar(c, a, R(150, 170))
            p.drop((q[0], c[1] + (q[1] - c[1]) * .5 - R(24, 60)), math.atan2(-60, math.cos(a) * 60), R(16, 26), R(8, 12), COL if i % 2 else INK)
    elif f == 2:
        for i in range(7):
            a = TAU * i / 7 + R(-.2, .2)
            q = polar(c, a, R(140, 172))
            p.cloud((q[0], c[1] + (q[1] - c[1]) * .5 - 24), R(14, 22), 5, WHT, 6)
    else:
        for i in range(6):
            a = TAU * i / 6 + R(-.3, .3)
            q = polar(c, a, R(160, 184))
            y = c[1] + (q[1] - c[1]) * .5 - 34
            p.stroke(ring_pts((q[0], y), R(8, 12), 190, 330), 6, INK, .35, .6, n=20)
    return p


# --- 오리 가족 -----------------------------------------------------------------------------------------------

def duck(f, v):
    """a duckling that waddles to the right, feet at the anchor: four steps · it pecks · it flees with both wings up (two)"""
    p = Page(300, 290, 540 + f, (128, 252))
    R = p.rng.uniform
    x, y = 128, 252
    roll = (-.09, .02, .09, .0, .30, -.16, -.12)[f]
    up = (0, 9, 0, 9, 3, 20, 26)[f]
    ca, sa = math.cos(roll), math.sin(roll)

    def at(u, w):                                      # u to the right, w up, rolled about the feet
        w += up
        return (x + u * ca + w * sa + R(-1, 1), y - w * ca + u * sa + R(-1, 1))
    lw = 10
    # legs first: webbed feet, one forward and one back
    step = (26, 0, -26, 0, 6, 30, -30)[f]
    for k, s in ((-1, -step), (1, step)):
        hip = at(6 * k - 4, 34)
        foot = (x + 6 * k - 4 + s, y - (max(0, -s * k) * .25 + (10 if f in (1, 3) and k == (1 if f == 1 else -1) else 0) + (up if f >= 5 else 0)))
        p.stroke([hip, foot], 11, INK, .05, .05)
        p.shape([(foot[0] - 8, foot[1] - 4), (foot[0] + 22, foot[1] - 7), (foot[0] + 24, foot[1] + 3), (foot[0] - 9, foot[1] + 4)], COL, 7)
    # one round line for all of him: tail, back, the big head, the belly
    if f == 4:
        body = [at(-84, 116), at(-62, 92), at(-34, 98), at(-2, 102), at(12, 128), at(46, 142), at(84, 128), at(98, 96), at(84, 64), at(58, 46), at(24, 25), at(-22, 28), at(-56, 50), at(-76, 82)]
    else:
        body = [at(-84, 100), at(-64, 78), at(-38, 80), at(-18, 92), at(-20, 124), at(0, 160), at(38, 172), at(74, 158), at(90, 124), at(80, 92), at(68, 72), at(52, 40), at(20, 25), at(-22, 27), at(-54, 44), at(-74, 70)]
    p.shape(closed(body), WHT, lw)
    # beak, eye
    if f == 4:
        p.shape([at(88, 98), at(128, 62), at(120, 46), at(74, 72)], COL, 8)
        ex = at(62, 108)
    else:
        o = 11 if f >= 5 else 3
        p.shape([at(82, 138), at(120, 126 + o), at(118, 117 + o * .5), at(84, 118)], COL, 7)
        p.shape([at(83, 119), at(112, 116 - o), at(104, 107 - o), at(78, 107)], COL, 7)
        ex = at(54, 128)
    p.stroke([(ex[0], ex[1] - 11), (ex[0], ex[1] + 11)], 17, INK, .4, .4)
    # wing
    if f < 5:
        p.stroke([at(-46, 66), at(-26, 42), at(4, 44), at(18, 60)], 10, INK, .15, .5)
    elif f == 5:
        p.shape(closed([at(0, 58), at(-30, 88), at(-62, 128), at(-78, 160), at(-54, 152), at(-46, 142), at(-30, 134), at(-6, 104), at(8, 76)]), WHT, 9)
    else:
        p.shape(closed([at(4, 66), at(-34, 62), at(-76, 44), at(-104, 20), at(-92, 46), at(-80, 60), at(-62, 82), at(-28, 92), at(2, 84)]), WHT, 9)
    # three hairs on the crown
    if f != 4:
        for a in (-.5, .1):
            q = at(30, 172)
            p.stroke([q, (q[0] - 10 + 16 * a, q[1] - 20)], 8, INK, .1, .7)
    return p


def egg(f, v):
    """an egg where somebody fell: it stands · it rocks · it cracks and one eye looks out · the shell flies apart"""
    p = Page(260, 260, 580 + f, (130, 224))
    x, y = 130, 224
    R = p.rng.uniform
    a = (0, .16, -.1, 0)[f]

    def at(u, w):
        return (x + u * math.cos(a) + w * math.sin(a), y - w * math.cos(a) + u * math.sin(a))
    out = [at(-44, 14), at(-58, 52), at(-47, 98), at(-20, 132), at(4, 138), at(28, 128), at(50, 94), at(58, 50), at(44, 13), at(0, 1)]
    if f < 3:
        p.shape(closed(out), WHT, 11)
        p.blot(at(24, 46), 10, COL, .2)
        p.blot(at(-18, 34), 7, COL, .2)
        p.blot(at(2, 20), 5, COL, .2)
        p.blot(at(-6, 112), 8, COL, .2)
        p.blot(at(22, 104), 5, COL, .2)
    if f == 2:
        z = [at(-54, 70), at(-34, 84), at(-20, 66), at(0, 86), at(18, 68), at(34, 86), at(54, 72)]
        p.poly(z[1:6] + [at(20, 58), at(-22, 58)], INK)
        for i in range(6):
            p.stroke([z[i], z[i + 1]], 10, INK, .1, .1)
        p.blot(at(2, 70), 7, WHT, .1)
    if f == 3:
        for i, (b, l) in enumerate(((-2.7, 84), (-2.0, 98), (-1.2, 100), (-.4, 86))):
            q = polar((x, y - 62), b, l)
            r = R(16, 24)
            p.poly_ink([polar(q, b + 1.2, r), polar(q, b + 2.3, r * .7), polar(q, b + 3.4, r * 1.1), polar(q, b + 5.2, r)], WHT, 8)
        for i in range(5):
            p.dash(-2.9 + i * .66, 44, 66, 11, INK, (x, y - 50), .3, .6)
    return p


def feather(f, v):
    """one small feather, three ways it hangs in the air"""
    p = Page(170, 120, 600 + f)
    b = (16, -8, -22)[f]
    x, y = p.c
    p.shape(curve([(x - 56, y + 6), (x - 18, y - 20 - b * .4), (x + 34, y - 22 - b), (x + 58, y - 6 - b), (x + 30, y + 10 - b * .4), (x - 10, y + 15), (x - 56, y + 6)], 50), WHT, 7)
    p.stroke([(x - 66, y + 9), (x - 6, y - 2 - b * .2), (x + 38, y - 10 - b)], 7, INK, .2, .6)
    return p


# --- 우산 -------------------------------------------------------------------------------------------------

def brolly(f, v):
    """an open umbrella seen from the side, its stick along +x from the hand, its roof beyond (radius 1 = the middle of the
    roof): three quiet drawings · a shot dents it · it snaps back"""
    p = Page(330, 380, 640 + f, (70, 190))
    R = p.rng.uniform
    x, y = p.c
    dent = (0, 0, 0, 34, -16)[f]
    wide = (142, 145, 140, 156, 134)[f]
    # the stick and its hook
    p.stroke([(x - 14, y - 18), (x - 34, y - 14), (x - 36, y + 8), (x - 14, y + 6), (x + 60, y + 1), (x + 150 - dent, y)], 13, INK, .1, .1, .03)
    # the roof: a dome from tip to tip, four bays that hang in between
    top = x + 186 - dent
    x0, D = x + 66, top - x - 66
    ang = [-90, -66, -40, -14, 0, 14, 40, 66, 90]
    roof = curve([(x0 + D * math.cos(math.radians(q)) ** .8, y + wide * math.sin(math.radians(q))) for q in ang], 81)
    rim = [(x0 - 2, y - wide), (x0 + 10, y - wide * .5), (x0 + 4, y), (x0 + 10, y + wide * .5), (x0 - 2, y + wide)]
    rib = [0, 22, 40, 58, 80]                          # where on the roof each of them ends
    bay = []
    for i in range(4):
        a, b = rim[i], rim[i + 1]
        bay.append(curve([a, ((a[0] + b[0]) / 2 + 20 + R(-2, 2), (a[1] + b[1]) / 2), b], 14))
    hem = np.vstack([q[::-1] for q in bay[::-1]])
    p.shape(np.vstack([roof, hem]), WHT, 11)
    for i in (0, 2):                                   # every other bay in the colour
        p.poly(np.vstack([roof[rib[i]:rib[i + 1] + 1], bay[i][::-1]]), COL)
    p.stroke(np.vstack([hem[::6], hem[-1:]]), 9, INK, .02, .02, .04)
    for i in (1, 2, 3):
        q = roof[rib[i]]
        p.stroke([rim[i], ((rim[i][0] + q[0]) / 2, rim[i][1] + (q[1] - rim[i][1]) * .7), q], 8, INK, .1, .3)
    p.stroke([(top - 2, y), (top + 24, y - 1)], 13, INK, .1, .5)
    return p


def ping(f, v):
    """something bounces off (seen from the side, away along +x): short thick strokes that fly apart · thin ones · crumbs"""
    p = Page(330, 380, 700 + 10 * v + f, (60, 190))
    c, R = p.c, p.rng.uniform
    if f < 2:
        for i, q in enumerate((-68, -38, -9, 24, 55)):
            a = math.radians(q + R(-5, 5))
            r0, r1 = (34, R(100, 140)) if f == 0 else (94, R(150, 176))
            e = polar(c, a, r1)
            m = polar(c, a + R(-.06, .06), (r0 + r1) / 2)
            p.stroke([polar(c, a, r0), m, e], R(20, 27) if f == 0 else R(10, 14), COL if i in (1, 3) else INK, .15, .75, .06)
    else:
        for i in range(5):
            a = math.radians(-64 + 32 * i + R(-8, 8))
            q = polar(c, a, R(160, 180))
            p.drop(q, a, R(18, 26), R(9, 12), COL if i % 2 else INK)
    return p


BOOK = {
    "chalk": (chalk, 3, 3, True),
    "dab": (dab, 1, 3, True),
    "crayon": (small(crayon, .6), 3, 1, False),
    "snap": (snap, 4, 2, True),
    "mock": (small(mock, .5), 3, 1, False),
    "wad": (small(wad, .5), 3, 1, False),
    "stomp": (small(stomp, .65), 4, 1, False),
    "duck": (small(duck, .5), 7, 1, False),
    "egg": (small(egg, .5), 4, 1, False),
    "feather": (small(feather, .6), 3, 1, False),
    "brolly": (small(brolly, .6), 5, 1, False),
    "ping": (small(ping, .5), 3, 2, False),
}
